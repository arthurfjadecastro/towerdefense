import unittest

from tests.esteira.fake_github import FakeGitHub
from tools.esteira.github import GitHubIndisponivel
from tools.esteira.homologacao import (
    MARCADOR, criterios_da_issue, formatar_comentario, ler_homologacoes,
    RegistroParcial, questionario, registrar)
from tools.esteira.regras import Homologacao

REPO = 'arthurfjadecastro/towerdefense'
R = f'repos/{REPO}'
ARTHUR = 'arthurfjadecastro'
JOHN = 'Johnmaycon15'

CORPO = """Texto qualquer

## Critérios de aceite
- [ ] A torre atira
- [x] O inimigo morre

## Outra seção
- [ ] não conta
"""


def hom(pessoa='Arthur', veredito='homologo', login='arthurfjadecastro', comentario='ok'):
    return Homologacao(pessoa, login, veredito, {'A torre atira': 'ok'}, comentario,
                       '2026-12-01T10:00:00Z')


def gh_pr(extra=None, sha='abc123', ref=None):
    """GitHub falso com o PR #7 existente (registrar lê a versão testada do PR).

    `ref`: a branch de origem do PR (`head.ref`), vinda deste repositório; sem ela, o campo não vem."""
    dados = {'number': 7, 'head': {'sha': sha}}
    if ref is not None:
        dados = {'number': 7, 'head': {'sha': sha, 'ref': ref, 'repo': {'full_name': REPO}},
                 'base': {'repo': {'full_name': REPO}}}
    r = {('GET', f'{R}/pulls/7'): dados}
    r.update(extra or {})
    return FakeGitHub(r)


def escritas(gh):
    return [c for c in gh.chamadas if c[0] != 'GET']


