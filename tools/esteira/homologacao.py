"""Questionário de homologação e registro/leitura das homologações no PR."""
import json
import os
import re
from dataclasses import replace

from tools.esteira.github import GitHubIndisponivel, ListaIncompleta, todas_as_paginas
from tools.esteira.regras import (ARTHUR, JOHN, POSITIVOS, Homologacao, e_pr_do_marco, falta_no_pr_do_marco,
                                  ultimas_por_pessoa)

# Conta do GitHub conhecida → pessoa. Conta desconhecida (ex.: sessão na nuvem) vale o declarado (R4).
PESSOA_DA_CONTA = {ARTHUR: 'Arthur', JOHN: 'John'}

MARCADOR = '<!-- esteira:homologacao:v1 -->'

PERGUNTAS_FIXAS = [
    'Como foi a experiência de jogar?',
    'Testou no celular?',
    'Quer deixar algum comentário livre?',
    'Seu veredito: homologo, homologo com ressalvas ou não homologo?',
]

_ITEM = re.compile(r'^\s*[-*]\s+\[[ xX]\]\s+(.+?)\s*$')
_DADOS = re.compile(r'^<!--json:(.*)-->$')


def criterios_da_issue(corpo: str) -> list[str]:
    itens: list[str] = []
    dentro = False
    for linha in (corpo or '').splitlines():
        if re.match(r'^##\s+', linha):
            dentro = linha.strip().lower() == '## critérios de aceite'
            continue
        if dentro:
            m = _ITEM.match(linha)
            if m:
                itens.append(m.group(1))
    if not itens:
        raise ValueError('A issue não tem critérios de aceite')
    return itens


def questionario(corpo_issue: str) -> list[str]:
    return criterios_da_issue(corpo_issue) + PERGUNTAS_FIXAS


def linha_json(dados: dict) -> str:
    """Linha `<!--json:...-->` com `<` e `>` escapados: o JSON nunca fecha o comentário HTML."""
    texto = json.dumps(dados, ensure_ascii=True)
    texto = texto.replace('<', '\\u003c').replace('>', '\\u003e')
    return f'<!--json:{texto}-->'


def ler_linha_json(corpo: str) -> dict | None:
    """Dados da primeira linha `<!--json:...-->` do corpo; None se faltar ou não for um objeto JSON."""
    for linha in corpo.splitlines():
        m = _DADOS.match(linha.strip())
        if m:
            try:
                d = json.loads(m.group(1))
            except ValueError:
                return None
            return d if isinstance(d, dict) else None
    return None


# R3: só a equipe registra resposta, decisão ou homologação (o repositório é público).
ASSOCIACOES_DA_EQUIPE = frozenset({'OWNER', 'MEMBER', 'COLLABORATOR'})


def login_do_autor(comentario: dict) -> str:
    """Login de quem escreveu o comentário; '' se faltar ou vier num formato inesperado."""
    user = comentario.get('user')
    login = user.get('login') if isinstance(user, dict) else None
    return login if isinstance(login, str) else ''


def da_equipe(comentario: dict) -> bool:
    """R3: conta conhecida (Arthur ou John) ou `author_association` OWNER, MEMBER ou COLLABORATOR."""
    return (login_do_autor(comentario) in PESSOA_DA_CONTA
            or comentario.get('author_association') in ASSOCIACOES_DA_EQUIPE)


def aviso_fora_da_equipe(n: int) -> str:
    return f'Ignorei {n} comentário(s) de conta fora da equipe.'


def dados_da_equipe(comentarios: list, marcador: str,
                    avisos: list[str] | None = None) -> list[tuple[str, dict | None]]:
    """(login, dados) de cada comentário com `marcador` escrito pela equipe; dados None se ilegíveis.

    Os de conta fora da equipe são ignorados e, com `avisos`, contados num aviso só.
    """
    achados: list[tuple[str, dict | None]] = []
    fora = 0
    for c in comentarios or []:
        corpo = c.get('body') if isinstance(c, dict) else None
        if not isinstance(corpo, str) or marcador not in corpo:
            continue
        if not da_equipe(c):
            fora += 1
            continue
        achados.append((login_do_autor(c), ler_linha_json(corpo)))
    if fora and avisos is not None:
        avisos.append(aviso_fora_da_equipe(fora))
    return achados


