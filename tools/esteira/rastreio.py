"""Rastrear: do porquê (hipótese) até a prova (PR, testes, homologação). Só leitura."""
import re

from tools.esteira.homologacao import ler_homologacoes
from tools.esteira.regras import issues_citadas, nivel_de, prioridade_de, suite_verde, tamanho_de

NOMES = {'epico': 'Épico', 'historia': 'História', 'tarefa': 'Tarefa'}
_HIPOTESE = re.compile(r'^\s*Hipótese:\s*#(\d+)', re.I | re.M)
_CODIGO = re.compile(r'^\s*(H-\d+)\b[\s:·\-–—]*(.*)$')


def rastrear(gh, numero: int) -> str:
    """Árvore do item: hipótese, pais, filhos, PRs, testes e homologação. Nunca levanta."""
    try:
        return _rastrear(gh, numero)
    except Exception as e:  # leitura nunca quebra a sessão
        return f'GitHub indisponível ({e}).'


def _rastrear(gh, numero: int) -> str:
    base = f'repos/{gh.repo}'
    item = gh.get(f'{base}/issues/{numero}')
    if not item:
        return f'Não encontrei a issue #{numero}.'
    avisos: list[str] = []
    por_numero, filhos, pais = _varrer_pais(gh, base, avisos)
    por_numero[numero] = item

    caminho = [numero]  # do item até a raiz
    while caminho[-1] in pais and pais[caminho[-1]] not in caminho:
        caminho.append(pais[caminho[-1]])
    raiz = caminho[-1]

    linhas = [_linha_hipotese(gh, base, [por_numero[n] for n in caminho if n in por_numero], avisos)]
    prs = _prs(gh, base, avisos)
    sob_historia = any(nivel_de(por_numero.get(n, {})) == 'historia' for n in caminho)
    _descer(gh, base, linhas, por_numero, filhos, prs, avisos, raiz, numero, caminho, '', True, sob_historia)
    return '\n'.join([f'Aviso: {a}' for a in avisos] + linhas)


def _varrer_pais(gh, base: str, avisos: list[str]):
    """Mapa de issues, filhos e pais, olhando as sub_issues de cada épico e história (abertos ou fechados)."""
    por_numero: dict[int, dict] = {}
    filhos: dict[int, list[int]] = {}
    pais: dict[int, int] = {}
    try:
        todas = [i for i in gh.get(f'{base}/issues?state=all&per_page=100') or [] if 'pull_request' not in i]
        por_numero = {i['number']: i for i in todas}
        for i in todas:
            if nivel_de(i) in ('epico', 'historia'):
                for f in gh.get(f"{base}/issues/{i['number']}/sub_issues?per_page=100") or []:
                    por_numero.setdefault(f['number'], f)
                    filhos.setdefault(i['number'], []).append(f['number'])
                    pais[f['number']] = i['number']
    except Exception as e:
        avisos.append(f'não consegui ver a que épico ou história o item pertence ({e}).')
        filhos, pais = {}, {}
    return por_numero, filhos, pais


def _linha_hipotese(gh, base: str, cadeia: list[dict], avisos: list[str]) -> str:
    """Primeira linha `Hipótese: #n` do item para cima (a mais próxima vale)."""
    for i in cadeia:
        m = _HIPOTESE.search(i.get('body') or '')
        if not m:
            continue
        n = int(m.group(1))
        try:
            h = gh.get(f'{base}/issues/{n}')
        except Exception:
            h = None
        if not h:
            return f'Hipótese: #{n} (não consegui ler)'
        titulo = (h.get('title') or '').strip()
        c = _CODIGO.match(titulo)
        return f'Hipótese {c.group(1)} · #{n} {c.group(2)}'.rstrip() if c else f'Hipótese · #{n} {titulo}'
    return 'Hipótese: nenhuma ligada'


def _prs(gh, base: str, avisos: list[str]) -> list[dict]:
    try:
        return gh.get(f'{base}/pulls?state=all&per_page=100') or []
    except Exception as e:
        avisos.append(f'não consegui listar os PRs ({e}).')
        return []


def _texto_do_item(i: dict, numero: int) -> str:
    nivel = nivel_de(i)
    partes = [f"{NOMES.get(nivel, 'Item')} #{numero}  {i.get('title', '')}"]
    for extra in (prioridade_de(i), tamanho_de(i)):
        if extra:
            partes.append(extra)
    if nivel in ('tarefa', None) or i.get('state') == 'closed':
        partes.append('fechada' if i.get('state') == 'closed' else 'aberta')
    return ' · '.join(partes)


def _descer(gh, base, linhas, por_numero, filhos, prs, avisos, n, alvo, caminho, prefixo, ultimo,
            sob_historia, primeiro=True):
    i = por_numero.get(n, {'number': n})
    conector = '└─ ' if ultimo else '├─ '
    linhas.append(f'{prefixo}{conector}{_texto_do_item(i, n)}')
    sub = prefixo + ('   ' if ultimo else '│  ')
    todos = filhos.get(n, [])
    # no caminho para o item, só o ramo do item; na história e abaixo do item, todos os filhos
    if n in caminho and n != alvo and nivel_de(i) != 'historia':
        todos = [f for f in todos if f in caminho]
    for k, f in enumerate(todos):
        _descer(gh, base, linhas, por_numero, filhos, prs, avisos, f, alvo, caminho, sub,
                k == len(todos) - 1, sob_historia)
    if nivel_de(i) == 'historia' or (n == alvo and not sob_historia):
        for pr in prs:
            if n in issues_citadas(pr.get('body')):
                linhas.append(f'{sub}{_linha_pr(gh, base, pr, avisos)}')


def _linha_pr(gh, base: str, pr: dict, avisos: list[str]) -> str:
    n = pr['number']
    citadas = ', '.join(f'#{c}' for c in issues_citadas(pr.get('body')))
    partes = [f'PR #{n} (Closes {citadas})']
    if pr.get('merged_at'):
        partes.append('mesclado')
    elif pr.get('state') == 'closed':
        partes.append('fechado sem mesclar')
    sha = (pr.get('head') or {}).get('sha') or ''
    try:
        runs = (gh.get(f'{base}/commits/{sha}/check-runs') or {}).get('check_runs') or []
        partes.append('testes: verde' if suite_verde(runs) else 'testes: não verde')
    except Exception:
        partes.append('testes: desconhecido')
    try:
        ultimas = {}
        for h in ler_homologacoes(gh.get(f'{base}/issues/{n}/comments?per_page=100') or []):
            ultimas[h.pessoa] = h  # a última de cada pessoa vale
        if ultimas:
            texto = '; '.join(f'{h.pessoa} {h.veredito} (versão {h.sha[:7] or "desconhecida"})'
                              for h in ultimas.values())
        else:
            texto = 'nenhuma'
        partes.append(f'homologação: {texto}')
    except Exception:
        partes.append('homologação: desconhecida')
    return ' · '.join(partes)
