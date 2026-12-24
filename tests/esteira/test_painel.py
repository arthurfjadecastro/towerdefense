import json
import tempfile
import unittest
from datetime import date
from unittest import mock
from pathlib import Path

from tests.esteira.fake_github import FakeGitHub
from tools.esteira.github import GitHubIndisponivel, GitHubLento
from tools.esteira.homologacao import MARCADOR
from tools.esteira.regras import ARTHUR, JOHN
from tools.esteira.painel import (AGORA, FUTURO, LOTES_DA_ETAPA_2, SEM_MARCO, Item, alertas_de_problemas, coletar,
                                  esperando, fila_por_etapa, ler_marco, montar_menu, onde_fica, proxima_da_fila, renderizar,
                                  tabela)

REPO = 'arthurfjadecastro/towerdefense'
R = f'repos/{REPO}'
MARCO_1 = {'Marco': '1 · Núcleo', 'Etiqueta': 'marco-1'}
MARCO_PAG = f'{R}/issues?labels=marco-1&state=all&per_page=100'


def commit(autor='John', msg='x'):
    return {'commit': {'author': {'name': autor}, 'message': msg}}


def pr(n, labels=(), titulo='PR', sha=None):
    return {'number': n, 'title': titulo, 'html_url': f'https://x/pull/{n}',
            'labels': [{'name': l} for l in labels], 'head': {'sha': sha or f'sha{n}'}}


def comentario_hom(pessoa, login, sha='sha7', veredito='homologo'):
    corpo = (f'{MARCADOR}\n<!--json:' + json.dumps({
        'pessoa': pessoa, 'veredito': veredito, 'criterios': {}, 'comentario': '', 'sha': sha}) + '-->')
    return {'body': corpo, 'user': {'login': login}, 'created_at': '2026-12-01T10:00:00Z'}


def issue(n, labels=(), assignee=None, corpo='', state='open'):
    return {'number': n, 'title': f'Issue {n}', 'html_url': f'https://x/issues/{n}',
            'state': state, 'body': corpo,
            'labels': [{'name': l} for l in labels],
            'assignees': [{'login': assignee}] if assignee else []}


def respostas(prs=(), issues=(), run=None, pages=None, extra=None):
    r = {
        ('GET', MARCO_PAG): list(issues),
        ('GET', f'{R}/pulls?state=open&per_page=100'): list(prs),
        ('GET', f'{R}/actions/workflows/jogo.yml/runs?per_page=1&branch=main'):
            {'workflow_runs': [run] if run else []},
        ('GET', f'{R}/pages'): pages,
    }
    r.update(extra or {})
    return r


def coleta(pessoa='Arthur', local=False, marco=None, **kw):
    gh = FakeGitHub(respostas(**kw))
    return coletar(gh, pessoa, local, marco if marco is not None else dict(MARCO_1))


PR_JOHN = {('GET', f'{R}/pulls/7/commits?per_page=100'): [commit('John')],
           ('GET', f'{R}/issues/7/comments?per_page=100'): []}


class TestMenu(unittest.TestCase):
    def test_build_quebrado_vem_primeiro(self):
        p = coleta(run={'conclusion': 'failure', 'html_url': 'https://x/run'})
        self.assertEqual(montar_menu(p)[0], 'Ver o que quebrou')

    def test_pr_do_john_no_topo_para_arthur(self):
        kw = dict(prs=[pr(7)], extra=PR_JOHN, pages={'html_url': 'https://site'})
        m = montar_menu(coleta('Arthur', **kw))
        self.assertLess(m.index('Revisar PR do John'), m.index('Testar'))
        self.assertNotIn('Revisar PR do John', montar_menu(coleta('John', **kw)))

    def test_testar_some_sem_nada(self):
        self.assertNotIn('Testar', montar_menu(coleta()))

    def test_testar_aparece_com_pr_homologacao(self):
        p = coleta(prs=[pr(3, ['homologacao'])],
                   extra={('GET', f'{R}/pulls/3/commits?per_page=100'): [commit('Arthur')],
                          ('GET', f'{R}/issues/3/comments?per_page=100'): []})
        self.assertIn('Testar', montar_menu(p))

    def test_opcoes_base_na_ordem(self):
        m = montar_menu(coleta(pages={'html_url': 'https://site'}))
        self.assertEqual(m, ['Testar', 'O que está comigo', 'Andamento completo',
                             'Como estamos no marco (barras de progresso)', 'Adicionar algo novo',
                             'Gestão (riscos, decisões, roadmap)', 'Ajuda'])

    def test_fechar_o_marco_so_com_issues_do_marco_e_nenhuma_aberta(self):
        fechadas = [issue(1, ['historia', 'marco-1'], state='closed'), issue(2, ['tarefa', 'marco-1'], state='closed')]
        m = montar_menu(coleta(issues=fechadas))
        self.assertIn('Fechar o marco', m)
        self.assertLess(m.index('Adicionar algo novo'), m.index('Fechar o marco'))
        self.assertLess(m.index('Fechar o marco'), m.index('Gestão (riscos, decisões, roadmap)'))
        self.assertNotIn('Fechar o marco', montar_menu(coleta(issues=fechadas + [issue(3, ['marco-1'])])))
        self.assertNotIn('Fechar o marco', montar_menu(coleta(issues=[])))
        self.assertNotIn('Fechar o marco', montar_menu(coleta(marco={})))

    def test_fechar_o_marco_so_com_a_lista_do_marco_completa(self):
        """100 fechadas na página 1: a página seguinte pode ter issue aberta. Sem ela, nada de fechar."""
        fechadas = [issue(n, ['historia', 'marco-1'], state='closed') for n in range(1, 101)]
        seguinte = ('GET', f'{MARCO_PAG}&page=2')
        casos = {'pagina seguinte lenta': (FakeGitHub, {seguinte: GitHubLento('GitHub lento; tente de novo')}),
                 'coleta caida': (FakeGitHub, {seguinte: GitHubIndisponivel('gh: HTTP 500')}),
                 'coleta caida na etapa 1': (TodasNoLote, {DECISAO: GitHubIndisponivel('gh: HTTP 500')})}
        for nome, (classe, extra) in casos.items():
            with self.subTest(caso=nome):
                p = coletar(classe(respostas(issues=fechadas, extra=extra)), 'Arthur', False, dict(MARCO_1))
                self.assertTrue(p.erro or ISSUES_DO_MARCO in p.faltou)
                self.assertNotIn('Fechar o marco', montar_menu(p))
        # controle: a página seguinte veio (vazia) e a lista está completa
        p = coletar(FakeGitHub(respostas(issues=fechadas, extra={seguinte: []})), 'Arthur', False, dict(MARCO_1))
        self.assertIn('Fechar o marco', montar_menu(p))

    def test_aberta_com_futuro_nao_impede_fechar_o_marco(self):
        itens = [issue(1, ['historia', 'marco-1'], state='closed'), issue(2, ['marco-1', 'futuro'])]
        self.assertIn('Fechar o marco', montar_menu(coleta(issues=itens)))

    def test_nunca_fechar_a_sprint(self):
        for itens in ([], [issue(1, ['marco-1'], state='closed')], [issue(1, ['marco-1'])]):
            self.assertFalse([o for o in montar_menu(coleta(issues=itens)) if 'sprint' in o.lower()])

    def test_john_nunca_ve_aprovar(self):
        p = coleta('John', prs=[pr(7)], extra=PR_JOHN, pages={'html_url': 'https://s'},
                   run={'conclusion': 'failure'})
        m = montar_menu(p)
        self.assertFalse([o for o in m if 'Aprovar' in o])
        self.assertIn('Ver o que espera o Arthur', m)

    def test_arthur_local_ve_pc(self):
        self.assertIn('Ver o que o PC está fazendo', montar_menu(coleta('Arthur', local=True)))
        self.assertNotIn('Ver o que o PC está fazendo', montar_menu(coleta('Arthur', local=False)))
        self.assertNotIn('Ver o que o PC está fazendo', montar_menu(coleta('John', local=True)))


def com_label(label, itens):
    """Resposta da busca de itens abertos com um label restrito (uma busca por label)."""
    return {('GET', f'{R}/issues?labels={label}&state=open&per_page=100'): list(itens)}


def eventos(n, *rotulos):
    """Eventos `labeled` do item n, na ordem: pares (label, login)."""
    return {('GET', f'{R}/issues/{n}/events?per_page=100'): [
        {'event': 'labeled', 'label': {'name': l}, 'actor': {'login': quem}} for l, quem in rotulos]}


class TestEsperando(unittest.TestCase):
    def test_label_invalido_vira_alerta(self):
        p = coleta(prs=[pr(9, ['aprovado-arthur'])],
                   extra={**com_label('aprovado-arthur', [pr(9, ['aprovado-arthur'])]),
                          **eventos(9, ('aprovado-arthur', 'Johnmaycon15')),
                          ('GET', f'{R}/pulls/9/commits?per_page=100'): [commit('Arthur')],
                          ('GET', f'{R}/issues/9/comments?per_page=100'): []})
        self.assertIn('Label aprovado-arthur no #9 foi colocado por Johnmaycon15 e será ignorado',
                      p.alertas)
        self.assertIn('Label aprovado-arthur no #9', renderizar(p))

    def test_label_do_arthur_nao_alerta(self):
        p = coleta(issues=[issue(4, ['refazer'])],
                   extra={**com_label('refazer', [issue(4, ['refazer'])]),
                          **eventos(4, ('refazer', 'Johnmaycon15'), ('refazer', 'arthurfjadecastro'))})
        self.assertEqual(p.alertas, [])

    def test_refazer_do_nao_homologo_do_john_nao_alerta(self):
        pr7 = pr(7, ['refazer'])
        p = coleta(prs=[pr7],
                   extra={**PR_JOHN, **com_label('refazer', [pr7]),
                          **eventos(7, ('refazer', 'Johnmaycon15')),
                          ('GET', f'{R}/issues/7/comments?per_page=100'): [
                              comentario_hom('John', 'Johnmaycon15', veredito='nao')]})
        self.assertEqual(p.alertas, [])

    def test_refazer_do_john_sem_nao_homologo_alerta(self):
        pr7 = pr(7, ['refazer'])
        outra_conta = dict(comentario_hom('John', 'claude-bot', veredito='nao'), author_association='COLLABORATOR')
        for comentarios in ([], [outra_conta]):
            p = coleta(prs=[pr7],
                       extra={**PR_JOHN, **com_label('refazer', [pr7]),
                              **eventos(7, ('refazer', 'Johnmaycon15')),
                              ('GET', f'{R}/issues/7/comments?per_page=100'): comentarios})
            self.assertEqual(p.alertas, ['Label refazer no #7 foi colocado por Johnmaycon15 e será ignorado'])

    def test_ideia_nova_fora_do_marco_tambem_alerta(self):
        ideia = issue(12, ['ideia', 'entrada', 'aprovado-arthur'])  # "novo": sem etiqueta de marco
        p = coleta(extra={**com_label('aprovado-arthur', [ideia]),
                          **eventos(12, ('aprovado-arthur', 'Johnmaycon15'))})
        self.assertIn('Label aprovado-arthur no #12 foi colocado por Johnmaycon15 e será ignorado',
                      p.alertas)

    def test_autorizacao_do_john_nao_alerta(self):
        # #261: `pronto-para-agente` deixou de ser restrita; posta pelo John, não vira alerta
        ideia = issue(12, ['ideia', 'entrada', 'pronto-para-agente'])
        p = coleta(extra={**com_label('pronto-para-agente', [ideia]),
                          **eventos(12, ('pronto-para-agente', 'Johnmaycon15'))})
        self.assertEqual(p.alertas, [])

    def test_uma_busca_por_label_restrito(self):
        gh = FakeGitHub(respostas())
        coletar(gh, 'Arthur', False, dict(MARCO_1))
        buscas = sorted(c for m, c, d in gh.chamadas
                        if '?labels=' in c and 'labels=decisao' not in c and 'labels=marco-' not in c)
        self.assertEqual(buscas, [f'{R}/issues?labels={l}&state=open&per_page=100'
                                  for l in ('aprovado-arthur', 'refazer')])  # #261: sem pronto-para-agente

    def test_pr_aberto_pelo_john_e_do_john(self):
        # commits feitos na nuvem com outro nome; o autor do PR é o John
        pr7 = {**pr(7), 'user': {'login': 'Johnmaycon15'}}
        p = coleta(prs=[pr7], extra={('GET', f'{R}/pulls/7/commits?per_page=100'): [commit('Claude')],
                                     ('GET', f'{R}/issues/7/comments?per_page=100'): []})
        self.assertIn('Revisar PR do John', montar_menu(p))

    def test_arthur_espera_pr_do_john_e_decisao(self):
        d = issue(5, ['decisao'])
        p = coleta(prs=[pr(7)], issues=[d],
                   extra={**PR_JOHN, ('GET', f'{R}/issues/5/comments?per_page=100'):
                          [{'body': '@arthurfjadecastro qual cor?', 'user': {'login': 'x'}}]})
        textos = [i.texto for i in esperando(p)]
        self.assertEqual(len(textos), 2)
        self.assertTrue(any('#7' in t for t in textos))
        self.assertTrue(any('#5' in t for t in textos))

    def test_arthur_pr_do_john_ja_homologado_nao_espera(self):
        extra = {**PR_JOHN, ('GET', f'{R}/issues/7/comments?per_page=100'): [
            comentario_hom('Arthur', 'arthurfjadecastro')]}
        p = coleta(prs=[pr(7)], extra=extra)
        self.assertEqual(esperando(p), [])

    def test_homologacao_de_versao_anterior_nao_tira_da_revisao(self):
        extra = {**PR_JOHN, ('GET', f'{R}/issues/7/comments?per_page=100'): [
            comentario_hom('Arthur', 'arthurfjadecastro', sha='antigo')]}
        p = coleta(prs=[pr(7)], extra=extra)
        self.assertIn('Revisar PR do John', montar_menu(p))

    def test_arthur_declarado_pela_conta_do_john_nao_tira_da_revisao(self):
        extra = {**PR_JOHN, ('GET', f'{R}/issues/7/comments?per_page=100'): [
            comentario_hom('Arthur', 'Johnmaycon15')]}
        p = coleta(prs=[pr(7)], extra=extra)
        self.assertIn('Revisar PR do John', montar_menu(p))
        self.assertTrue(any('#7' in i.texto for i in esperando(p)))

    def test_nenhuma_issue_refinando_e_oferecida_para_autorizar(self):
        # #261: dentro do marco, pedir e executar; ninguém precisa autorizar uma história
        corpo = '## Critérios de aceite\n- [ ] algo\n'
        itens = [issue(6, ['refinando', 'tarefa', 'P1'], corpo=corpo),
                 issue(7, ['refinando', 'epico', 'P1'], corpo=corpo),
                 issue(9, ['refinando', 'historia', 'P1', 'tam-M'], corpo=corpo),
                 issue(10, ['refinando', 'historia', 'P1', 'tam-M', 'marco-1'], corpo=corpo)]
        for pessoa in ('Arthur', 'John'):
            with self.subTest(pessoa=pessoa):
                p = coleta(pessoa, issues=itens, extra={ABERTAS: itens})
                self.assertFalse([x.texto for x in esperando(p) if 'Autorizar' in x.texto])

    def test_arthur_issue_refinando_com_criterios_nao_espera_por_ele(self):
        corpo = '## Critérios de aceite\n- [ ] funciona\n'
        p = coleta(issues=[issue(6, ['refinando'], corpo=corpo),
                           issue(8, ['refinando'], corpo='sem nada')])
        self.assertEqual(esperando(p), [])

    def test_john_espera(self):
        d = issue(5, ['decisao'])
        p = coleta('John', prs=[pr(7, ['refazer'])],
                   issues=[issue(2, assignee='Johnmaycon15'), d, issue(3, assignee='Johnmaycon15', state='closed')],
                   extra={**PR_JOHN, ('GET', f'{R}/issues/7/events'): [],
                          ('GET', f'{R}/issues/5/comments?per_page=100'):
                              [{'body': 'John, o que acha?', 'user': {'login': 'x'}}]})
        textos = ' | '.join(i.texto for i in esperando(p))
        for n in ('#2', '#5', '#7'):
            self.assertIn(n, textos)
        self.assertNotIn('#3', textos)


def pr_do_marco(n=265, labels=(), sha='cabeca', repo_de_origem=REPO, ref='versao-em-teste/marco-1'):
    """O PR do marco (#261): a branch `versao-em-teste/...` do próprio repositório."""
    return {**pr(n, labels, titulo='Marco 1', sha=sha),
            'head': {'sha': sha, 'ref': ref, 'repo': {'full_name': repo_de_origem}},
            'base': {'ref': 'main', 'repo': {'full_name': REPO}}}


class TestPrDoMarco(unittest.TestCase):
    """#261: o PR do marco junta o trabalho dos dois. Não vira "Revisar o PR do John" nem "Ver o que
    espera o Arthur"; com a etiqueta `homologacao` (a release), cada um homologa a versão atual."""

    def _coleta(self, pessoa, pr_, comentarios=()):
        n = pr_['number']
        extra = {('GET', f'{R}/pulls/{n}/commits?per_page=100'): [
                     commit('Claude', 'Ouro +30%\n\nPedido de: John\nFeito-por: John')],
                 ('GET', f'{R}/issues/{n}/comments?per_page=100'): list(comentarios)}
        return coleta(pessoa, prs=[pr_], extra=extra)

    def _itens(self, p):
        return [(i.numero, i.atividade, i.onde) for i in esperando(p) if i.numero is not None]

    def test_com_trabalho_do_john_nao_vira_revisao_do_arthur(self):
        for pessoa in ('Arthur', 'John'):
            with self.subTest(pessoa=pessoa):
                p = self._coleta(pessoa, pr_do_marco())
                self.assertEqual(p.prs[0]['_origem'], 'john')
                self.assertEqual(self._itens(p), [])
                menu = montar_menu(p)
                self.assertNotIn('Revisar PR do John', menu)
                self.assertNotIn('Ver o que espera o Arthur', menu)

    def test_pr_comum_do_john_continua_na_revisao_do_arthur(self):
        for nome, comum in (('outra branch', pr_do_marco(ref='torre-do-john')),
                            ('fork com o mesmo prefixo', pr_do_marco(repo_de_origem='outro/towerdefense'))):
            with self.subTest(caso=nome):
                p = self._coleta('Arthur', comum)
                self.assertEqual(self._itens(p), [(265, 'Revisar o PR do John: Marco 1', 'Agora · PR do John')])
                self.assertIn('Revisar PR do John', montar_menu(p))
                self.assertIn('Ver o que espera o Arthur', montar_menu(self._coleta('John', comum)))

    def test_em_homologacao_os_dois_recebem_homologar(self):
        for pessoa in ('Arthur', 'John'):
            with self.subTest(pessoa=pessoa):
                p = self._coleta(pessoa, pr_do_marco(labels=['homologacao']))
                self.assertEqual(self._itens(p), [(265, 'Homologar: Marco 1', 'Agora · PR do marco')])
                self.assertNotIn('Revisar PR do John', montar_menu(p))

    def test_quem_ja_homologou_a_versao_atual_nao_ve_mais(self):
        em_homologacao = pr_do_marco(labels=['homologacao'])
        do_arthur = comentario_hom('Arthur', ARTHUR, sha='cabeca')
        do_john = comentario_hom('John', JOHN, sha='cabeca', veredito='ressalvas')
        casos = {'só o Arthur': ([do_arthur], {'Arthur': False, 'John': True}),
                 'só o John': ([do_john], {'Arthur': True, 'John': False}),
                 'os dois': ([do_arthur, do_john], {'Arthur': False, 'John': False})}
        for caso, (comentarios, ve) in casos.items():
            for pessoa, deve_ver in ve.items():
                with self.subTest(caso=caso, pessoa=pessoa):
                    itens = self._itens(self._coleta(pessoa, em_homologacao, comentarios))
                    self.assertEqual(itens, [(265, 'Homologar: Marco 1', 'Agora · PR do marco')] if deve_ver else [])

    def test_versao_anterior_ou_nao_homologo_nao_tiram_o_item(self):
        em_homologacao = pr_do_marco(labels=['homologacao'])
        for nome, comentario in (('versão anterior', comentario_hom('John', JOHN, sha='antiga')),
                                 ('não homologo', comentario_hom('John', JOHN, sha='cabeca', veredito='nao'))):
            with self.subTest(caso=nome):
                p = self._coleta('John', em_homologacao, [comentario])
                self.assertEqual(self._itens(p), [(265, 'Homologar: Marco 1', 'Agora · PR do marco')])


