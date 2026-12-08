"""Testes do empacotador de arte (#197). Os ZIPs são montados aqui, pequenos, no formato do PixelLab.

Precisam do Pillow; sem ele (o CI não o instala) são pulados.
"""
import io
import json
import os
import tempfile
import unittest
import zipfile

try:
    from PIL import Image
except ImportError:  # pragma: no cover - depende da máquina
    Image = None

if Image is not None:
    from tools.arte import empacotar


def quadro(largura, altura, cor, caixa=None):
    """Um PNG transparente com a `caixa` (x0, y0, x1, y1) pintada de `cor`; sem caixa, pinta tudo."""
    imagem = Image.new('RGBA', (largura, altura), (0, 0, 0, 0))
    imagem.paste(cor, caixa or (0, 0, largura, altura))
    saida = io.BytesIO()
    imagem.save(saida, 'PNG')
    return saida.getvalue()


def montar_zip(caminho, arquivos):
    with zipfile.ZipFile(caminho, 'w') as z:
        for nome in sorted(arquivos):
            z.writestr(nome, arquivos[nome])
        z.writestr('metadata.json', '{}')


def cor_de(indice):
    return (10 * indice + 5, 200, 30, 255)


@unittest.skipIf(Image is None, 'Pillow não instalado')
class TestEmpacotar(unittest.TestCase):
    def setUp(self):
        self._pasta = tempfile.TemporaryDirectory()
        self.pasta = self._pasta.name
        self.entrada = os.path.join(self.pasta, 'entrada')
        self.saida = os.path.join(self.pasta, 'saida')
        os.makedirs(self.entrada)

    def tearDown(self):
        self._pasta.cleanup()

    def zip_simples(self, nome='troia_teste', anim_andar='andar'):
        """2 animações (parado com 2 quadros, andar com 3) × 2 direções (south, east), quadros 10 × 10.
        A rotação south ocupa as linhas 2 a 8 (altura visível 7, pés na linha 9)."""
        arquivos = {
            'Idle/rotations/south.png': quadro(10, 10, (255, 0, 0, 255), (3, 2, 7, 9)),
            'Idle/rotations/east.png': quadro(10, 10, (0, 0, 255, 255), (3, 2, 7, 9)),
        }
        indice = 0
        for animacao, quantos in (('parado', 2), (anim_andar, 3)):
            for direcao in ('south', 'east'):
                for i in range(quantos):
                    arquivos[f'Idle/animations/{animacao}/{direcao}/frame_{i:03d}.png'] = quadro(10, 10, cor_de(indice))
                    indice += 1
        caminho = os.path.join(self.entrada, nome + '.zip')
        montar_zip(caminho, arquivos)
        return caminho

    def ler_medidas(self, nome='troia_teste'):
        with open(os.path.join(self.saida, nome + '.json'), encoding='utf-8') as f:
            return json.load(f)

    def abrir_folha(self, nome='troia_teste'):
        return Image.open(os.path.join(self.saida, nome + '.png')).convert('RGBA')

    def test_grade_e_medidas_de_2_animacoes_por_2_direcoes(self):
        empacotar.empacotar_zip(self.zip_simples(), self.saida)
        medidas = self.ler_medidas()
        self.assertEqual(medidas['celula'], [10, 10])
        self.assertEqual(medidas['folhas'], ['troia_teste.png'])
        # Cada linha (animação, direção) diz onde começa e quantos quadros tem.
        parado_sul = medidas['animacoes']['parado']['south']
        andar_leste = medidas['animacoes']['andar']['east']
        self.assertEqual(parado_sul['quadros'], 2)
        self.assertEqual(andar_leste['quadros'], 3)
        folha = self.abrir_folha()
        # Os quadros da linha ficam lado a lado, na ordem, no ponto que as medidas dizem.
        for i in range(3):
            x = andar_leste['x'] + i * 10 + 5
            self.assertEqual(folha.getpixel((x, andar_leste['y'] + 5)), cor_de(7 + i), f'quadro {i} do andar east')
        self.assertEqual(folha.getpixel((parado_sul['x'] + 15, parado_sul['y'] + 5)), cor_de(1))
        # A rotação entra como a animação `rotacao`, de 1 quadro, para servir de reserva.
        self.assertEqual(medidas['animacoes']['rotacao']['south']['quadros'], 1)

    def test_pes_e_altura_visivel_vem_da_rotacao_south(self):
        empacotar.empacotar_zip(self.zip_simples(), self.saida)
        medidas = self.ler_medidas()
        self.assertEqual(medidas['pes'], [5, 9])
        self.assertEqual(medidas['altura_visivel'], 7)

    def test_nome_com_sufixo_de_versao_vira_o_nome_sem_sufixo(self):
        empacotar.empacotar_zip(self.zip_simples(anim_andar='andar_v3'), self.saida)
        animacoes = self.ler_medidas()['animacoes']
        self.assertIn('andar', animacoes)
        self.assertNotIn('andar_v3', animacoes)

    def test_quadros_de_tamanhos_diferentes_sao_centralizados_no_maior_sem_redimensionar(self):
        caminho = os.path.join(self.entrada, 'troia_teste.zip')
        montar_zip(caminho, {
            'Idle/rotations/south.png': quadro(6, 6, (255, 0, 0, 255)),
            'Idle/animations/parado/south/frame_000.png': quadro(10, 10, (0, 255, 0, 255), (4, 4, 6, 6)),
        })
        empacotar.empacotar_zip(caminho, self.saida)
        medidas = self.ler_medidas()
        self.assertEqual(medidas['celula'], [10, 10])
        rotacao = medidas['animacoes']['rotacao']['south']
        folha = self.abrir_folha()
        # 6 × 6 no meio de 10 × 10: da coluna 2 à 7, sem esticar.
        self.assertEqual(folha.getpixel((rotacao['x'] + 1, rotacao['y'] + 5))[3], 0)
        self.assertEqual(folha.getpixel((rotacao['x'] + 2, rotacao['y'] + 2)), (255, 0, 0, 255))
        self.assertEqual(folha.getpixel((rotacao['x'] + 7, rotacao['y'] + 7)), (255, 0, 0, 255))
        self.assertEqual(folha.getpixel((rotacao['x'] + 8, rotacao['y'] + 5))[3], 0)
        # Os pés contam a rotação já centralizada: base da caixa visível na linha 8, mais 1.
        self.assertEqual(medidas['pes'], [5, 8])

    def test_direcoes_da_mesma_animacao_com_quadros_de_tamanhos_diferentes_ficam_no_mesmo_ponto(self):
        # Nos ZIPs finais o `atacar` da cavalaria vem 76 × 76 numa direção e 84 × 84 noutra: o personagem
        # está no centro de cada quadro, então centralizar na célula maior deixa os pés no mesmo lugar.
        caminho = os.path.join(self.entrada, 'grecia_teste.zip')
        montar_zip(caminho, {
            'Idle/rotations/south.png': quadro(10, 10, (255, 0, 0, 255), (4, 2, 6, 8)),
            'Idle/animations/atacar/west/frame_000.png': quadro(6, 6, (0, 255, 0, 255), (2, 0, 4, 4)),
            'Idle/animations/atacar/south-west/frame_000.png': quadro(10, 10, (0, 0, 255, 255), (4, 2, 6, 6)),
        })
        empacotar.empacotar_zip(caminho, self.saida)
        medidas = self.ler_medidas('grecia_teste')
        self.assertEqual(medidas['celula'], [10, 10])
        folha = self.abrir_folha('grecia_teste')
        oeste = medidas['animacoes']['atacar']['west']
        sudoeste = medidas['animacoes']['atacar']['south-west']
        # O 6 × 6 entra 2 px para dentro: a figura dele cai nas mesmas linhas (2 a 5) da do 10 × 10.
        for linha_da_celula in range(10):
            pinta_oeste = folha.getpixel((oeste['x'] + 4, oeste['y'] + linha_da_celula))[3] > 0
            pinta_sudoeste = folha.getpixel((sudoeste['x'] + 4, sudoeste['y'] + linha_da_celula))[3] > 0
            self.assertEqual(pinta_oeste, pinta_sudoeste, f'linha {linha_da_celula} da célula')

    def test_animacao_que_falta_e_avisada_e_nao_quebra(self):
        avisos = empacotar.empacotar_zip(self.zip_simples(), self.saida)
        texto = '\n'.join(avisos)
        for falta in ('atacar', 'defender', 'morrer'):
            self.assertIn(falta, texto)
        # Direção que falta numa animação que existe também é avisada.
        self.assertIn('parado', texto)
        self.assertIn('north', texto)
        self.assertTrue(os.path.exists(os.path.join(self.saida, 'troia_teste.png')))

    def test_mesma_entrada_da_saida_identica_byte_a_byte(self):
        caminho = self.zip_simples()
        empacotar.empacotar_zip(caminho, self.saida)
        with open(os.path.join(self.saida, 'troia_teste.png'), 'rb') as f:
            folha_1 = f.read()
        with open(os.path.join(self.saida, 'troia_teste.json'), 'rb') as f:
            medidas_1 = f.read()
        outra = os.path.join(self.pasta, 'outra')
        empacotar.empacotar_zip(caminho, outra)
        with open(os.path.join(outra, 'troia_teste.png'), 'rb') as f:
            self.assertEqual(f.read(), folha_1)
        with open(os.path.join(outra, 'troia_teste.json'), 'rb') as f:
            self.assertEqual(f.read(), medidas_1)
        self.assertNotIn(b'\r\n', medidas_1)

    def test_folha_nova_ganha_import_de_arte_em_pixel_e_o_que_existe_fica(self):
        caminho = self.zip_simples()
        empacotar.empacotar_zip(caminho, self.saida)
        with open(os.path.join(self.saida, 'troia_teste.png.import'), encoding='utf-8') as f:
            texto = f.read()
        for linha in ('compress/mode=0', 'mipmaps/generate=false', 'detect_3d/compress_to=0'):
            self.assertIn(linha, texto)
        with open(os.path.join(self.saida, 'troia_teste.png.import'), 'w', encoding='utf-8') as f:
            f.write('do Godot')
        empacotar.empacotar_zip(caminho, self.saida)
        with open(os.path.join(self.saida, 'troia_teste.png.import'), encoding='utf-8') as f:
            self.assertEqual(f.read(), 'do Godot')

    def test_nenhuma_folha_passa_de_2048_px(self):
        arquivos = {'Idle/rotations/south.png': quadro(300, 300, (255, 0, 0, 255), (100, 50, 200, 290))}
        for animacao in ('parado', 'andar', 'atacar'):
            for direcao in empacotar.DIRECOES:
                for i in range(6):
                    arquivos[f'Idle/animations/{animacao}/{direcao}/frame_{i:03d}.png'] = quadro(300, 300, (0, 0, 255, 255))
        caminho = os.path.join(self.entrada, 'grecia_grande.zip')
        montar_zip(caminho, arquivos)
        empacotar.empacotar_zip(caminho, self.saida)
        medidas = self.ler_medidas('grecia_grande')
        self.assertGreater(len(medidas['folhas']), 1, 'não cabe numa folha só')
        for nome in medidas['folhas']:
            largura, altura = Image.open(os.path.join(self.saida, nome)).size
            self.assertLessEqual(largura, 2048, nome)
            self.assertLessEqual(altura, 2048, nome)
        # Toda linha cabe inteira dentro da folha dela.
        for por_direcao in medidas['animacoes'].values():
            for linha in por_direcao.values():
                largura, altura = Image.open(os.path.join(self.saida, medidas['folhas'][linha['folha']])).size
                self.assertLessEqual(linha['x'] + linha['quadros'] * 300, largura)
                self.assertLessEqual(linha['y'] + 300, altura)

    def test_castelo_e_recortado_na_caixa_visivel(self):
        caminho = os.path.join(self.entrada, 'troia_castelo.png')
        with open(caminho, 'wb') as f:
            f.write(quadro(40, 30, (90, 80, 70, 255), (5, 8, 35, 20)))
        destino = os.path.join(self.pasta, 'castelo')
        empacotar.recortar_imagem(caminho, destino)
        recortado = Image.open(os.path.join(destino, 'troia_castelo.png'))
        self.assertEqual(recortado.size, (30, 12))

    def test_principal_avisa_os_zips_esperados_que_faltam(self):
        self.zip_simples(nome='troia_infantaria')
        avisos = empacotar.empacotar_pasta(self.entrada, self.saida, os.path.join(self.pasta, 'castelo'))
        texto = '\n'.join(avisos)
        self.assertIn('grecia_cavalaria.zip', texto)
        self.assertNotIn('troia_infantaria.zip não', texto)
        self.assertTrue(os.path.exists(os.path.join(self.saida, 'troia_infantaria.json')))


if __name__ == '__main__':
    unittest.main()
