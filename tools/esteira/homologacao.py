"""Questionário de homologação e registro/leitura das homologações no PR."""
import json
import re

from tools.esteira.github import GitHubIndisponivel
from tools.esteira.regras import POSITIVOS, Homologacao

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


def _celula(texto: str) -> str:
    return str(texto).replace('|', '\|').replace('\r', '').replace('\n', ' ')


def formatar_comentario(h: Homologacao) -> str:
    dados = json.dumps({
        'pessoa': h.pessoa, 'veredito': h.veredito, 'criterios': h.criterios,
        'comentario': h.comentario, 'quando': h.quando}, ensure_ascii=True)
    dados = dados.replace('<', '\\u003c').replace('>', '\\u003e')  # nunca fecha o comentário HTML
    linhas = [MARCADOR, f'<!--json:{dados}-->', '',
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
        for linha in corpo.splitlines():
            m = _DADOS.match(linha.strip())
            if not m:
                continue
            try:
                d = json.loads(m.group(1))
                lidas.append(Homologacao(
                    pessoa=d['pessoa'],
                    autor_login=(c.get('user') or {}).get('login', ''),
                    veredito=d['veredito'],
                    criterios=dict(d.get('criterios', {})),
                    comentario=d.get('comentario', ''),
                    quando=d.get('quando', '')))
            except (ValueError, KeyError, TypeError):
                pass
            break
    return lidas


def registrar(gh, pr: int, h: Homologacao, origem: str) -> list[str]:
    base = f'repos/{gh.repo}/issues'
    acoes: list[str] = []
    gh.post(f'{base}/{pr}/comments', {'body': formatar_comentario(h)})
    acoes.append('Homologação registrada no PR.')
    if h.veredito == 'nao':
        gh.post(f'{base}/{pr}/labels', {'labels': ['refazer']})
        try:
            gh.delete(f'{base}/{pr}/labels/homologacao')
        except GitHubIndisponivel as erro:
            if 'HTTP 404' not in str(erro):  # 404: o PR não tinha o label; nada a remover
                raise
        acoes.append('Marcado para refazer; saiu da etapa de homologação.')
    elif h.veredito in POSITIVOS:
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
    return acoes
