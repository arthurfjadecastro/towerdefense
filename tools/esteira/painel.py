"""Painel de leitura: o marco atual, o que espera cada pessoa e o menu dinâmico.

Só lê (nunca escreve no GitHub). `coletar` nunca lança: se o GitHub falhar,
devolve um painel utilizável com `erro` preenchido.
"""
import re
from collections.abc import Sequence
from dataclasses import dataclass, field
from typing import NamedTuple
from datetime import date
from pathlib import Path
from urllib.parse import quote

from tools.esteira.github import (POR_PAGINA, TETO_DE_PAGINAS, GitHubIndisponivel, GitHubLento, ListaIncompleta,
                                  caminho_dos_commits, todas_as_paginas, todos_os_commits_do_pr)
from tools.esteira.homologacao import ler_homologacoes
from tools.esteira.pedidos import Pedido, Resposta, _canonico, dependencias, estado, ler_pedido, ler_respostas
from tools.esteira.regras import (ARTHUR, ETAPAS, JOHN, LABELS_MARCO, LABELS_RESTRITOS, POSITIVOS,
                                  Homologacao, Problema, chave_prioridade, e_pr_do_marco, falta_no_pr_do_marco,
                                  historia_entregue, historia_homologada, issues_citadas, ultimas_por_pessoa,
                                  label_valido, nivel_de, nome_do_marco, origem_do_pr, prioridade_de,
                                  problemas_estruturais)


def ler_marco(caminho: str) -> dict:
    """Os campos da seção `## Marco atual` do roadmap ("- Campo: valor"); {} sem arquivo ou sem seção."""
    try:
        texto = Path(caminho).read_text(encoding='utf-8')
    except (OSError, UnicodeDecodeError):
        return {}
    m = re.search(r'^## Marco atual\s*$(.*?)(?=^## |\Z)', texto, re.M | re.S)
    if not m:
        return {}
    return dict(re.findall(r'^- ([^:\n]+):\s*(.+)$', m.group(1), re.M))


@dataclass
class Painel:
    pessoa: str
    local: bool
    marco: dict  # campos da seção "Marco atual" do roadmap ({} sem a seção)
    issues_marco: list[dict] = field(default_factory=list)  # com a etiqueta do marco, abertas e fechadas (sem PRs)
    prs: list[dict] = field(default_factory=list)
    homologacoes: dict[int, list[Homologacao]] = field(default_factory=dict)
    alertas: list[str] = field(default_factory=list)
    link_dia: str | None = None
    link_falhou: bool = False  # a consulta do link de teste foi recusada ou lenta: só ele ficou de fora (#228)
    ultimo_build: dict | None = None
    build_falhou: bool = False  # a consulta do último build foi recusada ou lenta: só ele ficou de fora (#228)
    build_do_marco: dict | None = None  # a última execução do jogo na branch do marco (#261)
    build_do_marco_falhou: bool = False  # a consulta dela não veio (recusada, lenta ou a coleta caiu)
    erro: str | None = None
    abertas: list[dict] = field(default_factory=list)  # todas as issues abertas (sem PRs)
    pais: dict[int, int | None] = field(default_factory=dict)  # filho -> pai
    problemas: list[Problema] = field(default_factory=list)
    faltou: list[str] = field(default_factory=list)  # o que ficou de fora porque o prazo acabou
    comentarios_incompletos: set[int] = field(default_factory=set)  # PR do marco sem todos os comentários lidos
    pedidos: list[tuple[Pedido, str, str | None]] = field(default_factory=list)  # (pedido, estado, opção)
    pedido_dados: dict[int, dict] = field(default_factory=dict)  # número -> {'issue', 'respostas'}
    hoje: date | None = None  # para os testes; None = hoje de verdade


LIMITE_ATIVIDADE = 80
LIMITE_TABELA_NO_MENU = 8
AGORA, SEM_MARCO, FUTURO = 0, 1, 2  # grupos de ordem do que espera a pessoa


@dataclass
class Item:
    """Uma linha do que espera a pessoa: os campos da tabela (Issue, Atividade, Onde fica).

    A atividade é `verbo: título` mais um complemento que nunca é cortado (opções e recomendação
    de um pedido). Alertas não têm número nem verbo: o texto deles fica no `titulo`.
    """
    numero: int | None
    link: str
    verbo: str
    titulo: str
    onde: str
    complemento: str = ''
    grupo: int = AGORA
    chave: tuple = (-1, 0)  # alertas (-1) vêm antes; depois, prioridade e número

    def _titulo(self) -> str:
        return self.titulo.strip() or '(sem título)'

    @property
    def atividade(self) -> str:
        return f'{self.verbo}: {self._titulo()}{self.complemento}'

    @property
    def texto(self) -> str:
        """A linha em texto corrido, com o número logo depois do verbo (alerta: só o texto)."""
        if self.numero is None:
            return self.titulo
        return f'{self.verbo}: #{self.numero} {self._titulo()}{self.complemento}'


def _celula(texto: str, limite: int | None = None) -> str:
    """Texto seguro para uma célula de tabela: sem `|`, sem quebra de linha, com corte opcional."""
    texto = ' '.join(texto.replace('|', '/').split())
    if limite and len(texto) > limite:
        texto = texto[:limite - 1].rstrip() + '…'
    return texto


def _atividade_da_celula(i: Item) -> str:
    """A atividade para a tabela: só o título é cortado; o complemento sempre aparece inteiro."""
    inicio = f'{_celula(i.verbo)}: '
    complemento = _celula(i.complemento)
    espaco = max(LIMITE_ATIVIDADE - len(inicio) - len(complemento) - (1 if complemento else 0), 10)
    sep = ' ' if complemento else ''
    return f'{inicio}{_celula(i._titulo(), espaco)}{sep}{complemento}'


def tabela(itens: list[Item], limite: int | None = None) -> list[str]:
    """Tabela Markdown (Issue, Atividade, Onde fica) só com os itens que têm número."""
    numerados = [i for i in itens if i.numero is not None]
    if not numerados:
        return []
    linhas = ['| Issue | Atividade | Onde fica |', '|---|---|---|']
    for i in numerados[:limite]:
        ref = f'[#{i.numero}]({i.link})' if i.link else f'#{i.numero}'
        linhas.append(f'| {ref} | {_atividade_da_celula(i)} | {_celula(i.onde)} |')
    if limite is not None and len(numerados) > limite:
        linhas.append(f'… e mais {len(numerados) - limite}: diga "pendências"')
    return linhas


def _labels(x: dict) -> set[str]:
    return {l.get('name', '') for l in x.get('labels', [])}


def etiqueta_do_marco(marco: dict) -> str | None:
    """A etiqueta do marco (campo `Etiqueta` da seção do roadmap), se for uma de `LABELS_MARCO`."""
    etiqueta = str((marco or {}).get('Etiqueta') or '').strip()
    return etiqueta if etiqueta in LABELS_MARCO else None


def nome_do_marco_atual(p: Painel) -> str | None:
    """`Marco N`, tirado da etiqueta do marco atual; None sem etiqueta de marco válida."""
    etiqueta = etiqueta_do_marco(p.marco)
    return nome_do_marco(etiqueta) if etiqueta else None