class TestResiliencia(unittest.TestCase):
    def test_github_fora_do_ar(self):
        class Fora(FakeGitHub):
            def _chamar(self, *a, **k):
                raise GitHubIndisponivel('sem rede')
        p = coletar(Fora(), 'Arthur', False, {})
        self.assertTrue(p.erro)
        txt = renderizar(p)
        self.assertIn('GitHub indisponível', txt)
        self.assertIn('Ajuda', txt)
        self.assertIsInstance(montar_menu(p), list)

    def test_renderizar_cabecalho_e_numeracao(self):
        p = coleta(pages={'html_url': 'https://site'})
        txt = renderizar(p)
        self.assertEqual(txt.splitlines()[0], 'Olá, Arthur · Marco 1 · Núcleo')
        self.assertIn('https://site', txt)
        self.assertIn('1. Testar', txt)
        self.assertNotIn('ESPERANDO VOCÊ', txt)


class TestPrazo(unittest.TestCase):
    def test_github_lento_mostra_o_que_ja_tem(self):
        from tools.esteira.github import GitHub
        respostas_json = {'actions/workflows/jogo.yml/runs?per_page=1&branch=main': '{"workflow_runs": [{"conclusion": "failure"}]}',
                          'pages': '{"html_url": "https://site"}'}
        agora = [0.0]

        def executar(args, entrada, limite):
            agora[0] += 20  # cada chamada demora 20 s: o prazo acaba antes da lista de PRs (essencial)
            return 0, respostas_json.get(args[4].replace(R + '/', ''), '[]')

        gh = GitHub(REPO, executar, timeout=10, prazo=40, relogio=lambda: agora[0])
        # #194: a Etapa 1 é um lote; com uma chamada por vez, a ordem (e o relógio falso) é fixa
        with mock.patch('tools.esteira.github.CHAMADAS_EM_PARALELO', 1):
            p = coletar(gh, 'Arthur', False, dict(MARCO_1))
        self.assertEqual(p.erro, 'GitHub lento; tente de novo')
        self.assertEqual(p.ultimo_build, {'conclusion': 'failure'})
        self.assertEqual(p.link_dia, 'https://site')
        self.assertIn('GitHub lento; tente de novo', renderizar(p))
        self.assertIn('Ver o que quebrou', montar_menu(p))


ABERTAS = ('GET', f'{R}/issues?state=open&per_page=100')


def aberta(n, labels=(), autor='arthurfjadecastro', assignee=None, titulo=None):
    i = issue(n, labels, assignee)
    i['user'] = {'login': autor}
    if titulo:
        i['title'] = titulo
    return i


def subs(n, *filhos):
    return {('GET', f'{R}/issues/{n}/sub_issues?per_page=100'): [{'number': f} for f in filhos]}


class TestPrioridadeEValidacao(unittest.TestCase):
    def test_esperando_ordenado_por_prioridade(self):
        itens = [issue(2, ['P2', 'historia'], assignee='Johnmaycon15'),
                 issue(3, ['P0', 'tarefa'], assignee='Johnmaycon15'),
                 issue(5, ['P3', 'tarefa'], assignee='Johnmaycon15'),
                 issue(4, ['P1', 'tarefa'], assignee='Johnmaycon15'),
                 issue(1, ['historia'], assignee='Johnmaycon15')]
        p = coleta('John', issues=itens)
        self.assertEqual([i.texto.split()[1] for i in esperando(p)], ['#3', '#4', '#2', '#5', '#1'])

    def test_pr_herda_prioridade_da_historia(self):
        p0 = issue(20, ['historia', 'P0'])
        p3 = issue(21, ['historia', 'P3'])
        pr7 = {**pr(7), 'body': 'Closes #21'}
        pr8 = {**pr(8), 'body': 'Closes #20'}
        extra = {**PR_JOHN, ('GET', f'{R}/pulls/8/commits?per_page=100'): [commit('John')],
                 ('GET', f'{R}/issues/8/comments?per_page=100'): []}
        p = coleta(prs=[pr7, pr8], issues=[p3, p0], extra=extra)
        self.assertEqual([i.texto.split(':')[1].split()[0] for i in esperando(p)], ['#8', '#7'])

    def test_tarefa_sem_pai_vira_alerta_antes_dos_itens(self):
        t = aberta(5, ['tarefa', 'P1', 'refinando'], titulo='Soltinha')
        d = issue(6, ['decisao'])
        p = coleta(issues=[d], extra={ABERTAS: [t], **subs(9), ('GET', f'{R}/issues/6/comments?per_page=100'):
                                      [{'body': '@arthurfjadecastro?', 'user': {'login': 'x'}}]})
        itens = esperando(p)
        self.assertIn('#5 Soltinha: Tarefa sem história-pai', itens[0].texto)
        self.assertIn('#6', itens[1].texto)
        self.assertIn('ALERTA             #5 Soltinha: Tarefa sem história-pai', renderizar(p))

    def test_tarefa_com_pai_nao_alerta(self):
        h = aberta(4, ['historia', 'P1', 'tam-P', 'refinando'])
        t = aberta(5, ['tarefa', 'P1', 'refinando'])
        p = coleta(extra={ABERTAS: [h, t], **subs(4, 5)})
        self.assertEqual(p.pais, {5: 4})
        self.assertEqual([q.texto for q in p.problemas], ['História sem épico'])
        self.assertNotIn('História sem épico', renderizar(p))

    def test_john_so_ve_alertas_dos_seus_itens(self):
        meu = aberta(5, ['tarefa', 'P1', 'refinando'], autor='Johnmaycon15')
        atribuido = aberta(6, ['tarefa', 'P1', 'refinando'], assignee='Johnmaycon15')
        alheio = aberta(7, ['tarefa', 'P1', 'refinando'])
        p0 = aberta(8, ['tarefa', 'P0', 'refinando'])
        extra = {ABERTAS: [meu, atribuido, alheio, p0]}
        textos = lambda pessoa: ' | '.join(a for a in alertas_de_problemas(coleta(pessoa, extra=extra)))
        john = textos('John')
        for n in ('#5', '#6'):
            self.assertIn(n, john)
        self.assertNotIn('#7', john)
        self.assertIn('#8 Issue 8: P0 aberto sem responsável', john)
        arthur = textos('Arthur')
        for n in ('#5', '#6', '#7', '#8'):
            self.assertIn(n, arthur)

    def test_issue_sem_marco_entra_na_validacao(self):
        p = coleta(issues=[], extra={ABERTAS: [aberta(5, ['historia', 'P1', 'refinando'])]})
        self.assertIn('História sem tamanho (P, M ou G)', [q.texto for q in p.problemas])

    def test_prs_na_listagem_sao_ignorados(self):
        pr_na_lista = {**aberta(9, ['P0']), 'pull_request': {}}
        p = coleta(extra={ABERTAS: [pr_na_lista]})
        self.assertEqual(p.abertas, [])

    def test_linha_p0_abertos(self):
        p = coleta(extra={ABERTAS: [aberta(5, ['P0', 'tarefa'], assignee='x', titulo='Corrigir tiro'),
                                    aberta(6, ['P1'])]})
        self.assertIn('P0 ABERTOS  1: Corrigir tiro', renderizar(p))
        self.assertNotIn('P0 ABERTOS', renderizar(coleta()))

    def test_prazo_esgotado_na_varredura_de_pais(self):
        h = aberta(4, ['historia', 'P1', 'refinando'])
        p = coleta(extra={ABERTAS: [h], ('GET', f'{R}/issues/4/sub_issues?per_page=100'):
                          GitHubLento('GitHub lento; tente de novo')})
        self.assertEqual(p.faltou, ['estrutura das issues'])
        self.assertEqual(p.problemas, [])
        self.assertIsNone(p.erro)
        txt = renderizar(p)
        self.assertIn('Coleta incompleta (GitHub lento): ficou de fora estrutura das issues', txt)
        self.assertIn('Ajuda', txt)

    def test_coleta_completa_por_padrao(self):
        p = coleta()
        self.assertEqual(p.faltou, [])
        self.assertNotIn('Coleta incompleta', renderizar(p))


class TestLerMarco(unittest.TestCase):
    def _arq(self, texto):
        d = tempfile.mkdtemp()
        c = Path(d) / 'ROADMAP.md'
        c.write_text(texto, encoding='utf-8')
        return str(c)

    SECAO = ('## Marco atual\n\n<!-- A esteira lê esta seção. Mantenha o formato "- Campo: valor". -->\n\n'
             '- Marco: 1 · Núcleo\n- Etiqueta: marco-1\n'
             '- Objetivo: combate, economia, torre e produção de tropas jogáveis, ajustados até o núcleo ficar bom de jogar\n'
             '- Sai quando: o Arthur e o John disserem que os ajustes do núcleo se esgotaram e o teste do Marco 1 '
             'tiver veredito\n')
    TEXTO = '# R\n\n' + SECAO + '\n## Outra\n- X: y\n'

    def test_ler_marco_le_os_campos_da_secao(self):
        m = ler_marco(self._arq(self.TEXTO))
        self.assertEqual(m['Marco'], '1 · Núcleo')
        self.assertEqual(m['Etiqueta'], 'marco-1')
        self.assertTrue(m['Sai quando'].startswith('o Arthur e o John'))
        self.assertNotIn('X', m)
        self.assertNotIn('_dia', m)

    def test_ler_marco_sem_a_secao_devolve_vazio(self):
        self.assertEqual(ler_marco(self._arq('# nada\n\n## Sprint atual\n- Sprint: 1\n')), {})

    def test_ler_marco_sem_o_arquivo_devolve_vazio(self):
        self.assertEqual(ler_marco('/nao/existe.md'), {})

    def test_ler_marco_campo_com_dois_pontos_no_valor(self):
        self.assertEqual(ler_marco(self._arq('## Marco atual\n- Objetivo: algo: bom\n')), {'Objetivo': 'algo: bom'})


if __name__ == '__main__':
    unittest.main()


# ---------- Plano 1.3: pedidos de resposta e dependências ----------
from datetime import date as _date  # noqa: E402

from tools.esteira.pedidos import Resposta, formatar_resposta  # noqa: E402

DECISAO = ('GET', f'{R}/issues?labels=decisao&state=open&per_page=100')


def corpo_pedido(quem=('Arthur', 'John'), regra='todos', rec='A'):
    return ('## Pergunta\nQual versão?\n\n## Opções\n- A: 4.3\n- B: 4.4\n\n'
            f'## Recomendação\n{rec}\n\n## Quem responde\n' + '\n'.join(f'- {q}' for q in quem) +
            f'\n\n## Regra\n{regra}\n')


def pedido_issue(n, titulo='D11 · Versão do Godot', labels=('decisao', 'P0'), criada='2026-12-01T10:00:00Z', **kw):
    i = aberta(n, list(labels), titulo=titulo)
    i['body'] = corpo_pedido(**kw)
    i['created_at'] = criada
    return i


def com_resposta(pessoa, login, opcao='A', quando='2026-12-02T09:00:00Z'):
    return {'body': formatar_resposta(Resposta(pessoa, login, opcao, '', quando)), 'user': {'login': login}}


def coments(n, *cs):
    return {('GET', f'{R}/issues/{n}/comments?per_page=100'): list(cs)}


class TestPedidosNoPainel(unittest.TestCase):
    def _coleta(self, pessoa, pedidos, comentarios=None, abertas=None, hoje=_date(2026, 12, 2), **kw):
        extra = {DECISAO: pedidos, ABERTAS: abertas if abertas is not None else list(pedidos), **(comentarios or {})}
        p = coleta(pessoa, extra=extra, **kw)
        p.hoje = hoje
        return p

    def test_uma_chamada_de_decisao_e_pedido_lido(self):
        gh = FakeGitHub(respostas(extra={DECISAO: [pedido_issue(5)], ABERTAS: [], **coments(5)}))
        p = coletar(gh, 'John', False, dict(MARCO_1))
        caminhos = [c[1] for c in gh.chamadas]
        self.assertEqual(caminhos.count(DECISAO[1]), 1)
        self.assertEqual([(x.numero, e, o) for x, e, o in p.pedidos], [(5, 'aguardando', None)])

    def test_pedido_pendente_aparece_no_topo_e_sem_alerta_p0(self):
        p5 = pedido_issue(5)
        p = self._coleta('John', [p5], coments(5, com_resposta('Arthur', 'arthurfjadecastro')))
        itens = esperando(p)
        self.assertEqual(itens[0].texto, 'Responder: #5 D11 · Versão do Godot · opções: A, B · recomendação: A')
        self.assertFalse([q for q in p.problemas if q.texto.startswith('P0 aberto')])
        txt = renderizar(p)
        self.assertNotIn('P0 aberto sem responsável', txt)
        self.assertTrue(txt.splitlines()[[l.startswith('ESPERANDO') for l in txt.splitlines()].index(True)]
                        == 'ESPERANDO VOCÊ     1 item')

    def test_quem_ja_respondeu_nao_ve_a_linha(self):
        p = self._coleta('Arthur', [pedido_issue(5)], coments(5, com_resposta('Arthur', 'arthurfjadecastro')))
        self.assertEqual([i.texto for i in esperando(p) if i.texto.startswith('Responder')], [])

    def test_pronto_e_conflito(self):
        pronto = self._coleta('Arthur', [pedido_issue(5)], coments(
            5, com_resposta('Arthur', 'arthurfjadecastro'), com_resposta('John', 'Johnmaycon15')))
        self.assertTrue(esperando(pronto)[0].texto.startswith('Registrar: #5'))
        conflito = lambda pessoa: self._coleta(pessoa, [pedido_issue(5)], coments(
            5, com_resposta('Arthur', 'arthurfjadecastro', 'A'), com_resposta('John', 'Johnmaycon15', 'B')))
        for pessoa in ('Arthur', 'John'):
            self.assertTrue(esperando(conflito(pessoa))[0].texto.startswith('Resolver o conflito: #5'))

    def test_pronto_so_para_quem_esta_na_lista(self):
        p = self._coleta('John', [pedido_issue(5, quem=('Arthur',))],
                         coments(5, com_resposta('Arthur', 'arthurfjadecastro')))
        self.assertEqual(esperando(p), [])

    def test_issue_decisao_antiga_mantem_comportamento_sem_duplicar(self):
        velha = aberta(6, ['decisao', 'P0'], titulo='D3 · antiga')
        velha['body'] = 'texto livre'
        p = self._coleta('Arthur', [velha], {**coments(6, {'body': '@arthurfjadecastro?', 'user': {'login': 'x'}})},
                         issues=[velha])
        textos = [i.texto for i in esperando(p)]
        self.assertEqual(p.pedidos, [])
        self.assertEqual(sum('#6' in t and 'Decidir' in t for t in textos), 1)
        self.assertIn('#6 D3 · antiga: P0 aberto sem responsável', ' '.join(textos))

    def test_pedido_no_marco_nao_duplica_a_heuristica_antiga(self):
        p5 = pedido_issue(5)
        p = self._coleta('Arthur', [p5], coments(5, {'body': '@arthurfjadecastro?', 'user': {'login': 'x'}}),
                         issues=[p5])
        textos = [i.texto for i in esperando(p)]
        self.assertFalse(any('Decidir' in t for t in textos))
        self.assertEqual(len(textos), 1)

    def test_p0_sem_responsavel_continua_para_historia_e_nao_estruturado(self):
        h = aberta(8, ['historia', 'P0', 'tam-P', 'refinando'])
        p = self._coleta('Arthur', [pedido_issue(5)], coments(5), abertas=[h, pedido_issue(5)])
        self.assertIn('#8 Issue 8: P0 aberto sem responsável', alertas_de_problemas(p))

    def test_menu_limitado_com_varios_pedidos(self):
        pedidos = [pedido_issue(n, titulo=f'D{n} · Pergunta bem comprida número {n}') for n in range(10, 18)]
        cs = {}
        for i in pedidos:
            cs.update(coments(i['number']))
        p = self._coleta('John', pedidos, cs)
        linhas = renderizar(p).splitlines()
        esp = [l for l in linhas if l.startswith('ESPERANDO')]
        self.assertEqual(len(esp), 1)
        self.assertEqual(esp[0], 'ESPERANDO VOCÊ     8 itens')
        self.assertEqual(len(montar_menu(p)), len(montar_menu(coleta('John'))))

    def test_pedido_parado_gera_alerta(self):
        p = self._coleta('Arthur', [pedido_issue(5, criada='2026-11-28T10:00:00Z')], coments(5))
        self.assertTrue(any('parado' in a.lower() and '#5' in a for a in
                            [i.texto for i in esperando(p)]))
        p2 = self._coleta('Arthur', [pedido_issue(5, criada='2026-12-01T10:00:00Z')], coments(5))
        self.assertFalse(any('parado' in i.texto.lower() for i in esperando(p2)))
        p3 = self._coleta('Arthur', [pedido_issue(5, criada='2026-11-20T10:00:00Z')],
                          coments(5, com_resposta('John', 'Johnmaycon15', quando='2026-12-01T10:00:00Z')))
        self.assertFalse(any('parado' in i.texto.lower() for i in esperando(p3)))

    def test_falha_no_pedido_nao_lanca(self):
        p = coleta('John', extra={DECISAO: GitHubIndisponivel('x'), ABERTAS: []})
        self.assertTrue(p.erro)
        renderizar(p)


class TestDependencias(unittest.TestCase):
    def _p(self, pessoa='Arthur', labels=('historia', 'P1', 'tam-P', 'refinando'), aberto_dep=True):
        h = aberta(8, list(labels))
        h['body'] = '## Critérios de aceite\n- [ ] x\n\nDepende de: #5\n'
        abertas = [h] + ([aberta(5, ['decisao'])] if aberto_dep else [])
        return coleta(pessoa, issues=[h], extra={ABERTAS: abertas, **subs(8)}), h

    def test_historia_bloqueada_nao_e_oferecida_para_autorizar(self):
        p, _ = self._p()
        self.assertFalse(any('Autorizar' in i.texto for i in esperando(p)))

    def test_sem_dependencia_aberta_tambem_nao_e_oferecida(self):
        # #261: não há mais o item "Autorizar", com ou sem dependência
        p, _ = self._p(aberto_dep=False)
        self.assertFalse(any('Autorizar' in i.texto for i in esperando(p)))

    def test_historia_marcada_com_dependencia_aberta_alerta(self):
        p, _ = self._p(labels=('historia', 'P1', 'tam-P', 'pronto-para-agente'))
        alerta = '#8 Issue 8: marcada como próxima, mas depende de #5, que ainda está aberto'
        self.assertIn(alerta, [i.texto for i in esperando(p)])
        self.assertIn(f'ALERTA             {alerta}', renderizar(p).splitlines())
        self.assertNotIn('autorizada', renderizar(p))

    def test_bloqueios_exposto(self):
        from tools.esteira.painel import bloqueios
        p, h = self._p()
        self.assertEqual(bloqueios(p, h), [5])


class TestPedidosFixRound1(unittest.TestCase):
    def test_orcamento_estourado_nos_comentarios_nao_volta_o_alerta_nem_a_heuristica_antiga(self):
        p5 = pedido_issue(5)
        extra = {DECISAO: [p5], ABERTAS: [p5],
                 ('GET', f'{R}/issues/5/comments?per_page=100'): GitHubLento('GitHub lento; tente de novo')}
        p = coleta('Arthur', issues=[p5], extra=extra)
        self.assertIsNone(p.erro)
        self.assertEqual(p.faltou, ['pedidos de resposta'])
        self.assertFalse([q for q in p.problemas if q.texto.startswith('P0 aberto')])
        textos = [i.texto for i in esperando(p)]
        self.assertFalse(any('Decidir' in t or 'P0 aberto' in t for t in textos))
        txt = renderizar(p)
        self.assertIn('Coleta incompleta (GitHub lento): ficou de fora pedidos de resposta', txt)
        self.assertNotIn('P0 aberto sem responsável', txt)

    def test_quem_responde_em_minusculas(self):
        base_ = lambda pessoa, cs: coleta(pessoa, extra={
            DECISAO: [pedido_issue(5, quem=('arthur', 'john'))], ABERTAS: [], **coments(5, *cs)})
        pronto = base_('Arthur', [com_resposta('Arthur', 'arthurfjadecastro'), com_resposta('John', 'Johnmaycon15')])
        self.assertTrue(esperando(pronto)[0].texto.startswith('Registrar: #5'))
        parado = base_('Arthur', [])
        parado.hoje = _date(2026, 12, 10)
        self.assertTrue(any(i.texto.startswith('Pedido parado') for i in esperando(parado)))
        john = base_('John', [])
        john.hoje = _date(2026, 12, 10)
        self.assertTrue(any(i.texto.startswith('Pedido parado') for i in esperando(john)))


