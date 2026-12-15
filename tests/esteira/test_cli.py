import ast
import io
import json
import os
import re
import tempfile
import unittest
from contextlib import redirect_stderr, redirect_stdout
from datetime import datetime, timezone
from unittest import mock

from tests.esteira.fake_github import FakeGitHub
from tools.esteira import cli
from tools.esteira.github import GitHubIndisponivel
from tools.esteira.homologacao import MARCADOR

REPO = 'arthurfjadecastro/towerdefense'
R = f'repos/{REPO}'
MARCO_1 = {'Marco': '1 · Núcleo', 'Etiqueta': 'marco-1'}
LINK_DO_MARCO = 'https://arthurfjadecastro.github.io/towerdefense/teste/'
MARCO_COM_A_LINHA = {**MARCO_1, 'Branch': 'versao-em-teste/marco-1', 'PR': '#265', 'Link': LINK_DO_MARCO}
RUNS_DO_MARCO = ('GET', f'{R}/actions/workflows/jogo.yml/runs?per_page=1&branch=versao-em-teste/marco-1')
SEMPRE_A_ULTIMA = 'É sempre a última versão do marco: o link só muda quando os testes passam.'
# A versão em teste do cenário rico (tests/esteira/cenario_coleta.py), a primeira coisa do `testar`
VERSAO_DO_CENARIO = ['- Versão em teste do marco: https://x/teste/ · testes passando', f'  {SEMPRE_A_ULTIMA}']
CORPO ='## Critérios de aceite\n- [ ] Torre atira\n- [ ] Som toca\n'


def rodar(argv, gh):
    saida = io.StringIO()
    with redirect_stdout(saida):
        codigo = cli.main(argv, gh=gh)
    return codigo, saida.getvalue()


class ForaDoAr(FakeGitHub):
    """Sem rede: toda chamada falha."""

    def _chamar(self, metodo, caminho, dados=None):
        self.chamadas.append((metodo, caminho, dados))
        raise GitHubIndisponivel('sem rede')


def base(extra=None):
    r = {
        ('GET', f'{R}/pulls?state=open&per_page=100'): [],
        ('GET', f'{R}/actions/workflows/jogo.yml/runs?per_page=1&branch=main'): {'workflow_runs': []},
        ('GET', f'{R}/pages'): {'html_url': 'https://site/jogo'},
    }
    r.update(extra or {})
    return r


class TestCliEscrita(unittest.TestCase):
    def test_novo_registra(self):
        gh = FakeGitHub({('POST', f'{R}/issues'): {'number': 3, 'html_url': 'https://x/3'}}, repo=REPO)
        codigo, out = rodar(['novo', '--tipo', 'ideia', '--titulo', 'T', '--descricao', 'D',
                             '--criterio', 'A', '--autor', 'john'], gh)
        self.assertEqual(codigo, 0)
        self.assertIn('#3', out)

    def test_novo_tipo_invalido_sem_traceback(self):
        codigo, out = rodar(['novo', '--tipo', 'x', '--titulo', 'T', '--descricao', 'D',
                             '--autor', 'Arthur'], FakeGitHub(repo=REPO))
        self.assertEqual(codigo, 1)
        self.assertIn('Tipo inválido', out)
        self.assertNotIn('Não consegui registrar', out)

    def test_novo_relacionada(self):
        gh = FakeGitHub({('POST', f'{R}/issues'): {'number': 3, 'html_url': 'https://x/3'}}, repo=REPO)
        codigo, _ = rodar(['novo', '--tipo', 'bug', '--titulo', 'T', '--descricao', 'D',
                           '--relacionada', '8', '--autor', 'john'], gh)
        self.assertEqual(codigo, 0)
        self.assertIn('Relacionada: #8', gh.chamadas[0][2]['body'])

    def test_refinar_aplica(self):
        gh = FakeGitHub({('GET', f'{R}/issues/12'): {'number': 12, 'id': 9, 'labels': []}}, repo=REPO)
        codigo, out = rodar(['refinar', '--issue', '12', '--nivel', 'epico', '--prioridade', 'P1'], gh)
        self.assertEqual(codigo, 0)
        self.assertIn('Marcas aplicadas', out)

    def test_refinar_recusa_sem_escrita(self):
        gh = FakeGitHub({('GET', f'{R}/issues/12'): {'number': 12, 'id': 9, 'labels': []},
                         ('GET', f'{R}/issues/3'): {'number': 3, 'id': 4, 'labels': []}}, repo=REPO)
        codigo, out = rodar(['refinar', '--issue', '12', '--nivel', 'tarefa', '--prioridade', 'P1',
                             '--pai', '3'], gh)
        self.assertEqual(codigo, 1)
        self.assertIn('Refine o #3 primeiro', out)
        self.assertIn('Nada foi alterado', out)
        self.assertEqual([c for c in gh.chamadas if c[0] != 'GET'], [])

    def test_refinar_recusa_sem_ponto_duplo(self):
        gh = FakeGitHub({('GET', f'{R}/issues/12'): {'number': 12, 'id': 9, 'labels': []},
                         ('GET', f'{R}/issues?labels=hipotese&state=all&per_page=100'): []}, repo=REPO)
        codigo, out = rodar(['refinar', '--issue', '12', '--nivel', 'epico', '--prioridade', 'P1',
                             '--hipotese', 'H-09'], gh)
        self.assertEqual(codigo, 1)
        self.assertEqual(out, 'Não encontrei a hipótese H-09. Nada foi alterado.\n')

    def test_refinar_agente_recusa_sem_chamadas(self):
        gh = FakeGitHub(repo=REPO)
        with mock.patch.dict(os.environ, {'TD_AGENTE': '1'}):
            codigo, out = rodar(['refinar', '--issue', '12', '--nivel', 'epico', '--prioridade', 'P1'], gh)
        self.assertEqual(codigo, 1)
        self.assertEqual(gh.chamadas, [])

    def test_refinar_erro_parcial_vira_mensagem(self):
        gh = FakeGitHub({('GET', f'{R}/issues/12'): {'number': 12, 'id': 9, 'labels': []},
                         ('POST', f'{R}/issues/12/labels'): GitHubIndisponivel('HTTP 500')}, repo=REPO)
        codigo, out = rodar(['refinar', '--issue', '12', '--nivel', 'epico', '--prioridade', 'P1'], gh)
        self.assertEqual(codigo, 1)
        self.assertIn('Parei no meio', out)
        self.assertNotIn('Traceback', out)

    def test_aprovar_john_recusado(self):
        gh = FakeGitHub(repo=REPO)
        codigo, out = rodar(['aprovar', '--pr', '7', '--pessoa', 'John'], gh)
        self.assertIn('Só o Arthur', out)
        self.assertEqual(gh.chamadas, [])

    def test_aprovar_erro_inesperado_vira_mensagem(self):
        gh = FakeGitHub({('GET', f'{R}/pulls/7'): RuntimeError('boom')}, repo=REPO)
        old = os.environ.pop('CLAUDE_CODE_REMOTE', None)
        try:
            codigo, out = rodar(['aprovar', '--pr', '7', '--pessoa', 'Arthur'], gh)
        finally:
            if old is not None:
                os.environ['CLAUDE_CODE_REMOTE'] = old
        self.assertEqual(codigo, 1)
        self.assertIn('Não consegui aprovar', out)


