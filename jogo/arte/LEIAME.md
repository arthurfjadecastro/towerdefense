# Arte do jogo

## `unidades/` e `castelo/` (#197)

Arte **provisória**, gerada no PixelLab em 2026-12-08: os seis personagens (infantaria, arqueiro e cavalaria de Troia e da Grécia), animados em 8 direções, e o castelo de Troia.

- Os arquivos de origem (os ZIPs do PixelLab e o `troia_castelo.png` inteiro) ficam **fora do repositório**, em `C:/sistemas/arte-pixellab/entrada/` na máquina do Arthur.
- O jogo não lê os ZIPs: lê só o que o empacotador gravou aqui.
  - `unidades/<lado>_<linha>.png`: a folha de sprites (grade de células iguais; uma linha por animação e direção). `<nome>_2.png` e seguintes só se não couber em 2048 px.
  - `unidades/<lado>_<linha>.json`: as medidas (tamanho da célula, ponto dos pés, altura visível e onde está cada linha da folha).
  - `castelo/troia_castelo.png`: o castelo, recortado na parte desenhada.
- Para regerar (da raiz do repositório, com o Pillow instalado):

```bash
python -P tools/arte/empacotar.py --entrada C:/sistemas/arte-pixellab/entrada --saida jogo/arte/unidades
```

O empacotador avisa o ZIP, a animação ou a direção que faltar. No jogo, animação que falta vira `parado` (ou a pose parada da direção) e unidade sem folha continua como caixa. Depois de regerar, abra o projeto no Godot (ou rode `--import`) para atualizar os `.import`, que entram no commit: sem mipmaps, sem compressão com perda (`compress/mode=0`, `detect_3d/compress_to=0`).

## `cenarios/<id da fase>/` (#255)

O cenário pintado de uma fase, numa pasta com o `id` dela. Hoje só a Praia de Troia: ver `cenarios/praia_de_troia/LEIAME.md` (de onde veio cada arquivo, o md5 e a importação). A mesma regra de importação, mais: a máscara da água guarda números, não cor, e a pintura do chão e a água não passam pelo `fix_alpha_border`.

## `provisoria/`

Ver `provisoria/LEIAME.md`.
