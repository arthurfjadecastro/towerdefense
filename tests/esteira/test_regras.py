import unittest
from dataclasses import replace

from esteira.regras import (Homologacao, issues_citadas, label_valido, origem_do_pr,
                            pode_fazer_merge, suite_verde, ultimas_por_pessoa, ultimo_commit_em)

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
        # #261: a autorização deixa de ser restrita; o John também pode pôr
        self.assertTrue(label_valido('pronto-para-agente', 'Johnmaycon15'))
        self.assertTrue(label_valido('ideia', 'Johnmaycon15'))

    def test_restritas_sao_so_aprovado_arthur_e_refazer(self):
        from esteira.regras import LABELS_RESTRITOS
        self.assertEqual(LABELS_RESTRITOS, frozenset({'aprovado-arthur', 'refazer'}))
        self.assertTrue(label_valido('pronto-para-agente', ARTHUR))
        self.assertFalse(label_valido('refazer', JOHN))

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


REPO_DA_BASE = 'arthurfjadecastro/towerdefense'


def pr_de(ref, repo_de_origem=REPO_DA_BASE, repo_da_base=REPO_DA_BASE):
    """Um PR com a branch de origem `ref`, vinda de `repo_de_origem`, para `repo_da_base`."""
    return {'head': {'ref': ref, 'repo': {'full_name': repo_de_origem}},
            'base': {'repo': {'full_name': repo_da_base}}}


class TestPrDoMarco(unittest.TestCase):
    """#261: o PR do marco é reconhecido pela branch de origem (`versao-em-teste/...`) do próprio repositório."""

    def test_prefixo(self):
        from esteira.regras import PREFIXO_DA_VERSAO_EM_TESTE
        self.assertEqual(PREFIXO_DA_VERSAO_EM_TESTE, 'versao-em-teste/')

    def test_branch_do_marco(self):
        from esteira.regras import e_pr_do_marco
        self.assertTrue(e_pr_do_marco(pr_de('versao-em-teste/marco-1')))
        self.assertTrue(e_pr_do_marco(pr_de('versao-em-teste/marco-2')))

    def test_outra_branch(self):
        from esteira.regras import e_pr_do_marco
        for ref in ('marco-1/a14-sem-bandeira-nas-regras', 'processo/marco-em-modo-livre',
                    'main', 'x/versao-em-teste/marco-1'):
            self.assertFalse(e_pr_do_marco(pr_de(ref)), ref)

    def test_sem_a_barra_nao_e(self):
        from esteira.regras import e_pr_do_marco
        self.assertFalse(e_pr_do_marco(pr_de('versao-em-teste')))
        self.assertFalse(e_pr_do_marco(pr_de('versao-em-teste-marco-1')))

    def test_campo_faltando(self):
        from esteira.regras import e_pr_do_marco
        for pr in ({}, {'head': None}, {'head': {}}, {'head': {'ref': None}}, None):
            self.assertFalse(e_pr_do_marco(pr), pr)

    def test_pr_de_fork_nao_e_o_do_marco(self):
        from esteira.regras import e_pr_do_marco
        self.assertFalse(e_pr_do_marco(pr_de('versao-em-teste/marco-1', repo_de_origem='estranho/towerdefense')))

    def test_sem_os_repositorios_nao_e_o_do_marco(self):
        from esteira.regras import e_pr_do_marco
        so_a_branch = {'head': {'ref': 'versao-em-teste/marco-1'}}
        sem_base = {'head': {'ref': 'versao-em-teste/marco-1', 'repo': {'full_name': REPO_DA_BASE}}}
        sem_origem = {'head': {'ref': 'versao-em-teste/marco-1', 'repo': None}, 'base': {'repo': {'full_name': REPO_DA_BASE}}}
        vazios = pr_de('versao-em-teste/marco-1', repo_de_origem='', repo_da_base='')
        for pr in (so_a_branch, sem_base, sem_origem, vazios):
            self.assertFalse(e_pr_do_marco(pr), pr)


