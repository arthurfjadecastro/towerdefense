import unittest

from tools.esteira.github import GitHubIndisponivel

from tests.esteira.fake_github import FakeGitHub
from tools.esteira.configurar import configurar
from tools.esteira.regras import (LABELS_ETAPA, LABELS_MARCO, LABELS_NIVEL, LABELS_PRIORIDADE,
                                  LABELS_SINAL, LABELS_TAMANHO, LABELS_TIPO)

REPO = 'arthurfjadecastro/towerdefense'
OK_PROT = {
    'required_pull_request_reviews': {'required_approving_review_count': 1,
                                      'require_code_owner_reviews': True},
    'enforce_admins': {'enabled': False},
    'allow_force_pushes': {'enabled': False},
    'required_status_checks': {'strict': False, 'contexts': ['testes'], 'checks': []},
}
TODAS = sorted(LABELS_ETAPA | LABELS_TIPO | LABELS_MARCO | LABELS_SINAL)
NOVAS = sorted(LABELS_NIVEL | LABELS_PRIORIDADE | LABELS_TAMANHO | {'decidido'})
P = f'repos/{REPO}'
ERRO_403 = 'gh: Upgrade to GitHub Pro or make this repository public to enable this feature. (HTTP 403)'
AVISO_403 = ('Proteção do main indisponível neste repositório (o GitHub exige repositório público '
             'ou plano Pro); o resto foi configurado.')


def _gh(labels=(), milestones=(), main=True, protecao=None):
    return FakeGitHub({
        ('GET', f'{P}/labels?per_page=100'): [{'name': n} for n in labels],
        ('GET', f'{P}/milestones?state=all&per_page=100'): [{'title': t} for t in milestones],
        ('GET', f'{P}/branches/main'): {'name': 'main'} if main else None,
        ('GET', f'{P}/branches/main/protection'): protecao,
    }, repo=REPO)


def _escritas(gh):
    return [c for c in gh.chamadas if c[0] != 'GET']


