"""Ações de escrita da esteira: registrar algo novo, aprovar um PR, refinar e pedidos de resposta."""
import os
import re
from datetime import datetime, timezone

from tools.esteira.github import GitHubIndisponivel, ListaIncompleta, todas_as_paginas, todos_os_commits_do_pr
from tools.esteira.homologacao import (PESSOA_DA_CONTA, RegistroParcial, _conta_atual, _remover_label,
                                       da_equipe, dados_da_equipe, ler_homologacoes, login_do_autor)
from tools.esteira.pedidos import (MARCADOR_DECISAO, Resposta, _canonico, dependencias, estado,
                                   formatar_registro, formatar_resposta, ler_pedido, ler_registros,
                                   ler_respostas)
from tools.esteira.regras import (ARTHUR, LABELS_NIVEL, LABELS_PRIORIDADE, LABELS_ETAPA, LABELS_TAMANHO, LABELS_TIPO,
                                  data_iso, e_pr_do_marco, nivel_de, origem_do_pr, pode_fazer_merge, suite_verde,
                                  ultimas_por_pessoa, ultimo_commit_em, validar_refino)

LABEL_APROVADO = 'aprovado-arthur'
AVISO_SEM_MARCAS = ('O GitHub não aplicou as marcas (decisao/prioridade): confira se a conta tem '
                    'acesso de escrita')
MARCADO = "Marcado. Para concluir o merge, diga 'aprovar' no PC."
NAO_LEU_TUDO = 'Ainda não dá para fazer o merge: não deu para ler todos os {} do PR; nada foi alterado.'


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
    for e in todas_as_paginas(gh, f'{base}/issues/{pr}/events?per_page=100'):  # #261: o marco é longo
        if e.get('event') == 'labeled' and (e.get('label') or {}).get('name') == LABEL_APROVADO:
            ultimo = e
    if ultimo is None:
        return None
    if depois_de is not None:
        quando = data_iso(ultimo.get('created_at'))
        if quando is None or quando <= depois_de:
            return None
    return (ultimo.get('actor') or {}).get('login')


def data_da_cabeca(gh, sha: str) -> datetime | None:
    """Data (do committer) do commit `sha`, a cabeça do PR; None se não vier ou não tiver data."""
    if not sha:
        return None
    return ultimo_commit_em([gh.get(f'repos/{gh.repo}/commits/{sha}') or {}])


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
    commits = todos_os_commits_do_pr(gh, pr)
    try:
        comentarios = todas_as_paginas(gh, f'{base}/issues/{pr}/comments?per_page=100')
    except ListaIncompleta:  # um "não homologo" depois do teto não seria visto (#261)
        return NAO_LEU_TUDO.format('comentários')
    labels = {l.get('name') for l in dados.get('labels', [])}
    # A marca só vale se veio depois do commit da cabeça do PR (a lista de commits pode parar nos 250
    # primeiros, #261); sem a data dele, não dá para conferir.
    commit_mais_novo = data_da_cabeca(gh, sha)
    try:
        aprovado_por = quem_aprovou(gh, pr, labels, commit_mais_novo) if commit_mais_novo else None
    except ListaIncompleta:
        return NAO_LEU_TUDO.format('eventos')
    identidade = _login_confirmado(gh)
    if identidade:  # o "ok" do Arthur na conversa vale, com a conta conferida
        aprovado_por = ARTHUR
    origem = origem_do_pr(commits, autor_pr=(dados.get('user') or {}).get('login'), head_sha=sha)
    avisos: list[str] = []  # homologações de conta fora da equipe não entram (R3)
    ok, motivo = pode_fazer_merge(origem, ler_homologacoes(comentarios, avisos),
                                  aprovado_por, suite_verde(runs), head_sha=sha,
                                  pr_do_marco=e_pr_do_marco(dados))
    extra = ''.join(f' {a}' for a in avisos)
    if not ok:
        nota = '' if identidade else (' Não consegui confirmar que esta conta do GitHub é a do Arthur, '
                                      'então só vale a marca de aprovação no PR.')
        return f'Ainda não dá para fazer o merge: {motivo}.{nota}{extra}'
    try:
        # `sha` fixa a versão conferida: se o PR mudou desde então, o GitHub recusa o merge.
        gh.put(f'{base}/pulls/{pr}/merge', {'merge_method': 'squash', 'sha': sha})
    except GitHubIndisponivel as e:
        return f'O GitHub não aceitou o merge ({e}). Nada foi alterado.'
    return f'Merge feito: {dados.get("html_url", "")}{extra}'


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


