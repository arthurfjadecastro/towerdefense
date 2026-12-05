"""Painel de leitura: estado da sprint, o que espera cada pessoa e o menu dinâmico.

Só lê (nunca escreve no GitHub). `coletar` nunca lança: se o GitHub falhar,
devolve um painel utilizável com `erro` preenchido.
"""
import re
from dataclasses import dataclass, field
from datetime import date
from pathlib import Path

from tools.esteira.github import GitHubIndisponivel, GitHubLento
from tools.esteira.homologacao import ler_homologacoes
from tools.esteira.pedidos import Pedido, Resposta, _canonico, dependencias, estado, ler_pedido, ler_respostas
from tools.esteira.regras import (ARTHUR, JOHN, LABELS_RESTRITOS, POSITIVOS,
                                  Homologacao, Problema, chave_prioridade, issues_citadas,
                                  label_valido, nivel_de, origem_do_pr, prioridade_de,
                                  problemas_estruturais)


def ler_sprint(caminho: str, hoje: date | None = None) -> dict:
    try:
        texto = Path(caminho).read_text(encoding='utf-8')
    except OSError:
        return {}
    m = re.search(r'^## Sprint atual\s*$(.*?)(?=^## |\Z)', texto, re.M | re.S)
    if not m:
        return {}
    campos = dict(re.findall(r'^- ([^:\n]+):\s*(.+)$', m.group(1), re.M))
    datas = re.findall(r'\d{4}-\d{2}-\d{2}', campos.get('Datas', ''))
    if len(datas) == 2:
        try:
            ini, fim = (date.fromisoformat(d) for d in datas)
        except ValueError:
            return campos
        hoje = hoje or date.today()
        total = (fim - ini).days + 1
        campos['_dia'] = max(0, min(total, (hoje - ini).days + 1))
        campos['_total'] = total
        campos['_restam'] = (fim - hoje).days
    return campos


@dataclass
class Painel:
    pessoa: str
    local: bool
    sprint: dict
    issues_sprint: list[dict] = field(default_factory=list)
    prs: list[dict] = field(default_factory=list)
    homologacoes: dict[int, list[Homologacao]] = field(default_factory=dict)
    alertas: list[str] = field(default_factory=list)
    link_dia: str | None = None
    ultimo_build: dict | None = None
    erro: str | None = None
    abertas: list[dict] = field(default_factory=list)  # todas as issues abertas (sem PRs)
    pais: dict[int, int | None] = field(default_factory=dict)  # filho -> pai
    problemas: list[Problema] = field(default_factory=list)
    validacao_completa: bool = True
    pedidos: list[tuple[Pedido, str, str | None]] = field(default_factory=list)  # (pedido, estado, opção)
    pedido_dados: dict[int, dict] = field(default_factory=dict)  # número -> {'issue', 'respostas'}
    hoje: date | None = None  # para os testes; None = hoje de verdade


@dataclass
class Item:
    texto: str
    link: str
    chave: tuple = (-1, 0)  # alertas (-1) vêm antes; depois, prioridade e número


def _labels(x: dict) -> set[str]:
    return {l.get('name', '') for l in x.get('labels', [])}


def coletar(gh, pessoa: str, local: bool, sprint: dict) -> Painel:
    p = Painel(pessoa=pessoa, local=local, sprint=sprint)
    base = f'repos/{gh.repo}'
    try:
        _coletar(gh, base, p)
    except GitHubIndisponivel as e:
        p.erro = str(e) or 'sem resposta'
    except (KeyError, TypeError, ValueError, AttributeError) as e:
        p.erro = f'resposta inesperada do GitHub ({e})'
    return p


