"""Progresso da sprint: barras e percentuais calculados do GitHub, só por leitura.

`coletar` lê o GitHub e devolve `Dados` (números já prontos); `montar_texto` é uma função pura
que transforma `Dados` em texto. `coletar` nunca lança: erro do GitHub vira `Dados.erro`.
"""
from dataclasses import dataclass, field

from tools.esteira.github import GitHubIndisponivel
from tools.esteira.pedidos import _canonico, ler_pedido, ler_respostas
from tools.esteira.regras import LABELS_MARCO, _labels, nivel_de

LARGURA_BARRA = 20
MAXIMO_NA_LISTA = 10
ETAPAS_ENTREGUES = frozenset({'testes-automaticos', 'homologacao', 'homologado', 'aprovado-arthur'})
ETAPAS_HOMOLOGADAS = frozenset({'homologado', 'aprovado-arthur'})
ETIQUETA_DECISAO = 'decisao'
FALHAS = frozenset({'failure', 'timed_out', 'cancelled', 'action_required', 'startup_failure', 'stale'})
OK = frozenset({'success', 'skipped', 'neutral'})


@dataclass
class Dados:
    # marco (etiqueta) -> (total de histórias, entregues, homologadas)
    marcos: dict[str, tuple[int, int, int]] = field(default_factory=dict)
    # marco -> histórias ainda não entregues (número, título)
    faltam: dict[str, list[tuple[int, str]]] = field(default_factory=dict)
    decisoes_total: int = 0
    decisoes_fechadas: int = 0
    decisoes_abertas: list[tuple[int, str, list[str] | None]] = field(default_factory=list)
    prs_total: int = 0
    prs_verdes: int = 0
    prs_pendentes: int = 0
    prs_falhando: list[tuple[int, str]] = field(default_factory=list)
    sprint_nome: str | None = None
    sprint_total: int = 0
    sprint_fechadas: int = 0
    avisos: list[str] = field(default_factory=list)
    erro: str | None = None
    pessoa: str | None = None


# ---- leitura ----

def _lista(gh, caminho: str) -> list:
    return gh.get(caminho) or []


def _sem_prs(itens: list) -> list[dict]:
    return [i for i in itens if 'pull_request' not in i]


def _nome_do_marco(etiqueta: str) -> str:
    return 'Marco ' + etiqueta.split('-', 1)[1]


def _historias(gh, base: str, d: Dados) -> None:
    itens = _sem_prs(_lista(gh, f'{base}/issues?labels=historia&state=all&per_page=100'))
    por_marco: dict[str, list[dict]] = {}
    for i in itens:
        if nivel_de(i) != 'historia':
            continue
        for marco in sorted(_labels(i) & LABELS_MARCO):
            por_marco.setdefault(marco, []).append(i)
    for marco in sorted(por_marco):
        historias = por_marco[marco]
        if not any(h.get('state') == 'open' for h in historias):
            continue  # marco sem história aberta não está em andamento
        fechada = lambda h: h.get('state') == 'closed'
        entregues = [h for h in historias if fechada(h) or _labels(h) & ETAPAS_ENTREGUES]
        homologadas = [h for h in historias if fechada(h) or _labels(h) & ETAPAS_HOMOLOGADAS]
        d.marcos[marco] = (len(historias), len(entregues), len(homologadas))
        d.faltam[marco] = [(h['number'], h.get('title', '')) for h in sorted(historias, key=lambda h: h['number'])
                           if h not in entregues]


def _quem_falta(gh, base: str, issue: dict) -> list[str] | None:
    pedido = ler_pedido(issue)
    if pedido is None:
        return None
    respostas = ler_respostas(_lista(gh, f"{base}/issues/{issue['number']}/comments?per_page=100"))
    quem_respondeu = {_canonico(r.pessoa, pedido.quem) for r in respostas if r.opcao.strip().upper() in pedido.opcoes}
    return [q for q in pedido.quem if q not in quem_respondeu]