class TestOrigemComListaIncompleta(unittest.TestCase):
    """#261: o GitHub lista só os 250 primeiros commits; se o último lido não é a cabeça do PR, a lista
    está incompleta e a origem é a mais exigente ('john')."""

    @staticmethod
    def commits(n, nome='ravin'):
        return [{'sha': f'c{k}', 'commit': {'author': {'name': nome}, 'message': 'x'}} for k in range(n)]

    def test_lista_incompleta_e_do_john(self):
        self.assertEqual(origem_do_pr(self.commits(250), autor_pr=ARTHUR, head_sha='c299'), 'john')
        self.assertEqual(origem_do_pr(self.commits(250, 'Agente PC'), head_sha='c299'), 'john')

    def test_lista_completa_segue_a_regra_de_sempre(self):
        self.assertEqual(origem_do_pr(self.commits(250), autor_pr=ARTHUR, head_sha='c249'), 'arthur')
        self.assertEqual(origem_do_pr(self.commits(3, 'Agente PC'), head_sha='c2'), 'agente')

    def test_sem_a_cabeca_nada_muda(self):
        self.assertEqual(origem_do_pr(self.commits(250)), 'arthur')
        self.assertEqual(origem_do_pr(self.commits(250), head_sha=None), 'arthur')


A_OK = Homologacao('Arthur', ARTHUR, 'homologo', {}, '', '2026-12-11T10:00:00Z')
J_OK = Homologacao('John', JOHN, 'homologo', {}, '', '2026-12-11T11:00:00Z')


def pode_marco(origem, homologacoes, aprovado_por=None, verde=True, head_sha='v1'):
    """Merge do PR do marco; homologações sem versão ganham a versão atual (`v1`)."""
    return pode_fazer_merge(origem, [h if h.sha else replace(h, sha='v1') for h in homologacoes],
                            aprovado_por, verde, head_sha=head_sha, pr_do_marco=True)


