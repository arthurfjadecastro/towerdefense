import json
import os
import unittest
from unittest import mock

from tests.esteira.fake_github import FakeGitHub
from tools.esteira import acoes
from tools.esteira.github import GitHubIndisponivel
from tools.esteira.homologacao import MARCADOR, RegistroParcial
from tools.esteira.pedidos import (Resposta, ler_pedido, ler_respostas, formatar_registro, formatar_resposta)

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
    """O PR #7 na versão `abc`. O commit da cabeça (`commits/abc`) é o último da lista (#261)."""
    run = {'name': 'testes', 'status': 'completed', 'conclusion': 'success' if verde else 'failure'}
    commits = commits if commits is not None else [commit()]
    return {
        ('GET', f'{R}/commits/abc'): commits[-1] if commits else None,
        ('GET', f'{R}/pulls/7'): {'head': {'sha': 'abc'}, 'labels': [{'name': n} for n in labels],
                                  'html_url': 'https://github.com/x/pull/7'},
        ('GET', f'{R}/commits/abc/check-runs'): {'check_runs': [run]},
        ('GET', f'{R}/pulls/7/commits?per_page=100'): commits,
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

    def test_aprovacao_na_segunda_pagina_dos_eventos_e_enxergada(self):
        outros = [evento(JOHN, label='bug')] * 100
        resp = cenario(eventos=outros)
        resp[('GET', f'{R}/issues/7/events?per_page=100&page=2')] = outros[:49] + [evento(ARTHUR)]
        self.assertEqual(acoes.quem_aprovou(FakeGitHub(resp, repo=REPO), 7), ARTHUR)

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


def _paginas_cheias(resp, caminho, item, ultima=100):
    """Páginas 1 a 19 cheias de `item`; a 20ª (o teto) com `ultima` itens."""
    from tools.esteira.github import TETO_DE_PAGINAS
    resp[('GET', caminho)] = [item] * 100
    for n in range(2, TETO_DE_PAGINAS):
        resp[('GET', f'{caminho}&page={n}')] = [item] * 100
    resp[('GET', f'{caminho}&page={TETO_DE_PAGINAS}')] = [item] * ultima


class TestAprovarComListaNoTeto(unittest.TestCase):
    """#261: se os comentários ou os eventos do PR não puderam ser lidos inteiros, o merge é recusado."""
    COMUM = {'body': 'comentário', 'user': {'login': ARTHUR}}

    def test_comentarios_no_teto_recusam_o_merge(self):
        resp = cenario(comentarios=[comentario_hom('Arthur', ARTHUR)])
        _paginas_cheias(resp, f'{R}/issues/7/comments?per_page=100', self.COMUM)
        resp[('PUT', f'{R}/pulls/7/merge')] = {'merged': True}
        gh = FakeGitHub(resp, repo=REPO)
        r = acoes.aprovar(gh, 7, 'Arthur', True, ambiente={})
        self.assertEqual(r, 'Ainda não dá para fazer o merge: não deu para ler todos os comentários do PR; '
                            'nada foi alterado.')
        self.assertEqual(escritas(gh), [])

    def test_eventos_no_teto_recusam_o_merge(self):
        resp = cenario(comentarios=[comentario_hom('Arthur', ARTHUR)])
        _paginas_cheias(resp, f'{R}/issues/7/events?per_page=100', evento(JOHN, label='bug'))
        resp[('GET', 'user')] = {'login': ARTHUR}
        resp[('PUT', f'{R}/pulls/7/merge')] = {'merged': True}
        gh = FakeGitHub(resp, repo=REPO)
        r = acoes.aprovar(gh, 7, 'Arthur', True, ambiente={})
        self.assertEqual(r, 'Ainda não dá para fazer o merge: não deu para ler todos os eventos do PR; '
                            'nada foi alterado.')
        self.assertEqual(escritas(gh), [])

    def test_logo_abaixo_do_teto_faz_o_merge(self):
        resp = cenario()
        caminho = f'{R}/issues/7/comments?per_page=100'
        _paginas_cheias(resp, caminho, self.COMUM, ultima=99)
        resp[('GET', f'{caminho}&page=20')] = [self.COMUM] * 98 + [comentario_hom('Arthur', ARTHUR)]
        _paginas_cheias(resp, f'{R}/issues/7/events?per_page=100', evento(JOHN, label='bug'), ultima=99)
        resp[('PUT', f'{R}/pulls/7/merge')] = {'merged': True}
        gh = FakeGitHub(resp, repo=REPO)
        self.assertIn('Merge feito', acoes.aprovar(gh, 7, 'Arthur', True, ambiente={}))
        self.assertEqual(escritas(gh), [MERGE])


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


class TestAprovarPrDoMarco(unittest.TestCase):
    """#261: no PR do marco (branch `versao-em-teste/...`), o merge exige a homologação dos dois."""

    def _gh(self, comentarios, conta=ARTHUR, ref='versao-em-teste/marco-1'):
        resp = cenario(labels=(), comentarios=comentarios,
                       commits=[commit('Claude'), {**commit('Claude'), 'commit': {
                           **commit('Claude')['commit'], 'message': 'Ouro +30%\n\nFeito-por: John'}}])
        resp[('GET', f'{R}/pulls/7')]['head'].update(ref=ref, repo={'full_name': REPO})
        resp[('GET', f'{R}/pulls/7')]['base'] = {'repo': {'full_name': REPO}}
        resp[('GET', 'user')] = {'login': conta}
        resp[('PUT', f'{R}/pulls/7/merge')] = {'merged': True}
        return FakeGitHub(resp, repo=REPO)

    def test_as_duas_homologacoes_fazem_o_merge(self):
        gh = self._gh([comentario_hom('Arthur', ARTHUR), comentario_hom('John', JOHN, quando='2026-12-01T11:00:00')])
        r = acoes.aprovar(gh, 7, 'Arthur', True, ambiente={})
        self.assertIn('Merge feito', r)
        self.assertEqual(escritas(gh), [MERGE])

    def test_so_a_do_arthur_nao_faz_o_merge(self):
        gh = self._gh([comentario_hom('Arthur', ARTHUR)])
        r = acoes.aprovar(gh, 7, 'Arthur', True, ambiente={})
        self.assertEqual(escritas(gh), [])
        self.assertEqual(r, 'Ainda não dá para fazer o merge: falta a homologação do John na versão atual.')

    def test_so_a_do_john_nao_faz_o_merge(self):
        gh = self._gh([comentario_hom('John', JOHN)])
        r = acoes.aprovar(gh, 7, 'Arthur', True, ambiente={})
        self.assertEqual(escritas(gh), [])
        self.assertIn('falta a homologação do Arthur na versão atual', r)

    def test_john_declarado_pela_conta_do_arthur_nao_conta_como_do_john(self):
        gh = self._gh([comentario_hom('Arthur', ARTHUR), comentario_hom('John', ARTHUR, quando='2026-12-01T11:00:00')])
        r = acoes.aprovar(gh, 7, 'Arthur', True, ambiente={})
        self.assertEqual(escritas(gh), [])
        self.assertIn('falta a homologação do John na versão atual', r)

    def test_conta_fora_da_equipe_nao_homologa_o_marco(self):
        de_fora = comentario_hom('John', 'estranho', quando='2026-12-01T11:00:00')
        gh = self._gh([comentario_hom('Arthur', ARTHUR), de_fora])
        r = acoes.aprovar(gh, 7, 'Arthur', True, ambiente={})
        self.assertEqual(escritas(gh), [])
        self.assertIn('falta a homologação do John na versão atual', r)
        self.assertIn('Ignorei 1 comentário(s) de conta fora da equipe.', r)

    def test_versao_antiga_de_um_dos_dois_nao_faz_o_merge(self):
        gh = self._gh([comentario_hom('Arthur', ARTHUR),
                       comentario_hom('John', JOHN, quando='2026-12-01T11:00:00', sha='velho')])
        r = acoes.aprovar(gh, 7, 'Arthur', True, ambiente={})
        self.assertEqual(escritas(gh), [])
        self.assertIn('falta a homologação do John na versão atual', r)

    def test_pr_comum_segue_a_regra_de_antes(self):
        gh = self._gh([comentario_hom('Arthur', ARTHUR)], ref='marco-1/a14-sem-bandeira-nas-regras')
        r = acoes.aprovar(gh, 7, 'Arthur', True, ambiente={})
        self.assertIn('Merge feito', r)

    def test_nao_homologo_do_john_na_segunda_pagina_dos_comentarios_bloqueia(self):
        comuns = [{'body': 'comentário', 'user': {'login': ARTHUR}}] * 98
        gh = self._gh([comentario_hom('Arthur', ARTHUR), comentario_hom('John', JOHN, quando='2026-12-01T11:00:00')]
                      + comuns)
        gh.respostas[('GET', f'{R}/issues/7/comments?per_page=100&page=2')] = (
            comuns[:49] + [comentario_hom('John', JOHN, 'nao', '2026-12-01T12:00:00')])
        r = acoes.aprovar(gh, 7, 'Arthur', True, ambiente={})
        self.assertEqual(escritas(gh), [])
        self.assertEqual(r, 'Ainda não dá para fazer o merge: o John não homologou a versão atual.')

    def test_mesma_conta_da_equipe_declarando_os_dois_nao_faz_o_merge(self):
        def da_equipe(pessoa, quando):
            return {**comentario_hom(pessoa, 'claude-bot', quando=quando), 'author_association': 'COLLABORATOR'}
        gh = self._gh([da_equipe('Arthur', '2026-12-01T10:00:00'), da_equipe('John', '2026-12-01T11:00:00')])
        r = acoes.aprovar(gh, 7, 'Arthur', True, ambiente={})
        self.assertEqual(escritas(gh), [])
        self.assertEqual(r, 'Ainda não dá para fazer o merge: as homologações do Arthur e do John vieram da mesma '
                            'conta do GitHub; cada um homologa com a sua.')

    def test_conta_do_arthur_e_conta_da_equipe_declarando_john_faz_o_merge(self):
        john_nuvem = {**comentario_hom('John', 'claude-bot', quando='2026-12-01T11:00:00'),
                      'author_association': 'COLLABORATOR'}
        gh = self._gh([comentario_hom('Arthur', ARTHUR), john_nuvem])
        self.assertIn('Merge feito', acoes.aprovar(gh, 7, 'Arthur', True, ambiente={}))

    def test_pr_de_fork_com_a_branch_do_marco_segue_a_regra_comum(self):
        gh = self._gh([comentario_hom('Arthur', ARTHUR)])
        gh.respostas[('GET', f'{R}/pulls/7')]['head']['repo'] = {'full_name': 'estranho/towerdefense'}
        self.assertIn('Merge feito', acoes.aprovar(gh, 7, 'Arthur', True, ambiente={}))

    def test_agente_do_pc_nao_aprova_o_marco(self):
        gh = self._gh([comentario_hom('Arthur', ARTHUR), comentario_hom('John', JOHN, quando='2026-12-01T11:00:00')])
        r = acoes.aprovar(gh, 7, 'Arthur', True, ambiente={'TD_AGENTE': '1'})
        self.assertIn('agente do PC', r)
        self.assertEqual(escritas(gh), [])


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

    def _com_150_commits(self, quando_aprovou):
        """#261: 150 commits em duas páginas; o mais novo (12:00, a cabeça) está na segunda."""
        resp = cenario(comentarios=[comentario_hom('John', JOHN)],
                       eventos=[evento(ARTHUR, quando=quando_aprovou)],
                       commits=[commit(quando='2026-12-01T07:00:00Z')] * 100)
        resp[('GET', f'{R}/pulls/7/commits?per_page=100&page=2')] = (
            [commit(quando='2026-12-01T08:00:00Z')] * 49 + [commit(quando='2026-12-01T12:00:00Z')])
        resp[('GET', f'{R}/commits/abc')] = commit(quando='2026-12-01T12:00:00Z')
        resp[('GET', 'user')] = {'login': JOHN}
        resp[('PUT', f'{R}/pulls/7/merge')] = {'merged': True}
        return FakeGitHub(resp, repo=REPO)

    def test_aprovacao_antes_do_commit_mais_novo_da_pagina_2_nao_vale(self):
        gh = self._com_150_commits('2026-12-01T09:00:00Z')  # depois da página 1, antes do mais novo
        r = acoes.aprovar(gh, 7, 'Arthur', True, ambiente={})
        self.assertEqual(escritas(gh), [])
        self.assertIn('falta', r)

    def test_aprovacao_depois_do_commit_mais_novo_da_pagina_2_vale(self):
        gh = self._com_150_commits('2026-12-01T12:00:01Z')
        acoes.aprovar(gh, 7, 'Arthur', True, ambiente={})
        self.assertIn(f'{R}/pulls/7/commits?per_page=100&page=2', [c for _, c, _ in gh.chamadas])
        self.assertEqual(escritas(gh), [MERGE])

    def _com_300_commits(self, quando_aprovou, comentarios):
        """#261: o PR tem 300 commits, mas o GitHub lista só os 250 primeiros (07:00); a cabeça `abc`
        (12:00) não está na lista."""
        def c(k):
            return {**commit(quando='2026-12-01T07:00:00Z'), 'sha': f'c{k}'}
        caminho = f'{R}/pulls/7/commits?per_page=100'
        resp = cenario(comentarios=comentarios, eventos=[evento(ARTHUR, quando=quando_aprovou)],
                       commits=[c(k) for k in range(100)])
        resp[('GET', f'{caminho}&page=2')] = [c(k) for k in range(100, 200)]
        resp[('GET', f'{caminho}&page=3')] = [c(k) for k in range(200, 250)]
        resp[('GET', f'{R}/commits/abc')] = {**commit(quando='2026-12-01T12:00:00Z'), 'sha': 'abc'}
        resp[('GET', 'user')] = {'login': JOHN}
        resp[('PUT', f'{R}/pulls/7/merge')] = {'merged': True}
        return FakeGitHub(resp, repo=REPO)

    def test_aprovacao_antes_da_cabeca_fora_da_lista_nao_vale(self):
        arthur_nuvem = {**comentario_hom('Arthur', 'claude-bot'), 'author_association': 'COLLABORATOR'}
        gh = self._com_300_commits('2026-12-01T09:00:00Z', [arthur_nuvem])  # depois dos 250, antes da cabeça
        r = acoes.aprovar(gh, 7, 'Arthur', True, ambiente={})
        self.assertEqual(escritas(gh), [])
        self.assertIn('falta', r)

    def test_aprovacao_depois_da_cabeca_fora_da_lista_vale(self):
        arthur_nuvem = {**comentario_hom('Arthur', 'claude-bot'), 'author_association': 'COLLABORATOR'}
        gh = self._com_300_commits('2026-12-01T12:00:01Z', [arthur_nuvem])
        acoes.aprovar(gh, 7, 'Arthur', True, ambiente={})
        self.assertEqual(escritas(gh), [MERGE])

    def test_lista_incompleta_faz_o_pr_ser_do_john(self):
        # commits do Arthur, mas a lista não chega à cabeça: só a homologação do John + a marca não bastam
        gh = self._com_300_commits('2026-12-01T12:00:01Z', [comentario_hom('John', JOHN)])
        r = acoes.aprovar(gh, 7, 'Arthur', True, ambiente={})
        self.assertEqual(escritas(gh), [])
        self.assertIn('falta a homologação do Arthur', r)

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


# ---------------------------------------------------------------- pedidos de resposta
def corpo_pedido(regra='todos', destrava='#12', quem=('Arthur', 'John')):
    itens = '\n'.join(f'- {q}' for q in quem)
    extra = f'\n\n## Destrava\n{destrava}' if destrava else ''
    return (f'## Pergunta\n2D ou 3D?\n\n## Opções\n- A: 2D\n- B: 3D\n\n## Recomendação\nA, mais barato\n\n'
            f'## Quem responde\n{itens}\n\n## Regra\n{regra}{extra}\n')


def pedido_issue(n=50, estado='open', labels=('decisao', 'P0'), **kw):
    return {'number': n, 'title': 'D10: 2D ou 3D?', 'state': estado, 'body': corpo_pedido(**kw),
            'labels': [{'name': l} for l in labels]}


def resp(pessoa, opcao, login, quando='2026-12-02T10:00:00+00:00', comentario=''):
    c = formatar_resposta(Resposta(pessoa, login, opcao, comentario, quando))
    return {'body': c, 'user': {'login': login}}


def registro_comentario(opcao='A', por='Arthur', quando='2026-12-02T12:00:00+00:00'):
    pedido = ler_pedido(pedido_issue())
    return {'body': formatar_registro(pedido, opcao, [], por, quando), 'user': {'login': ARTHUR}}


P = f'{R}/issues/50'
COMS = ('GET', f'{P}/comments?per_page=100')
USER = ('GET', 'user')


def cena(comentarios=(), issue=None, conta=None, extra=None):
    r = {('GET', P): issue or pedido_issue(), COMS: list(comentarios)}
    if conta:
        r[USER] = {'login': conta}
    r.update(extra or {})
    return r


class TestPedir(unittest.TestCase):
    def chamar(self, gh, **kw):
        args = dict(titulo='D10: 2D ou 3D?', pergunta='2D ou 3D?', opcoes={'A': '2D', 'B': '3D'},
                    recomendacao='A, mais barato', quem=['Arthur', 'John'], regra='todos', destrava=[12],
                    prioridade='P0', autor='Arthur')
        args.update(kw)
        return acoes.pedir(gh, **args)

    def gh(self, extra=None):
        r = {('POST', f'{R}/issues'): {'number': 50, 'html_url': 'https://x/50'},
             ('GET', f'{R}/issues/12'): {'number': 12, 'body': 'Como jogador...'}}
        r.update(extra or {})
        return FakeGitHub(r, repo=REPO)

    def test_cria_issue_com_labels_e_corpo_que_o_leitor_entende(self):
        gh = self.gh()
        r = self.chamar(gh)
        self.assertEqual(r['numero'], 50)
        self.assertEqual(r['url'], 'https://x/50')
        post = next(c for c in gh.chamadas if c[0] == 'POST')
        self.assertEqual(post[2]['labels'], ['decisao', 'P0'])
        pedido = ler_pedido({'number': 50, 'title': post[2]['title'], 'body': post[2]['body']})
        self.assertEqual(pedido.opcoes, {'A': '2D', 'B': '3D'})
        self.assertEqual(pedido.quem, ('Arthur', 'John'))
        self.assertEqual(pedido.regra, 'todos')
        self.assertEqual(pedido.destrava, (12,))
        self.assertEqual(pedido.recomendacao, 'A, mais barato')
        self.assertEqual(pedido.codigo, 'D10')

    def test_regra_qualquer_um_e_sem_destrava(self):
        gh = self.gh()
        self.chamar(gh, regra='qualquer um', destrava=[], quem=['John'])
        post = next(c for c in gh.chamadas if c[0] == 'POST')
        pedido = ler_pedido({'number': 50, 'title': 't', 'body': post[2]['body']})
        self.assertEqual(pedido.regra, 'qualquer um')
        self.assertEqual(pedido.destrava, ())
        self.assertEqual([c for c in escritas(gh) if c[0] != 'POST'], [])

    def test_destrava_acrescenta_depende_de_uma_vez(self):
        gh = self.gh()
        r = self.chamar(gh)
        patch = next(c for c in gh.chamadas if c[0] == 'PATCH')
        self.assertEqual(patch[1], f'{R}/issues/12')
        self.assertEqual(patch[2]['body'], 'Como jogador...\n\nDepende de: #50\n')
        self.assertTrue(r['destravadas'] == [12])

    def test_destrava_idempotente(self):
        gh = self.gh({('GET', f'{R}/issues/12'): {'number': 12, 'body': 'X\n\nDepende de: #7, #50\n'}})
        self.chamar(gh)
        self.assertEqual([c for c in gh.chamadas if c[0] == 'PATCH'], [])

    def test_pode_pedir_com_agente(self):
        gh = self.gh()
        with mock.patch.dict(os.environ, {'TD_AGENTE': '1'}):
            r = acoes.pedir(gh, 'T', 'P?', {'A': 'x'}, 'sem recomendação', ['John'], 'todos', [], 'P1', 'Arthur')
        self.assertEqual(r['numero'], 50)

    def test_recusas_sem_escrever(self):
        for kw in ({'prioridade': 'P9'}, {'opcoes': {}}, {'quem': []}, {'quem': ['Maria']},
                   {'regra': 'talvez'}, {'titulo': ' '}, {'pergunta': ''}):
            gh = self.gh()
            with self.assertRaises(acoes.PedidoRecusado, msg=str(kw)):
                self.chamar(gh, **kw)
            self.assertEqual(escritas(gh), [], str(kw))

    def test_falha_no_meio_vira_registro_parcial(self):
        gh = self.gh({('PATCH', f'{R}/issues/12'): GitHubIndisponivel('HTTP 500')})
        with self.assertRaises(RegistroParcial) as c:
            self.chamar(gh)
        self.assertTrue(any('#50' in a for a in c.exception.acoes))

    def test_falha_ao_criar_nao_e_parcial(self):
        gh = self.gh({('POST', f'{R}/issues'): GitHubIndisponivel('HTTP 500')})
        with self.assertRaises(GitHubIndisponivel):
            self.chamar(gh)


class TestResponder(unittest.TestCase):
    def tentar(self, pessoa='John', opcao='A', comentario='', conta=None, ambiente=None, **cena_kw):
        gh = FakeGitHub(cena(conta=conta, **cena_kw), repo=REPO)
        try:
            return gh, acoes.responder(gh, 50, pessoa, opcao, comentario, ambiente=ambiente or {})
        except acoes.PedidoRecusado as e:
            return gh, e

    def recusa(self, texto, **kw):
        gh, r = self.tentar(**kw)
        self.assertIsInstance(r, acoes.PedidoRecusado)
        self.assertIn(texto, str(r))
        self.assertEqual(escritas(gh), [])

    def test_escreve_comentario_de_resposta(self):
        gh, r = self.tentar(opcao='b', comentario='prefiro 3D', conta=JOHN)
        post = escritas(gh)
        self.assertEqual(len(post), 1)
        self.assertEqual(post[0][:2], ('POST', f'{P}/comments'))
        corpo = post[0][2]['body']
        lida = ler_respostas([{'body': corpo, 'user': {'login': JOHN}}])[0]
        self.assertEqual((lida.pessoa, lida.opcao, lida.comentario), ('John', 'B', 'prefiro 3D'))
        self.assertTrue(r)

    def test_conta_desconhecida_vale_a_declarada(self):
        gh, _ = self.tentar(conta='conta-da-nuvem')
        self.assertEqual(len(escritas(gh)), 1)

    def test_sem_conta_vale_a_declarada(self):
        gh, _ = self.tentar(extra={USER: GitHubIndisponivel('sem login')})
        self.assertEqual(len(escritas(gh)), 1)

    def test_pessoa_sem_diferenca_de_caixa(self):
        gh, _ = self.tentar(pessoa='john')
        self.assertEqual(len(escritas(gh)), 1)

    def test_avisa_quando_fica_pronto(self):
        _, r = self.tentar(pessoa='John', comentarios=[resp('Arthur', 'A', ARTHUR)], conta=JOHN)
        self.assertTrue(any('pronto para registrar' in l for l in r))

    def test_avisa_conflito(self):
        _, r = self.tentar(pessoa='John', opcao='B', comentarios=[resp('Arthur', 'A', ARTHUR)])
        self.assertTrue(any('em conflito' in l for l in r))

    def test_recusa_conta_do_arthur_respondendo_como_john(self):
        self.recusa('conta', pessoa='John', conta=ARTHUR)

    def test_recusa_conta_do_john_respondendo_como_arthur(self):
        self.recusa('conta', pessoa='Arthur', conta=JOHN)

    def test_recusa_agente(self):
        self.recusa('agente', ambiente={'TD_AGENTE': '1'})

    def test_recusa_nao_e_pedido(self):
        self.recusa('não é um pedido', issue={'number': 50, 'title': 'x', 'body': 'nada', 'labels': []})

    def test_recusa_issue_inexistente(self):
        self.recusa('Não encontrei', extra={('GET', P): None})

    def test_recusa_pessoa_fora_da_lista(self):
        self.recusa('não está na lista', pessoa='John', issue=pedido_issue(quem=('Arthur',)))

    def test_recusa_letra_inexistente(self):
        self.recusa('não existe', opcao='Z')

    def test_recusa_pedido_fechado(self):
        self.recusa('fechado', issue=pedido_issue(estado='closed'))


class TestRegistrarDecisao(unittest.TestCase):
    PRONTO = [resp('Arthur', 'A', ARTHUR), resp('John', 'A', JOHN)]

    def tentar(self, pessoa='Arthur', ambiente=None, historias=None, **cena_kw):
        extra = {('GET', f'{R}/issues/12'): {'number': 12, 'body': 'Depende de: #50', 'state': 'open'},
                 ('GET', f'{R}/issues/12/comments?per_page=100'): []}
        extra.update(historias or {})
        extra.update(cena_kw.pop('extra', {}))
        gh = FakeGitHub(cena(extra=extra, **cena_kw), repo=REPO)
        try:
            return gh, acoes.registrar_decisao(gh, 50, pessoa, ambiente=ambiente or {})
        except acoes.PedidoRecusado as e:
            return gh, e

    def recusa(self, texto, **kw):
        gh, r = self.tentar(**kw)
        self.assertIsInstance(r, acoes.PedidoRecusado, r)
        self.assertIn(texto, str(r))
        self.assertEqual(escritas(gh), [])
        return str(r)

    def test_registra_fecha_e_comenta_na_historia(self):
        gh, r = self.tentar(comentarios=self.PRONTO, conta=ARTHUR)
        e = escritas(gh)
        self.assertEqual(e[0][:2], ('POST', f'{P}/comments'))
        self.assertIn('<!-- esteira:decisao:v1 -->', e[0][2]['body'])
        self.assertIn('opção A', e[0][2]['body'])
        self.assertEqual(e[1], ('POST', f'{P}/labels', {'labels': ['decidido']}))
        self.assertEqual(e[2], ('PATCH', P, {'state': 'closed', 'state_reason': 'completed'}))
        self.assertEqual(e[3][:2], ('POST', f'{R}/issues/12/comments'))
        self.assertIn('Decisão #50 registrada: A', e[3][2]['body'])
        self.assertEqual(len(e), 4)
        self.assertTrue(r)

    def test_regra_qualquer_um_com_uma_resposta(self):
        gh, _ = self.tentar(pessoa='John', comentarios=[resp('John', 'B', JOHN)],
                            issue=pedido_issue(regra='qualquer um'))
        self.assertIn('opção B', escritas(gh)[0][2]['body'])

    def test_recusa_agente(self):
        self.recusa('agente', comentarios=self.PRONTO, ambiente={'TD_AGENTE': '1'})

    def test_recusa_aguardando(self):
        self.recusa('aguardando', comentarios=[resp('Arthur', 'A', ARTHUR)])

    def test_recusa_conflito(self):
        self.recusa('em conflito', comentarios=[resp('Arthur', 'A', ARTHUR), resp('John', 'B', JOHN)])

    def test_recusa_pessoa_fora_da_lista(self):
        self.recusa('não está na lista', pessoa='John', comentarios=self.PRONTO, issue=pedido_issue(quem=('Arthur',)))

    def test_recusa_conta_de_outra_pessoa(self):
        self.recusa('conta', pessoa='John', comentarios=self.PRONTO, conta=ARTHUR)

    def test_recusa_nao_e_pedido(self):
        self.recusa('não é um pedido', issue={'number': 50, 'title': 'x', 'body': '', 'labels': []})

    def test_segundo_registro_recusa_sem_escrever(self):
        completo = list(self.PRONTO) + [registro_comentario()]
        msg = self.recusa(
            'já registrada por Arthur em 2026-12-02', comentarios=completo,
            issue=pedido_issue(estado='closed', labels=('decisao', 'P0', 'decidido')),
            historias={('GET', f'{R}/issues/12/comments?per_page=100'):
                       [{'body': 'Decisão #50 registrada: A'}]})
        self.assertIn('registrada', msg)

    def test_passo_3_retomavel_nao_repete_comentario(self):
        extra = {('GET', f'{R}/issues/15'): {'number': 15, 'body': 'Depende de: #50', 'state': 'open'},
                 ('GET', f'{R}/issues/15/comments?per_page=100'): [],
                 ('GET', f'{R}/issues/12/comments?per_page=100'): [{'body': 'Decisão #50 registrada: A'}]}
        gh, _ = self.tentar(comentarios=self.PRONTO + [registro_comentario()],
                            issue=pedido_issue(estado='closed', labels=('decisao', 'P0', 'decidido'),
                                               destrava='#12, #15'), historias=extra)
        e = escritas(gh)
        self.assertEqual([c[:2] for c in e], [('POST', f'{R}/issues/15/comments')])

    def test_retoma_registro_ja_comentado_mas_issue_aberta(self):
        gh, _ = self.tentar(comentarios=self.PRONTO + [registro_comentario()])
        e = escritas(gh)
        self.assertNotIn('esteira:decisao', json.dumps([c[2] for c in e]))
        self.assertIn(('POST', f'{P}/labels', {'labels': ['decidido']}), e)
        self.assertIn(('PATCH', P, {'state': 'closed', 'state_reason': 'completed'}), e)
        self.assertIn(('POST', f'{R}/issues/12/comments'), [c[:2] for c in e])

    def test_numero_parecido_nao_conta_como_ja_comentado(self):
        gh, _ = self.tentar(comentarios=self.PRONTO,
                            historias={('GET', f'{R}/issues/12/comments?per_page=100'):
                                       [{'body': 'Decisão #500 registrada: A'}]})
        self.assertIn(('POST', f'{R}/issues/12/comments'), [c[:2] for c in escritas(gh)])

    def test_falha_no_passo_3_vira_registro_parcial(self):
        gh = FakeGitHub(cena(comentarios=self.PRONTO, extra={
            ('GET', f'{R}/issues/12'): {'number': 12, 'body': '', 'state': 'open'},
            ('GET', f'{R}/issues/12/comments?per_page=100'): [],
            ('POST', f'{R}/issues/12/comments'): GitHubIndisponivel('HTTP 500')}), repo=REPO)
        with self.assertRaises(RegistroParcial) as c:
            acoes.registrar_decisao(gh, 50, 'Arthur', ambiente={})
        self.assertGreaterEqual(len(c.exception.acoes), 3)


# ---------- revisão final do Plano 1.3 ----------
ESTRANHO = 'random-stranger'


def de_estranho(c, assoc='NONE'):
    return dict(c, user={'login': ESTRANHO}, author_association=assoc)


def registro_de(opcao, login=ARTHUR, quando='2026-12-02T12:00:00+00:00'):
    return dict(registro_comentario(opcao=opcao, quando=quando), user={'login': login})


class _ComoRegistrar:
    PRONTO = TestRegistrarDecisao.PRONTO
    tentar = TestRegistrarDecisao.tentar
    recusa = TestRegistrarDecisao.recusa


class TestConfiancaR3NasAcoes(_ComoRegistrar, unittest.TestCase):
    def test_registro_forjado_com_pedido_em_conflito_recusa(self):
        # repro.py cenário 2: registro forjado num pedido aberto e em conflito
        coms = [resp('Arthur', 'A', ARTHUR), resp('John', 'B', JOHN), de_estranho(registro_de('B'))]
        msg = self.recusa('em conflito', comentarios=coms, conta=ARTHUR)
        self.assertIn('Ignorei 1 comentário(s) de conta fora da equipe', msg)

    def test_registro_forjado_nao_substitui_o_registro_de_verdade(self):
        coms = list(self.PRONTO) + [de_estranho(registro_de('B'))]
        gh, r = self.tentar(comentarios=coms, conta=ARTHUR)
        e = escritas(gh)
        self.assertEqual(e[0][:2], ('POST', f'{P}/comments'))
        self.assertIn('opção A', e[0][2]['body'])
        self.assertIn(('PATCH', P, {'state': 'closed', 'state_reason': 'completed'}), e)
        self.assertTrue(any('fora da equipe' in l for l in r))

    def test_resposta_forjada_nao_deixa_pronto(self):
        coms = [resp('Arthur', 'A', ARTHUR), de_estranho(resp('John', 'A', JOHN))]
        self.recusa('aguardando', comentarios=coms, conta=ARTHUR)

    def test_homologacao_forjada_nao_entra_no_merge(self):
        # PR do agente com aprovado-arthur depois do commit: antes, a homologação forjada do John bastava
        forjada = de_estranho(comentario_hom('John', ESTRANHO))
        gh = FakeGitHub({**cenario(comentarios=[forjada], eventos=[evento(ARTHUR)],
                                   commits=[commit('Claude')]), MERGE[:2]: {'merged': True}}, repo=REPO)
        r = acoes.aprovar(gh, 7, 'Arthur', True, ambiente={})
        self.assertEqual(escritas(gh), [])
        self.assertIn('Ainda não dá para fazer o merge', r)
        self.assertIn('Ignorei 1 comentário(s) de conta fora da equipe', r)
        # controle: a mesma homologação feita pela conta do John libera
        gh = FakeGitHub({**cenario(comentarios=[comentario_hom('John', JOHN)], eventos=[evento(ARTHUR)],
                                   commits=[commit('Claude')]), MERGE[:2]: {'merged': True}}, repo=REPO)
        self.assertIn('Merge feito', acoes.aprovar(gh, 7, 'Arthur', True, ambiente={}))


class TestReaberto(_ComoRegistrar, unittest.TestCase):
    """I2: pedido reaberto com registro antigo só é retomado se a decisão atual for a mesma."""
    REABERTO = dict(issue=pedido_issue(labels=('decisao', 'P0', 'decidido')))
    AVISADA = {('GET', f'{R}/issues/12/comments?per_page=100'): [{'body': 'Decisão #50 registrada: A: 2D'}]}

    def test_reaberto_em_conflito_recusa(self):
        # repro.py cenário 3
        coms = [registro_de('A'), resp('Arthur', 'A', ARTHUR, quando='2026-12-04T10:00:00+00:00'),
                resp('John', 'B', JOHN, quando='2026-12-04T11:00:00+00:00')]
        self.recusa('em conflito', pessoa='John', comentarios=coms, conta=JOHN, historias=self.AVISADA,
                    **self.REABERTO)

    def test_reaberto_aguardando_recusa(self):
        self.recusa('aguardando', comentarios=[registro_de('A'), resp('Arthur', 'B', ARTHUR)],
                    issue=pedido_issue(labels=('decisao', 'P0', 'decidido')), historias=self.AVISADA)

    def test_reaberto_com_outra_opcao_registra_de_novo(self):
        coms = [registro_de('A', quando='2026-12-02T12:00:00+00:00'),
                resp('Arthur', 'B', ARTHUR, quando='2026-12-04T10:00:00+00:00'),
                resp('John', 'B', JOHN, quando='2026-12-04T11:00:00+00:00')]
        gh, r = self.tentar(comentarios=coms, conta=ARTHUR, historias=self.AVISADA, **self.REABERTO)
        e = escritas(gh)
        self.assertEqual(e[0][:2], ('POST', f'{P}/comments'))
        self.assertIn('esteira:decisao', e[0][2]['body'])
        self.assertIn('opção B', e[0][2]['body'])
        self.assertIn(('PATCH', P, {'state': 'closed', 'state_reason': 'completed'}), e)
        self.assertNotIn(('POST', f'{P}/labels', {'labels': ['decidido']}), e)
        avisos = [c for c in e if c[1] == f'{R}/issues/12/comments']
        self.assertEqual(len(avisos), 1)
        self.assertIn('Decisão #50 registrada: B', avisos[0][2]['body'])

    def test_reaberto_com_a_mesma_opcao_retoma_sem_novo_registro(self):
        coms = [registro_de('A'), resp('Arthur', 'A', ARTHUR), resp('John', 'A', JOHN)]
        gh, _ = self.tentar(comentarios=coms, conta=ARTHUR, historias=self.AVISADA, **self.REABERTO)
        e = escritas(gh)
        self.assertEqual(e, [('PATCH', P, {'state': 'closed', 'state_reason': 'completed'})])


class TestIdentidadeNaNuvem(unittest.TestCase):
    tentar = TestResponder.tentar

    """I3: conta não confirmada ainda grava (spec), mas avisa."""
    AVISO = 'Não consegui confirmar a sua conta do GitHub; vale o nome declarado: John. Confirme se é você.'

    def test_get_user_falha_avisa(self):
        # repro.py cenário 4
        gh, r = self.tentar(pessoa='John', extra={USER: GitHubIndisponivel('HTTP 403 Resource not accessible')})
        self.assertEqual(len(escritas(gh)), 1)
        self.assertIn(self.AVISO, r)

    def test_conta_desconhecida_avisa(self):
        gh, r = self.tentar(pessoa='John', conta='conta-da-nuvem')
        self.assertEqual(len(escritas(gh)), 1)
        self.assertIn(self.AVISO, r)

    def test_conta_conhecida_nao_avisa(self):
        _, r = self.tentar(pessoa='John', conta=JOHN)
        self.assertFalse(any('Não consegui confirmar' in l for l in r))


class TestPedirConfereMarcas(unittest.TestCase):
    chamar = TestPedir.chamar
    gh = TestPedir.gh

    AVISO = 'O GitHub não aplicou as marcas (decisao/prioridade): confira se a conta tem acesso de escrita'

    def test_sem_marcas_na_resposta_avisa(self):
        for labels in ([], [{'name': 'decisao'}], [{'name': 'P0'}]):
            gh = self.gh({('POST', f'{R}/issues'): {'number': 50, 'html_url': 'u', 'labels': labels}})
            r = self.chamar(gh)
            self.assertTrue(any(self.AVISO in a for a in r['acoes']), labels)

    def test_com_marcas_nao_avisa(self):
        gh = self.gh({('POST', f'{R}/issues'): {'number': 50, 'html_url': 'u',
                                                'labels': [{'name': 'decisao'}, {'name': 'P0'}]}})
        r = self.chamar(gh)
        self.assertFalse(any('não aplicou' in a for a in r['acoes']))


if __name__ == '__main__':
    unittest.main()
