# Cenário pintado da Praia de Troia (#255)

As artes do mapa pintado da fase `praia_de_troia` (o nome da pasta é o `id` da fase). Arte aprovada em 11/12/2026, feita no PixelLab e por roteiros, em seis lotes.

- **As fontes e os roteiros ficam fora do repositório**, em `C:/sistemas/arte-pixellab/mapa-vale/` na máquina de quem gera a arte: um diretório por lote (`lote1/` a `lote6/`), os relatórios de cada lote (`loteN/RELATORIO.md`), o registro de cada chamada ao PixelLab, com o prompt, o job e o custo (`t00/registro-de-geracao.md`), e a câmera de referência (`prototipo/camera_3000.json`).
- Aqui ficam só as cópias que o jogo lê. Os arquivos foram copiados sem mudança: o md5 de cada um é o mesmo da fonte. A exceção é o `chao.png`, repintado aqui em 12/12/2026 (seção "Campo aberto do castelo") e em 22/12/2026 (seção "Gramado no lugar do calçamento do portão"); o md5 da fonte, antes da repintura, era `f2089170a3d2b96f0f06948e8c035ce5` (741.193 B).
- Os `.json` das fontes não entram no projeto. Os números deles vão para o recurso do cenário: `lote6/textura_chao_lote6.png.json` (o retângulo do chão), `lote5/mascara_agua.json` (as três rampas da água), `prototipo/camera_3000.json` (a câmera do shader da água), `lote4/enfeites_lote3.json` (os enfeites) e `lote6/disco_sprite.json` (o disco).

## Arquivos

| Arquivo | Medida | Formato do PNG | Disco | md5 | Fonte |
|---|---|---|---|---|---|
| `chao.png` | 760×2040 | RGBA | 769.851 B | `61c07072bb819111755203235ef639c0` | `lote6/textura_chao_lote6.png`, repintada no campo do castelo e no calçamento do portão (abaixo) |
| `castelo.png` | 163×69 | RGBA | 14.885 B | `3fed1cd3b4c642afbe26c40394ad8a58` | `lote6/K4_castelo_163x69.png` |
| `disco_do_ponto_de_torre.png` | 38×38 | RGBA | 834 B | `f898b4e388c487e2148e37f54b7254eb` | `lote6/disco_ponto_de_torre_chao_38x38.png` |
| `tocha.png` | 24×40 | RGBA | 797 B | `5ef61205ab0545b3207e5cb31870a6d6` | `lote3/T1_tocha_24x40.png` |
| `tenda_b.png` | 64×52 | RGBA | 4.336 B | `da3bef2556286c6763d83efb1045c0ac` | `lote3/T3_tenda_b_64x52.png` |
| `agua_mascara.png` | 392×956 | RGB (dados) | 8.629 B | `c69697d7872b16b57bb13b448c7c6148` | `lote5/mascara_agua_392x956.png` |
| `agua_rio.png` | 64×32 | cinza (L) | 369 B | `e7c55ef6be2590877123b8558ea3538c` | `lote5/agua_rio_64x32.png` |
| `agua_queda.png` | 32×64 | cinza (L) | 397 B | `490f224898f24ef301cf2843bd9bf464` | `lote5/agua_queda_32x64.png` |

A tenda da direita (`lote3/T2_tenda_a_64x52.png`, 64×52, L3-T2) foi produzida e **não entrou**: saiu do cenário por cobrir tropas (ver abaixo). A fonte continua fora do repositório.

## De onde veio cada arquivo

Os códigos (L6-K4 e outros) são as linhas de `t00/registro-de-geracao.md`. A cadeia de chamadas que formaram o chão e a origem do disco, abaixo, foram **reconstituídas pelos relatórios dos lotes**, não conferidas pixel a pixel.

