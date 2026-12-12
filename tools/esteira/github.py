"""Cliente GitHub só-REST sobre a CLI `gh` (GraphQL é bloqueado na nuvem).

Sem GraphQL, não dá para trazer tudo numa consulta só: a coleta do painel faz uma chamada por item
(commits e comentários de cada PR, sub-issues de cada épico). Por isso há a busca em lote
(`get_varios`), com no máximo `CHAMADAS_EM_PARALELO` chamadas ao mesmo tempo: o bastante para o
"oi" responder em segundos, pouco para não esbarrar nos limites do GitHub (#194).
"""
import json
import re
import subprocess
import threading
import time
from concurrent.futures import ThreadPoolExecutor
from collections.abc import Collection
from typing import Any, Callable

LENTO = 'GitHub lento; tente de novo'
CODIGO_LENTO = 124  # como o `timeout` do coreutils
CHAMADAS_EM_PARALELO = 6


class GitHubIndisponivel(Exception):
    """GitHub fora do ar, sem login ou resposta inválida."""


class GitHubLento(GitHubIndisponivel):
    """Uma chamada passou do limite de tempo, ou acabou o prazo total da coleta."""


class ListaIncompleta(Exception):
    """A leitura de uma lista parou no teto de páginas com a última página cheia: pode haver mais.

    `caminho`: a primeira página da lista; `itens`: o que veio até o teto. Não é falha do GitHub:
    quem decide algo com a lista (merge, etiqueta) recusa; quem só mostra pode usar `itens` (#261)."""

    def __init__(self, caminho: str, itens: list):
        super().__init__(f'a lista passou de {TETO_DE_PAGINAS} páginas: {caminho}')
        self.caminho = caminho
        self.itens = itens


def executar_gh(args: list[str], entrada: str | None = None,
                timeout: float = 60) -> tuple[int, str]:
    try:
        r = subprocess.run(args, input=entrada, capture_output=True, text=True,
                           encoding='utf-8', timeout=timeout)
    except subprocess.TimeoutExpired:
        return CODIGO_LENTO, f'{LENTO} (sem resposta em {timeout:g} s)'
    except (OSError, subprocess.SubprocessError) as erro:
        return 127, str(erro)
    return r.returncode, (r.stdout if r.returncode == 0 else (r.stderr or r.stdout))


class GitHub:
    """`timeout`: limite de cada chamada, em segundos. `prazo`: tempo total, contado da criação;
    acabado o prazo, toda chamada levanta `GitHubLento` sem chamar o `gh`."""

    def __init__(self, repo: str,
                 executar: Callable[[list[str], str | None, float], tuple[int, str]] = executar_gh,
                 timeout: float = 60, prazo: float | None = None,
                 relogio: Callable[[], float] = time.monotonic):
        self.repo = repo
        self._executar = executar
        self.timeout = timeout
        self.prazo = prazo
        self._relogio = relogio
        self._fim = None if prazo is None else relogio() + prazo

    def _limite(self, limite: float | None = None) -> float:
        """O limite desta chamada (`limite`, ou o `timeout` do cliente), nunca além do que resta do prazo."""
        limite = self.timeout if limite is None else limite
        if self._fim is None:
            return limite
        restante = self._fim - self._relogio()
        if restante <= 0:
            raise GitHubLento(LENTO)
        return min(limite, restante)

    def _chamar(self, metodo: str, caminho: str, dados: dict | None = None,
                limite: float | None = None) -> Any:
        args = ['gh', 'api', '-X', metodo, caminho]
        entrada = None
        if dados is not None:
            args += ['--input', '-']
            entrada = json.dumps(dados)
        codigo, saida = self._executar(args, entrada, self._limite(limite))
        if codigo == CODIGO_LENTO:
            raise GitHubLento(LENTO)
        if codigo != 0:
            if metodo == 'GET' and 'HTTP 404' in saida:
                return None
            raise GitHubIndisponivel(saida.strip() or f'gh terminou com código {codigo}')
        if not saida.strip():
            return None
        try:
            return json.loads(saida)
        except ValueError as erro:
            raise GitHubIndisponivel(f'resposta inválida do GitHub: {erro}')

    def get(self, caminho: str, limite: float | None = None) -> Any:
        """`limite`: limite desta chamada, no lugar do `timeout` do cliente (as listas grandes usam um maior)."""
        return self._chamar('GET', caminho, limite=limite)

    def get_varios(self, caminhos: list[str], limite: float | None = None,
                   opcionais: Collection[str] = ()) -> list[Any]:
        """Vários GETs de uma vez, no máximo `CHAMADAS_EM_PARALELO` ao mesmo tempo.

        As respostas vêm na ordem dos caminhos (404 vira None, como no `get`). Se uma chamada
        falha, as já começadas terminam, as outras não são feitas, e a primeira falha na ordem
        dos caminhos é levantada (um erro que não é lentidão vence a lentidão, para não se esconder
        atrás dela), levando em `parcial` as respostas que chegaram ({índice: resposta}).
        O prazo é o mesmo do cliente: cada chamada usa o que resta dele. `limite`: como no `get`.

        `opcionais`: caminhos cuja falha (`GitHubIndisponivel`, recusa ou lentidão) não derruba o
        lote: no lugar da resposta vem o próprio erro, e as outras chamadas seguem (#228). Se o prazo
        total acabou, a primeira chamada que não é opcional levanta a lentidão como sempre.
        """
        caminhos = list(caminhos)
        respostas: dict[int, Any] = {}
        erros: dict[int, Exception] = {}
        parar = threading.Event()

        def buscar(i: int) -> None:
            if parar.is_set():
                return
            try:
                respostas[i] = self.get(caminhos[i], limite)
            except GitHubIndisponivel as erro:
                if caminhos[i] in opcionais:
                    respostas[i] = erro
                    return
                erros[i] = erro
                parar.set()
            except Exception as erro:
                erros[i] = erro
                parar.set()

        if len(caminhos) == 1:
            buscar(0)  # um só: direto, sem pool
        elif caminhos:
            with ThreadPoolExecutor(max_workers=min(CHAMADAS_EM_PARALELO, len(caminhos))) as pool:
                list(pool.map(buscar, range(len(caminhos))))
        if erros:  # a primeira na ordem; um erro que não é lentidão vence a lentidão
            nao_lentos = [i for i in sorted(erros) if not isinstance(erros[i], GitHubLento)]
            erro = erros[nao_lentos[0] if nao_lentos else min(erros)]
            erro.parcial = dict(sorted(respostas.items()))
            raise erro
        return [respostas[i] for i in range(len(caminhos))]

    def post(self, caminho: str, dados: dict) -> Any:
        return self._chamar('POST', caminho, dados)

    def put(self, caminho: str, dados: dict) -> Any:
        return self._chamar('PUT', caminho, dados)

    def patch(self, caminho: str, dados: dict) -> Any:
        return self._chamar('PATCH', caminho, dados)

    def delete(self, caminho: str) -> None:
        self._chamar('DELETE', caminho)


