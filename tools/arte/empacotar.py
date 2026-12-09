"""Empacotador da arte das unidades (#197): lê os ZIPs do PixelLab e grava as folhas que o jogo usa.

Uso (da raiz do repositório; o Pillow precisa estar instalado):

    python -P tools/arte/empacotar.py --entrada C:/sistemas/arte-pixellab/entrada --saida jogo/arte/unidades

Para cada `<nome>.zip` da entrada grava `<nome>.png` (a folha; `<nome>_2.png` e seguintes se não
couber numa só) e `<nome>.json` (as medidas). Para cada `.png` solto da entrada (o castelo) grava uma
cópia recortada na caixa visível em `--saida-castelo` (padrão: `jogo/arte/castelo`).

A folha é uma grade de células iguais (o maior quadro do ZIP; quadros menores ficam centralizados,
nenhum é redimensionado). Cada par (animação, direção) é uma linha de quadros, da esquerda para a
direita. As linhas entram nesta ordem fixa, animação por animação e, dentro dela, direção por
direção, como em `ANIMACOES` e `DIRECOES`: assim a mesma entrada dá sempre a mesma folha, byte a byte.
Para nenhuma folha passar de `LADO_MAXIMO`, as linhas são arrumadas em prateleiras: uma linha
continua na mesma prateleira enquanto couber na largura; senão vai para a de baixo; acabando a
altura, começa outra folha. O `.json` diz a folha, o x e o y da primeira célula de cada linha.

A rotação parada de cada direção entra como a animação `rotacao`, de 1 quadro: é a reserva do jogo
quando falta uma animação naquela direção. Os pés (`pes`) e a altura visível vêm da rotação `south`
já centralizada na célula: x no centro da célula, y logo abaixo do último pixel visível.

Os ZIPs são dados: aqui só se leem os PNG pelos caminhos esperados; nada de dentro deles é executado
nem extraído para o disco.
"""
import argparse
import io
import json
import os
import re
import sys
import zipfile

from PIL import Image

LADO_MAXIMO = 2048
ANIMACOES = ('rotacao', 'parado', 'andar', 'atacar', 'defender', 'morrer')
DIRECOES = ('south', 'south-east', 'east', 'north-east', 'north', 'north-west', 'west', 'south-west')
ESPERADOS = ('troia_infantaria', 'troia_arqueiro', 'troia_cavalaria',
             'grecia_infantaria', 'grecia_arqueiro', 'grecia_cavalaria')

_ROTACAO = re.compile(r'^[^/]+/rotations/([a-z-]+)\.png$')
_QUADRO = re.compile(r'^[^/]+/animations/([a-z_]+?)(?:_v(\d+))?/([a-z-]+)/frame_(\d+)\.png$')


def _ler_quadros(caminho_zip):
    """Por animação e direção, a lista de imagens na ordem dos quadros. Com o mesmo nome em mais de
    uma versão (`andar` e `andar_v3`), vale a de número maior; sem sufixo conta como versão 0."""
    achados = {}  # (animação, direção) -> (versão, {número do quadro: nome no zip})
    with zipfile.ZipFile(caminho_zip) as z:
        nomes = sorted(z.namelist())
        for nome in nomes:
            rotacao = _ROTACAO.match(nome)
            if rotacao and rotacao.group(1) in DIRECOES:
                achados[('rotacao', rotacao.group(1))] = (0, {0: nome})
                continue
            quadro = _QUADRO.match(nome)
            if not quadro:
                continue
            animacao, versao, direcao, numero = quadro.groups()
            if animacao not in ANIMACOES or direcao not in DIRECOES:
                continue
            versao = int(versao or 0)
            chave = (animacao, direcao)
            atual = achados.get(chave)
            if atual is None or versao > atual[0]:
                achados[chave] = (versao, {})
            elif versao < atual[0]:
                continue
            achados[chave][1][int(numero)] = nome
        quadros = {}
        for chave, (_versao, por_numero) in achados.items():
            quadros[chave] = [Image.open(io.BytesIO(z.read(por_numero[n]))).convert('RGBA')
                              for n in sorted(por_numero)]
    return quadros