class TestHomologacao(unittest.TestCase):
    def test_criterios_da_issue(self):
        self.assertEqual(criterios_da_issue(CORPO), ['A torre atira', 'O inimigo morre'])

    def test_sem_criterios_recusa(self):
        for corpo in ('sem nada', '## Critérios de aceite\n\n## Outra\n'):
            with self.assertRaises(ValueError) as e:
                criterios_da_issue(corpo)
            self.assertEqual(str(e.exception), 'A issue não tem critérios de aceite')

    def test_questionario_tem_criterios_mais_quatro_perguntas(self):
        q = questionario(CORPO)
        self.assertEqual(len(q), 2 + 4)
        self.assertEqual(q[:2], ['A torre atira', 'O inimigo morre'])

    def test_ida_e_volta(self):
        h = hom(login='arthurfjadecastro', comentario='tem --> e | barra\nlinha')
        c = formatar_comentario(h)
        self.assertIn(MARCADOR, c)
        lidas = ler_homologacoes([
            {'user': {'login': 'Johnmaycon15'}, 'body': c},
            {'user': {'login': 'x'}, 'body': 'comentário comum'}])
        self.assertEqual(len(lidas), 1)
        self.assertEqual(lidas[0].autor_login, 'Johnmaycon15')
        self.assertEqual(lidas[0].comentario, h.comentario)
        self.assertEqual(lidas[0].criterios, h.criterios)

    def test_json_nao_fecha_o_comentario_html(self):
        h = Homologacao('Arthur', 'arthurfjadecastro', 'homologo',
                        {'critério --> <b>x</b>': 'ok --> fim'}, 'texto --> <!-- solto', 'q')
        c = formatar_comentario(h)
        linha = [l for l in c.splitlines() if l.startswith('<!--json:')][0]
        self.assertEqual(linha.count('-->'), 1)
        self.assertTrue(linha.endswith('-->'))
        self.assertNotIn('<!--', linha[len('<!--json:'):])
        lida = ler_homologacoes([{'user': {'login': 'a'}, 'body': c, 'author_association': 'COLLABORATOR'}])[0]
        self.assertEqual(lida.comentario, h.comentario)
        self.assertEqual(lida.criterios, h.criterios)

    def test_remover_label_ausente_nao_quebra(self):
        base = 'repos/arthurfjadecastro/towerdefense/issues/7'
        gh = gh_pr({('DELETE', base + '/labels/homologacao'):
                    GitHubIndisponivel('gh: Label does not exist (HTTP 404)')})
        acoes = registrar(gh, 7, hom(veredito='nao'), 'arthur')
        self.assertTrue(acoes)

    def test_outro_erro_ao_remover_label_continua_falhando(self):
        base = 'repos/arthurfjadecastro/towerdefense/issues/7'
        gh = gh_pr({('DELETE', base + '/labels/homologacao'):
                    GitHubIndisponivel('sem rede')})
        with self.assertRaises(RegistroParcial) as e:
            registrar(gh, 7, hom(veredito='nao'), 'arthur')
        self.assertIsInstance(e.exception.erro, GitHubIndisponivel)

    def test_veredito_nao_aplica_refazer(self):
        gh = gh_pr()
        acoes = registrar(gh, 7, hom(veredito='nao'), 'arthur')
        base = 'repos/arthurfjadecastro/towerdefense/issues/7'
        metodos = [(m, c) for m, c, _ in gh.chamadas]
        self.assertIn(('POST', base + '/comments'), metodos)
        self.assertIn(('POST', base + '/labels'), metodos)
        self.assertIn(('DELETE', base + '/labels/homologacao'), metodos)
        corpo = [d for m, c, d in gh.chamadas if c == base + '/labels'][0]
        self.assertEqual(corpo, {'labels': ['refazer']})
        self.assertTrue(acoes)

    def test_homologo_aplica_homologado(self):
        gh = gh_pr()
        registrar(gh, 7, hom(), 'arthur')
        dados = [d for m, c, d in gh.chamadas if c.endswith('/labels')]
        self.assertEqual(dados, [{'labels': ['homologado']}])

    def test_john_nao_homologa_pr_do_john(self):
        gh = gh_pr()
        registrar(gh, 7, hom(pessoa='John', login='Johnmaycon15'), 'john')
        self.assertFalse([c for m, c, d in gh.chamadas if c.endswith('/labels')])

    def test_john_homologa_pr_do_agente(self):
        gh = gh_pr()
        registrar(gh, 7, hom(pessoa='John', login='Johnmaycon15'), 'agente')
        dados = [d for m, c, d in gh.chamadas if c.endswith('/labels')]
        self.assertEqual(dados, [{'labels': ['homologado']}])

    def test_arthur_homologa_pr_do_john(self):
        gh = gh_pr()
        registrar(gh, 7, hom(), 'john')
        dados = [d for m, c, d in gh.chamadas if c.endswith('/labels')]
        self.assertEqual(dados, [{'labels': ['homologado']}])

    def test_ressalvas_cria_issue(self):
        gh = gh_pr()
        registrar(gh, 7, hom(veredito='ressalvas', comentario='o som falha'), 'arthur')
        criadas = [d for m, c, d in gh.chamadas
                   if (m, c) == ('POST', 'repos/arthurfjadecastro/towerdefense/issues')]
        self.assertEqual(len(criadas), 1)
        self.assertEqual(criadas[0]['labels'], ['entrada', 'mudanca'])
        self.assertIn('o som falha', criadas[0]['body'])


