import json
import unittest

from tests.esteira.fake_github import FakeGitHub
from tools.esteira import acoes
from tools.esteira.github import GitHubIndisponivel
from tools.esteira.homologacao import MARCADOR, RegistroParcial

REPO = 'arthurfjadecastro/towerdefense'
R = f'repos/{REPO}'
ARTHUR = 'arthurfjadecastro'
JOHN = 'Johnmaycon15'


def comentario_hom(pessoa, login, veredito='homologo', quando='2026-12-01T10:00:00', sha='abc'):
    d = json.dumps({'pessoa': pessoa, 'veredito': veredito, 'criterios': {}, 'comentario': '',
                    'quando': quando, 'sha': sha})
    return {'body': f'{MARCADOR}\n<!--json:{d}-->', 'user': {'login': login}}


def evento(ator, label='aprovado-arthur', tipo='labeled', quando='2026-12-01T12:00:00Z'):
    return {'event': tipo, 'label': {'name': label}, 'actor': {'login': ator}, 'created_at': quando}


def commit(nome='Arthur', quando='2026-12-01T09:00:00Z'):
    return {'commit': {'author': {'name': nome}, 'committer': {'date': quando}, 'message': 'x'}}


def cenario(verde=True, comentarios=None, eventos=None, labels=('aprovado-arthur',), commits=None):
    run = {'name': 'testes', 'status': 'completed', 'conclusion': 'success' if verde else 'failure'}
    return {
        ('GET', f'{R}/pulls/7'): {'head': {'sha': 'abc'}, 'labels': [{'name': n} for n in labels],
                                  'html_url': 'https://github.com/x/pull/7'},
        ('GET', f'{R}/commits/abc/check-runs'): {'check_runs': [run]},
        ('GET', f'{R}/pulls/7/commits?per_page=100'): commits if commits is not None else [commit()],
        ('GET', f'{R}/issues/7/comments?per_page=100'): comentarios or [],
        ('GET', f'{R}/issues/7/events?per_page=100'): eventos or [],
    }


MERGE = ('PUT', f'{R}/pulls/7/merge', {'merge_method': 'squash', 'sha': 'abc'})


def escritas(gh):
    return [c for c in gh.chamadas if c[0] != 'GET']


class TestNovo(unittest.TestCase):
    def test_novo_nunca_entra_na_sprint(self):
        gh = FakeGitHub({('POST', f'{R}/issues'): {'number': 12, 'html_url': 'https://x/12'}}, repo=REPO)
        r = acoes.criar_issue(gh, 'ideia', 'Torre de gelo', 'Desacelera', ['Torre desacelera'], False, 'John')
        self.assertEqual(r, {'numero': 12, 'url': 'https://x/12'})
        _, _, dados = gh.chamadas[0]
        self.assertNotIn('milestone', dados)
        self.assertEqual(dados['labels'], ['ideia', 'entrada'])
        self.assertIn('## Descrição', dados['body'])
        self.assertIn('- [ ] Torre desacelera', dados['body'])
        self.assertIn('Registrado por: John', dados['body'])

    def test_novo_futuro_e_sem_criterios(self):
        gh = FakeGitHub({('POST', f'{R}/issues'): {'number': 1, 'html_url': 'u'}}, repo=REPO)
        acoes.criar_issue(gh, 'bug', 't', 'd', [], True, 'Arthur')
        dados = gh.chamadas[0][2]
        self.assertEqual(dados['labels'], ['bug', 'futuro'])
        self.assertIn('a definir no refinamento', dados['body'])

    def test_novo_tipo_invalido(self):
        gh = FakeGitHub(repo=REPO)
        with self.assertRaises(ValueError):
            acoes.criar_issue(gh, 'feature', 't', 'd', [], False, 'Arthur')
        self.assertEqual(gh.chamadas, [])


    def test_novo_relacionada(self):
        gh = FakeGitHub({('POST', f'{R}/issues'): {'number': 5, 'html_url': 'u'}}, repo=REPO)
        acoes.criar_issue(gh, 'bug', 't', 'd', ['c'], False, 'John', relacionada=9)
        self.assertIn('Relacionada: #9', gh.chamadas[0][2]['body'])

    def test_novo_processo(self):
        gh = FakeGitHub({('POST', f'{R}/issues'): {'number': 5, 'html_url': 'u'}}, repo=REPO)
        acoes.criar_issue(gh, 'processo', 't', 'd', [], False, 'John')
        self.assertEqual(gh.chamadas[0][2]['labels'], ['processo', 'entrada'])


