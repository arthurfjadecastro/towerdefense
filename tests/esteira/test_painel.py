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
        ('GET', f'{R}/issues?milestone=1&state=all&per_page=100'): list(issues),
        ('GET', f'{R}/pulls?state=open&per_page=100'): list(prs),
        ('GET', f'{R}/actions/runs?per_page=1&branch=main'):
            {'workflow_runs': [run] if run else []},
        ('GET', f'{R}/pages'): pages,
    }
    r.update(extra or {})
    return r


def coleta(pessoa='Arthur', local=False, sprint=None, **kw):
    gh = FakeGitHub(respostas(**kw))
    return coletar(gh, pessoa, local, sprint if sprint is not None else {'Milestone no GitHub': 'Sprint 1'})


PR_JOHN = {('GET', f'{R}/pulls/7/commits?per_page=100'): [commit('John')],
           ('GET', f'{R}/issues/7/comments?per_page=100'): []}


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
                   extra={('GET', f'{R}/pulls/3/commits?per_page=100'): [commit('Arthur')],
                          ('GET', f'{R}/issues/3/comments?per_page=100'): []})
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


def com_label(label, itens):
    """Resposta da busca de itens abertos com um label restrito (uma busca por label)."""
    return {('GET', f'{R}/issues?labels={label}&state=open&per_page=100'): list(itens)}


def eventos(n, *rotulos):
    """Eventos `labeled` do item n, na ordem: pares (label, login)."""
    return {('GET', f'{R}/issues/{n}/events?per_page=100'): [
        {'event': 'labeled', 'label': {'name': l}, 'actor': {'login': quem}} for l, quem in rotulos]}