class TestCli(unittest.TestCase):
    def test_painel_mostra_cabecalho_e_menu(self):
        codigo, out = rodar(['painel', '--pessoa', 'Arthur'], FakeGitHub(base(), repo=REPO))
        self.assertEqual(codigo, 0)
        self.assertIn('Olá, Arthur', out)
        self.assertIn('1. ', out)

    def test_pessoa_case_insensitive(self):
        codigo, out = rodar(['painel', '--pessoa', 'john'], FakeGitHub(base(), repo=REPO))
        self.assertIn('Olá, John', out)

    def test_pendencias(self):
        codigo, out = rodar(['pendencias', '--pessoa', 'John'], FakeGitHub(base(), repo=REPO))
        self.assertEqual(codigo, 0)
        self.assertIn('O que está com você', out)

    def test_pendencias_alertas_leves_e_prioridade(self):
        ab = ('GET', f'{R}/issues?state=open&per_page=100')
        h = {'number': 4, 'title': 'Montar tropa', 'state': 'open', 'html_url': 'u', 'assignees': [],
             'user': {'login': 'arthurfjadecastro'},
             'labels': [{'name': n} for n in ('historia', 'P1', 'tam-M', 'refinando')]}
        gh = FakeGitHub(base({ab: [h], ('GET', f'{R}/issues/4/sub_issues?per_page=100'): []}), repo=REPO)
        _, out = rodar(['pendencias', '--pessoa', 'Arthur'], gh)
        self.assertIn('Avisos leves:', out)
        self.assertIn('#4 Montar tropa: História sem épico', out)
        _, menu = rodar(['painel', '--pessoa', 'Arthur'], FakeGitHub(base({
            ab: [h], ('GET', f'{R}/issues/4/sub_issues?per_page=100'): []}), repo=REPO))
        self.assertNotIn('História sem épico', menu)

    def _pendencias_de(self, pessoa, extra=None):
        gh = FakeGitHub(base(extra), repo=REPO)
        with mock.patch.object(cli, 'ler_marco', return_value=dict(MARCO_1)):
            return rodar(['pendencias', '--pessoa', pessoa], gh)[1]

    def test_pendencias_alertas_em_bullets_antes_e_tabela_depois(self):
        t = {'number': 5, 'title': 'Soltinha', 'state': 'open', 'html_url': 'https://x/5', 'assignees': [],
             'user': {'login': 'arthurfjadecastro'}, 'labels': [{'name': n} for n in ('tarefa', 'P1', 'refinando')]}
        h = {**t, 'number': 6, 'title': 'Minha', 'html_url': 'https://x/6',
             'assignees': [{'login': 'arthurfjadecastro'}], 'labels': [{'name': 'entrada'}]}
        out = self._pendencias_de('Arthur', {
            ('GET', f'{R}/issues?state=open&per_page=100'): [t, h]})
        linhas = out.splitlines()
        cab = linhas.index('| Issue | Atividade | Onde fica |')
        bullets = [i for i, l in enumerate(linhas) if l.startswith('- #5 Soltinha')]
        self.assertTrue(bullets and bullets[0] < cab)
        self.assertEqual(linhas[cab - 1], '')
        self.assertEqual(linhas[cab + 1], '|---|---|---|')
        self.assertEqual(linhas[cab + 2], '| [#6](https://x/6) | Fazer: Minha | Sem marco · entrada |')
        self.assertFalse(any(l.startswith('- ') and 'Fazer' in l for l in linhas))

    def test_pendencias_sem_itens_nao_tem_tabela(self):
        out = self._pendencias_de('Arthur')
        self.assertIn('Nada esperando você agora.', out)
        self.assertNotIn('| Issue', out)
        self.assertNotIn('|---', out)

    def test_pendencias_com_erro_do_github_nao_tem_tabela_vazia(self):
        gh = ForaDoAr(repo=REPO)  # desde o #228, só o último build recusado não derruba o painel
        _, out = rodar(['pendencias', '--pessoa', 'Arthur'], gh)
        self.assertIn('GitHub indisponível', out)
        self.assertNotIn('| Issue', out)

    def test_pendencias_e_painel_dizem_o_que_ficou_de_fora(self):
        """#194: o aviso de coleta incompleta diz o que faltou, nos dois comandos."""
        from tests.esteira import cenario_coleta
        from tests.esteira.test_painel import PrazoAcabaEm
        saidas = {}
        for comando in ('pendencias', 'painel'):
            gh = PrazoAcabaEm('/sub_issues', cenario_coleta.respostas_do_cenario(), repo=REPO)
            with mock.patch.object(cli, 'ler_marco', return_value=dict(cenario_coleta.MARCO)):
                saidas[comando] = rodar([comando, '--pessoa', 'Arthur'], gh)[1].splitlines()
        self.assertEqual(saidas['pendencias'][:3], [
            'O que está com você',
            'Versão em teste do marco: https://x/teste/ · testes passando',  # revisão da #267
            'Coleta incompleta (GitHub lento): ficou de fora estrutura das issues, alertas de etiquetas.'])
        self.assertIn('ALERTA             Coleta incompleta (GitHub lento): ficou de fora estrutura das issues, '
                      'alertas de etiquetas', saidas['painel'])
        for linhas in saidas.values():
            self.assertFalse([l for l in linhas if 'Validação incompleta' in l])

    def test_testar(self):
        codigo, out = rodar(['testar', '--pessoa', 'Arthur'], FakeGitHub(base(), repo=REPO))
        self.assertEqual(codigo, 0)
        self.assertIn('Para testar', out)
        self.assertIn('https://site/jogo', out)

    # #228: na nuvem, o proxy recusa a consulta das páginas de teste (HTTP 403)
    def _com_pages_recusada(self, comando, pessoa='John', recusada=True):
        from tests.esteira import cenario_coleta
        r = cenario_coleta.respostas_do_cenario()
        if recusada:
            r[('GET', f'{R}/pages')] = GitHubIndisponivel('gh: Resource not accessible by integration (HTTP 403)')
        with mock.patch.object(cli, 'ler_marco', return_value=dict(cenario_coleta.MARCO)):
            return rodar([comando, '--pessoa', pessoa], FakeGitHub(r, repo=REPO))

    def test_testar_com_pages_recusada_avisa_e_mostra_o_resto(self):
        codigo, out = self._com_pages_recusada('testar')
        self.assertEqual(codigo, 0)
        self.assertEqual(out.splitlines(), [
            'Para testar', *VERSAO_DO_CENARIO,  # #261: a versão em teste do marco vem primeiro
            'Link de teste não pôde ser buscado.',
            '- PR #22 Briefing → https://x/pull/22',
            '- Último build: failure · https://x/run'])

    def test_testar_com_pages_recusada_e_nada_mais_nao_diz_que_nao_ha_nada(self):
        r = base({('GET', f'{R}/pages'): GitHubIndisponivel('gh: HTTP 403')})
        # #261: o marco sem `Link` (o roadmap de verdade já tem um, e ele apareceria primeiro)
        with mock.patch.object(cli, 'ler_marco', return_value=dict(MARCO_1)):
            codigo, out = rodar(['testar', '--pessoa', 'Arthur'], FakeGitHub(r, repo=REPO))
        self.assertEqual(codigo, 0)
        self.assertEqual(out.splitlines(), ['Para testar', 'Link de teste não pôde ser buscado.'])

    # #261: a versão em teste do marco é a primeira coisa do `testar`, para os dois
    def _testar_com_a_linha(self, pessoa, extra=None, marco=None, gh=None):
        gh = gh or FakeGitHub(base(extra), repo=REPO)
        with mock.patch.object(cli, 'ler_marco', return_value=dict(marco or MARCO_COM_A_LINHA)):
            return rodar(['testar', '--pessoa', pessoa], gh)

    def test_testar_mostra_a_versao_em_teste_primeiro(self):
        casos = {'sucesso': ({'status': 'completed', 'conclusion': 'success'}, 'testes passando'),
                 'falha': ({'status': 'completed', 'conclusion': 'failure'},
                           'testes falhando: o link está na versão anterior'),
                 'publicando': ({'status': 'in_progress', 'conclusion': None}, 'publicando')}
        for caso, (execucao, estado) in casos.items():
            for pessoa in ('Arthur', 'John'):
                with self.subTest(caso=caso, pessoa=pessoa):
                    codigo, out = self._testar_com_a_linha(pessoa, {RUNS_DO_MARCO: {'workflow_runs': [execucao]}})
                    self.assertEqual(codigo, 0)
                    self.assertEqual(out.splitlines(), [
                        'Para testar',
                        f'- Versão em teste do marco: {LINK_DO_MARCO} · {estado}',
                        f'  {SEMPRE_A_ULTIMA}',
                        '- Versão do dia: https://site/jogo'])

    def test_testar_com_a_consulta_recusada_mostra_o_link_sem_o_estado(self):
        codigo, out = self._testar_com_a_linha('John', {RUNS_DO_MARCO: GitHubIndisponivel('gh: HTTP 403')})
        self.assertEqual(codigo, 0)
        self.assertEqual(out.splitlines(), [
            'Para testar',
            f'- Versão em teste do marco: {LINK_DO_MARCO} · estado não pôde ser buscado',
            f'  {SEMPRE_A_ULTIMA}',
            '- Versão do dia: https://site/jogo'])

    def test_testar_com_o_github_fora_do_ar_ainda_da_o_link_do_marco(self):
        codigo, out = self._testar_com_a_linha('John', gh=ForaDoAr(repo=REPO))
        self.assertEqual(codigo, 0)
        linhas = out.splitlines()
        self.assertEqual(linhas[:3], ['Para testar',
                                      f'- Versão em teste do marco: {LINK_DO_MARCO} · estado não pôde ser buscado',
                                      f'  {SEMPRE_A_ULTIMA}'])
        self.assertIn('indispon', linhas[3])
        self.assertNotIn('Nada para testar agora.', linhas)

    def test_testar_sem_branch_mostra_so_o_link(self):
        sem_branch = {k: v for k, v in MARCO_COM_A_LINHA.items() if k != 'Branch'}
        codigo, out = self._testar_com_a_linha('Arthur', marco=sem_branch)
        self.assertEqual(out.splitlines()[:3], ['Para testar', f'- Versão em teste do marco: {LINK_DO_MARCO}',
                                                f'  {SEMPRE_A_ULTIMA}'])

    def test_pendencias_comecam_pela_versao_em_teste(self):
        # revisão da #267: a mesma informação do painel, logo abaixo do cabeçalho, para os dois
        for pessoa in ('Arthur', 'John'):
            with self.subTest(pessoa=pessoa):
                gh = FakeGitHub(base({RUNS_DO_MARCO: {'workflow_runs': [{'status': 'queued'}]}}), repo=REPO)
                with mock.patch.object(cli, 'ler_marco', return_value=dict(MARCO_COM_A_LINHA)):
                    _, out = rodar(['pendencias', '--pessoa', pessoa], gh)
                self.assertEqual(out.splitlines()[:3], ['O que está com você',
                                                        f'Versão em teste do marco: {LINK_DO_MARCO} · publicando',
                                                        'Nada esperando você agora.'])
        self.assertEqual(self._pendencias_de('Arthur').splitlines()[:2],  # sem `Link`: como antes
                         ['O que está com você', 'Nada esperando você agora.'])

    def test_testar_sem_link_no_roadmap_fica_como_antes(self):
        sem_link = {k: v for k, v in MARCO_COM_A_LINHA.items() if k != 'Link'}
        codigo, out = self._testar_com_a_linha('Arthur', {RUNS_DO_MARCO: {'workflow_runs': []}}, marco=sem_link)
        self.assertEqual(out.splitlines(), ['Para testar', '- Versão do dia: https://site/jogo'])

    def test_testar_com_ultimo_build_recusado_ou_lento_avisa_no_lugar_do_build(self):
        from tests.esteira import cenario_coleta
        from tools.esteira.github import GitHubLento
        runs = ('GET', f'{R}/actions/workflows/jogo.yml/runs?per_page=1&branch=main')
        for falha in (GitHubIndisponivel('gh: HTTP 403'), GitHubLento('GitHub lento; tente de novo')):
            for com_link in (True, False):
                with self.subTest(falha=type(falha).__name__, com_link=com_link):
                    r = {**cenario_coleta.respostas_do_cenario(), runs: falha}
                    if not com_link:
                        r[('GET', f'{R}/pages')] = GitHubIndisponivel('gh: HTTP 403')
                    with mock.patch.object(cli, 'ler_marco', return_value=dict(cenario_coleta.MARCO)):
                        codigo, out = rodar(['testar', '--pessoa', 'John'], FakeGitHub(r, repo=REPO))
                    self.assertEqual(codigo, 0)
                    link = ['- Versão do dia: https://site'] if com_link else ['Link de teste não pôde ser buscado.']
                    self.assertEqual(out.splitlines(), ['Para testar', *VERSAO_DO_CENARIO, *link,
                                                        '- PR #22 Briefing → https://x/pull/22',
                                                        'Último build não pôde ser buscado.'])

    def test_ajuda_com_pages_recusada_nao_fala_em_github_indisponivel(self):
        r = base({('GET', f'{R}/pages'): GitHubIndisponivel('gh: HTTP 403')})
        codigo, out = rodar(['ajuda', '--pessoa', 'John'], FakeGitHub(r, repo=REPO))
        self.assertEqual(codigo, 0)
        self.assertNotIn('GitHub indisponível', out)
        self.assertIn('Onde você está: Nada está esperando você agora.', out)

    def test_pendencias_e_ajuda_com_pages_recusada_saem_como_sem_a_recusa(self):
        _, pend = self._com_pages_recusada('pendencias')
        self.assertNotIn('GitHub indisponível', pend)
        self.assertIn('| [#5](https://x/issues/5) | Responder: D5 · Cor da torre · opções: A, B · recomendação: A '
                      '| Agora · Marco 1 · pedido de resposta |', pend)
        self.assertIn('Fila do Marco 1, por etapa:', pend)
        for comando in ('pendencias', 'ajuda'):
            for pessoa in ('Arthur', 'John'):
                with self.subTest(comando=comando, pessoa=pessoa):
                    self.assertEqual(self._com_pages_recusada(comando, pessoa),
                                     self._com_pages_recusada(comando, pessoa, recusada=False))

    def test_ajuda_com_link_do_tutorial(self):
        codigo, out = rodar(['ajuda', '--pessoa', 'Arthur'], FakeGitHub(base(), repo=REPO))
        self.assertEqual(codigo, 0)
        self.assertIn('Próximo passo', out)
        self.assertIn('docs/TUTORIAL.md#', out)
        self.assertLessEqual(len(out.strip().splitlines()), 5)

    def test_ajuda_de_refinamento_aponta_niveis_e_prioridades(self):
        from tools.esteira.painel import Painel
        issue = {'number': 5, 'title': 'Ideia', 'state': 'open', 'html_url': 'https://x/5',
                 'labels': [{'name': 'refinando'}], 'assignees': [{'login': 'Johnmaycon15'}]}
        p = Painel(pessoa='John', local=False, marco={}, issues_marco=[issue])
        out = cli._ajuda(p)
        self.assertIn('docs/TUTORIAL.md#niveis-e-prioridades', out)
        issue['labels'] = [{'name': 'em-andamento'}]
        self.assertIn('docs/TUTORIAL.md#comandos', cli._ajuda(p))

    def test_ajuda_com_pedido_pendente_aponta_para_responder(self):
        from tests.esteira.test_painel import DECISAO, pedido_issue, coments, ABERTAS
        gh = FakeGitHub(base({DECISAO: [pedido_issue(5)], ABERTAS: [], **coments(5)}), repo=REPO)
        codigo, out = rodar(['ajuda', '--pessoa', 'John'], gh)
        self.assertEqual(codigo, 0)
        self.assertIn('Próximo passo: responder a D11 (#5)', out)
        self.assertIn('Palavra ou comando: diga "responder a D11"', out)
        self.assertIn('docs/TUTORIAL.md#pedidos-de-resposta', out)

    def test_pendencias_mostra_pedido_primeiro_e_historia_bloqueada(self):
        from tests.esteira.test_painel import DECISAO, pedido_issue, coments, ABERTAS, aberta
        h = aberta(8, ['historia', 'P1', 'tam-P', 'refinando'], titulo='Montar tropa')
        h['body'] = 'Depende de: #5'
        h['state'] = 'open'
        gh = FakeGitHub(base({
            ('GET', f'{R}/issues?labels=marco-1&state=all&per_page=100'): [h],
            DECISAO: [pedido_issue(5)], ABERTAS: [pedido_issue(5), h],
            ('GET', f'{R}/issues/8/sub_issues?per_page=100'): [], **coments(5)}), repo=REPO)
        with mock.patch.object(cli, 'ler_marco', return_value=dict(MARCO_1)):
            _, out = rodar(['pendencias', '--pessoa', 'John'], gh)
        linhas = out.splitlines()
        cab = linhas.index('| Issue | Atividade | Onde fica |')
        self.assertTrue(linhas[cab + 2].startswith('| [#5]('))
        self.assertIn('| Responder: D11 · Versão do Godot · opções: A, B', linhas[cab + 2])
        self.assertIn('Montar tropa', out)
        self.assertIn('bloqueada por #5', out)

    def _do_marco(self, n, labels, state='open', titulo=None):
        return {'number': n, 'title': titulo or f'Issue {n}', 'state': state, 'html_url': f'https://x/{n}',
                'assignees': [], 'user': {'login': 'arthurfjadecastro'},
                'labels': [{'name': l} for l in (*labels, 'marco-1')]}

    def test_pendencias_fila_do_marco_por_etapa(self):
        itens = [self._do_marco(4, ['historia', 'P1', 'refinando'], titulo='Montar tropa'),
                 self._do_marco(5, ['tarefa', 'P0', 'em-andamento'], titulo='Corrigir tiro'),
                 self._do_marco(6, ['historia', 'P1'], state='closed', titulo='Fechada'),
                 {**self._do_marco(7, ['P1']), 'pull_request': {}}]
        out = self._pendencias_de('Arthur', {('GET', f'{R}/issues?labels=marco-1&state=all&per_page=100'): itens})
        linhas = out.splitlines()
        inicio = linhas.index('Fila do Marco 1, por etapa:')
        self.assertEqual(linhas[inicio + 1:], [
            '- [refinando] #4 Montar tropa · sem responsável · https://x/4',
            '- [em-andamento] #5 Corrigir tiro · sem responsável · https://x/5'])
        self.assertNotIn('sprint', out.lower())

    def test_pendencias_sem_marco_nao_tem_a_fila(self):
        itens = [self._do_marco(4, ['historia', 'P1', 'refinando'])]
        gh = FakeGitHub(base({('GET', f'{R}/issues?labels=marco-1&state=all&per_page=100'): itens}), repo=REPO)
        for marco in ({}, {'Marco': '1 · Núcleo'}, {'Marco': '1 · Núcleo', 'Etiqueta': 'marco-9'}):
            with self.subTest(marco=marco), mock.patch.object(cli, 'ler_marco', return_value=marco):
                out = rodar(['pendencias', '--pessoa', 'Arthur'], gh)[1]
            self.assertNotIn('Fila do', out)
            self.assertNotIn('por etapa', out)

    def test_ajuda_olha_as_etapas_das_issues_abertas_do_marco(self):
        from tools.esteira.painel import Painel
        do_marco = {'number': 5, 'title': 'Ideia', 'state': 'open', 'html_url': 'https://x/5',
                    'labels': [{'name': 'refinando'}, {'name': 'marco-1'}], 'assignees': [{'login': 'Johnmaycon15'}]}
        fechada = {**do_marco, 'number': 6, 'state': 'closed', 'labels': [{'name': 'entrada'}]}
        p = Painel(pessoa='John', local=False, marco=dict(MARCO_1), issues_marco=[do_marco, fechada])
        self.assertIn('docs/TUTORIAL.md#niveis-e-prioridades', cli._ajuda(p))
        do_marco['labels'] = [{'name': 'em-andamento'}, {'name': 'marco-1'}]
        self.assertIn('docs/TUTORIAL.md#comandos', cli._ajuda(p))

    def test_painel_le_o_marco_do_roadmap(self):
        gh = FakeGitHub(base(), repo=REPO)
        with mock.patch.object(cli, 'ler_marco', return_value=dict(MARCO_1)) as ler:
            _, out = rodar(['painel', '--pessoa', 'Arthur'], gh)
        ler.assert_called_once_with(str(cli.ROADMAP))
        self.assertEqual(out.splitlines()[0], 'Olá, Arthur · Marco 1 · Núcleo')
        self.assertIn(f'{R}/issues?labels=marco-1&state=all&per_page=100', [c for _, c, _ in gh.chamadas])

    def test_progresso_nao_depende_do_roadmap(self):
        with mock.patch.object(cli, 'ler_marco') as ler,                 mock.patch.object(cli, 'coletar_progresso') as coletar_,                 mock.patch.object(cli, 'texto_do_progresso', return_value='barras'):
            codigo, out = rodar(['progresso', '--pessoa', 'Arthur'], FakeGitHub(base(), repo=REPO))
        self.assertEqual(codigo, 0)
        ler.assert_not_called()
        self.assertEqual(coletar_.call_args[0][1:], ('Arthur',))
        self.assertIn('barras', out)

    def test_configurar_nao_aceita_sprint_nem_vencimento(self):
        for argv in (['configurar', '--sprint', 'Sprint 1'], ['configurar', '--vencimento', '2026-12-07']):
            with redirect_stderr(io.StringIO()), self.assertRaises(SystemExit):
                cli.main(argv, gh=FakeGitHub(base(), repo=REPO))

    def test_configurar_sem_argumentos_simula(self):
        gh = FakeGitHub(base(), repo=REPO)
        codigo, out = rodar(['configurar'], gh)
        self.assertEqual(codigo, 0)
        self.assertIn('Simulação: nada foi alterado', out)
        self.assertEqual([c for c in gh.chamadas if c[0] != 'GET'], [])

    def test_sem_pessoa_ou_invalida(self):
        for argv in (['painel'], ['ajuda', '--pessoa', 'Maria']):
            gh = FakeGitHub(base(), repo=REPO)
            codigo, out = rodar(argv, gh)
            self.assertEqual(codigo, 0)
            self.assertIn('pergunte Arthur ou John', out)
            self.assertEqual(gh.chamadas, [])

    def test_github_fora_do_ar_nao_quebra(self):
        gh = ForaDoAr(repo=REPO)  # desde o #228, só o último build recusado não derruba o painel
        for sub in ('painel', 'pendencias', 'testar', 'ajuda'):
            codigo, out = rodar([sub, '--pessoa', 'Arthur'], gh)
            self.assertEqual(codigo, 0)
            self.assertIn('indispon', out)

    def test_questionario_acha_issue_pelo_closes(self):
        gh = FakeGitHub({
            ('GET', f'{R}/pulls/7'): {'number': 7, 'body': 'Feito.\n\ncloses #12'},
            ('GET', f'{R}/issues/12'): {'number': 12, 'body': CORPO}}, repo=REPO)
        codigo, out = rodar(['questionario', '--pr', '7'], gh)
        self.assertEqual(codigo, 0)
        self.assertIn('Torre atira', out)
        self.assertIn('veredito', out)

    def _pr_com(self, corpo, issues):
        r = {('GET', f'{R}/pulls/7'): {'number': 7, 'body': corpo, 'head': {'sha': 'abcdef1'}}}
        for n, labels in issues.items():
            r[('GET', f'{R}/issues/{n}')] = {'number': n, 'body': CORPO,
                                             'labels': [{'name': l} for l in labels]}
        return FakeGitHub(r, repo=REPO)

    def test_questionario_escolhe_historia_fora_da_primeira_posicao(self):
        gh = self._pr_com('Closes #11, Closes #12', {11: ['tarefa'], 12: ['historia']})
        codigo, out = rodar(['questionario', '--pr', '7'], gh)
        self.assertEqual(codigo, 0)
        self.assertIn('issue #12', out)

    def test_questionario_sem_historia_usa_a_primeira(self):
        gh = self._pr_com('Closes #11, #12', {11: ['tarefa'], 12: ['tarefa']})
        codigo, out = rodar(['questionario', '--pr', '7'], gh)
        self.assertEqual(codigo, 0)
        self.assertIn('issue #11', out)

    def test_questionario_duas_historias_recusa(self):
        gh = self._pr_com('Closes #11, Closes #12', {11: ['historia'], 12: ['historia']})
        codigo, out = rodar(['questionario', '--pr', '7'], gh)
        self.assertEqual(codigo, 1)
        self.assertIn('Um PR, uma história: este PR cita as histórias #11 e #12.', out)
        self.assertEqual([c for c in gh.chamadas if c[0] != 'GET'], [])

    def test_homologar_duas_historias_recusa_sem_escrita(self):
        with tempfile.TemporaryDirectory() as d:
            arq = os.path.join(d, 'r.json')
            with open(arq, 'w', encoding='utf-8') as f:
                json.dump({'criterios': {'Torre atira': 'sim'}, 'comentario': 'ok',
                           'veredito': 'homologo'}, f)
            gh = self._pr_com('Closes #11, Closes #12', {11: ['historia'], 12: ['historia']})
            codigo, out = rodar(['homologar', '--pr', '7', '--pessoa', 'Arthur',
                                 '--respostas', arq, '--sha', 'abcdef1'], gh)
        self.assertEqual(codigo, 1)
        self.assertIn('Um PR, uma história', out)
        self.assertEqual([c for c in gh.chamadas if c[0] != 'GET'], [])

    def test_homologar_outro_valueerror_vai_ao_tratamento_generico(self):
        with tempfile.TemporaryDirectory() as d:
            arq = os.path.join(d, 'r.json')
            with open(arq, 'w', encoding='utf-8') as f:
                json.dump({'criterios': {'Torre atira': 'sim'}, 'comentario': 'ok',
                           'veredito': 'homologo'}, f)
            gh = self._pr_com('Closes #11', {11: ['historia']})
            with mock.patch.object(cli, 'registrar', side_effect=ValueError('detalhe interno')):
                codigo, out = rodar(['homologar', '--pr', '7', '--pessoa', 'Arthur',
                                     '--respostas', arq, '--sha', 'abcdef1'], gh)
        self.assertEqual(codigo, 1)
        self.assertIn('Não consegui registrar a homologação (ValueError: detalhe interno)', out)

    def test_questionario_sem_issue_ou_sem_criterios(self):
        gh = FakeGitHub({('GET', f'{R}/pulls/7'): {'number': 7, 'body': 'nada'}}, repo=REPO)
        codigo, out = rodar(['questionario', '--pr', '7'], gh)
        self.assertEqual(codigo, 1)
        self.assertIn('issue', out)
        gh = FakeGitHub({
            ('GET', f'{R}/pulls/7'): {'number': 7, 'body': 'Fixes #3'},
            ('GET', f'{R}/issues/3'): {'number': 3, 'body': 'sem critérios'}}, repo=REPO)
        codigo, out = rodar(['questionario', '--pr', '7'], gh)
        self.assertEqual(codigo, 1)
        self.assertIn('critérios', out)

    def test_homologar_registra(self):
        with tempfile.TemporaryDirectory() as d:
            arq = os.path.join(d, 'r.json')
            with open(arq, 'w', encoding='utf-8') as f:
                json.dump({'criterios': {'Torre atira': 'sim'}, 'comentario': 'ok',
                           'veredito': 'homologo'}, f)
            gh = FakeGitHub({
                ('GET', f'{R}/pulls/7'): {'number': 7, 'head': {'sha': 'abcdef1'}},
                ('GET', f'{R}/pulls/7/commits?per_page=100'): [{'commit': {'author': {'name': 'John'}, 'message': 'x'}}]},
                repo=REPO)
            codigo, out = rodar(['homologar', '--pr', '7', '--pessoa', 'Arthur',
                                 '--respostas', arq, '--sha', 'abcdef1'], gh)
        self.assertEqual(codigo, 0)
        self.assertIn('Homologação registrada', out)
        posts = [c for c in gh.chamadas if c[0] == 'POST']
        self.assertIn(MARCADOR, posts[0][2]['body'])
        self.assertIn('"pessoa": "Arthur"', posts[0][2]['body'])
        self.assertIn(('POST', f'{R}/issues/7/labels', {'labels': ['homologado']}), gh.chamadas)

    def test_homologar_sem_sha_recusa(self):
        with tempfile.TemporaryDirectory() as d:
            arq = os.path.join(d, 'r.json')
            with open(arq, 'w', encoding='utf-8') as f:
                json.dump({'criterios': {'Torre atira': 'sim'}, 'comentario': 'ok',
                           'veredito': 'homologo'}, f)
            gh = FakeGitHub({}, repo=REPO)
            codigo, out = rodar(['homologar', '--pr', '7', '--pessoa', 'Arthur',
                                 '--respostas', arq], gh)
        self.assertEqual(codigo, 1)
        self.assertIn('Informe a versão testada (--sha); rode o questionário para ver qual é', out)
        self.assertEqual(gh.chamadas, [])

    def test_homologar_sha_invalido_recusa(self):
        gh = FakeGitHub({}, repo=REPO)
        codigo, out = rodar(['homologar', '--pr', '7', '--pessoa', 'Arthur',
                             '--respostas', 'x.json', '--sha', 'xyz'], gh)
        self.assertEqual(codigo, 1)
        self.assertIn('Informe a versão testada', out)
        self.assertEqual(gh.chamadas, [])

    def test_questionario_mostra_versao(self):
        gh = FakeGitHub({
            ('GET', f'{R}/pulls/7'): {'number': 7, 'body': 'closes #12', 'head': {'sha': 'abcdef1234567'}},
            ('GET', f'{R}/pulls/7/commits?per_page=100'): [
                {'commit': {'committer': {'date': '2026-12-01T10:00:00Z'}}},
                {'commit': {'committer': {'date': '2026-12-01T12:30:00Z'}}}],
            ('GET', f'{R}/commits/abcdef1234567'): {'commit': {'committer': {'date': '2026-12-01T12:30:00Z'}}},
            ('GET', f'{R}/issues/12'): {'number': 12, 'body': CORPO}}, repo=REPO)
        codigo, out = rodar(['questionario', '--pr', '7'], gh)
        self.assertEqual(codigo, 0)
        # 12:30 UTC = 09:30 em Brasília, qualquer que seja o fuso da máquina
        self.assertIn('Versão em teste: abcdef1 (último commit em 2026-12-01 09:30 (Brasília))', out)
        self.assertLess(out.index('Versão em teste'), out.index('Torre atira'))

    def test_questionario_versao_em_teste_e_a_data_da_cabeca_do_pr(self):
        """#261: o GitHub lista só os 250 primeiros commits; a data vem do commit da cabeça do PR."""
        def c(dia, hora):
            return {'commit': {'committer': {'date': f'2026-12-{dia:02d}T{hora:02d}:00:00Z'}}}
        commits = f'{R}/pulls/7/commits?per_page=100'
        gh = FakeGitHub({
            ('GET', f'{R}/pulls/7'): {'number': 7, 'body': 'closes #12', 'head': {'sha': 'abcdef1234567'}},
            ('GET', commits): [c(1, 10)] * 100,
            ('GET', f'{commits}&page=2'): [c(2, 10)] * 100,
            ('GET', f'{commits}&page=3'): [c(2, 11)] * 50,
            ('GET', f'{R}/commits/abcdef1234567'): c(3, 15),
            ('GET', f'{R}/issues/12'): {'number': 12, 'body': CORPO}}, repo=REPO)
        codigo, out = rodar(['questionario', '--pr', '7'], gh)
        self.assertEqual(codigo, 0)
        self.assertIn('Versão em teste: abcdef1 (último commit em 2026-12-03 12:00 (Brasília))', out)
        self.assertFalse([c for _, c, _ in gh.chamadas if '/pulls/7/commits' in c])  # a lista não é lida

    def test_homologar_lista_de_commits_incompleta_faz_o_pr_ser_do_john(self):
        """#261: PR comum com 300 commits do Arthur; a lista para nos 250 e não chega à cabeça."""
        with tempfile.TemporaryDirectory() as d:
            arq = os.path.join(d, 'r.json')
            with open(arq, 'w', encoding='utf-8') as f:
                json.dump({'criterios': {'Torre atira': 'sim'}, 'comentario': 'ok', 'veredito': 'homologo'}, f)
            commits = f'{R}/pulls/7/commits?per_page=100'
            def cs(inicio, n):
                return [{'sha': f'c{k}', 'commit': {'author': {'name': 'ravin'}, 'message': 'x'}}
                        for k in range(inicio, inicio + n)]
            gh = FakeGitHub({
                ('GET', f'{R}/pulls/7'): {'number': 7, 'head': {'sha': 'abcdef1', 'ref': 'processo/x'},
                                          'user': {'login': 'arthurfjadecastro'}},
                ('GET', commits): cs(0, 100), ('GET', f'{commits}&page=2'): cs(100, 100),
                ('GET', f'{commits}&page=3'): cs(200, 50)}, repo=REPO)
            codigo, out = rodar(['homologar', '--pr', '7', '--pessoa', 'John', '--respostas', arq,
                                 '--sha', 'abcdef1'], gh)
        self.assertEqual(codigo, 0)
        self.assertIn('só o Arthur homologa trabalho do John', out)
        self.assertNotIn(('POST', f'{R}/issues/7/labels', {'labels': ['homologado']}), gh.chamadas)

    def test_homologar_origem_enxerga_o_john_na_segunda_pagina(self):
        """#261: num PR comum, um `Feito-por: John` na página 2 dos commits faz o PR ser do John."""
        with tempfile.TemporaryDirectory() as d:
            arq = os.path.join(d, 'r.json')
            with open(arq, 'w', encoding='utf-8') as f:
                json.dump({'criterios': {'Torre atira': 'sim'}, 'comentario': 'ok', 'veredito': 'homologo'}, f)
            commits = f'{R}/pulls/7/commits?per_page=100'
            arthur = {'commit': {'author': {'name': 'ravin'}, 'message': 'x'}}
            john = {'commit': {'author': {'name': 'Claude'}, 'message': 'x\n\nFeito-por: John'}}
            gh = FakeGitHub({
                ('GET', f'{R}/pulls/7'): {'number': 7, 'head': {'sha': 'abcdef1', 'ref': 'processo/x'},
                                          'user': {'login': 'arthurfjadecastro'}},
                ('GET', commits): [arthur] * 100,
                ('GET', f'{commits}&page=2'): [arthur] * 49 + [john]}, repo=REPO)
            codigo, out = rodar(['homologar', '--pr', '7', '--pessoa', 'John', '--respostas', arq,
                                 '--sha', 'abcdef1'], gh)
        self.assertEqual(codigo, 0)
        self.assertIn('só o Arthur homologa trabalho do John', out)
        self.assertNotIn(('POST', f'{R}/issues/7/labels', {'labels': ['homologado']}), gh.chamadas)

    def test_homologar_arquivo_ruim(self):
        gh = FakeGitHub({}, repo=REPO)
        codigo, out = rodar(['homologar', '--pr', '7', '--pessoa', 'Arthur',
                             '--respostas', 'nao-existe.json', '--sha', 'abcdef1'], gh)
        self.assertEqual(codigo, 1)
        self.assertIn('respostas', out)

    def _homologar_com(self, respostas):
        with tempfile.TemporaryDirectory() as d:
            arq = os.path.join(d, 'r.json')
            with open(arq, 'w', encoding='utf-8') as f:
                json.dump({'criterios': {'Torre atira': 'sim'}, 'comentario': 'ok',
                           'veredito': 'homologo'}, f)
            return rodar(['homologar', '--pr', '7', '--pessoa', 'Arthur', '--respostas', arq, '--sha', 'abcdef1'],
                         FakeGitHub(respostas, repo=REPO))

    def test_homologar_erro_inesperado_na_escrita_sem_traceback(self):
        codigo, out = self._homologar_com({
            ('GET', f'{R}/pulls/7'): {'number': 7, 'head': {'sha': 'abcdef1'}},
            ('GET', f'{R}/pulls/7/commits?per_page=100'): [{'commit': {'author': {'name': 'John'}, 'message': 'x'}}],
            ('POST', f'{R}/issues/7/comments'): KeyError('body')})
        self.assertEqual(codigo, 1)
        self.assertIn('Não consegui registrar', out)
        self.assertNotIn('Traceback', out)

    def test_cli_mensagem_de_escrita_parcial(self):
        with tempfile.TemporaryDirectory() as d:
            arq = os.path.join(d, 'r.json')
            with open(arq, 'w', encoding='utf-8') as f:
                json.dump({'criterios': {'Torre atira': 'nao'}, 'comentario': 'ruim',
                           'veredito': 'nao'}, f)
            gh = FakeGitHub({
                ('GET', f'{R}/pulls/7'): {'number': 7, 'head': {'sha': 'abcdef1'}},
                ('GET', f'{R}/pulls/7/commits?per_page=100'): [],
                ('DELETE', f'{R}/issues/7/labels/homologacao'): GitHubIndisponivel('sem rede')}, repo=REPO)
            codigo, out = rodar(['homologar', '--pr', '7', '--pessoa', 'Arthur', '--respostas', arq,
                                 '--sha', 'abcdef1'], gh)
        self.assertEqual(codigo, 1)
        self.assertIn('Parei no meio. Já foi feito: ', out)
        self.assertIn('Falhou: ', out)
        self.assertIn('sem rede', out)
        self.assertNotIn('Nada mais foi feito', out)

    def test_homologar_payload_inesperado_sem_traceback(self):
        codigo, out = self._homologar_com({('GET', f'{R}/pulls/7/commits?per_page=100'): [5, None]})
        self.assertEqual(codigo, 1)
        self.assertIn('Não consegui registrar', out)
        self.assertNotIn('Traceback', out)

    def test_homologar_pr_aberto_pelo_john_e_do_john(self):
        with tempfile.TemporaryDirectory() as d:
            arq = os.path.join(d, 'r.json')
            with open(arq, 'w', encoding='utf-8') as f:
                json.dump({'criterios': {'Torre atira': 'sim'}, 'comentario': 'ok',
                           'veredito': 'homologo'}, f)
            gh = FakeGitHub({
                ('GET', f'{R}/pulls/7'): {'number': 7, 'head': {'sha': 'abcdef1'},
                                          'user': {'login': 'Johnmaycon15'}},
                ('GET', f'{R}/pulls/7/commits?per_page=100'): [
                    {'commit': {'author': {'name': 'Claude'}, 'message': 'x'}}]}, repo=REPO)
            codigo, out = rodar(['homologar', '--pr', '7', '--pessoa', 'John', '--respostas', arq, '--sha', 'abcdef1'], gh)
        self.assertEqual(codigo, 0)
        self.assertIn('só o Arthur homologa trabalho do John', out)
        self.assertNotIn(('POST', f'{R}/issues/7/labels', {'labels': ['homologado']}), gh.chamadas)

    def _homologar_o_marco(self, pessoa, ja_no_pr):
        """Homologa o PR do marco (commits `Feito-por: John`) com `ja_no_pr` já registradas: (pessoa, login)."""
        from tools.esteira.homologacao import formatar_comentario
        from tools.esteira.regras import Homologacao
        comentarios = [{'body': formatar_comentario(Homologacao(p, l, 'homologo', {}, '', '2026-12-01T09:00:00Z',
                                                                'abcdef1')), 'user': {'login': l}}
                       for p, l in ja_no_pr]
        with tempfile.TemporaryDirectory() as d:
            arq = os.path.join(d, 'r.json')
            with open(arq, 'w', encoding='utf-8') as f:
                json.dump({'criterios': {'Torre atira': 'sim'}, 'comentario': 'ok', 'veredito': 'homologo'}, f)
            gh = FakeGitHub({
                ('GET', f'{R}/pulls/7'): {'number': 7, 'user': {'login': 'arthurfjadecastro'},
                                          'head': {'sha': 'abcdef1', 'ref': 'versao-em-teste/marco-1',
                                                   'repo': {'full_name': REPO}},
                                          'base': {'repo': {'full_name': REPO}}},
                ('GET', f'{R}/pulls/7/commits?per_page=100'): [
                    {'commit': {'author': {'name': 'Claude'}, 'message': 'Ouro +30%\n\nFeito-por: John'}}],
                ('GET', f'{R}/issues/7/comments?per_page=100'): comentarios,
                ('GET', 'user'): {'login': {'Arthur': 'arthurfjadecastro', 'John': 'Johnmaycon15'}[pessoa]}},
                repo=REPO)
            codigo, out = rodar(['homologar', '--pr', '7', '--pessoa', pessoa, '--respostas', arq,
                                 '--sha', 'abcdef1'], gh)
        return codigo, out, gh

    def test_homologar_pr_do_marco_com_trabalho_do_john_vale_para_os_dois(self):
        """#261: no PR do marco, a homologação do John vale mesmo com commits `Feito-por: John`."""
        for pessoa, outro in (('John', ('Arthur', 'arthurfjadecastro')), ('Arthur', ('John', 'Johnmaycon15'))):
            with self.subTest(pessoa=pessoa):
                codigo, out, gh = self._homologar_o_marco(pessoa, [outro])
                self.assertEqual(codigo, 0)
                self.assertNotIn('não vale', out)
                self.assertIn('Marcado como homologado.', out)
                self.assertIn(('POST', f'{R}/issues/7/labels', {'labels': ['homologado']}), gh.chamadas)

    def test_homologar_pr_do_marco_so_com_uma_diz_quem_falta(self):
        for pessoa, falta in (('John', 'Arthur'), ('Arthur', 'John')):
            with self.subTest(pessoa=pessoa):
                codigo, out, gh = self._homologar_o_marco(pessoa, [])
                self.assertEqual(codigo, 0)
                self.assertEqual(out.splitlines(), [
                    'Homologação registrada no PR.',
                    'A marca de homologado entra quando as duas homologações estiverem na versão atual: '
                    f'falta a homologação do {falta} na versão atual.'])
                self.assertNotIn(('POST', f'{R}/issues/7/labels', {'labels': ['homologado']}), gh.chamadas)

    def test_homologar_recusado_para_o_agente_do_pc(self):
        with tempfile.TemporaryDirectory() as d:
            arq = os.path.join(d, 'r.json')
            with open(arq, 'w', encoding='utf-8') as f:
                json.dump({'criterios': {'Torre atira': 'sim'}, 'comentario': 'ok',
                           'veredito': 'homologo'}, f)
            gh = FakeGitHub({('GET', f'{R}/pulls/7'): {'number': 7, 'head': {'sha': 'abcdef1'}}}, repo=REPO)
            with mock.patch.dict(os.environ, {'TD_AGENTE': '1'}):
                codigo, out = rodar(['homologar', '--pr', '7', '--pessoa', 'Arthur',
                                     '--respostas', arq, '--sha', 'abcdef1'], gh)
        self.assertIn('agente do PC', out)
        self.assertEqual(gh.chamadas, [])

    def test_homologar_agente_do_pc_recusa_mesmo_sem_sha(self):
        gh = FakeGitHub({}, repo=REPO)
        with mock.patch.dict(os.environ, {'TD_AGENTE': '1'}):
            codigo, out = rodar(['homologar', '--pr', '7', '--pessoa', 'Arthur',
                                 '--respostas', 'x.json', '--sha', 'xyz'], gh)
        self.assertIn('agente do PC', out)
        self.assertNotIn('Informe a versão', out)
        self.assertEqual(gh.chamadas, [])

    def test_questionario_payload_inesperado_sem_traceback(self):
        gh = FakeGitHub({('GET', f'{R}/pulls/7'): ['nao', 'e', 'dict']}, repo=REPO)
        codigo, out = rodar(['questionario', '--pr', '7'], gh)
        self.assertEqual(codigo, 1)
        self.assertNotIn('Traceback', out)