def _arrumar(linhas, celula):
    """Posição (folha, x, y) da primeira célula de cada linha, em prateleiras (ver o cabeçalho), e o
    tamanho de cada folha."""
    largura_c, altura_c = celula
    por_linha_da_folha = LADO_MAXIMO // largura_c
    prateleiras = LADO_MAXIMO // altura_c
    if por_linha_da_folha < 1 or prateleiras < 1:
        raise ValueError(f'célula {celula} maior que {LADO_MAXIMO} px')
    posicoes = []
    tamanhos = []
    folha, coluna, prateleira = 0, 0, 0
    tamanhos.append([0, 0])
    for quantos in linhas:
        if quantos > por_linha_da_folha:
            raise ValueError(f'linha de {quantos} quadros não cabe em {LADO_MAXIMO} px')
        if coluna + quantos > por_linha_da_folha:
            coluna, prateleira = 0, prateleira + 1
        if prateleira >= prateleiras:
            folha, coluna, prateleira = folha + 1, 0, 0
            tamanhos.append([0, 0])
        posicoes.append((folha, coluna * largura_c, prateleira * altura_c))
        coluna += quantos
        tamanhos[folha][0] = max(tamanhos[folha][0], coluna * largura_c)
        tamanhos[folha][1] = max(tamanhos[folha][1], (prateleira + 1) * altura_c)
    return posicoes, tamanhos


_IMPORT_DE_PIXEL_ART = '''[remap]

importer="texture"
type="CompressedTexture2D"

[params]

compress/mode=0
mipmaps/generate=false
detect_3d/compress_to=0
'''


def _garantir_import(caminho_png):
    """Arte em pixel no Godot: sem compressão com perda nem mipmaps, também quando a textura é usada
    em 3D (o padrão do Godot a comprimiria). Só grava o `.import` se ele não existe: o Godot completa
    o resto ao importar e o que ele grava não é sobrescrito."""
    caminho = caminho_png + '.import'
    if not os.path.exists(caminho):
        with open(caminho, 'w', encoding='utf-8', newline='\n') as f:
            f.write(_IMPORT_DE_PIXEL_ART)


def _nome_da_folha(nome, folha):
    return f'{nome}.png' if folha == 0 else f'{nome}_{folha + 1}.png'


