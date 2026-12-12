# Mapa pintado no jogo — plano de implementação (#255)

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** a fase de verdade passa a ser desenhada com o mapa pintado (chão, castelo, pontos de torre, enfeites e água animada), sem mudar nenhuma regra e sem mexer no desenho das fases de teste.

**Architecture:** um recurso de tela `CenarioPintado`, carregado pelo id da fase de `res://arte/cenarios/<id>/cenario.tres`. Com cenário, a `VistaDoMapa` mostra um plano com a textura da pintura e esconde as formas lisas que a pintura já traz; sem cenário, desenha como hoje. A água é um shader no material do chão, alimentado pelo tempo de jogo.

**Tech Stack:** Godot 4.7.2 (renderizador Compatibility, exportação web), GDScript, testes GUT em `jogo/testes/`.

**Spec:** `docs/superpowers/specs/2026-12-12-mapa-pintado-design.md`

**Levantamento (arquivo:linha de tudo; leia a seção indicada em cada tarefa):** `docs/superpowers/specs/2026-12-12-mapa-pintado-levantamento.md`. Atenção: o levantamento fala do castelo K3 e de discos pintados; isso mudou. Valem os arquivos e as medidas da tabela abaixo (castelo K4, pintura sem discos, disco como sprite).

## Restrições globais
- Tudo em português. A palavra que nomeia ciclos com prazo, proibida pelo teste de guarda da esteira, não aparece em texto novo. A palavra "bandeira" continua proibida em `jogo/` fora dos dois testes de guarda (as flâmulas do castelo são "flâmulas").
- TDD: teste visto falhando antes do código. Suíte do jogo inteira verde ao fim de cada tarefa (`GODOT=... bash .github/scripts/rodar-testes-do-jogo.sh`), sem `SCRIPT ERROR` nem aviso novo. As sete metas de tempo continuam pendentes.
- `jogo/nucleo/` e `jogo/dados/` não mudam. Nenhuma regra, número, toque ou seleção muda. A câmera e o enquadramento não mudam.
- Fase sem cenário (as de fábrica e as dos ajudantes de teste) é desenhada exatamente como hoje: os testes que as usam não mudam.
- As formas lisas que a pintura substitui são ESCONDIDAS quando há cenário, não apagadas do código.
- Artes do cenário em `jogo/arte/cenarios/praia_de_troia/`, importadas com `compress/mode=0`, `mipmaps/generate=false` e `detect_3d/compress_to=0`. Nenhuma textura com lado maior que 2048.
- Fontes das artes (fora do repositório; copie, não mova) e como cada uma entra no mundo (unidades do jogo: x para a direita, z para a câmera, y para cima):

| Fonte | Medida | No mundo |
|---|---|---|
| `C:/sistemas/arte-pixellab/mapa-vale/lote6/textura_chao_lote6.png` (+ `.json`) | 760×2040 RGBA | plano no chão de (−29,9032; −120,6106) a (29,9206; 39,9692), y = 0,001; sem filtro, sem repetição, descarte de alfa 0,5 |
| `.../lote6/K4_castelo_163x69.png` | 163×69 RGBA | castelo, 18 de largura, no lugar do castelo de hoje; altura 7,62 |
| `.../lote6/disco_ponto_de_torre_chao_38x38.png` | 38×38 RGBA | um por ponto de torre, deitado no chão, 3,0 de diâmetro, y = 0,03 |
| `.../lote3/T1_tocha_24x40.png` | 24×40 RGBA | duas tochas, em (−3,4; 37,1) e (3,4; 37,1) espelhada; base na linha 37; 4,39 de altura |
| `.../lote3/T3_tenda_b_64x52.png` | 64×52 RGBA | tenda em (−17,5; 20); base na linha 47 |
| `.../lote3/T2_tenda_a_64x52.png` | 64×52 RGBA | tenda em (16,5; 19); base na linha 49 |
| `.../lote5/mascara_agua_392x956.png` (+ `mascara_agua.json`) | 392×956 RGB | dados da água (não é cor: importar sem tratar como cor) |
| `.../lote5/agua_rio_64x32.png`, `.../lote5/agua_queda_32x64.png` | 64×32 e 32×64 | ladrilhos de ondinhas, com repetição, sem filtro |
| `.../prototipo/camera_3000.json` | — | a câmera de referência do shader da água |

- O protótipo, para consulta (não copie caminhos absolutos dele): `C:/sistemas/towerdefense-arte`, branch `prototipo/pintura-projetada`; relatórios em `C:/sistemas/arte-pixellab/mapa-vale/` (`lote5/RELATORIO.md` para a água, `lote6/RELATORIO.md` para as medidas finais, `web/RELATORIO.md` para a importação).
- Commits citam `(#255)` e terminam com `Co-Authored-By: Claude Fable 5.2 <noreply@anthropic.com>`.