def slug_github(titulo: str) -> str:
    """Âncora do título, do jeito do GitHub: minúsculas, sem pontuação, espaços viram hífen."""
    s = titulo.strip().lower()
    s = re.sub(r'[^\w\- ]', '', s)
    return s.replace(' ', '-')


class TestLeituraComPrazo(unittest.TestCase):
    def test_leitura_usa_limite_curto_e_prazo(self):
        gh = cli._criar_gh(leitura=True)
        if gh is None:
            self.skipTest('sem remoto origin')
        self.assertEqual((gh.timeout, gh.prazo), (10, 40))
        escrita = cli._criar_gh()
        self.assertEqual((escrita.timeout, escrita.prazo), (60, None))


RAIZ = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))


class TestCliPedidos(unittest.TestCase):
    CORPO = ('## Pergunta\n2D ou 3D?\n\n## Opções\n- A: 2D\n- B: 3D\n\n## Recomendação\nA\n\n'
             '## Quem responde\n- Arthur\n- John\n\n## Regra\ntodos\n')

    def pedido(self, estado='open'):
        extra = [{'name': 'decidido'}] if estado == 'closed' else []
        return {'number': 50, 'title': 'D10: 2D ou 3D?', 'state': estado, 'body': self.CORPO,
                'labels': [{'name': 'decisao'}, {'name': 'P0'}] + extra}

    def gh(self, comentarios=(), conta=None, extra=None):
        r = {('GET', f'{R}/issues/50'): self.pedido(),
             ('GET', f'{R}/issues/50/comments?per_page=100'): list(comentarios)}
        if conta:
            r[('GET', 'user')] = {'login': conta}
        r.update(extra or {})
        return FakeGitHub(r, repo=REPO)

    def test_pedir_cria(self):
        gh = FakeGitHub({('POST', f'{R}/issues'): {'number': 50, 'html_url': 'https://x/50'},
                         ('GET', f'{R}/issues/12'): {'number': 12, 'body': ''}}, repo=REPO)
        codigo, out = rodar(['pedir', '--titulo', 'D10: 2D ou 3D?', '--pergunta', '2D ou 3D?',
                             '--opcao', 'A=2D', '--opcao', 'B=3D = com igual', '--recomendacao', 'A',
                             '--quem', 'Arthur', '--quem', 'john', '--regra', 'todos', '--destrava', '12',
                             '--prioridade', 'P0', '--autor', 'arthur'], gh)
        self.assertEqual(codigo, 0)
        self.assertIn('#50', out)
        post = next(c for c in gh.chamadas if c[0] == 'POST')
        self.assertIn('- B: 3D = com igual', post[2]['body'])
        self.assertIn('- John', post[2]['body'])
        self.assertTrue(any(c[0] == 'PATCH' for c in gh.chamadas))

    def test_pedir_recusa_sem_escrever(self):
        gh = FakeGitHub(repo=REPO)
        codigo, out = rodar(['pedir', '--titulo', 'T', '--pergunta', 'P', '--opcao', 'sem-igual',
                             '--quem', 'Arthur', '--prioridade', 'P0', '--autor', 'arthur'], gh)
        self.assertEqual(codigo, 1)
        self.assertIn('Nada foi alterado', out)
        self.assertEqual(gh.chamadas, [])

    def test_pedir_prioridade_invalida(self):
        gh = FakeGitHub(repo=REPO)
        codigo, out = rodar(['pedir', '--titulo', 'T', '--pergunta', 'P', '--opcao', 'A=x',
                             '--quem', 'Arthur', '--prioridade', 'P7', '--autor', 'arthur'], gh)
        self.assertEqual(codigo, 1)
        self.assertEqual([c for c in gh.chamadas if c[0] != 'GET'], [])

    def test_pedir_falha_parcial(self):
        gh = FakeGitHub({('POST', f'{R}/issues'): {'number': 50, 'html_url': 'u'},
                         ('GET', f'{R}/issues/12'): {'number': 12, 'body': ''},
                         ('PATCH', f'{R}/issues/12'): GitHubIndisponivel('HTTP 500')}, repo=REPO)
        codigo, out = rodar(['pedir', '--titulo', 'T', '--pergunta', 'P', '--opcao', 'A=x',
                             '--quem', 'Arthur', '--destrava', '12', '--prioridade', 'P1',
                             '--autor', 'arthur'], gh)
        self.assertEqual(codigo, 1)
        self.assertIn('Parei no meio', out)

    def test_responder_grava(self):
        gh = self.gh(conta='Johnmaycon15')
        codigo, out = rodar(['responder', '--pedido', '50', '--pessoa', 'john', '--opcao', 'a',
                             '--comentario', 'ok'], gh)
        self.assertEqual(codigo, 0)
        self.assertTrue(any(c[0] == 'POST' for c in gh.chamadas))

    def test_responder_conta_nao_confirmada_avisa_e_grava(self):
        gh = self.gh(extra={('GET', 'user'): GitHubIndisponivel('HTTP 403')})
        codigo, out = rodar(['responder', '--pedido', '50', '--pessoa', 'john', '--opcao', 'a'], gh)
        self.assertEqual(codigo, 0)
        self.assertIn('Não consegui confirmar a sua conta do GitHub; vale o nome declarado: John. '
                      'Confirme se é você.', out)
        self.assertTrue(any(c[0] == 'POST' for c in gh.chamadas))

    def test_responder_conta_do_arthur_como_john_recusa(self):
        gh = self.gh(conta='arthurfjadecastro')
        codigo, out = rodar(['responder', '--pedido', '50', '--pessoa', 'John', '--opcao', 'A'], gh)
        self.assertEqual(codigo, 1)
        self.assertIn('Nada foi alterado', out)
        self.assertEqual([c for c in gh.chamadas if c[0] != 'GET'], [])

    def test_responder_agente_recusa_sem_chamadas(self):
        gh = self.gh()
        with mock.patch.dict(os.environ, {'TD_AGENTE': '1'}):
            codigo, out = rodar(['responder', '--pedido', '50', '--pessoa', 'John', '--opcao', 'A'], gh)
        self.assertEqual(codigo, 1)
        self.assertEqual(gh.chamadas, [])

    def test_responder_sem_pessoa(self):
        gh = self.gh()
        codigo, out = rodar(['responder', '--pedido', '50', '--opcao', 'A'], gh)
        self.assertIn('Pessoa não informada', out)
        self.assertEqual(gh.chamadas, [])

    def test_responder_erro_inesperado_vira_mensagem(self):
        gh = self.gh(extra={('GET', f'{R}/issues/50'): RuntimeError('boom')})
        codigo, out = rodar(['responder', '--pedido', '50', '--pessoa', 'John', '--opcao', 'A'], gh)
        self.assertEqual(codigo, 1)
        self.assertNotIn('Traceback', out)

    def test_registrar_decisao_e_segunda_vez_recusa(self):
        from tests.esteira.test_acoes import resp, registro_comentario
        coms = [resp('Arthur', 'A', 'arthurfjadecastro'), resp('John', 'A', 'Johnmaycon15')]
        gh = self.gh(coms, conta='arthurfjadecastro')
        codigo, out = rodar(['registrar-decisao', '--pedido', '50', '--pessoa', 'Arthur'], gh)
        self.assertEqual(codigo, 0, out)
        self.assertIn('registrada', out.lower())
        gh2 = self.gh(coms + [registro_comentario()], conta='arthurfjadecastro',
                      extra={('GET', f'{R}/issues/50'): self.pedido('closed')})
        codigo, out = rodar(['registrar-decisao', '--pedido', '50', '--pessoa', 'Arthur'], gh2)
        self.assertEqual(codigo, 1)
        self.assertIn('já registrada por Arthur', out)
        self.assertEqual([c for c in gh2.chamadas if c[0] != 'GET'], [])

    def test_registrar_decisao_agente_recusa(self):
        gh = self.gh()
        with mock.patch.dict(os.environ, {'TD_AGENTE': '1'}):
            codigo, _ = rodar(['registrar-decisao', '--pedido', '50', '--pessoa', 'Arthur'], gh)
        self.assertEqual(codigo, 1)
        self.assertEqual(gh.chamadas, [])

    def test_pedidos_lista_pendentes_com_mensagem_completa_sem_escrever(self):
        from tests.esteira.test_acoes import resp
        outro = dict(self.pedido(), number=51, title='D11: outra')
        gh = FakeGitHub({
            ('GET', f'{R}/issues?labels=decisao&state=open&per_page=100'):
                [self.pedido(), outro, {'number': 9, 'title': 'antiga', 'body': 'sem seções', 'labels': []}],
            ('GET', f'{R}/issues/50/comments?per_page=100'): [resp('John', 'B', 'Johnmaycon15')],
            ('GET', f'{R}/issues/51/comments?per_page=100'): [resp('Arthur', 'A', 'arthurfjadecastro')]}, repo=REPO)
        codigo, out = rodar(['pedidos', '--pessoa', 'Arthur'], gh)
        self.assertEqual(codigo, 0)
        self.assertIn('#50', out)
        self.assertIn('2D ou 3D?', out)
        self.assertIn('A: 2D', out)
        self.assertIn('Recomendação', out)
        self.assertNotIn('#51', out)  # Arthur já respondeu o 51 e ele está aguardando o John
        self.assertNotIn('#9 ', out)
        self.assertEqual([c for c in gh.chamadas if c[0] != 'GET'], [])

    def test_pedidos_ignora_resposta_de_fora_da_equipe_e_avisa(self):
        from tests.esteira.test_acoes import resp
        forjada = dict(resp('Arthur', 'B', 'random-stranger'), author_association='NONE')
        gh = FakeGitHub({
            ('GET', f'{R}/issues?labels=decisao&state=open&per_page=100'): [self.pedido()],
            ('GET', f'{R}/issues/50/comments?per_page=100'): [forjada]}, repo=REPO)
        codigo, out = rodar(['pedidos', '--pessoa', 'Arthur'], gh)
        self.assertEqual(codigo, 0)
        self.assertIn('#50', out)  # a resposta forjada não conta como do Arthur
        self.assertNotIn('Respostas até agora', out)
        self.assertIn('Ignorei 1 comentário(s) de conta fora da equipe.', out)

    def test_pedidos_github_fora_do_ar_sai_com_zero(self):
        gh = FakeGitHub({('GET', f'{R}/issues?labels=decisao&state=open&per_page=100'):
                         GitHubIndisponivel('sem rede')}, repo=REPO)
        codigo, out = rodar(['pedidos', '--pessoa', 'John'], gh)
        self.assertEqual(codigo, 0)
        self.assertIn('GitHub indisponível', out)

    def test_pedidos_sem_pessoa(self):
        codigo, out = rodar(['pedidos'], FakeGitHub(repo=REPO))
        self.assertEqual(codigo, 0)
        self.assertIn('Pessoa não informada', out)

    def test_skills_pedir_e_responder(self):
        for nome, gatilhos in (('pedir', ('preciso que o John decida', 'pedir decisão', 'pergunta para os dois')),
                               ('responder', ('responder', 'minha resposta é', 'responder a D10'))):
            with open(os.path.join(RAIZ, '.claude', 'skills', nome, 'SKILL.md'), encoding='utf-8') as f:
                texto = f.read()
            cab = texto.split('---')[1]
            self.assertRegex(cab, r"description: '.*'")
            for g in gatilhos:
                self.assertIn(g, cab)
            self.assertIn('tools/esteira.py', texto)


