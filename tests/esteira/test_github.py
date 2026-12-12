import json
import sys
import threading
import time
import unittest
from unittest import mock

from concurrent.futures import ThreadPoolExecutor

import esteira.github as github_mod
from esteira.github import (CODIGO_LENTO, LENTO, GitHub, GitHubIndisponivel, GitHubLento, executar_gh,
                            repo_do_remoto)
from tests.esteira.fake_github import FakeGitHub


class TestRepoDoRemoto(unittest.TestCase):
    def test_formatos(self):
        self.assertEqual(repo_do_remoto('https://github.com/a/b.git'), 'a/b')
        self.assertEqual(repo_do_remoto('git@github.com:a/b.git'), 'a/b')
        self.assertEqual(repo_do_remoto('http://127.0.0.1:9999/git/a/b'), 'a/b')

    def test_ssh_com_esquema_e_porta(self):
        self.assertEqual(repo_do_remoto('ssh://git@github.com/a/b.git'), 'a/b')
        self.assertEqual(repo_do_remoto('ssh://git@github.com:22/a/b.git'), 'a/b')
        self.assertEqual(repo_do_remoto('https://github.com:443/a/b'), 'a/b')

    def test_invalido(self):
        self.assertIsNone(repo_do_remoto(''))


class TestGitHub(unittest.TestCase):
    def setUp(self):
        self.chamadas = []
        self.retorno = (0, '{"ok": true}')

        def executar(args, entrada, timeout):
            self.chamadas.append((args, entrada))
            self.timeouts.append(timeout)
            return self.retorno

        self.timeouts = []

        self.gh = GitHub('a/b', executar)

    def test_get(self):
        self.assertEqual(self.gh.get('repos/a/b/issues'), {'ok': True})
        self.assertEqual(self.chamadas[0][0], ['gh', 'api', '-X', 'GET', 'repos/a/b/issues'])

    def test_post_envia_json_pelo_stdin(self):
        self.gh.post('repos/a/b/issues', {'title': 'x'})
        args, entrada = self.chamadas[0]
        self.assertEqual(args, ['gh', 'api', '-X', 'POST', 'repos/a/b/issues', '--input', '-'])
        self.assertEqual(json.loads(entrada), {'title': 'x'})

    def test_put_patch_delete(self):
        self.gh.put('p', {'a': 1})
        self.gh.patch('p', {'a': 1})
        self.retorno = (0, '')
        self.assertIsNone(self.gh.delete('p'))
        self.assertEqual([c[0][3] for c in self.chamadas], ['PUT', 'PATCH', 'DELETE'])

    def test_404_no_get_devolve_none(self):
        self.retorno = (1, 'gh: Not Found (HTTP 404)')
        self.assertIsNone(self.gh.get('x'))

    def test_outro_erro_vira_indisponivel(self):
        self.retorno = (1, 'gh: HTTP 500')
        with self.assertRaises(GitHubIndisponivel):
            self.gh.get('x')
        with self.assertRaises(GitHubIndisponivel):
            self.gh.post('x', {})

    def test_404_fora_do_get_e_erro(self):
        self.retorno = (1, 'HTTP 404')
        with self.assertRaises(GitHubIndisponivel):
            self.gh.patch('x', {})

    def test_json_invalido(self):
        self.retorno = (0, 'nao e json')
        with self.assertRaises(GitHubIndisponivel):
            self.gh.get('x')

    def test_saida_vazia_devolve_none(self):
        self.retorno = (0, '')
        self.assertIsNone(self.gh.get('x'))


