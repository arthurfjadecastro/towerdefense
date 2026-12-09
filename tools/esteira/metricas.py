"""Métricas do marco (spec §10 e §13.6), calculadas do GitHub só por leitura REST.

Janela do marco: do `created_at` da issue mais antiga com a etiqueta do marco (por exemplo `marco-1`),
sem fim. `None` em uma métrica significa "sem dados".
`calcular` nunca levanta: erro do GitHub vira `None` na métrica afetada e um aviso.
"""
import re
from dataclasses import dataclass, field
from datetime import datetime
from statistics import median

from tools.esteira.regras import (ARTHUR, data_iso, issues_citadas, nivel_de, tamanho_de)

PESOS = {'tam-P': 1, 'tam-M': 2, 'tam-G': 3}
_RELACIONADA = re.compile(r'^\s*Relacionada:\s*#(\d+)', re.I | re.M)
_FALHAS = ('failure', 'timed_out', 'cancelled')
POR_PAGINA = 100
TETO_DE_PAGINAS = 20  # no máximo 20 páginas por lista: passando disso, fica o que veio e um aviso diz


@dataclass
class Metricas:
    marco: str
    historias_fechadas: int | None = None
    pontos: int | None = None
    fluxo_mediano_horas: float | None = None
    homologacao_primeira: float | None = None
    bugs_escapados: int | None = None
    build_verde: float | None = None
    avisos: list[str] = field(default_factory=list)


@dataclass
class _Janela:
    inicio: datetime
    fim: datetime | None
    inicio_txt: str

    def contem(self, quando: datetime | None) -> bool:
        return quando is not None and quando >= self.inicio and (self.fim is None or quando <= self.fim)


def nome_do_marco(etiqueta: str) -> str:
    """`marco-1` vira `Marco 1`; o que não segue esse formato fica como veio."""
    achado = re.fullmatch(r'marco-(\d+)', etiqueta)
    return f'Marco {achado.group(1)}' if achado else etiqueta


def _janela(issues: list[dict]) -> _Janela:
    criadas = [(data_iso(i.get('created_at')), i['created_at']) for i in issues if data_iso(i.get('created_at'))]
    if not criadas:
        raise ValueError('nenhuma issue do marco tem data de criação')
    inicio, texto = min(criadas)
    return _Janela(inicio, None, texto)


def _lista(gh, caminho: str) -> list:
    return gh.get(caminho) or []


def _todas(gh, caminho: str, nome: str, avisos: list[str]) -> list:
    """Todas as páginas de uma lista (`&page=N` a partir da 2ª). Para quando a página vem com menos de
    100 itens; no teto de páginas fica o que veio e entra um aviso de lista incompleta."""
    itens: list = []
    for numero in range(1, TETO_DE_PAGINAS + 1):
        pagina = _lista(gh, caminho if numero == 1 else f'{caminho}&page={numero}')
        itens += pagina
        if len(pagina) < POR_PAGINA:
            return itens
    avisos.append(f'A lista de {nome} ficou incompleta (passou de {TETO_DE_PAGINAS} páginas): '
                  'os números podem estar menores que o real.')
    return itens


def _prs_mesclados(gh, base: str, janela: _Janela, numeros: set[int], avisos: list[str]) -> list[dict]:
    """PRs mesclados na janela que citam (Closes/Fixes/Resolves) alguma issue do marco."""
    return [p for p in _todas(gh, f'{base}/pulls?state=all&per_page=100', 'PRs', avisos)
            if janela.contem(data_iso(p.get('merged_at'))) and numeros & set(issues_citadas(p.get('body')))]


def _historias(issues: list[dict]) -> list[dict]:
    return [i for i in issues if 'pull_request' not in i and nivel_de(i) == 'historia']


def _velocidade(historias: list[dict]) -> tuple[int | None, int | None]:
    fechadas = [h for h in historias if h.get('state') == 'closed']
    return len(fechadas), sum(PESOS.get(tamanho_de(h), 0) for h in fechadas)


def _fluxo(gh, base: str, historias: list[dict], prs: list[dict]) -> float | None:
    horas = []
    for h in historias:
        if h.get('state') != 'closed':
            continue
        merges = [data_iso(p['merged_at']) for p in prs if h['number'] in issues_citadas(p.get('body'))]
        if not merges:
            continue
        merge = min(merges)
        validos = [data_iso(e.get('created_at')) for e in _lista(gh, f"{base}/issues/{h['number']}/events?per_page=100")
                   if e.get('event') == 'labeled' and (e.get('label') or {}).get('name') == 'pronto-para-agente'
                   and (e.get('actor') or {}).get('login') == ARTHUR]
        validos = [d for d in validos if d is not None and d <= merge]
        if validos:
            horas.append((merge - max(validos)).total_seconds() / 3600)
    return float(median(horas)) if horas else None


def _homologacao_primeira(gh, base: str, prs: list[dict]) -> float | None:
    if not prs:
        return None
    de_primeira = 0
    for p in prs:
        eventos = _lista(gh, f"{base}/issues/{p['number']}/events?per_page=100")
        if not any(e.get('event') == 'labeled' and (e.get('label') or {}).get('name') == 'refazer'
                   for e in eventos):
            de_primeira += 1
    return de_primeira / len(prs)