class TestSkills(unittest.TestCase):
    def _skills(self):
        pasta = os.path.join(RAIZ, '.claude', 'skills')
        for nome in sorted(os.listdir(pasta)):
            caminho = os.path.join(pasta, nome, 'SKILL.md')
            if os.path.exists(caminho):
                with open(caminho, encoding='utf-8') as f:
                    yield nome, f.read()

    def test_skills_so_usam_gh_api(self):
        proibido = re.compile(r'gh +(issue|pr) +(list|view|create|edit|close|merge|comment|status)|gh +repo +view')
        for nome, texto in self._skills():
            self.assertIsNone(proibido.search(texto), f'{nome} usa comando gh por GraphQL')

    def test_fechar_marco_atende_por_palavras(self):
        texto = dict(self._skills())['fechar-marco']
        self.assertNotIn('disable-model-invocation', texto)
        cab = texto.split('---')[1].lower()
        for g in ('fechar marco', 'fechar o marco', 'fim do marco'):
            self.assertIn(g, cab)

    def test_ajustar_atende_por_palavras_e_usa_a_linha_do_marco(self):
        """#261: o pedido direto dentro do marco tem skill própria, que trabalha na branch do marco."""
        texto = dict(self._skills()).get('ajustar')
        self.assertIsNotNone(texto, 'falta .claude/skills/ajustar/SKILL.md')
        self.assertNotIn('disable-model-invocation', texto)
        cab = texto.split('---')[1]
        self.assertRegex(cab, r'(?m)^name: ajustar$')
        self.assertRegex(cab, r"(?m)^description: '.*'$")
        for g in ('ajustar', 'ajuste', 'aumente', 'diminua', 'mude', 'troque', 'deixe mais', 'pode mudar',
                  'corrija', 'conserte', 'achei um bug no que está em teste'):
            self.assertIn(f'"{g}', cab)
        corpo = texto.split('---', 2)[2]
        self.assertIn('Marco atual', corpo)
        self.assertIn('git pull --rebase', corpo)
        self.assertIn('check-runs', corpo)
        self.assertIn('Pedido de:', corpo)
        self.assertIn('**Correção**', corpo)  # bug do que está em teste tem caminho próprio
        self.assertIn('`publicar`', corpo)  # o link só vale com a publicação em success
        self.assertIn('/branches/', corpo)  # no caminho por PR, a checagem é a do commit da branch do marco
        self.assertIn('Nunca apague nem afrouxe um teste', corpo)


