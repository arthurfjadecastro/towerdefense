import io
import unittest
from unittest import mock
from contextlib import redirect_stderr, redirect_stdout

from tests.esteira.fake_github import FakeGitHub
from tools.esteira import cli, metricas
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


def dados_marco():
    """Marco 1: a janela começa em 2026-11-01T10:00Z (a issue mais antiga) e não tem fim."""
    r = {
        ('GET', f'{R}/issues?labels=marco-1&state=all&per_page=100'): [
            {'number': 10, 'state': 'closed', 'labels': lab('historia', 'tam-M', 'marco-1'),
             'created_at': '2026-11-01T10:00:00Z', 'closed_at': '2026-11-03T12:00:00Z'},
            {'number': 11, 'state': 'closed', 'labels': lab('historia', 'tam-G', 'marco-1'),
             'created_at': '2026-11-02T10:00:00Z', 'closed_at': '2026-11-05T12:00:00Z'},
            {'number': 12, 'state': 'open', 'labels': lab('historia', 'tam-P', 'marco-1'),
             'created_at': '2026-11-02T11:00:00Z'},
            {'number': 13, 'state': 'closed', 'labels': lab('tarefa', 'marco-1'),
             'created_at': '2026-11-02T12:00:00Z', 'closed_at': '2026-11-02T12:00:00Z'},
            {'number': 14, 'state': 'closed', 'labels': lab('historia', 'tam-P', 'marco-1'),
             'created_at': '2026-11-03T10:00:00Z', 'closed_at': '2026-11-07T12:00:00Z'},
            # PR devolvido pela consulta: não conta, nem na janela (nasceu antes de tudo)
            {'number': 100, 'state': 'closed', 'labels': [], 'created_at': '2026-10-01T10:00:00Z',
             'pull_request': {}}],
        ('GET', f'{R}/pulls?state=all&per_page=100'): [
            pr(100, '2026-11-03T12:00:00Z', 'Closes #10'),
            pr(101, '2026-11-05T12:00:00Z', 'Closes #11'),
            pr(102, '2026-11-06T12:00:00Z', 'Closes #13'),   # tarefa do marco: conta
            pr(103, '2026-10-30T12:00:00Z', 'Closes #10'),   # antes da janela
            pr(104, '2026-11-09T12:00:00Z', 'Closes #98'),   # cita só issue de fora do marco: não conta
            pr(105, None, 'Closes #10'),                      # nunca mesclado
            pr(106, '2026-11-07T12:00:00Z', 'Closes #14'),
            pr(107, '2026-11-08T20:00:00Z', 'Closes #12'),
            pr(108, '2026-11-08T21:00:00Z', 'sem issue')],   # não cita nada: não conta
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
            {'number': 27, 'created_at': '2026-11-06T10:00:00Z', 'labels': lab('bug'), 'body': 'Relacionada: #30'},  # fora do marco
            {'number': 28, 'created_at': '2026-11-04T10:00:00Z', 'labels': lab('bug'), 'body': 'Closes #10',
             'pull_request': {'url': 'x'}}],
        ('GET', f'{R}/issues/30'): {'number': 30, 'state': 'closed', 'labels': lab('historia'),
                                    'closed_at': '2026-10-20T10:00:00Z'},
    }
    return r


def vazio():
    return FakeGitHub({
        ('GET', f'{R}/issues?labels=marco-3&state=all&per_page=100'): [
            {'number': 70, 'state': 'open', 'labels': lab('historia', 'marco-3'), 'created_at': '2026-11-01T10:00:00Z'}],
        ('GET', f'{R}/pulls?state=all&per_page=100'): [],
        ('GET', f'{R}/issues?state=all&since=2026-11-01T10:00:00Z&labels=bug&per_page=100'): [],
    })


