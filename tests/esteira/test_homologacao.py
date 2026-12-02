import unittest

from tests.esteira.fake_github import FakeGitHub
from tools.esteira.github import GitHubIndisponivel
from tools.esteira.homologacao import (
    MARCADOR, criterios_da_issue, formatar_comentario, ler_homologacoes,
    questionario, registrar)
from tools.esteira.regras import Homologacao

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
        lida = ler_homologacoes([{'user': {'login': 'a'}, 'body': c}])[0]
        self.assertEqual(lida.comentario, h.comentario)
        self.assertEqual(lida.criterios, h.criterios)

    def test_remover_label_ausente_nao_quebra(self):
        base = 'repos/arthurfjadecastro/towerdefense/issues/7'
        gh = FakeGitHub({('DELETE', base + '/labels/homologacao'):
                         GitHubIndisponivel('gh: Label does not exist (HTTP 404)')})
        acoes = registrar(gh, 7, hom(veredito='nao'), 'arthur')
        self.assertTrue(acoes)

    def test_outro_erro_ao_remover_label_continua_falhando(self):
        base = 'repos/arthurfjadecastro/towerdefense/issues/7'
        gh = FakeGitHub({('DELETE', base + '/labels/homologacao'):
                         GitHubIndisponivel('sem rede')})
        with self.assertRaises(GitHubIndisponivel):
            registrar(gh, 7, hom(veredito='nao'), 'arthur')

    def test_veredito_nao_aplica_refazer(self):
        gh = FakeGitHub()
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
        gh = FakeGitHub()
        registrar(gh, 7, hom(), 'arthur')
        dados = [d for m, c, d in gh.chamadas if c.endswith('/labels')]
        self.assertEqual(dados, [{'labels': ['homologado']}])

    def test_john_nao_homologa_pr_do_john(self):
        gh = FakeGitHub()
        registrar(gh, 7, hom(pessoa='John', login='Johnmaycon15'), 'john')
        self.assertFalse([c for m, c, d in gh.chamadas if c.endswith('/labels')])

    def test_john_homologa_pr_do_agente(self):
        gh = FakeGitHub()
        registrar(gh, 7, hom(pessoa='John', login='Johnmaycon15'), 'agente')
        dados = [d for m, c, d in gh.chamadas if c.endswith('/labels')]
        self.assertEqual(dados, [{'labels': ['homologado']}])

    def test_arthur_homologa_pr_do_john(self):
        gh = FakeGitHub()
        registrar(gh, 7, hom(), 'john')
        dados = [d for m, c, d in gh.chamadas if c.endswith('/labels')]
        self.assertEqual(dados, [{'labels': ['homologado']}])

    def test_ressalvas_cria_issue(self):
        gh = FakeGitHub()
        registrar(gh, 7, hom(veredito='ressalvas', comentario='o som falha'), 'arthur')
        criadas = [d for m, c, d in gh.chamadas
                   if (m, c) == ('POST', 'repos/arthurfjadecastro/towerdefense/issues')]
        self.assertEqual(len(criadas), 1)
        self.assertEqual(criadas[0]['labels'], ['entrada', 'mudanca'])
        self.assertIn('o som falha', criadas[0]['body'])


if __name__ == '__main__':
    unittest.main()