# Os únicos jeitos aceitos de falar em autorização nos textos vivos (#261): negando-a ou citando as
# linhas antigas do painel. Qualquer outro "autoriz" na linha é tratado como mandar esperar por ela.
TRECHOS_ACEITOS_DE_AUTORIZACAO = (
    'sem esperar autorização',
    'sem etiqueta de autorização',
    'não espere etiqueta de autorização',
    'nem autorização',
    'não cobre autorização',
    'ninguém espera autorização',
    'ninguém precisa autorizar',
    'o claude diz que precisa de autorização',  # o sintoma em "Problemas comuns"
    'nenhuma atividade autorizada',  # linha antiga do painel, citada
    'autorizada, mas depende de #n',  # alerta antigo do painel, citado
    'história autorizada que depende de algo aberto',  # idem
    'decidir, autorizar, fazer',  # os verbos do painel, citados
    '`autorizar`',
    '"autorizar"',
)


def manda_esperar_autorizacao(linha: str) -> bool:
    """Verdadeiro se, tirando os trechos aceitos, ainda sobra "autoriz" na linha."""
    resto = linha.lower()
    for trecho in TRECHOS_ACEITOS_DE_AUTORIZACAO:
        resto = resto.replace(trecho, '')
    return 'autoriz' in resto


class TestMandaEsperarAutorizacao(unittest.TestCase):
    def test_pega_a_regra_antiga_com_outra_redacao(self):
        for linha in ('não esqueça de esperar a autorização do Arthur',
                      'sem a autorização do Arthur, não comece',
                      'o agente não começa até o Arthur autorizar',
                      'nada entra no marco sem estar autorizado',
                      'espere a autorização do Arthur antes de executar',
                      'só execute o que o Arthur autorizou'):
            self.assertTrue(manda_esperar_autorizacao(linha), linha)

    def test_deixa_passar_a_regra_nova(self):
        for linha in ('Dentro do marco, sem esperar autorização, etiqueta nem homologação por item.',
                      'Ninguém precisa autorizar um pedido do marco.',
                      'O painel ainda pode mostrar "nenhuma atividade autorizada", "Autorizar" ou "Revisar o PR do John".',
                      'O merge é só do Arthur (`aprovar`), na release.',
                      'O agente do PC nunca aprova.'):
            self.assertFalse(manda_esperar_autorizacao(linha), linha)