class TestTempo(unittest.TestCase):
    """Achado 8: cada chamada tem limite de tempo e a coleta tem um prazo total."""

    def test_executar_gh_respeita_o_limite(self):
        inicio = time.monotonic()
        codigo, saida = executar_gh([sys.executable, '-c', 'import time; time.sleep(5)'], timeout=0.5)
        self.assertLess(time.monotonic() - inicio, 4)
        self.assertNotEqual(codigo, 0)
        self.assertIn('GitHub lento; tente de novo', saida)

    def _gh(self, timeout, prazo, passo, retorno=(0, '{}')):
        self.agora, self.limites = 0.0, []

        def relogio():
            return self.agora

        def executar(args, entrada, limite):
            self.limites.append(limite)
            self.agora += passo
            return retorno
        return GitHub('a/b', executar, timeout=timeout, prazo=prazo, relogio=relogio)

    def test_limite_por_chamada_e_padrao(self):
        gh = self._gh(timeout=10, prazo=None, passo=1)
        gh.get('x')
        self.assertEqual(self.limites, [10])

    def test_prazo_total_encurta_e_depois_para(self):
        gh = self._gh(timeout=10, prazo=25, passo=10)
        gh.get('a')
        gh.get('b')
        gh.get('c')  # só restavam 5 s
        with self.assertRaises(GitHubLento) as e:
            gh.get('d')
        self.assertEqual(self.limites, [10, 10, 5])
        self.assertEqual(str(e.exception), 'GitHub lento; tente de novo')
        self.assertIsInstance(e.exception, GitHubIndisponivel)

    def test_chamada_que_estourou_o_limite_vira_lento(self):
        gh = self._gh(timeout=10, prazo=None, passo=0, retorno=(124, 'GitHub lento; tente de novo'))
        with self.assertRaises(GitHubLento):
            gh.get('x')


