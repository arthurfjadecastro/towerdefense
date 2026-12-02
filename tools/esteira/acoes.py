"""Ações de escrita da esteira: registrar algo novo e aprovar um PR."""
import os
from datetime import datetime

from tools.esteira.github import GitHubIndisponivel
from tools.esteira.homologacao import RegistroParcial, _remover_label, ler_homologacoes
from tools.esteira.regras import (ARTHUR, LABELS_NIVEL, LABELS_PRIORIDADE, LABELS_ETAPA, LABELS_TAMANHO, LABELS_TIPO,
                                  data_iso, nivel_de, origem_do_pr, pode_fazer_merge, suite_verde,
                                  ultimo_commit_em, validar_refino)

LABEL_APROVADO = 'aprovado-arthur'
MARCADO = "Marcado. Para concluir o merge, diga 'aprovar' no PC."


def criar_issue(gh, tipo: str, titulo: str, descricao: str, criterios: list[str],
                futuro: bool, autor: str, relacionada: int | None = None) -> dict:
    if tipo not in LABELS_TIPO:
        raise ValueError(f'Tipo inválido: {tipo}. Use um destes: {", ".join(sorted(LABELS_TIPO))}.')
    itens = '\n'.join(f'- [ ] {c}' for c in criterios) if criterios else 'a definir no refinamento'
    corpo = (f'## Descrição\n{descricao}\n\n## Critérios de aceite\n{itens}\n\n'
             f'Registrado por: {autor}\n')
    if relacionada is not None:
        corpo += f'Relacionada: #{relacionada}\n'
    r = gh.post(f'repos/{gh.repo}/issues',
                {'title': titulo, 'body': corpo, 'labels': [tipo, 'futuro' if futuro else 'entrada']})
    return {'numero': r['number'], 'url': r['html_url']}


def quem_aprovou(gh, pr: int, labels_atuais: set[str] | None = None,
                 depois_de: datetime | None = None) -> str | None:
    """Autor do último evento `labeled` de aprovado-arthur, se o label ainda está no PR.

    Com `depois_de` (data do commit mais novo do PR), a marca só vale se foi colocada depois
    dele: aprovação de uma versão anterior não aprova a atual.
    """
    base = f'repos/{gh.repo}'
    if labels_atuais is None:
        dados = gh.get(f'{base}/pulls/{pr}') or {}
        labels_atuais = {l.get('name') for l in dados.get('labels', [])}
    if LABEL_APROVADO not in labels_atuais:
        return None
    ultimo = None
    for e in gh.get(f'{base}/issues/{pr}/events?per_page=100') or []:
        if e.get('event') == 'labeled' and (e.get('label') or {}).get('name') == LABEL_APROVADO:
            ultimo = e
    if ultimo is None:
        return None
    if depois_de is not None:
        quando = data_iso(ultimo.get('created_at'))
        if quando is None or quando <= depois_de:
            return None
    return (ultimo.get('actor') or {}).get('login')


def _login_confirmado(gh) -> bool:
    try:
        return ((gh.get('user') or {}).get('login')) == ARTHUR
    except GitHubIndisponivel:
        return False


def aprovar(gh, pr: int, pessoa: str, local: bool, ambiente=None) -> str:
    if pessoa != 'Arthur':
        return 'Só o Arthur pode aprovar.'
    if (os.environ if ambiente is None else ambiente).get('TD_AGENTE') == '1':
        return 'O agente do PC não pode aprovar; só o Arthur.'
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
    # A marca só vale se veio depois do commit mais novo; sem datas, não dá para conferir.
    commit_mais_novo = ultimo_commit_em(commits)
    aprovado_por = quem_aprovou(gh, pr, labels, commit_mais_novo) if commit_mais_novo else None
    identidade = _login_confirmado(gh)
    if identidade:  # o "ok" do Arthur na conversa vale, com a conta conferida
        aprovado_por = ARTHUR
    origem = origem_do_pr(commits, autor_pr=(dados.get('user') or {}).get('login'))
    ok, motivo = pode_fazer_merge(origem, ler_homologacoes(comentarios),
                                  aprovado_por, suite_verde(runs), head_sha=sha)
    if not ok:
        nota = '' if identidade else (' Não consegui confirmar que esta conta do GitHub é a do Arthur, '
                                      'então só vale a marca de aprovação no PR.')
        return f'Ainda não dá para fazer o merge: {motivo}.{nota}'
    try:
        # `sha` fixa a versão conferida: se o PR mudou desde então, o GitHub recusa o merge.
        gh.put(f'{base}/pulls/{pr}/merge', {'merge_method': 'squash', 'sha': sha})
    except GitHubIndisponivel as e:
        return f'O GitHub não aceitou o merge ({e}). Nada foi alterado.'
    return f'Merge feito: {dados.get("html_url", "")}'