class TestRegraNovaNosTextos(unittest.TestCase):
    """#261: dentro do marco, o Arthur e o John pedem e o agente executa; a aprovação fica na release.

    Nenhum arquivo vivo pode mandar esperar autorização para executar dentro do marco.
    """

    # Frases da regra antiga (levantamento da #261, seção A), comparadas sem diferenciar maiúsculas.
    PROIBIDAS = (
        'só o arthur autoriza',
        'nunca colocam `pronto-para-agente`',
        'nunca direto na ' + 'sp' + 'rint',  # montada: a palavra não pode aparecer nem aqui
        'só é executada com `pronto-para-agente`',
        'só é executado com `pronto-para-agente`',
        'só o arthur põe `pronto-para-agente`',
        'autorizada pelo arthur',
        'o arthur autoriza com',
        'o john pede ao arthur',
        'só o que o arthur autorizou',
        'direto para a execução',
        'a próxima atividade é a autorizada',
        'só entra issue aberta e autorizada',
        'só conta a autorização do arthur',
        'o arthur diz "pode fazer"',
    )
    # `pronto-para-agente` e "só o Arthur" na mesma linha: a etiqueta voltando a ser dele.
    PROIBIDA_NA_LINHA = re.compile(r'`pronto-para-agente`.*só o arthur|só o arthur.*`pronto-para-agente`')

    def _vivos(self):
        for nome in ('CLAUDE.md', 'docs/TUTORIAL.md'):
            with open(os.path.join(RAIZ, *nome.split('/')), encoding='utf-8') as f:
                yield nome, f.read()
        with open(os.path.join(RAIZ, 'docs', 'ROADMAP.md'), encoding='utf-8') as f:
            roadmap = f.read()
        self.assertIn('## Histórico de ajustes', roadmap)
        yield 'docs/ROADMAP.md', roadmap.split('## Histórico de ajustes')[0]
        pasta = os.path.join(RAIZ, '.claude', 'skills')
        for nome in sorted(os.listdir(pasta)):
            caminho = os.path.join(pasta, nome, 'SKILL.md')
            if os.path.exists(caminho):
                with open(caminho, encoding='utf-8') as f:
                    yield f'.claude/skills/{nome}/SKILL.md', f.read()

    def test_nenhum_texto_vivo_manda_esperar_autorizacao(self):
        achados = []
        for nome, texto in self._vivos():
            for n, linha in enumerate(texto.splitlines(), 1):
                baixa = linha.lower()
                achados += [f'{nome}:{n}: "{frase}"' for frase in self.PROIBIDAS if frase in baixa]
                if self.PROIBIDA_NA_LINHA.search(baixa):
                    achados.append(f'{nome}:{n}: `pronto-para-agente` como etiqueta só do Arthur')
                if manda_esperar_autorizacao(linha):
                    achados.append(f'{nome}:{n}: fala em autorização fora dos trechos aceitos')
        self.assertEqual(achados, [], '\n' + '\n'.join(achados))

    def test_o_roadmap_diz_a_linha_do_marco(self):
        from tools.esteira.painel import ler_marco
        # A linha muda a cada marco (fechar-marco): o teste confere a forma, não o número do marco.
        marco = ler_marco(os.path.join(RAIZ, 'docs', 'ROADMAP.md'))
        self.assertRegex(marco.get('Etiqueta', ''), r'^marco-\d+$')
        self.assertEqual(marco.get('Branch'), 'versao-em-teste/' + marco.get('Etiqueta', ''))
        self.assertRegex(marco.get('PR', ''), r'^#\d+$')
        self.assertEqual(marco.get('Link'), 'https://arthurfjadecastro.github.io/towerdefense/teste/')
        self.assertRegex(marco.get('Release', ''), r'^#\d+$')
        self.assertNotEqual(marco.get('PR'), marco.get('Release'))

    def test_nenhum_texto_vivo_cita_o_link_com_o_numero_do_pr_do_marco(self):
        # #267: o PR do marco publica no link fixo teste/; o endereço pr-265/ ficou para trás.
        achados = [f'{nome}:{n}' for nome, texto in self._vivos()
                   for n, linha in enumerate(texto.splitlines(), 1) if 'towerdefense/pr-265' in linha]
        self.assertEqual(achados, [], '\n' + '\n'.join(achados))

    def test_claude_md_tem_ajustar_na_tabela_de_comandos(self):
        with open(os.path.join(RAIZ, 'CLAUDE.md'), encoding='utf-8') as f:
            texto = f.read()
        self.assertRegex(texto, r'(?m)^\| `ajustar` \|')
        self.assertIn('docs/TUTORIAL.md#regra-de-ouro', texto)