class TestGetVarios(unittest.TestCase):
    """#194: vários caminhos de uma vez, no máximo CHAMADAS_EM_PARALELO ao mesmo tempo.

    Sem `sleep`: a ordem entre as threads é forçada com eventos e barreiras."""

    def _gh(self, responder, **kw):
        self.chamadas, self.limites = [], []
        trava = threading.Lock()

        def executar(args, entrada, limite):
            with trava:
                self.chamadas.append(args[4])
                self.limites.append(limite)
            return responder(args[4])
        return GitHub('a/b', executar, **kw)

    def test_ordem_das_respostas_e_a_dos_caminhos(self):
        b_terminou = threading.Event()

        def responder(c):
            if c == 'a':  # 'a' só termina depois de 'b': a resposta continua na ordem dos caminhos
                self.assertTrue(b_terminou.wait(10))
            if c == 'b':
                b_terminou.set()
            return 0, json.dumps({'c': c})
        gh = self._gh(responder)
        self.assertEqual(gh.get_varios(['a', 'b', 'c']), [{'c': 'a'}, {'c': 'b'}, {'c': 'c'}])

    def test_404_no_meio_vira_none(self):
        gh = self._gh(lambda c: (1, 'gh: Not Found (HTTP 404)') if c == 'b' else (0, f'"{c}"'))
        self.assertEqual(gh.get_varios(['a', 'b', 'c']), ['a', None, 'c'])

    def test_lista_vazia_nao_chama(self):
        gh = self._gh(lambda c: (0, '{}'))
        self.assertEqual(gh.get_varios([]), [])
        self.assertEqual(self.chamadas, [])

    def test_um_caminho_so_chama_direto_sem_pool(self):
        gh = self._gh(lambda c: (0, '[1]'))
        with mock.patch.object(github_mod, 'ThreadPoolExecutor', side_effect=AssertionError('pool')):
            self.assertEqual(gh.get_varios(['a']), [[1]])
        self.assertEqual(self.chamadas, ['a'])

    def test_varios_caminhos_usam_o_pool(self):
        gh = self._gh(lambda c: (0, '[1]'))
        with mock.patch.object(github_mod, 'ThreadPoolExecutor', side_effect=AssertionError('pool')):
            with self.assertRaises(AssertionError):
                gh.get_varios(['a', 'b'])

    def test_excecao_no_meio_e_levantada_e_as_ja_comecadas_terminam(self):
        a_comecou, b_falhou, terminou = threading.Event(), threading.Event(), []

        def responder(c):
            if c == 'a':
                a_comecou.set()
                self.assertTrue(b_falhou.wait(10))  # 'a' já tinha começado quando 'b' falhou
                terminou.append('a')
                return 0, '"a"'
            self.assertTrue(a_comecou.wait(10))  # 'b' só falha depois de 'a' começar
            b_falhou.set()
            return 1, 'gh: HTTP 500'
        gh = self._gh(responder)
        with self.assertRaises(GitHubIndisponivel) as e:
            gh.get_varios(['a', 'b'])
        self.assertIn('HTTP 500', str(e.exception))
        self.assertEqual(terminou, ['a'])

    def test_a_primeira_excecao_na_ordem_dos_caminhos(self):
        a_comecou, b_falhou = threading.Event(), threading.Event()

        def responder(c):
            if c == 'a':
                a_comecou.set()
                self.assertTrue(b_falhou.wait(10))  # 'b' falha primeiro no tempo
                return 1, 'erro de a'
            self.assertTrue(a_comecou.wait(10))  # mas só depois de 'a' começar
            b_falhou.set()
            return 1, 'erro de b'
        gh = self._gh(responder)
        with self.assertRaises(GitHubIndisponivel) as e:
            gh.get_varios(['a', 'b'])
        self.assertEqual(str(e.exception), 'erro de a')

    def _dois_ao_mesmo_tempo(self, respostas):
        """Os dois caminhos começam juntos (barreira) e respondem `respostas[caminho]`."""
        juntos = threading.Barrier(2, timeout=10)

        def responder(c):
            juntos.wait()
            return respostas[c]
        return self._gh(responder)

    def test_erro_que_nao_e_lentidao_vence_a_lentidao(self):
        gh = self._dois_ao_mesmo_tempo({'a': (CODIGO_LENTO, LENTO), 'b': (1, 'gh: HTTP 500')})
        with self.assertRaises(GitHubIndisponivel) as e:
            gh.get_varios(['a', 'b'])
        self.assertNotIsInstance(e.exception, GitHubLento)
        self.assertEqual(str(e.exception), 'gh: HTTP 500')

    def test_so_lentidao_levanta_lento(self):
        gh = self._dois_ao_mesmo_tempo({'a': (CODIGO_LENTO, LENTO), 'b': (CODIGO_LENTO, LENTO)})
        with self.assertRaises(GitHubLento):
            gh.get_varios(['a', 'b'])

    def test_as_que_nao_comecaram_nao_sao_feitas(self):
        # com uma chamada por vez, a ordem é fixa: depois da falha de 'b', 'c' e 'd' não são chamados
        gh = self._gh(lambda c: (CODIGO_LENTO, LENTO) if c == 'b' else (0, '{}'))
        with mock.patch.object(github_mod, 'CHAMADAS_EM_PARALELO', 1):
            with self.assertRaises(GitHubLento):
                gh.get_varios(['a', 'b', 'c', 'd'])
        self.assertEqual(self.chamadas, ['a', 'b'])

    def test_prazo_acabado_levanta_lento_sem_chamar(self):
        agora = [0.0]
        gh = self._gh(lambda c: (0, '{}'), timeout=10, prazo=5, relogio=lambda: agora[0])
        agora[0] = 6.0
        with self.assertRaises(GitHubLento):
            gh.get_varios(['a', 'b', 'c'])
        self.assertEqual(self.chamadas, [])

    def test_cada_chamada_do_lote_respeita_o_que_resta_do_prazo(self):
        agora = [0.0]
        gh = self._gh(lambda c: (0, '{}'), timeout=10, prazo=25, relogio=lambda: agora[0])
        agora[0] = 21.0
        gh.get_varios(['a', 'b', 'c'])
        self.assertEqual(self.limites, [4.0, 4.0, 4.0])

    def test_nunca_mais_que_o_limite_ao_mesmo_tempo(self):
        n = github_mod.CHAMADAS_EM_PARALELO
        self.assertEqual(n, 6)
        trava, em_curso, maximo = threading.Lock(), [0], [0]
        barreira = threading.Barrier(n, timeout=10)  # só passa quando n chamadas estão em curso

        def responder(c):
            with trava:
                em_curso[0] += 1
                maximo[0] = max(maximo[0], em_curso[0])
            barreira.wait()
            with trava:
                em_curso[0] -= 1
            return 0, f'"{c}"'
        gh = self._gh(responder)
        caminhos = [f'p{i}' for i in range(2 * n)]
        self.assertEqual(gh.get_varios(caminhos), caminhos)
        self.assertEqual(maximo[0], n)

    def test_o_pool_nunca_tem_mais_que_o_limite(self):
        tamanhos = []

        class Espiao(ThreadPoolExecutor):
            def __init__(self, max_workers=None, **kw):
                tamanhos.append(max_workers)
                super().__init__(max_workers, **kw)
        gh = self._gh(lambda c: (0, '{}'))
        with mock.patch.object(github_mod, 'ThreadPoolExecutor', Espiao):
            gh.get_varios([f'p{i}' for i in range(20)])
            gh.get_varios(['a', 'b', 'c'])
        self.assertEqual(tamanhos, [6, 3])

    def test_a_falha_leva_o_que_ja_tinha_chegado(self):
        gh = self._gh(lambda c: (1, 'gh: HTTP 500') if c == 'c' else
                      (1, 'HTTP 404') if c == 'b' else (0, f'"{c}"'))
        with mock.patch.object(github_mod, 'CHAMADAS_EM_PARALELO', 1):
            with self.assertRaises(GitHubIndisponivel) as e:
                gh.get_varios(['a', 'b', 'c', 'd'])
        self.assertEqual(getattr(e.exception, 'parcial', None), {0: 'a', 1: None})

    # #228: a consulta opcional recusada (erro que não é lentidão) não derruba o lote
    def test_opcional_recusada_vem_como_erro_e_o_lote_segue(self):
        gh = self._gh(lambda c: (1, 'gh: HTTP 403') if c == 'b' else (0, f'"{c}"'))
        with mock.patch.object(github_mod, 'CHAMADAS_EM_PARALELO', 1):  # ordem fixa: 'c' e 'd' depois de 'b'
            r = gh.get_varios(['a', 'b', 'c', 'd'], opcionais={'b'})
        self.assertEqual(self.chamadas, ['a', 'b', 'c', 'd'])
        self.assertEqual([r[0], r[2], r[3]], ['a', 'c', 'd'])
        self.assertIsInstance(r[1], GitHubIndisponivel)
        self.assertEqual(str(r[1]), 'gh: HTTP 403')

    def test_opcional_lenta_tambem_vem_como_erro_e_o_lote_segue(self):
        gh = self._gh(lambda c: (CODIGO_LENTO, LENTO) if c == 'b' else (0, f'"{c}"'))
        with mock.patch.object(github_mod, 'CHAMADAS_EM_PARALELO', 1):
            r = gh.get_varios(['a', 'b', 'c'], opcionais={'b'})
        self.assertEqual(self.chamadas, ['a', 'b', 'c'])
        self.assertEqual([r[0], r[2]], ['a', 'c'])
        self.assertIsInstance(r[1], GitHubLento)

    def test_prazo_acabado_ainda_levanta_lento_mesmo_com_opcional(self):
        """O opcional lento não esconde o fim do prazo: a primeira não opcional já levanta."""
        agora = [0.0]
        gh = self._gh(lambda c: (0, '{}'), timeout=10, prazo=5, relogio=lambda: agora[0])
        agora[0] = 6.0
        with mock.patch.object(github_mod, 'CHAMADAS_EM_PARALELO', 1):
            with self.assertRaises(GitHubLento) as e:
                gh.get_varios(['a', 'b', 'c'], opcionais={'a'})
        self.assertEqual(self.chamadas, [])
        self.assertIsInstance(e.exception.parcial[0], GitHubLento)

    def test_outra_falha_com_opcional_recusada_leva_o_erro_da_opcional_no_parcial(self):
        gh = self._gh(lambda c: (1, f'gh: HTTP 403 em {c}') if c in ('b', 'c') else (0, f'"{c}"'))
        with mock.patch.object(github_mod, 'CHAMADAS_EM_PARALELO', 1):
            with self.assertRaises(GitHubIndisponivel) as e:
                gh.get_varios(['a', 'b', 'c', 'd'], opcionais={'b'})
        self.assertEqual(str(e.exception), 'gh: HTTP 403 em c')
        self.assertEqual(sorted(e.exception.parcial), [0, 1])
        self.assertIsInstance(e.exception.parcial[1], GitHubIndisponivel)

    def test_sem_opcionais_a_recusa_derruba_o_lote_como_antes(self):
        gh = self._gh(lambda c: (1, 'gh: HTTP 403') if c == 'b' else (0, '{}'))
        with mock.patch.object(github_mod, 'CHAMADAS_EM_PARALELO', 1):
            with self.assertRaises(GitHubIndisponivel):
                gh.get_varios(['a', 'b', 'c'])
        self.assertEqual(self.chamadas, ['a', 'b'])