# ---- a versão em teste do marco (#261): o link fixo e o estado da última execução do jogo ----
ESTADO_PASSANDO = 'testes passando'
ESTADO_FALHANDO = 'testes falhando: o link está na versão anterior'
ESTADO_PUBLICANDO = 'publicando'
ESTADO_SEM_BUSCA = 'estado não pôde ser buscado'  # só para consulta recusada ou erro
ESTADO_SEM_CHECAGEM = 'sem checagem concluída'  # a consulta respondeu, mas não há execução concluída
ESTADO_VERSAO_ANTERIOR = 'sem checagem da versão atual: o link pode estar na versão anterior'
_CONCLUSOES_DE_FALHA = frozenset({'failure', 'timed_out', 'startup_failure'})


def _campo(marco: dict, nome: str) -> str | None:
    return str((marco or {}).get(nome) or '').strip() or None


def link_do_marco(marco: dict) -> str | None:
    """O campo `Link` de "Marco atual" no roadmap: lido do arquivo, vale até sem o GitHub (nuvem)."""
    return _campo(marco, 'Link')


def branch_do_marco(marco: dict) -> str | None:
    """O campo `Branch` de "Marco atual" no roadmap (a linha única do marco)."""
    return _campo(marco, 'Branch')


def estado_da_execucao(execucao: dict | None, cabeca: str | None = None) -> str:
    """O estado da versão em teste pela última execução do fluxo do jogo na branch do marco.

    `cabeca`: o commit atual do PR do marco (None sem o PR aberto: não compara). Execução de outro
    commit: não há checagem da versão atual (com o PR em conflito, o GitHub não dispara mais nada).
    Em andamento ou na fila: publicando. Concluída: sucesso, testes passando; falha, testes falhando
    (o link fica na versão anterior). Sem execução, ou concluída de outro jeito (cancelada, pulada):
    sem checagem concluída."""
    if not isinstance(execucao, dict):
        return ESTADO_SEM_CHECAGEM
    sha = execucao.get('head_sha')
    if cabeca and sha and sha != cabeca:
        return ESTADO_VERSAO_ANTERIOR
    if execucao.get('status') != 'completed':
        return ESTADO_PUBLICANDO if execucao.get('status') else ESTADO_SEM_CHECAGEM
    if execucao.get('conclusion') == 'success':
        return ESTADO_PASSANDO
    if execucao.get('conclusion') in _CONCLUSOES_DE_FALHA:
        return ESTADO_FALHANDO
    return ESTADO_SEM_CHECAGEM


def pr_do_marco_aberto(p: Painel) -> dict | None:
    """O PR do marco entre os PRs abertos já lidos: `e_pr_do_marco` e a branch do campo `Branch`."""
    branch = branch_do_marco(p.marco)
    return next((pr for pr in p.prs if e_pr_do_marco(pr) and (pr.get('head') or {}).get('ref') == branch), None)


def versao_em_teste(p: Painel) -> str | None:
    """`<link> · <estado>` da versão em teste do marco; só o link sem o campo `Branch`; None sem `Link`."""
    link = link_do_marco(p.marco)
    if not link:
        return None
    if not branch_do_marco(p.marco):
        return link
    if p.build_do_marco_falhou:
        return f'{link} · {ESTADO_SEM_BUSCA}'
    pr = pr_do_marco_aberto(p)
    cabeca = (pr.get('head') or {}).get('sha') if pr else None
    return f'{link} · {estado_da_execucao(p.build_do_marco, cabeca)}'


def coletar(gh, pessoa: str, local: bool, marco: dict) -> Painel:
    p = Painel(pessoa=pessoa, local=local, marco=marco or {})
    base = f'repos/{gh.repo}'
    try:
        _coletar(gh, base, p)
    except GitHubIndisponivel as e:
        p.erro = str(e) or 'sem resposta'
    except (KeyError, TypeError, ValueError, AttributeError) as e:
        p.erro = f'resposta inesperada do GitHub ({e})'
    return p


# O que pode ficar de fora quando o GitHub fica lento (#194), na ordem de importância
PEDIDOS, ISSUES_DO_MARCO, ISSUES_ABERTAS, PRS_ABERTOS = (
    'pedidos de resposta', 'issues do marco', 'issues abertas', 'PRs abertos')
ORIGEM, HOMOLOGACOES, ESTRUTURA, ALERTAS_DE_ETIQUETAS = (
    'origem dos PRs', 'homologações dos PRs', 'estrutura das issues', 'alertas de etiquetas')
O_QUE_PODE_FALTAR = (PEDIDOS, ISSUES_DO_MARCO, ISSUES_ABERTAS, PRS_ABERTOS, ORIGEM, HOMOLOGACOES, ESTRUTURA,
                     ALERTAS_DE_ETIQUETAS)
LOTES_DA_ETAPA_2 = (PEDIDOS, ORIGEM, HOMOLOGACOES, ESTRUTURA, ALERTAS_DE_ETIQUETAS)  # na ordem em que rodam
# POR_PAGINA e TETO_DE_PAGINAS vêm de github.py: passando do teto, fica o que veio e o aviso diz
LIMITE_DE_LISTA = 25  # segundos por chamada de lista (a de PRs tem ~1 MB); itens usam o do cliente
# Só nos PRs com estas etiquetas (ou do John) a homologação importa: só deles se leem os comentários
ETIQUETAS_DE_HOMOLOGACAO = frozenset({'homologacao', 'homologado', 'aprovado-arthur', 'refazer'})
# As listas sem as quais o painel não se monta: lentas, viram `p.erro`, como antes do #194.
# As issues do marco não estão aqui: lentas, só elas ficam de fora (#211).
_ESSENCIAIS = ('prs',)
# Na nuvem, o proxy recusa a consulta das páginas de teste (HTTP 403). Ela e a do último build vão
# no lote como opcionais: recusada ou lenta, só a parte dela fica de fora, com um aviso (#228).
AVISO_SEM_LINK = 'Link de teste não pôde ser buscado'
AVISO_SEM_BUILD = 'Último build não pôde ser buscado'
AVISO_COMENTARIOS_DO_MARCO = 'Não deu para ler todos os comentários do PR do marco'  # revisão da #267


@dataclass
class _Lista:
    """Uma lista paginada: o caminho da primeira página, os itens que já vieram e o nome do que
    fica de fora se a página seguinte não vier."""
    caminho: str
    itens: list
    falta: str


class _DaEtapa1(NamedTuple):
    decisoes: list | None  # issues `decisao` abertas (None: não vieram)
    etiquetas: dict[str, list] | None  # etiqueta restrita -> itens abertos com ela (None: não vieram)


def _anotar_falta(p: Painel, nome: str) -> None:
    if nome not in p.faltou:
        p.faltou.append(nome)
        p.faltou.sort(key=O_QUE_PODE_FALTAR.index)


def _lote(gh, caminhos: list[str], p: Painel, falta: str) -> list | None:
    """Um lote da Etapa 2. Se o prazo acabar, anota o que ficou de fora e devolve None."""
    try:
        return gh.get_varios(caminhos)
    except GitHubLento:
        _anotar_falta(p, falta)
        return None