def _issue(n, labels=(), body='', id_=None):
    return {'number': n, 'id': id_ or n * 1000, 'body': body, 'labels': [{'name': l} for l in labels]}


HIP = ('GET', f'{R}/issues?labels=hipotese&state=all&per_page=100')


class TestRefinar(unittest.TestCase):
    def test_refinar_aplica_labels_e_pai(self):
        gh = FakeGitHub({('GET', f'{R}/issues/12'): _issue(12, ['entrada'], id_=555),
                         ('GET', f'{R}/issues/3'): _issue(3, ['epico'])}, repo=REPO)
        r = acoes.refinar(gh, 12, 'historia', 'P1', 'M', 3, None, ambiente={})
        self.assertIn(('DELETE', f'{R}/issues/12/labels/entrada', None), gh.chamadas)
        self.assertIn(('DELETE', f'{R}/issues/12/labels/futuro', None), gh.chamadas)
        self.assertIn(('POST', f'{R}/issues/12/labels',
                       {'labels': ['refinando', 'historia', 'P1', 'tam-M']}), gh.chamadas)
        self.assertIn(('POST', f'{R}/issues/3/sub_issues',
                       {'sub_issue_id': 555, 'replace_parent': True}), gh.chamadas)
        self.assertTrue(r)

    def test_refinar_404_tolerado_e_falha_parcial(self):
        gh = FakeGitHub({('GET', f'{R}/issues/12'): _issue(12),
                         ('DELETE', f'{R}/issues/12/labels/entrada'): GitHubIndisponivel('HTTP 404'),
                         ('POST', f'{R}/issues/12/labels'): GitHubIndisponivel('HTTP 500')}, repo=REPO)
        with self.assertRaises(RegistroParcial) as c:
            acoes.refinar(gh, 12, 'epico', 'P2', None, None, None, ambiente={})
        self.assertTrue(c.exception.acoes)

    def test_refinar_tarefa_sem_pai_recusa(self):
        gh = FakeGitHub({('GET', f'{R}/issues/12'): _issue(12)}, repo=REPO)
        with self.assertRaises(acoes.RefinoRecusado) as c:
            acoes.refinar(gh, 12, 'tarefa', 'P2', None, None, None, ambiente={})
        self.assertIn('história-pai', str(c.exception))
        self.assertEqual(escritas(gh), [])

    def test_refinar_pai_nivel_errado_recusa(self):
        gh = FakeGitHub({('GET', f'{R}/issues/12'): _issue(12),
                         ('GET', f'{R}/issues/3'): _issue(3, ['tarefa'])}, repo=REPO)
        with self.assertRaises(acoes.RefinoRecusado):
            acoes.refinar(gh, 12, 'tarefa', 'P2', None, 3, None, ambiente={})
        self.assertEqual(escritas(gh), [])

    def test_refinar_pai_sem_nivel_recusa(self):
        gh = FakeGitHub({('GET', f'{R}/issues/12'): _issue(12),
                         ('GET', f'{R}/issues/3'): _issue(3, ['entrada'])}, repo=REPO)
        with self.assertRaises(acoes.RefinoRecusado) as c:
            acoes.refinar(gh, 12, 'tarefa', 'P2', None, 3, None, ambiente={})
        self.assertIn('Refine o #3 primeiro', str(c.exception))
        self.assertNotIn('<pai>', str(c.exception))
        self.assertEqual(escritas(gh), [])

    def test_refinar_hipotese_inexistente_recusa(self):
        gh = FakeGitHub({('GET', f'{R}/issues/12'): _issue(12),
                         HIP: [{'number': 40, 'title': 'H-02 outra'}]}, repo=REPO)
        with self.assertRaises(acoes.RefinoRecusado):
            acoes.refinar(gh, 12, 'epico', 'P2', None, None, 'H-01', ambiente={})
        self.assertEqual(escritas(gh), [])

    def test_refinar_hipotese_grava_linha(self):
        gh = FakeGitHub({('GET', f'{R}/issues/12'): _issue(12, body='## Descrição\nx\n'),
                         HIP: [{'number': 40, 'title': 'H-01 torres'}]}, repo=REPO)
        acoes.refinar(gh, 12, 'epico', 'P2', None, None, 'H-01', ambiente={})
        patch = [c for c in gh.chamadas if c[0] == 'PATCH'][0]
        self.assertEqual(patch[1], f'{R}/issues/12')
        self.assertIn('Hipótese: #40', patch[2]['body'])
        self.assertTrue(patch[2]['body'].startswith('## Descrição'))

    def test_refinar_hipotese_ja_gravada_nao_duplica(self):
        gh = FakeGitHub({('GET', f'{R}/issues/12'): _issue(12, body='x\nHipótese: #40\n'),
                         HIP: [{'number': 40, 'title': 'H-01 torres'}]}, repo=REPO)
        acoes.refinar(gh, 12, 'epico', 'P2', None, None, 'H-01', ambiente={})
        self.assertEqual([c for c in gh.chamadas if c[0] == 'PATCH'], [])

    def test_refinar_hipotese_h1_nao_casa_h10(self):
        gh = FakeGitHub({('GET', f'{R}/issues/12'): _issue(12),
                         HIP: [{'number': 40, 'title': 'H-10 outra coisa'}]}, repo=REPO)
        with self.assertRaises(acoes.RefinoRecusado):
            acoes.refinar(gh, 12, 'epico', 'P2', None, None, 'H-1', ambiente={})
        self.assertEqual(escritas(gh), [])

    def test_refinar_hipotese_h1_com_dois_pontos(self):
        gh = FakeGitHub({('GET', f'{R}/issues/12'): _issue(12),
                         HIP: [{'number': 40, 'title': 'H-10 outra'}, {'number': 41, 'title': 'H-1: x'}]},
                        repo=REPO)
        acoes.refinar(gh, 12, 'epico', 'P2', None, None, 'H-1', ambiente={})
        patch = [c for c in gh.chamadas if c[0] == 'PATCH'][0]
        self.assertIn('Hipótese: #41', patch[2]['body'])

    def test_refinar_tamanho_fora_de_historia_recusa(self):
        gh = FakeGitHub({('GET', f'{R}/issues/12'): _issue(12),
                         ('GET', f'{R}/issues/3'): _issue(3, ['historia'])}, repo=REPO)
        with self.assertRaises(acoes.RefinoRecusado):
            acoes.refinar(gh, 12, 'tarefa', 'P2', 'M', 3, None, ambiente={})
        self.assertEqual(escritas(gh), [])

    def test_refinar_historia_sem_tamanho_recusa(self):
        gh = FakeGitHub({('GET', f'{R}/issues/12'): _issue(12),
                         ('GET', f'{R}/issues/3'): _issue(3, ['epico'])}, repo=REPO)
        with self.assertRaises(acoes.RefinoRecusado):
            acoes.refinar(gh, 12, 'historia', 'P2', None, 3, None, ambiente={})
        self.assertEqual(escritas(gh), [])

    def test_refinar_agente_recusa(self):
        gh = FakeGitHub(repo=REPO)
        with self.assertRaises(acoes.RefinoRecusado):
            acoes.refinar(gh, 12, 'epico', 'P2', None, None, None, ambiente={'TD_AGENTE': '1'})
        self.assertEqual(gh.chamadas, [])

    def test_refinar_troca_prioridade_remove_antiga(self):
        gh = FakeGitHub({('GET', f'{R}/issues/12'): _issue(12, ['epico', 'P1', 'refinando'])}, repo=REPO)
        acoes.refinar(gh, 12, 'epico', 'P0', None, None, None, ambiente={})
        self.assertIn(('DELETE', f'{R}/issues/12/labels/P1', None), gh.chamadas)
        self.assertNotIn(('DELETE', f'{R}/issues/12/labels/epico', None), gh.chamadas)

    def test_refinar_de_novo_nao_duplica_etapa(self):
        for etapa in ('pronto-para-agente', 'em-andamento', 'testes-automaticos', 'homologacao'):
            gh = FakeGitHub({('GET', f'{R}/issues/12'): _issue(12, ['epico', 'P1', etapa])}, repo=REPO)
            acoes.refinar(gh, 12, 'epico', 'P0', None, None, None, ambiente={})
            posts = [c for c in gh.chamadas if c[0] == 'POST' and c[1].endswith('/labels')]
            self.assertEqual(posts[0][2], {'labels': ['epico', 'P0']}, etapa)
            self.assertNotIn(('DELETE', f'{R}/issues/12/labels/{etapa}', None), gh.chamadas)

    def test_refinar_sem_etapa_adiciona_refinando(self):
        gh = FakeGitHub({('GET', f'{R}/issues/12'): _issue(12, [])}, repo=REPO)
        acoes.refinar(gh, 12, 'epico', 'P0', None, None, None, ambiente={})
        self.assertIn(('POST', f'{R}/issues/12/labels', {'labels': ['refinando', 'epico', 'P0']}), gh.chamadas)