class TestFakeGitHub(unittest.TestCase):
    def test_get_varios_com_opcional_recusada_segue_como_o_cliente(self):
        # as classes que a coleta do painel usa (`tools.esteira`), não as de `esteira.github` deste arquivo
        from tools.esteira.github import GitHubIndisponivel, GitHubLento
        f = FakeGitHub({('GET', 'a'): [1], ('GET', 'b'): GitHubIndisponivel('gh: HTTP 403'), ('GET', 'c'): [3]})
        r = f.get_varios(['a', 'b', 'c'], opcionais={'b'})
        self.assertEqual([r[0], r[2]], [[1], [3]])
        self.assertIsInstance(r[1], GitHubIndisponivel)
        f2 = FakeGitHub({('GET', 'b'): GitHubLento('lento')})
        r2 = f2.get_varios(['a', 'b', 'c'], opcionais={'b'})
        self.assertIsInstance(r2[1], GitHubLento)
        self.assertEqual([c[1] for c in f2.chamadas], ['a', 'b', 'c'])
        with self.assertRaises(GitHubLento):  # lentidão de quem não é opcional continua parando
            f2.get_varios(['a', 'b', 'c'])

    def test_get_varios_em_serie_e_registrado(self):
        f = FakeGitHub({('GET', 'a'): [1], ('GET', 'c'): [3]})
        self.assertEqual(f.get_varios(['a', 'b', 'c']), [[1], None, [3]])
        self.assertEqual(f.chamadas, [('GET', 'a', None), ('GET', 'b', None), ('GET', 'c', None)])
        f.get_varios([])
        f.get_varios(['d'])
        self.assertEqual(f.lotes, [['a', 'b', 'c'], ['d']])

    def test_get_varios_para_na_excecao(self):
        f = FakeGitHub({('GET', 'b'): GitHubLento('lento')})
        with self.assertRaises(GitHubLento) as e:
            f.get_varios(['a', 'b', 'c'])
        self.assertEqual([c[1] for c in f.chamadas], ['a', 'b'])
        self.assertEqual(getattr(e.exception, 'parcial', None), {0: None})

    def test_registra_chamadas_e_responde(self):
        f = FakeGitHub({('GET', 'a'): [1]})
        self.assertEqual(f.get('a'), [1])
        self.assertIsNone(f.get('b'))
        f.post('c', {'k': 1})
        f.delete('d')
        self.assertEqual(f.chamadas, [('GET', 'a', None), ('GET', 'b', None),
                                      ('POST', 'c', {'k': 1}), ('DELETE', 'd', None)])

    def test_excecao_como_resposta(self):
        f = FakeGitHub({('GET', 'a'): GitHubIndisponivel('fora')})
        with self.assertRaises(GitHubIndisponivel):
            f.get('a')