# ---------- revisão final do Plano 1.3 ----------
from tools.esteira.pedidos import MARCADOR_RESPOSTA  # noqa: E402


def resposta_bruta(dados, login, assoc=None):
    c = {'body': f'{MARCADOR_RESPOSTA}\n<!--json:{json.dumps(dados)}-->', 'user': {'login': login}}
    if assoc:
        c['author_association'] = assoc
    return c


class TestComentarioMalformadoNaoDerrubaOPainel(unittest.TestCase):
    """C2 (dos.py): um comentário quebrado não pode tirar o "oi" de ninguém."""

    def _p(self, ruim, pessoa='John'):
        p5 = pedido_issue(5)
        gh = FakeGitHub(respostas(extra={DECISAO: [p5], ABERTAS: [p5], **coments(
            5, com_resposta('Arthur', 'arthurfjadecastro'), ruim)}))
        p = coletar(gh, pessoa, False, dict(MARCO_1))
        p.hoje = _date(2026, 12, 2)
        return p

    def test_payloads_ruins_de_conta_da_equipe(self):
        for ruim in ({'pessoa': ['John'], 'opcao': 'A', 'quando': '2026'},
                     {'pessoa': 'John', 'opcao': 'A', 'quando': 5},
                     {'pessoa': 'John', 'opcao': 7, 'quando': '2026-12-02'}):
            for login in ('Johnmaycon15', 'stranger'):
                p = self._p(resposta_bruta(ruim, login, 'COLLABORATOR' if login == 'stranger' else None))
                self.assertIsNone(p.erro, (ruim, login))
                txt = renderizar(p)
                self.assertNotIn('GitHub indisponível', txt)
                self.assertIn('D11', txt)
                self.assertEqual([(x.numero, e) for x, e, _ in p.pedidos], [(5, 'aguardando')])

    def test_dos_original_de_estranho(self):
        p = self._p(resposta_bruta({'pessoa': ['John'], 'opcao': 'A', 'quando': '2026'}, 'stranger'))
        self.assertIsNone(p.erro)
        self.assertTrue(renderizar(p).startswith('Olá, John'))

    def test_data_nunca_lanca(self):
        from tools.esteira.painel import _data
        for valor in (5, None, ['2026-12-01'], {'a': 1}, '', 'xx', 3.5, '2026-13-45'):
            self.assertIsNone(_data(valor), valor)
        self.assertEqual(_data('2026-12-01T10:00:00Z'), _date(2026, 12, 1))

    def test_created_at_estranho_nao_quebra(self):
        p5 = pedido_issue(5, criada=12345)
        gh = FakeGitHub(respostas(extra={DECISAO: [p5], ABERTAS: [p5], **coments(5)}))
        p = coletar(gh, 'Arthur', False, dict(MARCO_1))
        p.hoje = _date(2026, 12, 2)
        self.assertIsNone(p.erro)
        renderizar(p)


class TestConfiancaR3NoPainel(unittest.TestCase):
    def test_resposta_forjada_ignorada_com_alerta(self):
        p5 = pedido_issue(5)
        forjada = resposta_bruta({'pessoa': 'John', 'opcao': 'A', 'quando': '2026-12-02T10:00:00Z'},
                                 'random-stranger', 'NONE')
        gh = FakeGitHub(respostas(extra={DECISAO: [p5], ABERTAS: [p5], **coments(
            5, com_resposta('Arthur', 'arthurfjadecastro'), forjada)}))
        p = coletar(gh, 'Arthur', False, dict(MARCO_1))
        self.assertEqual([e for _, e, _ in p.pedidos], ['aguardando'])
        self.assertIn('Ignorei 1 comentário(s) de conta fora da equipe no #5', p.alertas)
        self.assertIn('fora da equipe no #5', renderizar(p))

    def test_homologacao_forjada_nao_tira_pr_do_john_da_revisao(self):
        forjada = dict(comentario_hom('Arthur', 'random-stranger'), author_association='CONTRIBUTOR')
        p = coleta(prs=[pr(7)], extra={**PR_JOHN, ('GET', f'{R}/issues/7/comments?per_page=100'): [forjada]})
        self.assertIn('Revisar PR do John', montar_menu(p))
        self.assertIn('Ignorei 1 comentário(s) de conta fora da equipe no #7', p.alertas)


class TestDependenciaFalhaFechado(unittest.TestCase):
    """I1 (failopen.py): sem a lista de abertas, toda dependência conta como aberta."""
    CORPO = '## Critérios de aceite\n- [ ] x\n\nDepende de: #4'

    def _p(self, abertas, labels=('historia', 'refinando', 'P0', 'tam-M')):
        hist = issue(9, labels, corpo=self.CORPO)
        # todas as listas do lote começam: só a de abertas fica lenta, as issues do marco chegam
        return coletar(TodasNoLote(respostas(issues=[hist], extra={ABERTAS: abertas})), 'Arthur', False, dict(MARCO_1))

    def test_controle_com_dependencia_fechada_tambem_nao_oferece(self):
        # #261: nada é oferecido para autorizar, nem com a dependência conferida e fechada
        p = self._p([])
        self.assertFalse(any('Autorizar' in i.texto for i in esperando(p)))

    def test_lista_de_abertas_lenta_nao_oferece(self):
        p = self._p(GitHubLento('lento'))
        self.assertIn('estrutura das issues', p.faltou)
        self.assertFalse(any('autorizar' in i.texto for i in esperando(p)))

    def test_erro_no_github_nao_oferece(self):
        from tools.esteira.painel import bloqueios
        p = self._p([])
        p.erro = 'sem rede'
        self.assertEqual(bloqueios(p, p.issues_marco[0]), [4])
        self.assertFalse(any('autorizar' in i.texto for i in esperando(p)))

    def test_marcada_com_lista_lenta_alerta(self):
        p = self._p(GitHubLento('lento'), labels=('historia', 'pronto-para-agente', 'P0', 'tam-M'))
        alerta = ('#9 Issue 9: marcada como próxima, mas depende de #4, '
                  'que pode ainda estar aberto (não consegui conferir)')
        self.assertIn(alerta, [i.texto for i in esperando(p)])
        self.assertIn(f'ALERTA             {alerta}', renderizar(p).splitlines())


class TestCorrecoesPosPublicacao(unittest.TestCase):
    """Achados do teste do Scrum Master no repositório real (#35, #36, #37)."""
    _coleta = TestPedidosNoPainel._coleta

    def test_35_pedido_atribuido_ao_john_aparece_uma_vez(self):
        p5 = pedido_issue(5)
        p5['assignees'] = [{'login': 'Johnmaycon15'}]
        p = self._coleta('John', [p5], coments(5), issues=[p5])
        textos = [i.texto for i in esperando(p)]
        self.assertEqual(textos, ['Responder: #5 D11 · Versão do Godot · opções: A, B · recomendação: A'])

    def test_35_pedido_respondido_e_atribuido_some_do_john(self):
        p5 = pedido_issue(5)
        p5['assignees'] = [{'login': 'Johnmaycon15'}]
        p = self._coleta('John', [p5], coments(5, com_resposta('John', 'Johnmaycon15')), issues=[p5])
        self.assertEqual(esperando(p), [])

    def _rec(self, rec):
        p = self._coleta('John', [pedido_issue(5, rec=rec)], coments(5))
        return esperando(p)[0].texto.split(' · recomendação: ')[1]

    def test_36_recomendacao_com_duas_opcoes_aparece_inteira(self):
        self.assertEqual(self._rec('A ou B: a arte de referência é pintada'), 'A ou B')

    def test_36_recomendacao_de_uma_opcao_continua_a_letra(self):
        self.assertEqual(self._rec('A: é a estável mais recente'), 'A')
        self.assertEqual(self._rec('B'), 'B')

    def test_36_palavra_minuscula_nao_vira_opcao(self):
        self.assertEqual(self._rec('a arte decide'), 'a arte decide')


class TestAndamentoDoMarco(unittest.TestCase):
    """#211: `ANDAMENTO` conta só as histórias das issues do marco; sem ritmo nem atraso.
    #304: entregue é a história fechada ou a partir da etapa `testes-automaticos`, como no `progresso`."""

    def _linhas(self, itens, marco=None):
        return renderizar(coleta(issues=itens, marco=marco)).splitlines()

    def test_conta_as_historias_fechadas_como_entregues_e_homologadas(self):
        itens = [issue(1, ['historia', 'marco-1'], state='closed'), issue(2, ['historia', 'marco-1'], state='closed'),
                 issue(3, ['historia', 'marco-1']), issue(4, ['historia', 'marco-1']), issue(5, ['historia', 'marco-1']),
                 issue(6, ['epico', 'marco-1'], state='closed'), issue(7, ['tarefa', 'marco-1'], state='closed'),
                 issue(8, ['decisao', 'marco-1'], state='closed'), issue(9, ['marco-1'], state='closed')]
        linhas = self._linhas(itens)
        self.assertIn('ANDAMENTO          2 de 5 histórias do Marco 1 entregues · 2 homologadas', linhas)

    def test_historia_aberta_na_versao_em_teste_conta_como_entregue(self):
        """#304: dentro do marco a história fica aberta até a release; a etapa diz que já está no link."""
        itens = [issue(1, ['historia', 'marco-1', 'refinando']), issue(2, ['historia', 'marco-1', 'em-andamento']),
                 issue(3, ['historia', 'marco-1', 'testes-automaticos']), issue(4, ['historia', 'marco-1', 'homologacao']),
                 issue(5, ['historia', 'marco-1', 'homologado']), issue(6, ['historia', 'marco-1', 'aprovado-arthur'])]
        self.assertIn('ANDAMENTO          4 de 6 histórias do Marco 1 entregues · 2 homologadas', self._linhas(itens))

    def test_nada_entregue_mostra_zero(self):
        self.assertIn('ANDAMENTO          0 de 1 histórias do Marco 1 entregues · 0 homologadas',
                      self._linhas([issue(1, ['historia', 'marco-1', 'refinando'])]))

    def test_uma_so_homologada_vai_no_singular(self):
        itens = [issue(1, ['historia', 'marco-1', 'homologado']), issue(2, ['historia', 'marco-1', 'homologacao'])]
        self.assertIn('ANDAMENTO          2 de 2 histórias do Marco 1 entregues · 1 homologada', self._linhas(itens))

    def test_sem_historia_no_marco_a_linha_nao_aparece(self):
        itens = [issue(6, ['epico', 'marco-1']), issue(7, ['tarefa', 'marco-1'], state='closed')]
        self.assertFalse([l for l in self._linhas(itens) if l.startswith('ANDAMENTO')])
        self.assertFalse([l for l in self._linhas([]) if l.startswith('ANDAMENTO')])

    def test_nunca_ritmo_nem_atrasado(self):
        itens = [issue(n, ['historia', 'marco-1'], state='closed' if n == 1 else 'open') for n in range(1, 18)]
        txt = '\n'.join(self._linhas(itens))
        self.assertIn('ANDAMENTO          1 de 17 histórias do Marco 1 entregues · 1 homologada', txt)
        self.assertNotIn('ritmo', txt)
        self.assertNotIn('atrasado', txt)

    def test_prs_na_consulta_por_etiqueta_nao_contam(self):
        itens = [issue(1, ['historia', 'marco-1'], state='closed'), issue(2, ['historia', 'marco-1']),
                 {**issue(3, ['historia', 'marco-1'], state='closed'), 'pull_request': {}}]
        p = coleta(issues=itens)
        self.assertEqual([i['number'] for i in p.issues_marco], [1, 2])
        self.assertIn('ANDAMENTO          1 de 2 histórias do Marco 1 entregues · 1 homologada', renderizar(p).splitlines())


class TestFilaPorEtapa(unittest.TestCase):
    """#211: `FILA` conta as abertas por etapa; `PRÓXIMA DA FILA` é a autorizada de maior prioridade."""

    def _painel(self, abertas):
        from tools.esteira.painel import Painel
        return Painel(pessoa='Arthur', local=False, marco=dict(MARCO_1), abertas=abertas)

    def test_fila_conta_as_abertas_por_etapa_na_ordem_das_etapas(self):
        p = self._painel([issue(1, ['futuro']), issue(2, ['refinando']), issue(3, ['entrada']),
                          issue(4, ['homologacao']), issue(5, ['entrada']), issue(6, ['bug']),
                          issue(7, ['homologacao', 'futuro'])])
        self.assertEqual(fila_por_etapa(p), [('entrada', 2), ('refinando', 1), ('homologacao', 2),
                                             ('futuro', 1), ('sem etapa', 1)])

    def test_fila_sem_abertas_e_vazia(self):
        self.assertEqual(fila_por_etapa(self._painel([])), [])

    def test_proxima_da_fila_e_a_autorizada_de_maior_prioridade(self):
        p = self._painel([issue(30, ['pronto-para-agente', 'P1']), issue(40, ['pronto-para-agente', 'P0'])])
        self.assertEqual(proxima_da_fila(p)['number'], 40)

    def test_proxima_da_fila_no_empate_e_a_de_menor_numero(self):
        p = self._painel([issue(30, ['pronto-para-agente', 'P1']), issue(12, ['pronto-para-agente', 'P1'])])
        self.assertEqual(proxima_da_fila(p)['number'], 12)

    def test_proxima_da_fila_pula_a_bloqueada_e_a_que_depende_de_aberta(self):
        p = self._painel([issue(1, ['pronto-para-agente', 'P0', 'bloqueado']),
                          issue(2, ['pronto-para-agente', 'P0'], corpo='Depende de: #50'),
                          issue(50, ['refinando']),
                          issue(3, ['pronto-para-agente', 'P3'], corpo='Depende de: #99')])  # #99 fechada
        self.assertEqual(proxima_da_fila(p)['number'], 3)

    def test_proxima_da_fila_sem_prioridade_vem_depois_da_p3(self):
        p = self._painel([issue(1, ['pronto-para-agente']), issue(9, ['pronto-para-agente', 'P3'])])
        self.assertEqual(proxima_da_fila(p)['number'], 9)

    def test_proxima_da_fila_sem_autorizada_e_none(self):
        p = self._painel([issue(1, ['refinando', 'P0']), issue(2, ['entrada'])])
        self.assertIsNone(proxima_da_fila(p))
        self.assertIsNone(proxima_da_fila(self._painel([])))

    def test_proxima_da_fila_nao_e_epico_nem_pedido_de_resposta(self):
        p = self._painel([issue(1, ['pronto-para-agente', 'P0', 'epico']),
                          issue(2, ['pronto-para-agente', 'P0', 'decisao']),
                          issue(5, ['pronto-para-agente', 'P2'])])
        self.assertEqual(proxima_da_fila(p)['number'], 5)

    def test_proxima_da_fila_com_a_coleta_falha_fechado(self):
        p = self._painel([issue(1, ['pronto-para-agente', 'P0'], corpo='Depende de: #4')])
        p.erro = 'sem rede'
        self.assertIsNone(proxima_da_fila(p))

    def test_proxima_da_fila_nao_e_pr(self):
        p = self._painel([{**issue(1, ['pronto-para-agente', 'P0']), 'pull_request': {}}])
        self.assertIsNone(proxima_da_fila(p))
        gh = respostas(extra={ABERTAS: [{**issue(1, ['pronto-para-agente', 'P0']), 'pull_request': {}},
                                        issue(2, ['pronto-para-agente', 'P3'])]})
        q = coletar(FakeGitHub(gh), 'Arthur', False, dict(MARCO_1))
        self.assertEqual(proxima_da_fila(q)['number'], 2)

    def _texto(self, abertas, **kw):
        return renderizar(coleta(extra={ABERTAS: abertas}, **kw))

    def test_painel_mostra_a_fila_e_a_proxima(self):
        texto = self._texto([issue(1, ['entrada']), issue(2, ['entrada']), issue(3, ['refinando']),
                             issue(40, ['pronto-para-agente', 'P0'])])
        self.assertIn('FILA               entrada 2 · refinando 1 · pronto-para-agente 1', texto)
        self.assertIn('PRÓXIMA DA FILA    #40 Issue 40', texto)

    def test_painel_corta_o_titulo_da_proxima(self):
        longa = {**issue(40, ['pronto-para-agente']), 'title': 'T' * 60}
        self.assertIn(f"PRÓXIMA DA FILA    #40 {'T' * 39}…", self._texto([longa]))

    NENHUMA = 'PRÓXIMA DA FILA    nenhuma atividade marcada (dentro do marco, é só pedir)'

    def test_painel_sem_marcada_diz_que_dentro_do_marco_e_so_pedir(self):
        for abertas in ([issue(1, ['entrada'])], []):
            with self.subTest(abertas=len(abertas)):
                texto = self._texto(abertas)
                self.assertIn(self.NENHUMA, texto.splitlines())
                self.assertNotIn('autorizada', texto)

    def test_linhas_vem_depois_de_esperando_e_antes_de_andamento(self):
        itens = [issue(1, ['historia', 'marco-1'], state='closed'), issue(2, ['historia', 'marco-1'])]
        para_fazer = issue(3, ['historia', 'refinando', 'P1'], assignee=ARTHUR)
        linhas = self._texto([para_fazer, issue(4, ['pronto-para-agente', 'P2'])], issues=itens).splitlines()
        self.assertIn('Fazer: #3 Issue 3', [i.texto for i in esperando(coleta(
            extra={ABERTAS: [para_fazer]}))])
        inicio = lambda prefixo: next(n for n, l in enumerate(linhas) if l.startswith(prefixo))
        ordem = [inicio(x) for x in ('ESPERANDO VOCÊ', 'FILA ', 'PRÓXIMA DA FILA', 'ANDAMENTO')]
        self.assertEqual(ordem, list(range(ordem[0], ordem[0] + 4)), '\n'.join(linhas))
        self.assertEqual(linhas[ordem[0]], 'ESPERANDO VOCÊ     1 item')

    def _com_falta(self, abertas, extra):
        """Coleta em que as abertas vêm inteiras e outra parte fica de fora."""
        return coletar(FakeGitHub(respostas(extra={ABERTAS: abertas, **extra})), 'Arthur', False, dict(MARCO_1))

    PRS_LENTOS = {('GET', f'{R}/pulls?state=open&per_page=100'): [pr(n) for n in range(1000, 1100)],
                  ('GET', f'{R}/pulls?state=open&per_page=100&page=2'): GitHubLento('lento')}
    MARCO_LENTO = {('GET', MARCO_PAG): [issue(n, ['tarefa', 'marco-1'], state='closed') for n in range(1, 101)],
                   ('GET', f'{MARCO_PAG}&page=2'): GitHubLento('lento')}

    def test_fila_e_proxima_aparecem_quando_so_outra_parte_faltou(self):
        abertas = [issue(3, ['entrada']), issue(40, ['pronto-para-agente', 'P0'])]
        for nome, extra, falta in (('PRs abertos', self.PRS_LENTOS, PRS_ABERTOS),
                                   ('issues do marco', self.MARCO_LENTO, ISSUES_DO_MARCO)):
            with self.subTest(faltou=nome):
                p = self._com_falta(abertas, extra)
                self.assertEqual(p.faltou, [falta])
                texto = renderizar(p)
                self.assertIn('FILA               entrada 1 · pronto-para-agente 1', texto)
                self.assertIn('PRÓXIMA DA FILA    #40 Issue 40', texto)
                p = self._com_falta([issue(3, ['entrada'])], extra)
                self.assertIn(self.NENHUMA, renderizar(p).splitlines())

    AUTORIZADAS = [issue(40, ['pronto-para-agente', 'P0']), issue(41, ['pronto-para-agente', 'P1'])]

    def _autorizadas_por(self, abertas, eventos_extra):
        extra = {ABERTAS: abertas, **com_label('pronto-para-agente', abertas), **eventos_extra}
        return coletar(FakeGitHub(respostas(extra=extra)), 'Arthur', False, dict(MARCO_1))

    def test_autorizacao_do_john_conta_na_proxima(self):
        # #261: `pronto-para-agente` deixou de ser restrita; a do John conta e não vira alerta
        p = self._autorizadas_por(self.AUTORIZADAS, {**eventos(40, ('pronto-para-agente', JOHN)),
                                                     **eventos(41, ('pronto-para-agente', ARTHUR))})
        self.assertEqual(p.faltou, [])
        texto = renderizar(p)
        self.assertIn('PRÓXIMA DA FILA    #40 Issue 40', texto)
        self.assertNotIn('será ignorado', texto)

    def test_so_a_autorizacao_do_john_tambem_e_a_proxima(self):
        p = self._autorizadas_por(self.AUTORIZADAS[:1], eventos(40, ('pronto-para-agente', JOHN)))
        self.assertIn('PRÓXIMA DA FILA    #40 Issue 40', renderizar(p))

    def test_o_painel_nao_guarda_mais_autorizacoes_ignoradas(self):
        # #261: `pronto-para-agente` não é mais ignorada de ninguém; o campo que a guardava saiu
        self.assertFalse(hasattr(self._painel([]), 'autorizacoes_ignoradas'))

    def test_sem_os_alertas_de_etiquetas_a_proxima_continua(self):
        # #261: a próxima não depende mais de quem pôs `pronto-para-agente`; os alertas ficam de fora
        # pela etiqueta que ainda é restrita (o `aprovado-arthur` da #41), e a próxima continua
        abertas = [issue(41, ['pronto-para-agente', 'P1', 'aprovado-arthur'])]
        lento = {**com_label('aprovado-arthur', abertas),
                 ('GET', f'{R}/issues/41/events?per_page=100'): GitHubLento('lento')}
        p = self._autorizadas_por(abertas, lento)
        self.assertEqual(p.faltou, [ALERTAS_DE_ETIQUETAS])
        texto = renderizar(p)
        self.assertIn('FILA               pronto-para-agente 1', texto)
        self.assertIn('PRÓXIMA DA FILA    #41 Issue 41', texto)

    def test_proxima_some_se_a_dependencia_nao_deu_para_conferir(self):
        """Com outra parte faltando, a dependência conta como aberta (falha fechado): a #40 pode ser
        a próxima de verdade, então a linha não aponta outra no lugar dela. A FILA continua."""
        abertas = [issue(40, ['pronto-para-agente', 'P0'], corpo='Depende de: #99'),
                   issue(41, ['pronto-para-agente', 'P3'])]
        for nome, extra in (('PRs abertos', self.PRS_LENTOS), ('issues do marco', self.MARCO_LENTO)):
            with self.subTest(faltou=nome):
                texto = renderizar(self._com_falta(abertas, extra))
                self.assertIn('FILA               pronto-para-agente 2', texto)
                self.assertNotIn('PRÓXIMA DA FILA', texto)
        # controle: com a coleta inteira, a #99 está fechada e a #40 é a próxima
        self.assertIn('PRÓXIMA DA FILA    #40 Issue 40', renderizar(self._com_falta(abertas, {})))

    def test_coleta_incompleta_esconde_as_duas_linhas(self):
        gh = TodasNoLote(respostas(extra={ABERTAS: GitHubLento('lento')}))
        p = coletar(gh, 'Arthur', False, dict(MARCO_1))
        self.assertIn('issues abertas', p.faltou)
        texto = renderizar(p)
        self.assertNotIn('FILA ', texto)
        self.assertNotIn('PRÓXIMA DA FILA', texto)

    def test_erro_na_coleta_esconde_as_duas_linhas(self):
        p = coleta(extra={ABERTAS: [issue(1, ['entrada'])]})
        p.erro = 'sem rede'
        self.assertNotIn('FILA ', renderizar(p))