class TestCalcular(unittest.TestCase):
    def setUp(self):
        self.m = calcular(FakeGitHub(dados_marco()), 'marco-1')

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
        self.assertEqual(self.m.bugs_escapados, 1)  # só #20: o #27 aponta para história de fora do marco

    def test_build_verde(self):
        # 100 verde; 101 falhou em b1; 102 verde (lint não conta); 106 falhou em d2; 107 sem dado
        self.assertAlmostEqual(self.m.build_verde, 0.5)

    def test_bug_de_historia_de_fora_do_marco_nao_conta_nem_busca_a_issue(self):
        gh = FakeGitHub(dados_marco())
        m = calcular(gh, 'marco-1')
        self.assertEqual(m.bugs_escapados, 1)
        self.assertNotIn(f'{R}/issues/30', [c[1] for c in gh.chamadas])

    def test_unico_aviso_e_bug_sem_relacionada(self):
        self.assertEqual(len(self.m.avisos), 1)  # só o #24, sem "Relacionada:"
        self.assertEqual(self.m.avisos[0], '1 bug(s) abertos desde o começo do marco sem a linha '
                                           '"Relacionada: #n": não entraram na conta.')


def issue_do_marco(n, dia, estado='closed'):
    return {'number': n, 'state': estado, 'labels': lab('historia', 'tam-P', 'marco-1'),
            'created_at': f'2026-{dia}T10:00:00Z', 'closed_at': '2026-12-20T10:00:00Z'}


def _com_paginas(r, caminho, itens):
    """Páginas de 100 itens: a primeira no caminho puro, as seguintes com &page=N."""
    for i in range(0, max(len(itens), 1), 100):
        chave = caminho if i == 0 else f'{caminho}&page={i // 100 + 1}'
        r[('GET', chave)] = itens[i:i + 100]


class TestPaginacao(unittest.TestCase):
    def marco_grande(self):
        # 150 issues: as 100 mais novas na página 1; as 50 mais antigas (a #1 de 2026-09-01) na 2
        novas = [issue_do_marco(1000 + k, '11-15') for k in range(100)]
        antigas = [issue_do_marco(1 + k, '09-01' if k == 0 else '09-02') for k in range(50)]
        r = {('GET', f'{R}/pulls?state=all&per_page=100'): [],
             ('GET', f'{R}/issues?state=all&since=2026-09-01T10:00:00Z&labels=bug&per_page=100'): []}
        _com_paginas(r, f'{R}/issues?labels=marco-1&state=all&per_page=100', novas + antigas)
        return r

    def test_janela_e_historias_vem_de_todas_as_paginas(self):
        gh = FakeGitHub(self.marco_grande())
        m = calcular(gh, 'marco-1')
        self.assertEqual(m.historias_fechadas, 150)
        self.assertIn(f'{R}/issues?state=all&since=2026-09-01T10:00:00Z&labels=bug&per_page=100',
                      [c[1] for c in gh.chamadas])

    def test_pr_antigo_na_segunda_pagina_de_pulls_entra(self):
        r = self.marco_grande()
        recentes = [pr(500 + k, '2026-12-01T10:00:00Z', 'sem issue') for k in range(100)]
        _com_paginas(r, f'{R}/pulls?state=all&per_page=100', recentes + [pr(7, '2026-09-10T10:00:00Z', 'Closes #1')])
        r[('GET', f'{R}/issues/7/events?per_page=100')] = []
        r[('GET', f'{R}/pulls/7/commits?per_page=100')] = commits('z1')
        r[('GET', f'{R}/commits/z1/check-runs')] = checks(('testes', 'success'))
        m = calcular(FakeGitHub(r), 'marco-1')
        self.assertEqual(m.homologacao_primeira, 1.0)   # só o PR #7 cita issue do marco
        self.assertEqual(m.build_verde, 1.0)

    def test_bugs_tambem_sao_paginados(self):
        r = self.marco_grande()
        bug_url = f'{R}/issues?state=all&since=2026-09-01T10:00:00Z&labels=bug&per_page=100'
        enchimento = [{'number': 2000 + k, 'created_at': '2026-11-02T10:00:00Z', 'labels': lab('bug'),
                       'body': 'Relacionada: #999'} for k in range(100)]
        r[('GET', bug_url)] = enchimento
        r[('GET', f'{bug_url}&page=2')] = [{'number': 3000, 'created_at': '2026-12-25T10:00:00Z',
                                            'labels': lab('bug'), 'body': 'Relacionada: #1'}]
        m = calcular(FakeGitHub(r), 'marco-1')
        self.assertEqual(m.bugs_escapados, 1)

    def test_teto_de_paginas_avisa_lista_incompleta(self):
        r = {('GET', f'{R}/pulls?state=all&per_page=100'): [],
             ('GET', f'{R}/issues?state=all&since=2026-11-15T10:00:00Z&labels=bug&per_page=100'): []}
        _com_paginas(r, f'{R}/issues?labels=marco-1&state=all&per_page=100',
                     [issue_do_marco(1 + k, '11-15') for k in range(300)])
        with mock.patch.object(metricas, 'TETO_DE_PAGINAS', 2):
            m = calcular(FakeGitHub(r), 'marco-1')
        self.assertEqual(m.historias_fechadas, 200)
        self.assertTrue([a for a in m.avisos if 'incompleta' in a and 'issues do marco' in a], m.avisos)

    def test_lista_curta_nao_gera_aviso_nem_pede_pagina_extra(self):
        gh = FakeGitHub(dados_marco())
        m = calcular(gh, 'marco-1')
        self.assertFalse([a for a in m.avisos if 'incompleta' in a])
        self.assertFalse([c for _, c, _ in gh.chamadas if '&page=' in c])