def _coletar(gh, base: str, p: Painel) -> None:
    """Etapa 1: as listas. Etapa 2: os lotes por item, do mais importante para o menos (#194)."""
    etapa_1 = _etapa_1(gh, base, p)
    avisos_prs: dict[int, list[str]] = {}
    avisos_pedidos: list[str] = []
    alertas_etiquetas: list[str] = []
    try:
        avisos_pedidos = _pedidos(gh, base, p, etapa_1.decisoes)
        _origens(gh, base, p)
        avisos_prs = _homologacoes(gh, base, p)
        if ISSUES_ABERTAS in p.faltou:  # lista pela metade daria "sem pai" falsos: não valida
            _anotar_falta(p, ESTRUTURA)
        else:
            _validar(gh, base, p)
        if etapa_1.etiquetas is not None:
            alertas_etiquetas = _alertas_de_labels(gh, base, p, etapa_1.etiquetas)
    finally:  # a ordem dos alertas é a de antes: PRs, pedidos, etiquetas
        p.alertas += [a for pr in p.prs for a in avisos_prs.get(pr['number'], [])]
        p.alertas += avisos_pedidos + alertas_etiquetas


def _sem_prs(itens: list) -> list:
    return [i for i in itens if 'pull_request' not in i]


def _etapa_1(gh, base: str, p: Painel) -> _DaEtapa1:
    """A primeira página de cada lista, num lote só (as issues do marco atual, pela etiqueta, no
    fim: não são essenciais); depois as páginas seguintes das listas que vieram cheias."""
    restritos = sorted(LABELS_RESTRITOS)
    etiqueta = etiqueta_do_marco(p.marco)
    runs = f'{base}/actions/workflows/jogo.yml/runs?per_page=1&branch='
    branch = branch_do_marco(p.marco) if link_do_marco(p.marco) else None  # sem `Link`, não há linha
    caminhos = {'runs': f'{runs}main',
                'pages': f'{base}/pages',
                # a versão em teste do marco (#261): opcional, como o build da `main`
                **({'runs_do_marco': f"{runs}{quote(branch, safe='/')}"} if branch else {}),
                'prs': f'{base}/pulls?state=open&per_page=100',
                'decisao': f'{base}/issues?labels=decisao&state=open&per_page=100',
                'abertas': f'{base}/issues?state=open&per_page=100',
                **{label: f'{base}/issues?labels={label}&state=open&per_page=100' for label in restritos}}
    if etiqueta:  # sem etiqueta de marco no roadmap: nada a consultar, a lista fica vazia
        caminhos['marco'] = f'{base}/issues?labels={etiqueta}&state=all&per_page=100'
    opcionais = {caminhos[nome] for nome in ('pages', 'runs', 'runs_do_marco') if nome in caminhos}
    nomes = list(caminhos)
    try:
        vieram, falha = dict(zip(nomes, gh.get_varios(list(caminhos.values()), LIMITE_DE_LISTA,
                                                      opcionais=opcionais))), None
    except GitHubIndisponivel as e:
        vieram, falha = {nomes[i]: r for i, r in getattr(e, 'parcial', {}).items()}, e
    if isinstance(vieram.get('runs'), GitHubIndisponivel):  # recusada ou lenta: só o build fica de fora (#228)
        p.build_falhou = True
    elif 'runs' in vieram:
        execucoes = (vieram['runs'] or {}).get('workflow_runs') or []
        p.ultimo_build = execucoes[0] if execucoes else None
    if branch:  # recusada, lenta ou não veio (a coleta caiu antes): só o estado fica de fora
        if isinstance(vieram.get('runs_do_marco'), GitHubIndisponivel) or 'runs_do_marco' not in vieram:
            p.build_do_marco_falhou = True
        else:
            p.build_do_marco = _ultima_execucao(vieram['runs_do_marco'])
    if isinstance(vieram.get('pages'), GitHubIndisponivel):  # recusada ou lenta: só o link fica de fora (#228)
        p.link_falhou = True
    elif 'pages' in vieram:
        p.link_dia = (vieram['pages'] or {}).get('html_url')
    if _derruba_a_coleta(falha, vieram):  # o que já veio aparece, inclusive o andamento do marco
        # Os PRs não: sem a origem (Etapa 2), um PR do John pareceria do agente ("Homologar").
        if 'abertas' in vieram:
            p.abertas = _sem_prs(vieram['abertas'] or [])
        if 'marco' in vieram:
            p.issues_marco = _sem_prs(vieram['marco'] or [])
        raise falha

    listas = {'prs': _Lista(caminhos['prs'], vieram['prs'] or [], PRS_ABERTOS)}
    p.prs = listas['prs'].itens
    if 'abertas' in vieram:
        listas['abertas'] = _Lista(caminhos['abertas'], vieram['abertas'] or [], ISSUES_ABERTAS)
        p.abertas = _sem_prs(listas['abertas'].itens)
    else:
        _anotar_falta(p, ISSUES_ABERTAS)
    if 'decisao' in vieram:
        listas['decisao'] = _Lista(caminhos['decisao'], vieram['decisao'] or [], PEDIDOS)
    else:
        _anotar_falta(p, PEDIDOS)
    if all(label in vieram for label in restritos):
        for label in restritos:
            listas[label] = _Lista(caminhos[label], vieram[label] or [], ALERTAS_DE_ETIQUETAS)
    else:
        _anotar_falta(p, ALERTAS_DE_ETIQUETAS)
    if 'marco' in vieram:
        listas['marco'] = _Lista(caminhos['marco'], vieram['marco'] or [], ISSUES_DO_MARCO)
        p.issues_marco = _sem_prs(listas['marco'].itens)
    elif etiqueta:
        _anotar_falta(p, ISSUES_DO_MARCO)

    _paginar(gh, p, listas)
    return _DaEtapa1(decisoes=listas['decisao'].itens if 'decisao' in listas else None,
                     etiquetas=({label: listas[label].itens for label in restritos}
                                if all(label in listas for label in restritos) else None))


def _ultima_execucao(resposta) -> dict | None:
    """A primeira de `workflow_runs` (a mais nova); None sem execução ou com resposta estranha."""
    execucoes = (resposta.get('workflow_runs') if isinstance(resposta, dict) else None) or []
    return execucoes[0] if isinstance(execucoes, list) and execucoes else None


def _paginar(gh, p: Painel, listas: dict[str, _Lista]) -> None:
    """Busca as páginas seguintes das listas que vieram cheias e atualiza o painel com elas
    (`p.prs` é a própria lista de PRs, que cresce no lugar)."""
    _paginas_seguintes(gh, p, list(listas.values()))
    if 'abertas' in listas:
        p.abertas = _sem_prs(listas['abertas'].itens)
    if 'marco' in listas:
        p.issues_marco = _sem_prs(listas['marco'].itens)


def _derruba_a_coleta(falha: Exception | None, vieram: dict) -> bool:
    """Erro que não é lentidão derruba a coleta (vira `p.erro`). Lentidão só derruba se faltou uma
    das listas essenciais (PRs); nas outras, só a parte delas fica de fora. A falha só do link de teste
    ou do último build não chega aqui: vem como resposta do lote (`opcionais`) e vira
    `p.link_falhou` ou `p.build_falhou` (#228)."""
    if falha is None:
        return False
    if isinstance(falha, GitHubLento):
        return any(nome not in vieram for nome in _ESSENCIAIS)
    return True


