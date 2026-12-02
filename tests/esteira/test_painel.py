import json
import tempfile
import unittest
from datetime import date
from pathlib import Path

from tests.esteira.fake_github import FakeGitHub
from tools.esteira.github import GitHubIndisponivel
from tools.esteira.homologacao import MARCADOR
from tools.esteira.painel import coletar, esperando, ler_sprint, montar_menu, renderizar

REPO = 'arthurfjadecastro/towerdefense'
R = f'repos/{REPO}'


def commit(autor='John', msg='x'):
    return {'commit': {'author': {'name': autor}, 'message': msg}}


def pr(n, labels=(), titulo='PR', sha=None):
    return {'number': n, 'title': titulo, 'html_url': f'https://x/pull/{n}',
            'labels': [{'name': l} for l in labels], 'head': {'sha': sha or f'sha{n}'}}


def comentario_hom(pessoa, login, sha='sha7', veredito='homologo'):
    corpo = (f'{MARCADOR}\n<!--json:' + json.dumps({
        'pessoa': pessoa, 'veredito': veredito, 'criterios': {}, 'comentario': '', 'sha': sha}) + '-->')
    return {'body': corpo, 'user': {'login': login}, 'created_at': '2026-12-01T10:00:00Z'}


def issue(n, labels=(), assignee=None, corpo='', state='open'):
    return {'number': n, 'title': f'Issue {n}', 'html_url': f'https://x/issues/{n}',
            'state': state, 'body': corpo,
            'labels': [{'name': l} for l in labels],
            'assignees': [{'login': assignee}] if assignee else []}


def respostas(prs=(), issues=(), run=None, pages=None, extra=None):
    r = {
        ('GET', f'{R}/milestones'): [{'number': 1, 'title': 'Sprint 1'}],
        ('GET', f'{R}/issues?milestone=1&state=all'): list(issues),
        ('GET', f'{R}/pulls?state=open'): list(prs),
        ('GET', f'{R}/actions/runs?per_page=1&branch=main'):
            {'workflow_runs': [run] if run else []},
        ('GET', f'{R}/pages'): pages,
    }
    r.update(extra or {})
    return r


def coleta(pessoa='Arthur', local=False, sprint=None, **kw):
    gh = FakeGitHub(respostas(**kw))
    return coletar(gh, pessoa, local, sprint if sprint is not None else {'Milestone no GitHub': 'Sprint 1'})


PR_JOHN = {('GET', f'{R}/pulls/7/commits'): [commit('John')],
           ('GET', f'{R}/issues/7/comments'): []}


class TestMenu(unittest.TestCase):
    def test_build_quebrado_vem_primeiro(self):
        p = coleta(run={'conclusion': 'failure', 'html_url': 'https://x/run'})
        self.assertEqual(montar_menu(p)[0], 'Ver o que quebrou')

    def test_pr_do_john_no_topo_para_arthur(self):
        kw = dict(prs=[pr(7)], extra=PR_JOHN, pages={'html_url': 'https://site'})
        m = montar_menu(coleta('Arthur', **kw))
        self.assertLess(m.index('Revisar PR do John'), m.index('Testar'))
        self.assertNotIn('Revisar PR do John', montar_menu(coleta('John', **kw)))

    def test_testar_some_sem_nada(self):
        self.assertNotIn('Testar', montar_menu(coleta()))

    def test_testar_aparece_com_pr_homologacao(self):
        p = coleta(prs=[pr(3, ['homologacao'])],
                   extra={('GET', f'{R}/pulls/3/commits'): [commit('Arthur')],
                          ('GET', f'{R}/issues/3/comments'): []})
        self.assertIn('Testar', montar_menu(p))

    def test_opcoes_base_na_ordem(self):
        m = montar_menu(coleta(pages={'html_url': 'https://site'}))
        self.assertEqual(m, ['Testar', 'O que está comigo', 'Andamento completo',
                             'Adicionar algo novo',
                             'Gestão (riscos, decisões, roadmap, sprint)', 'Ajuda'])

    def test_fechar_sprint(self):
        self.assertIn('Fechar a sprint', montar_menu(coleta(sprint={'Etapa': 'revisão'})))
        self.assertIn('Fechar a sprint', montar_menu(coleta(sprint={'_restam': -1})))
        self.assertNotIn('Fechar a sprint', montar_menu(coleta(sprint={'_restam': 2})))

    def test_john_nunca_ve_aprovar(self):
        p = coleta('John', prs=[pr(7)], extra=PR_JOHN, pages={'html_url': 'https://s'},
                   run={'conclusion': 'failure'})
        m = montar_menu(p)
        self.assertFalse([o for o in m if 'Aprovar' in o])
        self.assertIn('Ver o que espera o Arthur', m)

    def test_arthur_local_ve_pc(self):
        self.assertIn('Ver o que o PC está fazendo', montar_menu(coleta('Arthur', local=True)))
        self.assertNotIn('Ver o que o PC está fazendo', montar_menu(coleta('Arthur', local=False)))
        self.assertNotIn('Ver o que o PC está fazendo', montar_menu(coleta('John', local=True)))