class TestSemDados(unittest.TestCase):
    def test_marco_sem_historia_fechada(self):
        m = calcular(vazio(), 'marco-3')
        # leitura bem-sucedida sem nada: contagens são 0; médias e percentuais sem base ficam sem dados
        self.assertEqual((m.historias_fechadas, m.pontos, m.bugs_escapados), (0, 0, 0))
        self.assertEqual((m.fluxo_mediano_horas, m.homologacao_primeira, m.build_verde), (None,) * 3)
        self.assertEqual(m.avisos, [])

    def test_bug_sem_relacionada_vale_zero_com_aviso(self):
        gh = vazio()
        gh.respostas[('GET', f'{R}/issues?state=all&since=2026-11-01T10:00:00Z&labels=bug&per_page=100')] = [
            {'number': 1, 'created_at': '2026-11-02T10:00:00Z', 'labels': lab('bug'), 'body': 'nada'}]
        m = calcular(gh, 'marco-3')
        self.assertEqual(m.bugs_escapados, 0)
        self.assertTrue(any('Relacionada' in a for a in m.avisos))

    def test_erro_na_busca_de_bugs_fica_sem_dados(self):
        gh = vazio()
        gh.respostas[('GET', f'{R}/issues?state=all&since=2026-11-01T10:00:00Z&labels=bug&per_page=100')] =             GitHubIndisponivel('fora')
        m = calcular(gh, 'marco-3')
        self.assertIsNone(m.bugs_escapados)
        self.assertTrue(m.avisos)

    def test_janela_nao_tem_fim(self):
        r = dados_marco()
        r[('GET', f'{R}/pulls?state=all&per_page=100')] = [
            pr(110, '2027-02-09T01:00:00Z', 'Closes #10'),    # meses depois: ainda conta
            pr(111, '2027-02-09T03:00:00Z', 'Closes #98')]    # cita só issue de fora do marco: não conta
        r[('GET', f'{R}/issues/110/events?per_page=100')] = []
        r[('GET', f'{R}/pulls/110/commits?per_page=100')] = commits('f1')
        r[('GET', f'{R}/commits/f1/check-runs')] = checks(('testes', 'success'))
        m = calcular(FakeGitHub(r), 'marco-1')
        self.assertEqual(m.homologacao_primeira, 1.0)
        self.assertEqual(m.build_verde, 1.0)
        # fluxo: último pronto-para-agente válido da #10 (11-04T00:00Z) até o merge 2027-02-09T01:00Z
        self.assertEqual(m.fluxo_mediano_horas, 2329.0)

    def test_etiqueta_sem_nenhuma_issue(self):
        gh = FakeGitHub({('GET', f'{R}/issues?labels=marco-1&state=all&per_page=100'): [
            {'number': 100, 'state': 'closed', 'labels': [], 'created_at': '2026-10-01T10:00:00Z',
             'pull_request': {}}]})   # só PR: não é issue do marco
        m = calcular(gh, 'marco-1')
        for campo in ('historias_fechadas', 'pontos', 'fluxo_mediano_horas', 'homologacao_primeira',
                      'bugs_escapados', 'build_verde'):
            self.assertIsNone(getattr(m, campo), campo)
        self.assertEqual(m.avisos, ['Não achei issue com a etiqueta "marco-1".'])

    def test_etiqueta_sem_issue_cita_a_etiqueta_pedida(self):
        gh = FakeGitHub({('GET', f'{R}/issues?labels=marco-2&state=all&per_page=100'): []})
        self.assertEqual(calcular(gh, 'marco-2').avisos, ['Não achei issue com a etiqueta "marco-2".'])

    def test_janela_comeca_na_issue_mais_antiga_do_marco(self):
        gh = FakeGitHub(dados_marco())
        calcular(gh, 'marco-1')
        consultas = [c[1] for c in gh.chamadas]
        self.assertIn(f'{R}/issues?labels=marco-1&state=all&per_page=100', consultas)
        # o PR com created_at de outubro não puxa a janela: os bugs são buscados desde 11-01
        self.assertIn(f'{R}/issues?state=all&since=2026-11-01T10:00:00Z&labels=bug&per_page=100', consultas)

    def test_pr_que_so_cita_issue_de_fora_do_marco_nao_entra(self):
        r = dados_marco()
        r[('GET', f'{R}/pulls?state=all&per_page=100')] = [pr(104, '2026-11-09T12:00:00Z', 'Closes #98')]
        m = calcular(FakeGitHub(r), 'marco-1')
        self.assertIsNone(m.homologacao_primeira)   # nenhum PR nas contas
        self.assertIsNone(m.build_verde)

    def test_github_fora_do_ar_nao_levanta(self):
        r = dados_marco()
        r[('GET', f'{R}/pulls?state=all&per_page=100')] = GitHubIndisponivel('fora')
        m = calcular(FakeGitHub(r), 'marco-1')
        self.assertEqual(m.historias_fechadas, 3)
        self.assertIsNone(m.fluxo_mediano_horas)
        self.assertIsNone(m.homologacao_primeira)
        self.assertIsNone(m.build_verde)
        self.assertEqual(m.bugs_escapados, 1)
        self.assertTrue(m.avisos)

    def test_erro_inesperado_nao_levanta(self):
        r = dados_marco()
        r[('GET', f'{R}/issues/101/events?per_page=100')] = RuntimeError('boom')
        m = calcular(FakeGitHub(r), 'marco-1')
        self.assertIsNone(m.homologacao_primeira)
        self.assertAlmostEqual(m.build_verde, 0.5)
        self.assertTrue(m.avisos)

    def test_issues_do_marco_inacessiveis(self):
        gh = FakeGitHub({('GET', f'{R}/issues?labels=marco-1&state=all&per_page=100'): GitHubIndisponivel('fora')})
        m = calcular(gh, 'marco-1')
        self.assertIsNone(m.pontos)
        self.assertTrue(m.avisos)