class TestLimiteDeLista(unittest.TestCase):
    """#194: as chamadas de lista podem ter um limite por chamada próprio, sempre dentro do prazo."""

    def _gh(self, prazo=None):
        self.agora, self.limites = 0.0, []

        def executar(args, entrada, limite):
            self.limites.append((args[4], limite))
            return 0, '[]'
        return GitHub('a/b', executar, timeout=10, prazo=prazo, relogio=lambda: self.agora)

    def test_lista_usa_o_limite_de_lista(self):
        gh = self._gh()
        gh.get('lista', limite=25)
        gh.get_varios(['l1', 'l2'], limite=25)
        self.assertEqual(sorted(self.limites), [('l1', 25), ('l2', 25), ('lista', 25)])

    def test_chamada_por_item_usa_o_limite_normal(self):
        gh = self._gh()
        gh.get('item')
        gh.get_varios(['i1', 'i2'])
        self.assertEqual(sorted(self.limites), [('i1', 10), ('i2', 10), ('item', 10)])

    def test_com_pouco_prazo_vale_o_que_resta(self):
        gh = self._gh(prazo=40)
        self.agora = 30.0
        gh.get('lista', limite=25)
        self.agora = 38.0
        gh.get_varios(['l1', 'l2'], limite=25)
        gh.get('item')
        self.assertEqual(sorted(self.limites), [('item', 2.0), ('l1', 2.0), ('l2', 2.0), ('lista', 10.0)])

    def test_fake_guarda_o_limite_de_cada_chamada(self):
        f = FakeGitHub()
        f.get('a', limite=25)
        f.get_varios(['b', 'c'], limite=25)
        f.get('d')
        self.assertEqual(getattr(f, 'limites', None), {'a': 25, 'b': 25, 'c': 25, 'd': None})