class TestMergeDoPrDoMarco(unittest.TestCase):
    """#261: o merge do PR do marco exige a homologação positiva do Arthur e a do John na versão atual."""

    def test_so_a_do_arthur_falta_a_do_john(self):
        for origem in ('john', 'arthur', 'agente'):
            self.assertEqual(pode_marco(origem, [A_OK], ARTHUR),
                             (False, 'falta a homologação do John na versão atual'), origem)

    def test_so_a_do_john_falta_a_do_arthur(self):
        for origem in ('john', 'arthur', 'agente'):
            self.assertEqual(pode_marco(origem, [J_OK], ARTHUR),
                             (False, 'falta a homologação do Arthur na versão atual'), origem)

    def test_sem_nenhuma_faltam_as_duas(self):
        self.assertEqual(pode_marco('john', [], ARTHUR),
                         (False, 'faltam as homologações do Arthur e do John na versão atual'))

    def test_as_duas_positivas_na_versao_atual_pode(self):
        for origem in ('john', 'arthur', 'agente'):
            ok, motivo = pode_marco(origem, [A_OK, J_OK])
            self.assertTrue(ok, origem)
            self.assertEqual(motivo, 'homologado pelo Arthur e pelo John')

    def test_ressalvas_conta_como_positiva(self):
        self.assertTrue(pode_marco('john', [replace(A_OK, veredito='ressalvas'), J_OK])[0])
        self.assertTrue(pode_marco('john', [A_OK, replace(J_OK, veredito='ressalvas')])[0])

    def test_uma_de_versao_antiga_recusa(self):
        self.assertEqual(pode_marco('john', [A_OK, replace(J_OK, sha='v0')]),
                         (False, 'falta a homologação do John na versão atual'))
        self.assertEqual(pode_marco('john', [replace(A_OK, sha='v0'), J_OK]),
                         (False, 'falta a homologação do Arthur na versão atual'))

    def test_as_duas_de_versao_antiga_recusa(self):
        ok, motivo = pode_marco('john', [replace(A_OK, sha='v0'), replace(J_OK, sha='v0')])
        self.assertFalse(ok)
        self.assertIn('versão', motivo)

    def test_nao_homologo_de_qualquer_um_recusa_e_diz_de_quem_e(self):
        j_nao = replace(J_OK, veredito='nao')
        a_nao = replace(A_OK, veredito='nao')
        # o "não" é o mais recente
        self.assertEqual(pode_marco('john', [A_OK, j_nao], ARTHUR), (False, 'o John não homologou a versão atual'))
        # o "não" veio antes da homologação do outro: continua bloqueando
        self.assertEqual(pode_marco('john', [replace(a_nao, quando='2026-12-11T09:00:00Z'), J_OK], ARTHUR),
                         (False, 'o Arthur não homologou a versão atual'))
        self.assertEqual(pode_marco('john', [replace(j_nao, quando='2026-12-11T09:00:00Z'), A_OK], ARTHUR),
                         (False, 'o John não homologou a versão atual'))
        # um "não" só, sem a do outro: diz o "não" e não só que falta
        self.assertEqual(pode_marco('john', [a_nao], ARTHUR), (False, 'o Arthur não homologou a versão atual'))
        self.assertEqual(pode_marco('john', [a_nao, j_nao], ARTHUR),
                         (False, 'o Arthur e o John não homologaram a versão atual'))

    def test_nao_seguido_de_homologo_da_mesma_pessoa_libera(self):
        a_nao = replace(A_OK, veredito='nao', quando='2026-12-11T08:00:00Z')
        self.assertTrue(pode_marco('john', [a_nao, A_OK, J_OK])[0])

    def test_suite_vermelha_recusa(self):
        self.assertEqual(pode_marco('john', [A_OK, J_OK], ARTHUR, verde=False),
                         (False, 'a suíte de testes ainda não está verde'))

    def test_arthur_sem_conta_confirmada_precisa_da_aprovacao_dele(self):
        a_nuvem = replace(A_OK, autor_login='claude-proxy')
        # a homologação do Arthur existe: o motivo diz o que falta de verdade
        self.assertEqual(pode_marco('john', [a_nuvem, J_OK]),
                         (False, 'a homologação do Arthur não veio da conta dele; falta a aprovação do Arthur '
                                 'nesta versão'))
        self.assertTrue(pode_marco('john', [a_nuvem, J_OK], ARTHUR)[0])

    def test_as_duas_da_mesma_conta_recusa(self):
        mesma = 'as homologações do Arthur e do John vieram da mesma conta do GitHub; cada um homologa com a sua'
        a = replace(A_OK, autor_login='claude-bot')
        j = replace(J_OK, autor_login='claude-bot')
        self.assertEqual(pode_marco('john', [a, j], ARTHUR), (False, mesma))
        self.assertEqual(pode_marco('arthur', [a, j], ARTHUR), (False, mesma))

    def test_contas_diferentes_pode(self):
        self.assertTrue(pode_marco('john', [A_OK, J_OK])[0])  # as contas conhecidas de cada um
        self.assertTrue(pode_marco('john', [A_OK, replace(J_OK, autor_login='claude-bot')])[0])

    def test_mesma_conta_no_pr_comum_nao_muda(self):
        a = replace(A_OK, autor_login='claude-bot')
        j = replace(J_OK, autor_login='claude-bot')
        self.assertEqual(pode('agente', [a, j], ARTHUR, True), (True, 'homologado e aprovado'))

    def test_pr_comum_nao_muda(self):
        # sem o parâmetro, a regra é a de antes: no PR comum do John basta a do Arthur
        self.assertEqual(pode('john', [A_OK], None, True), (True, 'homologado pelo Arthur'))
        self.assertEqual(pode_fazer_merge('john', [replace(A_OK, sha='v1')], None, True, head_sha='v1',
                                          pr_do_marco=False), (True, 'homologado pelo Arthur'))
        self.assertFalse(pode('john', [J_OK], ARTHUR, True)[0])