## Foco da revisão
- Nenhum teste de regra nem de tela com fase de fábrica mudou de resultado: o caminho liso está intacto.
- De 1440 a 3000 de altura, nenhum canto da tela mostra buraco: ou é pintura opaca, ou é a reserva verde.
- O castelo novo, as tochas e as tendas não cobrem unidade nenhuma nas vagas do portão nem no caminho das rotas, nas três alturas (o teste do castelo continua valendo com a arte nova).
- A água para na pausa tática e na do menu, anda em dobro no 2x, e desligada não deixa shader nenhum no chão.
- A trava de geometria falha de verdade quando uma rota do `.tres` muda, e a mensagem diz o que fazer.
- Tudo o que é lido em tempo de jogo está dentro de `res://` (nada de caminho absoluto nem arquivo de fora do projeto).
- O toque no mapa, nos pontos de torre e no castelo continua funcionando com o cenário ligado.

---

### Task 1: as artes dentro do projeto

**Levantamento:** H e I.

**Files:**
- Create: `jogo/arte/cenarios/praia_de_troia/` com os dez PNG da tabela (nomes curtos e em português, sem número de lote: por exemplo `chao.png`, `castelo.png`, `disco_do_ponto_de_torre.png`, `tocha.png`, `tenda_a.png`, `tenda_b.png`, `agua_mascara.png`, `agua_rio.png`, `agua_queda.png`), os `.import` de cada um e `LEIAME.md`
- Modify: `jogo/arte/LEIAME.md` (apontar para o cenário)
- Test: `jogo/testes/arte/test_artes_do_cenario.gd` (novo)

**Interfaces:**
- Produces: os caminhos `res://arte/cenarios/praia_de_troia/<nome>.png` que as tarefas 2 a 5 usam (liste os nomes finais no relatório).

- [ ] **Step 1: teste que falha.** Para cada arte: o arquivo existe; a imagem carregada tem a medida da tabela; o `.import`, lido com `ConfigFile`, tem `compress/mode=0`, `mipmaps/generate=false` e `detect_3d/compress_to=0`; nenhum lado passa de 2048. A máscara da água não é importada como cor (confira o parâmetro que o Godot usa para isso e afirme-o).
- [ ] **Step 2:** copie os arquivos, rode a importação do Godot (`--headless --path jogo --import`), ajuste os `.import` que saírem com o padrão errado e importe de novo.
- [ ] **Step 3: `LEIAME.md` do cenário:** para cada arquivo, a medida, o md5, de onde veio (lote e chamadas do registro `C:/sistemas/arte-pixellab/mapa-vale/t00/registro-de-geracao.md`, citadas pelo código, por exemplo L6-K4) e o comando de projeção da pintura (está em `lote6/RELATORIO.md`, "Como repetir"). Diga que as fontes e os roteiros ficam fora do repositório e onde.
- [ ] **Step 4: suíte; commit** `Arte: o cenário pintado da praia entra no projeto (#255)`.

### Task 2: `CenarioPintado`, o chão pintado e a trava de geometria

**Levantamento:** A (como o protótipo monta), B (como o jogo desenha), E (testes), F (onde ligar), J.3 e J.4 (cobertura e ordem de desenho).

**Files:**
- Create: `jogo/telas/partida/cenario_pintado.gd` (`class_name CenarioPintado extends Resource`), `jogo/arte/cenarios/praia_de_troia/cenario.tres`
- Modify: `jogo/telas/partida/vista_do_mapa.gd`
- Test: `jogo/testes/telas/partida/test_cenario_pintado.gd` (novo), `jogo/testes/dados/test_cenario_da_praia.gd` (novo, a trava), os testes de `vista_do_mapa` que precisarem de um caso novo

**Interfaces:**
- Produces: `CenarioPintado` com, pelo menos: `textura_do_chao: Texture2D`; `retangulo_do_chao: Rect2` (x e z do mundo); `cor_da_reserva: Color`; a geometria em que foi pintado (`rotas: Array` de `PackedVector2Array`, `portao: Vector2`, `limites: Rect2`, `centro_do_castelo: Vector2`, `raio_do_castelo: float`, `largura_da_rota: float`); e os campos que as tarefas 3 e 4 preenchem (castelo, disco, enfeites, água), que podem nascer vazios. `VistaDoMapa.cenario: CenarioPintado` (nulo = desenho liso), escolhido na montagem por `ResourceLoader.exists("res://arte/cenarios/%s/cenario.tres" % fase.id)`, e que um teste pode trocar antes de montar (como já se faz com a arte do castelo). Um nó `ChaoPintado` (o plano com a textura).