COMMITS = 'repos/a/b/pulls/7/commits?per_page=100'


def _commits(n, inicio=0):
    return [{'sha': f'c{k}', 'commit': {'message': 'x'}} for k in range(inicio, inicio + n)]


class TestTodosOsCommitsDoPr(unittest.TestCase):
    """#261: o PR do marco passa de 100 commits; a leitura pagina de 100 em 100 (`&page=N`)."""

    def _gh(self, paginas):
        r = {('GET', COMMITS): paginas[0]}
        for n, pagina in enumerate(paginas[1:], 2):
            r[('GET', f'{COMMITS}&page={n}')] = pagina
        return FakeGitHub(r, repo='a/b')

    def test_menos_de_100_le_uma_pagina_so(self):
        from esteira.github import todos_os_commits_do_pr
        gh = self._gh([_commits(99)])
        self.assertEqual(len(todos_os_commits_do_pr(gh, 7)), 99)
        self.assertEqual([c for _, c, _ in gh.chamadas], [COMMITS])

    def test_150_commits_em_duas_paginas(self):
        from esteira.github import todos_os_commits_do_pr
        gh = self._gh([_commits(100), _commits(50, 100)])
        todos = todos_os_commits_do_pr(gh, 7)
        self.assertEqual([c['sha'] for c in todos], [f'c{k}' for k in range(150)])
        self.assertEqual([c for _, c, _ in gh.chamadas], [COMMITS, f'{COMMITS}&page=2'])

    def test_pagina_cheia_segue_e_vazia_para(self):
        from esteira.github import todos_os_commits_do_pr
        gh = self._gh([_commits(100), _commits(100, 100), []])
        self.assertEqual(len(todos_os_commits_do_pr(gh, 7)), 200)
        self.assertEqual([c for _, c, _ in gh.chamadas], [COMMITS, f'{COMMITS}&page=2', f'{COMMITS}&page=3'])

    def test_sem_resposta_e_lista_vazia(self):
        from esteira.github import todos_os_commits_do_pr
        self.assertEqual(todos_os_commits_do_pr(FakeGitHub(repo='a/b'), 7), [])

    def test_primeira_pagina_ja_lida_nao_e_buscada_de_novo(self):
        from esteira.github import todos_os_commits_do_pr
        gh = self._gh([None, _commits(50, 100)])
        todos = todos_os_commits_do_pr(gh, 7, primeira_pagina=_commits(100))
        self.assertEqual(len(todos), 150)
        self.assertEqual([c for _, c, _ in gh.chamadas], [f'{COMMITS}&page=2'])
        gh = self._gh([None])
        self.assertEqual(len(todos_os_commits_do_pr(gh, 7, primeira_pagina=_commits(3))), 3)
        self.assertEqual(gh.chamadas, [])

    def test_lentidao_na_pagina_seguinte_sobe(self):
        from esteira.github import todos_os_commits_do_pr
        gh = self._gh([_commits(100), GitHubLento(LENTO)])
        with self.assertRaises(GitHubLento):
            todos_os_commits_do_pr(gh, 7)