def _paginas_seguintes(gh, p: Painel, listas: list[_Lista]) -> None:
    """Enquanto a última página de uma lista vier cheia (POR_PAGINA itens), busca a seguinte, até
    TETO_DE_PAGINAS; as páginas da vez, de todas as listas, vão num lote. Se o GitHub ficar lento
    ou o teto chegar, fica o que já veio e o aviso diz o que faltou."""
    pendentes = [lista for lista in listas if len(lista.itens) >= POR_PAGINA]
    for numero in range(2, TETO_DE_PAGINAS + 1):  # um `for`: termina por construção
        if not pendentes:
            return
        caminhos = [f'{lista.caminho}&page={numero}' for lista in pendentes]
        try:
            vieram = dict(enumerate(gh.get_varios(caminhos, LIMITE_DE_LISTA)))
        except GitHubLento as e:
            vieram = dict(getattr(e, 'parcial', {}))
        seguintes = []
        for i, lista in enumerate(pendentes):
            if i not in vieram:
                _anotar_falta(p, lista.falta)
                continue
            pagina = vieram[i] or []
            vistos = {item['number'] for item in lista.itens if 'number' in item}
            lista.itens.extend(item for item in pagina if item.get('number') not in vistos)  # sem repetidos
            if len(pagina) >= POR_PAGINA:  # cheia pela página que veio, com ou sem repetidos
                seguintes.append(lista)
        pendentes = seguintes
    for lista in pendentes:  # a página do teto veio cheia: proteção contra lista sem fim
        _anotar_falta(p, lista.falta)


def _avisos(avisos: list[str], numero: int) -> list[str]:
    """Comentários de conta fora da equipe (R3) viram alerta, com o número do item."""
    return [f'{a.rstrip(".")} no #{numero}' for a in avisos]


def _abertas_do_quadro(p: Painel) -> list[dict]:
    """Todas as issues abertas conhecidas, do marco e sem marco, sem repetir (vale a do marco):
    no Kanban o quadro é o repositório inteiro (#211)."""
    vistas: set[int] = set()
    todas = []
    for i in p.issues_marco + p.abertas:
        n = i.get('number')
        if n is None or n in vistas or i.get('state', 'open') != 'open':
            continue
        vistas.add(n)
        todas.append(i)
    return todas


def numeros_de_pedidos(p: Painel) -> set[int]:
    """Issues `decisao` com as seções do pedido, lidas só dos corpos já buscados (sem chamada extra)."""
    return {i['number'] for i in p.issues_marco + p.abertas
            if 'number' in i and 'decisao' in _labels(i) and ler_pedido(i) is not None}


def _pedidos(gh, base: str, p: Painel, decisoes: list | None) -> list[str]:
    """Lote 1: comentários dos pedidos de resposta (estado de cada um) e das issues `decisao` abertas
    que não são pedidos (último comentário, para a heurística antiga). Devolve os avisos R3."""
    pedidos = []
    for i in decisoes or []:
        pedido = None if 'pull_request' in i else ler_pedido(i)
        if pedido is not None:
            pedidos.append((i, pedido))
    ja_pedidos = numeros_de_pedidos(p)
    antigas = [i for i in _abertas_do_quadro(p) if 'decisao' in _labels(i) and i['number'] not in ja_pedidos]
    cs = _lote(gh, [f"{base}/issues/{pedido.numero}/comments?per_page=100" for _, pedido in pedidos]
               + [f"{base}/issues/{i['number']}/comments?per_page=100" for i in antigas], p, PEDIDOS)
    if cs is None:
        return []
    avisos_r3: list[str] = []
    for (i, pedido), comentarios in zip(pedidos, cs):
        avisos: list[str] = []
        respostas = ler_respostas(comentarios or [], avisos)
        avisos_r3 += _avisos(avisos, pedido.numero)
        est, opcao, _ = estado(pedido, respostas, fechado=False, registrado=False)
        p.pedidos.append((pedido, est, opcao))
        p.pedido_dados[pedido.numero] = {'issue': i, 'respostas': respostas}
    for i, comentarios in zip(antigas, cs[len(pedidos):]):
        comentarios = comentarios or []
        i['_ultimo_comentario'] = (comentarios[-1].get('body') or '') if comentarios else ''
    return avisos_r3


def _autor(pr: dict) -> str | None:
    return (pr.get('user') or {}).get('login')


def _origens(gh, base: str, p: Painel) -> None:
    """Lote 2: commits só dos PRs que não foram abertos pelo John (os dele já são do John).

    A primeira página de todos vai num lote; as seguintes, só dos PRs com mais de 100 commits (#261).
    Se uma delas ficar lenta, a origem daquele PR fica de fora e o aviso diz."""
    outros = []
    for pr in p.prs:
        if _autor(pr) == JOHN:
            pr['_origem'] = origem_do_pr([], autor_pr=JOHN)
        else:
            outros.append(pr)
    cs = _lote(gh, [caminho_dos_commits(gh, pr['number']) for pr in outros], p, ORIGEM)
    for pr, primeira in zip(outros, cs or []):
        try:
            commits = todos_os_commits_do_pr(gh, pr['number'], primeira_pagina=primeira or [])
        except GitHubLento:
            _anotar_falta(p, ORIGEM)
            continue
        pr['_origem'] = origem_do_pr(commits, autor_pr=_autor(pr), head_sha=(pr.get('head') or {}).get('sha'))


def _homologacoes(gh, base: str, p: Painel) -> dict[int, list[str]]:
    """Lote 3: comentários só dos PRs em que a homologação importa (etiqueta de homologação ou do
    John); os outros ficam com lista vazia. Devolve os avisos R3 de cada PR."""
    precisam = []
    for pr in p.prs:
        if _labels(pr) & ETIQUETAS_DE_HOMOLOGACAO or pr.get('_origem') == 'john':
            precisam.append(pr)
        else:
            p.homologacoes[pr['number']] = []
    cs = _lote(gh, [f"{base}/issues/{pr['number']}/comments?per_page=100" for pr in precisam], p, HOMOLOGACOES)
    avisos_r3: dict[int, list[str]] = {}
    for pr, comentarios in zip(precisam, cs or []):
        avisos: list[str] = []
        incompleta = False
        if e_pr_do_marco(pr):  # dura o marco inteiro: as homologações novas vêm depois do 100º comentário
            comentarios, incompleta = _todos_os_comentarios(gh, base, p, pr['number'], comentarios or [])
        p.homologacoes[pr['number']] = ler_homologacoes(comentarios or [], avisos)
        avisos_r3[pr['number']] = _avisos(avisos, pr['number']) + ([AVISO_COMENTARIOS_DO_MARCO] if incompleta else [])
    return avisos_r3