class TestVersaoEIdentidade(unittest.TestCase):
    """Achados 1, 2 e 3 da revisão final."""

    def test_nao_tira_aprovacao_e_homologado(self):
        base = f'{R}/issues/7'
        gh = gh_pr()
        registrar(gh, 7, hom(veredito='nao'), 'agente')
        apagados = [c for m, c, d in gh.chamadas if m == 'DELETE']
        self.assertIn(base + '/labels/aprovado-arthur', apagados)
        self.assertIn(base + '/labels/homologado', apagados)
        self.assertIn(base + '/labels/homologacao', apagados)

    def test_nao_com_labels_ausentes_nao_quebra(self):
        base = f'{R}/issues/7'
        e404 = GitHubIndisponivel('gh: Label does not exist (HTTP 404)')
        gh = gh_pr({('DELETE', base + '/labels/' + n): e404
                    for n in ('homologacao', 'aprovado-arthur', 'homologado')})
        self.assertTrue(registrar(gh, 7, hom(veredito='nao'), 'agente'))

    def test_nao_remove_aprovacao_antes_de_comentar(self):
        base = f'{R}/issues/7'
        gh = gh_pr()
        registrar(gh, 7, hom(veredito='nao'), 'agente')
        self.assertEqual(escritas(gh)[:5], [
            ('DELETE', base + '/labels/aprovado-arthur', None),
            ('DELETE', base + '/labels/homologado', None),
            ('DELETE', base + '/labels/homologacao', None),
            ('POST', base + '/comments', escritas(gh)[3][2]),
            ('POST', base + '/labels', {'labels': ['refazer']})])

    def test_falha_ao_remover_aprovacao_nao_posta_comentario(self):
        base = f'{R}/issues/7'
        gh = gh_pr({('DELETE', base + '/labels/aprovado-arthur'): GitHubIndisponivel('sem rede')})
        with self.assertRaises(GitHubIndisponivel):
            registrar(gh, 7, hom(veredito='nao'), 'agente')
        self.assertFalse([c for c in gh.chamadas if c[0] == 'POST'])

    def test_falha_no_comentario_informa_o_que_ja_foi_feito(self):
        base = f'{R}/issues/7'
        gh = gh_pr({('POST', base + '/comments'): GitHubIndisponivel('sem rede')})
        with self.assertRaises(RegistroParcial) as e:
            registrar(gh, 7, hom(veredito='nao'), 'agente')
        self.assertEqual(len(e.exception.acoes), 3)

    def test_registra_a_versao_testada(self):
        gh = gh_pr(sha='f00d')
        registrar(gh, 7, hom(), 'agente')
        corpo = [d for m, c, d in gh.chamadas if c == f'{R}/issues/7/comments'][0]['body']
        lida = ler_homologacoes([{'user': {'login': ARTHUR}, 'body': corpo}])[0]
        self.assertEqual(lida.sha, 'f00d')

    def test_pr_nao_encontrado_nao_escreve(self):
        gh = FakeGitHub()
        acoes = registrar(gh, 7, hom(), 'agente')
        self.assertEqual(escritas(gh), [])
        self.assertIn('#7', acoes[0])

    def test_leitura_usa_a_conta_conhecida(self):
        declarado_arthur = formatar_comentario(hom(pessoa='Arthur'))
        declarado_john = formatar_comentario(hom(pessoa='John'))
        lidas = ler_homologacoes([
            {'user': {'login': JOHN}, 'body': declarado_arthur},
            {'user': {'login': ARTHUR}, 'body': declarado_john},
            {'user': {'login': 'claude-bot'}, 'body': declarado_arthur, 'author_association': 'COLLABORATOR'}])
        self.assertEqual([h.pessoa for h in lidas], ['John', 'Arthur', 'Arthur'])

    def test_conta_conhecida_contradiz_pessoa_recusa(self):
        for login, pessoa in ((JOHN, 'Arthur'), (ARTHUR, 'John')):
            gh = gh_pr({('GET', 'user'): {'login': login}})
            acoes = registrar(gh, 7, hom(pessoa=pessoa), 'john')
            self.assertEqual(escritas(gh), [], login)
            self.assertIn('Nada foi registrado', acoes[0])

    def test_conta_desconhecida_ou_indisponivel_segue_r4(self):
        for resposta in ({'login': 'claude-bot'}, GitHubIndisponivel('sem rede'), None):
            gh = gh_pr({('GET', 'user'): resposta})
            registrar(gh, 7, hom(pessoa='Arthur'), 'john')
            self.assertIn(('POST', f'{R}/issues/7/labels', {'labels': ['homologado']}), gh.chamadas)

    def test_conta_igual_a_pessoa_registra(self):
        gh = gh_pr({('GET', 'user'): {'login': JOHN}})
        registrar(gh, 7, hom(pessoa='John', login=JOHN), 'agente')
        self.assertIn(('POST', f'{R}/issues/7/labels', {'labels': ['homologado']}), gh.chamadas)

    def test_agente_do_pc_nao_homologa(self):
        gh = gh_pr({('GET', 'user'): {'login': ARTHUR}})
        acoes = registrar(gh, 7, hom(), 'agente', ambiente={'TD_AGENTE': '1'})
        self.assertEqual(gh.chamadas, [])
        self.assertIn('agente do PC', acoes[0])
        registrar(gh, 7, hom(), 'agente', ambiente={})
        self.assertTrue(escritas(gh))


