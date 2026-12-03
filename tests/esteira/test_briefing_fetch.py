import importlib.util
import subprocess
import unittest
from pathlib import Path
from unittest import mock

CAMINHO = Path(__file__).resolve().parents[2] / '.claude' / 'hooks' / 'briefing.py'


def carregar():
    spec = importlib.util.spec_from_file_location('briefing_hook', CAMINHO)
    modulo = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(modulo)
    return modulo


class FetchDoGancho(unittest.TestCase):
    def setUp(self):
        self.b = carregar()

    def test_fetch_tem_limite_de_velocidade(self):
        for unshallow in (False, True):
            args = self.b.argumentos_fetch(unshallow)
            i = args.index('fetch')
            antes = args[:i]
            self.assertEqual(args[0], 'git')
            self.assertIn('http.lowSpeedLimit=1000', antes)
            self.assertIn('http.lowSpeedTime=10', antes)
            self.assertEqual(antes.count('-c'), 2)
            self.assertIn('--quiet', args)
        self.assertIn('--unshallow', self.b.argumentos_fetch(True))
        self.assertNotIn('--unshallow', self.b.argumentos_fetch(False))
        self.assertIn('--prune', self.b.argumentos_fetch(False))
        self.assertIn('+refs/heads/*:refs/remotes/origin/*', self.b.argumentos_fetch(False))

    def test_fetch_descarta_saida(self):
        with mock.patch('subprocess.run') as run:
            self.b.fazer_fetch(False, timeout=15)
        run.assert_called_once()
        kw = run.call_args.kwargs
        self.assertIs(kw['stdout'], subprocess.DEVNULL)
        self.assertIs(kw['stderr'], subprocess.DEVNULL)
        self.assertNotIn('capture_output', kw)
        self.assertIn('fetch', run.call_args.args[0])

    def test_fetch_nunca_levanta(self):
        for erro in (OSError('sem git'), subprocess.TimeoutExpired('git', 1)):
            with mock.patch('subprocess.run', side_effect=erro):
                self.b.fazer_fetch(True, timeout=25)


if __name__ == '__main__':
    unittest.main()