class TestEsperando(unittest.TestCase):
    def test_label_invalido_vira_alerta(self):
        ev = [{'event': 'labeled', 'label': {'name': 'aprovado-arthur'},
               'actor': {'login': 'Johnmaycon15'}}]
        p = coleta(prs=[pr(9, ['aprovado-arthur'])],
                   extra={('GET', f'{R}/issues/9/events'): ev,
                          ('GET', f'{R}/pulls/9/commits'): [commit('Arthur')],
                          ('GET', f'{R}/issues/9/comments'): []})
        self.assertIn('Label aprovado-arthur no #9 foi colocado por Johnmaycon15 e será ignorado',
                      p.alertas)
        self.assertIn('Label aprovado-arthur no #9', renderizar(p))

    def test_label_do_arthur_nao_alerta(self):
        ev = [{'event': 'labeled', 'label': {'name': 'refazer'},
               'actor': {'login': 'Johnmaycon15'}},
              {'event': 'labeled', 'label': {'name': 'refazer'},
               'actor': {'login': 'arthurfjadecastro'}}]
        p = coleta(issues=[issue(4, ['refazer'])],
                   extra={('GET', f'{R}/issues/4/events'): ev})
        self.assertEqual(p.alertas, [])

    def test_arthur_espera_pr_do_john_e_decisao(self):
        d = issue(5, ['decisao'])
        p = coleta(prs=[pr(7)], issues=[d],
                   extra={**PR_JOHN, ('GET', f'{R}/issues/5/comments'):
                          [{'body': '@arthurfjadecastro qual cor?', 'user': {'login': 'x'}}]})
        textos = [i.texto for i in esperando(p)]
        self.assertEqual(len(textos), 2)
        self.assertTrue(any('#7' in t for t in textos))
        self.assertTrue(any('#5' in t for t in textos))

    def test_arthur_pr_do_john_ja_homologado_nao_espera(self):
        extra = {**PR_JOHN, ('GET', f'{R}/issues/7/comments'): [
            comentario_hom('Arthur', 'arthurfjadecastro')]}
        p = coleta(prs=[pr(7)], extra=extra)
        self.assertEqual(esperando(p), [])

    def test_homologacao_de_versao_anterior_nao_tira_da_revisao(self):
        extra = {**PR_JOHN, ('GET', f'{R}/issues/7/comments'): [
            comentario_hom('Arthur', 'arthurfjadecastro', sha='antigo')]}
        p = coleta(prs=[pr(7)], extra=extra)
        self.assertIn('Revisar PR do John', montar_menu(p))

    def test_arthur_declarado_pela_conta_do_john_nao_tira_da_revisao(self):
        extra = {**PR_JOHN, ('GET', f'{R}/issues/7/comments'): [
            comentario_hom('Arthur', 'Johnmaycon15')]}
        p = coleta(prs=[pr(7)], extra=extra)
        self.assertIn('Revisar PR do John', montar_menu(p))
        self.assertTrue(any('#7' in i.texto for i in esperando(p)))

    def test_arthur_issue_refinando_com_criterios(self):
        corpo = '## Critérios de aceite\n- [ ] funciona\n'
        p = coleta(issues=[issue(6, ['refinando'], corpo=corpo),
                           issue(8, ['refinando'], corpo='sem nada')])
        textos = [i.texto for i in esperando(p)]
        self.assertEqual(len(textos), 1)
        self.assertIn('#6', textos[0])

    def test_john_espera(self):
        d = issue(5, ['decisao'])
        p = coleta('John', prs=[pr(7, ['refazer'])],
                   issues=[issue(2, assignee='Johnmaycon15'), d, issue(3, assignee='Johnmaycon15', state='closed')],
                   extra={**PR_JOHN, ('GET', f'{R}/issues/7/events'): [],
                          ('GET', f'{R}/issues/5/comments'):
                              [{'body': 'John, o que acha?', 'user': {'login': 'x'}}]})
        textos = ' | '.join(i.texto for i in esperando(p))
        for n in ('#2', '#5', '#7'):
            self.assertIn(n, textos)
        self.assertNotIn('#3', textos)


