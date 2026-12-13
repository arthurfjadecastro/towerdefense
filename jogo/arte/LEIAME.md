# Arte do jogo

## `unidades/` (#197, #264)

Os seis personagens (infantaria, arqueiro e cavalaria de Troia e da Grécia), animados em 8 direções: parado, andar, atacar, defender e morrer. Gerados no PixelLab em 2026-12-13 (pedido do Arthur), a partir das pranchas do pacote "Troia Arte V3", e reduzidos à metade para o jogo.

- **De onde vêm.** Cada personagem é gerado grande (tela de 128 px, figura de uns 95 px) e reduzido por média de área até a altura do jogo (infantaria de Troia: 46 px). Os arquivos de origem ficam **fora do repositório**, em `C:/sistemas/arte-pixellab/troia-producao/` na máquina do Arthur: `unidades/<lado>_<linha>/` (o que o PixelLab devolveu), `preparar.py` (a redução), `unidades/prontos/` (os ZIPs que o empacotador lê) e `REGISTRO.md` (o que foi gerado, com que método e a que custo).
- **O ataque começa pelo golpe.** No `atacar`, o golpe (ou a flecha saindo) está nos primeiros quadros e o preparo vem no fim, emendando no golpe seguinte: o jogo aplica o dano no primeiro quadro. As linhas têm 10 quadros (1 s, o intervalo de ataque); a do arqueiro da Grécia tem 12 (1,2 s, o intervalo dele).
- O jogo não lê os ZIPs: lê só o que o empacotador gravou aqui.
  - `unidades/<lado>_<linha>.png`: a folha de sprites (grade de células iguais; uma linha por animação e direção). `<nome>_2.png` e seguintes só se não couber em 2048 px.
  - `unidades/<lado>_<linha>.json`: as medidas (tamanho da célula, ponto dos pés, altura visível e onde está cada linha da folha).
- Para regerar (da raiz do repositório, com o Pillow instalado):

```bash
python -P tools/arte/empacotar.py --entrada C:/sistemas/arte-pixellab/troia-producao/unidades/prontos --saida jogo/arte/unidades --saida-castelo <pasta fora do repositório>
```

O empacotador avisa o ZIP, a animação ou a direção que faltar. No jogo, animação que falta vira `parado` (ou a pose parada da direção) e unidade sem folha continua como caixa. Depois de regerar, abra o projeto no Godot (ou rode `--import`) para atualizar os `.import`, que entram no commit: sem mipmaps, sem compressão com perda (`compress/mode=0`, `detect_3d/compress_to=0`).

## `castelo/` (#197)

`castelo/troia_castelo.png`: o castelo de Troia, gerado no PixelLab em 2026-12-08 e recortado na parte desenhada pelo empacotador. A origem fica fora do repositório, em `C:/sistemas/arte-pixellab/entrada/`.

## `cenarios/<id da fase>/` (#255)

O cenário pintado de uma fase, numa pasta com o `id` dela. Hoje só a Praia de Troia: ver `cenarios/praia_de_troia/LEIAME.md` (de onde veio cada arquivo, o md5 e a importação). A mesma regra de importação, mais: a máscara da água guarda números, não cor, e a pintura do chão e a água não passam pelo `fix_alpha_border`.

## `provisoria/`

Ver `provisoria/LEIAME.md`.

## `torres/` e `projeteis/` (#264)

Arte **provisória**, desenhada por script em 2026-12-12 (pedido do John), no estilo do castelo, até a arte final do PixelLab:

- `torres/torre_<nível>.png`: o corpo da torre em cada nível (1 = base, 2 e 3 = evoluções), cada um mais alto e mais largo. A altura em px vezes o tamanho do pixel das unidades dá a altura da torre no jogo (3, 4 e 5 u).
- `torres/torre_<nível>_frente.png`: só o parapeito da frente, desenhado por cima do arqueiro do topo, que fica atrás dele.
- `torres/torres.json`: por nível, a largura, a altura, o meio da base (`base_x`) e os pés do arqueiro (`pes_do_arqueiro`), em px a partir do canto de cima à esquerda.
- `projeteis/flecha.png`: a flecha, com a ponta para a direita.
- O arqueiro do topo usa a folha `unidades/troia_arqueiro.png`.

Para trocar pela arte final, basta gravar PNGs com os mesmos nomes e acertar as medidas no `torres.json`. A importação segue a mesma regra das unidades.