- **`chao.png`** (lote 6; gerado e projetado por roteiro). É a pintura `lote6/pintura_lote6_392x956.png`, vista pela câmera de 3000 de altura, levada ao chão por `projetar.py`. A pintura saiu destas chamadas, em ordem, cada uma colada de volta no mesmo lugar e conferida (fora da máscara, 100 % idêntica):
  - lote 2: L2-B2 (pedaço de baixo, base do B3), L2-B3 (1º disco e o arco), L2-C2 (pedaço de cima), L2-E1 (emenda);
  - lote 3: L3-R2 (estradas), L3-G2 (grama), L3-C3 (o alto: falésia, clareira, riacho), mais a redução de cores (`quantizar.py`);
  - lote 4: sulcos suavizados por roteiro (`suavizar_sulcos.py`), L4-E1 (rochas, moitas e flores no campo), L4-B1 a L4-B5 (faixas laterais) e a redução de cores por região (`quantizar_agua.py`);
  - lote 6: L6-D1 (tirou da pintura os quatro discos dos pontos de torre).
  - O piloto (P1, P2), o lote 1 e as tentativas descartadas (L3-R1, L3-G1) e as animações (L2-A1, L3-A2a, L3-A2b, L4-A3) não deixaram pixels na pintura.
  - Comando da projeção (em `lote6/`, de `lote6/RELATORIO.md`, "Como repetir"):

    ```bash
    cd C:/sistemas/arte-pixellab/mapa-vale/lote6
    python -P projetar.py --camera ../prototipo/camera_3000.json --pintura pintura_lote6_392x956.png \
      --saida textura_chao_lote6.png --super 1.47 --margem 24 --espelhar 2
    ```
- **`castelo.png`** (lote 6; gerado). L6-K4: `edit_image` em modo referência sobre um esboço feito por roteiro (`esboco_k4.py`), com o castelo K3 (L2-K3) como referência; recortado de 171×77 para 163×69 (`crop((4,4,167,73))`).
- **`disco_do_ponto_de_torre.png`** (lote 6; feito por roteiro). `disco_sprite.py` recortou o disco 2 da pintura do lote 4 (caixa x 248-274, y 575-594) e o esticou num círculo de 38×38, com fundo transparente. O disco pintado veio do L2-B2. Nenhuma geração nova.
- **`tocha.png`** (lote 3; gerado). L3-T1 (`create_object_pro_flash`).
- **A tenda da direita não entrou.** Foi produzida no lote 3 (L3-T2, `create_object_pro_flash`, `lote3/T2_tenda_a_64x52.png`, md5 `352b28fd…`) para ficar em (16,5; 19), mas cobria até 1550 px de uma unidade parada no fim da rota da direita e saiu do cenário. A arte não está no projeto; a fonte continua fora do repositório, na pasta do lote 3.
- **`tenda_b.png`** (lote 3; gerado). L3-T3 (`create_object_pro_flash`).
- **`agua_mascara.png`** (lote 5; feito por roteiro, sem geração). `mascara_agua.py`, sobre a pintura do lote 4 (o L6-D1 não tocou em nenhum pixel de água, então a máscara continua valendo).
- **`agua_rio.png`, `agua_queda.png`** (lote 5; feitos por roteiro, sem geração). `gerar_ladrilho.py`, semente 7 (`python gerar_ladrilho.py 7`).

## Campo aberto do castelo (12/12/2026, pedido do John, #264)

Pedido: a área do raio do castelo é um campo aberto; as rotas terminam na borda do raio (a regra já valia: `test_fase_praia.gd` confere que o fim de cada rota fica no círculo de raio 20 em volta de (0; 36)). A pintura tinha as três estradas entrando no círculo até o portão; elas foram trocadas por grama, só dentro do círculo. Nenhuma geração nova no PixelLab: foi feito por roteiro, sobre o `chao.png` do lote 6, e a fonte fora do repositório **não** tem esta mudança (quem refizer a projeção precisa repetir a repintura).

