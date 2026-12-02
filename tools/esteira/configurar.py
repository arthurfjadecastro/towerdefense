"""Configuração idempotente do GitHub: labels, milestone da sprint, proteção do main e limite de interação."""
from tools.esteira.github import GitHubIndisponivel
from tools.esteira.regras import (LABELS_ETAPA, LABELS_MARCO, LABELS_NIVEL, LABELS_PRIORIDADE,
                                  LABELS_SINAL, LABELS_TAMANHO, LABELS_TIPO)

CORES = {'etapa': '1d76db', 'tipo': 'fbca04', 'marco': '5319e7', 'sinal': 'd93f0b',
         'nivel': '0e8a16', 'decisao': '0e8a16', 'prioridade': 'b60205', 'tamanho': 'c5def5'}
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
LIMITE_INTERACAO = {'limit': 'collaborators_only', 'expiry': 'six_months'}
AVISO_SEM_LIMITE = ('Limite de interação indisponível (o GitHub recusou: falta permissão de administrador '
                    'ou o recurso não existe); o resto foi configurado.')
AVISO_SEM_PLANO = ('Proteção do main indisponível neste repositório (o GitHub exige repositório público '
                   'ou plano Pro); o resto foi configurado.')


def _labels_com_cor() -> list[tuple[str, str]]:
    grupos = [('etapa', LABELS_ETAPA), ('tipo', LABELS_TIPO), ('marco', LABELS_MARCO), ('sinal', LABELS_SINAL),
              ('nivel', LABELS_NIVEL), ('prioridade', LABELS_PRIORIDADE), ('tamanho', LABELS_TAMANHO),
              ('decisao', frozenset({'decidido'}))]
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

    _protecao(gh, base, aplicar, acoes)
    _limite_de_interacao(gh, base, aplicar, acoes)
    return acoes


def _protecao(gh, base: str, aplicar: bool, acoes: list[str]) -> None:
    if gh.get(f'{base}/branches/main') is None:
        acoes.append('Proteção do main será aplicada depois que o main existir')
        return
    try:
        atual = gh.get(f'{base}/branches/main/protection')
    except GitHubIndisponivel as erro:
        if not _sem_plano(erro):
            raise
        acoes.append(AVISO_SEM_PLANO)
        return
    if atual is None:
        acoes.append('Proteger main: 1 aprovação do dono do código, testes verdes, admin pode furar')
    elif _protecao_confere(atual):
        acoes.append('Proteção do main já configurada')
        return
    else:
        acoes.append('Proteção do main será atualizada para o combinado')
    if aplicar:
        try:
            gh.put(f'{base}/branches/main/protection', PROTECAO)
        except GitHubIndisponivel as erro:
            if not _sem_plano(erro):
                raise
            acoes.pop()
            acoes.append(AVISO_SEM_PLANO)


def _limite_de_interacao(gh, base: str, aplicar: bool, acoes: list[str]) -> None:
    """Repositório público: só colaboradores comentam e abrem issues e PRs (R3, revisão final do Plano 1.3)."""
    repo = gh.get(base)
    privado = repo.get('private') if isinstance(repo, dict) else None
    if privado is True:
        acoes.append('Limite de interação: não se aplica a repositório privado')
        return
    if privado is not False:
        acoes.append('Limite de interação: não consegui conferir se o repositório é público; nada foi alterado')
        return
    try:
        atual = gh.get(f'{base}/interaction-limits') or {}
    except GitHubIndisponivel as erro:
        if not _recusado(erro):
            raise
        acoes.append(AVISO_SEM_LIMITE)
        return
    if isinstance(atual, dict) and atual.get('limit') == LIMITE_INTERACAO['limit']:
        acoes.append('Limite de interação já configurado (só colaboradores)')
        return
    acoes.append('Limitar interação a colaboradores por seis meses (repositório público)')
    if aplicar:
        try:
            gh.put(f'{base}/interaction-limits', LIMITE_INTERACAO)
        except GitHubIndisponivel as erro:
            if not _recusado(erro):
                raise
            acoes.pop()
            acoes.append(AVISO_SEM_LIMITE)


def _recusado(erro: Exception) -> bool:
    return 'HTTP 403' in str(erro) or 'HTTP 404' in str(erro)


def _sem_plano(erro: Exception) -> bool:
    return 'HTTP 403' in str(erro)


def _protecao_confere(p: dict) -> bool:
    rev = p.get('required_pull_request_reviews') or {}
    chk = p.get('required_status_checks') or {}
    contexts = chk.get('contexts') or [c.get('context') for c in chk.get('checks') or []]
    return (rev.get('required_approving_review_count') == 1
            and rev.get('require_code_owner_reviews') is True
            and (p.get('enforce_admins') or {}).get('enabled') is False
            and (p.get('allow_force_pushes') or {}).get('enabled') is False
            and chk.get('strict') is False
            and list(contexts) == ['testes'])