POR_PAGINA = 100  # as listas pedem 100 itens por página; página cheia: pode haver a seguinte
TETO_DE_PAGINAS = 20  # como nas outras listas: proteção contra lista sem fim


def caminho_dos_commits(gh, pr: int) -> str:
    """A primeira página dos commits do PR; as seguintes são `&page=N`."""
    return f'repos/{gh.repo}/pulls/{pr}/commits?per_page={POR_PAGINA}'


def todas_as_paginas(gh, caminho: str, primeira_pagina: list | None = None) -> list:
    """Todos os itens de uma lista do GitHub, de 100 em 100: `caminho` é a primeira página (com
    `per_page=100`) e as seguintes são `&page=N`. Para quando uma página vem com menos de 100, ou no
    teto de páginas. Serve para commits, comentários e eventos (#261: o PR do marco dura o marco inteiro).

    `primeira_pagina`: a página 1, quando quem chama já a buscou (o painel busca em lote); aí só as
    seguintes são buscadas. Lentidão ou falha numa página sobe para quem chamou. Se a página do teto
    vier cheia, levanta `ListaIncompleta` (com o que veio): nunca corta em silêncio.
    """
    pagina = list((gh.get(caminho) if primeira_pagina is None else primeira_pagina) or [])
    itens = list(pagina)
    for numero in range(2, TETO_DE_PAGINAS + 1):
        if len(pagina) < POR_PAGINA:
            return itens
        pagina = list(gh.get(f'{caminho}&page={numero}') or [])
        itens += pagina
    if len(pagina) >= POR_PAGINA:
        raise ListaIncompleta(caminho, itens)
    return itens


def todos_os_commits_do_pr(gh, pr: int, primeira_pagina: list | None = None) -> list[dict]:
    """Os commits do PR, do mais antigo ao mais novo (`todas_as_paginas`). O GitHub lista no máximo os
    250 primeiros: quem precisa da versão atual usa `head.sha` (ver `regras.origem_do_pr`), que
    também cobre o teto de páginas: aqui ele não levanta, fica o que veio."""
    try:
        return todas_as_paginas(gh, caminho_dos_commits(gh, pr), primeira_pagina)
    except ListaIncompleta as e:
        return e.itens


def repo_do_remoto(url: str) -> str | None:
    """Extrai `owner/repo` de URL https, ssh ou de proxy."""
    url = url.strip()
    if url.endswith('.git'):
        url = url[:-4]
    url = url.rstrip('/')
    if re.match(r'^[\w.-]+@[\w.-]+:', url):
        caminho = url.split(':', 1)[1]
    else:
        caminho = re.sub(r'^[a-z+]+://[^/]+', '', url)
    partes = [p for p in caminho.split('/') if p]
    if len(partes) < 2:
        return None
    return f'{partes[-2]}/{partes[-1]}'
