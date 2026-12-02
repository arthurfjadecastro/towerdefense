"""Configuração idempotente do GitHub: labels, milestone da sprint e proteção do main."""
from tools.esteira.regras import LABELS_ETAPA, LABELS_MARCO, LABELS_SINAL, LABELS_TIPO

CORES = {'etapa': '1d76db', 'tipo': 'fbca04', 'marco': '5319e7', 'sinal': 'd93f0b'}
PROTECAO = {
    'required_status_checks': {'strict': False, 'contexts': ['testes']},
    'enforce_admins': False,
    'required_pull_request_reviews': {
        'required_approving_review_count': 1,
        'require_code_owner_reviews': True,
    },
    'restrictions': None,
    'allow_force_pushes': False,
}


def _labels_com_cor() -> list[tuple[str, str]]:
    grupos = [('etapa', LABELS_ETAPA), ('tipo', LABELS_TIPO), ('marco', LABELS_MARCO), ('sinal', LABELS_SINAL)]
    return [(n, CORES[k]) for k, conj in grupos for n in sorted(conj)]


def configurar(gh, sprint: str, vencimento: str, aplicar: bool) -> list[str]:
    base = f'repos/{gh.repo}'
    acoes: list[str] = []

    existentes = {l.get('name') for l in gh.get(f'{base}/labels?per_page=100') or []}
    for nome, cor in _labels_com_cor():
        if nome in existentes:
            acoes.append(f'Label {nome} já existe')
        else:
            acoes.append(f'Criar label {nome}')
            if aplicar:
                gh.post(f'{base}/labels', {'name': nome, 'color': cor})

    marcos = {m.get('title') for m in gh.get(f'{base}/milestones?state=all&per_page=100') or []}
    if sprint in marcos:
        acoes.append(f'Milestone {sprint} já existe')
    else:
        acoes.append(f'Criar milestone {sprint} com vencimento {vencimento}')
        if aplicar:
            gh.post(f'{base}/milestones', {'title': sprint, 'due_on': f'{vencimento}T23:59:59Z'})

    if gh.get(f'{base}/branches/main') is None:
        acoes.append('Proteção do main será aplicada depois que o main existir')
    else:
        acoes.append('Proteger main: 1 aprovação do dono do código, testes verdes, admin pode furar')
        if aplicar:
            gh.put(f'{base}/branches/main/protection', PROTECAO)
    return acoes