def _issue(n, labels=(), state='open', assignees=(), autor='arthurfjadecastro'):
    return {'number': n, 'state': state, 'user': {'login': autor},
            'labels': [{'name': x} for x in labels],
            'assignees': [{'login': a} for a in assignees]}


class TestCamadas(unittest.TestCase):
    def test_labels_novos_validos_e_nao_restritos(self):
        from esteira.regras import LABELS_NIVEL, LABELS_PRIORIDADE, LABELS_TAMANHO, LABELS_TIPO
        self.assertEqual(LABELS_NIVEL, frozenset({'epico', 'historia', 'tarefa'}))
        self.assertEqual(LABELS_PRIORIDADE, frozenset({'P0', 'P1', 'P2', 'P3'}))
        self.assertEqual(LABELS_TAMANHO, frozenset({'tam-P', 'tam-M', 'tam-G'}))
        self.assertIn('processo', LABELS_TIPO)
        for l in ('epico', 'historia', 'tarefa', 'P0', 'P3', 'tam-P', 'tam-G', 'processo'):
            self.assertTrue(label_valido(l, JOHN), l)
        self.assertFalse(label_valido('aprovado-arthur', JOHN))

    def test_nivel_prioridade_tamanho(self):
        from esteira.regras import nivel_de, prioridade_de, tamanho_de
        i = _issue(1, ['historia', 'P1', 'tam-M', 'bug'])
        self.assertEqual((nivel_de(i), prioridade_de(i), tamanho_de(i)), ('historia', 'P1', 'tam-M'))
        v = _issue(2, ['ideia'])
        self.assertEqual((nivel_de(v), prioridade_de(v), tamanho_de(v)), (None, None, None))
        d = _issue(3, ['epico', 'tarefa', 'P0', 'P1', 'tam-P', 'tam-G'])
        self.assertEqual((nivel_de(d), prioridade_de(d), tamanho_de(d)), (None, None, None))

    def test_chave_prioridade(self):
        from esteira.regras import chave_prioridade
        itens = [_issue(5, ['P3']), _issue(4), _issue(3, ['P1']), _issue(2, ['P0']), _issue(1, ['P1'])]
        self.assertEqual([i['number'] for i in sorted(itens, key=chave_prioridade)], [2, 1, 3, 5, 4])
        self.assertEqual(chave_prioridade(_issue(7, ['P0'])), (0, 7))
        self.assertEqual(chave_prioridade(_issue(7)), (4, 7))

    def test_refinada(self):
        from esteira.regras import refinada
        self.assertTrue(refinada(_issue(1, ['refinando'])))
        self.assertTrue(refinada(_issue(1, ['em-andamento'])))
        self.assertTrue(refinada(_issue(1, [])))
        self.assertFalse(refinada(_issue(1, ['entrada'])))
        self.assertFalse(refinada(_issue(1, ['futuro'])))
        self.assertFalse(refinada(_issue(1, ['refinando'], state='closed')))

    def _textos(self, issues, pais):
        from esteira.regras import problemas_estruturais
        return [(p.numero, p.texto, p.leve) for p in problemas_estruturais(issues, pais)]

    def test_estruturais_dois_niveis(self):
        r = self._textos([_issue(1, ['refinando', 'epico', 'historia', 'P1'])], {})
        self.assertEqual([(n, l) for n, _, l in r], [(1, False)])
        self.assertIn('mais de um nível', r[0][1])

    def test_estruturais_duas_prioridades_e_faltas(self):
        r = self._textos([_issue(1, ['refinando', 'epico', 'P1', 'P2']),
                          _issue(2, ['refinando', 'epico']),
                          _issue(3, ['refinando', 'P1'])], {})
        textos = {n: t for n, t, _ in r}
        self.assertIn('mais de uma prioridade', textos[1])
        self.assertIn('sem prioridade', textos[2])
        self.assertIn('sem nível', textos[3])

    def test_estruturais_historia_sem_tamanho_e_sem_epico_leve(self):
        r = self._textos([_issue(1, ['refinando', 'historia', 'P1'])], {1: None})
        por = {(n, l) for n, _, l in r}
        self.assertEqual(por, {(1, False), (1, True)})
        self.assertTrue(any('tamanho' in t and not l for _, t, l in r))
        self.assertTrue(any('épico' in t and l for _, t, l in r))
        ok = self._textos([_issue(1, ['refinando', 'historia', 'P1', 'tam-M'])], {1: 9})
        self.assertEqual(ok, [])

    def test_estruturais_tarefa_sem_pai(self):
        r = self._textos([_issue(1, ['refinando', 'tarefa', 'P2'])], {})
        self.assertEqual([(n, l) for n, _, l in r], [(1, False)])
        self.assertIn('história', r[0][1])
        self.assertEqual(self._textos([_issue(1, ['refinando', 'tarefa', 'P2'])], {1: 5}), [])

    def test_estruturais_p0_sem_responsavel_so_refinada(self):
        r = self._textos([_issue(1, ['refinando', 'epico', 'P0'])], {})
        self.assertEqual([(n, l) for n, _, l in r], [(1, False)])
        self.assertIn('responsável', r[0][1])
        self.assertEqual(self._textos([_issue(1, ['refinando', 'epico', 'P0'], assignees=[ARTHUR])], {}), [])
        self.assertEqual(self._textos([_issue(1, ['entrada', 'P0'])], {}), [])
        self.assertEqual(self._textos([_issue(1, ['P0'], state='closed')], {}), [])

    def test_r5_hipotese_e_decisao_fora_da_hierarquia(self):
        self.assertEqual(self._textos([_issue(1, ['refinando', 'hipotese']),
                                       _issue(2, ['decisao'])], {}), [])
        r = self._textos([_issue(3, ['decisao', 'P0'])], {})
        self.assertEqual(len(r), 1)
        self.assertIn('responsável', r[0][1])
        r = self._textos([_issue(4, ['hipotese', 'P0'])], {})
        self.assertIn('responsável', r[0][1])

    def test_validar_refino(self):
        from esteira.regras import validar_refino as v
        self.assertIsNone(v('tarefa', 'P1', None, 'historia', True))
        self.assertIsNone(v('historia', 'P1', 'tam-M', 'epico', True))
        self.assertIsNone(v('historia', 'P1', 'tam-M', None, False))  # épico é recomendado, não obrigatório
        self.assertIsNone(v('epico', 'P1', None, None, False))
        self.assertIn('pai', v('tarefa', 'P1', None, None, False))
        self.assertIn('história', v('tarefa', 'P1', None, 'epico', True))
        self.assertIn('épico', v('historia', 'P1', 'tam-M', 'tarefa', True))
        self.assertIn('épico', v('epico', 'P1', None, 'epico', True))
        self.assertIn('ainda não tem nível', v('tarefa', 'P1', None, None, True))
        self.assertIn('tamanho', v('tarefa', 'P1', 'tam-P', 'historia', True))
        self.assertIn('tamanho', v('epico', 'P1', 'tam-P', None, False))
        self.assertIn('tamanho', v('historia', 'P1', None, 'epico', True))

    def test_estruturais_mais_de_um_tamanho(self):
        r = self._textos([_issue(1, ['refinando', 'historia', 'P1', 'tam-P', 'tam-G'])], {1: 9})
        self.assertEqual(len(r), 1)
        self.assertFalse(r[0][2])
        self.assertIn('mais de um tamanho', r[0][1])


