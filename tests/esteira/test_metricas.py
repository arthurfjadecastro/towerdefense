import io
import unittest
from contextlib import redirect_stdout

from tests.esteira.fake_github import FakeGitHub
from tools.esteira import cli
from tools.esteira.github import GitHubIndisponivel
from tools.esteira.metricas import Metricas, calcular, formatar

REPO = 'arthurfjadecastro/towerdefense'
R = f'repos/{REPO}'
ARTHUR, JOHN = 'arthurfjadecastro', 'Johnmaycon15'


def lab(*nomes):
    return [{'name': n} for n in nomes]


def ev(label, quando, ator=ARTHUR, evento='labeled'):
    return {'event': evento, 'created_at': quando, 'label': {'name': label}, 'actor': {'login': ator}}


def pr(n, merged, corpo=''):
    return {'number': n, 'merged_at': merged, 'body': corpo, 'state': 'closed'}


def commits(*shas):
    return [{'sha': s} for s in shas]


def checks(*runs):
    return {'check_runs': [{'name': n, 'status': 'completed', 'conclusion': c} for n, c in runs]}


def dados_sprint():
    """Sprint 1: janela de 2026-11-01T10:00Z até o fim do dia 2026-11-08."""
    r = {
        ('GET', f'{R}/milestones?state=all&per_page=100'): [
            {'number': 4, 'title': 'Sprint 0', 'created_at': '2026-10-01T10:00:00Z', 'due_on': '2026-10-08T07:00:00Z'},
            {'number': 5, 'title': 'Sprint 1', 'created_at': '2026-11-01T10:00:00Z', 'due_on': '2026-11-08T07:00:00Z'}],
        ('GET', f'{R}/issues?milestone=5&state=all&per_page=100'): [
            {'number': 10, 'state': 'closed', 'labels': lab('historia', 'tam-M'), 'closed_at': '2026-11-03T12:00:00Z'},
            {'number': 11, 'state': 'closed', 'labels': lab('historia', 'tam-G'), 'closed_at': '2026-11-05T12:00:00Z'},
            {'number': 12, 'state': 'open', 'labels': lab('historia', 'tam-P')},
            {'number': 13, 'state': 'closed', 'labels': lab('tarefa'), 'closed_at': '2026-11-02T12:00:00Z'},
            {'number': 14, 'state': 'closed', 'labels': lab('historia', 'tam-P'), 'closed_at': '2026-11-07T12:00:00Z'},
            {'number': 100, 'state': 'closed', 'labels': [], 'pull_request': {}}],
        ('GET', f'{R}/pulls?state=all&per_page=100'): [
            pr(100, '2026-11-03T12:00:00Z', 'Closes #10'),
            pr(101, '2026-11-05T12:00:00Z', 'Closes #11'),
            pr(102, '2026-11-06T12:00:00Z', 'sem história'),
            pr(103, '2026-10-30T12:00:00Z', 'Closes #99'),   # antes da janela
            pr(104, '2026-11-09T12:00:00Z', 'Closes #98'),   # depois da janela
            pr(105, None, 'Closes #97'),                      # nunca mesclado
            pr(106, '2026-11-07T12:00:00Z', 'Closes #14'),
            pr(107, '2026-11-08T20:00:00Z', 'sem história')],  # ainda no último dia
        # eventos da história: o último pronto-para-agente VÁLIDO (do Arthur) antes do merge
        ('GET', f'{R}/issues/10/events?per_page=100'): [
            ev('pronto-para-agente', '2026-11-01T12:00:00Z'),
            ev('pronto-para-agente', '2026-11-03T00:00:00Z'),              # vale: 12 h
            ev('pronto-para-agente', '2026-11-03T06:00:00Z', ator=JOHN),   # inválido (do John), mais novo
            ev('pronto-para-agente', '2026-11-04T00:00:00Z')],             # depois do merge
        ('GET', f'{R}/issues/11/events?per_page=100'): [ev('pronto-para-agente', '2026-11-04T12:00:00Z')],  # 24 h
        ('GET', f'{R}/issues/14/events?per_page=100'): [ev('pronto-para-agente', '2026-11-07T09:00:00Z')],  # 3 h
        # eventos dos PRs
        ('GET', f'{R}/issues/100/events?per_page=100'): [ev('homologado', '2026-11-03T10:00:00Z')],
        ('GET', f'{R}/issues/101/events?per_page=100'): [ev('refazer', '2026-11-04T10:00:00Z'),
                                                         ev('refazer', '2026-11-04T11:00:00Z', evento='unlabeled')],
        ('GET', f'{R}/issues/102/events?per_page=100'): [],
        ('GET', f'{R}/issues/106/events?per_page=100'): [],
        ('GET', f'{R}/issues/107/events?per_page=100'): [],
        # commits e checks
        ('GET', f'{R}/pulls/100/commits?per_page=100'): commits('a1'),
        ('GET', f'{R}/pulls/101/commits?per_page=100'): commits('b1', 'b2'),
        ('GET', f'{R}/pulls/102/commits?per_page=100'): commits('c1'),
        ('GET', f'{R}/pulls/106/commits?per_page=100'): commits('d1', 'd2'),
        ('GET', f'{R}/pulls/107/commits?per_page=100'): commits('e1'),
        ('GET', f'{R}/commits/a1/check-runs'): checks(('testes', 'success')),
        ('GET', f'{R}/commits/b1/check-runs'): checks(('testes', 'failure')),   # falhou e depois passou
        ('GET', f'{R}/commits/b2/check-runs'): checks(('testes', 'success')),
        ('GET', f'{R}/commits/c1/check-runs'): checks(('testes', 'success'), ('lint', 'failure')),  # só `testes` conta
        ('GET', f'{R}/commits/d1/check-runs'): checks(('testes', 'success')),
        ('GET', f'{R}/commits/d2/check-runs'): checks(('testes', 'failure')),
        ('GET', f'{R}/commits/e1/check-runs'): checks(),                        # sem check `testes`: sem dado
        # bugs
        ('GET', f'{R}/issues?state=all&since=2026-11-01T10:00:00Z&labels=bug&per_page=100'): [
            {'number': 20, 'created_at': '2026-11-04T10:00:00Z', 'labels': lab('bug'), 'body': 'x\nRelacionada: #10'},
            {'number': 21, 'created_at': '2026-11-04T10:00:00Z', 'labels': lab('bug'), 'body': 'Relacionada: #12'},  # aberta
            {'number': 22, 'created_at': '2026-10-31T10:00:00Z', 'labels': lab('bug'), 'body': 'Relacionada: #10'},  # antes
            {'number': 24, 'created_at': '2026-11-04T10:00:00Z', 'labels': lab('bug'), 'body': 'sem ligação'},
            {'number': 25, 'created_at': '2026-11-04T10:00:00Z', 'labels': lab('bug'), 'body': 'Relacionada: #13'},  # tarefa
            {'number': 26, 'created_at': '2026-11-04T10:00:00Z', 'labels': lab('bug'), 'body': 'Relacionada: #11'},  # fechou depois
            {'number': 27, 'created_at': '2026-11-06T10:00:00Z', 'labels': lab('bug'), 'body': 'Relacionada: #30'},  # fora do milestone
            {'number': 28, 'created_at': '2026-11-04T10:00:00Z', 'labels': lab('bug'), 'body': 'Closes #10',
             'pull_request': {'url': 'x'}}],
        ('GET', f'{R}/issues/30'): {'number': 30, 'state': 'closed', 'labels': lab('historia'),
                                    'closed_at': '2026-10-20T10:00:00Z'},
    }
    return r