def _todos_os_comentarios(gh, base: str, p: Painel, numero: int, primeira: list) -> tuple[list, bool]:
    """Os comentários do PR do marco, todas as páginas. No teto de páginas (`ListaIncompleta`) ou com o
    GitHub lento, fica o que veio, o PR é anotado como incompleto (o "Homologar" continua) e o
    segundo valor é True quando cabe o aviso (na lentidão, o aviso de coleta já diz)."""
    try:
        return todas_as_paginas(gh, f'{base}/issues/{numero}/comments?per_page=100', primeira), False
    except ListaIncompleta as e:
        p.comentarios_incompletos.add(numero)
        return e.itens, True
    except GitHubLento:
        p.comentarios_incompletos.add(numero)
        _anotar_falta(p, HOMOLOGACOES)
        return primeira, False


def _pode_ter_filhos(issue: dict) -> bool:
    """A lista REST traz `sub_issues_summary.total`: com zero, não há o que buscar. Sem o campo
    (resposta antiga ou GitHub de teste), busca como antes."""
    resumo = issue.get('sub_issues_summary')
    if not isinstance(resumo, dict) or not isinstance(resumo.get('total'), int):
        return True
    return resumo['total'] > 0


def _validar(gh, base: str, p: Painel) -> None:
    """Lote 4: mapa de pais (sub-issues dos épicos e histórias abertos que têm sub-issues, ou que não
    dizem quantas têm) e problemas de estrutura.

    Se o prazo acabar, a validação fica de fora (sem problemas) e o painel avisa."""
    pais_abertos = [i for i in p.abertas if nivel_de(i) in ('epico', 'historia') and _pode_ter_filhos(i)]
    cs = _lote(gh, [f"{base}/issues/{i['number']}/sub_issues?per_page=100" for i in pais_abertos], p, ESTRUTURA)
    if cs is None:
        p.problemas = []
        return
    pais: dict[int, int | None] = {}
    for i, filhos in zip(pais_abertos, cs):
        for filho in filhos or []:
            pais[filho['number']] = i['number']
    p.pais = pais
    p.problemas = problemas_estruturais(p.abertas, pais, isentos_p0=numeros_de_pedidos(p))


def _alertas_de_labels(gh, base: str, p: Painel, etiquetas: dict[str, list]) -> list[str]:
    """Lote 5: labels restritos em qualquer item aberto (do marco ou não): quem colocou por último?

    Os eventos de cada item num lote; depois, num lote só, os comentários que o `refazer` ainda
    precise (os PRs cujos comentários não vieram no lote 3)."""
    itens = [(label, x['number']) for label, abertos in sorted(etiquetas.items()) for x in abertos]
    numeros = list(dict.fromkeys(n for _, n in itens))
    evs = _lote(gh, [f'{base}/issues/{n}/events?per_page=100' for n in numeros], p, ALERTAS_DE_ETIQUETAS)
    if evs is None:
        return []
    eventos = {n: e or [] for n, e in zip(numeros, evs)}
    quem: dict[tuple[str, int], str] = {}
    for label, n in itens:
        marcados = [e for e in eventos[n] if e.get('event') == 'labeled'
                    and (e.get('label') or {}).get('name') == label]
        if marcados:
            quem[(label, n)] = (marcados[-1].get('actor') or {}).get('login') or '?'
    sem_comentarios = list(dict.fromkeys(n for (label, n), q in quem.items()
                                         if label == 'refazer' and q != ARTHUR and p.homologacoes.get(n) is None))
    cs = _lote(gh, [f'{base}/issues/{n}/comments?per_page=100' for n in sem_comentarios], p, ALERTAS_DE_ETIQUETAS)
    if cs is None:
        return []
    lidas = {n: ler_homologacoes(c or []) for n, c in zip(sem_comentarios, cs)}
    alertas = []
    for label, n in itens:
        if (label, n) not in quem:
            continue
        q = quem[(label, n)]
        via_nao = False
        if label == 'refazer' and q != ARTHUR:
            # `refazer` legítimo: veio de um "não homologo" registrado pela mesma conta
            hs = p.homologacoes.get(n)
            if hs is None:
                hs = lidas[n]
            via_nao = any(h.veredito == 'nao' and h.autor_login == q for h in hs)
        if not label_valido(label, q, via_veredito_nao=via_nao):
            alertas.append(f'Label {label} no #{n} foi colocado por {q} e será ignorado')
    return alertas


def _marco_de(issue: dict) -> str | None:
    marcos = sorted(_labels(issue) & LABELS_MARCO)
    return nome_do_marco(marcos[0]) if marcos else None


def _etapa_de(issue: dict) -> str | None:
    return next((e for e in ETAPAS if e != 'futuro' and e in _labels(issue)), None)


def _onde(quando: str, issue: dict | None, tipo: str | None, bloqueadas: Sequence[int] = ()) -> str:
    bloqueio = f"bloqueada por {', '.join(f'#{n}' for n in bloqueadas)}" if bloqueadas else None
    partes = [quando, _marco_de(issue or {}), tipo, bloqueio]
    return ' · '.join(x for x in partes if x)


def onde_fica(p: Painel, issue: dict) -> tuple[str, int]:
    """O "Onde fica" de uma issue (só de dados do painel) e o grupo de ordem (AGORA, SEM_MARCO, FUTURO).

    `Agora`: a issue tem a etiqueta do marco atual. O campo `milestone` da issue não conta (#211)."""
    bloqueadas = bloqueios(p, issue)
    if 'futuro' in _labels(issue):
        return _onde('Futuro', issue, None, bloqueadas), FUTURO
    etiqueta = etiqueta_do_marco(p.marco)
    if etiqueta and etiqueta in _labels(issue):
        return _onde('Agora', issue, _etapa_de(issue), bloqueadas), AGORA
    return _onde('Sem marco', issue, _etapa_de(issue), bloqueadas), SEM_MARCO


def _onde_de_pr(tipo: str) -> str:
    return f'Agora · {tipo}'


def _citado(texto: str, pessoa: str) -> bool:
    nome, login = (('Arthur', ARTHUR) if pessoa == 'Arthur' else ('John', JOHN))
    return bool(re.search(rf'@{login}\b|\b{nome}\b', texto or '', re.I))


def _sem_homologacao_do_arthur(p: Painel, pr: dict) -> bool:
    """PR comum: nenhuma homologação positiva do Arthur nesta versão (a regra de antes, sem mudar)."""
    hs = p.homologacoes.get(pr['number'], [])
    versao = (pr.get('head') or {}).get('sha')  # homologação de versão anterior não conta
    return not any(h.pessoa == 'Arthur' and h.veredito in POSITIVOS and versao and h.sha == versao
                   for h in hs)


def _ultimas_da_versao_atual(p: Painel, pr: dict) -> dict[str, Homologacao]:
    """A última homologação de cada pessoa nesta versão do PR (`ultimas_por_pessoa`, como as regras)."""
    versao = (pr.get('head') or {}).get('sha')
    if not versao:
        return {}
    return ultimas_por_pessoa([h for h in p.homologacoes.get(pr['number'], []) if h.sha == versao])


def homologou_a_versao_atual(p: Painel, pr: dict, pessoa: str) -> bool:
    """A última homologação da pessoa nesta versão do PR é positiva (um "não" depois do "sim" vale)."""
    h = _ultimas_da_versao_atual(p, pr).get(pessoa)
    return h is not None and h.veredito in POSITIVOS