def _coletar(gh, base: str, p: Painel) -> None:
    runs = gh.get(f'{base}/actions/workflows/jogo.yml/runs?per_page=1&branch=main') or {}
    lista = runs.get('workflow_runs') or []
    p.ultimo_build = lista[0] if lista else None
    pages = gh.get(f'{base}/pages')
    p.link_dia = (pages or {}).get('html_url')

    titulo = p.sprint.get('Milestone no GitHub') or (
        f"Sprint {p.sprint['Sprint']}" if p.sprint.get('Sprint') else None)
    marcos = gh.get(f'{base}/milestones') or []
    marco = next((m for m in marcos if m.get('title') == titulo), None)
    if marco:
        itens = gh.get(f"{base}/issues?milestone={marco['number']}&state=all&per_page=100") or []
        p.issues_sprint = [i for i in itens if 'pull_request' not in i]

    p.prs = gh.get(f'{base}/pulls?state=open&per_page=100') or []
    for pr in p.prs:
        n = pr['number']
        pr['_origem'] = origem_do_pr(gh.get(f'{base}/pulls/{n}/commits?per_page=100') or [],
                                     autor_pr=(pr.get('user') or {}).get('login'))
        avisos: list[str] = []
        p.homologacoes[n] = ler_homologacoes(gh.get(f'{base}/issues/{n}/comments?per_page=100') or [], avisos)
        _avisar(p, avisos, n)

    _pedidos(gh, base, p)
    for i in p.issues_sprint:
        if (i.get('state') == 'open' and 'decisao' in _labels(i)
                and i['number'] not in numeros_de_pedidos(p)):
            cs = gh.get(f"{base}/issues/{i['number']}/comments?per_page=100") or []
            i['_ultimo_comentario'] = (cs[-1].get('body') or '') if cs else ''

    _alertas_de_labels(gh, base, p)
    _validar(gh, base, p)


def _avisar(p: Painel, avisos: list[str], numero: int) -> None:
    """Comentários de conta fora da equipe (R3) viram alerta, com o número do item."""
    p.alertas += [f'{a.rstrip(".")} no #{numero}' for a in avisos]


def numeros_de_pedidos(p: Painel) -> set[int]:
    """Issues `decisao` com as seções do pedido, lidas só dos corpos já buscados (sem chamada extra)."""
    return {i['number'] for i in p.issues_sprint + p.abertas
            if 'number' in i and 'decisao' in _labels(i) and ler_pedido(i) is not None}


def _pedidos(gh, base: str, p: Painel) -> None:
    """Issues `decisao` abertas com as seções do pedido: lê as respostas e calcula o estado.

    As sem seções ficam de fora (seguem a heurística antiga). Se o prazo acabar, o painel avisa.
    """
    try:
        for i in gh.get(f'{base}/issues?labels=decisao&state=open&per_page=100') or []:
            if 'pull_request' in i:
                continue
            pedido = ler_pedido(i)
            if pedido is None:
                continue
            cs = gh.get(f"{base}/issues/{i['number']}/comments?per_page=100") or []
            avisos: list[str] = []
            respostas = ler_respostas(cs, avisos)
            _avisar(p, avisos, pedido.numero)
            est, opcao, _ = estado(pedido, respostas, fechado=False, registrado=False)
            p.pedidos.append((pedido, est, opcao))
            p.pedido_dados[pedido.numero] = {'issue': i, 'respostas': respostas}
    except GitHubLento:
        p.validacao_completa = False


def _validar(gh, base: str, p: Painel) -> None:
    """Issues abertas (com ou sem milestone), mapa de pais e problemas de estrutura.

    Se o prazo de leitura acabar no meio, a validação é pulada e o painel avisa.
    """
    try:
        itens = gh.get(f'{base}/issues?state=open&per_page=100') or []
        p.abertas = [i for i in itens if 'pull_request' not in i]
        pais: dict[int, int | None] = {}
        for i in p.abertas:
            if nivel_de(i) in ('epico', 'historia'):
                for filho in gh.get(f"{base}/issues/{i['number']}/sub_issues?per_page=100") or []:
                    pais[filho['number']] = i['number']
        p.pais = pais
        p.problemas = problemas_estruturais(p.abertas, pais, isentos_p0=numeros_de_pedidos(p))
    except GitHubLento:
        p.validacao_completa = False
        p.problemas = []


def _alertas_de_labels(gh, base: str, p: Painel) -> None:
    """Labels restritos em qualquer item aberto (da sprint ou não): quem colocou por último?"""
    eventos: dict[int, list] = {}
    for label in sorted(LABELS_RESTRITOS):
        for x in gh.get(f'{base}/issues?labels={label}&state=open&per_page=100') or []:
            n = x['number']
            if n not in eventos:
                eventos[n] = gh.get(f'{base}/issues/{n}/events?per_page=100') or []
            marcados = [e for e in eventos[n] if e.get('event') == 'labeled'
                        and (e.get('label') or {}).get('name') == label]
            if not marcados:
                continue
            quem = (marcados[-1].get('actor') or {}).get('login') or '?'
            via_nao = False
            if label == 'refazer' and quem != ARTHUR:
                # `refazer` legítimo: veio de um "não homologo" registrado pela mesma conta
                hs = p.homologacoes.get(n)
                if hs is None:
                    hs = ler_homologacoes(gh.get(f'{base}/issues/{n}/comments?per_page=100') or [])
                via_nao = any(h.veredito == 'nao' and h.autor_login == quem for h in hs)
            if not label_valido(label, quem, via_veredito_nao=via_nao):
                p.alertas.append(f'Label {label} no #{n} foi colocado por {quem} e será ignorado')