class TestResiliencia(unittest.TestCase):
    def test_github_fora_do_ar(self):
        class Fora(FakeGitHub):
            def _chamar(self, *a, **k):
                raise GitHubIndisponivel('sem rede')
        p = coletar(Fora(), 'Arthur', False, {})
        self.assertTrue(p.erro)
        txt = renderizar(p)
        self.assertIn('GitHub indisponível', txt)
        self.assertIn('Ajuda', txt)
        self.assertIsInstance(montar_menu(p), list)

    def test_renderizar_cabecalho_e_numeracao(self):
        p = coleta(sprint={'Sprint': '1', 'Marco': '0 · Preparação', '_dia': 2, '_total': 7},
                   pages={'html_url': 'https://site'})
        txt = renderizar(p)
        self.assertIn('Sprint 1, dia 2 de 7', txt)
        self.assertIn('https://site', txt)
        self.assertIn('1. Testar', txt)
        self.assertNotIn('ESPERANDO VOCÊ', txt)


class TestLerSprint(unittest.TestCase):
    def _arq(self, texto):
        d = tempfile.mkdtemp()
        c = Path(d) / 'ROADMAP.md'
        c.write_text(texto, encoding='utf-8')
        return str(c)

    TEXTO = ('# R\n\n## Sprint atual\n\n- Sprint: 1\n- Datas: 2026-12-01 a 2026-12-07\n'
             '- Objetivo: algo: bom\n\n## Outra\n- X: y\n')

    def test_campos_e_calculos(self):
        s = ler_sprint(self._arq(self.TEXTO), hoje=date(2026, 12, 3))
        self.assertEqual(s['Sprint'], '1')
        self.assertEqual(s['Objetivo'], 'algo: bom')
        self.assertNotIn('X', s)
        self.assertEqual((s['_dia'], s['_total'], s['_restam']), (3, 7, 4))

    def test_limites(self):
        s = ler_sprint(self._arq(self.TEXTO), hoje=date(2026, 11, 20))
        self.assertEqual(s['_dia'], 0)
        s = ler_sprint(self._arq(self.TEXTO), hoje=date(2026, 12, 20))
        self.assertEqual((s['_dia'], s['_restam']), (7, -13))

    def test_sem_arquivo_ou_secao(self):
        self.assertEqual(ler_sprint('/nao/existe.md'), {})
        self.assertEqual(ler_sprint(self._arq('# nada\n')), {})

    def test_sem_datas(self):
        s = ler_sprint(self._arq('## Sprint atual\n- Sprint: 2\n'))
        self.assertEqual(s, {'Sprint': '2'})


if __name__ == '__main__':
    unittest.main()