def empacotar_zip(caminho_zip, pasta_saida):
    """Grava a folha e as medidas de um ZIP. Devolve os avisos (o que falta)."""
    nome = os.path.splitext(os.path.basename(caminho_zip))[0]
    quadros = _ler_quadros(caminho_zip)
    avisos = []
    for animacao in ANIMACOES:
        faltam = [d for d in DIRECOES if (animacao, d) not in quadros]
        if len(faltam) == len(DIRECOES):
            avisos.append(f'{nome}: falta a animação {animacao}')
        elif faltam:
            avisos.append(f'{nome}: a animação {animacao} não tem as direções {", ".join(faltam)}')
    chaves = [(a, d) for a in ANIMACOES for d in DIRECOES if (a, d) in quadros]
    if not chaves:
        avisos.append(f'{nome}: nenhum quadro reconhecido; nada gravado')
        return avisos
    todas = [img for chave in chaves for img in quadros[chave]]
    celula = (max(img.width for img in todas), max(img.height for img in todas))

    def deslocamento(img):
        return ((celula[0] - img.width) // 2, (celula[1] - img.height) // 2)

    posicoes, tamanhos = _arrumar([len(quadros[c]) for c in chaves], celula)
    folhas = [Image.new('RGBA', tuple(t), (0, 0, 0, 0)) for t in tamanhos]
    animacoes = {}
    for chave, (folha, x, y) in zip(chaves, posicoes):
        for i, img in enumerate(quadros[chave]):
            dx, dy = deslocamento(img)
            folhas[folha].paste(img, (x + i * celula[0] + dx, y + dy))
        animacoes.setdefault(chave[0], {})[chave[1]] = {
            'folha': folha, 'x': x, 'y': y, 'quadros': len(quadros[chave])}

    referencia = quadros.get(('rotacao', 'south')) or quadros[chaves[0]]
    caixa = referencia[0].getbbox() or (0, 0, referencia[0].width, referencia[0].height)
    dy = deslocamento(referencia[0])[1]
    medidas = {
        'celula': list(celula),
        'pes': [celula[0] // 2, caixa[3] + dy],
        'altura_visivel': caixa[3] - caixa[1],
        'folhas': [_nome_da_folha(nome, i) for i in range(len(folhas))],
        'animacoes': animacoes,
    }
    os.makedirs(pasta_saida, exist_ok=True)
    for i, folha in enumerate(folhas):
        caminho = os.path.join(pasta_saida, _nome_da_folha(nome, i))
        folha.save(caminho, 'PNG', optimize=True)
        _garantir_import(caminho)
    _apagar_folhas_velhas(pasta_saida, nome, len(folhas))
    with open(os.path.join(pasta_saida, nome + '.json'), 'w', encoding='utf-8', newline='\n') as f:
        json.dump(medidas, f, ensure_ascii=False, indent='\t')
        f.write('\n')
    return avisos


def _apagar_folhas_velhas(pasta_saida, nome, quantas):
    """Uma execução anterior pode ter precisado de mais folhas: as que sobram (e os `.import`) saem."""
    padrao = re.compile(re.escape(nome) + r'_(\d+)\.png(\.import)?$')
    for arquivo in sorted(os.listdir(pasta_saida)):
        achado = padrao.match(arquivo)
        if achado and int(achado.group(1)) > quantas:
            os.remove(os.path.join(pasta_saida, arquivo))


def recortar_imagem(caminho_png, pasta_saida):
    """Copia o PNG recortado na caixa visível (o castelo)."""
    imagem = Image.open(caminho_png).convert('RGBA')
    caixa = imagem.getbbox()
    if caixa is not None:
        imagem = imagem.crop(caixa)
    os.makedirs(pasta_saida, exist_ok=True)
    caminho = os.path.join(pasta_saida, os.path.basename(caminho_png))
    imagem.save(caminho, 'PNG', optimize=True)
    _garantir_import(caminho)


def empacotar_pasta(entrada, saida, saida_castelo):
    """Empacota todos os ZIPs e recorta todos os PNG da entrada. Devolve os avisos."""
    arquivos = sorted(os.listdir(entrada))
    avisos = [f'{nome}.zip não está na entrada' for nome in ESPERADOS if f'{nome}.zip' not in arquivos]
    for arquivo in arquivos:
        caminho = os.path.join(entrada, arquivo)
        if arquivo.lower().endswith('.zip'):
            avisos.extend(empacotar_zip(caminho, saida))
        elif arquivo.lower().endswith('.png'):
            recortar_imagem(caminho, saida_castelo)
    return avisos


def principal(argumentos=None):
    leitor = argparse.ArgumentParser(description='Empacota os ZIPs do PixelLab em folhas de sprites.')
    leitor.add_argument('--entrada', required=True)
    leitor.add_argument('--saida', required=True)
    leitor.add_argument('--saida-castelo', default=os.path.join('jogo', 'arte', 'castelo'))
    opcoes = leitor.parse_args(argumentos)
    avisos = empacotar_pasta(opcoes.entrada, opcoes.saida, opcoes.saida_castelo)
    for aviso in avisos:
        print('AVISO:', aviso)
    print(f'Pronto: {len(avisos)} aviso(s).')
    return 0


if __name__ == '__main__':
    sys.exit(principal())