def _citado(texto: str, pessoa: str) -> bool:
    nome, login = (('Arthur', ARTHUR) if pessoa == 'Arthur' else ('John', JOHN))
    return bool(re.search(rf'@{login}\b|\b{nome}\b', texto or '', re.I))


def _sem_homologacao_do_arthur(p: Painel, pr: dict) -> bool:
    hs = p.homologacoes.get(pr['number'], [])
    versao = (pr.get('head') or {}).get('sha')  # homologação de versão anterior não conta
    return not any(h.pessoa == 'Arthur' and h.veredito in POSITIVOS and versao and h.sha == versao
                   for h in hs)


def _prs_do_john_esperando(p: Painel) -> list[dict]:
    return [pr for pr in p.prs
            if pr.get('_origem') == 'john' and _sem_homologacao_do_arthur(p, pr)]


def _tem_criterios(corpo: str) -> bool:
    from tools.esteira.homologacao import criterios_da_issue
    try:
        criterios_da_issue(corpo)
        return True
    except ValueError:
        return False


def _por_numero(p: Painel) -> dict[int, dict]:
    return {i['number']: i for i in p.issues_sprint + p.abertas if 'number' in i}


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
    """A lista de issues abertas veio inteira (sem erro nem prazo estourado)."""
    return p.validacao_completa and not p.erro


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
    for i in _por_numero(p).values():  # da sprint e as abertas: a lista de abertas pode ter falhado
        if (i.get('state', 'open') == 'open' and nivel_de(i) == 'historia'
                and 'pronto-para-agente' in _labels(i)):
            for n in bloqueios(p, i):
                out.append(f"#{i['number']} {i.get('title', '')}: autorizada, mas depende de #{n}, {situacao}")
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
    return _alertas_de_pedidos_parados(p) + _alertas_de_dependencia(p)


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
        link = (p.pedido_dados.get(pedido.numero, {}).get('issue') or {}).get('html_url', '')
        titulo = pedido.titulo or f'#{pedido.numero}'
        if est == 'em conflito' and p.pessoa in ('Arthur', 'John'):
            itens.append(Item(f'Em conflito: #{pedido.numero} {titulo}', link))
        elif est == 'pronto para registrar' and _canonico(p.pessoa, pedido.quem):
            itens.append(Item(f'Pronto para registrar: #{pedido.numero} {titulo}', link))
        elif est == 'aguardando' and _ainda_nao_respondeu(p, pedido):
            texto = f"{_curto(titulo, 60)} · responda: {', '.join(pedido.opcoes)}"
            if pedido.recomendacao:
                texto += f' · recomendação: {_recomendacao(pedido)}'
            itens.append(Item(texto, link))
    return itens


def esperando(p: Painel) -> list[Item]:
    itens = _esperando(p)
    alertas = [Item(a, '', (-1, 0)) for a in alertas_de_problemas(p) + alertas_extras(p)]
    if p.pessoa == 'Arthur':
        alertas = [Item(a, '', (-1, 0)) for a in p.alertas] + alertas
    return _itens_de_pedidos(p) + alertas + sorted(itens, key=lambda x: x.chave)