class TestCabecalhoDoMarco(unittest.TestCase):
    def test_com_marco(self):
        self.assertEqual(renderizar(coleta()).splitlines()[0], 'Olá, Arthur · Marco 1 · Núcleo')
        self.assertEqual(renderizar(coleta('John')).splitlines()[0], 'Olá, John · Marco 1 · Núcleo')

    def test_sem_marco_no_roadmap(self):
        for marco in ({}, {'Etiqueta': 'marco-1'}, {'Marco': 'nenhum (MVP concluído)'}):
            with self.subTest(marco=marco):
                self.assertEqual(renderizar(coleta(marco=marco)).splitlines()[0], 'Olá, Arthur')

    def test_marco_none_nao_quebra(self):
        p = coletar(FakeGitHub(respostas()), 'Arthur', False, None)
        self.assertEqual(p.marco, {})
        self.assertEqual(renderizar(p).splitlines()[0], 'Olá, Arthur')

    def test_marco_sem_etiqueta_valida_e_sem_marco_para_o_painel(self):
        for marco in ({'Marco': '2 · Eras'}, {'Marco': '2 · Eras', 'Etiqueta': 'marco-9'},
                      {'Marco': '2 · Eras', 'Etiqueta': 'refinando'}):
            with self.subTest(marco=marco):
                p = coleta(marco=marco, issues=[issue(1, ['historia', 'marco-2'])])
                txt = renderizar(p)
                self.assertEqual(txt.splitlines()[0], 'Olá, Arthur')
                self.assertNotIn('ANDAMENTO', txt)
                self.assertIsNone(p.erro)


class TestNomeEEtiquetaDoMarco(unittest.TestCase):
    def test_nome_do_marco_atual_vem_da_etiqueta(self):
        from tools.esteira.painel import Painel, nome_do_marco_atual
        casos = [({'Marco': '1 · Núcleo', 'Etiqueta': 'marco-1'}, 'Marco 1'), ({'Etiqueta': 'marco-3'}, 'Marco 3'),
                 ({'Marco': '1 · Núcleo'}, None), ({'Marco': '1 · Núcleo', 'Etiqueta': 'marco-9'}, None),
                 ({'Marco': 'nenhum (MVP concluído)'}, None), ({}, None)]
        for marco, esperado in casos:
            with self.subTest(marco=marco):
                self.assertEqual(nome_do_marco_atual(Painel(pessoa='Arthur', local=False, marco=marco)), esperado)

    def test_etiqueta_do_marco(self):
        from tools.esteira.painel import etiqueta_do_marco
        casos = [({'Etiqueta': 'marco-1'}, 'marco-1'), ({'Etiqueta': ' marco-2 '}, 'marco-2'),
                 ({'Etiqueta': 'marco-9'}, None), ({'Etiqueta': 'bug'}, None), ({}, None)]
        for marco, esperado in casos:
            with self.subTest(marco=marco):
                self.assertEqual(etiqueta_do_marco(marco), esperado)

    def test_onde_fica_so_reconhece_etiqueta_de_marco_conhecida(self):
        p = coleta()
        self.assertEqual(onde_fica(p, issue(1, ['entrada', 'marco-2']))[0], 'Sem marco · Marco 2 · entrada')
        self.assertEqual(onde_fica(p, issue(1, ['entrada', 'marco-7']))[0], 'Sem marco · entrada')


class TestCorrecoesPosPublicacaoRevisao(unittest.TestCase):
    """Achados da revisão do PR #43."""
    _coleta = TestPedidosNoPainel._coleta

    def test_pedido_de_outra_pessoa_atribuido_ao_john_continua_visivel(self):
        p5 = pedido_issue(5, quem=('Arthur',))
        p5['assignees'] = [{'login': 'Johnmaycon15'}]
        p = self._coleta('John', [p5], coments(5), issues=[p5])
        self.assertEqual([i.texto for i in esperando(p)], ['Fazer: #5 D11 · Versão do Godot'])

    def test_pedido_nao_lido_github_lento_continua_visivel_ao_john(self):
        p5 = pedido_issue(5)
        p5['assignees'] = [{'login': 'Johnmaycon15'}]
        gh = TodasNoLote(respostas(issues=[p5], extra={DECISAO: GitHubLento('lento'), ABERTAS: [p5]}))
        p = coletar(gh, 'John', False, dict(MARCO_1))
        self.assertIn('Fazer: #5 D11 · Versão do Godot', [i.texto for i in esperando(p)])

    def _rec(self, rec):
        p = self._coleta('John', [pedido_issue(5, rec=rec)], coments(5))
        return esperando(p)[0].texto.split(' · recomendação: ')[1]

    def test_variantes_com_varias_opcoes(self):
        for rec, esperado in [('A e B: tanto faz', 'A e B'), ('A, B: tanto faz', 'A, B'), ('A/B', 'A/B'),
                              ('B, mas com cuidado', 'B'), ('A (estável)', 'A'), ('A – motivo', 'A'),
                              ('A - motivo', 'A'), ('A.', 'A')]:
            with self.subTest(rec=rec):
                self.assertEqual(self._rec(rec), esperado)

    def test_letra_colada_ou_fora_das_opcoes_nao_vira_opcao(self):
        for rec in ('A.5 depois', 'A-B', 'A ou D: x', 'A arte é pintada', 'Ambas'):
            with self.subTest(rec=rec):
                self.assertEqual(self._rec(rec), rec)


class TestTabela(unittest.TestCase):
    def test_formato_da_linha(self):
        i = Item(53, 'https://x/pull/53', 'Homologar', 'Briefing (#19)', 'Agora · PR em homologação')
        self.assertEqual(tabela([i]), [
            '| Issue | Atividade | Onde fica |',
            '|---|---|---|',
            '| [#53](https://x/pull/53) | Homologar: Briefing (#19) | Agora · PR em homologação |'])

    def test_barra_e_quebra_de_linha_nao_quebram_a_tabela(self):
        i = Item(1, 'u', 'Fazer', 'a | b\nc\r\nd', 'Agora')
        linha = tabela([i])[2]
        self.assertEqual(linha, '| [#1](u) | Fazer: a / b c d | Agora |')
        self.assertEqual(linha.count('|'), 4)

    def test_atividade_longa_e_cortada_em_80(self):
        linha = tabela([Item(1, 'u', 'Fazer', 'x' * 200, 'Agora')])[2]
        atividade = linha.split(' | ')[1]
        self.assertEqual(len(atividade), 80)
        self.assertTrue(atividade.endswith('…'))
        curta = tabela([Item(1, 'u', 'Fazer', 'y' * 73, 'Agora')])[2]
        self.assertNotIn('…', curta)

    def test_item_sem_numero_fica_de_fora(self):
        alerta = Item(None, '', '', 'Build quebrado', '')
        self.assertEqual(tabela([alerta]), [])
        linhas = tabela([alerta, Item(2, 'u', 'Fazer', 'x', 'Agora')])
        self.assertEqual(len(linhas), 3)
        self.assertNotIn('Build', '\n'.join(linhas))

    def test_sem_link_mostra_so_o_numero(self):
        self.assertIn('| #2 |', tabela([Item(2, '', 'Fazer', 'x', 'Agora')])[2])

    def test_limite_corta_e_avisa(self):
        itens = [Item(n, 'u', 'Fazer', str(n), 'Agora') for n in range(1, 12)]
        linhas = tabela(itens, limite=8)
        self.assertEqual(len(linhas), 2 + 8 + 1)
        self.assertEqual(linhas[-1], '… e mais 3: diga "pendências"')
        self.assertEqual(len(tabela(itens[:8], limite=8)), 2 + 8)

    def test_texto_leva_o_numero_depois_do_verbo(self):
        self.assertEqual(Item(7, 'u', 'Homologar', 'Algo', 'Agora').texto, 'Homologar: #7 Algo')
        self.assertEqual(Item(None, '', '', 'Aviso', '').texto, 'Aviso')


class TestOndeFica(unittest.TestCase):
    def _onde(self, issue_, issues_do_marco=(), **kw):
        p = coleta(issues=list(issues_do_marco), **kw)
        return onde_fica(p, issue_)

    def test_futuro(self):
        self.assertEqual(self._onde(issue(1, ['futuro'])), ('Futuro', FUTURO))

    def test_futuro_com_marco(self):
        self.assertEqual(self._onde(issue(1, ['futuro', 'marco-2'])), ('Futuro · Marco 2', FUTURO))

    def test_futuro_com_a_etiqueta_do_marco_atual_continua_futuro(self):
        i = issue(1, ['futuro', 'marco-1'])
        self.assertEqual(self._onde(i, [i]), ('Futuro · Marco 1', FUTURO))

    def test_marco_atual_pela_etiqueta(self):
        i = issue(1, ['refinando', 'marco-1'])
        self.assertEqual(self._onde(i, [i]), ('Agora · Marco 1 · refinando', AGORA))
        self.assertEqual(self._onde(i), ('Agora · Marco 1 · refinando', AGORA))

    def test_outro_marco_fica_sem_marco(self):
        i = issue(1, ['entrada', 'marco-2'])
        self.assertEqual(self._onde(i), ('Sem marco · Marco 2 · entrada', SEM_MARCO))

    def test_milestone_e_ignorado(self):
        i = {**issue(1, ['entrada']), 'milestone': {'title': 'Sprint 1'}}
        self.assertEqual(self._onde(i), ('Sem marco · entrada', SEM_MARCO))
        j = {**issue(2, ['entrada', 'marco-1']), 'milestone': {'title': 'Sprint 2'}}
        self.assertEqual(self._onde(j), ('Agora · Marco 1 · entrada', AGORA))

    def test_sem_etiqueta_e_sem_etapa(self):
        self.assertEqual(self._onde(issue(1)), ('Sem marco', SEM_MARCO))

    def test_sem_etiqueta_com_etapa(self):
        self.assertEqual(self._onde(issue(1, ['entrada'])), ('Sem marco · entrada', SEM_MARCO))

    def test_sem_marco_no_roadmap_nada_e_agora(self):
        i = issue(1, ['refinando', 'marco-1'])
        self.assertEqual(self._onde(i, [i], marco={}), ('Sem marco · Marco 1 · refinando', SEM_MARCO))

    def test_bloqueio(self):
        i = issue(1, ['refinando', 'marco-1'], corpo='Depende de: #5, #6')
        p = coleta(issues=[i], extra={ABERTAS: [i, aberta(5), aberta(6)]})
        self.assertEqual(onde_fica(p, i), ('Agora · Marco 1 · refinando · bloqueada por #5, #6', AGORA))


class TestItensComCamposDaTabela(unittest.TestCase):
    def _campos(self, p):
        return [(i.numero, i.atividade, i.onde, i.grupo) for i in esperando(p) if i.numero is not None]

    def test_pr_do_john_para_revisar(self):
        p = coleta(prs=[pr(7, titulo='Torre')], extra=PR_JOHN)
        self.assertEqual(self._campos(p), [(7, 'Revisar o PR do John: Torre', 'Agora · PR do John', AGORA)])
        self.assertEqual(esperando(p)[0].link, 'https://x/pull/7')

    def test_pr_para_homologar(self):
        extra = {('GET', f'{R}/pulls/9/commits?per_page=100'): [commit('Arthur')],
                 ('GET', f'{R}/issues/9/comments?per_page=100'): []}
        p = coleta(prs=[pr(9, ['homologacao'], titulo='Briefing')], extra=extra)
        self.assertEqual(self._campos(p), [(9, 'Homologar: Briefing', 'Agora · PR em homologação', AGORA)])

    def test_decisao_antiga(self):
        p = coleta(issues=[issue(5, ['decisao', 'marco-1'])],
                   extra={('GET', f'{R}/issues/5/comments?per_page=100'):
                          [{'body': '@arthurfjadecastro qual?', 'user': {'login': 'x'}}]})
        self.assertEqual(self._campos(p), [(5, 'Decidir: Issue 5', 'Agora · Marco 1', AGORA)])

    def test_historia_refinada_do_marco_nao_vira_item(self):
        # #261: antes era "Autorizar: Issue 9"; dentro do marco, ninguém precisa autorizar
        corpo = '## Critérios de aceite\n- [ ] x\n'
        p = coleta(issues=[issue(9, ['refinando', 'historia', 'P1', 'tam-M', 'marco-1'], corpo=corpo)])
        self.assertEqual(self._campos(p), [])

    def test_pr_do_john_com_ajustes(self):
        p = coleta('John', prs=[pr(7, ['refazer'], titulo='Torre')], extra=PR_JOHN)
        self.assertEqual(self._campos(p), [(7, 'Ajustar o seu PR: Torre', 'Agora · PR em ajuste', AGORA)])

    def test_pedidos(self):
        pedidos = [pedido_issue(5), pedido_issue(6, titulo='D12 · Outra')]
        cs = {**coments(5), **coments(6, com_resposta('Arthur', 'arthurfjadecastro'),
                                      com_resposta('John', 'Johnmaycon15'))}
        extra = {DECISAO: pedidos, ABERTAS: pedidos, **cs}
        p = coleta('Arthur', extra=extra)
        self.assertEqual(self._campos(p), [
            (5, 'Responder: D11 · Versão do Godot · opções: A, B · recomendação: A', 'Agora · pedido de resposta', AGORA),
            (6, 'Registrar: D12 · Outra', 'Agora · pedido de resposta', AGORA)])

    def test_pedido_em_conflito(self):
        extra = {DECISAO: [pedido_issue(5)], ABERTAS: [pedido_issue(5)],
                 **coments(5, com_resposta('Arthur', 'arthurfjadecastro', 'A'),
                           com_resposta('John', 'Johnmaycon15', 'B'))}
        p = coleta('John', extra=extra)
        self.assertEqual(self._campos(p), [(5, 'Resolver o conflito: D11 · Versão do Godot',
                                            'Agora · pedido de resposta', AGORA)])

    def test_titulo_vazio_nao_deixa_atividade_vazia(self):
        i = {**issue(2, assignee='Johnmaycon15'), 'title': ''}
        p = coleta('John', issues=[i])
        self.assertEqual(esperando(p)[0].atividade, 'Fazer: (sem título)')

    def test_alerta_nao_tem_numero(self):
        p = coleta(issues=[aberta(5, ['tarefa', 'P1', 'refinando'])], extra={ABERTAS: [aberta(5, ['tarefa', 'P1', 'refinando'])]})
        alertas = [i for i in esperando(p) if i.numero is None]
        self.assertTrue(alertas)
        self.assertEqual(tabela(alertas), [])


class TestAtribuidas(unittest.TestCase):
    def _fazer(self, pessoa, do_marco=(), abertas=None, extra=None):
        todas = list(do_marco) if abertas is None else abertas
        p = coleta(pessoa, issues=list(do_marco), extra={ABERTAS: todas, **(extra or {})})
        return [(i.numero, i.onde, i.grupo) for i in esperando(p) if i.atividade.startswith('Fazer')]

    def test_arthur_ve_atribuidas_que_pedem_acao_dele(self):
        for etapas in (['entrada'], ['refinando'], []):
            with self.subTest(etapas=etapas):
                i = issue(4, etapas, assignee=ARTHUR)
                self.assertEqual([n for n, _, _ in self._fazer('Arthur', [i])], [4])

    def test_arthur_com_futuro_vai_para_o_grupo_dois(self):
        i = issue(4, ['futuro', 'entrada'], assignee=ARTHUR)
        self.assertEqual(self._fazer('Arthur', abertas=[i]), [(4, 'Futuro', FUTURO)])

    def test_arthur_nao_ve_as_etapas_que_nao_sao_dele(self):
        for etapa in ('pronto-para-agente', 'em-andamento', 'testes-automaticos', 'homologacao', 'homologado',
                      'aprovado-arthur'):
            with self.subTest(etapa=etapa):
                i = issue(4, [etapa], assignee=ARTHUR)
                self.assertEqual(self._fazer('Arthur', [i]), [])

    def test_issue_fora_do_marco_aparece(self):
        i = issue(4, ['entrada'], assignee=ARTHUR)
        self.assertEqual(self._fazer('Arthur', [], abertas=[i]), [(4, 'Sem marco · entrada', SEM_MARCO)])

    def test_issue_do_marco_e_das_abertas_aparece_uma_vez(self):
        i = issue(4, ['entrada'], assignee=ARTHUR)
        self.assertEqual(len(self._fazer('Arthur', [i], abertas=[i])), 1)

    def test_fechada_nao_aparece(self):
        i = issue(4, ['entrada'], assignee=ARTHUR, state='closed')
        self.assertEqual(self._fazer('Arthur', [], abertas=[i]), [])

    def test_atribuida_a_outra_pessoa_nao_aparece(self):
        i = issue(4, ['entrada'], assignee=JOHN)
        self.assertEqual(self._fazer('Arthur', [i]), [])

    def test_pedido_nao_vira_fazer(self):
        p5 = pedido_issue(5)
        p5['assignees'] = [{'login': ARTHUR}]
        p = coleta('Arthur', issues=[p5], extra={DECISAO: [p5], ABERTAS: [p5], **coments(5)})
        self.assertEqual([i.atividade for i in esperando(p) if i.numero is not None],
                         ['Responder: D11 · Versão do Godot · opções: A, B · recomendação: A'])

    def test_historia_refinada_e_atribuida_e_fazer_uma_vez(self):
        # #261: antes era "Autorizar"; atribuída ao Arthur, é dele para fazer
        corpo = '## Critérios de aceite\n- [ ] x\n'
        i = issue(9, ['refinando', 'historia', 'P1', 'tam-M'], assignee=ARTHUR, corpo=corpo)
        p = coleta('Arthur', issues=[i], extra={ABERTAS: [i], **subs(9)})
        self.assertEqual([x.atividade for x in esperando(p) if x.numero == 9], ['Fazer: Issue 9'])

    def test_decisao_citada_e_atribuida_aparece_uma_vez(self):
        i = issue(5, ['decisao'], assignee=ARTHUR)
        p = coleta('Arthur', issues=[i], extra={
            ABERTAS: [i], ('GET', f'{R}/issues/5/comments?per_page=100'):
            [{'body': '@arthurfjadecastro qual?', 'user': {'login': 'x'}}]})
        self.assertEqual([x.atividade for x in esperando(p) if x.numero == 5], ['Decidir: Issue 5'])

    def test_john_ve_qualquer_etapa_no_marco(self):
        for etapa in ('pronto-para-agente', 'homologacao', 'entrada'):
            with self.subTest(etapa=etapa):
                i = issue(4, [etapa], assignee=JOHN)
                self.assertEqual([n for n, _, _ in self._fazer('John', [i])], [4])

    def test_john_ve_atribuidas_de_fora_do_marco(self):
        i = issue(4, ['pronto-para-agente'], assignee=JOHN)
        self.assertEqual(self._fazer('John', [], abertas=[i]), [(4, 'Sem marco · pronto-para-agente', SEM_MARCO)])

    def test_sem_lista_de_abertas_nada_quebra(self):
        i = issue(4, ['entrada'], assignee=ARTHUR)
        p = coleta('Arthur', issues=[i])  # ABERTAS não respondida: o fake devolve vazio
        self.assertEqual(p.abertas, [])
        self.assertEqual([x.numero for x in esperando(p)], [4])