- [ ] **Step 1: testes que falham, caminho liso.** Com fase de fábrica: `vista.cenario` é nulo, não existe `ChaoPintado`, e os nós de hoje (chão, rotas, área e borda do castelo, travessias, pontos de torre) estão visíveis como antes.
- [ ] **Step 2: testes que falham, praia.** Com a praia: existe `ChaoPintado` no retângulo do cenário, a y 0,001, com material sem luz, sem filtro, com descarte de alfa (não transparência misturada) e a textura do cenário; as rotas, a área e a borda do castelo e as travessias estão invisíveis; o chão liso continua visível por baixo, com `cor_da_reserva`. O toque num ponto de uma rota, num ponto de torre e no castelo dá o mesmo resultado com e sem cenário (use os ajudantes de toque que já existem).
- [ ] **Step 3: teste de cobertura.** De 1440 a 3000 de altura (as alturas que os testes de enquadramento já usam), para os quatro cantos e os meios das bordas da tela: o ponto do chão que a câmera enxerga ali cai em texel opaco da pintura, ou fora dela, onde aparece a reserva (afirme qual dos dois em cada caso e que nunca é "nada").
- [ ] **Step 4: a trava** (`jogo/testes/dados/`): a geometria gravada no cenário é igual à de `praia_de_troia.tres` (rotas ponto a ponto, portão, limites, centro, raio, largura da rota), com mensagem `A pintura do cenário foi feita para outra geometria: refaça a pintura (veja jogo/arte/cenarios/praia_de_troia/LEIAME.md) ou atualize o cenário.` Os pontos de torre NÃO entram na trava.
- [ ] **Step 5: implemente.** A `cor_da_reserva` é a grama média da pintura, `Color8(90, 122, 5)`. Confira a ordem de desenho descrita no levantamento J.4 (o plano fica no passo opaco).
- [ ] **Step 6: suíte; commit** `Tela: a praia é desenhada com o chão pintado (#255)`.

### Task 3: castelo novo, disco dos pontos de torre e enfeites

**Levantamento:** B (castelo e pontos de torre), D, E (os testes do castelo), J.4.

**Files:**
- Modify: `jogo/telas/partida/cenario_pintado.gd`, `jogo/arte/cenarios/praia_de_troia/cenario.tres`, `jogo/telas/partida/vista_do_mapa.gd`
- Test: `jogo/testes/telas/partida/test_castelo_no_mapa.gd`, `test_vista_do_mapa.gd` (os casos que leem a arte do castelo), `test_cenario_pintado.gd`

**Interfaces:**
- Consumes: `VistaDoMapa.cenario`, os caminhos das artes da tarefa 1.
- Produces: no `CenarioPintado`: `arte_do_castelo: Texture2D`; `arte_do_disco: Texture2D` e `diametro_do_disco: float` (3,0); `enfeites: Array` (cada um com textura, posição x e z, linha da base, tamanho do pixel e se é espelhado).

- [ ] **Step 1: testes que falham.** Com cenário: o castelo usa a arte do cenário, com 18 de largura e a mesma altura de hoje (7,62, tolerância 0,01); em cada ponto de torre da fase há um disco-sprite deitado, centrado no ponto, com 3,0 de diâmetro, e o disco liso de hoje está invisível; os quatro enfeites estão nas posições da tabela. Sem cenário: castelo e pontos de torre como hoje.
- [ ] **Step 2: os testes do castelo com a arte nova.** Os testes que medem o castelo (não cobre unidades nas vagas do portão em 1920, 2340 e 3000; etiqueta; números escritos da arte antiga) passam a ler as medidas da arte em uso e rodam com a praia. Se o castelo novo cobrir alguma unidade, NÃO mude a regra nem o recuo: pare e relate os números.
- [ ] **Step 3: teste dos enfeites.** No molde do teste do castelo: nas três alturas, nenhuma tocha ou tenda cobre unidade nas vagas do portão (até 15 tropas), nem um ponto no eixo de qualquer rota, nem um ponto de torre. O enfeite que cobrir sai do cenário (diga qual e por quê); não mude a posição por conta própria.
- [ ] **Step 4: ponto de torre com torre.** Confira o que o jogo desenha quando há torre construída e quando o ponto está em destaque ("pode construir"), e garanta que continua visível e no lugar por cima do disco-sprite; teste.
- [ ] **Step 5: implemente; suíte; commit** `Tela: castelo, pontos de torre e enfeites do cenário pintado (#255)`.

### Task 4: o que se desenha por cima continua legível

**Levantamento:** C (inteira).