def _decisoes(gh, base: str, d: Dados) -> None:
    itens = _sem_prs(_lista(gh, f'{base}/issues?labels={ETIQUETA_DECISAO}&state=all&per_page=100'))
    d.decisoes_total = len(itens)
    d.decisoes_fechadas = sum(1 for i in itens if i.get('state') == 'closed')
    for i in sorted((i for i in itens if i.get('state') == 'open'), key=lambda i: i['number']):
        d.decisoes_abertas.append((i['number'], i.get('title', ''), _quem_falta(gh, base, i)))


def _situacao_do_pr(gh, base: str, pr: dict) -> str:
    sha = (pr.get('head') or {}).get('sha')
    resposta = gh.get(f'{base}/commits/{sha}/check-runs') if sha else None
    verificacoes = (resposta or {}).get('check_runs') or []
    if any(v.get('status') == 'completed' and v.get('conclusion') in FALHAS for v in verificacoes):
        return 'falhando'
    if not verificacoes or any(v.get('status') != 'completed' for v in verificacoes):
        return 'pendente'  # pendente não conta como verde nem como falha
    return 'verde' if all(v.get('conclusion') in OK for v in verificacoes) else 'falhando'


def _prs(gh, base: str, d: Dados) -> None:
    prs = _lista(gh, f'{base}/pulls?state=open&per_page=100')
    d.prs_total = len(prs)
    for pr in sorted(prs, key=lambda p: p['number']):
        situacao = _situacao_do_pr(gh, base, pr)
        if situacao == 'verde':
            d.prs_verdes += 1
        elif situacao == 'pendente':
            d.prs_pendentes += 1
        else:
            d.prs_falhando.append((pr['number'], pr.get('title', '')))


def _sprint(gh, base: str, sprint: dict, d: Dados) -> None:
    nome = sprint.get('Milestone no GitHub') or (f"Sprint {sprint['Sprint']}" if sprint.get('Sprint') else None)
    d.sprint_nome = nome
    if not nome:
        return
    marco = next((m for m in _lista(gh, f'{base}/milestones?state=all&per_page=100') if m.get('title') == nome), None)
    if not marco:
        return
    itens = _sem_prs(_lista(gh, f"{base}/issues?milestone={marco['number']}&state=all&per_page=100"))
    d.sprint_total = len(itens)
    d.sprint_fechadas = sum(1 for i in itens if i.get('state') == 'closed')


def coletar(gh, sprint: dict, pessoa: str | None = None) -> Dados:
    """Lê o GitHub (só GET). Se a leitura das histórias falhar, o GitHub está fora: `erro`.
    Falha nas outras partes vira "sem dados" naquela parte e um aviso."""
    d = Dados(pessoa=pessoa)
    base = f'repos/{gh.repo}'
    try:
        _historias(gh, base, d)
    except (GitHubIndisponivel, KeyError, TypeError, ValueError, AttributeError) as e:
        d.erro = str(e) or 'sem resposta'
        d.marcos, d.faltam = {}, {}
        return d
    partes = (('as decisões', lambda: _decisoes(gh, base, d)),
              ('os PRs', lambda: _prs(gh, base, d)),
              ('a sprint', lambda: _sprint(gh, base, sprint, d)))
    for nome, ler in partes:
        try:
            ler()
        except (GitHubIndisponivel, KeyError, TypeError, ValueError, AttributeError) as e:
            d.avisos.append(f'Não consegui ler {nome} ({e or "sem resposta"}).')
            if nome == 'as decisões':
                d.decisoes_total = d.decisoes_fechadas = 0
                d.decisoes_abertas = []
            elif nome == 'os PRs':
                d.prs_total = d.prs_verdes = d.prs_pendentes = 0
                d.prs_falhando = []
            else:
                d.sprint_total = d.sprint_fechadas = 0
    return d


# ---- texto ----

