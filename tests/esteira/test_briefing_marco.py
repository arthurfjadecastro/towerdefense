"""#211: o briefing mostra o marco atual (docs/ROADMAP.md, seção "Marco atual") no lugar da sprint."""
import datetime as dt
import tempfile
import unittest
from pathlib import Path
from unittest import mock

from tests.esteira.gancho_briefing import carregar

SECAO = ('## Marco atual\n\n- Marco: 1 · Núcleo\n- Etiqueta: marco-1\n'
         '- Objetivo: núcleo bom de jogar\n- Sai quando: os ajustes se esgotarem\n')


class TestBriefingDoMarco(unittest.TestCase):
    def setUp(self):
        self.b = carregar()
        for nome, valor in (('commits_desde', []), ('nao_enviados', 0), ('painel_texto', 'PAINEL')):
            patch = mock.patch.object(self.b, nome, return_value=valor)
            patch.start()
            self.addCleanup(patch.stop)

    def _montar(self, roadmap: str | None) -> str:
        raiz = Path(tempfile.mkdtemp())
        if roadmap is not None:
            (raiz / 'docs').mkdir()
            (raiz / 'docs' / 'ROADMAP.md').write_text(roadmap, encoding='utf-8')
        with mock.patch.object(self.b, 'ROOT', raiz), mock.patch.object(self.b, 'CONFIG', raiz / 'nao-existe.json'):
            return self.b.montar('Arthur', dt.datetime(2026, 12, 9, tzinfo=dt.timezone.utc))

    def test_secao_do_marco_com_marco_objetivo_e_sai_quando(self):
        linhas = self._montar('# R\n\n' + SECAO).splitlines()
        i = linhas.index('## Marco (docs/ROADMAP.md)')
        self.assertEqual(linhas[i + 1:i + 4], ['Marco: 1 · Núcleo', 'Objetivo: núcleo bom de jogar',
                                               'Sai quando: os ajustes se esgotarem'])

    def test_sem_a_secao_avisa(self):
        for roadmap in ('# R\n\n## Sprint atual\n- Sprint: 1\n', None):
            with self.subTest(roadmap=roadmap):
                texto = self._montar(roadmap)
                self.assertIn('Seção "Marco atual" não encontrada no ROADMAP.', texto)
                self.assertIn('PAINEL', texto)

    def test_marco_sem_etiqueta_valida_e_sem_marco(self):
        for etiqueta in ('', '- Etiqueta: marco-9\n', '- Etiqueta: refinando\n'):
            with self.subTest(etiqueta=etiqueta):
                texto = self._montar('# R\n\n## Marco atual\n\n- Marco: 2 · Eras\n' + etiqueta
                                     + '- Objetivo: eras\n- Sai quando: teste feito\n')
                linhas = texto.splitlines()
                self.assertNotIn('## Marco (docs/ROADMAP.md)', linhas)
                i = linhas.index('## Marco')
                self.assertEqual(linhas[i + 1],
                                 'Sem marco atual: a seção "Marco atual" do ROADMAP não tem uma etiqueta de marco válida.')
                self.assertNotIn('Marco: 2 · Eras', linhas)

    def test_nao_fala_em_sprint(self):
        for roadmap in ('# R\n\n' + SECAO, None):
            with self.subTest(roadmap=roadmap):
                self.assertNotIn('sprint', self._montar(roadmap).lower())

    def test_painel_recebe_o_marco(self):
        self._montar('# R\n\n' + SECAO)
        marco = self.b.painel_texto.call_args[0][1]
        self.assertEqual((marco['Marco'], marco['Etiqueta']), ('1 · Núcleo', 'marco-1'))


if __name__ == '__main__':
    unittest.main()
