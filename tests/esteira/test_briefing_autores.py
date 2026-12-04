import importlib.util
import unittest
from pathlib import Path
from unittest import mock

CAMINHO = Path(__file__).resolve().parents[2] / '.claude' / 'hooks' / 'briefing.py'

EQUIPE = [
    {'nome': 'Arthur', 'github': 'arthurfjadecastro', 'nomes_git': ['Arthur', 'ravin'], 'emails': []},
    {'nome': 'John', 'github': 'Johnmaycon15', 'nomes_git': ['John'], 'emails': []},
]

# Mensagem real do commit 55554c7: o Feito-por ficou fora do último bloco de assinaturas.
MENSAGEM_55554C7 = (
    'Escopo: D10 decidida (2,5D) e D11 decidida (Godot 4.7.2 + Compatibility) (#23, #24)\n'
    '\n'
    'Feito-por: John\n'
    '\n'
    'Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>\n'
    'Claude-Session: https://claude.ai/code/session_01CSQEptxWWEXjWjz9EXYvxw\n'
)


def carregar():
    spec = importlib.util.spec_from_file_location('briefing_hook', CAMINHO)
    modulo = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(modulo)
    return modulo


class AutorDoCommit(unittest.TestCase):
    def setUp(self):
        self.b = carregar()
        patch = mock.patch.object(self.b, 'equipe', return_value=EQUIPE)
        patch.start()
        self.addCleanup(patch.stop)

    def autor(self, nome, mensagem):
        return self.b.autor_do_commit(nome, 'noreply@anthropic.com', mensagem)

    def test_feito_por_fora_do_ultimo_bloco_vale(self):
        self.assertEqual(self.autor('Claude', MENSAGEM_55554C7), 'John')

    def test_feito_por_na_ultima_linha_vale(self):
        self.assertEqual(self.autor('Claude', 'Assunto (#1)\n\nFeito-por: John'), 'John')

    def test_sem_feito_por_vale_o_autor_do_git(self):
        self.assertEqual(self.autor('ravin', 'Assunto (#1)\n'), 'Arthur')

    def test_feito_por_de_fora_da_equipe_cai_no_autor_do_git(self):
        self.assertEqual(self.autor('ravin', 'Assunto (#1)\n\nFeito-por: Maria\n'), 'Arthur')

    def test_vale_o_primeiro_feito_por_que_e_da_equipe(self):
        mensagem = 'Assunto (#1)\n\nFeito-por: Maria\nFeito-por: John\n'
        self.assertEqual(self.autor('Claude', mensagem), 'John')

    def test_feito_por_no_meio_da_frase_nao_vale(self):
        self.assertIsNone(self.autor('Claude', 'Assunto (#1)\n\nisto foi feito-por: John\n'))

    def test_maiusculas_espacos_e_quebra_do_windows(self):
        self.assertEqual(self.autor('Claude', 'Assunto (#1)\r\n\r\nfeito-por:   john  \r\n'), 'John')

    def test_sem_feito_por_e_autor_desconhecido_fica_sem_autor(self):
        self.assertIsNone(self.autor('Claude', 'Assunto (#1)\n'))


class EquipeReal(unittest.TestCase):
    def setUp(self):
        self.b = carregar()
        # A equipe deste repositório, mesmo que CLAUDE_PROJECT_DIR aponte para outra pasta.
        patch = mock.patch.object(self.b, 'CONFIG', CAMINHO.parents[1] / 'briefing.json')
        patch.start()
        self.addCleanup(patch.stop)

    def test_merge_pelo_site_do_github_e_do_arthur(self):
        self.assertEqual(self.b.pessoa_por(nome='Arthur de Castro'), 'Arthur')

    def test_robo_do_github_nao_e_ninguem_da_equipe(self):
        self.assertIsNone(self.b.pessoa_por(nome='github-actions[bot]'))


if __name__ == '__main__':
    unittest.main()
