"""Questionário de homologação e registro/leitura das homologações no PR."""
import json
import os
import re
from dataclasses import replace

from tools.esteira.github import GitHubIndisponivel
from tools.esteira.regras import ARTHUR, JOHN, POSITIVOS, Homologacao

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


def ler_homologacoes(comentarios: list[dict]) -> list[Homologacao]:
    lidas = []
    for c in comentarios:
        corpo = c.get('body') or ''
        if MARCADOR not in corpo:
            continue
        d = ler_linha_json(corpo)
        if d is None:
            continue
        try:
            autor = (c.get('user') or {}).get('login', '')
            lidas.append(Homologacao(
                pessoa=PESSOA_DA_CONTA.get(autor, d['pessoa']),  # conta conhecida manda no nome
                autor_login=autor,
                veredito=d['veredito'],
                criterios=dict(d.get('criterios', {})),
                comentario=d.get('comentario', ''),
                quando=d.get('quando', ''),
                sha=str(d.get('sha') or '')))
        except (ValueError, KeyError, TypeError):
            pass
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
    sha = ((gh.get(f'repos/{gh.repo}/pulls/{pr}') or {}).get('head') or {}).get('sha')
    if not sha:
        return [f'Não encontrei o PR #{pr} nem a versão dele. Nada foi registrado.']
    if sha_testado and not sha.lower().startswith(sha_testado.strip().lower()):
        return [f'O PR mudou depois do seu teste (testado: {sha_testado.strip()[:7]}, atual: {sha[:7]}). '
                'Teste a versão nova e homologue de novo.']
    dono = PESSOA_DA_CONTA.get(_conta_atual(gh) or '')
    if dono and dono != h.pessoa:
        return [f'Esta sessão usa a conta do GitHub do {dono}, mas a homologação foi informada como '
                f'de {h.pessoa}. Nada foi registrado; confirme quem está homologando.']
    h = replace(h, sha=sha)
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
            _veredito_positivo(gh, base, pr, h, origem, acoes)
    except Exception as erro:
        if not acoes:
            raise  # nada foi feito: o erro original basta
        raise RegistroParcial(acoes, erro) from erro
    return acoes


def _veredito_positivo(gh, base: str, pr: int, h: Homologacao, origem: str, acoes: list[str]) -> None:
    if h.veredito in POSITIVOS:
        aceita = h.pessoa == 'Arthur' if origem == 'john' else h.pessoa in ('Arthur', 'John')
        if aceita:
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