class RefinoRecusado(ValueError):
    """O refino não foi feito; a mensagem explica por quê. Nada foi escrito."""


def _hipotese(gh, codigo: str) -> dict | None:
    achadas = gh.get(f'repos/{gh.repo}/issues?labels=hipotese&state=all&per_page=100') or []
    for i in achadas:
        titulo = (i.get('title') or '').strip().upper()
        if titulo.startswith(codigo.upper()) and not titulo[len(codigo):len(codigo) + 1].isalnum():
            return i
    return None


def refinar(gh, numero: int, nivel: str, prioridade: str, tamanho: str | None,
            pai: int | None, hipotese: str | None, ambiente=None) -> list[str]:
    """Aplica nível, prioridade, tamanho, pai e hipótese; recusa (RefinoRecusado) sem escrever."""
    if (os.environ if ambiente is None else ambiente).get('TD_AGENTE') == '1':
        raise RefinoRecusado('O agente do PC não pode refinar; só o Arthur ou o John.')
    if nivel not in LABELS_NIVEL:
        raise RefinoRecusado(f'Nível inválido: {nivel}. Use epico, historia ou tarefa.')
    if prioridade not in LABELS_PRIORIDADE:
        raise RefinoRecusado(f'Prioridade inválida: {prioridade}. Use P0, P1, P2 ou P3.')
    if tamanho is not None and tamanho not in ('P', 'M', 'G'):
        raise RefinoRecusado(f'Tamanho inválido: {tamanho}. Use P, M ou G.')
    base = f'repos/{gh.repo}'
    issue = gh.get(f'{base}/issues/{numero}')
    if not issue:
        raise RefinoRecusado(f'Não encontrei a issue #{numero}.')
    dados_pai = None
    if pai is not None:
        dados_pai = gh.get(f'{base}/issues/{pai}')
        if not dados_pai:
            raise RefinoRecusado(f'Não encontrei a issue-pai #{pai}.')
    h = None
    if hipotese:
        h = _hipotese(gh, hipotese)
        if h is None:
            raise RefinoRecusado(f'Não encontrei a hipótese {hipotese}.')
    msg = validar_refino(nivel, prioridade, tamanho, nivel_de(dados_pai) if dados_pai else None,
                         pai is not None)
    if msg:
        raise RefinoRecusado(msg.replace('<pai>', str(pai)) if pai is not None else msg)

    label_tam = f'tam-{tamanho}' if tamanho else None
    escolhidos = {nivel, prioridade} | ({label_tam} if label_tam else set())
    presentes = {l.get('name') for l in issue.get('labels', [])}
    acoes: list[str] = []
    try:
        for label in ('entrada', 'futuro'):
            if _remover_label(gh, f'{base}/issues/{numero}/labels/{label}'):
                acoes.append(f'Tirei a marca "{label}".')
        for label in sorted((LABELS_NIVEL | LABELS_PRIORIDADE | LABELS_TAMANHO) & presentes - escolhidos):
            if _remover_label(gh, f'{base}/issues/{numero}/labels/{label}'):
                acoes.append(f'Tirei a marca "{label}" que conflitava.')
        # troca entrada/futuro por refinando; quem já está adiante na esteira mantém a etapa
        adiante = presentes & LABELS_ETAPA - {'entrada', 'futuro', 'refinando'}
        marcas = ([] if adiante else ['refinando']) + [nivel, prioridade] + ([label_tam] if label_tam else [])
        gh.post(f'{base}/issues/{numero}/labels', {'labels': marcas})
        acoes.append(f'Marcas aplicadas: {", ".join(marcas)}.')
        if pai is not None:
            gh.post(f'{base}/issues/{pai}/sub_issues', {'sub_issue_id': issue['id'], 'replace_parent': True})
            acoes.append(f'Ligada ao pai #{pai}.')
        if h is not None:
            linha = f'Hipótese: #{h["number"]}'
            corpo = issue.get('body') or ''
            if linha not in corpo.splitlines():
                novo = corpo.rstrip('\n') + ('\n\n' if corpo.strip() else '') + linha + '\n'
                gh.patch(f'{base}/issues/{numero}', {'body': novo})
                acoes.append(f'Ligada à hipótese #{h["number"]}.')
    except Exception as erro:
        if not acoes:
            raise
        raise RegistroParcial(acoes, erro) from erro
    return acoes