def _prs_do_john_esperando(p: Painel) -> list[dict]:
    """PRs comuns com trabalho do John sem a homologação do Arthur na versão atual. O PR do marco
    junta o trabalho dos dois e é homologado pelos dois na release: não entra (#261)."""
    return [pr for pr in p.prs
            if pr.get('_origem') == 'john' and not e_pr_do_marco(pr) and _sem_homologacao_do_arthur(p, pr)]


def _pr_do_marco_para_homologar(p: Painel) -> list[dict]:
    """O PR do marco em homologação (a release) que esta pessoa ainda não homologou na versão atual
    (#261). Sem todos os comentários lidos, não dá para saber: continua."""
    return [pr for pr in p.prs
            if e_pr_do_marco(pr) and 'homologacao' in _labels(pr)
            and (pr['number'] in p.comentarios_incompletos or not homologou_a_versao_atual(p, pr, p.pessoa))]


def _alertas_do_pr_do_marco(p: Painel) -> list[str]:
    """As duas homologações positivas na versão atual que ainda não valem para o merge (por exemplo,
    da mesma conta do GitHub): o motivo de `falta_no_pr_do_marco`, para ninguém achar que está pronto."""
    out = []
    for pr in p.prs:
        if not e_pr_do_marco(pr) or pr['number'] in p.comentarios_incompletos:
            continue
        ultimas = _ultimas_da_versao_atual(p, pr)
        if all(x in ultimas and ultimas[x].veredito in POSITIVOS for x in ('Arthur', 'John')):
            motivo = falta_no_pr_do_marco(ultimas)
            if motivo:
                out.append(f"#{pr['number']} {pr.get('title', '')}: as duas homologações ainda não valem: {motivo}")
    return out


def _por_numero(p: Painel) -> dict[int, dict]:
    return {i['number']: i for i in p.issues_marco + p.abertas if 'number' in i}


def _chave_do_pr(p: Painel, pr: dict) -> tuple[int, int]:
    """O PR herda a prioridade da história que fecha (ou da primeira issue citada)."""
    conhecidas = _por_numero(p)
    citadas = [conhecidas[n] for n in issues_citadas(pr.get('body')) if n in conhecidas]
    alvo = next((i for i in citadas if nivel_de(i) == 'historia'), citadas[0] if citadas else None)
    return (chave_prioridade(alvo)[0] if alvo else 4, pr['number'])


def _visivel_para(p: Painel, problema: Problema) -> bool:
    if p.pessoa == 'Arthur' or problema.texto.startswith('P0 aberto'):
        return True
    if p.pessoa != 'John':
        return False
    i = _por_numero(p).get(problema.numero, {})
    return (i.get('user') or {}).get('login') == JOHN or JOHN in [
        a.get('login') for a in i.get('assignees') or []]


def alertas_de_problemas(p: Painel, com_leves: bool = False) -> list[str]:
    """Alertas de estrutura desta pessoa. Os `leve` só entram se pedidos (pendencias)."""
    conhecidas = _por_numero(p)
    return [f"#{q.numero} {conhecidas.get(q.numero, {}).get('title', '')}: {q.texto}"
            for q in p.problemas if (com_leves or not q.leve) and _visivel_para(p, q)]


def _abertas_conhecidas(p: Painel) -> bool:
    """A lista de issues abertas veio inteira (sem erro nem prazo estourado em nenhum lote)."""
    return not p.faltou and not p.erro


def _lista_de_abertas_completa(p: Painel) -> bool:
    """Só a lista de issues abertas veio inteira (outra parte da coleta pode ter ficado de fora)."""
    return not p.erro and ISSUES_ABERTAS not in p.faltou


def aviso_de_coleta(p: Painel) -> str | None:
    """O aviso de coleta incompleta, com o que ficou de fora porque o prazo acabou (#194)."""
    if not p.faltou:
        return None
    return f"Coleta incompleta (GitHub lento): ficou de fora {', '.join(p.faltou)}"


def bloqueios(p: Painel, issue: dict) -> list[int]:
    """Dependências (`Depende de: #n`) da issue que ainda estão abertas.

    Sem a lista completa de abertas, falha fechado: toda dependência conta como aberta.
    """
    deps = dependencias(issue.get('body'))
    if not _abertas_conhecidas(p):
        return deps
    abertas = {i['number'] for i in p.abertas if 'number' in i}
    return [n for n in deps if n in abertas]


def _alertas_de_dependencia(p: Painel) -> list[str]:
    out = []
    situacao = 'que ainda está aberto' if _abertas_conhecidas(p) else 'que pode ainda estar aberto (não consegui conferir)'
    for i in _por_numero(p).values():  # do marco e as abertas: a lista de abertas pode ter falhado
        if (i.get('state', 'open') == 'open' and nivel_de(i) == 'historia'
                and 'pronto-para-agente' in _labels(i)):
            for n in bloqueios(p, i):
                out.append(f"#{i['number']} {i.get('title', '')}: marcada como próxima, mas depende de #{n}, {situacao}")
    return out


def _data(valor) -> date | None:
    """Data do começo de um texto ISO; None para qualquer outra coisa (nunca lança)."""
    if not isinstance(valor, str):
        return None
    try:
        return date.fromisoformat(valor[:10])
    except ValueError:
        return None


def _alertas_de_pedidos_parados(p: Painel) -> list[str]:
    hoje = p.hoje or date.today()
    out = []
    for pedido, est, _ in p.pedidos:
        if p.pessoa != 'Arthur' and not _canonico(p.pessoa, pedido.quem):
            continue
        dados = p.pedido_dados.get(pedido.numero, {})
        datas = [_data(r.quando) for r in dados.get('respostas', [])]
        datas.append(_data((dados.get('issue') or {}).get('created_at')))
        ultima = max((d for d in datas if d), default=None)
        if est != 'decidido' and ultima and (hoje - ultima).days > 2:
            out.append(f"Pedido parado: #{pedido.numero} {pedido.titulo}: sem resposta nova há {(hoje - ultima).days} dias")
    return out


def alertas_extras(p: Painel) -> list[str]:
    return _alertas_de_pedidos_parados(p) + _alertas_de_dependencia(p) + _alertas_do_pr_do_marco(p)


def _ainda_nao_respondeu(p: Painel, pedido: Pedido) -> bool:
    nome = p.pessoa.strip().lower()
    if not _canonico(p.pessoa, pedido.quem):
        return False
    return not any(r.pessoa.strip().lower() == nome and r.opcao.strip().upper() in pedido.opcoes
                   for r in p.pedido_dados.get(pedido.numero, {}).get('respostas', []))


def pedidos_para_responder(p: Painel) -> list[Pedido]:
    """Pedidos aguardando em que esta pessoa está na lista e ainda não respondeu."""
    return sorted((pd for pd, est, _ in p.pedidos if est == 'aguardando' and _ainda_nao_respondeu(p, pd)),
                  key=lambda x: x.numero)


_OPCOES_NO_INICIO = re.compile(r'([A-Z0-9]+(?:\s*(?:,|/|\bou\b|\be\b)\s*[A-Z0-9]+)*)\s*(?=[:,(–—]|[.\-](?:\s|$)|$)')