# ---------------------------------------------------------------- pedidos de resposta
class PedidoRecusado(ValueError):
    """O pedido, a resposta ou o registro não foi feito; a mensagem explica por quê. Nada foi escrito."""


def _agente(ambiente) -> bool:
    return (os.environ if ambiente is None else ambiente).get('TD_AGENTE') == '1'


def _agora() -> str:
    return datetime.now(timezone.utc).isoformat()


def _linha(texto: str) -> str:
    return ' '.join((texto or '').split())


def pedir(gh, titulo: str, pergunta: str, opcoes: dict, recomendacao: str, quem: list[str],
          regra: str, destrava: list[int], prioridade: str, autor: str, ambiente=None) -> dict:
    """Cria o pedido de resposta e liga as histórias de `destrava` com `Depende de: #n`.

    O agente pode pedir (não há checagem de TD_AGENTE). Recusa (PedidoRecusado) sem escrever.
    """
    if not _linha(titulo):
        raise PedidoRecusado('Falta o título do pedido.')
    if not _linha(pergunta):
        raise PedidoRecusado('Falta a pergunta do pedido.')
    letras = {}
    for letra, texto in (opcoes or {}).items():
        if not re.fullmatch(r'[A-Za-z0-9]+', str(letra).strip()) or not _linha(texto):
            raise PedidoRecusado(f'Opção inválida: "{letra}". Use uma letra e um texto, por exemplo A="2D".')
        letras[str(letra).strip().upper()] = _linha(texto)
    if not letras:
        raise PedidoRecusado('Informe pelo menos uma opção.')
    lista = list(dict.fromkeys(quem or []))
    if not lista or any(q not in PESSOA_DA_CONTA.values() for q in lista):
        raise PedidoRecusado('Quem responde deve ser Arthur, John ou os dois.')
    if regra not in ('todos', 'qualquer um'):
        raise PedidoRecusado('A regra deve ser "todos" ou "qualquer um".')
    if prioridade not in LABELS_PRIORIDADE:
        raise PedidoRecusado(f'Prioridade inválida: {prioridade}. Use P0, P1, P2 ou P3.')
    historias = list(dict.fromkeys(destrava or []))
    corpo = (f'Registrado por: {autor}\n\n## Pergunta\n{_linha(pergunta)}\n\n## Opções\n'
             + '\n'.join(f'- {l}: {t}' for l, t in letras.items())
             + f'\n\n## Recomendação\n{_linha(recomendacao) or "sem recomendação"}\n\n## Quem responde\n'
             + '\n'.join(f'- {q}' for q in lista) + f'\n\n## Regra\n{regra}\n')
    if historias:
        corpo += '\n## Destrava\n' + ', '.join(f'#{n}' for n in historias) + '\n'
    base = f'repos/{gh.repo}'
    r = gh.post(f'{base}/issues', {'title': _linha(titulo), 'body': corpo, 'labels': ['decisao', prioridade]})
    numero = r['number']
    feitas = [f'Pedido criado: #{numero}.']
    aplicadas = {l.get('name') for l in r.get('labels') or [] if isinstance(l, dict)}
    if not {'decisao', prioridade} <= aplicadas:  # sem acesso de escrita, o GitHub ignora as marcas
        feitas.append(AVISO_SEM_MARCAS)
    ligadas: list[int] = []
    try:
        for n in historias:
            issue = gh.get(f'{base}/issues/{n}')
            if not issue:
                feitas.append(f'Não encontrei a história #{n}; ela não foi ligada.')
                continue
            texto = issue.get('body') or ''
            if numero in dependencias(texto):
                feitas.append(f'A história #{n} já dependia de #{numero}.')
                ligadas.append(n)
                continue
            novo = texto.rstrip('\n') + ('\n\n' if texto.strip() else '') + f'Depende de: #{numero}\n'
            gh.patch(f'{base}/issues/{n}', {'body': novo})
            feitas.append(f'História #{n} agora depende de #{numero}.')
            ligadas.append(n)
    except Exception as erro:
        raise RegistroParcial(feitas, erro) from erro
    return {'numero': numero, 'url': r.get('html_url', ''), 'destravadas': ligadas, 'acoes': feitas}