def vazio():
    return FakeGitHub({
        ('GET', f'{R}/milestones?state=all&per_page=100'): [
            {'number': 7, 'title': 'Sprint 3', 'created_at': '2026-11-01T10:00:00Z', 'due_on': '2026-11-08T07:00:00Z'}],
        ('GET', f'{R}/issues?milestone=7&state=all&per_page=100'): [],
        ('GET', f'{R}/pulls?state=all&per_page=100'): [],
        ('GET', f'{R}/issues?state=all&since=2026-11-01T10:00:00Z&labels=bug&per_page=100'): [],
    })


class TestCalcular(unittest.TestCase):
    def setUp(self):
        self.m = calcular(FakeGitHub(dados_sprint()), 'Sprint 1')

    def test_velocidade(self):
        self.assertEqual(self.m.historias_fechadas, 3)   # 10, 11, 14 (12 aberta, 13 tarefa, PR ignorado)
        self.assertEqual(self.m.pontos, 6)               # M=2 + G=3 + P=1

    def test_fluxo_usa_ultimo_pronto_valido_antes_do_merge(self):
        # 12 h, 24 h, 3 h: mediana 12 (a média daria 13; o primeiro evento daria outro valor)
        self.assertEqual(self.m.fluxo_mediano_horas, 12.0)

    def test_homologacao_primeira_conta_refazer_removido(self):
        # PRs na janela: 100, 101 (refazer), 102, 106, 107 -> 4 de 5
        self.assertAlmostEqual(self.m.homologacao_primeira, 0.8)

    def test_bugs_escapados(self):
        self.assertEqual(self.m.bugs_escapados, 2)  # #20 e #27

    def test_build_verde(self):
        # 100 verde; 101 falhou em b1; 102 verde (lint não conta); 106 falhou em d2; 107 sem dado
        self.assertAlmostEqual(self.m.build_verde, 0.5)

    def test_unico_aviso_e_bug_sem_relacionada(self):
        self.assertEqual(len(self.m.avisos), 1)  # só o #24, sem "Relacionada:"
        self.assertIn('1 bug(s)', self.m.avisos[0])


