import io
import unittest
from contextlib import redirect_stdout

from tests.esteira.fake_github import FakeGitHub
from tools.esteira import cli
from tools.esteira.github import GitHubIndisponivel
from tools.esteira.progresso import Dados, barra, coletar, montar_texto

REPO = 'arthurfjadecastro/towerdefense'
R = f'repos/{REPO}'
SPRINT = {'Sprint': '1', 'Milestone no GitHub': 'Sprint 1'}


def lab(*nomes):
    return [{'name': n} for n in nomes]


def hist(n, estado='open', *etiquetas, titulo=None):
    return {'number': n, 'title': titulo or f'História {n}', 'state': estado,
            'labels': lab('historia', *etiquetas)}


def pr(n, sha='abc'):
    return {'number': n, 'title': f'PR {n}', 'head': {'sha': sha}}


def runs(*pares):
    return {'check_runs': [{'name': 'testes', 'status': s, 'conclusion': c} for s, c in pares]}


def base(historias=(), decisoes=(), prs=(), checks=None, milestones=(), itens_sprint=None, extra=None):
    r = {
        ('GET', f'{R}/issues?labels=historia&state=all&per_page=100'): list(historias),
        ('GET', f'{R}/issues?labels=decisao&state=all&per_page=100'): list(decisoes),
        ('GET', f'{R}/pulls?state=open&per_page=100'): list(prs),
        ('GET', f'{R}/milestones?state=all&per_page=100'): list(milestones),
    }
    for sha, resposta in (checks or {}).items():
        r[('GET', f'{R}/commits/{sha}/check-runs')] = resposta
    for numero, itens in (itens_sprint or {}).items():
        r[('GET', f'{R}/issues?milestone={numero}&state=all&per_page=100')] = itens
    r.update(extra or {})
    return r


class TestBarra(unittest.TestCase):
    def test_zero_por_cento(self):
        self.assertEqual(barra(0, 100), '░' * 20)

    def test_um_de_cem_mostra_um_quadrado(self):
        self.assertEqual(barra(1, 100), '█' + '░' * 19)

    def test_metade(self):
        self.assertEqual(barra(50, 100), '█' * 10 + '░' * 10)

    def test_noventa_e_nove_nunca_enche(self):
        self.assertEqual(barra(99, 100), '█' * 19 + '░')

    def test_cem_por_cento(self):
        self.assertEqual(barra(100, 100), '█' * 20)

    def test_total_zero_nao_tem_barra(self):
        self.assertIsNone(barra(0, 0))

    def test_arredonda_para_baixo(self):
        self.assertEqual(barra(28, 32), '█' * 17 + '░' * 3)


class TestHistorias(unittest.TestCase):
    def dados(self, historias, **kw):
        return coletar(FakeGitHub(base(historias, **kw)), SPRINT)

    def test_entregue_conta_cada_etiqueta(self):
        historias = [hist(1, 'open', 'marco-1'),
                     hist(2, 'open', 'marco-1', 'testes-automaticos'),
                     hist(3, 'open', 'marco-1', 'homologacao'),
                     hist(4, 'open', 'marco-1', 'homologado'),
                     hist(5, 'open', 'marco-1', 'aprovado-arthur'),
                     hist(6, 'closed', 'marco-1'),
                     hist(7, 'open', 'marco-1', 'em-andamento')]
        d = self.dados(historias)
        self.assertEqual(d.marcos['marco-1'], (7, 5, 3))  # total, entregues, homologadas

    def test_homologada_e_homologado_aprovado_ou_fechada(self):
        historias = [hist(1, 'open', 'marco-1', 'homologacao'), hist(2, 'open', 'marco-1', 'homologado'),
                     hist(3, 'open', 'marco-1', 'aprovado-arthur'), hist(4, 'closed', 'marco-1')]
        self.assertEqual(self.dados(historias).marcos['marco-1'], (4, 4, 3))

    def test_marco_sem_historia_aberta_nao_aparece(self):
        historias = [hist(1, 'closed', 'marco-1'), hist(2, 'open', 'marco-2')]
        d = self.dados(historias)
        self.assertEqual(list(d.marcos), ['marco-2'])

    def test_dois_marcos_aparecem_os_dois(self):
        historias = [hist(1, 'open', 'marco-1'), hist(2, 'open', 'marco-2'), hist(3, 'closed', 'marco-2')]
        texto = montar_texto(self.dados(historias))
        self.assertIn('Histórias do Marco 1', texto)
        self.assertIn('Histórias do Marco 2', texto)
        self.assertIn('Homologação do Marco 2', texto)

    def test_historia_sem_marco_nao_entra(self):
        d = self.dados([hist(1, 'open')])
        self.assertEqual(d.marcos, {})

    def test_issue_que_e_pr_nao_entra(self):
        item = hist(1, 'open', 'marco-1')
        item['pull_request'] = {}
        self.assertEqual(self.dados([item]).marcos, {})

    def test_falta_entregar_lista_so_as_nao_entregues(self):
        historias = [hist(1, 'open', 'marco-1', titulo='Torre atira'),
                     hist(2, 'open', 'marco-1', 'homologado', titulo='Já feita')]
        texto = montar_texto(self.dados(historias))
        self.assertIn('Falta entregar', texto)
        self.assertIn('#1 Torre atira', texto)
        self.assertNotIn('#2 Já feita', texto)

    def test_lista_corta_em_dez(self):
        historias = [hist(n, 'open', 'marco-1') for n in range(1, 14)]
        texto = montar_texto(self.dados(historias))
        self.assertIn('#10 História 10', texto)
        self.assertNotIn('#11 História 11', texto)
        self.assertIn('e mais 3', texto)