class TestTabelaNoPainel(unittest.TestCase):
    def _pedidos(self, n):
        pedidos = [pedido_issue(k, titulo=f'D{k} · Pergunta {k}') for k in range(10, 10 + n)]
        cs = {}
        for i in pedidos:
            cs.update(coments(i['number']))
        p = coleta('John', extra={DECISAO: pedidos, ABERTAS: pedidos, **cs})
        p.hoje = date(2026, 12, 2)  # sem pedidos parados
        return p

    def test_tabela_entra_antes_do_menu(self):
        linhas = renderizar(self._pedidos(2)).splitlines()
        cab = linhas.index('| Issue | Atividade | Onde fica |')
        menu = linhas.index('1. ' + montar_menu(self._pedidos(2))[0])
        self.assertLess(cab, menu)
        self.assertEqual(linhas[menu - 1], '')
        self.assertEqual(linhas[cab - 1], '')
        self.assertEqual(len([l for l in linhas if l.startswith('| [#')]), 2)

    def test_no_maximo_oito_linhas_e_aviso_de_mais(self):
        linhas = renderizar(self._pedidos(11)).splitlines()
        self.assertEqual(len([l for l in linhas if l.startswith('| [#')]), 8)
        self.assertIn('… e mais 3: diga "pendências"', linhas)
        self.assertIn('ESPERANDO VOCÊ     11 itens', linhas)

    def test_com_oito_nao_avisa_de_mais(self):
        self.assertNotIn('e mais', renderizar(self._pedidos(8)))

    def test_sem_itens_nao_tem_tabela(self):
        txt = renderizar(coleta('John'))
        self.assertNotIn('| Issue', txt)
        self.assertNotIn('ESPERANDO', txt)
        linhas = txt.splitlines()
        primeira = next(i for i, l in enumerate(linhas) if l.startswith('1. '))
        self.assertEqual(linhas[primeira - 1], '')
        self.assertNotEqual(linhas[primeira - 2], '')  # uma linha em branco só, sem tabela vazia

    def test_so_alertas_sem_tabela(self):
        p = coleta(issues=[aberta(5, ['tarefa', 'P1', 'refinando'])],
                   extra={ABERTAS: [aberta(5, ['tarefa', 'P1', 'refinando'])]})
        txt = renderizar(p)
        self.assertNotIn('| Issue', txt)
        self.assertNotIn('ESPERANDO', txt)  # alertas não entram na contagem
        self.assertIn('ALERTA', txt)

    def test_github_fora_nao_deixa_cabecalho_solto(self):
        class Fora(FakeGitHub):
            def _chamar(self, *a, **k):
                raise GitHubIndisponivel('sem rede')
        txt = renderizar(coletar(Fora(), 'Arthur', False, {}))
        self.assertNotIn('| Issue', txt)
        self.assertNotIn('|---', txt)

    def test_menu_numerado_comeca_em_1_depois_de_linha_em_branco(self):
        linhas = renderizar(self._pedidos(3)).splitlines()
        primeira = next(i for i, l in enumerate(linhas) if l.startswith('1. '))
        self.assertEqual(linhas[primeira - 1], '')


class TestOrdemDosItens(unittest.TestCase):
    def test_agora_antes_de_sem_marco_e_de_futuro_e_prioridade_dentro_do_grupo(self):
        no_marco = [issue(1, ['P3', 'entrada', 'marco-1'], assignee=JOHN),
                    issue(2, ['P1', 'entrada', 'marco-1'], assignee=JOHN)]
        fora = [issue(3, ['P0', 'entrada'], assignee=JOHN), issue(4, ['P0', 'futuro'], assignee=JOHN)]
        p = coleta('John', issues=no_marco, extra={ABERTAS: no_marco + fora})
        self.assertEqual([(i.numero, i.grupo) for i in esperando(p)], [(2, AGORA), (1, AGORA), (3, SEM_MARCO), (4, FUTURO)])


class TestConsertosDaRevisao(unittest.TestCase):
    def _pedidos(self, n, pessoa='John', **kw):
        pedidos = [pedido_issue(k, titulo=f'D{k} · Pergunta {k}', **kw) for k in range(10, 10 + n)]
        cs = {}
        for i in pedidos:
            cs.update(coments(i['number']))
        p = coleta(pessoa, extra={DECISAO: pedidos, ABERTAS: pedidos, **cs})
        p.hoje = date(2026, 12, 2)
        return p

    def test_recomendacao_do_pedido_nunca_e_cortada(self):
        titulo = 'D10 · ' + 'Pergunta muito comprida ' * 4
        p = coleta('John', extra={DECISAO: [pedido_issue(5, titulo=titulo)], ABERTAS: [],
                                  **coments(5)})
        celula = tabela(esperando(p))[2].split(' | ')[1]
        self.assertTrue(celula.endswith(' · opções: A, B · recomendação: A'), celula)
        self.assertIn('…', celula.split(' · opções')[0])
        self.assertLessEqual(len(celula), 80)

    def test_titulo_curto_do_pedido_fica_inteiro(self):
        celula = tabela(esperando(self._pedidos(1)))[2].split(' | ')[1]
        self.assertEqual(celula, 'Responder: D10 · Pergunta 10 · opções: A, B · recomendação: A')

    def test_pedido_do_john_atribuido_ao_arthur_nao_vira_fazer_para_o_arthur(self):
        p5 = pedido_issue(5, quem=('John',))
        p5['assignees'] = [{'login': ARTHUR}]
        p = coleta('Arthur', issues=[p5], extra={DECISAO: [p5], ABERTAS: [p5], **coments(5)})
        p.hoje = date(2026, 12, 2)
        self.assertEqual([i.atividade for i in esperando(p) if i.numero is not None], [])

    def test_contagem_do_menu_so_conta_a_tabela(self):
        alertas = [aberta(n, ['tarefa', 'P1', 'refinando']) for n in (40, 41)]
        pedidos = [pedido_issue(k, titulo=f'D{k} · P{k}') for k in range(10, 19)]
        cs = {}
        for i in pedidos:
            cs.update(coments(i['number']))
        p = coleta('Arthur', extra={DECISAO: pedidos, ABERTAS: pedidos + alertas, **cs})
        p.hoje = date(2026, 12, 2)
        p.alertas = []
        txt = renderizar(p)
        linhas = txt.splitlines()
        self.assertEqual(len([i for i in esperando(p) if i.numero is None]), 2)
        self.assertIn('ESPERANDO VOCÊ     9 itens', linhas)
        self.assertEqual(len([l for l in linhas if l.startswith('| [#')]), 8)
        self.assertIn('… e mais 1: diga "pendências"', linhas)


class TestSingularNoMenu(unittest.TestCase):
    def test_um_item_no_singular_e_varios_no_plural(self):
        um = TestTabelaNoPainel()._pedidos(1)
        dois = TestTabelaNoPainel()._pedidos(2)
        self.assertIn('ESPERANDO VOCÊ     1 item', renderizar(um).splitlines())
        self.assertIn('ESPERANDO VOCÊ     2 itens', renderizar(dois).splitlines())


# ---------- #194: coleta em duas etapas, com lotes e menos chamadas ----------
import re  # noqa: E402

from tests.esteira import cenario_coleta  # noqa: E402
from tools.esteira.cli import _pendencias  # noqa: E402

RUNS = f'{R}/actions/workflows/jogo.yml/runs?per_page=1&branch=main'
ETAPA_1 = [RUNS, f'{R}/pages', f'{R}/pulls?state=open&per_page=100', DECISAO[1], ABERTAS[1],
           f'{R}/issues?labels=aprovado-arthur&state=open&per_page=100',
           f'{R}/issues?labels=refazer&state=open&per_page=100', MARCO_PAG]  # #261: sem pronto-para-agente


def _caminhos(gh):
    return [c for _, c, _ in gh.chamadas]


def _de_pr(caminho):
    return re.search(r'/(pulls/\d+/commits|issues/(1\d\d)/comments)', caminho) is not None


class TodasNoLote(FakeGitHub):
    """Como o cliente de verdade quando todas as chamadas do lote já começaram: uma falha não
    impede as outras; levanta a primeira falha (a que não é lentidão vence) com `parcial`. A falha
    (recusa ou lentidão) de um caminho `opcionais` vem no lugar da resposta (#228)."""

    def get_varios(self, caminhos, limite=None, opcionais=()):
        if caminhos:
            self.lotes.append(list(caminhos))
        respostas_, erros = {}, {}
        for i, c in enumerate(caminhos):
            try:
                respostas_[i] = self.get(c, limite)
            except Exception as erro:
                if c in opcionais and isinstance(erro, GitHubIndisponivel):
                    respostas_[i] = erro
                    continue
                erros[i] = erro
        if erros:
            nao_lentos = [i for i in sorted(erros) if not isinstance(erros[i], GitHubLento)]
            erro = erros[nao_lentos[0] if nao_lentos else min(erros)]
            erro.parcial = respostas_
            raise erro
        return [respostas_[i] for i in range(len(caminhos))]


class TestFotografiaDaSaida(unittest.TestCase):
    def test_cenario_rico_da_a_saida_da_fotografia(self):
        esperado = (Path(__file__).parent / 'saida_cenario_coleta.txt').read_text(encoding='utf-8')
        obtido = cenario_coleta.saidas(coletar, renderizar, _pendencias, FakeGitHub)
        self.assertEqual(obtido, esperado)

    def test_regravar_grava_a_saida_atual_com_lf(self):
        self.assertTrue(hasattr(cenario_coleta, 'regravar'), 'falta cenario_coleta.regravar')
        destino = Path(tempfile.mkdtemp()) / 'fotografia.txt'
        with mock.patch.object(cenario_coleta, 'FOTOGRAFIA', destino):
            cenario_coleta.regravar()
        self.assertEqual(destino.read_bytes().decode('utf-8'),
                         cenario_coleta.saidas(coletar, renderizar, _pendencias, FakeGitHub))
        self.assertNotIn(b'\r\n', destino.read_bytes())


class TestColetaEmDuasEtapas(unittest.TestCase):
    def test_etapa_1_e_um_lote_so_com_as_issues_do_marco_e_sem_milestones(self):
        gh = FakeGitHub(respostas())
        coletar(gh, 'Arthur', False, dict(MARCO_1))
        self.assertEqual(gh.lotes[:1], [ETAPA_1])
        self.assertEqual(_caminhos(gh), ETAPA_1)
        self.assertFalse([c for c in _caminhos(gh) if 'milestone' in c])

    def test_cinquenta_prs_dois_em_homologacao_nenhum_do_john(self):
        prs = [pr(n, ['homologacao'] if n in (110, 120) else []) for n in range(100, 150)]
        extra = {DECISAO: [pedido_issue(5)], ABERTAS: [], **coments(5)}
        for n in range(100, 150):
            extra[('GET', f'{R}/pulls/{n}/commits?per_page=100')] = [commit('Arthur')]
        gh = FakeGitHub(respostas(prs=prs, extra=extra))
        p = coletar(gh, 'Arthur', False, dict(MARCO_1))
        caminhos = _caminhos(gh)
        comentarios_de_pr = [c for c in caminhos if re.search(r'/issues/1\d\d/comments', c)]
        self.assertEqual(comentarios_de_pr, [f'{R}/issues/110/comments?per_page=100',
                                             f'{R}/issues/120/comments?per_page=100'])
        self.assertEqual(len([c for c in caminhos if '/commits' in c]), 50)
        self.assertEqual(len(caminhos), 8 + 1 + 50 + 2)  # #261: a Etapa 1 tem uma lista a menos
        primeira_de_pr = next(i for i, c in enumerate(caminhos) if _de_pr(c))
        for antes in (DECISAO[1], ABERTAS[1], f'{R}/issues/5/comments?per_page=100'):
            self.assertLess(caminhos.index(antes), primeira_de_pr)
        self.assertEqual([x.numero for x, _, _ in p.pedidos], [5])
        self.assertEqual(p.homologacoes[100], [])
        self.assertIsNone(p.erro)

    def test_lotes_da_etapa_2_na_ordem_de_importancia(self):
        gh = FakeGitHub(cenario_coleta.respostas_do_cenario(), repo=REPO)
        coletar(gh, 'Arthur', False, dict(cenario_coleta.MARCO))
        tipos = [sorted({re.sub(r'\d+', 'N', c.split('?')[0].replace(R + '/', '')) for c in lote})
                 for lote in gh.lotes[1:]]
        self.assertEqual(tipos, [['issues/N/comments'],  # pedidos e decisões antigas
                                 ['pulls/N/commits'],
                                 ['issues/N/comments'],  # homologações dos PRs
                                 ['issues/N/sub_issues'],
                                 ['issues/N/events']])
        self.assertEqual(gh.lotes[1], [f'{R}/issues/{n}/comments?per_page=100' for n in (5, 6, 11)])
        self.assertEqual(gh.lotes[2], [f'{R}/pulls/{n}/commits?per_page=100' for n in (21, 22, 23, 24)])
        self.assertEqual(gh.lotes[3], [f'{R}/issues/{n}/comments?per_page=100' for n in (20, 21, 22, 24)])

    def test_pr_aberto_pela_conta_do_john_sem_chamada_de_commits(self):
        pr7 = {**pr(7), 'user': {'login': JOHN}}
        gh = FakeGitHub(respostas(prs=[pr7], extra={('GET', f'{R}/issues/7/comments?per_page=100'): [
            comentario_hom('Arthur', ARTHUR)]}))
        p = coletar(gh, 'Arthur', False, dict(MARCO_1))
        caminhos = _caminhos(gh)
        self.assertNotIn(f'{R}/pulls/7/commits?per_page=100', caminhos)
        self.assertIn(f'{R}/issues/7/comments?per_page=100', caminhos)
        self.assertEqual(p.prs[0]['_origem'], 'john')
        self.assertEqual(len(p.homologacoes[7]), 1)

    def test_pr_do_john_so_pela_marca_no_commit(self):
        gh = FakeGitHub(respostas(prs=[{**pr(7), 'user': {'login': ARTHUR}}], extra={
            ('GET', f'{R}/pulls/7/commits?per_page=100'): [commit('Claude', 'Torre\n\nFeito-por: John')],
            ('GET', f'{R}/issues/7/comments?per_page=100'): []}))
        p = coletar(gh, 'Arthur', False, dict(MARCO_1))
        caminhos = _caminhos(gh)
        self.assertEqual(p.prs[0]['_origem'], 'john')
        self.assertLess(caminhos.index(f'{R}/pulls/7/commits?per_page=100'),
                        caminhos.index(f'{R}/issues/7/comments?per_page=100'))
        self.assertIn('Revisar PR do John', montar_menu(p))

    def test_pr_sem_etiqueta_de_homologacao_fica_sem_chamada_de_comentarios(self):
        for etiqueta in ('homologacao', 'homologado', 'aprovado-arthur', 'refazer'):
            with self.subTest(etiqueta=etiqueta):
                gh = FakeGitHub(respostas(prs=[pr(7, [etiqueta]), pr(8)], extra={
                    ('GET', f'{R}/pulls/7/commits?per_page=100'): [commit('Arthur')],
                    ('GET', f'{R}/pulls/8/commits?per_page=100'): [commit('Arthur')]}))
                p = coletar(gh, 'Arthur', False, dict(MARCO_1))
                caminhos = _caminhos(gh)
                self.assertIn(f'{R}/issues/7/comments?per_page=100', caminhos)
                self.assertNotIn(f'{R}/issues/8/comments?per_page=100', caminhos)
                self.assertEqual(p.homologacoes[8], [])

    def test_abertas_preenchidas_mesmo_com_o_lote_de_sub_issues_lento(self):
        h = aberta(4, ['historia', 'P1', 'refinando'])
        p = coleta(extra={ABERTAS: [h], ('GET', f'{R}/issues/4/sub_issues?per_page=100'):
                          GitHubLento('GitHub lento; tente de novo')})
        self.assertEqual([i['number'] for i in p.abertas], [4])
        self.assertEqual(p.problemas, [])
        self.assertIsNone(p.erro)

    def test_lista_de_prs_lenta_vira_erro_e_mostra_o_que_ja_tem(self):
        d = issue(9, ['refinando', 'marco-1'])
        gh = TodasNoLote(respostas(issues=[d], run={'conclusion': 'failure'}, pages={'html_url': 'https://site'},
                                   extra={('GET', f'{R}/pulls?state=open&per_page=100'): GitHubLento('GitHub lento; tente de novo')}))
        p = coletar(gh, 'Arthur', False, dict(MARCO_1))
        self.assertEqual(p.erro, 'GitHub lento; tente de novo')
        self.assertEqual(p.ultimo_build, {'conclusion': 'failure'})
        self.assertEqual(p.link_dia, 'https://site')
        self.assertEqual([i['number'] for i in p.issues_marco], [9])
        self.assertEqual(p.prs, [])

    def test_refazer_busca_os_comentarios_que_o_lote_de_homologacoes_nao_trouxe(self):
        class LentoNaPrimeira(FakeGitHub):
            """Os comentários do #7 ficam lentos só na primeira vez (lote das homologações)."""
            def __init__(self, *a, **kw):
                super().__init__(*a, **kw)
                self._vistos: set[str] = set()

            def _chamar(self, metodo, caminho, dados=None):
                if caminho.endswith('/issues/7/comments?per_page=100') and caminho not in self._vistos:
                    self._vistos.add(caminho)
                    self.chamadas.append((metodo, caminho, dados))
                    raise GitHubLento('GitHub lento; tente de novo')
                return super()._chamar(metodo, caminho, dados)
        pr7 = pr(7, ['refazer'])
        for comentarios, alerta in (([comentario_hom('John', JOHN, veredito='nao')], []),
                                    ([], ['Label refazer no #7 foi colocado por Johnmaycon15 e será ignorado'])):
            with self.subTest(comentarios=bool(comentarios)):
                gh = LentoNaPrimeira(respostas(prs=[pr7], extra={
                    **PR_JOHN, **com_label('refazer', [pr7]), **eventos(7, ('refazer', JOHN)),
                    ('GET', f'{R}/issues/7/comments?per_page=100'): comentarios}))
                p = coletar(gh, 'Arthur', False, dict(MARCO_1))
                self.assertEqual(p.faltou, ['homologações dos PRs'])
                self.assertNotIn(7, p.homologacoes)
                self.assertEqual(_caminhos(gh).count(f'{R}/issues/7/comments?per_page=100'), 2)
                self.assertEqual(p.alertas, alerta)


class PrazoAcabaEm(FakeGitHub):
    """O prazo acaba na primeira chamada que contém `marca`: ela e todas as seguintes ficam lentas."""

    def __init__(self, marca, *a, **kw):
        super().__init__(*a, **kw)
        self.marca, self.acabou = marca, False

    def _chamar(self, metodo, caminho, dados=None):
        self.acabou = self.acabou or self.marca in caminho
        if self.acabou:
            self.chamadas.append((metodo, caminho, dados))
            raise GitHubLento('GitHub lento; tente de novo')
        return super()._chamar(metodo, caminho, dados)