MARCO = 'versao-em-teste/marco-1'
HOMOLOGADO = ('POST', f'{R}/issues/7/labels', {'labels': ['homologado']})
COMENTARIOS = ('GET', f'{R}/issues/7/comments?per_page=100')


def no_pr(pessoa, login, veredito='homologo', sha='abc123'):
    """Comentário de homologação já registrado no PR #7."""
    return {'body': formatar_comentario(Homologacao(pessoa, login, veredito, {}, '', '2026-12-01T09:00:00Z', sha)),
            'user': {'login': login}}


def gh_marco(extra=None, conta=JOHN):
    """O PR #7 do marco, numa sessão com a conta `conta` (no PR do marco, a etiqueta exige a conta conferida)."""
    return gh_pr({('GET', 'user'): {'login': conta}, **(extra or {})}, ref=MARCO)


class TestPrDoMarco(unittest.TestCase):
    """#261: no PR do marco (branch `versao-em-teste/...` do próprio repositório), a homologação do Arthur
    e a do John valem as duas, mesmo com trabalho do John no PR; a marca `homologado` só entra com as
    duas positivas na versão atual. Nos outros PRs, nada muda."""

    def test_john_homologa_o_pr_do_marco_com_trabalho_dele(self):
        gh = gh_marco({COMENTARIOS: [no_pr('Arthur', ARTHUR)]})
        acoes = registrar(gh, 7, hom(pessoa='John', login=JOHN), 'john')
        self.assertIn(HOMOLOGADO, gh.chamadas)
        self.assertIn('Marcado como homologado.', acoes)
        self.assertFalse([a for a in acoes if 'não vale' in a])

    def test_arthur_homologa_o_pr_do_marco_com_trabalho_do_john(self):
        gh = gh_marco({COMENTARIOS: [no_pr('John', JOHN)]}, conta=ARTHUR)
        acoes = registrar(gh, 7, hom(), 'john')
        self.assertIn(HOMOLOGADO, gh.chamadas)
        self.assertIn('Marcado como homologado.', acoes)

    def test_so_uma_registra_e_diz_quem_falta(self):
        for pessoa, login, falta in (('John', JOHN, 'Arthur'), ('Arthur', ARTHUR, 'John')):
            with self.subTest(pessoa=pessoa):
                gh = gh_marco(conta=login)
                acoes = registrar(gh, 7, hom(pessoa=pessoa, login=login), 'john')
                self.assertNotIn(HOMOLOGADO, gh.chamadas)
                self.assertEqual(acoes, ['Homologação registrada no PR.',
                                         f'A marca de homologado entra quando as duas homologações estiverem na '
                                         f'versão atual: falta a homologação do {falta} na versão atual.'])

    def test_a_do_outro_de_versao_antiga_nao_conta(self):
        gh = gh_marco({COMENTARIOS: [no_pr('Arthur', ARTHUR, sha='velha')]})
        acoes = registrar(gh, 7, hom(pessoa='John', login=JOHN), 'john')
        self.assertNotIn(HOMOLOGADO, gh.chamadas)
        self.assertIn('falta a homologação do Arthur na versão atual', acoes[-1])

    def test_nao_do_outro_na_versao_atual_nao_marca(self):
        gh = gh_marco({COMENTARIOS: [no_pr('Arthur', ARTHUR, veredito='nao')]})
        acoes = registrar(gh, 7, hom(pessoa='John', login=JOHN), 'john')
        self.assertNotIn(HOMOLOGADO, gh.chamadas)
        self.assertIn('o Arthur não homologou a versão atual', acoes[-1])

    def test_a_do_outro_na_segunda_pagina_dos_comentarios_conta(self):
        comuns = [{'body': 'comentário', 'user': {'login': ARTHUR}}] * 100
        gh = gh_marco({COMENTARIOS: comuns, ('GET', f'{COMENTARIOS[1]}&page=2'): [no_pr('Arthur', ARTHUR)]})
        registrar(gh, 7, hom(pessoa='John', login=JOHN), 'john')
        self.assertIn(HOMOLOGADO, gh.chamadas)

    def test_ressalvas_do_john_no_marco_contam_e_viram_issue(self):
        gh = gh_marco({COMENTARIOS: [no_pr('Arthur', ARTHUR)]})
        registrar(gh, 7, hom(pessoa='John', login=JOHN, veredito='ressalvas', comentario='ouro demais'), 'john')
        self.assertIn(HOMOLOGADO, gh.chamadas)
        self.assertTrue([d for m, c, d in gh.chamadas if (m, c) == ('POST', f'{R}/issues')])

    def test_pr_comum_do_john_continua_como_hoje(self):
        for ref in ('marco-1/a14-sem-bandeira-nas-regras', 'versao-em-teste', None):
            with self.subTest(ref=ref):
                gh = gh_pr(ref=ref)
                acoes = registrar(gh, 7, hom(pessoa='John', login=JOHN), 'john')
                self.assertNotIn(HOMOLOGADO, gh.chamadas)
                self.assertIn('Esta homologação não vale para este PR: só o Arthur homologa trabalho do John.',
                              acoes)
                self.assertNotIn(COMENTARIOS[:2], [c[:2] for c in gh.chamadas])  # PR comum: não lê comentários

    def test_pr_comum_do_agente_marca_com_uma_so(self):
        gh = gh_pr(ref='processo/x')
        registrar(gh, 7, hom(pessoa='John', login=JOHN), 'agente')
        self.assertIn(HOMOLOGADO, gh.chamadas)

    def test_pr_de_fork_com_a_branch_do_marco_e_comum(self):
        gh = gh_pr(ref=MARCO)
        gh.respostas[('GET', f'{R}/pulls/7')]['head']['repo'] = {'full_name': 'estranho/towerdefense'}
        acoes = registrar(gh, 7, hom(pessoa='John', login=JOHN), 'john')
        self.assertNotIn(HOMOLOGADO, gh.chamadas)
        self.assertIn('Esta homologação não vale para este PR: só o Arthur homologa trabalho do John.', acoes)

    def test_conta_conhecida_contradiz_pessoa_no_marco_recusa(self):
        for login, pessoa in ((JOHN, 'Arthur'), (ARTHUR, 'John')):
            with self.subTest(login=login):
                gh = gh_pr({('GET', 'user'): {'login': login}}, ref=MARCO)
                acoes = registrar(gh, 7, hom(pessoa=pessoa), 'john')
                self.assertEqual(escritas(gh), [])
                self.assertIn('Nada foi registrado', acoes[0])

    def test_sem_conferir_a_conta_registra_mas_nao_marca(self):
        for resposta in (GitHubIndisponivel('sem rede'), None, {}):
            with self.subTest(resposta=resposta):
                gh = gh_pr({('GET', 'user'): resposta, COMENTARIOS: [no_pr('Arthur', ARTHUR)]}, ref=MARCO)
                acoes = registrar(gh, 7, hom(pessoa='John', login=JOHN), 'john')
                self.assertTrue([c for c in gh.chamadas if c[:2] == ('POST', f'{R}/issues/7/comments')])
                self.assertNotIn(HOMOLOGADO, gh.chamadas)
                self.assertEqual(acoes, [
                    'Homologação registrada no PR.',
                    'A marca de homologado não entrou: não deu para conferir a conta do GitHub desta sessão. '
                    'Ela entra quando o outro homologar ou numa próxima tentativa.'])

    def test_comentarios_no_teto_registra_mas_nao_marca(self):
        from tools.esteira.github import TETO_DE_PAGINAS
        comum = {'body': 'comentário', 'user': {'login': ARTHUR}}
        extra = {COMENTARIOS: [no_pr('Arthur', ARTHUR)] + [comum] * 99}
        for n in range(2, TETO_DE_PAGINAS + 1):
            extra[('GET', f'{COMENTARIOS[1]}&page={n}')] = [comum] * 100
        gh = gh_marco(extra)
        acoes = registrar(gh, 7, hom(pessoa='John', login=JOHN), 'john')
        self.assertTrue([c for c in gh.chamadas if c[:2] == ('POST', f'{R}/issues/7/comments')])
        self.assertNotIn(HOMOLOGADO, gh.chamadas)
        self.assertEqual(acoes, [
            'Homologação registrada no PR.',
            'A marca de homologado não entrou: não deu para ler todos os comentários do PR. '
            'Ela entra quando o outro homologar ou numa próxima tentativa.'])

    def test_agente_do_pc_nao_homologa_o_pr_do_marco(self):
        gh = gh_pr(ref=MARCO)
        acoes = registrar(gh, 7, hom(pessoa='John', login=JOHN), 'john', ambiente={'TD_AGENTE': '1'})
        self.assertEqual(gh.chamadas, [])
        self.assertIn('agente do PC', acoes[0])