class TestDecisoes(unittest.TestCase):
    def test_fechadas_sobre_o_total(self):
        decisoes = [{'number': 1, 'title': 'D1', 'state': 'closed'},
                    {'number': 2, 'title': 'D2', 'state': 'closed'},
                    {'number': 3, 'title': 'D3 aberta', 'state': 'open', 'body': 'sem seções'}]
        d = coletar(FakeGitHub(base(decisoes=decisoes, extra={
            ('GET', f'{R}/issues/3/comments?per_page=100'): []})), SPRINT)
        self.assertEqual((d.decisoes_total, d.decisoes_fechadas), (3, 2))
        self.assertEqual([(n, t) for n, t, _ in d.decisoes_abertas], [(3, 'D3 aberta')])
        self.assertIn('#3 D3 aberta', montar_texto(d))

    def test_diz_quem_falta_responder(self):
        corpo = ('## Pergunta\nQual?\n\n## Opções\n- A: um\n- B: dois\n\n'
                 '## Quem responde\n- Arthur\n- John\n')
        resposta = {'user': {'login': 'arthurfjadecastro'}, 'created_at': '2026-12-01T10:00:00Z',
                    'body': '<!-- esteira:resposta:v1 -->\n<!--json:{"pessoa": "Arthur", "opcao": "A", '
                            '"comentario": "", "quando": "2026-12-01T10:00:00Z"}-->\n\nResposta'}
        decisoes = [{'number': 5, 'title': 'D5 pedido', 'state': 'open', 'body': corpo}]
        d = coletar(FakeGitHub(base(decisoes=decisoes, extra={
            ('GET', f'{R}/issues/5/comments?per_page=100'): [resposta]})), SPRINT)
        self.assertEqual(d.decisoes_abertas, [(5, 'D5 pedido', ['John'])])
        self.assertIn('#5 D5 pedido (falta: John)', montar_texto(d))


class TestPrs(unittest.TestCase):
    def dados(self, prs, checks):
        return coletar(FakeGitHub(base(prs=prs, checks=checks)), SPRINT)

    def test_verde_pendente_e_falha(self):
        d = self.dados([pr(1, 'a'), pr(2, 'b'), pr(3, 'c')],
                       {'a': runs(('completed', 'success')),
                        'b': runs(('in_progress', None)),
                        'c': runs(('completed', 'failure'))})
        self.assertEqual((d.prs_total, d.prs_verdes, d.prs_pendentes), (3, 1, 1))
        self.assertEqual(d.prs_falhando, [(3, 'PR 3')])
        texto = montar_texto(d)
        self.assertIn('(1 pendente)', texto)
        self.assertIn('#3 PR 3', texto)

    def test_pendente_nao_conta_como_verde(self):
        d = self.dados([pr(1, 'a')], {'a': runs(('completed', 'success'), ('queued', None))})
        self.assertEqual((d.prs_verdes, d.prs_pendentes), (0, 1))

    def test_sem_verificacoes_e_pendente(self):
        d = self.dados([pr(1, 'a')], {'a': runs()})
        self.assertEqual((d.prs_verdes, d.prs_pendentes, d.prs_falhando), (0, 1, []))

    def test_sem_falha_nao_mostra_lista(self):
        d = self.dados([pr(1, 'a')], {'a': runs(('completed', 'success'))})
        self.assertNotIn('PRs com teste falhando', montar_texto(d))