def _bugs_escapados(gh, base: str, janela: _Janela, historias_do_marco: list[dict],
                    avisos: list[str]) -> int:
    conhecidas = {i['number']: i for i in historias_do_marco}
    bugs = _todas(gh, f'{base}/issues?state=all&since={janela.inicio_txt}&labels=bug&per_page=100', 'bugs', avisos)
    sem_ligacao = 0
    escapados = 0
    for b in bugs:
        nasceu = data_iso(b.get('created_at'))
        achado = _RELACIONADA.search(b.get('body') or '')
        if b.get('pull_request') or not janela.contem(nasceu):
            continue
        if not achado:
            sem_ligacao += 1
            continue
        n = int(achado.group(1))
        alvo = conhecidas.get(n)
        if alvo is None:  # aponta para issue de fora do marco: não conta e não avisa
            continue
        fechou = data_iso(alvo.get('closed_at'))
        if (nivel_de(alvo) == 'historia' and alvo.get('state') == 'closed'
                and (fechou is None or fechou <= nasceu)):
            escapados += 1
    if sem_ligacao:
        avisos.append(f'{sem_ligacao} bug(s) do marco sem a linha "Relacionada: #n": não entraram na conta.')
    return escapados


def _build_verde(gh, base: str, prs: list[dict]) -> float | None:
    verdes = avaliados = 0
    for p in prs:
        rodou = falhou = False
        for c in _lista(gh, f"{base}/pulls/{p['number']}/commits?per_page=100"):
            runs = (gh.get(f"{base}/commits/{c['sha']}/check-runs") or {}).get('check_runs') or []
            for r in runs:
                if r.get('name') == 'testes':
                    rodou = True
                    falhou = falhou or r.get('conclusion') in _FALHAS
        if rodou:  # PR sem nenhum check `testes` não entra na conta (sem dado)
            avaliados += 1
            verdes += 0 if falhou else 1
    return verdes / avaliados if avaliados else None


def _tentar(m: Metricas, nome: str, campos: tuple[str, ...], fn) -> None:
    try:
        valores = fn()
    except Exception as e:  # nunca levanta: a métrica fica "sem dados"
        m.avisos.append(f'Não consegui calcular {nome} ({type(e).__name__}: {e}).')
        return
    for campo, v in zip(campos, valores if len(campos) > 1 else (valores,)):
        setattr(m, campo, v)


def calcular(gh, marco: str) -> Metricas:
    """`marco` é a etiqueta do marco (por exemplo `marco-1`)."""
    m = Metricas(marco)
    base = f'repos/{gh.repo}'
    try:
        issues = [i for i in _todas(gh, f'{base}/issues?labels={marco}&state=all&per_page=100',
                                    'issues do marco', m.avisos) if 'pull_request' not in i]
        if not issues:
            m.avisos.append(f'Não achei issue com a etiqueta "{marco}".')
            return m
        janela = _janela(issues)
    except Exception as e:
        m.avisos.append(f'Não consegui ler o marco ({type(e).__name__}: {e}).')
        return m
    historias = _historias(issues)
    _tentar(m, 'a velocidade', ('historias_fechadas', 'pontos'), lambda: _velocidade(historias))
    _tentar(m, 'os bugs escapados', ('bugs_escapados',), lambda: _bugs_escapados(gh, base, janela, issues, m.avisos))
    try:
        prs = _prs_mesclados(gh, base, janela, {i['number'] for i in issues}, m.avisos)
    except Exception as e:
        m.avisos.append(f'Não consegui ler os PRs ({type(e).__name__}: {e}).')
        return m
    _tentar(m, 'o tempo de fluxo', ('fluxo_mediano_horas',), lambda: _fluxo(gh, base, historias, prs))
    _tentar(m, 'a homologação de primeira', ('homologacao_primeira',),
            lambda: _homologacao_primeira(gh, base, prs))
    _tentar(m, 'o build verde', ('build_verde',), lambda: _build_verde(gh, base, prs))
    return m


# ---- texto ----

def _seta(atual, anterior) -> str:
    return '↑' if atual > anterior else '↓' if atual < anterior else '='


def _linha(nome: str, texto: str | None, comparacao: str | None, tem_anterior: bool) -> str:
    if texto is None:
        return f'{nome}: sem dados'
    if not tem_anterior:
        return f'{nome}: {texto} (primeiro marco, sem comparação)'
    return f'{nome}: {texto} ({comparacao or "sem comparação"})'


def _pct(v):
    return None if v is None else f'{round(v * 100)}%'


def _h(v):
    return None if v is None else f'{v:.1f} h'.replace('.', ',')


def formatar(atual: Metricas, anterior: Metricas | None) -> str:
    tem = anterior is not None

    def cmp(campo, mostrar):
        a, b = getattr(atual, campo), getattr(anterior, campo) if tem else None
        if not tem or a is None or b is None:
            return None
        return f'{_seta(a, b)} antes: {mostrar(b)}'

    vel = None
    if atual.historias_fechadas is not None:
        vel = f'{atual.historias_fechadas} histórias, {atual.pontos} pontos'
    campo_vel = 'pontos' if tem and atual.pontos is not None and anterior.pontos is not None else 'historias_fechadas'
    linhas = [
        _linha('Velocidade', vel, cmp(campo_vel, lambda b: f'{b} ' + ('pontos' if campo_vel == 'pontos' else 'histórias')), tem),
        _linha('Tempo de fluxo (mediana)', _h(atual.fluxo_mediano_horas), cmp('fluxo_mediano_horas', _h), tem),
        _linha('Homologação de primeira', _pct(atual.homologacao_primeira),
               cmp('homologacao_primeira', _pct), tem),
        _linha('Bugs escapados', None if atual.bugs_escapados is None else str(atual.bugs_escapados),
               cmp('bugs_escapados', str), tem),
        _linha('Build verde', _pct(atual.build_verde), cmp('build_verde', _pct), tem),
    ]
    return '\n'.join(linhas + [f'Aviso: {a}' for a in atual.avisos])