def _carregar_pedido(gh, numero: int, pessoa: str):
    """(issue, pedido, comentários, nome como está em "Quem responde"); recusa sem escrever."""
    base = f'repos/{gh.repo}/issues/{numero}'
    issue = gh.get(base)
    if not issue:
        raise PedidoRecusado(f'Não encontrei a issue #{numero}.')
    pedido = ler_pedido(issue)
    if pedido is None:
        raise PedidoRecusado(f'A issue #{numero} não é um pedido de resposta (faltam as seções do pedido).')
    nome = _canonico(pessoa or '', pedido.quem)
    if nome is None:
        raise PedidoRecusado(f'{pessoa or "Essa pessoa"} não está na lista de quem responde o pedido #{numero}.')
    return issue, pedido, nome


def _conferir_conta(gh, nome: str) -> str | None:
    """A conta atual do GitHub (None se não deu para ler); recusa se for a conta de outra pessoa."""
    conta = _conta_atual(gh)
    dona = PESSOA_DA_CONTA.get(conta or '')
    if dona and dona != nome:
        raise PedidoRecusado(f'Esta conta do GitHub ({conta}) é de {dona}, não de {nome}. '
                             'Cada pessoa responde pela própria conta.')
    return conta


def _resumo_estado(pedido, respostas, fechado=False, registrado=False) -> str:
    st, escolhida, avisos = estado(pedido, respostas, fechado, registrado)
    if st == 'pronto para registrar':
        texto = f'O pedido está pronto para registrar (opção {escolhida}).'
    elif st == 'em conflito':
        texto = 'O pedido está em conflito: as respostas são diferentes.'
    else:
        ja = {r.pessoa.lower() for r in respostas}
        faltam = [q for q in pedido.quem if q.lower() not in ja]
        texto = 'O pedido está aguardando' + (f': falta {", ".join(faltam)}.' if faltam else '.')
    return ' '.join([texto] + avisos)


def responder(gh, numero: int, pessoa: str, opcao: str, comentario: str = '', ambiente=None) -> list[str]:
    """Registra a resposta de `pessoa`; recusa (PedidoRecusado) sem escrever."""
    if _agente(ambiente):
        raise PedidoRecusado('O agente do PC não pode responder por ninguém; só o Arthur ou o John.')
    issue, pedido, nome = _carregar_pedido(gh, numero, pessoa)
    if issue.get('state') == 'closed':
        raise PedidoRecusado(f'O pedido #{numero} está fechado.')
    letra = (opcao or '').strip().upper()
    if letra not in pedido.opcoes:
        raise PedidoRecusado(f'A opção "{opcao}" não existe no pedido #{numero}. '
                             f'Opções: {", ".join(pedido.opcoes)}.')
    conta = _conferir_conta(gh, nome)
    base = f'repos/{gh.repo}/issues/{numero}'
    avisos: list[str] = []
    anteriores = ler_respostas(gh.get(f'{base}/comments?per_page=100') or [], avisos)
    nova = Resposta(nome, conta or '', letra, (comentario or '').strip(), _agora())
    criado = gh.post(f'{base}/comments', {'body': formatar_resposta(nova)})
    linhas = [f'Resposta registrada no pedido #{numero}: {nome} escolheu a opção {letra} ({pedido.opcoes[letra]}).',
              _resumo_estado(pedido, anteriores + [nova])]
    if conta not in PESSOA_DA_CONTA:  # spec: grava com o nome declarado, mas avisa
        linhas.append(f'Não consegui confirmar a sua conta do GitHub; vale o nome declarado: {nome}. '
                      'Confirme se é você.')
    if isinstance(criado, dict) and isinstance(criado.get('user'), dict) and not da_equipe(criado):
        linhas.append(f'Atenção: o GitHub gravou a resposta pela conta {login_do_autor(criado) or "?"}, '
                      'que não é da equipe; ela não vai contar. Peça ao Arthur para dar acesso a essa conta.')
    return linhas + avisos


def _validas(pedido, respostas):
    """As respostas que contam: a última de cada pessoa listada, com letra que existe."""
    listadas = [r for r in (_so_listada(r, pedido) for r in respostas) if r]
    return [r for r in ultimas_por_pessoa(listadas).values() if r.opcao.strip().upper() in pedido.opcoes]


def _so_listada(r: Resposta, pedido):
    c = _canonico(r.pessoa, pedido.quem)
    return Resposta(c, r.autor_login, r.opcao.strip().upper(), r.comentario, r.quando) if c else None