**Files:**
- Modify: os desenhos apontados na seção C do levantamento (a rota tracejada do chamador da onda, os véus de alcance, os avisos), só no que for cor, contorno ou espessura
- Test: `jogo/testes/telas/partida/test_legibilidade_sobre_o_cenario.gd` (novo)

**Interfaces:**
- Produces: nada de API; uma função de teste que calcula o contraste entre duas cores (razão de luminância relativa, como na regra de acessibilidade) para os outros testes usarem.

- [ ] **Step 1: teste que falha.** Para cada elemento que se desenha sobre o chão (rota tracejada, véu de alcance da torre e das tropas, aro de seleção, avisos), o contraste da cor dele (ou do contorno dele) contra cada fundo da pintura é de pelo menos 3 para 1: grama `Color8(90, 122, 5)`, terra `Color8(196, 124, 66)`, água `Color8(60, 133, 191)`. Liste no teste os elementos e as cores que cada um usa hoje, lidas do código (constantes), não digitadas de novo.
- [ ] **Step 2:** ajuste o mínimo: de preferência um contorno escuro fino (ou uma sombra) no elemento que falha, em vez de trocar a cor que o jogador já conhece. O ajuste vale com e sem cenário (um desenho só), a não ser que estrague o caminho liso; se estragar, condicione ao cenário e diga por quê.
- [ ] **Step 3: suíte; commit** `Tela: rota tracejada, alcance e avisos legíveis sobre o mapa pintado (#255)`.

### Task 5: a água animada pelo relógio da partida

**Levantamento:** A (o shader do protótipo), G (o relógio), H (a máscara), J.5.

**Files:**
- Create: `jogo/telas/partida/agua_do_cenario.gdshader` (ou o nome que seguir a convenção da pasta), o que mais o shader precisar
- Modify: `jogo/telas/partida/cenario_pintado.gd`, `cenario.tres`, `vista_do_mapa.gd`, `tela_partida.gd` (só a chamada por quadro e a leitura da chave)
- Test: `jogo/testes/telas/partida/test_agua_do_cenario.gd` (novo)

**Interfaces:**
- Consumes: `ChaoPintado` e `VistaDoMapa.cenario`.
- Produces: `VistaDoMapa.atualizar_cenario(tempo_de_jogo: float)`, chamada pelo `_process` da tela com o mesmo tempo que anima as unidades; no `CenarioPintado`, os dados da água (máscara, ladrilhos, as três rampas de cor, a câmera de referência, quadros por segundo = 6, tamanho do laço = 64); uma chave `agua_ligada: bool` na vista, verdadeira por padrão, que a tela põe em falso quando a URL traz `?agua=0` (veja como o `?carga=N` é lido hoje e faça igual).

- [ ] **Step 1: testes que falham.** O quadro da água é `floor(tempo_de_jogo × 6) mod 64`: muda 6 vezes por segundo de jogo, não muda na pausa tática nem na do menu, anda o dobro em 2x e volta a 0 depois de 64. Com `agua_ligada` falso, o material do chão é o simples (sem shader) e `atualizar_cenario` não faz nada. Com a água ligada, o material é o do shader e recebe o quadro só quando ele muda. O shader carrega sem erro. A máscara tem as três regiões (rio, queda, riacho) e nenhuma delas encosta em rota (confira contra as rotas da fase).
- [ ] **Step 2: implemente** a partir do shader do protótipo, com TODOS os dados vindos do `CenarioPintado` e das artes importadas (nada de JSON lido de fora, nada de caminho absoluto). O tempo vem só de `atualizar_cenario`; não use o tempo próprio do shader.
- [ ] **Step 3: a chave na URL** e um teste dela. Fase sem cenário ignora a chave.
- [ ] **Step 4: suíte; commit** `Tela: a água do cenário anima com o relógio da partida (#255)`.

### Task 6: guias e registro

**Files:**
- Modify: `docs/GUIA_TESTE_MARCO_1.md`, `docs/MARCO_1_CONFERENCIA.md`, `jogo/arte/LEIAME.md` se faltar algo

- [ ] **Step 1:** o guia de teste ganha "O que olhar no mapa novo": o mapa pintado; os pontos de torre como discos de arenito; o castelo; a água andando, parando na pausa; a chave `?agua=0` para comparar o desempenho; como ler os quadros por segundo no registro da partida; o que fazer se ficar lento (dizer o aparelho e o número, com e sem água); o que é a faixa verde lisa nas laterais em tablet. A conferência do marco ganha a seção do cenário com os testes que o cobrem (nomes que existem).
- [ ] **Step 2: commit** `Guias: o mapa pintado e como medir a água no celular (#255)`.