def _pedidos_lidos_do_john(p: Painel) -> set[int]:
    """Pedidos lidos nesta coleta em que o John está na lista: o menu já os mostra pelo estado."""
    return {pd.numero for pd, _, _ in p.pedidos if _canonico('John', pd.quem)}


# Etapas em que a issue do Arthur espera o agente ou a homologação, não uma ação dele
_ETAPAS_DO_AGENTE = frozenset({'pronto-para-agente', 'em-andamento', 'testes-automaticos', 'homologacao',
                               'homologado', 'aprovado-arthur'})


def _atribuida_a(p: Painel, issue: dict) -> bool:
    login = ARTHUR if p.pessoa == 'Arthur' else JOHN
    return login in [a.get('login') for a in issue.get('assignees') or []]


def _atribuidas(p: Painel, ja_listadas: set[int]) -> list[Item]:
    """Issues abertas (do marco ou não) atribuídas à pessoa e ainda não listadas por outra regra (Fazer).

    Arthur: nenhum pedido vira Fazer e ficam de fora as etapas em que a issue espera o agente.
    John: só os pedidos que ele lê saem (os outros, mesmo atribuídos a ele, continuam como Fazer).
    """
    if p.pessoa == 'Arthur':
        pedidos = numeros_de_pedidos(p)
    else:
        pedidos = {pd.numero for pd, _, _ in p.pedidos if _canonico(p.pessoa, pd.quem)}
    vistas = set(ja_listadas) | pedidos
    itens = []
    for i in p.issues_marco + p.abertas:
        n = i.get('number')
        if n is None or n in vistas or i.get('state', 'open') != 'open' or not _atribuida_a(p, i):
            continue
        if p.pessoa == 'Arthur' and _labels(i) & _ETAPAS_DO_AGENTE:
            continue
        vistas.add(n)
        itens.append(_item_de_issue(p, 'Fazer', i))
    return itens


def _recomendacao(pedido: Pedido) -> str:
    """As opções recomendadas no começo do texto ("A", "A ou B"); senão, o texto curto.

    Só letra maiúscula conta como opção, para "a arte..." não virar "A"."""
    r = pedido.recomendacao.strip()
    m = _OPCOES_NO_INICIO.match(r)
    if m and all(x in pedido.opcoes for x in re.findall(r'[A-Z0-9]+', m.group(1))):
        return ' '.join(m.group(1).split())
    return _curto(r, 30)


def _itens_de_pedidos(p: Painel) -> list[Item]:
    itens = []
    for pedido, est, _ in sorted(p.pedidos, key=lambda t: t[0].numero):
        issue = p.pedido_dados.get(pedido.numero, {}).get('issue') or {}
        link = issue.get('html_url', '')
        titulo = pedido.titulo or f'#{pedido.numero}'
        onde = _onde('Agora', issue, 'pedido de resposta', bloqueios(p, issue))
        atividade = None  # (verbo, título, complemento)
        if est == 'em conflito' and p.pessoa in ('Arthur', 'John'):
            atividade = ('Resolver o conflito', titulo, '')
        elif est == 'pronto para registrar' and _canonico(p.pessoa, pedido.quem):
            atividade = ('Registrar', titulo, '')
        elif est == 'aguardando' and _ainda_nao_respondeu(p, pedido):
            complemento = f" · opções: {', '.join(pedido.opcoes)}"
            if pedido.recomendacao:
                complemento += f' · recomendação: {_recomendacao(pedido)}'
            atividade = ('Responder', titulo, complemento)
        if atividade:
            verbo, titulo_do_item, complemento = atividade
            itens.append(Item(pedido.numero, link, verbo, titulo_do_item, onde, complemento))
    return itens


def esperando(p: Painel) -> list[Item]:
    itens = _esperando(p)
    alertas = [Item(None, '', '', a, '') for a in alertas_de_problemas(p) + alertas_extras(p)]
    if p.pessoa == 'Arthur':
        alertas = [Item(None, '', '', a, '') for a in p.alertas] + alertas
    return _itens_de_pedidos(p) + alertas + sorted(itens, key=lambda x: (x.grupo, x.chave))


def _item_de_issue(p: Painel, verbo: str, i: dict) -> Item:
    onde, grupo = onde_fica(p, i)
    return Item(i['number'], i.get('html_url', ''), verbo, i.get('title') or '', onde, '', grupo,
                chave_prioridade(i))


def _item_de_pr(p: Painel, verbo: str, pr: dict, tipo: str) -> Item:
    return Item(pr['number'], pr.get('html_url', ''), verbo, pr.get('title') or '',
                _onde_de_pr(tipo), '', AGORA, _chave_do_pr(p, pr))


def _esperando(p: Painel) -> list[Item]:
    itens: list[Item] = []
    abertas = _abertas_do_quadro(p)  # as do marco e as sem marco (#211)
    if p.pessoa == 'Arthur':
        for pr in _prs_do_john_esperando(p):
            itens.append(_item_de_pr(p, 'Revisar o PR do John', pr, 'PR do John'))
        for pr in p.prs:
            if 'homologacao' in _labels(pr) and pr.get('_origem') != 'john' and not e_pr_do_marco(pr):
                itens.append(_item_de_pr(p, 'Homologar', pr, 'PR em homologação'))
        for pr in _pr_do_marco_para_homologar(p):
            itens.append(_item_de_pr(p, 'Homologar', pr, 'PR do marco'))
        for i in abertas:
            if i['number'] in numeros_de_pedidos(p):
                continue
            if 'decisao' in _labels(i) and _citado(i.get('_ultimo_comentario', ''), 'Arthur'):
                itens.append(_item_de_issue(p, 'Decidir', i))
    elif p.pessoa == 'John':
        for i in abertas:
            if i['number'] in _pedidos_lidos_do_john(p) or _atribuida_a(p, i):
                continue  # pedidos aparecem pelo estado deles; atribuídas, em `_atribuidas` (Fazer)
            if (i['number'] not in numeros_de_pedidos(p) and 'decisao' in _labels(i)
                    and _citado(i.get('_ultimo_comentario', ''), 'John')):
                itens.append(_item_de_issue(p, 'Decidir', i))
        for pr in _pr_do_marco_para_homologar(p):
            itens.append(_item_de_pr(p, 'Homologar', pr, 'PR do marco'))
        for pr in p.prs:
            if pr.get('_origem') == 'john' and 'refazer' in _labels(pr):
                itens.append(_item_de_pr(p, 'Ajustar o seu PR', pr, 'PR em ajuste'))
    return itens + _atribuidas(p, {i.numero for i in itens if i.numero is not None})


def _para_testar(p: Painel) -> bool:
    # link não buscado (#228): "Testar" continua, e o `testar` diz que o link não pôde ser buscado.
    # Com o `Link` do marco no roadmap (#261), sempre há a versão em teste.
    return (bool(p.link_dia) or p.link_falhou or bool(link_do_marco(p.marco))
            or any('homologacao' in _labels(pr) for pr in p.prs))


def _marco_pode_fechar(p: Painel) -> bool:
    """O marco atual tem issues e nenhuma está aberta (aberta com `futuro` não conta). Só com a
    lista do marco completa: pela metade, uma issue aberta pode ter ficado de fora."""
    if p.erro or ISSUES_DO_MARCO in p.faltou:
        return False
    return bool(p.issues_marco) and not any(
        i.get('state') == 'open' and 'futuro' not in _labels(i) for i in p.issues_marco)