class TestIssuesCitadas(unittest.TestCase):
    def test_variantes(self):
        self.assertEqual(issues_citadas('Closes #7, #8'), [7, 8])
        self.assertEqual(issues_citadas('Closes #7, Closes #8\nfixed #9'), [7, 8, 9])
        self.assertEqual(issues_citadas('RESOLVES #3 e resolved #4, Fix #5'), [3, 4, 5])
        self.assertEqual(issues_citadas('closes #7\nCloses #7'), [7])
        self.assertEqual(issues_citadas('Closed #2, #3 e #4'), [2, 3])

    def test_sem_palavra_ou_vazio(self):
        self.assertEqual(issues_citadas('veja #5'), [])
        self.assertEqual(issues_citadas(''), [])
        self.assertEqual(issues_citadas(None), [])
        self.assertEqual(issues_citadas('disclosed #5'), [])


class UltimasPorPessoaTest(unittest.TestCase):
    def test_vale_a_mais_recente_de_cada_pessoa_por_quando(self):
        velha = Homologacao('Arthur', ARTHUR, 'nao', {}, '', '2026-12-01T10:00:00Z')
        nova = Homologacao('Arthur', ARTHUR, 'homologo', {}, '', '2026-12-01T11:00:00Z')
        john = Homologacao('John', JOHN, 'ressalvas', {}, '', '2026-12-01T09:00:00Z')
        # a lista vem fora de ordem: o desempate é pelo campo `quando`, não pela posição
        r = ultimas_por_pessoa([nova, velha, john])
        self.assertEqual(r, {'Arthur': nova, 'John': john})

    def test_empate_vale_a_ultima_da_lista_e_vazio_da_vazio(self):
        a1 = Homologacao('Arthur', ARTHUR, 'nao', {}, '', '')
        a2 = Homologacao('Arthur', ARTHUR, 'homologo', {}, '', '')
        self.assertEqual(ultimas_por_pessoa([a1, a2]), {'Arthur': a2})
        self.assertEqual(ultimas_por_pessoa([]), {})


