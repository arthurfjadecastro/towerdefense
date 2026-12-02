import io
import json
import unittest
from contextlib import redirect_stdout

from tests.esteira.fake_github import FakeGitHub
from tools.esteira import cli
from tools.esteira.github import GitHubIndisponivel
from tools.esteira.homologacao import MARCADOR
from tools.esteira.rastreio import rastrear

REPO = 'arthurfjadecastro/towerdefense'
R = f'repos/{REPO}'
SHA = '3f2a9c1' + 'e' * 33


def issue(n, titulo, labels=(), corpo='', state='open'):
    return {'number': n, 'title': titulo, 'state': state, 'body': corpo,
            'labels': [{'name': l} for l in labels]}


def hom(pessoa, login, veredito, sha=SHA):
    corpo = f'{MARCADOR}\n<!--json:' + json.dumps({
        'pessoa': pessoa, 'veredito': veredito, 'criterios': {}, 'comentario': '', 'sha': sha}) + '-->'
    return {'body': corpo, 'user': {'login': login}, 'created_at': '2026-12-01T10:00:00Z'}


HIPOTESE = issue(2, 'H-01 Tropas deixam o combate mais tático', ['hipotese'])
EPICO = issue(3, 'Combate e produção de tropas', ['epico', 'P1'], 'Hipótese: #2')
HISTORIA = issue(7, 'Como jogador, quero montar uma tropa', ['historia', 'P1', 'tam-M'])
T8 = issue(8, 'Regra de bloqueio garantido', ['tarefa'], state='closed')
T9 = issue(9, 'Montagem 2-10 unidades', ['tarefa'])
OUTRA = issue(30, 'Como jogador, quero ver o alcance', ['historia', 'P2', 'tam-P'])
T31 = issue(31, 'Desenhar o círculo de alcance', ['tarefa'])
SOLTA = issue(20, 'Corrigir typo no menu', ['bug'])
PR_COMO_ISSUE = dict(issue(12, 'PR', []), pull_request={'url': 'x'})
PR = {'number': 12, 'state': 'closed', 'merged_at': '2026-12-01T12:00:00Z',
      'body': 'Closes #7, #8, #9', 'head': {'sha': SHA}}
PR_OUTRA = {'number': 13, 'state': 'open', 'merged_at': None, 'body': 'Closes #30',
            'head': {'sha': 'b' * 40}}
VERDE = {'check_runs': [{'name': 'testes', 'status': 'completed', 'conclusion': 'success'}]}


def cenario(troca=None):
    r = {
        ('GET', f'{R}/issues/8'): T8,
        ('GET', f'{R}/issues/7'): HISTORIA,
        ('GET', f'{R}/issues/3'): EPICO,
        ('GET', f'{R}/issues/20'): SOLTA,
        ('GET', f'{R}/issues/2'): HIPOTESE,
        ('GET', f'{R}/issues?state=all&per_page=100'):
            [HIPOTESE, EPICO, HISTORIA, T8, T9, OUTRA, T31, SOLTA, PR_COMO_ISSUE],
        ('GET', f'{R}/issues/3/sub_issues?per_page=100'): [HISTORIA, OUTRA],
        ('GET', f'{R}/issues/7/sub_issues?per_page=100'): [T8, T9],
        ('GET', f'{R}/issues/30/sub_issues?per_page=100'): [T31],
        ('GET', f'{R}/pulls?state=all&per_page=100'): [PR, PR_OUTRA],
        ('GET', f'{R}/commits/{SHA}/check-runs'): VERDE,
        ('GET', f'{R}/commits/{"b" * 40}/check-runs'): VERDE,
        ('GET', f'{R}/issues/12/comments?per_page=100'): [hom('Arthur', 'arthurfjadecastro', 'homologo')],
        ('GET', f'{R}/issues/13/comments?per_page=100'): [],
    }
    r.update(troca or {})
    return FakeGitHub(r)


ARVORE_DA_HISTORIA = '\n'.join([
    'Hipótese H-01 · #2 Tropas deixam o combate mais tático',
    '└─ Épico #3  Combate e produção de tropas · P1',
    '   └─ História #7  Como jogador, quero montar uma tropa · P1 · tam-M',
    '      ├─ Tarefa #8  Regra de bloqueio garantido · fechada',
    '      └─ Tarefa #9  Montagem 2-10 unidades · aberta',
    '      PR #12 (Closes #7, #8, #9) · mesclado · testes: verde · '
    'homologação: Arthur homologo (versão 3f2a9c1)',
])