def hom_bruta(dados, login, assoc=None):
    import json
    c = {'body': f'{MARCADOR}\n<!--json:{json.dumps(dados)}-->', 'user': {'login': login}}
    if assoc:
        c['author_association'] = assoc
    return c


class TestConfiancaR3(unittest.TestCase):
    def test_homologacao_forjada_por_estranho_nao_conta(self):
        forjada = formatar_comentario(hom(pessoa='John', login='x'))
        avisos = []
        lidas = ler_homologacoes([{'user': {'login': 'random-stranger'}, 'body': forjada,
                                   'author_association': 'NONE'}], avisos)
        self.assertEqual(lidas, [])
        self.assertEqual(avisos, ['Ignorei 1 comentário(s) de conta fora da equipe.'])

    def test_colaborador_desconhecido_vale_o_declarado(self):
        c = formatar_comentario(hom(pessoa='Arthur', login='x'))
        lidas = ler_homologacoes([{'user': {'login': 'claude-bot'}, 'body': c,
                                   'author_association': 'COLLABORATOR'}])
        self.assertEqual([(h.pessoa, h.autor_login) for h in lidas], [('Arthur', 'claude-bot')])

    def test_malformadas_sao_ignoradas(self):
        base = {'pessoa': 'John', 'veredito': 'homologo', 'criterios': {}, 'comentario': '', 'quando': 'q'}
        ruins = [dict(base, pessoa=['John']), dict(base, veredito=1), dict(base, quando=5),
                 dict(base, criterios=['a', 'b'])]
        self.assertEqual(ler_homologacoes([hom_bruta(d, JOHN) for d in ruins]), [])

    def test_comentario_e_criterios_viram_texto(self):
        d = {'pessoa': 'John', 'veredito': 'homologo', 'criterios': {'a': 1}, 'comentario': 7, 'quando': 'q'}
        h = ler_homologacoes([hom_bruta(d, JOHN)])[0]
        self.assertEqual((h.comentario, h.criterios), ('7', {'a': '1'}))


