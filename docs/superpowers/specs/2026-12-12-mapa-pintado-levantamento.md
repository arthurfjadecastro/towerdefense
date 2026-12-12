# Levantamento: o mapa pintado do protótipo no jogo de verdade (#255)

Feito em 11/12/2026, só leitura. Não editei nada nos dois worktrees, não fiz commit nem push e não mexi no GitHub.

- **Jogo:** `C:/sistemas/towerdefense-mapa`, branch `marco-1/mapa-pintado`, HEAD `8b76288`.
- **Protótipo:** `C:/sistemas/towerdefense-arte`, branch `prototipo/pintura-projetada`, HEAD `b1edeb2`. Saiu de `e7c7308` e tem 4 commits:
  - `2b6be45`: protótipo da projeção;
  - `1555094`: lote 1;
  - `2de2108`: lote 3, enfeites;
  - `b1edeb2`: lote 5, água.
  - Só há arquivos novos, em `jogo/prototipos/pintura_projetada/` (15 arquivos, 778 linhas). Nenhum arquivo do jogo foi alterado.
- **Medidas próprias:**
  - tamanhos dos PNG lidos do cabeçalho;
  - caixa opaca do castelo e dos enfeites, decodificando o PNG;
  - md5 das artes para achar as finais.
- **O que não rodei:** nenhum teste, nenhuma cena e nenhum Godot.

## O que muda o plano (ler primeiro)