class TestOAvisoDizOQueFaltou(unittest.TestCase):
    def _coleta(self, marca, pessoa='Arthur'):
        gh = PrazoAcabaEm(marca, cenario_coleta.respostas_do_cenario(), repo=REPO)
        p = coletar(gh, pessoa, False, dict(cenario_coleta.MARCO))
        p.hoje = cenario_coleta.HOJE
        return p

    def test_prazo_acabando_em_cada_lote(self):
        for k, marca in enumerate(('/issues/5/comments', '/commits', '/issues/20/comments', '/sub_issues',
                                   '/events')):
            with self.subTest(lote=LOTES_DA_ETAPA_2[k]):
                p = self._coleta(marca)
                self.assertIsNone(p.erro)
                self.assertEqual(p.faltou, list(LOTES_DA_ETAPA_2[k:]))
                self.assertEqual(len(p.abertas), 12)
                self.assertEqual(p.ultimo_build['conclusion'], 'failure')
                txt = renderizar(p)
                self.assertIn('ALERTA             Coleta incompleta (GitHub lento): ficou de fora '
                              + ', '.join(LOTES_DA_ETAPA_2[k:]), txt)
                self.assertNotIn('Validação incompleta', txt)
                if k >= 1:  # os lotes anteriores continuam preenchidos
                    self.assertEqual([x.numero for x, _, _ in p.pedidos], [5, 6])
                    self.assertIn('Pedido parado: #6', txt)
                    self.assertIn('Responder: D6', _pendencias(p))
                if k >= 2:
                    self.assertEqual([pr.get('_origem') for pr in p.prs], ['john', 'john', 'agente', 'arthur', 'arthur'])
                if k >= 3:
                    self.assertIn('Ignorei 1 comentário(s) de conta fora da equipe no #22', p.alertas)
                if k >= 4:
                    self.assertIn('#30 Soltinha do John: Tarefa sem história-pai', txt)

    def test_prazo_de_verdade_acabando_no_lote_de_commits(self):
        from tools.esteira.github import GitHub
        respostas_ = cenario_coleta.respostas_do_cenario()
        agora = [0.0]

        def executar(args, entrada, limite):
            agora[0] += 1  # cada chamada demora 1 s
            r = respostas_.get(('GET', args[4]))
            return 0, json.dumps(r)
        # Etapa 1 (9, com as issues do marco) + pedidos (3) = 12 s; o prazo acaba no meio dos commits
        gh = GitHub(REPO, executar, timeout=10, prazo=13.5, relogio=lambda: agora[0])
        with mock.patch('tools.esteira.github.CHAMADAS_EM_PARALELO', 1):
            p = coletar(gh, 'Arthur', False, dict(cenario_coleta.MARCO))
        p.hoje = cenario_coleta.HOJE
        self.assertIsNone(p.erro)
        self.assertEqual(p.faltou, list(LOTES_DA_ETAPA_2[1:]))
        self.assertEqual([x.numero for x, _, _ in p.pedidos], [5, 6])
        self.assertEqual(len(p.abertas), 12)
        self.assertIn('Coleta incompleta (GitHub lento): ficou de fora origem dos PRs, homologações dos PRs, '
                      'estrutura das issues, alertas de etiquetas', renderizar(p))

    def test_sem_falta_nenhum_aviso(self):
        p = self._coleta('nada-com-isso')
        self.assertEqual(p.faltou, [])
        for txt in (renderizar(p), _pendencias(p)):
            self.assertNotIn('incompleta', txt)

    def test_indisponivel_que_nao_e_lentidao_continua_como_erro(self):
        r = cenario_coleta.respostas_do_cenario()
        r[('GET', f'{R}/pulls/22/commits?per_page=100')] = GitHubIndisponivel('gh: HTTP 500')
        p = coletar(FakeGitHub(r, repo=REPO), 'Arthur', False, dict(cenario_coleta.MARCO))
        self.assertEqual(p.erro, 'gh: HTTP 500')
        self.assertEqual(p.faltou, [])
        txt = renderizar(p)
        self.assertIn('ALERTA             GitHub indisponível (gh: HTTP 500); mostrando só o que está salvo aqui', txt)
        self.assertNotIn('Coleta incompleta', txt)

    def test_lista_de_decisoes_lenta_na_etapa_1(self):
        r = cenario_coleta.respostas_do_cenario()
        r[DECISAO] = GitHubLento('GitHub lento; tente de novo')  # o FakeGitHub, em série, para aí o lote
        p = coletar(FakeGitHub(r, repo=REPO), 'Arthur', False, dict(cenario_coleta.MARCO))
        self.assertIsNone(p.erro)
        # na ordem de importância, não na ordem em que foram anotados (abertas e etiquetas vêm antes)
        self.assertEqual(p.faltou, ['pedidos de resposta', 'issues do marco', 'issues abertas',
                                    'estrutura das issues', 'alertas de etiquetas'])
        self.assertEqual(p.ultimo_build['conclusion'], 'failure')
        self.assertEqual((p.issues_marco, len(p.prs), p.abertas, p.pedidos), ([], 5, [], []))
        self.assertIn('Coleta incompleta (GitHub lento): ficou de fora pedidos de resposta, issues do marco, '
                      'issues abertas, estrutura das issues, alertas de etiquetas', renderizar(p))

    def test_lista_de_decisoes_lenta_com_as_outras_ja_comecadas(self):
        r = cenario_coleta.respostas_do_cenario()
        r[DECISAO] = GitHubLento('GitHub lento; tente de novo')
        p = coletar(TodasNoLote(r, repo=REPO), 'Arthur', False, dict(cenario_coleta.MARCO))
        self.assertIsNone(p.erro)
        self.assertEqual(p.faltou, ['pedidos de resposta'])
        self.assertEqual((len(p.issues_marco), len(p.prs), len(p.abertas), p.pedidos), (7, 5, 12, []))


def _com_resumo(i, total):
    """A issue como a lista REST a traz: com `sub_issues_summary.total` (None: sem o campo)."""
    if total is not None:
        i = {**i, 'sub_issues_summary': {'total': total, 'completed': 0, 'percent_completed': 0}}
    return i


class TestCorteDasSubIssues(unittest.TestCase):
    """#194: só pede `sub_issues` do épico ou história que tem sub-issues (ou que não diz)."""

    def _coleta(self, totais):
        epico = _com_resumo(aberta(31, ['epico', 'P1', 'refinando']), totais[0])
        historia = _com_resumo(aberta(10, ['historia', 'P1', 'tam-M', 'refinando']), totais[1])
        vazia = _com_resumo(aberta(32, ['historia', 'P2', 'tam-P', 'refinando']), totais[2])
        tarefa = aberta(40, ['tarefa', 'P1', 'refinando'])
        gh = FakeGitHub(respostas(extra={ABERTAS: [epico, historia, vazia, tarefa], **subs(31, 10), **subs(10, 40),
                                         **subs(32)}))
        p = coletar(gh, 'Arthur', False, dict(MARCO_1))
        return p, [c for c in _caminhos(gh) if '/sub_issues' in c]

    def test_total_zero_nao_chama(self):
        _, chamadas = self._coleta((1, 1, 0))
        self.assertNotIn(f'{R}/issues/32/sub_issues?per_page=100', chamadas)
        self.assertEqual(len(chamadas), 2)

    def test_total_maior_que_zero_chama(self):
        _, chamadas = self._coleta((1, 1, 0))
        self.assertEqual(chamadas, [f'{R}/issues/31/sub_issues?per_page=100', f'{R}/issues/10/sub_issues?per_page=100'])

    def test_sem_o_campo_chama_como_antes(self):
        _, chamadas = self._coleta((None, None, None))
        self.assertEqual(len(chamadas), 3)
        _, chamadas = self._coleta((1, None, 0))
        self.assertEqual(chamadas, [f'{R}/issues/31/sub_issues?per_page=100', f'{R}/issues/10/sub_issues?per_page=100'])

    def test_mapa_de_pais_e_problemas_iguais_nos_tres_casos(self):
        resultados = []
        for totais in ((None, None, None), (1, 1, 0), (1, None, 0)):
            p, _ = self._coleta(totais)
            resultados.append((p.pais, [(q.numero, q.texto) for q in p.problemas], p.faltou))
        self.assertEqual(resultados[0][0], {10: 31, 40: 10})
        self.assertEqual(resultados[1], resultados[0])
        self.assertEqual(resultados[2], resultados[0])


# ---------- #194, rodada de consertos: paginação e issues do marco lentas ----------
from tools.esteira.painel import (ESTRUTURA, ISSUES_ABERTAS, ISSUES_DO_MARCO, ORIGEM,  # noqa: E402
                                  O_QUE_PODE_FALTAR, PEDIDOS, PRS_ABERTOS, ALERTAS_DE_ETIQUETAS)


def pagina(caminho, n):
    return ('GET', f'{caminho}&page={n}')


def _issues(n, inicio=1000):
    return [aberta(k) for k in range(inicio, inicio + n)]


class TestPaginacao(unittest.TestCase):
    def _coleta(self, extra, pessoa='Arthur', issues=()):
        gh = FakeGitHub(respostas(issues=issues, extra=extra))
        return coletar(gh, pessoa, False, dict(MARCO_1)), _caminhos(gh)

    def test_lista_com_100_itens_busca_a_pagina_2(self):
        p, cs = self._coleta({ABERTAS: _issues(100), pagina(ABERTAS[1], 2): [aberta(7)]})
        self.assertIn(pagina(ABERTAS[1], 2)[1], cs)
        self.assertNotIn(pagina(ABERTAS[1], 3)[1], cs)
        self.assertEqual(len(p.abertas), 101)
        self.assertEqual(p.faltou, [])

    def test_lista_com_99_itens_nao_busca(self):
        p, cs = self._coleta({ABERTAS: _issues(99)})
        self.assertFalse([c for c in cs if '&page=' in c])
        self.assertEqual(len(p.abertas), 99)

    def test_pagina_2_vazia_para_e_cheia_segue(self):
        _, cs = self._coleta({ABERTAS: _issues(100), pagina(ABERTAS[1], 2): []})
        self.assertEqual([c for c in cs if '&page=' in c], [pagina(ABERTAS[1], 2)[1]])
        p, cs = self._coleta({ABERTAS: _issues(100), pagina(ABERTAS[1], 2): _issues(100, 2000),
                              pagina(ABERTAS[1], 3): _issues(1, 3000)})
        self.assertEqual([c for c in cs if '&page=' in c], [pagina(ABERTAS[1], k)[1] for k in (2, 3)])
        self.assertEqual(len(p.abertas), 201)

    def test_todas_as_listas_de_100_sao_paginadas(self):
        prs = f'{R}/pulls?state=open&per_page=100'
        casos = {
            'PRs': ({('GET', prs): [pr(n) for n in range(1000, 1100)], pagina(prs, 2): [pr(7)]},
                    lambda p: len(p.prs) == 101),
            'marco': ({('GET', MARCO_PAG): _issues(100), pagina(MARCO_PAG, 2): [issue(7), {**issue(8), 'pull_request': {}}]},
                      lambda p: len(p.issues_marco) == 101),
            'decisao': ({DECISAO: _issues(100), pagina(DECISAO[1], 2): [pedido_issue(5)], **coments(5)},
                        lambda p: [x.numero for x, _, _ in p.pedidos] == [5]),
            'etiqueta': ({**com_label('aprovado-arthur', _issues(100)),
                          pagina(f'{R}/issues?labels=aprovado-arthur&state=open&per_page=100', 2): [issue(9)],
                          **eventos(9, ('aprovado-arthur', JOHN))},
                         lambda p: 'Label aprovado-arthur no #9 foi colocado por Johnmaycon15 e será ignorado'
                         in p.alertas),
        }
        for nome, (extra, confere) in casos.items():
            with self.subTest(lista=nome):
                p, cs = self._coleta(extra)
                self.assertEqual(len([c for c in cs if c.endswith('&page=2')]), 1)
                self.assertTrue(confere(p))
                self.assertEqual(p.faltou, [])

    def test_issue_so_da_pagina_2_entra_nas_abertas_no_mapa_de_pais_e_nas_atribuidas(self):
        pagina_1 = _issues(55) + [{**pr(n), 'pull_request': {}} for n in range(2000, 2045)]
        epico = _com_resumo(aberta(57, ['epico', 'P1', 'refinando']), 1)
        historia = _com_resumo(aberta(58, ['historia', 'P1', 'tam-M', 'refinando']), 0)
        minha = aberta(59, ['entrada'], assignee=ARTHUR, titulo='Só na página 2')
        p, cs = self._coleta({ABERTAS: pagina_1, pagina(ABERTAS[1], 2): [epico, historia, minha], **subs(57, 58)})
        self.assertEqual(len(p.abertas), 58)
        self.assertEqual(p.pais, {58: 57})
        self.assertIn('Fazer: #59 Só na página 2', [i.texto for i in esperando(p)])
        # o corte das sub_issues vale para quem veio da página 2
        self.assertIn(f'{R}/issues/57/sub_issues?per_page=100', cs)
        self.assertNotIn(f'{R}/issues/58/sub_issues?per_page=100', cs)

    def _pr_com_150_commits(self, pagina_2):
        commits = f'{R}/pulls/7/commits?per_page=100'
        return {('GET', f'{R}/pulls?state=open&per_page=100'): [{**pr(7), 'user': {'login': ARTHUR}}],
                ('GET', commits): [commit('ravin') for _ in range(100)],
                pagina(commits, 2): pagina_2,
                ('GET', f'{R}/issues/7/comments?per_page=100'): []}

    def test_origem_enxerga_o_john_na_segunda_pagina_dos_commits(self):
        """#261: o PR do marco passa de 100 commits; o `Feito-por: John` pode estar na página 2."""
        segunda = [commit('ravin') for _ in range(49)] + [commit('Claude', 'Ouro +30%\n\nFeito-por: John')]
        p, cs = self._coleta(self._pr_com_150_commits(segunda))
        self.assertIn(f'{R}/pulls/7/commits?per_page=100&page=2', cs)
        self.assertEqual(p.prs[0]['_origem'], 'john')
        self.assertEqual(p.faltou, [])

    def test_commits_da_segunda_pagina_lentos_deixam_a_origem_de_fora(self):
        p, _ = self._coleta(self._pr_com_150_commits(GitHubLento('GitHub lento; tente de novo')))
        self.assertIsNone(p.erro)
        self.assertNotIn('_origem', p.prs[0])
        self.assertIn(ORIGEM, p.faltou)

    def test_lista_de_commits_incompleta_e_do_john(self):
        """#261: o GitHub lista só 250 commits; se o último lido não é a cabeça do PR, a origem é 'john'."""
        commits = f'{R}/pulls/7/commits?per_page=100'
        def cs(inicio, n):
            return [{**commit('ravin'), 'sha': f'c{k}'} for k in range(inicio, inicio + n)]
        extra = {('GET', f'{R}/pulls?state=open&per_page=100'): [{**pr(7, sha='c299'), 'user': {'login': ARTHUR}}],
                 ('GET', commits): cs(0, 100), pagina(commits, 2): cs(100, 100), pagina(commits, 3): cs(200, 50),
                 ('GET', f'{R}/issues/7/comments?per_page=100'): []}
        p, _ = self._coleta(extra)
        self.assertEqual(p.prs[0]['_origem'], 'john')
        # controle: a cabeça é o último lido
        extra[('GET', f'{R}/pulls?state=open&per_page=100')] = [{**pr(7, sha='c249'), 'user': {'login': ARTHUR}}]
        p, _ = self._coleta(extra)
        self.assertEqual(p.prs[0]['_origem'], 'arthur')

    def test_painel_usa_as_constantes_de_paginacao_do_github(self):
        import ast
        import inspect
        from tools.esteira import github, painel
        definidas = {alvo.id for no in ast.walk(ast.parse(inspect.getsource(painel))) if isinstance(no, ast.Assign)
                     for alvo in no.targets if isinstance(alvo, ast.Name)}
        self.assertFalse({'POR_PAGINA', 'TETO_DE_PAGINAS'} & definidas)
        self.assertEqual((painel.POR_PAGINA, painel.TETO_DE_PAGINAS), (github.POR_PAGINA, github.TETO_DE_PAGINAS))

    def test_pagina_seguinte_lenta_fica_o_que_ja_veio(self):
        p, _ = self._coleta({ABERTAS: _issues(100), pagina(ABERTAS[1], 2): GitHubLento('GitHub lento; tente de novo')})
        self.assertIsNone(p.erro)
        self.assertEqual(len(p.abertas), 100)
        self.assertEqual(p.faltou, [ISSUES_ABERTAS, ESTRUTURA])
        self.assertIn('Coleta incompleta (GitHub lento): ficou de fora issues abertas, estrutura das issues',
                      renderizar(p))


class TestIssuesDoMarcoLentas(unittest.TestCase):
    def test_lenta_entra_no_que_faltou_e_o_resto_segue(self):
        p5 = pedido_issue(5)
        for classe in (FakeGitHub, TodasNoLote):
            with self.subTest(cliente=classe.__name__):
                gh = classe(respostas(prs=[pr(7, ['homologacao'])], pages={'html_url': 'https://site'}, extra={
                    ('GET', MARCO_PAG): GitHubLento('GitHub lento; tente de novo'), DECISAO: [p5], ABERTAS: [p5],
                    ('GET', f'{R}/pulls/7/commits?per_page=100'): [commit('Arthur')],
                    ('GET', f'{R}/issues/7/comments?per_page=100'): [], **coments(5)}))
                p = coletar(gh, 'Arthur', False, dict(MARCO_1))
                self.assertIsNone(p.erro)
                self.assertEqual(p.faltou, [ISSUES_DO_MARCO])
                self.assertEqual(p.issues_marco, [])
                self.assertEqual(p.link_dia, 'https://site')
                self.assertEqual([x['number'] for x in p.prs], [7])
                self.assertEqual([x['number'] for x in p.abertas], [5])
                self.assertEqual([x.numero for x, _, _ in p.pedidos], [5])
                txt = renderizar(p)
                self.assertIn('Coleta incompleta (GitHub lento): ficou de fora issues do marco', txt)
                self.assertEqual(txt.splitlines()[0], 'Olá, Arthur · Marco 1 · Núcleo')
                self.assertNotIn('ANDAMENTO', txt)

    def test_issues_do_marco_nao_sao_essenciais(self):
        from tools.esteira.painel import _ESSENCIAIS
        self.assertNotIn('marco', _ESSENCIAIS)
        self.assertNotIn('marcos', _ESSENCIAIS)
        self.assertEqual(ISSUES_DO_MARCO, 'issues do marco')

    def test_erro_que_nao_e_lentidao_guarda_as_abertas_e_nao_os_prs(self):
        gh = FakeGitHub(respostas(prs=[pr(7)], extra={
            ('GET', MARCO_PAG): GitHubIndisponivel('gh: HTTP 500'), ABERTAS: [aberta(4)]}))
        p = coletar(gh, 'Arthur', False, dict(MARCO_1))
        self.assertEqual(p.erro, 'gh: HTTP 500')
        self.assertEqual(p.prs, [])  # sem a origem, um PR do John pareceria do agente
        self.assertEqual([x['number'] for x in p.abertas], [4])
        self.assertEqual(p.issues_marco, [])

    def test_coleta_caida_nao_mostra_pr_do_john_como_homologar(self):
        gh = TodasNoLote(respostas(prs=[pr(7, ['homologacao'])], extra={
            **PR_JOHN, DECISAO: GitHubIndisponivel('gh: HTTP 500'), ABERTAS: [aberta(4)]}))
        p = coletar(gh, 'Arthur', False, dict(MARCO_1))
        self.assertEqual(p.erro, 'gh: HTTP 500')
        self.assertFalse([i for i in esperando(p) if i.numero == 7])

    def test_erro_que_nao_e_lentidao_guarda_as_issues_do_marco_que_vieram(self):
        h = issue(9, ['historia', 'marco-1'], state='closed')
        gh = TodasNoLote(respostas(issues=[h, issue(10, ['historia', 'marco-1'])], prs=[pr(7)], extra={
            DECISAO: GitHubIndisponivel('gh: HTTP 500'), ABERTAS: [aberta(4)]}))
        p = coletar(gh, 'Arthur', False, dict(MARCO_1))
        self.assertEqual(p.erro, 'gh: HTTP 500')
        self.assertEqual([x['number'] for x in p.issues_marco], [9, 10])
        self.assertEqual(p.prs, [])
        self.assertEqual([x['number'] for x in p.abertas], [4])
        self.assertIn('ANDAMENTO          1 de 2 histórias do Marco 1 entregues · 1 homologada', renderizar(p).splitlines())

    def test_erro_depois_da_etapa_1_guarda_as_issues_do_marco(self):
        r = cenario_coleta.respostas_do_cenario()
        r[('GET', f'{R}/pulls/22/commits?per_page=100')] = GitHubIndisponivel('gh: HTTP 500')
        p = coletar(FakeGitHub(r, repo=REPO), 'Arthur', False, dict(cenario_coleta.MARCO))
        self.assertEqual(p.erro, 'gh: HTTP 500')
        self.assertEqual(len(p.issues_marco), 7)  # sem o PR que a consulta por etiqueta traz

    def test_os_nomes_do_que_pode_faltar(self):
        self.assertEqual(O_QUE_PODE_FALTAR, (PEDIDOS, ISSUES_DO_MARCO, ISSUES_ABERTAS, PRS_ABERTOS) + LOTES_DA_ETAPA_2[1:])
        self.assertEqual((ESTRUTURA, ALERTAS_DE_ETIQUETAS), LOTES_DA_ETAPA_2[3:])