class ConfigurarTest(unittest.TestCase):
    def test_idempotente(self):
        gh = _gh(labels=TODAS + NOVAS, milestones=['Sprint 1'])
        configurar(gh, 'Sprint 1', '2026-12-07', True)
        posts = [c for c in _escritas(gh) if c[0] == 'POST']
        self.assertEqual(posts, [])

    def test_cria_labels_de_nivel_prioridade_e_tamanho(self):
        gh = _gh(labels=TODAS)
        configurar(gh, 'Sprint 1', '2026-12-07', True)
        nomes = [c[2]['name'] for c in gh.chamadas if c[0] == 'POST' and c[1].endswith('/labels')]
        self.assertEqual(sorted(nomes), NOVAS)
        self.assertIn('processo', TODAS)

    def test_cria_label_decidido(self):
        gh = _gh(labels=TODAS + sorted(LABELS_NIVEL | LABELS_PRIORIDADE | LABELS_TAMANHO))
        configurar(gh, 'Sprint 1', '2026-12-07', True)
        nomes = [c[2]['name'] for c in gh.chamadas if c[0] == 'POST' and c[1].endswith('/labels')]
        self.assertEqual(nomes, ['decidido'])

    def test_nao_recria_labels_novos_existentes(self):
        gh = _gh(labels=TODAS + NOVAS, milestones=['Sprint 1'])
        configurar(gh, 'Sprint 1', '2026-12-07', True)
        self.assertEqual([c for c in _escritas(gh) if c[0] == 'POST'], [])

    def test_segunda_execucao_nao_escreve(self):
        gh = _gh(labels=TODAS + NOVAS, milestones=['Sprint 1'], protecao=OK_PROT)
        linhas = configurar(gh, 'Sprint 1', '2026-12-07', True)
        self.assertEqual(_escritas(gh), [])
        self.assertIn('Proteção do main já configurada', linhas)

    def test_protecao_divergente_atualiza(self):
        ruim = dict(OK_PROT, enforce_admins={'enabled': True})
        gh = _gh(labels=TODAS + NOVAS, milestones=['Sprint 1'], protecao=ruim)
        linhas = configurar(gh, 'Sprint 1', '2026-12-07', True)
        self.assertEqual([c[0] for c in _escritas(gh)], ['PUT'])
        self.assertTrue(any('atualizada' in l for l in linhas))
        gh2 = _gh(protecao=ruim)
        configurar(gh2, 'Sprint 1', '2026-12-07', False)
        self.assertEqual(_escritas(gh2), [])

    def test_simulacao_nao_escreve(self):
        gh = _gh()
        linhas = configurar(gh, 'Sprint 1', '2026-12-07', False)
        self.assertEqual(_escritas(gh), [])
        self.assertTrue(any('Criar label' in l for l in linhas))
        self.assertTrue(any('Criar milestone' in l for l in linhas))

    def test_aplicar_cria_faltantes(self):
        gh = _gh(labels=['bug'])
        configurar(gh, 'Sprint 1', '2026-12-07', True)
        nomes = [c[2]['name'] for c in gh.chamadas if c[0] == 'POST' and c[1].endswith('/labels')]
        self.assertEqual(sorted(nomes), sorted(set(TODAS + NOVAS) - {'bug'}))
        ms = [c for c in gh.chamadas if c[1].endswith('/milestones') and c[0] == 'POST']
        self.assertEqual(ms[0][2], {'title': 'Sprint 1', 'due_on': '2026-12-07T23:59:59Z'})

    def test_protecao_permite_admin(self):
        gh = _gh()
        configurar(gh, 'Sprint 1', '2026-12-07', True)
        puts = [c for c in gh.chamadas if c[0] == 'PUT']
        self.assertEqual(puts[0][1], f'{P}/branches/main/protection')
        d = puts[0][2]
        self.assertIs(d['enforce_admins'], False)
        self.assertIs(d['allow_force_pushes'], False)
        self.assertIsNone(d['restrictions'])
        self.assertEqual(d['required_status_checks'], {'strict': False, 'contexts': ['testes']})
        self.assertEqual(d['required_pull_request_reviews'],
                         {'required_approving_review_count': 1, 'require_code_owner_reviews': True})

    def test_sem_main_pula_protecao(self):
        gh = _gh(main=False)
        sim = configurar(gh, 'Sprint 1', '2026-12-07', False)
        apl = configurar(gh, 'Sprint 1', '2026-12-07', True)
        self.assertFalse([c for c in gh.chamadas if c[0] == 'PUT'])
        for linhas in (sim, apl):
            self.assertTrue(any('depois que o main existir' in l for l in linhas))

    def test_protecao_403_no_get_na_simulacao_segue_com_o_resto(self):
        gh = _gh()
        gh.respostas[('GET', f'{P}/branches/main/protection')] = GitHubIndisponivel(ERRO_403)
        linhas = configurar(gh, 'Sprint 1', '2026-12-07', False)
        self.assertTrue(any('Criar label' in l for l in linhas))
        self.assertTrue(any('Criar milestone' in l for l in linhas))
        self.assertIn(AVISO_403, linhas)
        self.assertEqual(_escritas(gh), [])

    def test_protecao_403_no_put_ao_aplicar_segue_com_o_resto(self):
        gh = _gh()
        gh.respostas[('PUT', f'{P}/branches/main/protection')] = GitHubIndisponivel(ERRO_403)
        linhas = configurar(gh, 'Sprint 1', '2026-12-07', True)
        posts = [c for c in gh.chamadas if c[0] == 'POST']
        self.assertTrue(any(c[1].endswith('/labels') for c in posts))
        self.assertTrue(any(c[1].endswith('/milestones') for c in posts))
        self.assertIn(AVISO_403, linhas)

    def test_outro_erro_na_protecao_continua_propagando(self):
        gh = _gh()
        gh.respostas[('GET', f'{P}/branches/main/protection')] = GitHubIndisponivel('gh: boom (HTTP 500)')
        with self.assertRaises(GitHubIndisponivel):
            configurar(gh, 'Sprint 1', '2026-12-07', False)
        gh = _gh()
        gh.respostas[('PUT', f'{P}/branches/main/protection')] = GitHubIndisponivel('gh: boom (HTTP 500)')
        with self.assertRaises(GitHubIndisponivel):
            configurar(gh, 'Sprint 1', '2026-12-07', True)


LIMITE = ('PUT', f'{P}/interaction-limits', {'limit': 'collaborators_only', 'expiry': 'six_months'})


def _gh_publico(privado=False, limite=None, **kw):
    gh = _gh(labels=TODAS + NOVAS, milestones=['Sprint 1'], protecao=OK_PROT, **kw)
    gh.respostas[('GET', P)] = {'full_name': REPO, 'private': privado}
    gh.respostas[('GET', f'{P}/interaction-limits')] = limite
    return gh