1. **A pintura tem os pontos de torre antigos.**
   - A guia de geometria saiu de uma captura do jogo em `e7c7308` (decisão A03 do `t00/T00-relatorio.md`).
   - Depois disso, o commit `4e36f7c` ("Dados: pontos de torre junto à borda da rota…", #202, de 10/12 às 10:32) mudou os pontos na praia. Esse commit está na `marco-1/mapa-pintado` e não está na branch da arte.

   | Ponto | Pintado (antigo) | No jogo hoje | Distância |
   |---|---|---|---|
   | 1 | (−7,5; −21) | (−12,53; −21,25) | **5,0 u** |
   | 2 | (8,4; −11) | (11,32; −11,55) | **2,97 u** |
   | 3 | (−6,8; −1) | (−6,09; −1,17) | 0,73 u |
   | 4 | (4,7; 15) | (5,56; 15,23) | 0,89 u |

   - O raio do disco é 1,5 u. Os discos pintados 1 e 2 ficam longe de qualquer ponto real.
   - Rotas, portão, limites, centro e raio do castelo e largura da rota **não mudaram**: conferi as linhas do `.tres` nas duas branches.
   - Antes de integrar, é preciso repintar os 4 discos. Seria um inpaint que apaga os antigos e pinta os novos: gasta PixelLab e pede decisão. A outra saída é manter o disco 3D do jogo por cima e conviver com 2 discos pintados falsos.
2. **O castelo K3 com 18 u é mais alto que o de hoje e deve quebrar a regra do #201** ("o alto da muralha não passa da linha do portão").
   - O K3 tem pixels opacos nas linhas 13 a 115, com a base na linha 111. Com `pixel_size` = 18/164, as torres sobem **10,8 u**. A arte de hoje (`troia_castelo.png`, 274×116) sobe 7,6 u.
   - Fiz uma conta aproximada com a câmera de 1920 do protótipo, (0; 130,34; 77,82), e a base em z = 36,75. O alto das torres do K3 cobre o chão até z ≈ 25,3, ou seja, passa do portão (z = 27). O alto da arte de hoje fica em z ≈ 28,8. O meio do K3 (topo na linha 41) fica em z ≈ 28,7.
   - Não rodei os testes. Devem falhar:
     - `test_castelo_no_mapa.gd:407`, nas linhas 434 e 440;
     - `test_castelo_no_mapa.gd:244` (a fileira de trás das tropas no portão);
     - `test_vista_do_mapa.gd:207`, `:513` e `:520`, porque têm 116/274 e 70/116 escritos.
   - Saídas possíveis, todas decisão (castelo menor, recuo maior, ou aceitar as torres sobre o portão):
     - castelo com uns 12,6 u de largura;
     - recuo maior (a base já fica 0,75 u abaixo do mapa, e o teste confere que ela não sai da tela);
     - mudar a regra.
   - O protótipo escondia as tropas, então nunca mediu isso. O lote 3 diz que não conferiu se as tochas atrapalham as tropas.
3. **O jogo vai de 1440 a 3000 de altura, e a pintura só foi conferida de 1920 a 3000.**
   - Com `keep_width` (`project.godot`), um tablet dá menos de 1920 de altura. Em 1440 a câmera vê até x ≈ ±38, pelo comentário de `vista_do_mapa.gd:67-70`.
   - A textura do chão vai só até x ±29,9. Os texels fora do trapézio da câmera de 3000 são transparentes (~22%).
   - Faltam ~8 u de pintura em cada lado em 1440. O chão liso de hoje tem de ficar por baixo, como reserva, ou a pintura tem de ser alargada.
   - Em 3000 a folga no alto é de só ~2 u (vê até z −118,6; a textura vai até −120,6).
4. **Tema da fase.** A pintura é um vale verde com rio e castelo medieval, e a fase é a "Praia de Troia". O `T00-relatorio.md:64-67` deixou para decidir:
   - o tema (John);
   - as unidades gregas e troianas contra o estilo novo (Arthur);
   - as tendas (John).

   Não achei o registro dessas decisões; não procurei nas issues.
5. **Nenhum teste lê pixel da tela renderizada.** A única leitura de pixel é a da **textura** do castelo (`test_castelo_no_mapa.gd:358-375`). Por isso, trocar o chão quebra pouco, desde que os nós de hoje fiquem e só sejam escondidos (seção E).

---

## A. Como o protótipo monta o mapa

**Scripts** (`C:/sistemas/towerdefense-arte/jogo/prototipos/pintura_projetada/`). São roteiros `SceneTree`, sem cena própria:
- `captura_lote1.gd`:
  - instancia `res://telas/partida/tela_partida.tscn` numa SubViewport de 1080×ALTURA (:23-28);
  - esconde todo filho da tela menos `Vista` (:33-35) e os nós `Chao`, `Mar`, `Rotas`, `AreaDoCastelo`, `BordaDoCastelo`, `Travessias`, `PontosDeTorre` e `EtiquetaDoCastelo` (:10-11, :37-40);
  - põe o fundo magenta (:41-44).
- `captura_lote3.gd` estende o lote 1 e acrescenta os enfeites (:13-45).
- `captura_lote5.gd` estende o lote 3 e acrescenta a água (:17-55).
- `agua_animada.gd` e `agua_animada.gdshader` são a água.
- `camera_json.gd` grava a câmera de referência.
- `pintura_projetiva.gdshader` é a variante B, descartada.
- A versão "web" (`C:/sistemas/arte-pixellab/mapa-vale/web/projeto/jogo/prototipos/pintura_projetada/web/vista_web.gd`) faz o mesmo lendo de `res://`. **É o melhor modelo para a integração.**

**Pintura → chão:**
- A pintura (`lote4/pintura_lote4_392x956.png`) foi feita na vista da câmera de **3000** e reprojetada **fora do Godot** por `projetar.py`:
  - `--camera ../prototipo/camera_3000.json --super 1.47 --margem 24 --espelhar 2`;
  - cada texel (x, z) do mundo vai à câmera de referência e lê o pixel da pintura por vizinho mais próximo.
  - O resultado é `lote4/textura_chao_lote4.png`, de **760×2040 RGBA**, com o `.json` ao lado:
    - x0 −29,9032, z0 −120,6106, x1 29,9206, z1 39,9692;
    - densidade de 12,70 texels/u.
- No Godot, o chão é um quad `ArrayMesh` de 2 triângulos (`captura_lote1.gd:46-90`, igual em `vista_web.gd:61-90`):
  - vértices (x0, 0,001, z0) a (x1, 0,001, z1);
  - UV (0,0) em (x0, z0) e (1,1) em (x1, z1), sem repetição.
- O material é um `StandardMaterial3D`:
  - `SHADING_MODE_UNSHADED`, `CULL_DISABLED`;
  - `TEXTURE_FILTER_NEAREST`, `texture_repeat = false`;
  - `TRANSPARENCY_ALPHA_SCISSOR` com limiar 0,5 (:66-73).
- O nó se chama `PinturaProjetada` e é filho de `Vista`.

**Castelo:**
- O roteiro troca a textura do `Sprite3D "Castelo"` que o jogo cria (`captura_lote1.gd:132-150`; `vista_web.gd:188-196`).
- Valores:
  - `pixel_size` = 18 / (166 − 3 + 1) = 0,10976;
  - `offset` = (−(3 + 82), −(128 − 1 − 111)), com a coluna central do corpo em x = 0 e a linha 111 da arte no chão;
  - `centered` = false.
- Posição e billboard continuam os do jogo (`PecaDeArte.configurar`; posição (0, 0, 36,75)). Arte: `K3_castelo_168x128.png`, com `CASTELO_CORPO=3,166` e `CASTELO_BASE=111` (`lote5/capturar.sh`).

**Tochas e tendas:**
- São `Sprite3D` novos, filhos de `Vista` (`captura_lote3.gd:30-44`):
  - `billboard` = ENABLED, `shaded` = false, NEAREST, `ALPHA_CUT_DISCARD`, `centered` = false;
  - `offset` = (−w/2, −(h − 1 − base)), `position` = (x, 0, z).
- Os dados vêm de `lote4/enfeites_lote3.json`; todos usam `pixel_size` = 0,10976:

  | Enfeite | Arte | Posição (x, z) | Linha base |
  |---|---|---|---|
  | Tocha | `T1_tocha_24x40.png` | (−3,4; 37,1) | 37 |
  | Tocha, espelhada | `T1_tocha_24x40.png` | (3,4; 37,1) | 37 |
  | Tenda B | `T3_tenda_b_64x52.png` | (−17,5; 20) | 47 |
  | Tenda A | `T2_tenda_a_64x52.png` | (16,5; 19) | 49 |

**Água, o shader inteiro** (`agua_animada.gdshader`, 84 linhas, `spatial`, `unshaded, cull_disabled`):
- **Uniforms:**
  - `chao`: `source_color`, nearest, sem repetição;
  - `mascara`: nearest, sem `source_color`. R = região × 60, G = distância à margem, B = índice da cor calma × 20;
  - `ladrilho_rio` (64×32) e `ladrilho_queda` (32×64): nearest, com repetição. R = 0, 85, 170 ou 255;
  - `ligada` (bool), `quadro` (float inteiro, módulo 64);
  - `vista_ref` (mat4 = projeção × vista da **câmera de referência de 3000**, não da câmera do jogo);
  - `retangulo` (vec4), `tamanho_chao` (vec2), `pintura` = (344, 956, 24);
  - `velocidade` = (1, 2, 1);
  - `rampa[24]` (vec3, sRGB), `cores_na_rampa` = (5, 5, 6);
  - `degraus_rio`, `degraus_queda`, `degraus_riacho`, `distancia_minima` = 2.
- **Conta** (:41-83):
  - lê o chão e descarta o alfa < 0,5;
  - leva o centro do texel ao mundo, depois a `vista_ref`, depois ao pixel da pintura (com margem 24 e espelho);
  - lê a máscara; na água, a cor sai da rampa: índice calmo + degrau do ladrilho rolado por `quadro`;
  - escreve sRGB direto em `ALBEDO`, sem conversão (medido no lote 5 e conferido na web).
- **O tempo não vem de `TIME`.** `agua_animada.gd:52-57` calcula `quadro = floori(t·6 + 0,0001) % 64` e só faz `set_shader_parameter("quadro", …)` quando o quadro muda.
  - O `t` é `AnimacaoDaUnidade.tempo_de_jogo(relogio)` (`captura_lote5.gd:48`). Na web, o tempo é real (`vista_web.gd:108-115`).
  - O construtor monta `vista_ref` a partir de `camera_3000.json` (:32-36) e as rampas a partir de `mascara_agua.json` (:37-47).
- **Custo medido:**
  - PC: +0,017 ms de GPU;
  - web pela NVIDIA: +0,02 ms;
  - SwiftShader em 1500: 51,7 qps com o `StandardMaterial3D`, 38,7 com o shader e a água desligada, 35,8 com a água ligada.
  - O celular não foi medido.

**O que o protótipo lê de fora do projeto e não funciona na web:**
- Por `Image.load_from_file` com caminho absoluto: a textura (`captura_lote1.gd:49`), o castelo (:137), os enfeites (`captura_lote3.gd:31`), a máscara e os ladrilhos (`agua_animada.gd:26-29`).
- Por `FileAccess` com caminho absoluto: os JSON (`captura_lote1.gd:48`, `:77`; `captura_lote3.gd:29`; `captura_lote5.gd:21-24`).
- Variáveis de ambiente (`OS.get_environment`) em todo o roteiro.
- A prova da web trocou tudo por `load("res://…")` e por constantes GDScript (`web/projeto/…/web/dados_web.gd`).

## B. Como o jogo desenha o mapa hoje (`jogo/telas/partida/vista_do_mapa.gd`)

Tudo nasce em `montar(fase, mapa)` (:118-166). Cada `montar` apaga os filhos anteriores (:119-121).

| Elemento (nó) | Onde | Como | Quem depende |
|---|---|---|---|
| Fundo | :124-129 | `WorldEnvironment`, `BG_COLOR` `COR_DO_FUNDO` (0,1; 0,1; 0,11) | ninguém; `test_vista_do_mapa.gd:69` conta 1 |
| `Chao` (areia) | :131-132, `cenario_desenhado()` :260-266, `_plano` :540 | `BoxMesh` raso (espessura 0,02) a y −0,02, `COR_DO_CHAO` (0,62; 0,6; 0,55), sem luz. Retângulo: limites + 30 u nos lados, +24 embaixo, do fim da faixa do mar para baixo | `ChaoNaTela` (testes) via `cenario_desenhado()` |
| `Mar` | :133 | igual, a y −0,01, `COR_DO_MAR` (0,36; 0,44; 0,5); do alto dos limites + 3 u até 120 u acima | idem |
| `Rotas` (`Trecho`, `Junta`) | :135-139, `_montar_rota` :420-428 | `BoxMesh` por trecho e cilindro por junta, largura 5,0, a y 0,01, `COR_DA_ROTA` (0,43; 0,41; 0,38) | `test_sinalizador.gd:77-107` (fábrica). O toque usa a ficha, não o nó |
| `AreaDoCastelo` (meia-lua) | :141, :485-490 | malha de triângulos do polígono da regra a y 0,022, `COR_DA_AREA_DO_CASTELO` | `test_castelo_no_mapa.gd:446` (praia), `test_vista_do_mapa.gd:412, 464, 482` |
| `BordaDoCastelo` (arco) | :491-502 | faixa de 0,35 u a y 0,026, `COR_DA_BORDA_DO_CASTELO` (0,86; 0,81; 0,66) | `test_vista_do_mapa.gd:482` |
| `Travessias` + `MarcoDoPortao` | :142-149, :432-440 | caixas por rota a y 0,02 + i·0,004; disco de raio 1,5 a y 0,07, `COR_DO_PORTAO` | `test_vista_do_mapa.gd:83-137` (fábrica) |
| `Castelo` | `_montar_castelo` :445-461 | `Sprite3D` (`PecaDeArte.configurar`), arte `res://arte/castelo/troia_castelo.png` (274×116), `offset` (−w/2, 0), `pixel_size` 18/w, posição portão + (0, 0, `RECUO_DA_MURALHA` 9,75). Sem a arte, caixa translúcida | toque: `castelo_na_tela` :328, que usa a **caixa** `CASTELO`, não o sprite. Desenho: `area_da_muralha_na_tela` :348-355 (usa `TAMANHO_DA_ARTE`); `test_castelo_no_mapa.gd` lê a textura |
| `EtiquetaDoCastelo` | :466-478 | `Label3D` billboard, `no_depth_test`, linha 46 de 116 da arte (`ALTURA_DA_ETIQUETA` :56) | `LigacaoDoCastelo` a esconde; testes de etiqueta |
| `PontosDeTorre` (`PontoDeTorre`) | :153-158 | cilindro opaco de raio 1,5, altura 0,3, centro a y 0,15, `COR_DA_TORRE` (0,82; 0,8; 0,7) | só `test_vista_do_mapa.gd:62-66` conta filhos. `ponto_de_torre_em` :271 e `area_do_ponto_de_torre_na_tela` :374 usam a ficha |
| `Camera` | :160-166 | FOV 30, near 1, far 1000; inclinação de 58° no `Enquadramento` | tudo |

**Por altura de tela** (`enquadrar` :177-195; `tela_partida.gd:359-362`, com `ALTURA_DE_REFERENCIA` 1920):
- Até 1920 (inclui tablets, `keep_width`), `Enquadramento.ajustar` encaixa os 4 cantos dos limites e o topo da caixa do castelo na área entre a barra e a base. Quanto mais baixa a tela, mais longe fica a câmera e mais se vê dos lados (em 1440, ±18 u além dos limites).
- Acima de 1920, enquadra numa área de 1920 e sobe a câmera no próprio eixo de cima, até a base do mapa ficar à mesma distância da borda de baixo. O mapa fica preso embaixo, e a sobra no alto é coberta pelo mar (`MAR_ALEM_DO_ALTO` 120).

**A câmera é a mesma do protótipo?**
- Entre `e7c7308` e HEAD não mudaram `enquadramento.gd`, `medidas_da_tela.gd` nem `pecas_de_painel.gd`.
- Em `barra_do_topo.gd` só mudaram textos (do diff). A câmera deve ser a mesma, mas **não medi**.
- Como a pintura é presa ao mundo, uma câmera diferente só muda o pedaço visto e o tamanho do pixel, não o alinhamento.

## C. O que se desenha por cima e precisa continuar legível

Cores do fundo pintado:
- grama: média (90; 122; 5) na web;
- terra: miolo (196; 124; 66);
- água: (60; 133; 191).

Nenhuma peça usa `render_priority` nem `z_index`. A ordem sai da profundidade e da altura y.

| O quê | Arquivo:linha | Cor / tamanho | Contorno | Risco |
|---|---|---|---|---|
| Rota tracejada da onda | `desenho_da_rota_da_onda.gd:10-17` | caixas de 0,6 × 1,5 u, vão de 1,0, y 0,045, **creme (0,93; 0,89; 0,72)**, opaco | não | **alto na terra**: o traço fica em cima da rota, creme sobre marrom quente; ok na grama |
| Alcance da tropa selecionada | `desenho_da_selecao.gd:7-15` | disco **branco a 22%**, y 0,04 | não | **muito alto** na terra e alto na grama |
| Caminho da ordem | idem | amarelo (1; 0,9; 0,2; 0,8), largura 0,4, y 0,06 | não | médio na terra (vizinho do laranja) |
| Número da tropa | `desenho_de_tropas.gd:20-28`, :314-324 | `Label3D` fonte 48, branco; selecionada amarelo; "Flechas!" vermelho | sim, `CONTORNO` 12, preto (padrão) | baixo |
| Alcance da torre | `desenho_de_torres.gd:12-19` | **branco a 18%** (y 0,05); o próximo nível creme a 16% (y 0,045) | não | **muito alto** em tudo; o do próximo nível quase some |
| Barras de vida | `barras_de_vida.gd:11-31`, `_draw` :131-149 (2D) | 44 × 8 px; jogador verde (0,3; 0,85; 0,35), inimigo vermelho (0,9; 0,3; 0,25); o fundo preto a 60% só na parte vazia | não | médio-alto: verde cheio sobre a grama; vermelho sobre a terra |
| Sinalizadores | `sinalizadores.gd:9-10, 69-75` + tema | botão 2D de 130 px, placa escura com borda dourada de 4 px | sim | baixo |
| Flechas | `desenho_de_flechas.gd:7-10` | caixa de 0,3 × 0,3 × 1,8, creme (1; 0,95; 0,6), y 1,5 | não | médio na terra |
| Avisos: travessia que pisca, marcador, linha até o atirador | `desenho_dos_avisos.gd:9-25` | vermelho (1; 0,3; 0,25) (a travessia a 85%); linha de 0,2 | não (o texto tem contorno) | **alto na terra**: luminância quase igual, só o matiz difere |
| Torre construída | `desenho_de_torres.gd:8-11`, :152-165 | **cilindro** de raio 1,2, altura 3/4/5, cores (0,36; 0,3; 0,24), (0,52; 0,36; 0,16), (0,8; 0,6; 0,14) | não | médio (vizinhas da terra; a do nível 0 é escura sobre a grama) |
| Unidades | `peca_de_arte.gd:25-30` | `Sprite3D` billboard, nearest, descarte de alfa; sem sombra nem anel | não | médio para os inimigos escurecidos (`desenho_de_inimigos.gd:22-31`) sobre a grama escura |
| Marco do portão | `vista_do_mapa.gd:148` | disco de raio 1,5, (0,85; 0,75; 0,4), y 0,07 | não | médio se o chão ali for terra |
| Etiqueta "Castelo" | `vista_do_mapa.gd:466-478` | `Label3D` branco, `no_depth_test` | sim | baixo |

Os itens marcados "muito alto" e "alto" são legibilidade. Que nível de contraste basta é decisão de produto, mas o problema é técnico: véus brancos translúcidos e traços creme sem borda.

## D. Pontos de torre

- O disco do jogo (`PontoDeTorre`) é opaco e **não muda nunca**: nem com torre construída, nem com o card aberto (`vista_do_mapa.gd:153-158`). Não existe destaque de "pode construir aqui".
  - A pista de que dá para construir é o próprio disco, mais o card que abre ao toque (`ligacao_das_torres.gd:78`, via `ponto_de_torre_em`).
- A torre construída é um **cilindro** (`desenho_de_torres.gd:152-165`), de raio 1,2 sobre o disco de 1,5. Sobra um anel de 0,3 u do disco à vista.
- **Se o disco do jogo sumir e ficar o pintado:**
  - O toque não muda, porque `ponto_de_torre_em` e `area_do_ponto_de_torre_na_tela` usam a ficha, não o nó.
  - Quebram só `test_vista_do_mapa.gd:62-66`, que contam os filhos de `PontosDeTorre`, e só se a pintura valer para a fase da fábrica.
  - Hoje isso não funciona, porque os discos pintados estão nos lugares antigos (item 1 do topo).
- **Se o disco do jogo ficar:** ele é opaco, com o topo a 0,3, e cobre a pintura no ponto real. Mas os discos pintados 1 e 2 continuam à vista em lugares sem ponto.
- A cor bege lisa (0,82; 0,8; 0,7) destoa do arenito pintado. Com a repintura, dá para trocar o disco 3D por um anel fino ou deixá-lo invisível. É decisão.
- A torre-cilindro sobre o arenito: a torre de nível 1 (0,52; 0,36; 0,16) fica perto do tom da terra.

## E. Testes que dependem do desenho

Feito por um subagente de leitura e conferido por amostragem. Conferi pessoalmente:
- que não há `get_image()` da tela (grep: só `test_castelo_no_mapa.gd:360` e uma folha em `test_folhas_das_unidades.gd:21`);
- `faixa_da_rota_com_travessia.gd`, `mapa_da_praia.gd` e `chao_na_tela.gd`;
- `test_castelo_no_mapa.gd:340-442`.

**Qual fase cada teste usa:**
- A praia real (mesmo id `praia_de_troia`) entra pela `TelaPartida` sem `configurar_fase` (`tela_partida.gd:88-89`), por `Catalogo.fase(&"praia_de_troia")`, por `FaseDeEnsaio.praia()` (`duplicate()`) e pelo `ModoDeCarga.fase_de` (`duplicate(true)`).
- `MapaDaPraia.aplicar()` (`testes/apoio/mapa_da_praia.gd`) copia a geometria da praia numa fase da fábrica, mas o id fica `fase_de_teste` (`fabrica.gd:7`).

**(a) O chão vira textura e as faixas e os discos deixam de ser desenhados:**

| Teste | O que afirma | Veredito |
|---|---|---|
| `test_castelo_no_mapa.gd:446` | os vértices da malha `AreaDoCastelo` tocam as duas laterais (praia) | **quebra se o nó não for criado**; passa se só for escondido |
| `test_vista_do_mapa.gd:412`, `:482`, `:464`, `:62`, `:69`, `:83-137`; `test_sinalizador.gd:77-107` | nós `AreaDoCastelo`, `BordaDoCastelo`, `Travessias`, `MarcoDoPortao`, `Rotas`, `PontosDeTorre`, com cast para `StandardMaterial3D` e as constantes de cor | só fase da fábrica (ou `MapaDaPraia`, id da fábrica): **não quebram** se a pintura for escolhida pelo id da praia. Quebram na compilação se as constantes (`COR_DO_CHAO`, `COR_DA_ROTA`, `Y_DA_ROTA`…) forem apagadas |
| `test_mapa_nas_telas_altas.gd:105` e `:170` | de 1440 a 3000, toda borda da tela cai em chão ou mar desenhado (`ChaoNaTela` → `cenario_desenhado()`) | ver abaixo |
| `test_mapa_nas_telas_altas.gd:189` | o toque no chão desenhado fora dos limites não vira ponto do mapa | pode quebrar se `cenario_desenhado()` passar a ser o retângulo da pintura (o "baixo" fica em z ≈ 39, e a pintura vai até 40) |
| `test_faixa_da_rota_com_travessia.gd:18` | o ajudante `apoio/faixa_da_rota_com_travessia.gd` e `VistaDoMapa.faixa_da_rota_na_tela` concordam em 17 amostras da praia | **não quebra**: a conta não lê malha. Mas nenhum teste prende a **pintura** às rotas da ficha |
| `test_tropas_no_fim_das_rotas.gd:41, 66`, `test_pausas_na_tela.gd:510`, `test_castelo_no_mapa.gd:325`, `test_fase_inteira_na_tela.gd`, `test_enquadramento.gd`, `test_trabalho_por_quadro.gd`, `test_aquecimento_dos_materiais.gd`, `testes/dados/*`, `test_projeto.gd`, `test_export.gd` | contas pela ficha e pela câmera | não quebram |

Sobre os testes `:105` e `:170` de `test_mapa_nas_telas_altas.gd`:
- Se `cenario_desenhado()` continuar devolvendo areia e mar, e eles continuarem desenhados por baixo, passam. Esses testes não sabem da pintura.
- Se passar a devolver o retângulo da pintura (x ±29,9), **quebram** nas laterais em 1440.

**(b) O castelo vira o K3:**
- Vale para a fase que receber a arte nova. Hoje `ARTE_DO_CASTELO` (`vista_do_mapa.gd:33`) é uma só para todas.
- **Quebram:**
  - `test_vista_do_mapa.gd:504-520` (tamanho = `TAMANHO_DA_ARTE`; 18·116/274 e 18·(116−46)/274 escritos);
  - `test_vista_do_mapa.gd:207` (o alto do sprite abaixo do portão);
  - `test_castelo_no_mapa.gd:407`: :434 (o alto passa do portão) e :440 (70/116 escrito).
- **Provavelmente quebram:** `test_castelo_no_mapa.gd:244` (pixels opacos sobre a fileira de trás), `:291` e `:325` (a linha da etiqueta muda com a arte).
- `test_vista_do_mapa.gd:187` confere `offset == (-w/2, 0)` e `position.y == 0`. Quebra se o K3 entrar com o `offset` do protótipo, com a base na linha 111 e o corpo fora do centro.
  - Saída: recortar o PNG para o corpo e a base (colunas 3-166, linhas 0-111, ficando 164×112). Assim a convenção de hoje continua valendo.
  - Não confirmei o que há nas 4 linhas opacas abaixo da base (112-115); pela profundidade, ficariam sob o chão.

**Novo teste que falta:** a geometria em que a pintura foi feita é igual à da ficha da praia. Ver F.

## F. Onde ligar o mapa pintado

- O núcleo diz que é "código puro… nunca depende de nós, cenas" (`nucleo/LEIAME.md`), e a `FichaFase` está em `nucleo/fichas/ficha_fase.gd`.
  - A ficha já tem um campo "só para a tela": `largura_da_rota` (:24-25).
  - Ainda assim, pôr textura ou cenário nela traria arte para dentro do núcleo e para toda cópia da ficha. **Não recomendo.**
- **Proposta:**
  1. Uma classe de tela `CenarioPintado extends Resource`, em `telas/partida/cenario_pintado.gd`, com:
     - `textura_do_chao` e o retângulo do mundo (x0, z0, x1, z1);
     - a água: máscara, ladrilhos, as 3 rampas como `PackedColorArray` e a câmera de referência (posição, base, FOV, viewport — ou a matriz pronta);
     - o castelo: textura, ou o PNG já recortado;
     - os enfeites: textura, posição, `pixel_size`, linha da base, espelhar;
     - **a geometria em que foi pintado** (rotas, pontos de torre, portão, limites, centro, raio, largura).
  2. O dado mora junto da arte, por convenção de id: `res://arte/cenarios/<id da fase>/cenario.tres`, ao lado dos PNG. É o mesmo molde do `arte_do_castelo` com `ResourceLoader.exists` (`vista_do_mapa.gd:106`, :447) e do `Catalogo._PASTA_FASES` (`dados/catalogo.gd:18`).
  3. A `VistaDoMapa` ganha `var cenario: CenarioPintado`, escolhido em `montar` pelo `fase.id`, com a mesma chance de os testes trocarem antes, como já fazem com `arte_do_castelo`.
     - Sem cenário, o desenho fica o de hoje.
     - A fábrica (`fase_de_teste`) e o `MapaDaPraia` (id da fábrica) seguem lisos.
     - A praia, o `FaseDeEnsaio.praia()` e o modo de carga recebem a pintura.
  4. **Trava:** um teste de dados compara a geometria gravada no cenário com a de `praia_de_troia.tres`. Se o John mexer em rota ou ponto de torre, o teste fica vermelho e avisa que a pintura precisa ser refeita (A03).
     - Opcional: em tempo de jogo, com geometria diferente, cair no desenho liso.
- Alternativa equivalente: um dicionário `{id: cenário}` na tela. Funciona, mas cada fase nova pede código.

## G. O relógio para a água

- **`Relogio`** (`nucleo/partida/relogio.gd`):
  - passos fixos de 1/20 s;
  - `consumir(delta_real)` devolve 0 na pausa (:33-45) e multiplica pela `velocidade` (:36);
  - `fracao_do_passo()` (:48);
  - `pausar_tatica`, `pausar_menu`, `retomar` e `definir_velocidade` (:66-86).
- **`AnimacaoDaUnidade.tempo_de_jogo(relogio)`** (`telas/partida/animacao_da_unidade.gd:82-83`) = `passo·DURACAO_DO_PASSO + fracao·DURACAO_DO_PASSO`. Para na pausa (tática e menu) e anda o dobro em 2x.
  - Quando a partida acaba, `Partida.avancar` para de contar passos (`nucleo/partida/partida.gd:67-74`).
- **Como as unidades usam:** `TelaPartida._process` (`tela_partida.gd:179-209`) passa `AnimacaoDaUnidade.tempo_de_jogo(partida.relogio)` para `desenho.atualizar` (:196-198) e para `desenho_de_tropas.atualizar` (:231).
  - O `_process` sai cedo com o resultado à vista (:180) e se desliga no fim (:209). A água congelaria aí.
- **Proposta:** no mesmo `_process`, `vista.atualizar_cenario(AnimacaoDaUnidade.tempo_de_jogo(partida.relogio))`. Ele chama o equivalente de `AguaAnimada.atualizar`.
  - O shader recebe só `quadro` (float inteiro), e só quando muda (6 vezes por segundo).
  - Os outros uniforms ficam fixos desde a montagem.
- **Escolha em aberto:** a água acelerar em 2x. Hoje acelera, como as unidades. Para não acelerar, bastaria o tempo real enquanto `relogio.pausa == NENHUMA` (lote 5).

## H. Importação e tamanho

**Como o jogo importa hoje:**
- Sete dos oito `.import` de `jogo/arte` (castelo e as 6 folhas) têm:
  - `compress/mode=0`, `mipmaps/generate=false`;
  - `detect_3d/compress_to=0`, `process/fix_alpha_border=true`;
  - `"vram_texture": false`.
- O oitavo, `provisoria/fundo_tela_inicial.png`, tem `compress_to=1`.
- A regra está escrita em `jogo/arte/LEIAME.md` ("sem mipmaps, sem compressão com perda (`compress/mode=0`, `detect_3d/compress_to=0`)").
- Nenhum teste confere os `.import` (grep sem resultado).

**O que a web pede** (`web/RELATORIO.md:198-210`):
- As artes como recursos importados.
- `compress/mode=0`, sem mipmaps e **`detect_3d/compress_to=0` explícito**. Na prova saiu `=1`, o padrão, que pode trocar para compressão de GPU ao ver a textura num material 3D salvo, estragando as cores da pintura e os números da máscara.
- Os JSON como constantes ou `.tres`.
- Medir no celular. Com a água desligada, voltar ao `StandardMaterial3D`, porque o shader pesa mesmo desligado.

**As artes finais** (achadas pelos relatórios e pelo md5 contra a pasta da prova da web):

| Arquivo (origem) | Medida | Formato | Disco | Observação |
|---|---|---|---|---|
| `lote4/textura_chao_lote4.png` | 760×2040 | RGBA | 738 KB (349 KB no `.pck`, WebP sem perda) | ~6,2 MB na GPU; **2040 fica a 8 px do mínimo garantido de `MAX_TEXTURE_SIZE` do WebGL2/ES3 (2048)** |
| `lote4/textura_chao_lote4.png.json` | — | — | — | retângulo e densidade: vira constante ou `.tres` |
| `lote5/mascara_agua_392x956.png` | 392×956 | RGB | 8,6 KB | dados nos canais: não pode ter perda nem `source_color` |
| `lote5/agua_rio_64x32.png` | 64×32 | L (cinza) | 369 B | |
| `lote5/agua_queda_32x64.png` | 32×64 | L | 397 B | |
| `lote5/mascara_agua.json` | — | — | — | as 3 rampas |
| `prototipo/camera_3000.json` | — | — | — | a câmera de referência do shader |
| `lote3/K3_castelo_168x128.png` (= `lote2/…`, mesmo md5) | 168×128 | RGBA | 14,8 KB | corpo nas colunas 3-166; base na linha 111; opaco nas linhas 13-115 |
| `lote3/T1_tocha_24x40.png` | 24×40 | RGBA | 797 B | base 37 |
| `lote3/T2_tenda_a_64x52.png` | 64×52 | RGBA | 3,1 KB | base 49 |
| `lote3/T3_tenda_b_64x52.png` | 64×52 | RGBA | 4,3 KB | base 47 |
| `lote4/enfeites_lote3.json` | — | — | — | posições dos enfeites |

- A pintura-fonte `lote4/pintura_lote4_392x956.png` (392×956, RGB, 545 KB) **não** vai para o jogo. Ela só é necessária para refazer a projeção.
- A prova da web somou +380.616 bytes ao `.pck` (+8,7%) e 0 ao `.wasm`.

## I. Registro de origem

- No repositório:
  - `jogo/arte/LEIAME.md` diz que as artes de `unidades/` e `castelo/` vieram do PixelLab em 08/12, que as fontes ficam fora do repo (`C:/sistemas/arte-pixellab/entrada/`) e como regerar (`tools/arte/empacotar.py`);
  - `jogo/arte/provisoria/LEIAME.md` diz de onde veio o fundo da tela inicial.
- **Não achei** manifesto com prompt, job, custo ou hash por arquivo, nem arquivo de créditos em `docs/`.
- A decisão A08 (`T00-relatorio.md:59`) pede "registro de origem (prompt, job, custo, hash)".
- Fora do repo, `t00/registro-de-geracao.md` tem cada chamada:
  - K3 = **L2-K3**, job `9069953a-…`, candidato c1;
  - tocha = **L3-T1**; tenda A = **L3-T2**; tenda B = **L3-T3**;
  - a pintura soma P2, L1-*, L2-*, L3-R2/G2/C3 e L4-E1/B1-B5, mais filtros por script;
  - lote 5: "nenhuma geração" (:132). A máscara e os ladrilhos saíram de `mascara_agua.py` e `gerar_ladrilho.py`, semente 7.
- Os roteiros que fazem a textura (`projetar.py`, `mascara_agua.py`, `gerar_ladrilho.py`…) estão só fora do repo.
- **Proposta:** `jogo/arte/cenarios/praia_de_troia/LEIAME.md` com, para cada arquivo:
  - o arquivo, a medida e o md5 (os da tabela H);
  - as chamadas do registro;
  - o comando de projeção (`projetar.py --camera camera_3000.json --super 1.47 --margem 24 --espelhar 2`).
- Trazer os roteiros para `tools/arte/` é uma decisão à parte.

## J. Riscos

1. **Geometria velha na pintura** (pontos de torre, item 1 do topo). Toda mudança de rota, ponto ou castelo pelo John pede repintura. Sem o teste-trava de F, isso passa calado.
2. **O castelo K3 sobre o portão e as tropas** (item 2 do topo).
3. **Cobertura:**
   - abaixo de 1920 (tablet), faltam ~8 u de pintura em cada lado em 1440;
   - em 3000, o alto tem só ~2 u de folga;
   - a área transparente da textura (~22%) fica fora do trapézio da câmera de 3000, justo nas laterais de baixo que as telas baixas enxergam.
   - É preciso manter `Chao` e `Mar` por baixo, com uma cor perto da grama, ou alargar a pintura. A emenda vai aparecer.
4. **Ordem de desenho e profundidade:**
   - o quad a y 0,001 com descarte de alfa fica no passo opaco e não briga com nada: o `Chao` tem o topo a −0,01, as rotas ficam de 0,01 a 0,02 e o resto está acima;
   - as unidades (billboard com descarte) ficam na frente do chão;
   - o `PontoDeTorre` (topo a 0,3) e o `MarcoDoPortao` cobrem a pintura;
   - **o quad não pode ser de alpha blend**, porque iria para o passo transparente e mudaria a ordem com os corpos (que são alpha blend) e os discos de alcance.
   - As tendas (altura de ~4,7 a 5 u, em x ±16,5/17,5, z 19-20) e as tochas são billboards. Cobrem na tela o que estiver atrás delas, ou seja, tropas mandadas para perto da rota 0 ou 2 nessa altura. Isso não foi medido; pede um teste como o do castelo.
5. **Desempenho no celular:** o shader roda em todo pixel do chão (a tela quase inteira) e faz uma multiplicação mat4 + 2 ou 3 leituras de textura. No SwiftShader, mesmo desligado, custa mais que o `StandardMaterial3D`. Ninguém mediu no celular.
   - O `AquecimentoDosMateriais` (`aquecimento_dos_materiais.gd`) não cobre shaders de cenário. O shader compila na montagem, mas o soluço na web não foi medido.
6. **Textura de 2040 px de altura** encostada no limite de 2048 do WebGL2 mínimo. Qualquer aumento de densidade estoura em aparelho fraco.
7. **Pixel não inteiro:**
   - 3,14 px de tela por pixel de arte em 1920;
   - fios de 1 px nas divisas;
   - a água treme 3 e 4 px;
   - árvores pintadas deitadas, com unidade passando "por cima" de árvore (protótipo, limitação 3).
8. **Legibilidade** (C): a rota tracejada creme, os véus brancos de alcance e o vermelho dos avisos sobre a terra.
9. **Processo** (A09): o cenário entra com chave liga/desliga, e só o integrador mexe na cena da partida.
10. **Tema e unidades** não decididos (item 4 do topo).

## K. Fatiamento sugerido

Cada tarefa tem teste próprio e deixa a suíte verde. Antes delas há duas decisões: o que fazer com os discos pintados, e o castelo K3 contra a regra do #201.

0. **(Pedir decisão)** Discos: repintar (inpaint, PixelLab) ou disco 3D por cima. Castelo: largura menor, recuo maior ou regra nova. Tema: vale ou praia.
1. **Artes para dentro**, em `jogo/arte/cenarios/praia_de_troia/`:
   - os 7 PNG (chão, máscara, 2 ladrilhos, castelo recortado 164×112, tocha, 2 tendas), com `.import` explícitos (`compress/mode=0`, `mipmaps/generate=false`, `detect_3d/compress_to=0`);
   - o `LEIAME.md` de origem com md5.
   - Teste (novo, de projeto): os arquivos existem, com as medidas da tabela H; cada `.import`, lido por `ConfigFile`, tem esses três valores; altura e largura ≤ 2048.
2. **`CenarioPintado` e o chão texturizado só na praia:**
   - o recurso com os dados dos JSON e a geometria;
   - o quad `ChaoPintado` (`StandardMaterial3D`: nearest, sem luz, descarte de alfa);
   - `Rotas`, `AreaDoCastelo`, `BordaDoCastelo`, `Travessias` e (conforme a decisão) `PontosDeTorre` **escondidos, não apagados**;
   - `Chao` e `Mar` continuam por baixo, como reserva.
   - Testes:
     - fábrica = desenho de hoje;
     - praia: quad no retângulo do recurso, com o material certo;
     - **trava de geometria** contra `praia_de_troia.tres`;
     - de 1440 a 3000, as bordas da tela caem em pintura opaca ou na reserva. É uma extensão do `ChaoNaTela`, lendo o alfa da imagem no ponto do mundo.
3. **Castelo, tochas e tendas** (depois da decisão 0):
   - a arte do castelo vem do cenário, e a fábrica mantém a `troia_castelo.png`;
   - `TAMANHO_DA_ARTE` e a linha da etiqueta passam a vir da arte;
   - os testes com números escritos (`test_vista_do_mapa.gd:513, 520`; `test_castelo_no_mapa.gd:440`) passam a usar a constante;
   - teste novo: os enfeites não cobrem rota, ponto de torre nem unidades nas vagas e na área de movimento, de 1440 a 3000, no molde de `test_castelo_no_mapa.gd:407`.
4. **Água com o relógio da partida:**
   - `ShaderMaterial` no quad, com chave liga/desliga; desligada = `StandardMaterial3D`;
   - `vista.atualizar_cenario(tempo_de_jogo)` no `_process`.
   - Testes:
     - `quadro` muda 6 vezes por segundo, fica igual na pausa tática e na do menu, dobra em 2x e fecha em 64 (o protótipo já tem a conta, `captura_lote5.gd:63-79`);
     - o shader carrega sem erro;
     - a máscara não tem região fora da água.
   - A medida no celular decide o padrão da chave.
5. **Legibilidade do que vai por cima:** contorno ou sombra na rota tracejada; véus de alcance com borda; avisos e barras de vida com borda.
   - Teste de contraste calculado (luminância e diferença de cor) contra as cores medidas da pintura: grama (90; 122; 5), terra (196; 124; 66), água (60; 133; 191). Não lê pixels.
6. **Guias e registro:** `jogo/arte/LEIAME.md` aponta para o cenário; o guia de teste do marco ganha o que olhar no mapa novo; o registro de origem é conferido.

Ajuste ao código:
- A tarefa 2 sozinha já muda a cara do jogo. As tarefas 3 e 5 podem vir antes da 4, que é a única com risco de desempenho.
- A medida no celular (manual, pelo link de teste) deveria vir logo depois da 2, com o shader ainda desligado.