class TestConsultaDoMarco(unittest.TestCase):
    def test_sem_etiqueta_valida_nao_consulta(self):
        for marco in ({}, {'Marco': '1 · Núcleo'}, {'Marco': '1 · Núcleo', 'Etiqueta': 'marco-7'},
                      {'Marco': '1 · Núcleo', 'Etiqueta': 'refinando'}):
            with self.subTest(marco=marco):
                gh = FakeGitHub(respostas(issues=[issue(1, ['marco-1'])]))
                p = coletar(gh, 'Arthur', False, marco)
                self.assertNotIn(MARCO_PAG, _caminhos(gh))
                self.assertFalse([c for c in _caminhos(gh) if 'labels=marco-' in c or 'milestone' in c])
                self.assertEqual(p.issues_marco, [])
                self.assertEqual(p.faltou, [])
                self.assertIsNone(p.erro)

    def test_outra_etiqueta_de_marco_consulta_a_dela(self):
        gh = FakeGitHub(respostas())
        coletar(gh, 'Arthur', False, {'Marco': '2 · Eras', 'Etiqueta': 'marco-2'})
        self.assertIn(f'{R}/issues?labels=marco-2&state=all&per_page=100', gh.lotes[0])


class TestEsperandoOlhaTodasAsAbertas(unittest.TestCase):
    CORPO = '## Critérios de aceite\n- [ ] x\n'

    # #261: estes dois usavam o item "Autorizar", que saiu; a história atribuída ao Arthur (Fazer)
    # mostra o mesmo: as abertas sem marco entram, e a do marco que também vem nas abertas não repete
    def test_historia_refinada_sem_marco_aparece(self):
        h = aberta(9, ['historia', 'P1', 'tam-M', 'refinando'], assignee=ARTHUR)
        h['body'] = self.CORPO
        p = coleta('Arthur', issues=[], extra={ABERTAS: [h], **subs(9)})
        self.assertEqual([(i.atividade, i.onde, i.grupo) for i in esperando(p) if i.numero == 9],
                         [('Fazer: Issue 9', 'Sem marco · refinando', SEM_MARCO)])

    def test_issue_do_marco_e_das_abertas_nao_repete(self):
        h = aberta(9, ['historia', 'P1', 'tam-M', 'refinando', 'marco-1'], assignee=ARTHUR)
        h['body'] = self.CORPO
        p = coleta('Arthur', issues=[h], extra={ABERTAS: [dict(h)], **subs(9)})
        self.assertEqual([i.atividade for i in esperando(p) if i.numero == 9], ['Fazer: Issue 9'])

    def test_decisao_sem_marco_citando_o_arthur_aparece_em_decidir(self):
        d = aberta(6, ['decisao'])
        p = coleta('Arthur', issues=[], extra={ABERTAS: [d], DECISAO: [d], **coments(
            6, {'body': '@arthurfjadecastro qual?', 'user': {'login': 'x'}})})
        self.assertEqual([(i.atividade, i.onde) for i in esperando(p) if i.numero == 6],
                         [('Decidir: Issue 6', 'Sem marco')])


class TestMuitosPRsComPrazoCurto(unittest.TestCase):
    """Critério da #194: com 50 PRs abertos e prazo curto, pedidos e issues abertas chegam e o aviso
    diz o que ficou de fora."""

    def test_cinquenta_prs_e_prazo_curto(self):
        from tools.esteira.github import GitHub
        p5 = pedido_issue(5)
        abertas = [p5, aberta(8, ['tarefa', 'P1', 'refinando'], assignee=ARTHUR, titulo='Minha tarefa'),
                   aberta(9, ['epico', 'P1', 'refinando'])]
        prs = [pr(n, ['homologacao'] if n in (110, 120) else []) for n in range(100, 150)]
        # todos os lotes têm o que buscar: commits, homologações (2), sub-issues (#9) e eventos (#120)
        dados = respostas(prs=prs, extra={DECISAO: [p5], ABERTAS: abertas, **coments(5),
                                          **com_label('aprovado-arthur', [prs[20]])})
        agora = [0.0]

        def executar(args, entrada, limite):
            agora[0] += 1  # cada chamada demora 1 s
            return 0, json.dumps(dados.get(('GET', args[4])))
        # 9 listas (com as issues do marco) + comentários do pedido = 10 s; o prazo acaba nos commits dos 50 PRs
        gh = GitHub(REPO, executar, timeout=10, prazo=20, relogio=lambda: agora[0])
        with mock.patch('tools.esteira.github.CHAMADAS_EM_PARALELO', 1):
            p = coletar(gh, 'Arthur', False, dict(MARCO_1))
        p.hoje = date(2026, 12, 2)
        self.assertIsNone(p.erro)
        self.assertEqual(len(p.prs), 50)
        self.assertEqual([x.numero for x, _, _ in p.pedidos], [5])
        self.assertEqual([i['number'] for i in p.abertas], [5, 8, 9])
        self.assertEqual(p.faltou, list(LOTES_DA_ETAPA_2[1:]))
        txt = renderizar(p)
        self.assertIn('Coleta incompleta (GitHub lento): ficou de fora ' + ', '.join(LOTES_DA_ETAPA_2[1:]), txt)
        self.assertIn('Responder: D11 · Versão do Godot', txt)
        self.assertIn('Fazer: Minha tarefa', txt)
        self.assertNotIn('GitHub indisponível', txt)


# ---------- #194, ajustes finais: limite das listas e teto de páginas ----------
from tools.esteira.painel import LIMITE_DE_LISTA, TETO_DE_PAGINAS  # noqa: E402


class TestAjustesFinais(unittest.TestCase):
    def test_listas_usam_o_limite_de_lista_e_itens_o_normal(self):
        self.assertEqual(LIMITE_DE_LISTA, 25)
        prs = [pr(7, ['homologacao'])]
        h = aberta(4, ['historia', 'P1', 'tam-M', 'refinando'])
        gh = FakeGitHub(respostas(prs=prs, issues=[issue(3)], extra={
            ABERTAS: [h] + _issues(99), pagina(ABERTAS[1], 2): [], **com_label('refazer', [h]),
            **eventos(4, ('refazer', ARTHUR)), DECISAO: [pedido_issue(5)], **coments(5), **subs(4)}))
        coletar(gh, 'Arthur', False, dict(MARCO_1))
        listas = ETAPA_1 + [pagina(ABERTAS[1], 2)[1]]
        self.assertEqual({c: gh.limites[c] for c in listas}, {c: LIMITE_DE_LISTA for c in listas})
        itens = [c for c in gh.limites if c not in listas]
        self.assertEqual(sorted(re.sub(r'\d+', 'N', c.split('?')[0].replace(R + '/', '')) for c in itens),
                         ['issues/N/comments', 'issues/N/comments', 'issues/N/events', 'issues/N/sub_issues',
                          'pulls/N/commits'])
        self.assertEqual({gh.limites[c] for c in itens}, {None})

    def test_lista_que_sempre_vem_cheia_para_no_teto(self):
        self.assertEqual(TETO_DE_PAGINAS, 20)

        class SempreCheia(FakeGitHub):
            """Página sempre cheia; depois da 30ª, vazia, só para o teste não travar se faltar o teto."""
            def _chamar(self, metodo, caminho, dados=None):
                if caminho.startswith(ABERTAS[1]):
                    self.chamadas.append((metodo, caminho, dados))
                    numero = int(caminho.split('&page=')[1]) if '&page=' in caminho else 1
                    return [{'number': n, 'state': 'open', 'labels': []} for n in range(100)] if numero <= 30 else []
                return super()._chamar(metodo, caminho, dados)
        gh = SempreCheia(respostas())
        p = coletar(gh, 'Arthur', False, dict(MARCO_1))
        paginas = [c for c in _caminhos(gh) if c.startswith(ABERTAS[1] + '&page=')]
        self.assertEqual(paginas, [pagina(ABERTAS[1], n)[1] for n in range(2, TETO_DE_PAGINAS + 1)])
        self.assertEqual(len(p.abertas), 100)  # as páginas repetem as mesmas 100 issues: entram uma vez
        self.assertEqual(p.faltou, [ISSUES_ABERTAS, ESTRUTURA])
        self.assertIn('Coleta incompleta (GitHub lento): ficou de fora issues abertas, estrutura das issues',
                      renderizar(p))


# ---------- #194, revisão dirigida: estrutura só com a lista inteira; sem repetidos entre páginas ----------
class TestRevisaoDirigida(unittest.TestCase):
    TAREFA_SOLTA = ['tarefa', 'P1', 'refinando']  # sem pai: daria "Tarefa sem história-pai"

    def test_pagina_2_lenta_nao_valida_a_estrutura(self):
        soltas = [aberta(n, self.TAREFA_SOLTA) for n in range(1000, 1100)]
        gh = FakeGitHub(respostas(extra={ABERTAS: soltas,
                                         pagina(ABERTAS[1], 2): GitHubLento('GitHub lento; tente de novo')}))
        p = coletar(gh, 'Arthur', False, dict(MARCO_1))
        self.assertEqual(p.problemas, [])
        self.assertEqual(alertas_de_problemas(p, com_leves=True), [])
        self.assertEqual(p.faltou, [ISSUES_ABERTAS, ESTRUTURA])
        txt = renderizar(p)
        self.assertIn('Coleta incompleta (GitHub lento): ficou de fora issues abertas, estrutura das issues', txt)
        self.assertNotIn('Tarefa sem história-pai', txt)

    def test_teto_de_paginas_nao_valida_a_estrutura(self):
        class SempreCheia(FakeGitHub):
            def _chamar(self, metodo, caminho, dados=None):
                if caminho.startswith(ABERTAS[1]):
                    self.chamadas.append((metodo, caminho, dados))
                    numero = int(caminho.split('&page=')[1]) if '&page=' in caminho else 1
                    base_ = 100 * numero  # números novos a cada página
                    return [aberta(n, TestRevisaoDirigida.TAREFA_SOLTA) for n in range(base_, base_ + 100)]
                return super()._chamar(metodo, caminho, dados)
        p = coletar(SempreCheia(respostas()), 'Arthur', False, dict(MARCO_1))
        self.assertEqual(len(p.abertas), 100 * TETO_DE_PAGINAS)
        self.assertEqual(p.problemas, [])
        self.assertEqual(p.faltou, [ISSUES_ABERTAS, ESTRUTURA])
        self.assertNotIn('Tarefa sem história-pai', renderizar(p))

    def test_lista_inteira_continua_validada(self):
        soltas = [aberta(n, self.TAREFA_SOLTA) for n in range(1000, 1100)]
        p = coletar(FakeGitHub(respostas(extra={ABERTAS: soltas, pagina(ABERTAS[1], 2): [aberta(7, ['entrada'])]})),
                    'Arthur', False, dict(MARCO_1))
        self.assertEqual(p.faltou, [])
        self.assertEqual(len(p.problemas), 100)

    def test_mesma_issue_na_pagina_1_e_na_2_aparece_uma_vez(self):
        pagina_1 = _issues(100)
        p = coletar(FakeGitHub(respostas(extra={ABERTAS: pagina_1, pagina(ABERTAS[1], 2): [pagina_1[-1], aberta(7)]})),
                    'Arthur', False, dict(MARCO_1))
        numeros = [i['number'] for i in p.abertas]
        self.assertEqual(len(numeros), 101)
        self.assertEqual(numeros.count(pagina_1[-1]['number']), 1)

    def test_sem_repetidos_vale_para_as_outras_listas(self):
        prs = [pr(n) for n in range(1000, 1100)]
        caminho = f'{R}/pulls?state=open&per_page=100'
        p = coletar(FakeGitHub(respostas(extra={('GET', caminho): prs, pagina(caminho, 2): [prs[0], pr(7)]})),
                    'Arthur', False, dict(MARCO_1))
        self.assertEqual(sorted(x['number'] for x in p.prs), [7] + list(range(1000, 1100)))


# ---------- #228: na nuvem, o proxy recusa a consulta das páginas de teste ----------
from tools.esteira import github as github_mod  # noqa: E402
from tools.esteira.github import CODIGO_LENTO, LENTO, GitHub  # noqa: E402

PAGES = ('GET', f'{R}/pages')
PRS = ('GET', f'{R}/pulls?state=open&per_page=100')
RECUSA = 'gh: Resource not accessible by integration (HTTP 403)'
LINHA_DO_LINK = 'NOVO PARA TESTAR   https://site'
AVISO_DO_LINK = 'ALERTA             Link de teste não pôde ser buscado'


class GhDeVerdade:
    """Monta o `GitHub` de verdade com o `gh` trocado por um dublê: `falhas` dá (código, saída)
    para os caminhos que falham; os outros respondem `respostas`. É o caminho do erro de ponta a ponta.
    `paralelo`: o CHAMADAS_EM_PARALELO de cada lote (None: o de sempre)."""

    def __init__(self, falhas, paralelo=None):
        self.falhas = falhas
        self.paralelo = paralelo
        self.paralelos: list[int] = []  # o CHAMADAS_EM_PARALELO com que cada lote rodou de fato

    def __call__(self, respostas_, repo=REPO):
        def executar(args, entrada, limite):
            caminho = args[4]
            if ('GET', caminho) in self.falhas:
                return self.falhas[('GET', caminho)]
            return 0, json.dumps(respostas_.get(('GET', caminho)))
        registro, paralelo = self.paralelos, self.paralelo

        class Espiao(GitHub):
            def get_varios(self, *a, **kw):
                with mock.patch.object(github_mod, 'CHAMADAS_EM_PARALELO',
                                       paralelo or github_mod.CHAMADAS_EM_PARALELO):
                    registro.append(github_mod.CHAMADAS_EM_PARALELO)
                    return super().get_varios(*a, **kw)
        return Espiao(repo, executar, timeout=10)


def _fotografia_sem_o_link():
    """A fotografia do cenário rico com o link de teste trocado pelo aviso (só no painel)."""
    esperado = (Path(__file__).parent / 'saida_cenario_coleta.txt').read_text(encoding='utf-8')
    assert esperado.count(LINHA_DO_LINK) == 2  # um painel de cada pessoa
    return esperado.replace(LINHA_DO_LINK, AVISO_DO_LINK)


class TestPaginasDeTesteRecusadas(unittest.TestCase):
    """#228: com só a consulta `repos/.../pages` recusada (HTTP 403), o painel e as pendências saem
    completos; só o link de teste fica de fora, com um aviso curto."""

    def _clientes(self):
        recusa_fake = {PAGES: GitHubIndisponivel(RECUSA)}
        return {
            'FakeGitHub': lambda r, repo=REPO: FakeGitHub({**r, **recusa_fake}, repo=repo),
            'TodasNoLote': lambda r, repo=REPO: TodasNoLote({**r, **recusa_fake}, repo=repo),
            'GitHub, uma chamada por vez': GhDeVerdade({PAGES: (1, RECUSA)}, paralelo=1),
            'GitHub, em paralelo': GhDeVerdade({PAGES: (1, RECUSA)}),
        }

    def test_painel_e_pendencias_completos_e_so_o_link_fica_de_fora(self):
        esperado = _fotografia_sem_o_link()
        for nome, cliente in self._clientes().items():
            with self.subTest(cliente=nome):
                obtido = cenario_coleta.saidas(coletar, renderizar, _pendencias, cliente)
                self.assertEqual(obtido, esperado)

    def test_o_painel_sabe_que_o_link_nao_veio(self):
        paralelo_esperado = {'GitHub, uma chamada por vez': 1, 'GitHub, em paralelo': github_mod.CHAMADAS_EM_PARALELO}
        for nome, cliente in self._clientes().items():
            with self.subTest(cliente=nome):
                p = coletar(cliente(cenario_coleta.respostas_do_cenario()), 'John', False, dict(cenario_coleta.MARCO))
                if nome in paralelo_esperado:  # cada cliente de verdade roda do jeito que o nome diz
                    self.assertTrue(cliente.paralelos)
                    self.assertEqual(set(cliente.paralelos), {paralelo_esperado[nome]})
                self.assertIsNone(p.erro)
                self.assertEqual(p.faltou, [])
                self.assertIsNone(p.link_dia)
                self.assertTrue(p.link_falhou)
                self.assertEqual([x.numero for x, _, _ in p.pedidos], [5, 6])
                self.assertEqual(p.ultimo_build['conclusion'], 'failure')
                self.assertEqual(len(p.prs), 5)

    def test_sem_recusa_nao_ha_aviso(self):
        p = coletar(FakeGitHub(cenario_coleta.respostas_do_cenario(), repo=REPO), 'John', False,
                    dict(cenario_coleta.MARCO))
        self.assertFalse(p.link_falhou)
        self.assertNotIn('Link de teste', renderizar(p))

    def test_pages_404_continua_sem_link_e_sem_aviso(self):
        """Sem Pages ligado (404), não há link nem falha: nada a avisar, como antes."""
        p = coletar(GhDeVerdade({PAGES: (1, 'gh: Not Found (HTTP 404)')})(respostas()), 'Arthur', False, dict(MARCO_1))
        self.assertIsNone(p.erro)
        self.assertIsNone(p.link_dia)
        self.assertFalse(p.link_falhou)
        self.assertNotIn('Link de teste', renderizar(p))

    def test_recusa_da_lista_de_prs_continua_derrubando_a_coleta(self):
        clientes = {'FakeGitHub': lambda r: FakeGitHub({**r, PRS: GitHubIndisponivel(RECUSA)}, repo=REPO),
                    'TodasNoLote': lambda r: TodasNoLote({**r, PRS: GitHubIndisponivel(RECUSA)}, repo=REPO),
                    'GitHub': GhDeVerdade({PRS: (1, RECUSA)}),
                    'GitHub, pages também recusada': GhDeVerdade({PRS: (1, RECUSA), PAGES: (1, RECUSA)})}
        for nome, cliente in clientes.items():
            with self.subTest(cliente=nome):
                p = coletar(cliente(cenario_coleta.respostas_do_cenario()), 'Arthur', False,
                            dict(cenario_coleta.MARCO))
                self.assertEqual(p.erro, RECUSA)
                self.assertEqual(p.prs, [])
                self.assertIn(f'ALERTA             GitHub indisponível ({RECUSA})', renderizar(p))

    def test_pages_lenta_vira_o_aviso_do_link_e_o_resto_aparece(self):
        """Se o proxy demora a responder (lentidão só nas páginas), o mesmo aviso; o resto aparece."""
        lenta = {PAGES: GitHubLento(LENTO)}
        clientes = {'FakeGitHub': lambda r, repo=REPO: FakeGitHub({**r, **lenta}, repo=repo),
                    'TodasNoLote': lambda r, repo=REPO: TodasNoLote({**r, **lenta}, repo=repo),
                    'GitHub, uma chamada por vez': GhDeVerdade({PAGES: (CODIGO_LENTO, LENTO)}, paralelo=1),
                    'GitHub, em paralelo': GhDeVerdade({PAGES: (CODIGO_LENTO, LENTO)})}
        for nome, cliente in clientes.items():
            with self.subTest(cliente=nome):
                self.assertEqual(cenario_coleta.saidas(coletar, renderizar, _pendencias, cliente),
                                 _fotografia_sem_o_link())
                p = coletar(cliente(cenario_coleta.respostas_do_cenario()), 'Arthur', False,
                            dict(cenario_coleta.MARCO))
                self.assertIsNone(p.erro)
                self.assertEqual(p.faltou, [])
                self.assertTrue(p.link_falhou)

    def test_lista_de_prs_lenta_continua_derrubando_a_coleta(self):
        clientes = {'FakeGitHub': lambda r: FakeGitHub({**r, PRS: GitHubLento(LENTO)}, repo=REPO),
                    'TodasNoLote': lambda r: TodasNoLote({**r, PRS: GitHubLento(LENTO)}, repo=REPO),
                    'GitHub': GhDeVerdade({PRS: (CODIGO_LENTO, LENTO)}, paralelo=1)}
        for nome, cliente in clientes.items():
            with self.subTest(cliente=nome):
                p = coletar(cliente(cenario_coleta.respostas_do_cenario()), 'Arthur', False,
                            dict(cenario_coleta.MARCO))
                self.assertEqual(p.erro, LENTO)
                self.assertEqual(p.prs, [])

    def test_link_recusado_mantem_testar_no_menu(self):
        """Sem PR em homologação e com o link não buscado, "Testar" continua: o `testar` explica."""
        p = coleta(extra={PAGES: GitHubIndisponivel(RECUSA)})
        self.assertTrue(p.link_falhou)
        self.assertIn('Testar', montar_menu(p))
        self.assertNotIn('Testar', montar_menu(coleta()))  # sem link e sem recusa, como antes


