import unittest
from dataclasses import replace

from esteira.regras import (Homologacao, label_valido, origem_do_pr,
                            pode_fazer_merge, suite_verde, ultimo_commit_em)

ARTHUR = 'arthurfjadecastro'
JOHN = 'Johnmaycon15'


def pode(origem, homologacoes, aprovado_por, verde):
    """Regra pura com todas as homologações feitas na versão atual do PR."""
    return pode_fazer_merge(origem, [replace(h, sha='v1') for h in homologacoes],
                            aprovado_por, verde, head_sha='v1')


class TestRegras(unittest.TestCase):
    def test_label_restrito_so_vale_do_arthur(self):
        self.assertTrue(label_valido('aprovado-arthur', 'arthurfjadecastro'))
        self.assertFalse(label_valido('aprovado-arthur', 'Johnmaycon15'))
        self.assertFalse(label_valido('pronto-para-agente', 'Johnmaycon15'))
        self.assertTrue(label_valido('ideia', 'Johnmaycon15'))

    def test_refazer_aceito_por_veredito_nao(self):
        self.assertTrue(label_valido('refazer', 'Johnmaycon15', via_veredito_nao=True))
        self.assertFalse(label_valido('refazer', 'Johnmaycon15'))

    def test_origem_do_pr(self):
        john = {'commit': {'author': {'name': 'Claude'}, 'message': 'x\n\nFeito-por: John'}}
        agente = {'commit': {'author': {'name': 'Agente PC'}, 'message': 'x'}}
        arthur = {'commit': {'author': {'name': 'ravin'}, 'message': 'x'}}
        self.assertEqual(origem_do_pr([agente, john]), 'john')
        self.assertEqual(origem_do_pr([agente, agente]), 'agente')
        self.assertEqual(origem_do_pr([arthur]), 'arthur')

    def test_suite_verde(self):
        ok = {'name': 'testes', 'status': 'completed', 'conclusion': 'success'}
        self.assertTrue(suite_verde([ok, {'name': 'x', 'status': 'completed', 'conclusion': 'skipped'}]))
        self.assertFalse(suite_verde([]))
        self.assertFalse(suite_verde([ok, {'name': 'x', 'status': 'in_progress', 'conclusion': None}]))
        self.assertFalse(suite_verde([{'name': 'testes', 'status': 'completed', 'conclusion': 'failure'}]))

    def test_suite_verde_exige_o_check_testes(self):
        outro = {'name': 'build', 'status': 'completed', 'conclusion': 'success'}
        self.assertFalse(suite_verde([outro]))
        self.assertFalse(suite_verde([{'status': 'completed', 'conclusion': 'success'}]))
        for conclusao in ('skipped', 'neutral'):
            self.assertFalse(suite_verde([{'name': 'testes', 'status': 'completed', 'conclusion': conclusao}]))
        ok = {'name': 'testes', 'status': 'completed', 'conclusion': 'success'}
        self.assertTrue(suite_verde([outro, ok, {'name': 'y', 'status': 'completed', 'conclusion': 'neutral'}]))

    def test_merge(self):
        a = Homologacao('Arthur', 'arthurfjadecastro', 'homologo', {}, '', '')
        a_nuvem = Homologacao('Arthur', 'claude-proxy', 'homologo', {}, '', '')
        j = Homologacao('John', 'Johnmaycon15', 'homologo', {}, '', '')
        self.assertEqual(pode('agente', [a], None, True)[0], True)
        self.assertEqual(pode('agente', [a], None, False)[0], False)
        self.assertEqual(pode('agente', [j], None, True)[0], False)
        self.assertEqual(pode('agente', [j], 'arthurfjadecastro', True)[0], True)
        self.assertEqual(pode('john', [j], 'arthurfjadecastro', True)[0], False)
        self.assertEqual(pode('john', [a], None, True)[0], True)
        self.assertEqual(pode('agente', [a_nuvem], None, True)[0], False)
        self.assertEqual(pode('agente', [a_nuvem], 'arthurfjadecastro', True)[0], True)
        nao = Homologacao('Arthur', 'arthurfjadecastro', 'nao', {}, '', '')
        self.assertEqual(pode('agente', [nao], 'arthurfjadecastro', True)[0], False)

    def test_merge_motivo_em_portugues(self):
        ok, motivo = pode('agente', [], None, True)
        self.assertFalse(ok)
        self.assertIn('homologação', motivo)
        ok, motivo = pode('agente', [], None, False)
        self.assertFalse(ok)
        self.assertTrue(motivo)

    def test_r4_origem_john_aceita_arthur_da_nuvem_com_label(self):
        a_nuvem = Homologacao('Arthur', 'claude-proxy', 'homologo', {}, '', '')
        j = Homologacao('John', 'Johnmaycon15', 'homologo', {}, '', '')
        self.assertFalse(pode('john', [a_nuvem], None, True)[0])
        self.assertTrue(pode('john', [a_nuvem], ARTHUR, True)[0])
        # John homologando o próprio trabalho continua não valendo
        self.assertFalse(pode('john', [j], ARTHUR, True)[0])

    def test_r5_nao_mais_recente_bloqueia_e_posterior_desbloqueia(self):
        a_ok = Homologacao('Arthur', ARTHUR, 'homologo', {}, '', '2026-12-01T10:00:00Z')
        j_nao = Homologacao('John', 'Johnmaycon15', 'nao', {}, '', '2026-12-01T11:00:00Z')
        a_ok2 = Homologacao('Arthur', ARTHUR, 'homologo', {}, '', '2026-12-01T12:00:00Z')
        self.assertFalse(pode('agente', [a_ok, j_nao], ARTHUR, True)[0])
        # independe da ordem da lista
        self.assertFalse(pode('agente', [j_nao, a_ok], ARTHUR, True)[0])
        self.assertTrue(pode('agente', [a_ok, j_nao, a_ok2], None, True)[0])

    def test_r5_nao_antigo_nao_bloqueia(self):
        nao = Homologacao('Arthur', ARTHUR, 'nao', {}, '', '2026-12-01T09:00:00Z')
        a_ok = Homologacao('Arthur', ARTHUR, 'homologo', {}, '', '2026-12-01T10:00:00Z')
        self.assertTrue(pode('agente', [nao, a_ok], None, True)[0])

    def test_r5_origem_john_so_arthur_desbloqueia(self):
        a_nao = Homologacao('Arthur', ARTHUR, 'nao', {}, '', '2026-12-01T09:00:00Z')
        j_ok = Homologacao('John', 'Johnmaycon15', 'homologo', {}, '', '2026-12-01T10:00:00Z')
        self.assertFalse(pode('john', [a_nao, j_ok], ARTHUR, True)[0])


