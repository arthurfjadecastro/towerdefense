# Marco 1 · T3b · Painel do castelo: treinar, Repetir e presets (#102) · Plano

> História de tela da pilha do Marco 1 (épico #57). Decisões marcadas [C] são do construtor.

**Goal:** tocar no castelo abre o painel de treinar: o jogador monta a tropa pelas cartas, vê o custo acumulado, confirma e a tropa sai para a bandeira; pode repetir a última tropa com um toque, usar os três presets e trocar o que cada preset guarda (GDD §5.1 e §13). Esta é a tela da hipótese H-01.

**Architecture:** o painel é um script próprio (`PainelDoCastelo`) que guarda uma `Composicao` do núcleo e **não conhece a partida**: recebe o saldo, as fichas das cartas e os presets por funções de atualização, e avisa o que o jogador quer por sinais. `TelaPartida` liga os sinais aos comandos da `Partida` e reabastece o painel a cada quadro. A regra do que cabe e do que pode ser confirmado é a da `Composicao`; a tela não repete conta.

**Spec:** `docs/superpowers/specs/2026-12-04-marco-1-nucleo-design.md`, seções 8 e 10; GDD §5.1, §5.2 e §13; pedido #69 (painel fechado na pausa tática: fica para a T6, que cria os botões de pausa).

## Global Constraints

- TDD para tudo que tem comportamento testável. Suíte: `bash .github/scripts/rodar-testes-do-jogo.sh`, código 0, sem `SCRIPT ERROR`.
- `jogo/telas/` não muda o estado da partida por conta própria: só comandos (`comprar_tropa`, `repetir_ultima_tropa`, `comprar_preset`, `salvar_preset`) e leituras.
- O painel não faz conta de custo nem de validade: usa `Composicao` (`cabe`, `custo`, `pode_confirmar`, `quantidade`).
- Nos testes de tela, processamento automático desligado e `tela._process(delta)` com delta fixo.
- Textos em português, só com caracteres comuns. Alvos de toque com pelo menos 120 px de altura. Funciona em 1080 × 1920, 2340, 2520 e 1440.
- Conferência visual no PC em tempo real e na web, como manda o `LEIA-PRIMEIRO.md`.
- Commits citam `#102`.

## Review Focus

- O saldo não muda durante a montagem; só ao confirmar (GDD §5.1).
- Carta sem saldo para mais uma unidade fica marcada e não acrescenta nada ao ser tocada.
- Confirmar duas vezes rápido não compra duas tropas com a mesma montagem: a composição é limpa na primeira.
- Preset carregado e depois alterado é compra por montagem, não por preset (o registro da H-01 depende disso).
- Compra recusada pela partida (por exemplo, o saldo caiu entre o quadro e o toque) não limpa a montagem nem fecha o painel.
- O painel aberto não esconde a barra do topo nem os sinalizadores.

---

## Task 1 · `PainelDoCastelo`: cartas e montagem

**Arquivos:**
- Criar: `jogo/telas/partida/painel_do_castelo.gd`
- Teste: `jogo/testes/telas/partida/test_painel_do_castelo.gd`

```gdscript
class_name PainelDoCastelo extends PanelContainer
signal confirmar(unidades: Array[FichaUnidade], preset: int)   # preset = índice do preset intacto, ou -1 se foi montagem
signal repetir
signal salvar_preset(indice: int, unidades: Array[FichaUnidade])
signal fechar

func montar(cartas: Array[FichaUnidade]) -> void        # cria o painel com uma carta por ficha, na ordem
## Chamado a cada quadro pela tela.
func atualizar(saldo_de_comida: int, tem_ultima: bool, custo_da_ultima: int, destino: String) -> void
func definir_presets(nomes: PackedStringArray, composicoes: Array) -> void   # cada composição é Array[FichaUnidade]
func composicao() -> Composicao
```

**Layout** (painel na parte de baixo da tela, largura inteira menos margem; de cima para baixo):

1. Título `Castelo` e o botão `Fechar` (`%BotaoFecharCastelo`).
2. **Cartas** (`%Carta0`, `%Carta1`, `%Carta2`): uma por ficha, lado a lado. Texto da carta, em três linhas: o nome; `70 de Comida`; `Vida 200 · Ataque 20 · Defesa 20` (números inteiros). Toque na carta: `composicao().adicionar(ficha)`.
3. **Montagem** (`%TextoDaMontagem`): `Tropa 3 de 10 · 190 de Comida`, e na linha de baixo a contagem por nome, na ordem das cartas, só de quem tem unidades: `2 Infantaria, 1 Arqueiro`. Vazia: `Tropa 0 de 10 · 0 de Comida` e, embaixo, `Toque nas cartas para montar`.
4. **Botões da montagem:** `Limpar` (`%BotaoLimpar`), `Repetir (190)` (`%BotaoRepetir`, com o custo da última tropa; sem tropa anterior o texto é `Repetir` e o botão fica desligado) e o botão de confirmar (`%BotaoConfirmar`), cujo texto é o **destino** recebido em `atualizar` (por exemplo `Enviar para a rota B`).
5. **Presets** (`%Preset0`, `%Preset1`, `%Preset2`): texto `Pouco recurso (140)`, com o nome e o custo. E o botão `Salvar preset` (`%BotaoSalvarPreset`), de ligar e desligar.

**Regras do painel:**

- **Carta marcada** (GDD §5.1): quando `composicao().cabe(ficha, saldo)` é falso, a carta fica desligada e avermelhada (`modulate = Color(1, 0.55, 0.5)`). Senão, ligada e sem tinta.
- **Confirmar** ligado só quando `composicao().pode_confirmar()` e o custo cabe no saldo. Ao tocar, emite `confirmar(cópia das unidades, preset)` e **não** limpa nem fecha: quem decide é a tela, pelo resultado do comando (veja a Task 2).
- **Limpar** zera a montagem. **Repetir** emite `repetir`; fica desligado sem tropa anterior ou sem saldo para ela.
- **Preset, modo normal:** tocar num preset troca a montagem pela composição dele e guarda o índice como "preset intacto". Qualquer mudança na montagem depois disso (carta, Limpar) desfaz o "intacto" (volta a -1). Preset cujo custo não cabe no saldo fica desligado.
- **Preset, modo salvar:** com `Salvar preset` ligado e uma montagem que pode ser confirmada, tocar num preset emite `salvar_preset(indice, cópia das unidades)` e desliga o modo. Com a montagem inválida, `Salvar preset` fica desligado. No modo salvar, os presets ficam todos ligados e com o texto `Salvar em Pouco recurso`.
- `limpar_montagem()` pública, para a tela chamar depois de uma compra aceita.

**Testes** (painel solto num `SubViewport`, com as três fichas de tropa da `Fabrica` — infantaria 70, arqueiro 50, cavalaria 110 — e dois presets: "Pequeno" = 2 infantarias, "Grande" = 3 infantarias e 2 arqueiros):

- Ao montar: três cartas com os textos certos; montagem vazia com o texto de vazio; Confirmar desligado; Repetir desligado e com o texto `Repetir`.
- Tocar na carta 0 duas vezes e na 1 uma vez, com saldo 1000: `Tropa 3 de 10 · 190 de Comida` e `2 Infantaria, 1 Arqueiro`; Confirmar ligado, com o texto do destino passado em `atualizar`.
- Com 1 unidade, Confirmar desligado.
- Saldo 139 com uma infantaria montada: a carta 0 e a carta 2 ficam desligadas e avermelhadas; a carta 1 (50) continua ligada. Tocar na carta desligada não muda a montagem.
- Com 10 unidades, todas as cartas ficam desligadas.
- Montagem de 190 com saldo 189: Confirmar desligado.
- `%BotaoConfirmar.pressed.emit()` emite `confirmar` com as 3 fichas, na ordem, e preset -1; a montagem **continua** lá depois do sinal.
- `Limpar` zera. `limpar_montagem()` também.
- Repetir: `atualizar(1000, true, 190, …)` → texto `Repetir (190)`, ligado; `pressed` emite `repetir`. Com saldo 189 → desligado.
- Preset 1 tocado: a montagem vira 3 infantarias e 2 arqueiros; Confirmar emite `confirmar` com preset 1. Tocar numa carta depois do preset e confirmar → preset -1.
- Preset de custo 310 com saldo 300 → desligado.
- Modo salvar: com 2 cavalarias montadas, `%BotaoSalvarPreset` ligado; os presets mostram `Salvar em Pequeno` e `Salvar em Grande`; tocar no preset 0 emite `salvar_preset(0, [cavalaria, cavalaria])` e o modo desliga. Com a montagem vazia, `%BotaoSalvarPreset` fica desligado.
- `definir_presets` de novo com outros nomes e composições atualiza os textos e os custos.
- O painel cabe na largura de 1080 e cada botão tem pelo menos 120 de altura.

## Task 2 · O castelo abre o painel, e o painel compra

**Arquivos:**
- Modificar: `jogo/telas/partida/tela_partida.gd`, `jogo/telas/partida/vista_do_mapa.gd`
- Teste: `jogo/testes/telas/partida/test_painel_do_castelo_na_tela.gd`

- **Abrir:** no modo normal, um toque no mapa dentro do círculo do castelo ou sobre o corpo do castelo abre o painel (`%PainelDoCastelo`). `VistaDoMapa` ganha `func e_o_castelo(ponto_do_mapa: Vector2) -> bool` (dentro do círculo, ou dentro do retângulo do corpo do castelo). A barra de ações ganha o botão `Castelo` (`%BotaoCastelo`), que abre o mesmo painel; **o botão provisório `Tropa` da T3a sai**.
- Abrir o painel do castelo fecha o painel da onda, e vice-versa. Entrar no modo bandeira fecha os dois.
- **Cartas:** as três fichas de `Catalogo.TROPAS`, nessa ordem. Nos testes, a tela aceita as cartas por uma função (`configurar_cartas(fichas)`), antes de entrar na árvore.
- **A cada quadro, com o painel aberto:** `painel.atualizar(economia.comida, tropas.tem_ultima(), custo da última composição, destino)` e, quando os presets mudarem, `painel.definir_presets(...)`.
- **Destino** (GDD §5.1: o botão mostra o destino): pela bandeira da partida. Na rota: `Enviar para a rota A` (B, C). No castelo: `Enviar para o castelo`.
- **Sinais → comandos:**
  - `confirmar(unidades, preset)`: com preset ≥ 0 chama `partida.comprar_preset(preset)`; senão `partida.comprar_tropa(unidades)`. Se o comando foi aceito (`Recusa.NENHUMA`): `painel.limpar_montagem()` e o painel **continua aberto** (para comprar outra em seguida) [C]. Se foi recusado: nada muda no painel.
  - `repetir`: `partida.repetir_ultima_tropa()`.
  - `salvar_preset(i, unidades)`: `partida.salvar_preset(i, unidades)` e, se aceito, os presets do painel são reabastecidos.
  - `fechar`: esconde o painel (a montagem fica guardada para a próxima vez que abrir).
- Com a partida encerrada, o painel fecha e não abre mais.
- A área do mapa não muda com o painel aberto (ele cobre a parte de baixo, como o painel da onda).

**Testes** (fase de teste com ondas, saldo 1000, presets "Pequeno" e "Grande"; cartas da `Fabrica`; `set_process(false)`):

- Painel escondido ao entrar. `tocar_no_mapa(vista.na_tela(portão))` → painel visível. `%BotaoCastelo.pressed.emit()` também abre. Toque no chão fora do castelo não abre.
- `%BotaoTropaProvisorio` não existe mais.
- Montar 2 infantarias e confirmar: uma tropa em `partida.tropas.em_campo`, Comida 860, último comando `comprar_tropa` com `origem == &"montagem"`; depois de um `_process`, a montagem do painel está vazia e o painel continua aberto.
- Tocar no preset 0 e confirmar: último comando com `origem == &"preset"`; `registro.compras_por_preset == 1`.
- Preset 0, mais uma carta, confirmar: `origem == &"montagem"`.
- Repetir depois de uma compra: segunda tropa igual, `registro.compras_por_repetir == 1`.
- Texto do destino: bandeira no portão → `Enviar para o castelo`; depois de `partida.mover_bandeira` para a rota 1 e um `_process` → `Enviar para a rota B`.
- O saldo não muda enquanto se monta (10 toques em cartas, Comida continua 1000).
- Compra recusada: com a montagem pronta, ponha `partida.relogio.pausar_tatica()` e emita `confirmar` → nenhuma tropa, a montagem continua, o painel continua aberto.
- Salvar preset pela tela: montar 2 cavalarias, ligar `Salvar preset`, tocar no preset 0 → `partida.tropas.composicao_do_preset(0)` tem 2 cavalarias, e depois de um `_process` o texto do preset 0 mostra o custo 220.
- Abrir o painel da onda (toque no sinalizador) fecha o do castelo; abrir o do castelo fecha o da onda; `%BotaoBandeira` fecha os dois.
- Fechar e reabrir mantém a montagem.
- Partida encerrada (`partida.desistir()` e um `_process`): painel escondido; o toque no castelo não abre.
- O painel aberto não cruza a barra do topo nem os sinalizadores, nas quatro alturas.

## Task 3 · Conferir com os olhos, no PC e na web

Capturas (PC em tempo real em 540 × 960 e 450 × 975; web em 540 × 960):

1. painel do castelo aberto e vazio, logo ao tocar em `Castelo`;
2. depois de tocar 2 vezes na carta da infantaria e 1 na do arqueiro: a montagem, o custo e o botão `Enviar para o castelo`;
3. depois de confirmar e de mover a bandeira para o meio da rota do centro: o botão com `Enviar para a rota B` e a tropa comprada andando;
4. com a Comida gasta até sobrar menos de 110: a carta da cavalaria avermelhada;
5. o modo `Salvar preset` ligado, com os presets mostrando `Salvar em …`.

Na web, tire primeiro uma captura do painel aberto para ver onde ficam as cartas e os botões e só então mande os cliques. Confira: os textos das cartas cabem sem cortar; o painel deixa o campo parcialmente visível (GDD §13); nada cobre a barra do topo.