def montar_menu(p: Painel) -> list[str]:
    menu: list[str] = []
    if p.ultimo_build and p.ultimo_build.get('conclusion') == 'failure':
        menu.append('Ver o que quebrou')
    esperando_arthur = bool(_prs_do_john_esperando(p))
    if p.pessoa == 'Arthur' and esperando_arthur:
        menu.append('Revisar PR do John')
    if _para_testar(p):
        menu.append('Testar')
    if p.pessoa == 'John' and esperando_arthur:
        menu.append('Ver o que espera o Arthur')
    menu += ['O que está comigo', 'Andamento completo', 'Como estamos no marco (barras de progresso)',
             'Adicionar algo novo']
    if _marco_pode_fechar(p):
        menu.append('Fechar o marco')
    menu.append('Gestão (riscos, decisões, roadmap)')
    if p.pessoa == 'Arthur' and p.local:
        menu.append('Ver o que o PC está fazendo')
    menu.append('Ajuda')
    return menu


def fila_por_etapa(p: Painel) -> list[tuple[str, int]]:
    """Quantas issues abertas há em cada etapa, na ordem de `ETAPAS` (só as que têm issue); as sem
    etapa vão no fim. A issue conta na primeira etapa de `ETAPAS` que tiver (#211)."""
    contagem: dict[str, int] = {}
    for i in p.abertas:
        if 'pull_request' in i or i.get('state', 'open') != 'open':
            continue
        etapa = next((e for e in ETAPAS if e in _labels(i)), 'sem etapa')
        contagem[etapa] = contagem.get(etapa, 0) + 1
    return [(e, contagem[e]) for e in [*ETAPAS, 'sem etapa'] if e in contagem]


def _marcadas_da_fila(p: Painel) -> list[dict]:
    """As issues abertas marcadas como próximas (`pronto-para-agente`, posta por qualquer um desde o
    #261), sem `epico`, `decisao` nem `bloqueado`."""
    return [i for i in p.abertas
            if 'pull_request' not in i and i.get('state', 'open') == 'open'
            and 'pronto-para-agente' in _labels(i)
            and not _labels(i) & {'epico', 'decisao', 'bloqueado'}]


def proxima_da_fila(p: Painel) -> dict | None:
    """A próxima atividade: a issue aberta marcada (`pronto-para-agente`), sem `epico`, `decisao`,
    `bloqueado` nem dependência aberta, de maior prioridade; no empate, a de menor número (#211)."""
    candidatas = [i for i in _marcadas_da_fila(p) if not bloqueios(p, i)]
    return min(candidatas, key=chave_prioridade, default=None)


def _proxima_confiavel(p: Painel) -> bool:
    """A próxima da fila só sai com as dependências conferidas. Se faltou alguma parte da coleta,
    `bloqueios` conta toda dependência como aberta: aí só vale se nenhuma marcada tem dependência.
    Quem pôs a etiqueta não importa mais (#261): os alertas de etiquetas não pesam aqui."""
    if p.erro:
        return False
    return _abertas_conhecidas(p) or not any(dependencias(i.get('body')) for i in _marcadas_da_fila(p))


SEM_PROXIMA = 'nenhuma atividade marcada (dentro do marco, é só pedir)'  # #261


def _curto(titulo: str, limite: int = 40) -> str:
    return titulo if len(titulo) <= limite else titulo[:limite - 1].rstrip() + '…'


def renderizar(p: Painel) -> str:
    cab = f'Olá, {p.pessoa}'
    # "Marco: 1 · Núcleo" vira "Marco 1 · Núcleo"; sem número ou sem etiqueta de marco válida, sem marco
    if etiqueta_do_marco(p.marco) and re.match(r'\s*\d+\b', str(p.marco.get('Marco') or '')):
        cab += f" · Marco {str(p.marco['Marco']).strip()}"
    linhas = [cab]
    if p.erro:
        linhas.append(f'ALERTA             GitHub indisponível ({p.erro}); mostrando só o que está salvo aqui')
    p0 = sorted((i for i in p.abertas if prioridade_de(i) == 'P0'), key=chave_prioridade)
    if p0:
        titulos = '; '.join(_curto(i.get('title', '')) for i in p0)
        linhas.append(f'P0 ABERTOS  {len(p0)}: {titulos}')
    aviso = aviso_de_coleta(p)
    if aviso:
        linhas.append(f'ALERTA             {aviso}')
    if p.link_dia:
        linhas.append(f'NOVO PARA TESTAR   {p.link_dia}')
    elif p.link_falhou:
        linhas.append(f'ALERTA             {AVISO_SEM_LINK}')
    for pr in p.prs:
        if 'homologacao' in _labels(pr):
            linhas.append(f"NOVO PARA TESTAR   #{pr['number']} {pr.get('title', '')} → {pr.get('html_url', '')}")
    versao = versao_em_teste(p)
    if versao:  # #261: o link fixo do marco e o estado da última execução do jogo na branch dele
        linhas.append(f'VERSÃO EM TESTE    {versao}')
    itens = esperando(p)
    numerados = [i for i in itens if i.numero is not None]
    if numerados:
        linhas.append(f"ESPERANDO VOCÊ     {len(numerados)} {'item' if len(numerados) == 1 else 'itens'}")
    if _lista_de_abertas_completa(p):  # sem a lista de abertas, nem a fila nem a próxima são confiáveis
        fila = fila_por_etapa(p)
        if fila:
            linhas.append('FILA               ' + ' · '.join(f'{etapa} {n}' for etapa, n in fila))
        if _proxima_confiavel(p):
            proxima = proxima_da_fila(p)
            texto = (f"#{proxima['number']} {_curto(proxima.get('title') or '')}" if proxima
                     else SEM_PROXIMA)
            linhas.append(f'PRÓXIMA DA FILA    {texto}')
    historias = [i for i in p.issues_marco if nivel_de(i) == 'historia']
    if historias:  # só as histórias do marco, a mesma conta do `progresso` (#304); sem ritmo (#211)
        entregues = sum(1 for i in historias if historia_entregue(i))
        homologadas = sum(1 for i in historias if historia_homologada(i))
        linhas.append(f"ANDAMENTO          {entregues} de {len(historias)} histórias do "
                      f"{nome_do_marco_atual(p) or 'marco atual'} entregues · "
                      f"{homologadas} {'homologada' if homologadas == 1 else 'homologadas'}")
    if p.ultimo_build and p.ultimo_build.get('conclusion') == 'failure':
        linhas.append('ALERTA             build quebrado')
    elif p.build_falhou:
        linhas.append(f'ALERTA             {AVISO_SEM_BUILD}')
    for a in p.alertas + alertas_de_problemas(p) + alertas_extras(p):
        linhas.append(f'ALERTA             {a}')
    linhas.append('')
    quadro = tabela(itens, LIMITE_TABELA_NO_MENU)
    if quadro:
        linhas += quadro + ['']
    linhas += [f'{n}. {o}' for n, o in enumerate(montar_menu(p), 1)]
    return '\n'.join(linhas)
