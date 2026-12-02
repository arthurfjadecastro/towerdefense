"""Ações de escrita da esteira: registrar algo novo e aprovar um PR."""
from tools.esteira.github import GitHubIndisponivel
from tools.esteira.homologacao import ler_homologacoes
from tools.esteira.regras import ARTHUR, LABELS_TIPO, origem_do_pr, pode_fazer_merge, suite_verde

LABEL_APROVADO = 'aprovado-arthur'
MARCADO = 'Marcado; o PC fará o merge quando tudo estiver ok'


def criar_issue(gh, tipo: str, titulo: str, descricao: str, criterios: list[str],
                futuro: bool, autor: str) -> dict:
    if tipo not in LABELS_TIPO:
        raise ValueError(f'Tipo inválido: {tipo}. Use um destes: {", ".join(sorted(LABELS_TIPO))}.')
    itens = '\n'.join(f'- [ ] {c}' for c in criterios) if criterios else 'a definir no refinamento'
    corpo = (f'## Descrição\n{descricao}\n\n## Critérios de aceite\n{itens}\n\n'
             f'Registrado por: {autor}\n')
    r = gh.post(f'repos/{gh.repo}/issues',
                {'title': titulo, 'body': corpo, 'labels': [tipo, 'futuro' if futuro else 'entrada']})
    return {'numero': r['number'], 'url': r['html_url']}


def quem_aprovou(gh, pr: int, labels_atuais: set[str] | None = None) -> str | None:
    """Autor do último evento `labeled` de aprovado-arthur, se o label ainda está no PR."""
    base = f'repos/{gh.repo}'
    if labels_atuais is None:
        dados = gh.get(f'{base}/pulls/{pr}') or {}
        labels_atuais = {l.get('name') for l in dados.get('labels', [])}
    if LABEL_APROVADO not in labels_atuais:
        return None
    autor = None
    for e in gh.get(f'{base}/issues/{pr}/events?per_page=100') or []:
        if e.get('event') == 'labeled' and (e.get('label') or {}).get('name') == LABEL_APROVADO:
            autor = (e.get('actor') or {}).get('login')
    return autor


def aprovar(gh, pr: int, pessoa: str, local: bool) -> str:
    if pessoa != 'Arthur':
        return 'Só o Arthur pode aprovar.'
    base = f'repos/{gh.repo}'
    if not local:
        gh.post(f'{base}/issues/{pr}/labels', {'labels': [LABEL_APROVADO]})
        return MARCADO
    dados = gh.get(f'{base}/pulls/{pr}')
    if not dados:
        return f'Não encontrei o PR #{pr}.'
    sha = (dados.get('head') or {}).get('sha', '')
    runs = (gh.get(f'{base}/commits/{sha}/check-runs') or {}).get('check_runs', [])
    commits = gh.get(f'{base}/pulls/{pr}/commits?per_page=100') or []
    comentarios = gh.get(f'{base}/issues/{pr}/comments?per_page=100') or []
    labels = {l.get('name') for l in dados.get('labels', [])}
    ok, motivo = pode_fazer_merge(origem_do_pr(commits), ler_homologacoes(comentarios),
                                  quem_aprovou(gh, pr, labels), suite_verde(runs))
    if not ok:
        return f'Ainda não dá para fazer o merge: {motivo}.'
    try:
        gh.put(f'{base}/pulls/{pr}/merge', {'merge_method': 'squash'})
    except GitHubIndisponivel as e:
        return f'O GitHub não aceitou o merge ({e}). Nada foi alterado.'
    return f'Merge feito: {dados.get("html_url", "")}'