RUNS_ = ('GET', RUNS)
LINHA_DO_BUILD = 'ALERTA             build quebrado'
AVISO_DO_BUILD = 'ALERTA             Último build não pôde ser buscado'


def _fotografia_sem_o_build():
    """A fotografia do cenário rico sem o último build: o alerta de build quebrado vira o aviso, e a
    opção "Ver o que quebrou" sai do menu (renumerado)."""
    esperado = (Path(__file__).parent / 'saida_cenario_coleta.txt').read_text(encoding='utf-8')
    assert esperado.count(LINHA_DO_BUILD) == 2
    linhas, n = [], 0
    for linha in esperado.replace(LINHA_DO_BUILD, AVISO_DO_BUILD).split('\n'):
        if linha.startswith('====='):
            n = 0
        m = re.match(r'^\d+\. (.*)$', linha)
        if m:
            if m.group(1) == 'Ver o que quebrou':
                continue
            n += 1
            linha = f'{n}. {m.group(1)}'
        linhas.append(linha)
    return '\n'.join(linhas)


class TestUltimoBuildNaoBuscado(unittest.TestCase):
    """#228: a consulta do último build recusada ou lenta não derruba a coleta: o painel aparece
    inteiro e, no lugar do build, um aviso curto."""

    def _clientes(self, falha_fake, falha_real):
        return {'FakeGitHub': lambda r, repo=REPO: FakeGitHub({**r, RUNS_: falha_fake}, repo=repo),
                'TodasNoLote': lambda r, repo=REPO: TodasNoLote({**r, RUNS_: falha_fake}, repo=repo),
                'GitHub, uma chamada por vez': GhDeVerdade({RUNS_: falha_real}, paralelo=1),
                'GitHub, em paralelo': GhDeVerdade({RUNS_: falha_real})}

    def test_recusado_ou_lento_o_painel_aparece_inteiro_com_o_aviso(self):
        casos = {'recusado': (GitHubIndisponivel(RECUSA), (1, RECUSA)),
                 'lento': (GitHubLento(LENTO), (CODIGO_LENTO, LENTO))}
        for caso, (falha_fake, falha_real) in casos.items():
            for nome, cliente in self._clientes(falha_fake, falha_real).items():
                with self.subTest(caso=caso, cliente=nome):
                    self.assertEqual(cenario_coleta.saidas(coletar, renderizar, _pendencias, cliente),
                                     _fotografia_sem_o_build())
                    p = coletar(cliente(cenario_coleta.respostas_do_cenario()), 'John', False,
                                dict(cenario_coleta.MARCO))
                    self.assertIsNone(p.erro)
                    self.assertEqual(p.faltou, [])
                    self.assertIsNone(p.ultimo_build)
                    self.assertTrue(p.build_falhou)
                    self.assertEqual(p.link_dia, 'https://site')

    def test_build_que_veio_nao_tem_aviso(self):
        p = coletar(FakeGitHub(cenario_coleta.respostas_do_cenario(), repo=REPO), 'John', False,
                    dict(cenario_coleta.MARCO))
        self.assertFalse(p.build_falhou)
        self.assertIn(LINHA_DO_BUILD, renderizar(p).splitlines())
        self.assertNotIn('Último build', renderizar(p))


# ---------- #261: a versão em teste do marco (link fixo e estado da última execução do jogo) ----------
LINK_DO_MARCO = 'https://arthurfjadecastro.github.io/towerdefense/teste/'
BRANCH_DO_MARCO = 'versao-em-teste/marco-1'
MARCO_COM_A_LINHA = {**MARCO_1, 'Branch': BRANCH_DO_MARCO, 'PR': '#265', 'Link': LINK_DO_MARCO, 'Release': '#264'}
RUNS_DO_MARCO = ('GET', f'{R}/actions/workflows/jogo.yml/runs?per_page=1&branch={BRANCH_DO_MARCO}')


def execucao(status='completed', conclusao=None):
    return {'workflow_runs': [{'status': status, 'conclusion': conclusao, 'html_url': 'https://x/run/9'}]}


class TestVersaoEmTeste(unittest.TestCase):
    """A linha `VERSÃO EM TESTE` logo depois de `NOVO PARA TESTAR`: o `Link` de "Marco atual" e o estado
    da última execução do fluxo do jogo na `Branch` do marco. A consulta é opcional, como a do #228."""

    def _linhas(self, resposta, marco=MARCO_COM_A_LINHA, cliente=FakeGitHub, **kw):
        p = coletar(cliente(respostas(extra={RUNS_DO_MARCO: resposta}, **kw)), 'Arthur', False, dict(marco))
        return p, renderizar(p).splitlines()

    def _versao(self, linhas):
        return [l for l in linhas if l.startswith('VERSÃO EM TESTE')]

    def test_os_quatro_estados(self):
        casos = {'sucesso': (execucao('completed', 'success'), 'testes passando'),
                 'falha': (execucao('completed', 'failure'), 'testes falhando: o link está na versão anterior'),
                 'em andamento': (execucao('in_progress'), 'publicando'),
                 'na fila': (execucao('queued'), 'publicando'),
                 'recusada (HTTP 403)': (GitHubIndisponivel(RECUSA), 'estado não pôde ser buscado'),
                 'lenta': (GitHubLento(LENTO), 'estado não pôde ser buscado')}
        for caso, (resposta, estado) in casos.items():
            with self.subTest(caso=caso):
                p, linhas = self._linhas(resposta)
                self.assertIsNone(p.erro)
                self.assertEqual(p.faltou, [])
                self.assertEqual(self._versao(linhas), [f'VERSÃO EM TESTE    {LINK_DO_MARCO} · {estado}'])

    def test_consulta_a_branch_do_marco_no_lote_da_etapa_1_como_opcional(self):
        gh = FakeGitHub(respostas(extra={RUNS_DO_MARCO: execucao('completed', 'success')}))
        coletar(gh, 'Arthur', False, dict(MARCO_COM_A_LINHA))
        self.assertIn(RUNS_DO_MARCO[1], gh.lotes[0])
        self.assertEqual(_caminhos(gh).count(RUNS_DO_MARCO[1]), 1)

    def test_logo_depois_de_novo_para_testar(self):
        extra = {('GET', f'{R}/pulls/22/commits?per_page=100'): [commit('Agente PC')],
                 ('GET', f'{R}/issues/22/comments?per_page=100'): []}
        p = coletar(FakeGitHub(respostas(prs=[pr(22, ['homologacao'], titulo='Briefing')], pages={'html_url': 'https://site'},
                                         extra={RUNS_DO_MARCO: execucao('completed', 'success'), **extra})),
                    'John', False, dict(MARCO_COM_A_LINHA))
        linhas = renderizar(p).splitlines()
        self.assertEqual(linhas[1:4], ['NOVO PARA TESTAR   https://site',
                                       'NOVO PARA TESTAR   #22 Briefing → https://x/pull/22',
                                       f'VERSÃO EM TESTE    {LINK_DO_MARCO} · testes passando'])

    def test_sem_link_no_roadmap_a_linha_nao_aparece_e_nada_e_consultado(self):
        sem_link = {k: v for k, v in MARCO_COM_A_LINHA.items() if k != 'Link'}
        for marco in (sem_link, MARCO_1, {}):
            with self.subTest(marco=sorted(marco)):
                gh = FakeGitHub(respostas(extra={RUNS_DO_MARCO: execucao('completed', 'success')}))
                p = coletar(gh, 'Arthur', False, dict(marco))
                self.assertFalse([l for l in renderizar(p).splitlines() if 'VERSÃO EM TESTE' in l])
                self.assertNotIn(RUNS_DO_MARCO[1], _caminhos(gh))

    def test_sem_branch_mostra_so_o_link(self):
        sem_branch = {k: v for k, v in MARCO_COM_A_LINHA.items() if k != 'Branch'}
        gh = FakeGitHub(respostas())
        p = coletar(gh, 'Arthur', False, sem_branch)
        self.assertEqual(self._versao(renderizar(p).splitlines()), [f'VERSÃO EM TESTE    {LINK_DO_MARCO}'])
        self.assertFalse([c for c in _caminhos(gh) if 'branch=versao-em-teste' in c])

    def test_recusa_de_verdade_nao_derruba_nada(self):
        """O proxy da nuvem recusa com HTTP 403 (#228): o resto do painel sai como sem a recusa."""
        clientes = {'TodasNoLote': lambda r: TodasNoLote({**r, RUNS_DO_MARCO: GitHubIndisponivel(RECUSA)}),
                    'GitHub, uma chamada por vez': GhDeVerdade({RUNS_DO_MARCO: (1, RECUSA)}, paralelo=1),
                    'GitHub, em paralelo': GhDeVerdade({RUNS_DO_MARCO: (1, RECUSA)})}
        controle = coletar(FakeGitHub(respostas(pages={'html_url': 'https://site'})), 'Arthur', False, dict(MARCO_1))
        for nome, cliente in clientes.items():
            with self.subTest(cliente=nome):
                p = coletar(cliente(respostas(pages={'html_url': 'https://site'})), 'Arthur', False,
                            dict(MARCO_COM_A_LINHA))
                self.assertIsNone(p.erro)
                self.assertEqual(p.faltou, [])
                self.assertEqual(p.link_dia, 'https://site')
                linhas = renderizar(p).splitlines()
                self.assertEqual(self._versao(linhas), [f'VERSÃO EM TESTE    {LINK_DO_MARCO} · estado não pôde ser buscado'])
                self.assertEqual([l for l in linhas if not l.startswith('VERSÃO EM TESTE')],
                                 renderizar(controle).splitlines())

    def test_github_fora_do_ar_ainda_mostra_o_link_do_roadmap(self):
        class Fora(FakeGitHub):
            def _chamar(self, *a, **k):
                raise GitHubIndisponivel('sem rede')
        p = coletar(Fora(), 'John', False, dict(MARCO_COM_A_LINHA))
        self.assertTrue(p.erro)
        self.assertEqual(self._versao(renderizar(p).splitlines()),
                         [f'VERSÃO EM TESTE    {LINK_DO_MARCO} · estado não pôde ser buscado'])

    def test_consulta_respondida_sem_execucao_concluida(self):
        # revisão da #267: a busca funcionou; só não há checagem concluída (nenhuma, cancelada, pulada)
        for resposta in ({'workflow_runs': []}, None, [], execucao('completed', 'cancelled'),
                         execucao('completed', 'skipped'), execucao('completed', 'neutral')):
            with self.subTest(resposta=resposta):
                p, linhas = self._linhas(resposta)
                self.assertIsNone(p.erro)
                self.assertEqual(self._versao(linhas), [f'VERSÃO EM TESTE    {LINK_DO_MARCO} · sem checagem concluída'])

    def test_testar_entra_no_menu_com_o_link_do_marco(self):
        p, _ = self._linhas(execucao('completed', 'success'))
        self.assertIn('Testar', montar_menu(p))
        self.assertNotIn('Testar', montar_menu(coleta()))  # sem link nenhum, como antes


# ---------- revisão da tarefa 2 (#267) ----------
COMENTARIOS_265 = f'{R}/issues/265/comments?per_page=100'


def _com_quando(comentario, quando):
    """Um comentário de homologação com a data escrita no próprio registro (a ordem das regras)."""
    corpo = comentario['body']
    dados = json.loads(corpo.split('<!--json:', 1)[1].rsplit('-->', 1)[0])
    dados['quando'] = quando
    return {**comentario, 'body': f'{MARCADOR}\n<!--json:' + json.dumps(dados) + '-->'}


def _coleta_do_marco(pessoa, pr_=None, comentarios=(), runs=None, extra=None, marco=MARCO_COM_A_LINHA):
    pr_ = pr_ if pr_ is not None else pr_do_marco(labels=['homologacao'])
    r = {('GET', f'{R}/pulls/265/commits?per_page=100'): [commit('Claude', 'x\n\nFeito-por: John')],
         ('GET', COMENTARIOS_265): list(comentarios), **(extra or {})}
    if runs is not None:
        r[RUNS_DO_MARCO] = runs
    p = coletar(FakeGitHub(respostas(prs=[pr_], extra=r)), pessoa, False, dict(marco))
    p.hoje = date(2026, 12, 11)
    return p


def _versao_de(p):
    return [l for l in renderizar(p).splitlines() if l.startswith('VERSÃO EM TESTE')]


def _execucao_do(sha, status='completed', conclusao='success'):
    return {'workflow_runs': [{'status': status, 'conclusion': conclusao, 'head_sha': sha}]}


class TestEstadoDaVersaoAtual(unittest.TestCase):
    """Revisão da #267: o estado só vale se a execução é do commit atual do PR do marco. Com o PR em
    conflito, o GitHub não dispara mais nada, e "testes passando" ficaria para sempre sobre um commit antigo."""

    ANTIGA = 'sem checagem da versão atual: o link pode estar na versão anterior'

    def test_execucao_do_commit_atual(self):
        for conclusao, estado in (('success', 'testes passando'),
                                  ('failure', 'testes falhando: o link está na versão anterior')):
            with self.subTest(conclusao=conclusao):
                p = _coleta_do_marco('Arthur', pr_do_marco(), runs=_execucao_do('cabeca', conclusao=conclusao))
                self.assertEqual(_versao_de(p), [f'VERSÃO EM TESTE    {LINK_DO_MARCO} · {estado}'])

    def test_execucao_de_um_commit_anterior(self):
        for status, conclusao in (('completed', 'success'), ('completed', 'failure'), ('in_progress', None)):
            with self.subTest(status=status, conclusao=conclusao):
                p = _coleta_do_marco('John', pr_do_marco(), runs=_execucao_do('antiga', status, conclusao))
                self.assertEqual(_versao_de(p), [f'VERSÃO EM TESTE    {LINK_DO_MARCO} · {self.ANTIGA}'])

    def test_sem_o_pr_do_marco_aberto_fica_sem_comparar(self):
        outro_marco = pr_do_marco(ref='versao-em-teste/marco-2')  # outra branch: não é o PR deste marco
        for nome, prs in (('sem PR', []), ('PR de outra branch', [outro_marco])):
            with self.subTest(caso=nome):
                extra = {RUNS_DO_MARCO: _execucao_do('antiga'),
                         ('GET', f'{R}/pulls/265/commits?per_page=100'): [commit('Arthur')]}
                p = coletar(FakeGitHub(respostas(prs=prs, extra=extra)), 'Arthur', False, dict(MARCO_COM_A_LINHA))
                self.assertEqual(_versao_de(p), [f'VERSÃO EM TESTE    {LINK_DO_MARCO} · testes passando'])


class TestComentariosDoPrDoMarco(unittest.TestCase):
    """Revisão da #267: o PR do marco dura o marco inteiro; as homologações novas vêm depois do 100º comentário."""

    def test_homologacao_na_segunda_pagina_tira_o_item_de_quem_homologou(self):
        cheia = [{'body': f'comentário {n}', 'user': {'login': ARTHUR}} for n in range(100)]
        extra = {('GET', f'{COMENTARIOS_265}&page=2'): [comentario_hom('John', JOHN, sha='cabeca')]}
        itens = {pessoa: [i.atividade for i in esperando(_coleta_do_marco(pessoa, comentarios=cheia, extra=extra))
                          if i.numero == 265] for pessoa in ('Arthur', 'John')}
        self.assertEqual(itens, {'Arthur': ['Homologar: Marco 1'], 'John': []})

    def test_lista_incompleta_mantem_o_item_e_avisa(self):
        cheia = [{'body': f'comentário {n}', 'user': {'login': ARTHUR}} for n in range(100)]
        segunda = cheia[:99] + [comentario_hom('John', JOHN, sha='cabeca')]
        extra = {('GET', f'{COMENTARIOS_265}&page=2'): segunda}
        from tools.esteira.painel import AVISO_COMENTARIOS_DO_MARCO
        with mock.patch('tools.esteira.github.TETO_DE_PAGINAS', 2):
            p = _coleta_do_marco('John', comentarios=cheia, extra=extra)
        self.assertIsNone(p.erro)
        self.assertEqual([i.atividade for i in esperando(p) if i.numero == 265], ['Homologar: Marco 1'])
        self.assertEqual(AVISO_COMENTARIOS_DO_MARCO, 'Não deu para ler todos os comentários do PR do marco')
        self.assertIn(AVISO_COMENTARIOS_DO_MARCO, p.alertas)
        self.assertIn(f'ALERTA             {AVISO_COMENTARIOS_DO_MARCO}', renderizar(p).splitlines())

    def test_pr_comum_le_so_a_primeira_pagina_como_antes(self):
        cheia = [{'body': f'comentário {n}', 'user': {'login': ARTHUR}} for n in range(100)]
        gh = FakeGitHub(respostas(prs=[pr(9, ['homologacao'])], extra={
            ('GET', f'{R}/pulls/9/commits?per_page=100'): [commit('Arthur')],
            ('GET', f'{R}/issues/9/comments?per_page=100'): cheia}))
        coletar(gh, 'Arthur', False, dict(MARCO_1))
        self.assertNotIn(f'{R}/issues/9/comments?per_page=100&page=2', _caminhos(gh))


class TestHomologacaoDoMarcoPelasRegras(unittest.TestCase):
    """Revisão da #267: a mesma fonte de verdade da aprovação (a última de cada pessoa na versão atual)."""

    def test_homologo_seguido_de_nao_homologo_volta_a_esperar(self):
        sim = lambda hora: _com_quando(comentario_hom('John', JOHN, sha='cabeca'), f'2026-12-11T{hora}:00:00+00:00')
        nao = lambda hora: _com_quando(comentario_hom('John', JOHN, sha='cabeca', veredito='nao'),
                                       f'2026-12-11T{hora}:00:00+00:00')
        for nome, comentarios, espera in (('sim e depois não', [sim(10), nao(11)], True),
                                          ('não e depois sim', [nao(10), sim(11)], False)):
            with self.subTest(caso=nome):
                p = _coleta_do_marco('John', comentarios=comentarios)
                itens = [i.atividade for i in esperando(p) if i.numero == 265]
                self.assertEqual(itens, ['Homologar: Marco 1'] if espera else [])

    def test_duas_positivas_que_ainda_nao_valem_viram_alerta(self):
        conta = 'claude-bot'  # da equipe, desconhecida: vale o nome declarado, mas é a mesma conta nos dois
        comentarios = [dict(comentario_hom('Arthur', conta, sha='cabeca'), author_association='COLLABORATOR'),
                       dict(comentario_hom('John', conta, sha='cabeca'), author_association='COLLABORATOR')]
        alerta = ('#265 Marco 1: as duas homologações ainda não valem: as homologações do Arthur e do John '
                  'vieram da mesma conta do GitHub; cada um homologa com a sua')
        for pessoa in ('Arthur', 'John'):
            with self.subTest(pessoa=pessoa):
                p = _coleta_do_marco(pessoa, comentarios=comentarios)
                self.assertEqual([i for i in esperando(p) if i.numero == 265], [])
                self.assertIn(alerta, [i.texto for i in esperando(p)])
                self.assertIn(f'ALERTA             {alerta}', renderizar(p).splitlines())

    def test_duas_positivas_que_valem_nao_alertam(self):
        comentarios = [comentario_hom('Arthur', ARTHUR, sha='cabeca'), comentario_hom('John', JOHN, sha='cabeca')]
        p = _coleta_do_marco('Arthur', comentarios=comentarios)
        self.assertFalse([l for l in renderizar(p).splitlines() if 'ainda não valem' in l])
        self.assertEqual([i for i in esperando(p) if i.numero == 265], [])