def _ja_comentou(gh, historia: int, numero: int, opcao: str = '') -> bool:
    """A história já tem o aviso desta decisão (com esta opção, se informada)."""
    padrao = re.compile(rf'Decisão #{numero} registrada' + (rf': {re.escape(opcao)}\b' if opcao else r'\b'))
    comentarios = gh.get(f'repos/{gh.repo}/issues/{historia}/comments?per_page=100') or []
    return any(padrao.search(c.get('body') or '') for c in comentarios)


def registrar_decisao(gh, numero: int, pessoa: str, ambiente=None) -> list[str]:
    """Spec §6 passos 1 a 3: comentário de registro, label `decidido` + fechar, aviso nas histórias.

    Retomável: o que já existe (registro, label, issue fechada, comentário na história) não se repete.
    Pedido aberto (inclusive reaberto) só registra se estiver "pronto para registrar"; o registro
    anterior só é reaproveitado se tiver a mesma opção. Só valem comentários da equipe (R3).
    """
    if _agente(ambiente):
        raise PedidoRecusado('O agente do PC não pode registrar decisões; só o Arthur ou o John.')
    issue, pedido, nome = _carregar_pedido(gh, numero, pessoa)
    _conferir_conta(gh, nome)
    base = f'repos/{gh.repo}/issues/{numero}'
    comentarios = gh.get(f'{base}/comments?per_page=100') or []
    avisos: list[str] = []
    respostas = ler_respostas(comentarios, avisos)
    registros = ler_registros(comentarios, avisos)
    registro = registros[-1] if registros else None
    fechado = issue.get('state') == 'closed'
    labels = {l.get('name') for l in issue.get('labels', [])}
    if not fechado:
        st, opcao, _ = estado(pedido, respostas, False, False)
        if st != 'pronto para registrar':
            raise PedidoRecusado(' '.join([f'O pedido #{numero} está {st}; só dá para registrar quando '
                                           'estiver pronto para registrar.'] + avisos))
        if registro is not None and registro['opcao'].strip().upper() != opcao:
            registro = None  # reaberto e decidido de outro jeito: vale um registro novo
    else:
        if registro is None and dados_da_equipe(comentarios, MARCADOR_DECISAO):
            registro = {}  # registro da equipe sem dados legíveis: conta como existente
        if registro is None:
            st, opcao, _ = estado(pedido, respostas, True, False)
            if st != 'pronto para registrar':
                raise PedidoRecusado(' '.join([f'O pedido #{numero} está {st}; só dá para registrar quando '
                                               'estiver pronto para registrar.'] + avisos))
        else:
            opcao = (registro.get('opcao') or estado(pedido, respostas, False, False)[1] or '').strip().upper()
            faltam = [h for h in pedido.destrava if _historia_existe(gh, h) and not _ja_comentou(gh, h, numero, opcao)]
            if 'decidido' in labels and not faltam:
                quem = registro.get('quem_registrou') or 'alguém'
                quando = str(registro.get('quando') or '')[:10] or 'data desconhecida'
                raise PedidoRecusado(f'Decisão já registrada por {quem} em {quando} (pedido #{numero}).')
    feitas: list[str] = []
    try:
        if registro is None:
            gh.post(f'{base}/comments', {'body': formatar_registro(
                pedido, opcao, _validas(pedido, respostas), nome, _agora())})
            feitas.append(f'Decisão registrada no pedido #{numero}: opção {opcao}.')
        if 'decidido' not in labels:
            gh.post(f'{base}/labels', {'labels': ['decidido']})
            feitas.append('Marca "decidido" aplicada.')
        if not fechado:
            gh.patch(base, {'state': 'closed', 'state_reason': 'completed'})
            feitas.append(f'Pedido #{numero} fechado.')
        texto = pedido.opcoes.get(opcao, '')
        for h in pedido.destrava:
            if not _historia_existe(gh, h):
                feitas.append(f'Não encontrei a história #{h}; ela não foi avisada.')
            elif _ja_comentou(gh, h, numero, opcao):
                feitas.append(f'A história #{h} já tinha o aviso.')
            else:
                gh.post(f'repos/{gh.repo}/issues/{h}/comments',
                        {'body': f'Decisão #{numero} registrada: {opcao}: {texto}'})
                feitas.append(f'História #{h} avisada.')
    except Exception as erro:
        if not feitas:
            raise
        raise RegistroParcial(feitas, erro) from erro
    return (feitas or ['Nada a fazer: tudo já estava registrado.']) + avisos


def _historia_existe(gh, numero: int) -> bool:
    return bool(gh.get(f'repos/{gh.repo}/issues/{numero}'))