class TestOrigemELabels(unittest.TestCase):
    """Achado 4 e testes adiados da T1(d)."""

    @staticmethod
    def c(nome='ravin', msg='x', login=None):
        return {'commit': {'author': {'name': nome}, 'message': msg},
                'author': {'login': login} if login else None}

    def test_lista_vazia_e_arthur(self):
        self.assertEqual(origem_do_pr([]), 'arthur')

    def test_autor_exatamente_john(self):
        self.assertEqual(origem_do_pr([self.c('John')]), 'john')

    def test_agente_misturado_com_arthur_e_arthur(self):
        self.assertEqual(origem_do_pr([self.c('Agente PC'), self.c('ravin')]), 'arthur')

    def test_login_do_commit(self):
        self.assertEqual(origem_do_pr([self.c('Claude', login=JOHN)]), 'john')
        self.assertEqual(origem_do_pr([self.c('Claude', login=ARTHUR)]), 'arthur')

    def test_autor_do_pr(self):
        self.assertEqual(origem_do_pr([self.c('Claude')], autor_pr=JOHN), 'john')
        self.assertEqual(origem_do_pr([self.c('Agente PC')], autor_pr=ARTHUR), 'agente')

    def test_trailer_sem_diferenciar_maiusculas(self):
        for msg in ('x\n\nfeito-por: john', 'x\n\nFEITO-POR:John', 'x\n\nFeito-por:   John Maycon'):
            self.assertEqual(origem_do_pr([self.c('Claude', msg)]), 'john', msg)

    def test_nomes_do_john(self):
        for nome in ('John Maycon', 'Johnmaycon15', 'john'):
            self.assertEqual(origem_do_pr([self.c(nome)]), 'john', nome)

    def test_commit_sem_autor_do_github(self):
        self.assertEqual(origem_do_pr([{'commit': {'author': {'name': 'ravin'}, 'message': 'x'},
                                        'author': None}]), 'arthur')

    def test_label_desconhecido(self):
        self.assertFalse(label_valido('qualquer', ARTHUR))

    def test_arthur_aplicando_refazer(self):
        self.assertTrue(label_valido('refazer', ARTHUR))


class TestVersao(unittest.TestCase):
    """Achado 1: homologação e aprovação valem só para a versão (commit) testada."""

    def test_homologacao_de_outra_versao_nao_vale(self):
        a_velha = Homologacao('Arthur', ARTHUR, 'homologo', {}, '', '2026-12-01T10:00:00Z', sha='v1')
        self.assertFalse(pode_fazer_merge('agente', [a_velha], None, True, head_sha='v2')[0])
        self.assertTrue(pode_fazer_merge('agente', [a_velha], None, True, head_sha='v1')[0])

    def test_sem_versao_conhecida_nada_vale(self):
        a = Homologacao('Arthur', ARTHUR, 'homologo', {}, '', '2026-12-01T10:00:00Z')
        ok, motivo = pode_fazer_merge('agente', [a], ARTHUR, True, head_sha='')
        self.assertFalse(ok)
        self.assertIn('versão', motivo)

    def test_nao_de_outra_versao_nao_bloqueia_nova_versao(self):
        nao = Homologacao('Arthur', ARTHUR, 'nao', {}, '', '2026-12-01T09:00:00Z', sha='v1')
        ok2 = Homologacao('John', JOHN, 'homologo', {}, '', '2026-12-01T08:00:00Z', sha='v2')
        self.assertTrue(pode_fazer_merge('agente', [nao, ok2], ARTHUR, True, head_sha='v2')[0])

    def test_head_sha_obrigatorio(self):
        with self.assertRaises(TypeError):
            pode_fazer_merge('agente', [], None, True)  # sem head_sha não há conferência de versão

    def test_ultimo_commit_em(self):
        c1 = {'commit': {'committer': {'date': '2026-12-01T10:00:00Z'}}}
        c2 = {'commit': {'committer': {'date': '2026-12-02T08:30:00Z'}}}
        sem = {'commit': {'committer': {}}}
        self.assertEqual(ultimo_commit_em([c2, c1]).isoformat(), '2026-12-02T08:30:00+00:00')
        self.assertIsNone(ultimo_commit_em([]))
        self.assertIsNone(ultimo_commit_em([c1, sem]))  # data faltando: não dá para conferir


if __name__ == '__main__':
    unittest.main()