def como_texto(valor) -> str:
    """Campo livre vindo do JSON como texto: None vira '', o resto vira str."""
    return '' if valor is None else valor if isinstance(valor, str) else str(valor)


def _celula(texto: str) -> str:
    return str(texto).replace('|', '\\|').replace('\r', '').replace('\n', ' ')


def formatar_comentario(h: Homologacao) -> str:
    dados = linha_json({
        'pessoa': h.pessoa, 'veredito': h.veredito, 'criterios': h.criterios,
        'comentario': h.comentario, 'quando': h.quando, 'sha': h.sha})
    linhas = [MARCADOR, dados, '',
              f'**Homologação de {_celula(h.pessoa)}**: {_celula(h.veredito)}', '',
              '| Critério | Resultado |', '| --- | --- |']
    linhas += [f'| {_celula(c)} | {_celula(r)} |' for c, r in h.criterios.items()]
    if h.comentario:
        linhas += ['', f'Comentário: {h.comentario}']
    return '\n'.join(linhas)


def ler_homologacoes(comentarios: list[dict], avisos: list[str] | None = None) -> list[Homologacao]:
    """Homologações registradas pela equipe (R3). Conta conhecida manda no nome; conta da equipe
    desconhecida (ex.: sessão na nuvem) vale o declarado (R4). Dados com tipo errado são ignorados."""
    lidas = []
    for autor, d in dados_da_equipe(comentarios, MARCADOR, avisos):
        if d is None:
            continue
        pessoa, veredito, quando = d.get('pessoa'), d.get('veredito'), d.get('quando', '')
        criterios = d.get('criterios', {})
        if not all(isinstance(x, str) for x in (pessoa, veredito, quando)) or not isinstance(criterios, dict):
            continue
        lidas.append(Homologacao(
            pessoa=PESSOA_DA_CONTA.get(autor, pessoa),
            autor_login=autor,
            veredito=veredito,
            criterios={como_texto(k): como_texto(v) for k, v in criterios.items()},
            comentario=como_texto(d.get('comentario')),
            quando=quando,
            sha=como_texto(d.get('sha'))))
    return lidas


class RegistroParcial(Exception):
    """Falha no meio do registro: `acoes` já foram feitas no GitHub; `erro` é o que falhou."""

    def __init__(self, acoes: list[str], erro: Exception):
        super().__init__(str(erro))
        self.acoes = list(acoes)
        self.erro = erro


def _remover_label(gh, caminho: str) -> bool:
    """True se removeu; False se o label já não estava lá (404)."""
    try:
        gh.delete(caminho)
        return True
    except GitHubIndisponivel as erro:
        if 'HTTP 404' not in str(erro):  # 404: o PR não tinha o label; nada a remover
            raise
        return False


def _conta_atual(gh) -> str | None:
    try:
        return (gh.get('user') or {}).get('login')
    except GitHubIndisponivel:
        return None