def M(**kw):
    base = dict(marco='marco-1', historias_fechadas=3, pontos=6, fluxo_mediano_horas=12.0,
                homologacao_primeira=0.8, bugs_escapados=2, build_verde=0.5, avisos=[])
    base.update(kw)
    return Metricas(**base)


class TestFormatar(unittest.TestCase):
    def test_primeiro_marco(self):
        t = formatar(M(), None)
        self.assertEqual(len(t.splitlines()), 5)
        self.assertEqual(t.count('primeiro marco, sem comparação'), 5)
        self.assertIn('80%', t)
        self.assertIn('50%', t)

    def test_comparacao_com_setas(self):
        ant = M(marco='marco-0', historias_fechadas=2, pontos=4, fluxo_mediano_horas=12.0,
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
        linhas = formatar(M(), M(marco='marco-0', pontos=None, historias_fechadas=None,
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
        c, t = self.rodar(['metricas', '--marco', 'marco-1'], FakeGitHub(dados_marco()))
        self.assertEqual(c, 0)
        self.assertIn('primeiro marco, sem comparação', t)

    def test_metricas_com_anterior(self):
        r = dados_marco()
        r[('GET', f'{R}/issues?labels=marco-2&state=all&per_page=100')] = []
        c, t = self.rodar(['metricas', '--marco', 'marco-1', '--anterior', 'marco-2'], FakeGitHub(r))
        self.assertEqual(c, 0)
        self.assertNotIn('primeiro marco', t)

    def test_titulo_usa_o_nome_do_marco(self):
        c, t = self.rodar(['metricas', '--marco', 'marco-1'], FakeGitHub(dados_marco()))
        self.assertTrue(t.startswith('Métricas do Marco 1' + chr(10)))

    def test_etiqueta_que_nao_e_de_marco_e_recusada_com_mensagem(self):
        gh = FakeGitHub(dados_marco())
        c, t = self.rodar(['metricas', '--marco', 'bug'], gh)
        self.assertEqual(c, 1)
        self.assertIn('"bug" não é uma etiqueta de marco', t)
        self.assertIn('marco-1', t)
        self.assertNotIn('Traceback', t)
        self.assertEqual(gh.chamadas, [])

    def test_anterior_que_nao_e_de_marco_e_recusada(self):
        c, t = self.rodar(['metricas', '--marco', 'marco-1', '--anterior', 'Sprint 0'], FakeGitHub(dados_marco()))
        self.assertEqual(c, 1)
        self.assertIn('"Sprint 0" não é uma etiqueta de marco', t)

    def test_sem_marco_o_argparse_recusa(self):
        with redirect_stderr(io.StringIO()), self.assertRaises(SystemExit):
            cli.main(['metricas'], gh=FakeGitHub())

    def test_sprint_nao_existe_mais(self):
        with redirect_stderr(io.StringIO()), self.assertRaises(SystemExit):
            cli.main(['metricas', '--sprint', 'Sprint 1'], gh=FakeGitHub())

    def test_nunca_escreve(self):
        gh = FakeGitHub(dados_marco())
        self.rodar(['metricas', '--marco', 'marco-1'], gh)
        self.assertTrue(all(m == 'GET' for m, _, _ in gh.chamadas))


if __name__ == '__main__':
    unittest.main()


class TestConstantesDePaginacao(unittest.TestCase):
    """#261: as métricas usam POR_PAGINA e TETO_DE_PAGINAS de github.py, sem cópia própria."""

    def test_metricas_importa_as_constantes_do_github(self):
        import ast
        import inspect
        from tools.esteira import github, metricas
        definidas = {alvo.id for no in ast.walk(ast.parse(inspect.getsource(metricas))) if isinstance(no, ast.Assign)
                     for alvo in no.targets if isinstance(alvo, ast.Name)}
        self.assertFalse({'POR_PAGINA', 'TETO_DE_PAGINAS'} & definidas)
        self.assertEqual((metricas.POR_PAGINA, metricas.TETO_DE_PAGINAS), (github.POR_PAGINA, github.TETO_DE_PAGINAS))