class LimiteDeInteracaoTest(unittest.TestCase):
    """C1: repositório público, só colaboradores comentam (seis meses)."""

    def test_publico_sem_limite_aplica(self):
        gh = _gh_publico()
        linhas = configurar(gh, 'Sprint 1', '2026-12-07', True)
        self.assertEqual(_escritas(gh), [LIMITE])
        self.assertTrue(any(l.startswith('Limitar interação') for l in linhas), linhas)

    def test_publico_com_limite_vazio_aplica(self):
        gh = _gh_publico(limite={})
        configurar(gh, 'Sprint 1', '2026-12-07', True)
        self.assertEqual(_escritas(gh), [LIMITE])

    def test_simulacao_lista_sem_escrever(self):
        gh = _gh_publico()
        linhas = configurar(gh, 'Sprint 1', '2026-12-07', False)
        self.assertEqual(_escritas(gh), [])
        self.assertTrue(any(l.startswith('Limitar interação') for l in linhas), linhas)

    def test_limite_ja_ativo_nao_reaplica(self):
        gh = _gh_publico(limite={'limit': 'collaborators_only', 'origin': 'repository',
                                 'expires_at': '2027-05-01T00:00:00Z'})
        linhas = configurar(gh, 'Sprint 1', '2026-12-07', True)
        self.assertEqual(_escritas(gh), [])
        self.assertIn('Limite de interação já configurado (só colaboradores)', linhas)

    def test_outro_limite_ativo_e_trocado(self):
        gh = _gh_publico(limite={'limit': 'existing_users', 'origin': 'repository'})
        configurar(gh, 'Sprint 1', '2026-12-07', True)
        self.assertEqual(_escritas(gh), [LIMITE])

    def test_privado_nao_se_aplica(self):
        gh = _gh_publico(privado=True)
        linhas = configurar(gh, 'Sprint 1', '2026-12-07', True)
        self.assertEqual(_escritas(gh), [])
        self.assertIn('Limite de interação: não se aplica a repositório privado', linhas)
        self.assertNotIn(('GET', f'{P}/interaction-limits', None), gh.chamadas)

    def test_repositorio_ilegivel_nao_escreve(self):
        gh = _gh(labels=TODAS + NOVAS, milestones=['Sprint 1'], protecao=OK_PROT)
        linhas = configurar(gh, 'Sprint 1', '2026-12-07', True)
        self.assertEqual(_escritas(gh), [])
        self.assertTrue(any(l.startswith('Limite de interação: não consegui') for l in linhas), linhas)

    def test_403_e_404_viram_linha_e_seguem(self):
        for codigo in ('403', '404'):
            erro = GitHubIndisponivel(f'gh: Must have admin rights to Repository. (HTTP {codigo})')
            gh = _gh_publico()
            gh.respostas[LIMITE[:2]] = erro
            linhas = configurar(gh, 'Sprint 1', '2026-12-07', True)
            self.assertTrue(any(l.startswith('Limite de interação indisponível') for l in linhas), linhas)
            self.assertIn('Proteção do main já configurada', linhas)
            gh = _gh_publico()
            gh.respostas[('GET', f'{P}/interaction-limits')] = erro
            linhas = configurar(gh, 'Sprint 1', '2026-12-07', False)
            self.assertTrue(any(l.startswith('Limite de interação indisponível') for l in linhas), linhas)
            self.assertEqual(_escritas(gh), [])

    def test_403_na_protecao_ainda_confere_o_limite(self):
        gh = _gh_publico()
        gh.respostas[('GET', f'{P}/branches/main/protection')] = GitHubIndisponivel(ERRO_403)
        linhas = configurar(gh, 'Sprint 1', '2026-12-07', True)
        self.assertIn(AVISO_403, linhas)
        self.assertEqual(_escritas(gh), [LIMITE])

    def test_outro_erro_propaga(self):
        gh = _gh_publico()
        gh.respostas[LIMITE[:2]] = GitHubIndisponivel('gh: boom (HTTP 500)')
        with self.assertRaises(GitHubIndisponivel):
            configurar(gh, 'Sprint 1', '2026-12-07', True)


if __name__ == '__main__':
    unittest.main()