Como foi feito (Python com Pillow):
- o círculo no `chao.png`: 12,704 px por u nos dois eixos (760 px por 59,8238 u; 2040 px por 160,5798 u), centro (379,89; 1989,58) px, raio 254,08 px;
- a terra: pixel com R − B > 55, G < 0,78 × R e R > 120, dentro do círculo e fora do calçamento do portão (x de 266 a 492, y a partir de 1899); fica só o maior pedaço ligado (as três estradas e a junção), sem pedrinhas e flores soltas;
- a máscara cresce 7 px, encolhe 5 e cresce 5 (fecha os sulcos e pega a borda escura da estrada), e é cortada de novo no círculo e no calçamento;
- cada pixel da máscara recebe a grama de um retalho de 84×84 da própria pintura, de (168; 1892), dentro do círculo, repetido em espelho (sem emenda entre os retalhos): 26.955 pixels trocados.



Todas as artes: `compress/mode=0` (sem perda), `mipmaps/generate=false`, `detect_3d/compress_to=0` e nenhum lado maior que 2048. O `compress_to=0` tem de ser explícito: o padrão (1) troca a textura para compressão de GPU quando ela aparece num material 3D salvo, e isso estraga as cores da pintura e os números da máscara.

- **Sprites** (`castelo`, `disco_do_ponto_de_torre`, `tocha`, `tenda_b`): `process/fix_alpha_border=true`, como as artes de `unidades/` e `castelo/`. Ele só muda a cor escondida dos pixels transparentes; nenhum pixel visível muda.
- **`chao.png`, `agua_mascara.png`, `agua_rio.png`, `agua_queda.png`**: `process/fix_alpha_border=false`. A imagem importada é igual ao PNG em todos os bytes. No chão, com o ajuste ligado, 17.916 pixels transparentes mudavam de cor (o descarte de alfa os esconde, mas não há por que mudar).
- **A máscara da água guarda números nos canais, não cor.** No Godot 4 isso não é parâmetro da importação, é do uso: o shader **não pode** declarar essa textura com `source_color` (nem `hint_default_white` ou outro hint de cor). Ela também precisa de filtro `nearest`.
- **Os ladrilhos da água** guardam degraus no canal de cinza (0, 85, 170, 255), não cor. A repetição e o filtro `nearest` são do uso (no shader, `repeat_enable` e `filter_nearest`), não da importação.

O teste `res://testes/arte/test_artes_do_cenario.gd` confere tudo isso: medidas, parâmetros dos `.import` e que a importação não muda pixel nenhum.

Depois de trocar uma arte, rode `--import` (ou abra o projeto no Godot) e confira que os `.import` continuam com estes valores: eles entram no commit.


## Gramado no lugar do calçamento do portão (22/12/2026, pedido do John, #301)

Com o castelo em arco colado na base da tela, o calçamento de pedra que ficava sob o castelo de antes passou a aparecer acima da muralha. Ele foi trocado por gramado, só no retângulo de colunas 266 a 493 e linhas 1896 a 2015 do `chao.png`; fora dele nenhum pixel mudou, nem a transparência. O gramado foi gerado no PixelLab (`inpaint_image`, semente 3133, 10 gerações) sobre um recorte de 296×144 da própria pintura, e colado de volta por `C:/sistemas/arte-pixellab/troia-producao/marco2/castelo-parabola/chao/preparar_chao.py`, que confere as duas coisas. Antes da troca o md5 era `47f04bc29a17597a0d92f2493ae4646d` (786.051 B). A fonte fora do repositório **não** tem esta mudança (quem refizer a projeção precisa repetir esta troca e a do campo aberto).

## O recurso do cenário (`cenario.tres`)

O `CenarioPintado` (`res://telas/partida/cenario_pintado.gd`) que a tela carrega pelo id da fase. Guarda a textura do chão, o retângulo do chão no mundo (de `lote6/textura_chao_lote6.png.json`: x de −29,9032 a 29,9206, z de −120,6106 a 39,9692), a cor da reserva (a grama média da pintura, `Color8(90, 122, 5)`) e uma cópia da geometria da fase em que a pintura foi feita (rotas, portão, limites, centro e raio do castelo, largura da rota).

