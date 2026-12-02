import json
import sys
import time
import unittest

from esteira.github import GitHub, GitHubIndisponivel, GitHubLento, executar_gh, repo_do_remoto
from tests.esteira.fake_github import FakeGitHub


class TestRepoDoRemoto(unittest.TestCase):
    def test_formatos(self):
        self.assertEqual(repo_do_remoto('https://github.com/a/b.git'), 'a/b')
        self.assertEqual(repo_do_remoto('git@github.com:a/b.git'), 'a/b')
        self.assertEqual(repo_do_remoto('http://127.0.0.1:9999/git/a/b'), 'a/b')

    def test_ssh_com_esquema_e_porta(self):
        self.assertEqual(repo_do_remoto('ssh://git@github.com/a/b.git'), 'a/b')
        self.assertEqual(repo_do_remoto('ssh://git@github.com:22/a/b.git'), 'a/b')
        self.assertEqual(repo_do_remoto('https://github.com:443/a/b'), 'a/b')

    def test_invalido(self):
        self.assertIsNone(repo_do_remoto(''))


class TestGitHub(unittest.TestCase):
    def setUp(self):
        self.chamadas = []
        self.retorno = (0, '{"ok": true}')

        def executar(args, entrada, timeout):
            self.chamadas.append((args, entrada))
            self.timeouts.append(timeout)
            return self.retorno

        self.timeouts = []

        self.gh = GitHub('a/b', executar)

    def test_get(self):
        self.assertEqual(self.gh.get('repos/a/b/issues'), {'ok': True})
        self.assertEqual(self.chamadas[0][0], ['gh', 'api', '-X', 'GET', 'repos/a/b/issues'])

    def test_post_envia_json_pelo_stdin(self):
        self.gh.post('repos/a/b/issues', {'title': 'x'})
        args, entrada = self.chamadas[0]
        self.assertEqual(args, ['gh', 'api', '-X', 'POST', 'repos/a/b/issues', '--input', '-'])
        self.assertEqual(json.loads(entrada), {'title': 'x'})

    def test_put_patch_delete(self):
        self.gh.put('p', {'a': 1})
        self.gh.patch('p', {'a': 1})
        self.retorno = (0, '')
        self.assertIsNone(self.gh.delete('p'))
        self.assertEqual([c[0][3] for c in self.chamadas], ['PUT', 'PATCH', 'DELETE'])

    def test_404_no_get_devolve_none(self):
        self.retorno = (1, 'gh: Not Found (HTTP 404)')
        self.assertIsNone(self.gh.get('x'))

    def test_outro_erro_vira_indisponivel(self):
        self.retorno = (1, 'gh: HTTP 500')
        with self.assertRaises(GitHubIndisponivel):
            self.gh.get('x')
        with self.assertRaises(GitHubIndisponivel):
            self.gh.post('x', {})

    def test_404_fora_do_get_e_erro(self):
        self.retorno = (1, 'HTTP 404')
        with self.assertRaises(GitHubIndisponivel):
            self.gh.patch('x', {})

    def test_json_invalido(self):
        self.retorno = (0, 'nao e json')
        with self.assertRaises(GitHubIndisponivel):
            self.gh.get('x')

    def test_saida_vazia_devolve_none(self):
        self.retorno = (0, '')
        self.assertIsNone(self.gh.get('x'))


class TestTempo(unittest.TestCase):
    """Achado 8: cada chamada tem limite de tempo e a coleta tem um prazo total."""

    def test_executar_gh_respeita_o_limite(self):
        inicio = time.monotonic()
        codigo, saida = executar_gh([sys.executable, '-c', 'import time; time.sleep(5)'], timeout=0.5)
        self.assertLess(time.monotonic() - inicio, 4)
        self.assertNotEqual(codigo, 0)
        self.assertIn('GitHub lento; tente de novo', saida)

    def _gh(self, timeout, prazo, passo, retorno=(0, '{}')):
        self.agora, self.limites = 0.0, []

        def relogio():
            return self.agora

        def executar(args, entrada, limite):
            self.limites.append(limite)
            self.agora += passo
            return retorno
        return GitHub('a/b', executar, timeout=timeout, prazo=prazo, relogio=relogio)

    def test_limite_por_chamada_e_padrao(self):
        gh = self._gh(timeout=10, prazo=None, passo=1)
        gh.get('x')
        self.assertEqual(self.limites, [10])

    def test_prazo_total_encurta_e_depois_para(self):
        gh = self._gh(timeout=10, prazo=25, passo=10)
        gh.get('a')
        gh.get('b')
        gh.get('c')  # só restavam 5 s
        with self.assertRaises(GitHubLento) as e:
            gh.get('d')
        self.assertEqual(self.limites, [10, 10, 5])
        self.assertEqual(str(e.exception), 'GitHub lento; tente de novo')
        self.assertIsInstance(e.exception, GitHubIndisponivel)

    def test_chamada_que_estourou_o_limite_vira_lento(self):
        gh = self._gh(timeout=10, prazo=None, passo=0, retorno=(124, 'GitHub lento; tente de novo'))
        with self.assertRaises(GitHubLento):
            gh.get('x')


class TestFakeGitHub(unittest.TestCase):
    def test_registra_chamadas_e_responde(self):
        f = FakeGitHub({('GET', 'a'): [1]})
        self.assertEqual(f.get('a'), [1])
        self.assertIsNone(f.get('b'))
        f.post('c', {'k': 1})
        f.delete('d')
        self.assertEqual(f.chamadas, [('GET', 'a', None), ('GET', 'b', None),
                                      ('POST', 'c', {'k': 1}), ('DELETE', 'd', None)])

    def test_excecao_como_resposta(self):
        f = FakeGitHub({('GET', 'a'): GitHubIndisponivel('fora')})
        with self.assertRaises(GitHubIndisponivel):
            f.get('a')