def _esperando(p: Painel) -> list[Item]:
    itens: list[Item] = []
    abertas = [i for i in p.issues_sprint if i.get('state') == 'open']
    if p.pessoa == 'Arthur':
        for pr in _prs_do_john_esperando(p):
            itens.append(Item(f"PR do John para revisar: #{pr['number']} {pr.get('title', '')}",
                              pr.get('html_url', ''), _chave_do_pr(p, pr)))
        for pr in p.prs:
            if 'homologacao' in _labels(pr) and pr.get('_origem') != 'john':
                itens.append(Item(f"Para homologar: #{pr['number']} {pr.get('title', '')}",
                                  pr.get('html_url', ''), _chave_do_pr(p, pr)))
        for i in abertas:
            if i['number'] in numeros_de_pedidos(p):
                continue
            if 'decisao' in _labels(i) and _citado(i.get('_ultimo_comentario', ''), 'Arthur'):
                itens.append(Item(f"Decisão pedida a você: #{i['number']} {i.get('title', '')}",
                                  i.get('html_url', ''), chave_prioridade(i)))
            if ('refinando' in _labels(i) and nivel_de(i) in ('historia', None)
                    and _tem_criterios(i.get('body') or '') and not bloqueios(p, i)):
                itens.append(Item(f"Pronta para autorizar: #{i['number']} {i.get('title', '')}",
                                  i.get('html_url', ''), chave_prioridade(i)))
    elif p.pessoa == 'John':
        for i in abertas:
            if i['number'] in _pedidos_lidos_do_john(p):
                continue  # aparecem pelo estado do pedido (responder, registrar, conflito), não por atribuição
            if JOHN in [a.get('login') for a in i.get('assignees', [])]:
                itens.append(Item(f"Atribuída a você: #{i['number']} {i.get('title', '')}",
                                  i.get('html_url', ''), chave_prioridade(i)))
            elif (i['number'] not in numeros_de_pedidos(p) and 'decisao' in _labels(i)
                  and _citado(i.get('_ultimo_comentario', ''), 'John')):
                itens.append(Item(f"Decisão pedida a você: #{i['number']} {i.get('title', '')}",
                                  i.get('html_url', ''), chave_prioridade(i)))
        for pr in p.prs:
            if pr.get('_origem') == 'john' and 'refazer' in _labels(pr):
                itens.append(Item(f"Seu PR precisa de ajustes: #{pr['number']} {pr.get('title', '')}",
                                  pr.get('html_url', ''), _chave_do_pr(p, pr)))
    return itens


def _para_testar(p: Painel) -> bool:
    return bool(p.link_dia) or any('homologacao' in _labels(pr) for pr in p.prs)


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
    menu += ['O que está comigo', 'Andamento completo', 'Como estamos na sprint (barras de progresso)',
             'Adicionar algo novo']
    if p.sprint.get('Etapa') == 'revisão' or p.sprint.get('_restam', 0) < 0:
        menu.append('Fechar a sprint')
    menu.append('Gestão (riscos, decisões, roadmap, sprint)')
    if p.pessoa == 'Arthur' and p.local:
        menu.append('Ver o que o PC está fazendo')
    menu.append('Ajuda')
    return menu


def _curto(titulo: str, limite: int = 40) -> str:
    return titulo if len(titulo) <= limite else titulo[:limite - 1].rstrip() + '…'


def renderizar(p: Painel) -> str:
    s = p.sprint
    cab = f'Olá, {p.pessoa}'
    if s.get('Sprint'):
        cab += f" · Sprint {s['Sprint']}"
        if '_dia' in s:
            cab += f", dia {s['_dia']} de {s['_total']}"
    if s.get('Marco'):
        cab += f" · Marco {s['Marco']}"
    linhas = [cab]
    if p.erro:
        linhas.append(f'ALERTA             GitHub indisponível ({p.erro}); mostrando só o que está salvo aqui')
    p0 = sorted((i for i in p.abertas if prioridade_de(i) == 'P0'), key=chave_prioridade)
    if p0:
        titulos = '; '.join(_curto(i.get('title', '')) for i in p0)
        linhas.append(f'P0 ABERTOS  {len(p0)}: {titulos}')
    if not p.validacao_completa:
        linhas.append('ALERTA             Validação incompleta (GitHub lento)')
    if p.link_dia:
        linhas.append(f'NOVO PARA TESTAR   {p.link_dia}')
    for pr in p.prs:
        if 'homologacao' in _labels(pr):
            linhas.append(f"NOVO PARA TESTAR   #{pr['number']} {pr.get('title', '')} → {pr.get('html_url', '')}")
    itens = esperando(p)
    if itens:
        resumo = '; '.join(i.texto for i in itens[:3]) + ('…' if len(itens) > 3 else '')
        linhas.append(f'ESPERANDO VOCÊ     {len(itens)} itens: {resumo}')
    total = len(p.issues_sprint)
    if total:
        fechados = sum(1 for i in p.issues_sprint if i.get('state') == 'closed')
        ritmo = 'no ritmo'
        # regra do docs/ROADMAP.md: passou da metade da sprint e menos de um terço dos itens fechou
        if s.get('_total') and s.get('_dia', 0) * 2 > s['_total'] and fechados * 3 < total:
            ritmo = 'atrasado'
        linhas.append(f'ANDAMENTO          {fechados} de {total} · {ritmo}')
    if p.ultimo_build and p.ultimo_build.get('conclusion') == 'failure':
        linhas.append('ALERTA             build quebrado')
    for a in p.alertas + alertas_de_problemas(p) + alertas_extras(p):
        linhas.append(f'ALERTA             {a}')
    linhas.append('')
    linhas += [f'{n}. {o}' for n, o in enumerate(montar_menu(p), 1)]
    return '\n'.join(linhas)
