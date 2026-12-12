"""Cenário rico da coleta do painel (#194): pedidos, PRs do John (pelo autor e pela marca),
homologação, etiquetas restritas, comentário de fora da equipe, estrutura e dependências.
Desde o #261, a linha do marco (`Branch` e `Link`) e a última execução do jogo nela.
Desde o #211, o marco atual (Marco 1, etiqueta `marco-1`) no lugar da sprint: as issues do marco
vêm pela consulta por etiqueta, que também traz um PR (ignorado) e uma história fechada.

`saida_cenario_coleta.txt` é a fotografia da saída do `painel` e do `pendencias` com este cenário
(gravada pela primeira vez com a coleta de antes do #194): o teste exige que a saída continue igual.
Para regravar, quando a mudança na saída for de propósito: `python -m tests.esteira.cenario_coleta`.
"""
import json
from datetime import date
from pathlib import Path

from tools.esteira.homologacao import MARCADOR
from tools.esteira.pedidos import MARCADOR_RESPOSTA

REPO = 'arthurfjadecastro/towerdefense'
R = f'repos/{REPO}'
ARTHUR, JOHN = 'arthurfjadecastro', 'Johnmaycon15'
MARCO = {'Marco': '1 · Núcleo', 'Etiqueta': 'marco-1', 'Objetivo': 'núcleo jogável',
         'Branch': 'versao-em-teste/marco-1', 'Link': 'https://x/teste/'}  # #261: a linha do marco
HOJE = date(2026, 12, 2)
CRITERIOS = '## Critérios de aceite\n- [ ] funciona\n'


def _issue(n, labels=(), assignee=None, corpo='', state='open', autor=ARTHUR, titulo=None):
    return {'number': n, 'title': titulo or f'Issue {n}', 'html_url': f'https://x/issues/{n}',
            'state': state, 'body': corpo, 'user': {'login': autor},
            'labels': [{'name': l} for l in labels],
            'assignees': [{'login': assignee}] if assignee else [],
            'created_at': '2026-12-01T10:00:00Z'}


def _pr(n, labels=(), autor=ARTHUR, titulo=None, corpo=''):
    return {'number': n, 'title': titulo or f'PR {n}', 'html_url': f'https://x/pull/{n}', 'body': corpo,
            'labels': [{'name': l} for l in labels], 'head': {'sha': f'sha{n}'}, 'user': {'login': autor}}


def _commit(nome, msg='x', login=None):
    return {'commit': {'author': {'name': nome}, 'message': msg}, 'author': {'login': login} if login else None}


def _homologacao(pessoa, login, sha, veredito='homologo', assoc=None):
    corpo = f'{MARCADOR}\n<!--json:' + json.dumps({'pessoa': pessoa, 'veredito': veredito, 'criterios': {},
                                                    'comentario': '', 'sha': sha}) + '-->'
    c = {'body': corpo, 'user': {'login': login}, 'created_at': '2026-12-01T10:00:00Z'}
    if assoc:
        c['author_association'] = assoc
    return c


def _resposta(pessoa, login, opcao='A', quando='2026-12-01T12:00:00Z', assoc=None):
    c = {'body': f'{MARCADOR_RESPOSTA}\n<!--json:' + json.dumps({'pessoa': pessoa, 'opcao': opcao, 'comentario': '',
                                                                 'quando': quando}) + '-->',
         'user': {'login': login}}
    if assoc:
        c['author_association'] = assoc
    return c


def _pedido(n, titulo, quem, criada='2026-12-01T10:00:00Z', marco=()):
    corpo = ('## Pergunta\nQual?\n\n## Opções\n- A: um\n- B: dois\n\n## Recomendação\nA\n\n## Quem responde\n'
             + '\n'.join(f'- {q}' for q in quem) + '\n\n## Regra\ntodos\n')
    i = _issue(n, ['decisao', 'P1', *marco], corpo=corpo, titulo=titulo)
    i['created_at'] = criada
    return i


def _eventos(*rotulos):
    return [{'event': 'labeled', 'label': {'name': l}, 'actor': {'login': quem}} for l, quem in rotulos]