class TestPacote(unittest.TestCase):
    def test_tools_e_pacote_comum(self):
        import tools
        self.assertIsNotNone(tools.__file__)  # sem __init__.py vira namespace e pode ser sombreado


class TestTutorial(unittest.TestCase):
    def test_ancoras_existem(self):
        raiz = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
        with open(os.path.join(raiz, 'tools', 'esteira', 'cli.py'), encoding='utf-8') as f:
            codigo = f.read()
        with open(os.path.join(raiz, 'docs', 'TUTORIAL.md'), encoding='utf-8') as f:
            tutorial = f.read()
        citadas = set(re.findall(r"TUTORIAL\.md#([a-z0-9-]+)", codigo))
        # as âncoras de _ajuda são montadas no código: lê os literais de lá (AST)
        for no in ast.walk(ast.parse(codigo)):
            if isinstance(no, ast.FunctionDef) and no.name == '_ajuda':
                for x in ast.walk(no):
                    if isinstance(x, ast.Constant) and isinstance(x.value, str):
                        if re.fullmatch(r'[a-z0-9]+(-[a-z0-9]+)+|comandos', x.value):
                            citadas.add(x.value)
                        if x.value.endswith('primeiros-passos-'):
                            citadas |= {'primeiros-passos-arthur', 'primeiros-passos-john'}
                citadas.discard('primeiros-passos-')
        titulos = {slug_github(m) for m in re.findall(r'^#{1,6}\s+(.+)$', tutorial, re.M)}
        titulos |= set(re.findall(r'<a id="([a-z0-9-]+)"></a>', tutorial))  # âncora ASCII explícita (títulos com acento)
        obrigatorias = {'a-esteira', 'regra-de-ouro', 'primeiros-passos-arthur', 'primeiros-passos-john',
                        'comandos', 'etiquetas', 'roteiros', 'o-pc-24h', 'problemas-comuns',
                        'niveis-e-prioridades'}
        self.assertTrue(obrigatorias <= titulos, f'faltam títulos no tutorial: {obrigatorias - titulos}')
        faltando = sorted(a for a in citadas if a not in titulos)
        self.assertEqual(faltando, [], f'âncoras sem título em docs/TUTORIAL.md: {faltando}')


if __name__ == '__main__':
    unittest.main()