class TestSemDados(unittest.TestCase):
    def test_sprint_vazia(self):
        m = calcular(vazio(), 'Sprint 3')
        # leitura bem-sucedida sem nada: contagens são 0; médias e percentuais sem base ficam sem dados
        self.assertEqual((m.historias_fechadas, m.pontos, m.bugs_escapados), (0, 0, 0))
        self.assertEqual((m.fluxo_mediano_horas, m.homologacao_primeira, m.build_verde), (None,) * 3)
        self.assertEqual(m.avisos, [])

    def test_bug_sem_relacionada_vale_zero_com_aviso(self):
        gh = vazio()
        gh.respostas[('GET', f'{R}/issues?state=all&since=2026-11-01T10:00:00Z&labels=bug&per_page=100')] = [
            {'number': 1, 'created_at': '2026-11-02T10:00:00Z', 'labels': lab('bug'), 'body': 'nada'}]
        m = calcular(gh, 'Sprint 3')
        self.assertEqual(m.bugs_escapados, 0)
        self.assertTrue(any('Relacionada' in a for a in m.avisos))

    def test_erro_na_busca_de_bugs_fica_sem_dados(self):
        gh = vazio()
        gh.respostas[('GET', f'{R}/issues?state=all&since=2026-11-01T10:00:00Z&labels=bug&per_page=100')] =             GitHubIndisponivel('fora')
        m = calcular(gh, 'Sprint 3')
        self.assertIsNone(m.bugs_escapados)
        self.assertTrue(m.avisos)

    def test_janela_vai_ate_o_fim_do_dia_em_brasilia(self):
        r = dados_sprint()
        r[('GET', f'{R}/pulls?state=all&per_page=100')] = [
            pr(110, '2026-11-09T01:00:00Z', 'Closes #10'),    # 22:00 de segunda em Brasília: conta
            pr(111, '2026-11-09T03:00:00Z', 'sem história')]  # 00:00 de terça em Brasília: fora
        r[('GET', f'{R}/issues/110/events?per_page=100')] = []
        r[('GET', f'{R}/pulls/110/commits?per_page=100')] = commits('f1')
        r[('GET', f'{R}/commits/f1/check-runs')] = checks(('testes', 'success'))
        m = calcular(FakeGitHub(r), 'Sprint 1')
        self.assertEqual(m.homologacao_primeira, 1.0)
        self.assertEqual(m.build_verde, 1.0)
        # fluxo: último pronto-para-agente válido da #10 (11-04T00:00Z) até o merge 11-09T01:00Z
        self.assertEqual(m.fluxo_mediano_horas, 121.0)

    def test_milestone_inexistente(self):
        m = calcular(vazio(), 'Sprint 9')
        self.assertIsNone(m.historias_fechadas)
        self.assertTrue(m.avisos)

    def test_github_fora_do_ar_nao_levanta(self):
        r = dados_sprint()
        r[('GET', f'{R}/pulls?state=all&per_page=100')] = GitHubIndisponivel('fora')
        m = calcular(FakeGitHub(r), 'Sprint 1')
        self.assertEqual(m.historias_fechadas, 3)
        self.assertIsNone(m.fluxo_mediano_horas)
        self.assertIsNone(m.homologacao_primeira)
        self.assertIsNone(m.build_verde)
        self.assertEqual(m.bugs_escapados, 2)
        self.assertTrue(m.avisos)

    def test_erro_inesperado_nao_levanta(self):
        r = dados_sprint()
        r[('GET', f'{R}/issues/101/events?per_page=100')] = RuntimeError('boom')
        m = calcular(FakeGitHub(r), 'Sprint 1')
        self.assertIsNone(m.homologacao_primeira)
        self.assertAlmostEqual(m.build_verde, 0.5)
        self.assertTrue(m.avisos)

    def test_milestone_inacessivel(self):
        gh = FakeGitHub({('GET', f'{R}/milestones?state=all&per_page=100'): GitHubIndisponivel('fora')})
        m = calcular(gh, 'Sprint 1')
        self.assertIsNone(m.pontos)
        self.assertTrue(m.avisos)