class TestNomeDoMarco(unittest.TestCase):
    def test_a_etiqueta_vira_o_nome_para_a_pessoa(self):
        from esteira.regras import LABELS_MARCO, nome_do_marco
        self.assertEqual(nome_do_marco('marco-1'), 'Marco 1')
        self.assertEqual(nome_do_marco('marco-3'), 'Marco 3')
        self.assertEqual(sorted(nome_do_marco(e) for e in LABELS_MARCO), ['Marco 1', 'Marco 2', 'Marco 3'])


class TestHistoriaEntregue(unittest.TestCase):
    """#304: a mesma conta para o quadro de andamento e para a linha `ANDAMENTO` do painel."""

    def _h(self, *etiquetas, state='open'):
        return {'state': state, 'labels': [{'name': e} for e in etiquetas]}

    def test_entregue_e_fechada_ou_a_partir_dos_testes_automaticos(self):
        from esteira.regras import historia_entregue
        for etapa in ('testes-automaticos', 'homologacao', 'homologado', 'aprovado-arthur'):
            self.assertTrue(historia_entregue(self._h('historia', etapa)), etapa)
        self.assertTrue(historia_entregue(self._h('historia', 'refinando', state='closed')))
        for etapa in ('entrada', 'refinando', 'pronto-para-agente', 'em-andamento', 'refazer', 'futuro'):
            self.assertFalse(historia_entregue(self._h('historia', etapa)), etapa)
        self.assertFalse(historia_entregue(self._h('historia')))

    def test_homologada_e_fechada_homologado_ou_aprovado(self):
        from esteira.regras import historia_homologada
        for etapa in ('homologado', 'aprovado-arthur'):
            self.assertTrue(historia_homologada(self._h('historia', etapa)), etapa)
        self.assertTrue(historia_homologada(self._h('historia', state='closed')))
        for etapa in ('testes-automaticos', 'homologacao', 'em-andamento', 'refinando'):
            self.assertFalse(historia_homologada(self._h('historia', etapa)), etapa)


if __name__ == '__main__':
    unittest.main()