class RastrearTest(unittest.TestCase):
    def test_da_tarefa_sobe_ate_a_hipotese_e_mostra_a_prova(self):
        # a hipótese está só no corpo do épico: quem não sobe até o épico não a acha
        saida = rastrear(cenario(), 8)
        self.assertIn(ARVORE_DA_HISTORIA, saida)

    def test_da_historia_mostra_a_mesma_arvore(self):
        self.assertIn(ARVORE_DA_HISTORIA, rastrear(cenario(), 7))

    def test_da_tarefa_nao_traz_outras_historias_do_epico(self):
        saida = rastrear(cenario(), 8)
        self.assertNotIn('#30', saida)
        self.assertNotIn('#31', saida)

    def test_do_epico_desce_por_todas_as_historias(self):
        saida = rastrear(cenario(), 3)
        self.assertEqual(saida.splitlines()[:2], ARVORE_DA_HISTORIA.splitlines()[:2])
        self.assertIn('   ├─ História #7', saida)
        self.assertIn('   └─ História #30  Como jogador, quero ver o alcance · P2 · tam-P', saida)
        self.assertIn('\n      └─ Tarefa #31  Desenhar o círculo de alcance · aberta', saida)
        self.assertIn('   │  PR #12 (Closes', saida)  # histórias seguintes: a barra continua
        self.assertIn('PR #13 (Closes #30) · testes: verde · homologação: nenhuma', saida)

    def test_cada_pr_fica_sob_a_sua_historia(self):
        linhas = rastrear(cenario(), 3).splitlines()
        i7 = next(i for i, l in enumerate(linhas) if 'História #7' in l)
        i30 = next(i for i, l in enumerate(linhas) if 'História #30' in l)
        i12 = next(i for i, l in enumerate(linhas) if 'PR #12' in l)
        i13 = next(i for i, l in enumerate(linhas) if 'PR #13' in l)
        self.assertTrue(i7 < i12 < i30 < i13)

    def test_item_solto_mostra_so_ele(self):
        saida = rastrear(cenario(), 20)
        self.assertIn('Hipótese: nenhuma ligada', saida)
        self.assertIn('└─ Item #20  Corrigir typo no menu · aberta', saida)
        for ausente in ('Épico', 'História', 'PR #'):
            self.assertNotIn(ausente, saida)

    def test_suite_pendente_nao_e_verde(self):
        pendente = {'check_runs': [{'name': 'testes', 'status': 'in_progress', 'conclusion': None}]}
        saida = rastrear(cenario({('GET', f'{R}/commits/{SHA}/check-runs'): pendente}), 7)
        self.assertIn('testes: não verde', saida)
        self.assertNotIn('testes: verde', saida)

    def test_sem_check_runs_nao_e_verde(self):
        saida = rastrear(cenario({('GET', f'{R}/commits/{SHA}/check-runs'): {'check_runs': []}}), 7)
        self.assertIn('testes: não verde', saida)

    def test_ultima_homologacao_por_pessoa(self):
        comentarios = [hom('Arthur', 'arthurfjadecastro', 'nao', 'a' * 40),
                       hom('John', 'Johnmaycon15', 'ressalvas'),
                       hom('Arthur', 'arthurfjadecastro', 'homologo')]
        saida = rastrear(cenario({('GET', f'{R}/issues/12/comments?per_page=100'): comentarios}), 7)
        linha = next(l for l in saida.splitlines() if 'PR #12' in l)
        self.assertIn('Arthur homologo (versão 3f2a9c1)', linha)
        self.assertIn('John ressalvas (versão 3f2a9c1)', linha)
        self.assertNotIn('Arthur nao', linha)

    def test_pr_que_nao_cita_a_historia_fica_de_fora(self):
        saida = rastrear(cenario({('GET', f'{R}/pulls?state=all&per_page=100'): [PR_OUTRA]}), 7)
        self.assertNotIn('PR #', saida)

    def test_github_fora_do_ar_nao_levanta(self):
        gh = cenario({('GET', f'{R}/issues/8'): GitHubIndisponivel('sem rede')})
        saida = rastrear(gh, 8)
        self.assertIn('GitHub indisponível', saida)
        self.assertIn('sem rede', saida)

    def test_erro_inesperado_tambem_nao_levanta(self):
        gh = cenario({('GET', f'{R}/issues/8'): ValueError('quebrou')})
        self.assertIn('GitHub indisponível', rastrear(gh, 8))

    def test_issue_inexistente(self):
        saida = rastrear(cenario(), 999)
        self.assertIn('#999', saida)
        self.assertIn('Não encontrei', saida)

    def test_falha_nos_pais_ainda_mostra_o_item_com_aviso(self):
        gh = cenario({('GET', f'{R}/issues?state=all&per_page=100'): GitHubIndisponivel('lento')})
        saida = rastrear(gh, 8)
        self.assertIn('Tarefa #8', saida)
        self.assertIn('Aviso', saida)
        self.assertNotIn('Épico', saida)

    def test_falha_nos_testes_do_pr_vira_desconhecido(self):
        gh = cenario({('GET', f'{R}/commits/{SHA}/check-runs'): GitHubIndisponivel('x')})
        saida = rastrear(gh, 7)
        self.assertIn('testes: desconhecido', saida)
        self.assertIn('Tarefa #9', saida)

    def test_hipotese_que_nao_le_mostra_o_numero(self):
        gh = cenario({('GET', f'{R}/issues/2'): GitHubIndisponivel('x')})
        self.assertIn('Hipótese: #2 (não consegui ler)', rastrear(gh, 7))

    def test_so_le_do_github_e_com_poucas_chamadas(self):
        gh = cenario()
        rastrear(gh, 8)
        self.assertTrue(all(m == 'GET' for m, _, _ in gh.chamadas))
        # issue + listagem + 2 pais com sub_issues + 1 hipótese + pulls + 2 por PR da história
        self.assertLessEqual(len(gh.chamadas), 12)


class RastrearCliTest(unittest.TestCase):
    def _rodar(self, gh, *args):
        buf = io.StringIO()
        with redirect_stdout(buf):
            codigo = cli.main(['rastrear', *args], gh=gh)
        return codigo, buf.getvalue()

    def test_imprime_a_arvore_com_saida_zero(self):
        codigo, saida = self._rodar(cenario(), '--issue', '8')
        self.assertEqual(codigo, 0)
        self.assertIn(ARVORE_DA_HISTORIA, saida)

    def test_github_fora_do_ar_sai_com_zero(self):
        gh = cenario({('GET', f'{R}/issues/8'): GitHubIndisponivel('sem rede')})
        codigo, saida = self._rodar(gh, '--issue', '8')
        self.assertEqual(codigo, 0)
        self.assertIn('GitHub indisponível', saida)


if __name__ == '__main__':
    unittest.main()
