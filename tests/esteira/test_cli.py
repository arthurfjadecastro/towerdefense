import ast
import io
import json
import os
import re
import tempfile
import unittest
from contextlib import redirect_stdout
from datetime import datetime, timezone
from unittest import mock

from tests.esteira.fake_github import FakeGitHub
from tools.esteira import cli
from tools.esteira.github import GitHubIndisponivel
from tools.esteira.homologacao import MARCADOR

REPO = 'arthurfjadecastro/towerdefense'
R = f'repos/{REPO}'
CORPO = '## Critérios de aceite\n- [ ] Torre atira\n- [ ] Som toca\n'


def rodar(argv, gh):
    saida = io.StringIO()
    with redirect_stdout(saida):
        codigo = cli.main(argv, gh=gh)
    return codigo, saida.getvalue()


def base(extra=None):
    r = {
        ('GET', f'{R}/milestones'): [],
        ('GET', f'{R}/pulls?state=open&per_page=100'): [],
        ('GET', f'{R}/actions/runs?per_page=1&branch=main'): {'workflow_runs': []},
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

    def test_testar(self):
        codigo, out = rodar(['testar', '--pessoa', 'Arthur'], FakeGitHub(base(), repo=REPO))
        self.assertEqual(codigo, 0)
        self.assertIn('Para testar', out)
        self.assertIn('https://site/jogo', out)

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
        p = Painel(pessoa='John', local=False, sprint={}, issues_sprint=[issue])
        out = cli._ajuda(p)
        self.assertIn('docs/TUTORIAL.md#niveis-e-prioridades', out)
        issue['labels'] = [{'name': 'em-andamento'}]
        self.assertIn('docs/TUTORIAL.md#comandos', cli._ajuda(p))

    def test_sem_pessoa_ou_invalida(self):
        for argv in (['painel'], ['ajuda', '--pessoa', 'Maria']):
            gh = FakeGitHub(base(), repo=REPO)
            codigo, out = rodar(argv, gh)
            self.assertEqual(codigo, 0)
            self.assertIn('pergunte Arthur ou John', out)
            self.assertEqual(gh.chamadas, [])

    def test_github_fora_do_ar_nao_quebra(self):
        gh = FakeGitHub({('GET', f'{R}/actions/runs?per_page=1&branch=main'):
                         GitHubIndisponivel('sem rede')}, repo=REPO)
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
            ('GET', f'{R}/issues/12'): {'number': 12, 'body': CORPO}}, repo=REPO)
        codigo, out = rodar(['questionario', '--pr', '7'], gh)
        self.assertEqual(codigo, 0)
        # 12:30 UTC = 09:30 em Brasília, qualquer que seja o fuso da máquina
        self.assertIn('Versão em teste: abcdef1 (último commit em 2026-12-01 09:30 (Brasília))', out)
        self.assertLess(out.index('Versão em teste'), out.index('Torre atira'))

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

    def test_fechar_sprint_atende_por_palavras(self):
        texto = dict(self._skills())['fechar-sprint']
        self.assertNotIn('disable-model-invocation', texto)
        self.assertIn('fechar sprint', texto.split('---')[1].lower())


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
