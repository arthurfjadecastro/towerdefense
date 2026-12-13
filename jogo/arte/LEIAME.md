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

## `torres/` (#264)

As três torres (1 = base, 2 e 3 = evoluções), geradas no PixelLab em 2026-12-13 (pedido do Arthur) com a prancha A01 do pacote "Troia Arte V3" e o castelo do jogo como referências: a pedra clara do castelo, escoras de madeira, panos azuis e, na última, faixa de bronze e flâmulas. Cada nível é mais alto e mais largo que o anterior.

- **Grão do cenário.** A arte é desenhada com 38, 51 e 64 px de altura e gravada com o dobro (cada pixel de arte vira 2×2 na textura): na tela a torre tem o pixel do chão pintado e do castelo, não o pixel fino das unidades. A altura em px da textura vezes o tamanho do pixel das unidades dá a altura da torre no jogo (3, 4 e 5 u).
- `torres/torre_<nível>.png`: o corpo da torre.
- `torres/torre_<nível>_frente.png`: só o parapeito da frente (um V, porque a torre é vista de quina), desenhado por cima dos arqueiros do topo, que ficam atrás dele.
- `torres/torres.json`: por nível, a largura, a altura, o meio da base (`base_x`) e os pés do arqueiro do meio (`pes_do_arqueiro`), em px a partir do canto de cima à esquerda.
- Os arqueiros do topo usam a folha `unidades/troia_arqueiro.png`.
- **De onde vêm.** Os candidatos, o roteiro que monta os três arquivos de cada nível (`montar_torres.py`, com a escolha e as medidas em `niveis.json`) e o registro das gerações ficam **fora do repositório**, em `C:/sistemas/arte-pixellab/troia-producao/torres/` na máquina do Arthur. O nível 1 teve a base de pedra esticada em 8 linhas por roteiro (`esticar.py`) e a pedra igualada à paleta do castelo.

Para trocar uma torre, basta gravar PNGs com os mesmos nomes e acertar as medidas no `torres.json`. A importação segue a mesma regra das unidades.

## `projeteis/` (#264)

Desenhados por roteiro em 2026-12-13 (`C:/sistemas/arte-pixellab/troia-producao/tiros/gerar_tiros.py`, fora do repositório), sem gerador:

- `projeteis/flecha.png`, `flecha_da_torre.png` e `flecha_do_inimigo.png`: a flecha de cada origem, 28×6, com a ponta para a direita. Penas azuis (arqueiro de Troia), penas azuis com risca clara e ponta dourada (torre), penas vermelhas (arqueiro da Grécia).
- `projeteis/impacto.png`: o clarão da chegada da flecha, uma tira de 5 quadros de 16×16.