def barra(feitos: int, total: int) -> str | None:
    """20 caracteres proporcionais. Nunca cheia sem estar completa, nunca vazia se já há algo."""
    if total <= 0:
        return None
    cheios = feitos * LARGURA_BARRA // total
    if feitos >= total:
        cheios = LARGURA_BARRA
    else:
        cheios = min(cheios, LARGURA_BARRA - 1)
        if feitos > 0:
            cheios = max(cheios, 1)
    return '█' * cheios + '░' * (LARGURA_BARRA - cheios)


def _percentual(feitos: int, total: int) -> int:
    pct = round(feitos * 100 / total)
    if feitos < total:
        pct = min(pct, 99)
        if feitos > 0:
            pct = max(pct, 1)
    return pct


def _linhas_de_barra(itens: list[tuple[str, int, int, str]]) -> list[str]:
    """Cada item: (rótulo, feitos, total, extra). Rótulos e números ficam alinhados em coluna."""
    largura = max(24, max(len(r) for r, _, _, _ in itens))
    contas = [f'{f} de {t}' for _, f, t, _ in itens if t > 0]
    largura_conta = max((len(c) for c in contas), default=0)
    linhas = []
    for rotulo, feitos, total, extra in itens:
        if total <= 0:
            linhas.append(f'{rotulo.ljust(largura)}  sem dados')
            continue
        conta = f'{feitos} de {total}'.rjust(largura_conta)
        pct = f'{_percentual(feitos, total)}%'.rjust(4)
        linha = f'{rotulo.ljust(largura)}  {barra(feitos, total)}  {conta}  {pct}'
        linhas.append(linha + (f'  {extra}' if extra else ''))
    return linhas


def _lista_curta(titulo: str, itens: list[str]) -> list[str]:
    linhas = ['', titulo] + [f'- {i}' for i in itens[:MAXIMO_NA_LISTA]]
    if len(itens) > MAXIMO_NA_LISTA:
        linhas.append(f'- e mais {len(itens) - MAXIMO_NA_LISTA}')
    return linhas


def _pendentes(n: int) -> str:
    return '' if not n else f'({n} pendente)' if n == 1 else f'({n} pendentes)'


def _quem(faltam: list[str] | None, pessoa: str | None) -> str:
    if not faltam:
        return ''
    nomes = ['você' if f == pessoa else f for f in faltam]
    return f" (falta: {', '.join(nomes)})"


def montar_texto(d: Dados) -> str:
    if d.erro:
        return f'GitHub indisponível ({d.erro}). Não consegui calcular o progresso agora; tente de novo depois.'
    itens: list[tuple[str, int, int, str]] = []
    for marco, (total, entregues, homologadas) in d.marcos.items():
        itens.append((f'Histórias do {_nome_do_marco(marco)}', entregues, total, ''))
    if not d.marcos:
        itens.append(('Histórias do marco', 0, 0, ''))
    for marco, (total, _, homologadas) in d.marcos.items():
        itens.append((f'Homologação do {_nome_do_marco(marco)}', homologadas, total, ''))
    itens.append(('Decisões', d.decisoes_fechadas, d.decisoes_total, ''))
    itens.append(('PRs com testes verdes', d.prs_verdes, d.prs_total, _pendentes(d.prs_pendentes)))
    itens.append((d.sprint_nome or 'Sprint atual', d.sprint_fechadas, d.sprint_total, ''))
    linhas = _linhas_de_barra(itens)
    for marco, faltam in d.faltam.items():
        if faltam:
            linhas += _lista_curta(f'Falta entregar ({_nome_do_marco(marco)})', [f'#{n} {t}' for n, t in faltam])
    if d.decisoes_abertas:
        linhas += _lista_curta('Esperando decisão', [f'#{n} {t}{_quem(q, d.pessoa)}' for n, t, q in d.decisoes_abertas])
    if d.prs_falhando:
        linhas += _lista_curta('PRs com teste falhando', [f'#{n} {t}' for n, t in d.prs_falhando])
    linhas += [''] + [f'Aviso: {a}' for a in d.avisos] if d.avisos else []
    return '\n'.join(linhas)