def registrar(gh, pr: int, h: Homologacao, origem: str, ambiente=None,
              sha_testado: str | None = None) -> list[str]:
    if (os.environ if ambiente is None else ambiente).get('TD_AGENTE') == '1':
        return ['O agente do PC não pode homologar; só o Arthur ou o John. Nada foi registrado.']
    base = f'repos/{gh.repo}/issues'
    dados_pr = gh.get(f'repos/{gh.repo}/pulls/{pr}') or {}
    sha = (dados_pr.get('head') or {}).get('sha')
    if not sha:
        return [f'Não encontrei o PR #{pr} nem a versão dele. Nada foi registrado.']
    if sha_testado and not sha.lower().startswith(sha_testado.strip().lower()):
        return [f'O PR mudou depois do seu teste (testado: {sha_testado.strip()[:7]}, atual: {sha[:7]}). '
                'Teste a versão nova e homologue de novo.']
    conta = _conta_atual(gh)
    dono = PESSOA_DA_CONTA.get(conta or '')
    if dono and dono != h.pessoa:
        return [f'Esta sessão usa a conta do GitHub do {dono}, mas a homologação foi informada como '
                f'de {h.pessoa}. Nada foi registrado; confirme quem está homologando.']
    h = replace(h, sha=sha)
    do_marco = e_pr_do_marco(dados_pr)
    # PR do marco (#261): a marca `homologado` só entra com as duas homologações valendo. Lido antes de
    # qualquer escrita: se a leitura falhar, nada foi feito.
    pendente = (_pendente_no_marco(gh, base, pr, h, conta)
                if do_marco and h.veredito in POSITIVOS else None)
    acoes: list[str] = []
    try:
        if h.veredito == 'nao':
            # Primeiro tira tudo o que parece aprovado; só depois comenta e pede para refazer.
            for label, texto in (('aprovado-arthur', 'Aprovação do Arthur retirada.'),
                                 ('homologado', 'Marca de homologado retirada.'),
                                 ('homologacao', 'PR tirado da etapa de homologação.')):
                if _remover_label(gh, f'{base}/{pr}/labels/{label}'):
                    acoes.append(texto)
            gh.post(f'{base}/{pr}/comments', {'body': formatar_comentario(h)})
            acoes.append('Homologação registrada no PR.')
            gh.post(f'{base}/{pr}/labels', {'labels': ['refazer']})
            acoes.append('Marcado para refazer.')
        else:
            gh.post(f'{base}/{pr}/comments', {'body': formatar_comentario(h)})
            acoes.append('Homologação registrada no PR.')
            _veredito_positivo(gh, base, pr, h, origem, acoes, do_marco=do_marco, pendente=pendente)
    except Exception as erro:
        if not acoes:
            raise  # nada foi feito: o erro original basta
        raise RegistroParcial(acoes, erro) from erro
    return acoes


_SEM_A_MARCA = ('A marca de homologado não entrou: não deu para {}. '
                'Ela entra quando o outro homologar ou numa próxima tentativa.')


def _pendente_no_marco(gh, base: str, pr: int, h: Homologacao, conta: str | None) -> str | None:
    """A linha da resposta quando a marca `homologado` do PR do marco ainda não entra, contando com `h`
    (a que está sendo registrada, na versão atual, pela `conta` desta sessão); None se, com ela, as
    duas valem. Lê todos os comentários do PR. Sem a conta conferida ou sem ler todos os comentários,
    não dá para saber se valem (#261): a marca não entra."""
    if not conta:
        return _SEM_A_MARCA.format('conferir a conta do GitHub desta sessão')
    try:
        comentarios = todas_as_paginas(gh, f'{base}/{pr}/comments?per_page=100')
    except ListaIncompleta:
        return _SEM_A_MARCA.format('ler todos os comentários do PR')
    ultimas = ultimas_por_pessoa([x for x in ler_homologacoes(comentarios) if x.sha == h.sha])
    ultimas[h.pessoa] = replace(h, autor_login=conta)  # a desta vez é a mais nova
    falta = falta_no_pr_do_marco(ultimas)
    if falta:
        return f'A marca de homologado entra quando as duas homologações estiverem na versão atual: {falta}.'
    return None


def _veredito_positivo(gh, base: str, pr: int, h: Homologacao, origem: str, acoes: list[str],
                       do_marco: bool = False, pendente: str | None = None) -> None:
    """`do_marco`: no PR do marco (#261) a homologação do Arthur e a do John valem, qualquer que
    seja a origem; nos outros PRs, só o Arthur homologa trabalho do John. `pendente` (só no PR do
    marco): a linha que explica por que a marca `homologado` ainda não entra."""
    if h.veredito in POSITIVOS:
        so_o_arthur = origem == 'john' and not do_marco
        aceita = h.pessoa == 'Arthur' if so_o_arthur else h.pessoa in ('Arthur', 'John')
        if aceita and pendente:
            acoes.append(pendente)
        elif aceita:
            gh.post(f'{base}/{pr}/labels', {'labels': ['homologado']})
            acoes.append('Marcado como homologado.')
        else:
            acoes.append('Esta homologação não vale para este PR: só o Arthur homologa trabalho do John.')
        if h.veredito == 'ressalvas':
            gh.post(base, {
                'title': f'Ressalvas da homologação do PR {pr}',
                'body': f'Ressalvas registradas por {h.pessoa} na homologação do PR {pr}:\n\n{h.comentario}',
                'labels': ['entrada', 'mudanca']})
            acoes.append('Criada uma issue em "entrada" com as ressalvas.')
