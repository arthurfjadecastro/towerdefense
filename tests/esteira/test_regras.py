import unittest

from esteira.regras import (Homologacao, label_valido, origem_do_pr,
                            pode_fazer_merge, suite_verde)

ARTHUR = 'arthurfjadecastro'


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
        ok = {'status': 'completed', 'conclusion': 'success'}
        self.assertTrue(suite_verde([ok, {'status': 'completed', 'conclusion': 'skipped'}]))
        self.assertFalse(suite_verde([]))
        self.assertFalse(suite_verde([ok, {'status': 'in_progress', 'conclusion': None}]))
        self.assertFalse(suite_verde([{'status': 'completed', 'conclusion': 'failure'}]))

    def test_merge(self):
        a = Homologacao('Arthur', 'arthurfjadecastro', 'homologo', {}, '', '')
        a_nuvem = Homologacao('Arthur', 'claude-proxy', 'homologo', {}, '', '')
        j = Homologacao('John', 'Johnmaycon15', 'homologo', {}, '', '')
        self.assertEqual(pode_fazer_merge('agente', [a], None, True)[0], True)
        self.assertEqual(pode_fazer_merge('agente', [a], None, False)[0], False)
        self.assertEqual(pode_fazer_merge('agente', [j], None, True)[0], False)
        self.assertEqual(pode_fazer_merge('agente', [j], 'arthurfjadecastro', True)[0], True)
        self.assertEqual(pode_fazer_merge('john', [j], 'arthurfjadecastro', True)[0], False)
        self.assertEqual(pode_fazer_merge('john', [a], None, True)[0], True)
        self.assertEqual(pode_fazer_merge('agente', [a_nuvem], None, True)[0], False)
        self.assertEqual(pode_fazer_merge('agente', [a_nuvem], 'arthurfjadecastro', True)[0], True)
        nao = Homologacao('Arthur', 'arthurfjadecastro', 'nao', {}, '', '')
        self.assertEqual(pode_fazer_merge('agente', [nao], 'arthurfjadecastro', True)[0], False)

    def test_merge_motivo_em_portugues(self):
        ok, motivo = pode_fazer_merge('agente', [], None, True)
        self.assertFalse(ok)
        self.assertIn('homologação', motivo)
        ok, motivo = pode_fazer_merge('agente', [], None, False)
        self.assertFalse(ok)
        self.assertTrue(motivo)

    def test_r4_origem_john_aceita_arthur_da_nuvem_com_label(self):
        a_nuvem = Homologacao('Arthur', 'claude-proxy', 'homologo', {}, '', '')
        j = Homologacao('John', 'Johnmaycon15', 'homologo', {}, '', '')
        self.assertFalse(pode_fazer_merge('john', [a_nuvem], None, True)[0])
        self.assertTrue(pode_fazer_merge('john', [a_nuvem], ARTHUR, True)[0])
        # John homologando o próprio trabalho continua não valendo
        self.assertFalse(pode_fazer_merge('john', [j], ARTHUR, True)[0])

    def test_r5_nao_mais_recente_bloqueia_e_posterior_desbloqueia(self):
        a_ok = Homologacao('Arthur', ARTHUR, 'homologo', {}, '', '2026-12-01T10:00:00Z')
        j_nao = Homologacao('John', 'Johnmaycon15', 'nao', {}, '', '2026-12-01T11:00:00Z')
        a_ok2 = Homologacao('Arthur', ARTHUR, 'homologo', {}, '', '2026-12-01T12:00:00Z')
        self.assertFalse(pode_fazer_merge('agente', [a_ok, j_nao], ARTHUR, True)[0])
        # independe da ordem da lista
        self.assertFalse(pode_fazer_merge('agente', [j_nao, a_ok], ARTHUR, True)[0])
        self.assertTrue(pode_fazer_merge('agente', [a_ok, j_nao, a_ok2], None, True)[0])

    def test_r5_nao_antigo_nao_bloqueia(self):
        nao = Homologacao('Arthur', ARTHUR, 'nao', {}, '', '2026-12-01T09:00:00Z')
        a_ok = Homologacao('Arthur', ARTHUR, 'homologo', {}, '', '2026-12-01T10:00:00Z')
        self.assertTrue(pode_fazer_merge('agente', [nao, a_ok], None, True)[0])

    def test_r5_origem_john_so_arthur_desbloqueia(self):
        a_nao = Homologacao('Arthur', ARTHUR, 'nao', {}, '', '2026-12-01T09:00:00Z')
        j_ok = Homologacao('John', 'Johnmaycon15', 'homologo', {}, '', '2026-12-01T10:00:00Z')
        self.assertFalse(pode_fazer_merge('john', [a_nao, j_ok], ARTHUR, True)[0])


if __name__ == '__main__':
    unittest.main()