class TestSprint(unittest.TestCase):
    def test_fechadas_sobre_o_total_do_milestone(self):
        itens = [{'number': 1, 'state': 'closed'}, {'number': 2, 'state': 'open'},
                 {'number': 3, 'state': 'closed', 'pull_request': {}}]
        d = coletar(FakeGitHub(base(milestones=[{'number': 5, 'title': 'Sprint 1'}],
                                    itens_sprint={5: itens})), SPRINT)
        self.assertEqual((d.sprint_nome, d.sprint_total, d.sprint_fechadas), ('Sprint 1', 2, 1))

    def test_sem_milestone_diz_sem_dados(self):
        d = coletar(FakeGitHub(base()), SPRINT)
        self.assertEqual(d.sprint_total, 0)
        self.assertRegex(montar_texto(d), r'Sprint 1\s+sem dados')

    def test_sem_secao_no_roadmap(self):
        d = coletar(FakeGitHub(base()), {})
        self.assertIn('Sprint atual', montar_texto(d))
        self.assertIn('sem dados', montar_texto(d))


class TestTexto(unittest.TestCase):
    def test_formato_das_linhas_alinhado(self):
        d = Dados(marcos={'marco-1': (32, 28, 0)}, decisoes_total=33, decisoes_fechadas=31,
                  prs_total=35, prs_verdes=35, sprint_nome='Sprint 1', sprint_total=23, sprint_fechadas=18)
        linhas = montar_texto(d).splitlines()
        self.assertEqual(linhas[0], 'Histórias do Marco 1      █████████████████░░░  28 de 32   88%')
        self.assertEqual(linhas[1], 'Homologação do Marco 1    ░░░░░░░░░░░░░░░░░░░░   0 de 32    0%')
        self.assertEqual(linhas[2], 'Decisões                  ██████████████████░░  31 de 33   94%')
        self.assertEqual(linhas[3], 'PRs com testes verdes     ████████████████████  35 de 35  100%')
        self.assertEqual(linhas[4], 'Sprint 1                  ███████████████░░░░░  18 de 23   78%')

    def test_total_zero_vira_sem_dados(self):
        texto = montar_texto(Dados())
        self.assertRegex(texto, r'Decisões\s+sem dados')
        self.assertRegex(texto, r'PRs com testes verdes\s+sem dados')
        self.assertNotIn('█', texto)
        self.assertNotIn('░', texto)

    def test_sem_marco_em_andamento(self):
        self.assertRegex(montar_texto(Dados()), r'Histórias do marco\s+sem dados')

    def test_erro_vira_mensagem_sem_barras(self):
        texto = montar_texto(Dados(erro='sem rede'))
        self.assertIn('GitHub indisponível', texto)
        self.assertNotIn('░', texto)


class TestForaDoAr(unittest.TestCase):
    def test_coletar_registra_o_erro(self):
        gh = FakeGitHub({('GET', f'{R}/issues?labels=historia&state=all&per_page=100'):
                         GitHubIndisponivel('sem rede')})
        d = coletar(gh, SPRINT)
        self.assertIn('sem rede', d.erro)

    def test_comando_nunca_quebra(self):
        gh = FakeGitHub({('GET', f'{R}/issues?labels=historia&state=all&per_page=100'):
                         GitHubIndisponivel('sem rede')})
        saida = io.StringIO()
        with redirect_stdout(saida):
            codigo = cli.main(['progresso', '--pessoa', 'Arthur'], gh=gh)
        self.assertEqual(codigo, 0)
        self.assertIn('GitHub indisponível', saida.getvalue())
        self.assertNotIn('Traceback', saida.getvalue())

    def test_comando_funciona_sem_pessoa(self):
        gh = FakeGitHub(base())
        saida = io.StringIO()
        with redirect_stdout(saida):
            codigo = cli.main(['progresso'], gh=gh)
        self.assertEqual(codigo, 0)
        self.assertIn('Decisões', saida.getvalue())

    def test_comando_nunca_escreve(self):
        gh = FakeGitHub(base(historias=[hist(1, 'open', 'marco-1')]))
        with redirect_stdout(io.StringIO()):
            cli.main(['progresso', '--pessoa', 'John'], gh=gh)
        self.assertTrue(all(m == 'GET' for m, _, _ in gh.chamadas))


if __name__ == '__main__':
    unittest.main()