class TestEsperando(unittest.TestCase):
    def test_label_invalido_vira_alerta(self):
        p = coleta(prs=[pr(9, ['aprovado-arthur'])],
                   extra={**com_label('aprovado-arthur', [pr(9, ['aprovado-arthur'])]),
                          **eventos(9, ('aprovado-arthur', 'Johnmaycon15')),
                          ('GET', f'{R}/pulls/9/commits?per_page=100'): [commit('Arthur')],
                          ('GET', f'{R}/issues/9/comments?per_page=100'): []})
        self.assertIn('Label aprovado-arthur no #9 foi colocado por Johnmaycon15 e será ignorado',
                      p.alertas)
        self.assertIn('Label aprovado-arthur no #9', renderizar(p))

    def test_label_do_arthur_nao_alerta(self):
        p = coleta(issues=[issue(4, ['refazer'])],
                   extra={**com_label('refazer', [issue(4, ['refazer'])]),
                          **eventos(4, ('refazer', 'Johnmaycon15'), ('refazer', 'arthurfjadecastro'))})
        self.assertEqual(p.alertas, [])

    def test_refazer_do_nao_homologo_do_john_nao_alerta(self):
        pr7 = pr(7, ['refazer'])
        p = coleta(prs=[pr7],
                   extra={**PR_JOHN, **com_label('refazer', [pr7]),
                          **eventos(7, ('refazer', 'Johnmaycon15')),
                          ('GET', f'{R}/issues/7/comments?per_page=100'): [
                              comentario_hom('John', 'Johnmaycon15', veredito='nao')]})
        self.assertEqual(p.alertas, [])

    def test_refazer_do_john_sem_nao_homologo_alerta(self):
        pr7 = pr(7, ['refazer'])
        for comentarios in ([], [comentario_hom('John', 'claude-bot', veredito='nao')]):
            p = coleta(prs=[pr7],
                       extra={**PR_JOHN, **com_label('refazer', [pr7]),
                              **eventos(7, ('refazer', 'Johnmaycon15')),
                              ('GET', f'{R}/issues/7/comments?per_page=100'): comentarios})
            self.assertEqual(p.alertas, ['Label refazer no #7 foi colocado por Johnmaycon15 e será ignorado'])

    def test_ideia_nova_fora_da_sprint_tambem_alerta(self):
        ideia = issue(12, ['ideia', 'entrada', 'pronto-para-agente'])  # "novo": sem milestone
        p = coleta(extra={**com_label('pronto-para-agente', [ideia]),
                          **eventos(12, ('pronto-para-agente', 'Johnmaycon15'))})
        self.assertIn('Label pronto-para-agente no #12 foi colocado por Johnmaycon15 e será ignorado',
                      p.alertas)

    def test_uma_busca_por_label_restrito(self):
        gh = FakeGitHub(respostas())
        coletar(gh, 'Arthur', False, {'Milestone no GitHub': 'Sprint 1'})
        buscas = sorted(c for m, c, d in gh.chamadas if '?labels=' in c)
        self.assertEqual(buscas, [f'{R}/issues?labels={l}&state=open&per_page=100'
                                  for l in ('aprovado-arthur', 'pronto-para-agente', 'refazer')])

    def test_pr_aberto_pelo_john_e_do_john(self):
        # commits feitos na nuvem com outro nome; o autor do PR é o John
        pr7 = {**pr(7), 'user': {'login': 'Johnmaycon15'}}
        p = coleta(prs=[pr7], extra={('GET', f'{R}/pulls/7/commits?per_page=100'): [commit('Claude')],
                                     ('GET', f'{R}/issues/7/comments?per_page=100'): []})
        self.assertIn('Revisar PR do John', montar_menu(p))

    def test_arthur_espera_pr_do_john_e_decisao(self):
        d = issue(5, ['decisao'])
        p = coleta(prs=[pr(7)], issues=[d],
                   extra={**PR_JOHN, ('GET', f'{R}/issues/5/comments?per_page=100'):
                          [{'body': '@arthurfjadecastro qual cor?', 'user': {'login': 'x'}}]})
        textos = [i.texto for i in esperando(p)]
        self.assertEqual(len(textos), 2)
        self.assertTrue(any('#7' in t for t in textos))
        self.assertTrue(any('#5' in t for t in textos))

    def test_arthur_pr_do_john_ja_homologado_nao_espera(self):
        extra = {**PR_JOHN, ('GET', f'{R}/issues/7/comments?per_page=100'): [
            comentario_hom('Arthur', 'arthurfjadecastro')]}
        p = coleta(prs=[pr(7)], extra=extra)
        self.assertEqual(esperando(p), [])

    def test_homologacao_de_versao_anterior_nao_tira_da_revisao(self):
        extra = {**PR_JOHN, ('GET', f'{R}/issues/7/comments?per_page=100'): [
            comentario_hom('Arthur', 'arthurfjadecastro', sha='antigo')]}
        p = coleta(prs=[pr(7)], extra=extra)
        self.assertIn('Revisar PR do John', montar_menu(p))

    def test_arthur_declarado_pela_conta_do_john_nao_tira_da_revisao(self):
        extra = {**PR_JOHN, ('GET', f'{R}/issues/7/comments?per_page=100'): [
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
                          ('GET', f'{R}/issues/5/comments?per_page=100'):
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


class TestPrazo(unittest.TestCase):
    def test_github_lento_mostra_o_que_ja_tem(self):
        from tools.esteira.github import GitHub
        respostas_json = {'actions/runs?per_page=1&branch=main': '{"workflow_runs": [{"conclusion": "failure"}]}',
                          'pages': '{"html_url": "https://site"}'}
        agora = [0.0]

        def executar(args, entrada, limite):
            agora[0] += 15  # cada chamada demora 15 s
            return 0, respostas_json.get(args[4].replace(R + '/', ''), '[]')

        gh = GitHub(REPO, executar, timeout=10, prazo=40, relogio=lambda: agora[0])
        p = coletar(gh, 'Arthur', False, {'Milestone no GitHub': 'Sprint 1'})
        self.assertEqual(p.erro, 'GitHub lento; tente de novo')
        self.assertEqual(p.ultimo_build, {'conclusion': 'failure'})
        self.assertEqual(p.link_dia, 'https://site')
        self.assertIn('GitHub lento; tente de novo', renderizar(p))
        self.assertIn('Ver o que quebrou', montar_menu(p))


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
