"""#211: teste de guarda. A esteira é um Kanban por marcos; a sprint não pode voltar nos arquivos vivos.

Ficam de fora os registros históricos: `docs/superpowers/`, `docs/MVP_ESCOPO.md`, `docs/STATUS_V0.md`,
a seção "Histórico de ajustes" do roadmap e os próprios testes (que podem citar a palavra).
"""
import re
import unittest
from pathlib import Path

from tools.esteira.painel import ler_marco
from tools.esteira.regras import LABELS_MARCO

RAIZ = Path(__file__).resolve().parents[2]
PASTAS = ('tools', '.claude/skills', '.claude/hooks')
ARQUIVOS = ('CLAUDE.md', 'docs/TUTORIAL.md')
PALAVRA = re.compile('sprint', re.I)
HISTORICO = '## Histórico de ajustes'


def _texto(caminho: Path) -> str | None:
    """O conteúdo do arquivo, ou None se não for texto (binário, cache do Python)."""
    if '__pycache__' in caminho.parts:
        return None
    try:
        return caminho.read_text(encoding='utf-8')
    except (OSError, UnicodeDecodeError):
        return None


def _ocorrencias(caminho: Path, texto: str, ate: int | None = None) -> list[str]:
    linhas = texto.splitlines()
    if ate is not None:
        linhas = linhas[:ate]
    nome = caminho.relative_to(RAIZ).as_posix()
    return [f'{nome}:{n}: {linha.strip()}' for n, linha in enumerate(linhas, 1) if PALAVRA.search(linha)]


class SemSprint(unittest.TestCase):
    def test_nenhum_arquivo_vivo_fala_em_sprint(self):
        achados = []
        for arquivo in ARQUIVOS:  # lidos sem engolir erro: se sumirem ou mudarem de nome, o teste falha
            caminho = RAIZ / arquivo
            texto = caminho.read_text(encoding='utf-8')
            self.assertTrue(texto.strip(), f'{arquivo} está vazio')
            achados += _ocorrencias(caminho, texto)
        for pasta in PASTAS:
            self.assertTrue((RAIZ / pasta).is_dir(), f'a pasta {pasta} não existe: o teste não varreria nada')
            lidos = 0
            for caminho in sorted(p for p in (RAIZ / pasta).rglob('*') if p.is_file()):
                texto = _texto(caminho)
                if texto is not None:
                    lidos += 1
                    achados += _ocorrencias(caminho, texto)
            self.assertGreater(lidos, 0, f'nenhum arquivo lido em {pasta}')
        self.assertEqual(achados, [], '\n' + '\n'.join(achados))

    def test_o_roadmap_so_fala_em_sprint_no_historico(self):
        caminho = RAIZ / 'docs' / 'ROADMAP.md'
        texto = caminho.read_text(encoding='utf-8')
        linhas = texto.splitlines()
        self.assertIn(HISTORICO, linhas, 'o roadmap precisa da seção "Histórico de ajustes"')
        achados = _ocorrencias(caminho, texto, ate=linhas.index(HISTORICO))
        self.assertEqual(achados, [], '\n' + '\n'.join(achados))

    def test_a_skill_fechar_sprint_nao_existe_e_a_fechar_marco_existe(self):
        skills = RAIZ / '.claude' / 'skills'
        self.assertFalse((skills / 'fechar-sprint').exists())
        skill = skills / 'fechar-marco' / 'SKILL.md'
        self.assertTrue(skill.is_file())
        self.assertRegex(skill.read_text(encoding='utf-8'), r'(?m)^name: fechar-marco$')

    def test_o_roadmap_tem_a_secao_marco_atual_com_etiqueta_valida(self):
        marco = ler_marco(str(RAIZ / 'docs' / 'ROADMAP.md'))
        self.assertIn(marco.get('Etiqueta'), LABELS_MARCO)


if __name__ == '__main__':
    unittest.main()