def M(**kw):
    base = dict(sprint='Sprint 1', historias_fechadas=3, pontos=6, fluxo_mediano_horas=12.0,
                homologacao_primeira=0.8, bugs_escapados=2, build_verde=0.5, avisos=[])
    base.update(kw)
    return Metricas(**base)


class TestFormatar(unittest.TestCase):
    def test_primeira_sprint(self):
        t = formatar(M(), None)
        self.assertEqual(len(t.splitlines()), 5)
        self.assertEqual(t.count('primeira sprint, sem comparação'), 5)
        self.assertIn('80%', t)
        self.assertIn('50%', t)

    def test_comparacao_com_setas(self):
        ant = M(sprint='Sprint 0', historias_fechadas=2, pontos=4, fluxo_mediano_horas=12.0,
                homologacao_primeira=1.0, bugs_escapados=2, build_verde=0.25)
        linhas = formatar(M(), ant).splitlines()
        self.assertIn('↑', linhas[0])   # velocidade subiu
        self.assertIn('=', linhas[1])   # fluxo igual
        self.assertIn('↓', linhas[2])   # homologação caiu
        self.assertIn('=', linhas[3])   # bugs iguais
        self.assertIn('↑', linhas[4])   # build subiu

    def test_sem_dados(self):
        t = formatar(M(historias_fechadas=None, pontos=None, fluxo_mediano_horas=None,
                       homologacao_primeira=None, bugs_escapados=None, build_verde=None), M())
        self.assertEqual(t.count('sem dados'), 5)

    def test_anterior_sem_dado_nao_compara(self):
        linhas = formatar(M(), M(sprint='Sprint 0', pontos=None, historias_fechadas=None,
                                 fluxo_mediano_horas=None)).splitlines()
        self.assertNotIn('↑', linhas[0] + linhas[1])
        self.assertIn('sem comparação', linhas[1])

    def test_avisos_aparecem(self):
        self.assertIn('lento demais', formatar(M(avisos=['lento demais']), None))


class TestCli(unittest.TestCase):
    def rodar(self, argv, gh):
        s = io.StringIO()
        with redirect_stdout(s):
            c = cli.main(argv, gh=gh)
        return c, s.getvalue()

    def test_metricas(self):
        c, t = self.rodar(['metricas', '--sprint', 'Sprint 1'], FakeGitHub(dados_sprint()))
        self.assertEqual(c, 0)
        self.assertIn('primeira sprint, sem comparação', t)

    def test_metricas_com_anterior(self):
        r = dados_sprint()
        c, t = self.rodar(['metricas', '--sprint', 'Sprint 1', '--anterior', 'Sprint 0'], FakeGitHub(r))
        self.assertEqual(c, 0)
        self.assertNotIn('primeira sprint', t)

    def test_nunca_escreve(self):
        gh = FakeGitHub(dados_sprint())
        self.rodar(['metricas', '--sprint', 'Sprint 1'], gh)
        self.assertTrue(all(m == 'GET' for m, _, _ in gh.chamadas))


if __name__ == '__main__':
    unittest.main()