class TestTodasAsPaginas(unittest.TestCase):
    """#261: uma leitura paginada só, para qualquer lista (comentários, eventos, commits)."""

    CAMINHO = 'repos/a/b/issues/7/comments?per_page=100'

    def test_150_comentarios_em_duas_paginas(self):
        from esteira.github import todas_as_paginas
        gh = FakeGitHub({('GET', self.CAMINHO): [{'id': k} for k in range(100)],
                         ('GET', f'{self.CAMINHO}&page=2'): [{'id': k} for k in range(100, 150)]}, repo='a/b')
        self.assertEqual([c['id'] for c in todas_as_paginas(gh, self.CAMINHO)], list(range(150)))
        self.assertEqual([c for _, c, _ in gh.chamadas], [self.CAMINHO, f'{self.CAMINHO}&page=2'])

    def test_menos_de_100_uma_pagina_e_sem_resposta_lista_vazia(self):
        from esteira.github import todas_as_paginas
        gh = FakeGitHub({('GET', self.CAMINHO): [{'id': 1}]}, repo='a/b')
        self.assertEqual(todas_as_paginas(gh, self.CAMINHO), [{'id': 1}])
        self.assertEqual(len(gh.chamadas), 1)
        self.assertEqual(todas_as_paginas(FakeGitHub(repo='a/b'), self.CAMINHO), [])

    def test_primeira_pagina_ja_lida(self):
        from esteira.github import todas_as_paginas
        gh = FakeGitHub({('GET', f'{self.CAMINHO}&page=2'): [{'id': 100}]}, repo='a/b')
        todos = todas_as_paginas(gh, self.CAMINHO, primeira_pagina=[{'id': k} for k in range(100)])
        self.assertEqual(len(todos), 101)
        self.assertEqual([c for _, c, _ in gh.chamadas], [f'{self.CAMINHO}&page=2'])

    def test_os_commits_usam_a_mesma_leitura(self):
        import inspect
        from esteira import github
        self.assertIn('todas_as_paginas(', inspect.getsource(github.todos_os_commits_do_pr))


class TestTetoDePaginas(unittest.TestCase):
    """#261: chegar ao teto de páginas não corta em silêncio: `todas_as_paginas` levanta `ListaIncompleta`."""

    CAMINHO = 'repos/a/b/issues/7/comments?per_page=100'

    def _gh(self, ultima):
        """Páginas 1 a 19 cheias; a 20ª com `ultima` itens."""
        from esteira.github import TETO_DE_PAGINAS
        r = {('GET', self.CAMINHO): [{'id': 0}] * 100}
        for n in range(2, TETO_DE_PAGINAS):
            r[('GET', f'{self.CAMINHO}&page={n}')] = [{'id': n}] * 100
        r[('GET', f'{self.CAMINHO}&page={TETO_DE_PAGINAS}')] = [{'id': TETO_DE_PAGINAS}] * ultima
        return FakeGitHub(r, repo='a/b')

    def test_teto_atingido_levanta_com_o_que_veio(self):
        from esteira.github import ListaIncompleta, todas_as_paginas
        with self.assertRaises(ListaIncompleta) as e:
            todas_as_paginas(self._gh(100), self.CAMINHO)
        self.assertEqual(len(e.exception.itens), 2000)
        self.assertEqual(e.exception.caminho, self.CAMINHO)

    def test_logo_abaixo_do_teto_le_tudo(self):
        from esteira.github import todas_as_paginas
        self.assertEqual(len(todas_as_paginas(self._gh(99), self.CAMINHO)), 1999)

    def test_commits_no_teto_seguem_como_antes(self):
        from esteira.github import TETO_DE_PAGINAS, todos_os_commits_do_pr
        caminho = 'repos/a/b/pulls/7/commits?per_page=100'
        r = {('GET', caminho): [{'sha': 'x'}] * 100}
        for n in range(2, TETO_DE_PAGINAS + 1):
            r[('GET', f'{caminho}&page={n}')] = [{'sha': 'x'}] * 100
        self.assertEqual(len(todos_os_commits_do_pr(FakeGitHub(r, repo='a/b'), 7)), 2000)
