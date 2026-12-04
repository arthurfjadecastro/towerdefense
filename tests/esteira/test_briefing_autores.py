import unittest
from unittest import mock

from tests.esteira.gancho_briefing import CAMINHO, carregar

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


def registro(sha, nome, email, quando, assunto, mensagem):
    """Um commit como o `git log` devolve com o formato do briefing: cada campo termina em NUL."""
    return ''.join(campo + '\x00' for campo in (sha, nome, email, quando, assunto, mensagem))


class ComEquipeFixa(unittest.TestCase):
    def setUp(self):
        self.b = carregar()
        patch = mock.patch.object(self.b, 'equipe', return_value=EQUIPE)
        patch.start()
        self.addCleanup(patch.stop)


class AutorDoCommit(ComEquipeFixa):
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

    def test_nome_com_sobrenome_ponto_ou_email_ainda_e_a_pessoa(self):
        # O painel (tools/esteira/regras.py) já trata "Feito-por: John Maycon" como John.
        for valor in ('John Maycon', 'John.', 'John <john@exemplo.com>', 'JOHN MAYCON'):
            self.assertEqual(self.autor('Claude', f'Assunto (#1)\n\nFeito-por: {valor}\n'), 'John', valor)

    def test_login_do_github_no_feito_por_vale(self):
        self.assertEqual(self.autor('Claude', 'Assunto (#1)\n\nFeito-por: Johnmaycon15\n'), 'John')

    def test_nome_que_so_comeca_igual_nao_e_a_pessoa(self):
        self.assertIsNone(self.autor('Claude', 'Assunto (#1)\n\nFeito-por: Johnny\n'))


class LerCommits(ComEquipeFixa):
    def test_um_commit_com_feito_por(self):
        saida = registro('55554c7aaaaaaaaa', 'Claude', 'noreply@anthropic.com',
                         '2026-12-04T00:44:10-03:00', 'Escopo: D10 decidida', MENSAGEM_55554C7)
        self.assertEqual(self.b.ler_commits(saida), [
            {'sha': '55554c7', 'autor': 'John', 'quando': '2026-12-04 00:44', 'assunto': 'Escopo: D10 decidida'},
        ])

    def test_varios_commits_separados_por_quebra_de_linha(self):
        # O git põe uma quebra de linha entre um registro e o seguinte.
        saida = (registro('a' * 40, 'ravin', 'r@x', '2026-12-03T10:00:00-03:00', 'Um (#1)', 'Um (#1)\n')
                 + '\n'
                 + registro('b' * 40, 'Claude', 'c@x', '2026-12-03T09:00:00-03:00', 'Dois (#2)', 'Dois (#2)\n'))
        commits = self.b.ler_commits(saida)
        self.assertEqual([c['sha'] for c in commits], ['aaaaaaa', 'bbbbbbb'])
        self.assertEqual([c['autor'] for c in commits], ['Arthur', 'não identificado (Claude)'])
        self.assertEqual([c['assunto'] for c in commits], ['Um (#1)', 'Dois (#2)'])

    def test_mensagem_com_os_marcadores_antigos_nao_quebra_a_leitura(self):
        mensagem = 'Troca <<F>> e <<C>> (#9)\n\nO texto cita <<C>> e <<F>>.\n\nFeito-por: John\n'
        saida = registro('c' * 40, 'Claude', 'c@x', '2026-12-03T09:00:00-03:00', 'Troca <<F>> e <<C>> (#9)', mensagem)
        commits = self.b.ler_commits(saida)
        self.assertEqual(len(commits), 1)
        self.assertEqual(commits[0]['autor'], 'John')
        self.assertEqual(commits[0]['assunto'], 'Troca <<F>> e <<C>> (#9)')

    def test_saida_vazia_ou_cortada_nao_levanta(self):
        self.assertEqual(self.b.ler_commits(''), [])
        self.assertEqual(self.b.ler_commits('abc\x00ravin\x00'), [])

    def test_formato_do_log_tem_um_nul_depois_de_cada_campo(self):
        self.assertEqual(self.b.FORMATO_DO_LOG, '%H%x00%an%x00%ae%x00%aI%x00%s%x00%B%x00')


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