class TestAprovar(unittest.TestCase):
    def test_aprovar_recusa_john(self):
        gh = FakeGitHub(cenario(), repo=REPO)
        r = acoes.aprovar(gh, 7, 'John', True)
        self.assertIn('Arthur', r)
        self.assertEqual(escritas(gh), [])

    def test_aprovar_nuvem_so_label(self):
        gh = FakeGitHub(cenario(), repo=REPO)
        r = acoes.aprovar(gh, 7, 'Arthur', False)
        self.assertEqual(r, "Marcado. Para concluir o merge, diga 'aprovar' no PC.")
        self.assertEqual(escritas(gh), [('POST', f'{R}/issues/7/labels', {'labels': ['aprovado-arthur']})])

    def test_aprovar_bloqueia_suite_vermelha(self):
        gh = FakeGitHub(cenario(verde=False, comentarios=[comentario_hom('Arthur', ARTHUR)]), repo=REPO)
        r = acoes.aprovar(gh, 7, 'Arthur', True)
        self.assertIn('suíte', r)
        self.assertEqual(escritas(gh), [])

    def test_aprovar_local_faz_merge(self):
        resp = cenario(comentarios=[comentario_hom('Arthur', ARTHUR)])
        resp[('PUT', f'{R}/pulls/7/merge')] = {'merged': True}
        gh = FakeGitHub(resp, repo=REPO)
        r = acoes.aprovar(gh, 7, 'Arthur', True)
        self.assertIn('https://github.com/x/pull/7', r)
        self.assertEqual(escritas(gh), [MERGE])

    def test_aprovar_local_sem_homologacao_nao_escreve(self):
        gh = FakeGitHub(cenario(), repo=REPO)
        r = acoes.aprovar(gh, 7, 'Arthur', True)
        self.assertIn('falta', r)
        self.assertEqual(escritas(gh), [])

    def test_r7_ultimo_labeled_vale(self):
        # John pôs por último: o label atual não vale como aprovação do Arthur
        resp = cenario(comentarios=[comentario_hom('Arthur', JOHN)],
                       eventos=[evento(ARTHUR), evento(JOHN)])
        gh = FakeGitHub(resp, repo=REPO)
        self.assertEqual(acoes.quem_aprovou(gh, 7), JOHN)
        r = acoes.aprovar(gh, 7, 'Arthur', True)
        self.assertEqual(escritas(gh), [])
        self.assertIn('falta', r)

    def test_r7_ultimo_labeled_do_arthur(self):
        resp = cenario(comentarios=[comentario_hom('Arthur', JOHN)],
                       eventos=[evento(JOHN), evento(ARTHUR), evento(JOHN, 'bug')])
        resp[('PUT', f'{R}/pulls/7/merge')] = {'merged': True}
        gh = FakeGitHub(resp, repo=REPO)
        self.assertEqual(acoes.quem_aprovou(gh, 7), ARTHUR)
        acoes.aprovar(gh, 7, 'Arthur', True)
        self.assertEqual(len(escritas(gh)), 1)

    def test_label_removido_nao_conta(self):
        gh = FakeGitHub(cenario(labels=(), eventos=[evento(ARTHUR)]), repo=REPO)
        self.assertIsNone(acoes.quem_aprovou(gh, 7))

    def test_merge_recusado_pela_api(self):
        resp = cenario(comentarios=[comentario_hom('Arthur', ARTHUR)])
        resp[('PUT', f'{R}/pulls/7/merge')] = GitHubIndisponivel('HTTP 405')
        gh = FakeGitHub(resp, repo=REPO)
        r = acoes.aprovar(gh, 7, 'Arthur', True)
        self.assertIn('não', r.lower())
        self.assertNotIn('Merge feito', r)

    def _so_john(self, login_user):
        resp = cenario(labels=(), comentarios=[comentario_hom('John', JOHN)])
        resp[('GET', 'user')] = {'login': login_user}
        resp[('PUT', f'{R}/pulls/7/merge')] = {'merged': True}
        return FakeGitHub(resp, repo=REPO)

    def test_ok_na_conversa_vale_com_login_do_arthur(self):
        gh = self._so_john(ARTHUR)
        r = acoes.aprovar(gh, 7, 'Arthur', True, ambiente={})
        self.assertIn('Merge feito', r)
        self.assertEqual(escritas(gh), [MERGE])

    def test_ok_na_conversa_nao_vale_com_outro_login(self):
        gh = self._so_john(JOHN)
        r = acoes.aprovar(gh, 7, 'Arthur', True, ambiente={})
        self.assertIn('não consegui confirmar', r.lower())
        self.assertEqual(escritas(gh), [])

    def test_agente_do_pc_nao_aprova(self):
        gh = self._so_john(ARTHUR)
        r = acoes.aprovar(gh, 7, 'Arthur', True, ambiente={'TD_AGENTE': '1'})
        self.assertIn('agente do PC', r)
        self.assertEqual(escritas(gh), [])