def respostas_do_cenario() -> dict:
    p5 = _pedido(5, 'D5 · Cor da torre', ('Arthur', 'John'), marco=['marco-1'])
    p6 = _pedido(6, 'D6 · Só do Arthur', ('Arthur',), criada='2026-11-20T10:00:00Z')
    i10 = _issue(10, ['historia', 'P1', 'tam-M', 'refinando', 'marco-1'], corpo=CRITERIOS + '\nDepende de: #11')
    i11 = _issue(11, ['decisao', 'P2', 'marco-1'], corpo='texto livre', titulo='D3 · antiga')
    i12 = _issue(12, ['tarefa', 'P2', 'em-andamento', 'marco-1'], assignee=JOHN)
    i13 = _issue(13, ['historia', 'P0', 'tam-P', 'refinando', 'marco-1'], corpo=CRITERIOS)
    i14 = _issue(14, ['tarefa', 'P3', 'marco-1'], state='closed')
    i15 = _issue(15, ['historia', 'P1', 'tam-P', 'marco-1'], state='closed')
    i30 = _issue(30, ['tarefa', 'P1', 'refinando'], autor=JOHN, titulo='Soltinha do John')
    i31 = _issue(31, ['epico', 'P1', 'refinando'])
    i32 = _issue(32, ['historia', 'P2', 'tam-P', 'refinando'])
    i33 = _issue(33, ['tarefa', 'P0', 'refinando'], assignee='x', titulo='Corrigir tiro')
    i34 = _issue(34, ['entrada'], assignee=ARTHUR, titulo='Ideia do Arthur')
    i35 = _issue(35, ['historia', 'P1', 'tam-M', 'pronto-para-agente'], corpo=CRITERIOS + '\nDepende de: #11')
    prs = [_pr(20, autor=JOHN, titulo='Torre do John', corpo='Closes #12'),
           _pr(21, ['refazer'], titulo='Mapa pela nuvem', corpo='Closes #13'),
           _pr(22, ['homologacao'], titulo='Briefing', corpo='Closes #10'),
           _pr(23, titulo='Ajuste do Arthur'),
           _pr(24, ['aprovado-arthur'], titulo='Aprovado sem o Arthur')]
    pr_do_marco = {**_pr(25, ['marco-1'], titulo='PR com a etiqueta do marco'), 'state': 'open', 'pull_request': {}}
    do_marco = [i10, i11, i12, i13, i14, i15, p5, pr_do_marco]  # a consulta por etiqueta traz PRs também
    abertas = [i10, i11, i12, i13, p5, p6, i30, i31, i32, i33, i34, i35]
    r = {
        ('GET', f'{R}/actions/workflows/jogo.yml/runs?per_page=1&branch=main'):
            {'workflow_runs': [{'conclusion': 'failure', 'html_url': 'https://x/run'}]},
        ('GET', f'{R}/pages'): {'html_url': 'https://site'},
        ('GET', f'{R}/actions/workflows/jogo.yml/runs?per_page=1&branch=versao-em-teste/marco-1'):
            {'workflow_runs': [{'status': 'completed', 'conclusion': 'success', 'html_url': 'https://x/run/2'}]},
        ('GET', f'{R}/issues?labels=marco-1&state=all&per_page=100'): do_marco,
        ('GET', f'{R}/pulls?state=open&per_page=100'): prs,
        ('GET', f'{R}/issues?labels=decisao&state=open&per_page=100'): [p5, i11, p6],
        ('GET', f'{R}/issues?state=open&per_page=100'): abertas,
        ('GET', f'{R}/issues?labels=aprovado-arthur&state=open&per_page=100'): [prs[4]],
        ('GET', f'{R}/issues?labels=refazer&state=open&per_page=100'): [prs[1]],
        ('GET', f'{R}/issues/5/comments?per_page=100'): [_resposta('Arthur', ARTHUR)],
        ('GET', f'{R}/issues/6/comments?per_page=100'): [_resposta('Arthur', 'estranho', assoc='NONE')],
        ('GET', f'{R}/issues/11/comments?per_page=100'): [
            {'body': '@arthurfjadecastro e John, qual cor?', 'user': {'login': 'x'}}],
        ('GET', f'{R}/pulls/20/commits?per_page=100'): [_commit('Claude')],
        ('GET', f'{R}/pulls/21/commits?per_page=100'): [_commit('Claude', 'Mapa\n\nFeito-por: John')],
        ('GET', f'{R}/pulls/22/commits?per_page=100'): [_commit('Agente PC')],
        ('GET', f'{R}/pulls/23/commits?per_page=100'): [_commit('Arthur', login=ARTHUR)],
        ('GET', f'{R}/pulls/24/commits?per_page=100'): [_commit('Arthur', login=ARTHUR)],
        ('GET', f'{R}/issues/20/comments?per_page=100'): [],
        ('GET', f'{R}/issues/21/comments?per_page=100'): [_homologacao('John', JOHN, 'sha21', 'nao')],
        ('GET', f'{R}/issues/22/comments?per_page=100'): [
            _homologacao('Arthur', 'estranho', 'sha22', assoc='CONTRIBUTOR')],
        ('GET', f'{R}/issues/23/comments?per_page=100'): [],
        ('GET', f'{R}/issues/24/comments?per_page=100'): [],
        ('GET', f'{R}/issues/10/sub_issues?per_page=100'): [],
        ('GET', f'{R}/issues/13/sub_issues?per_page=100'): [],
        ('GET', f'{R}/issues/31/sub_issues?per_page=100'): [{'number': 10}],
        ('GET', f'{R}/issues/32/sub_issues?per_page=100'): [],
        ('GET', f'{R}/issues/35/sub_issues?per_page=100'): [],
        ('GET', f'{R}/issues/21/events?per_page=100'): _eventos(('refazer', JOHN)),
        ('GET', f'{R}/issues/24/events?per_page=100'): _eventos(('aprovado-arthur', JOHN)),
    }
    return r


def saidas(coletar, renderizar, pendencias, FakeGitHub) -> str:
    """As saídas do `painel` e do `pendencias` para Arthur e John, com o mesmo cenário."""
    blocos = []
    for pessoa in ('Arthur', 'John'):
        p = coletar(FakeGitHub(respostas_do_cenario(), repo=REPO), pessoa, True, dict(MARCO))
        p.hoje = HOJE
        blocos += [f'===== painel {pessoa}', renderizar(p), f'===== pendencias {pessoa}', pendencias(p)]
    return '\n'.join(blocos) + '\n'


FOTOGRAFIA = Path(__file__).with_name('saida_cenario_coleta.txt')


def regravar() -> None:
    """Grava a saída atual do cenário como a nova fotografia (fim de linha LF)."""
    from tests.esteira.fake_github import FakeGitHub
    from tools.esteira.cli import _pendencias
    from tools.esteira.painel import coletar, renderizar
    FOTOGRAFIA.write_text(saidas(coletar, renderizar, _pendencias, FakeGitHub), encoding='utf-8', newline='\n')


if __name__ == '__main__':
    regravar()
    print(f'Regravado: {FOTOGRAFIA}')