class TestVersaoTestada(unittest.TestCase):
    def test_sha_diferente_recusa_sem_escrever(self):
        gh = gh_pr(sha='b' * 40)
        acoes = registrar(gh, 7, hom(), 'agente', sha_testado='a' * 40)
        self.assertEqual(escritas(gh), [])
        self.assertEqual(acoes, ['O PR mudou depois do seu teste (testado: aaaaaaa, atual: bbbbbbb). '
                                 'Teste a versão nova e homologue de novo.'])

    def test_sha_igual_registra(self):
        gh = gh_pr(sha='f00dcafe1234')
        registrar(gh, 7, hom(), 'agente', sha_testado='f00dcafe1234')
        corpo = [d for m, c, d in gh.chamadas if c == f'{R}/issues/7/comments'][0]['body']
        self.assertEqual(ler_homologacoes([{'user': {'login': ARTHUR}, 'body': corpo}])[0].sha, 'f00dcafe1234')

    def test_sha_prefixo_aceito(self):
        gh = gh_pr(sha='f00dcafe1234567890')
        registrar(gh, 7, hom(), 'agente', sha_testado='f00dcaf')
        corpo = [d for m, c, d in gh.chamadas if c == f'{R}/issues/7/comments'][0]['body']
        self.assertEqual(ler_homologacoes([{'user': {'login': ARTHUR}, 'body': corpo}])[0].sha,
                         'f00dcafe1234567890')


if __name__ == '__main__':
    unittest.main()