class TestOrigemNoAprovar(unittest.TestCase):
    def test_pr_aberto_pelo_john_exige_o_arthur(self):
        # commits com outro nome, mas o PR é do John: homologação do John + marca não bastam
        resp = cenario(comentarios=[comentario_hom('John', JOHN)], eventos=[evento(ARTHUR)],
                       commits=[commit('Claude')])
        resp[('GET', f'{R}/pulls/7')]['user'] = {'login': JOHN}
        resp[('PUT', f'{R}/pulls/7/merge')] = {'merged': True}
        gh = FakeGitHub(resp, repo=REPO)
        r = acoes.aprovar(gh, 7, 'Arthur', True, ambiente={})
        self.assertEqual(escritas(gh), [])
        self.assertIn('falta a homologação do Arthur', r)


class TestVersaoDoAprovar(unittest.TestCase):
    """Achado 1: aprovação e homologação valem só para a versão testada; o merge fixa o sha."""

    def test_aprovado_antes_do_ultimo_commit_nao_vale(self):
        resp = cenario(comentarios=[comentario_hom('John', JOHN)],
                       eventos=[evento(ARTHUR, quando='2026-12-01T08:00:00Z')],
                       commits=[commit(quando='2026-12-01T07:00:00Z'), commit(quando='2026-12-01T09:00:00Z')])
        resp[('PUT', f'{R}/pulls/7/merge')] = {'merged': True}
        gh = FakeGitHub(resp, repo=REPO)
        r = acoes.aprovar(gh, 7, 'Arthur', True, ambiente={})
        self.assertEqual(escritas(gh), [])
        self.assertIn('falta', r)

    def test_aprovado_depois_do_ultimo_commit_vale(self):
        resp = cenario(comentarios=[comentario_hom('John', JOHN)],
                       eventos=[evento(ARTHUR, quando='2026-12-01T09:00:01Z')])
        resp[('PUT', f'{R}/pulls/7/merge')] = {'merged': True}
        gh = FakeGitHub(resp, repo=REPO)
        acoes.aprovar(gh, 7, 'Arthur', True, ambiente={})
        self.assertEqual(escritas(gh), [MERGE])

    def test_commit_sem_data_nao_confirma_aprovacao(self):
        sem_data = {'commit': {'author': {'name': 'Arthur'}, 'message': 'x'}}
        resp = cenario(comentarios=[comentario_hom('John', JOHN)], eventos=[evento(ARTHUR)],
                       commits=[sem_data])
        gh = FakeGitHub(resp, repo=REPO)
        acoes.aprovar(gh, 7, 'Arthur', True, ambiente={})
        self.assertEqual(escritas(gh), [])

    def test_homologacao_de_versao_antiga_nao_libera(self):
        resp = cenario(comentarios=[comentario_hom('Arthur', ARTHUR, sha='velho')])
        resp[('GET', 'user')] = {'login': ARTHUR}
        gh = FakeGitHub(resp, repo=REPO)
        r = acoes.aprovar(gh, 7, 'Arthur', True, ambiente={})
        self.assertEqual(escritas(gh), [])
        self.assertIn('falta', r)

    def test_repro_pr_do_agente_nao_do_arthur_cancela_aprovacao(self):
        # 1) Arthur pôs aprovado-arthur; 2) Arthur homologou "não": o registro tira a aprovação
        from tools.esteira.homologacao import registrar
        from tools.esteira.regras import Homologacao
        gh = FakeGitHub({('GET', f'{R}/pulls/7'): {'head': {'sha': 'abc'}}}, repo=REPO)
        registrar(gh, 7, Homologacao('Arthur', '', 'nao', {}, 'falhou', '2026-12-01T11:00:00Z'),
                  'agente', ambiente={})
        self.assertIn(('DELETE', f'{R}/issues/7/labels/aprovado-arthur', None), gh.chamadas)
        # 3) John homologa depois; sem a aprovação, o merge não sai pela marca antiga
        resp = cenario(labels=(), eventos=[evento(ARTHUR)],
                       comentarios=[comentario_hom('Arthur', ARTHUR, 'nao', '2026-12-01T11:00:00'),
                                    comentario_hom('John', JOHN, 'homologo', '2026-12-01T12:00:00')])
        resp[('GET', 'user')] = GitHubIndisponivel('sem login')
        gh = FakeGitHub(resp, repo=REPO)
        r = acoes.aprovar(gh, 7, 'Arthur', True, ambiente={})
        self.assertEqual(escritas(gh), [])
        self.assertIn('falta', r)

    def test_repro_pr_do_john_arthur_declarado_pela_conta_do_john(self):
        resp = cenario(eventos=[evento(ARTHUR)],
                       commits=[{'commit': {'author': {'name': 'John'}, 'committer': {'date': '2026-12-01T09:00:00Z'},
                                            'message': 'x'}}],
                       comentarios=[comentario_hom('Arthur', ARTHUR, 'nao', '2026-12-01T11:00:00'),
                                    comentario_hom('Arthur', JOHN, 'homologo', '2026-12-01T12:00:00')])
        resp[('GET', 'user')] = {'login': JOHN}
        resp[('PUT', f'{R}/pulls/7/merge')] = {'merged': True}
        gh = FakeGitHub(resp, repo=REPO)
        r = acoes.aprovar(gh, 7, 'Arthur', True, ambiente={})
        self.assertEqual(escritas(gh), [])
        self.assertNotIn('Merge feito', r)


if __name__ == '__main__':
    unittest.main()