Guarda também (tarefa 3):
- o castelo: desde 12/12/2026 (#264, pedido do John), `res://arte/castelo/troia_castelo.png` (a vista de dentro da cidade, com escadas e torres), com a linha da etiqueta `Castelo` na 46 de 116 e o portão do desenho em `Rect2i(107, 44, 62, 72)`; e `troia_castelo_aberto.png`, a mesma arte com o portão aberto, que aparece enquanto uma tropa em marcha está a 4 u do portão ou menos (`VistaDoMapa.atualizar_portao`). A aberta sai da fechada pelo script da sessão: a porta escura vira a passagem, com o campo embaixo e as folhas de madeira junto ao batente. A arte de antes, `castelo.png` (linha da etiqueta 32 de 69), fica na pasta, fora de uso. Largura, recuo e posição são as regras de sempre da `VistaDoMapa`;
- o disco dos pontos de torre: `disco_do_ponto_de_torre.png` e o diâmetro (3,0 u). Um por ponto de torre da ficha, deitado no chão;
- os enfeites (`EnfeiteDoCenario`, de `lote4/enfeites_lote3.json`): a tenda B em (−17,5; 20), base na 47; pixel de 0,109756 u. As duas tochas, em (−3,4; 37,1) e (3,4; 37,1, espelhada), base na linha 37, saíram em 22/12/2026 (pedido do John, #301: a faixa à frente do portão, onde ficavam, não existe mais); o `tocha.png` continua na pasta. O teste `test_castelo_no_mapa.gd` confere que nenhum cobre as tropas do portão, as tropas paradas nas rotas (3 tropas de 10 no mesmo ponto, em 7 pontos de cada rota), as rotas, os pontos de torre (com a torre), o portão do desenho do castelo (`portao_no_castelo`) nem a etiqueta. Enfeite que cobrir sai da lista: a tenda da direita (L3-T2, em (16,5; 19), base na 49) saiu porque cobria até 1550 px de uma unidade parada no fim da rota da direita; a arte dela não entrou no projeto.

E a água animada (tarefa 5; o shader é `res://telas/partida/agua_do_cenario.gdshader`, montado por `AguaDoCenario`):
- `agua_mascara.png`, `agua_rio.png` e `agua_queda.png`;
- as três rampas de cor (de `lote5/mascara_agua.json`): rio com 5 cores, cachoeira com 5, riacho com 6;
- a câmera de referência (de `prototipo/camera_3000.json`): a posição e a base como `Transform3D`, campo de visão de 30°, tela de 1080×3000, perto 1 e longe 1000. É com ela que o shader leva cada texel do chão ao pixel da pintura e da máscara; a margem espelhada da pintura é de 24 px;
- o ritmo (do `lote5/RELATORIO.md`): 6 quadros por segundo de jogo, laço de 64 quadros; o rio anda 1 px da pintura por quadro para a direita, a cachoeira 2 e o riacho 1 para baixo;
- os degraus do ladrilho em passos da rampa (claro, brilho, sombra; do `lote5/RELATORIO.md`): rio +1, +2, −1; cachoeira +1, +1, −1; riacho +1, +2, −1; e a distância mínima à margem para o ladrilho valer, 2 px;
- a última linha da máscara com água (419 de 956), calculada da máscara: abaixo dela o shader não faz a conta da água (a saída cedo). Trocou a máscara, recalcule (o teste avisa).
- O teste `res://testes/telas/partida/test_agua_do_cenario.gd` confere esses números, as três regiões da máscara e que nenhuma água cai sobre rota, portão ou ponto de torre.

- **A trava:** `res://testes/dados/test_cenario_da_praia.gd` compara essa cópia com `res://dados/fases/praia_de_troia.tres`. Se uma rota, o portão, os limites, o castelo ou a largura da rota mudarem na fase, o teste falha: a pintura foi feita para a geometria antiga. Saídas: refazer a pintura (o comando da projeção está acima) e copiar a geometria nova para o `cenario.tres`; ou, se a mudança não aparece na pintura, só copiar a geometria nova. Os pontos de torre não entram na trava: os discos são desenhados por cima, no lugar da ficha.
