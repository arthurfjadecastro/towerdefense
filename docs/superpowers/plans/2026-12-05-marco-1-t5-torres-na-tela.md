# Marco 1 · T5 · Torres na tela: construir, evoluir e ver as flechas (#112) · Plano

> História de tela da pilha do Marco 1 (épico #57). Decisões marcadas [C] são do construtor.

**Goal:** tocar num ponto de torre vazio abre o card de construir; tocar numa torre abre o card de evoluir, com ganhos e custo; a torre construída aparece no mapa com o raio visível quando selecionada, e as flechas aparecem voando (GDD §9 e §13: "a torre evolui tocando nela no mapa"; "cada evolução mostra um card com ganhos, mudança visual e custo").

**Architecture:** a tela continua sem regra. O card é um script próprio (`CardDaTorre`) que não conhece a partida: recebe os textos e avisa o que o jogador quer por sinais. Os desenhos novos (`DesenhoDeTorres`, `DesenhoDeFlechas`) seguem o molde dos outros desenhos da tela (uma peça por coisa, reaproveitada, sem `MultiMesh`). `TelaPartida` liga os sinais aos comandos `construir_torre` e `evoluir_torre` e decide o que um toque no mapa quer dizer.

**Spec:** `docs/superpowers/specs/2026-12-04-marco-1-nucleo-design.md`, seções 7 e 10; GDD §9 e §13; pedidos #58 e #68.

## Global Constraints

- TDD para tudo que tem comportamento testável. Suíte: `bash .github/scripts/rodar-testes-do-jogo.sh`, código 0, sem `SCRIPT ERROR`.
- `jogo/telas/` não muda o estado da partida por conta própria: só os comandos `construir_torre` e `evoluir_torre` e leituras (`partida.torres`, as flechas em voo, a ficha da torre da fase, `economia.ouro`).
- O card não faz conta de regra: custo, ganhos e se dá para comprar vêm da ficha e do saldo, passados pela tela.
- Nos testes de tela, processamento automático desligado e `tela._process(delta)` com delta fixo; cliques que provam o caminho do toque passam pelo viewport.
- Sem `MultiMesh`. Materiais sem luz. Textos em português, só com caracteres comuns. Botões com pelo menos 120 px de altura.
- Funciona em 1080 × 1920, 2340, 2520 e 1440.
- Conferência visual no PC em tempo real e na web, como manda o `LEIA-PRIMEIRO.md`.
- Commits citam `#112`.

## Review Focus

- Toque num ponto de torre com uma tropa selecionada: manda a tropa? Não: o ponto de torre não é caminhável; abre o card da torre e a tropa continua selecionada.
- Card aberto e o Ouro acabando no meio: o botão desliga no quadro seguinte.
- Comando recusado (pausa, sem Ouro) não fecha o card nem desenha torre.
- Torre no nível máximo: o card diz isso e não tem botão de comprar.
- Flecha cujo alvo morreu some da tela no mesmo quadro.
- Muitas flechas (4 torres de 3 flechas): nenhuma peça sobrando visível.

---

## Task 1 · Torres e flechas desenhadas

**Arquivos:**
- Criar: `jogo/telas/partida/desenho_de_torres.gd`, `jogo/telas/partida/desenho_de_flechas.gd`
- Modificar: `jogo/telas/partida/tela_partida.gd`, `jogo/telas/partida/vista_do_mapa.gd` (se os pontos de torre vazios precisarem de destaque)
- Teste: `jogo/testes/telas/partida/test_desenho_de_torres.gd`, `test_desenho_de_flechas.gd`

- **Torre construída:** no ponto dela, um cilindro de 1,2 u de raio. A altura e a cor mostram o nível (a "mudança visual" do GDD §9): base 3 u e `Color(0.55, 0.5, 0.42)`; 1ª evolução 4 u e `Color(0.6, 0.52, 0.36)`; 2ª evolução 5 u e `Color(0.68, 0.55, 0.28)`. O ponto vazio continua como o disco claro que a vista já desenha.
- **Raio da torre selecionada** (a que está com o card aberto): disco translúcido `Color(1, 1, 1, 0.18)` com o raio do nível atual; com o card de evoluir aberto, um segundo disco mais claro mostra o raio do próximo nível.
- **Flechas:** uma caixa fina (0,15 × 0,15 × 0,9 u) por projétil em voo, na posição dele, 1,5 u acima do chão, virada para onde ele vai. Cor `Color(0.95, 0.9, 0.7)`.
- Peças reaproveitadas; o que sobra fica escondido. Cada desenho expõe o que os testes precisam (quantas peças visíveis, posição, cor, altura).

**Testes:** sem torres, nada visível; uma torre no ponto 0 no nível 0, depois 1, depois 2 → altura e cor de cada nível, na posição do ponto; duas torres → duas peças; flechas: 0, 3 e depois 1 em voo → 0, 3 e 1 peças visíveis nas posições dos projéteis; raio visível só para a torre selecionada, com o raio do nível.

## Task 2 · `CardDaTorre`

**Arquivos:**
- Criar: `jogo/telas/partida/card_da_torre.gd`
- Teste: `jogo/testes/telas/partida/test_card_da_torre.gd`

```gdscript
class_name CardDaTorre extends PanelContainer
signal comprar          # construir ou evoluir, conforme o que o card está mostrando
signal fechar
## Mostra o card. `titulo`: "Construir torre", "Evoluir torre" ou "Torre no nível máximo".
## `linhas`: o que a torre tem ou ganha, uma por linha. `custo`: Ouro, ou -1 se não há o que comprar.
## `pode_comprar`: se o saldo cobre (e a era permite).
func mostrar(titulo: String, linhas: PackedStringArray, custo: int, pode_comprar: bool, motivo: String = "") -> void
```

Layout (na parte de baixo da tela, como os outros painéis): título (`%TituloDoCard`), as linhas (`%TextoDoCard`), o botão de comprar (`%BotaoComprarTorre`, com o texto `Construir (300 de Ouro)` ou `Evoluir (150 de Ouro)`) e `Fechar` (`%BotaoFecharCard`). Sem o que comprar (`custo == -1`), o botão de comprar some. Com `pode_comprar` falso, o botão fica desligado e aparece o motivo (`%MotivoDoCard`): `Falta Ouro` ou `Exige a 2ª era`.

**Testes:** card de construir com as linhas e o botão `Construir (300 de Ouro)` ligado; sem Ouro → desligado, com `Falta Ouro`; nível máximo → sem botão de comprar; `pressed` no botão emite `comprar`; `Fechar` emite `fechar`; o card cabe na largura de 1080 e os botões têm pelo menos 120 de altura.

## Task 3 · Tocar no ponto, construir e evoluir

**Arquivos:**
- Modificar: `jogo/telas/partida/tela_partida.gd`, `jogo/telas/partida/vista_do_mapa.gd`
- Teste: `jogo/testes/telas/partida/test_torres_na_tela.gd`

- `VistaDoMapa` ganha `func ponto_de_torre_em(ponto_do_mapa: Vector2) -> int`: o índice do ponto de torre a até 2,5 u do toque (o mais próximo), ou -1.
- **Toque no mapa, modo normal**, nova ordem de prioridade: (1) tropa tocada; (2) ponto de torre tocado → abre o card daquele ponto, e a tropa selecionada, se houver, continua selecionada; (3) ordem para a tropa selecionada; (4) castelo; (5) nada.
- **Textos do card**, montados pela tela a partir da ficha da torre da fase (`fase.torre`):
  - ponto vazio: título `Construir torre`; linhas `Ataque 15 por flecha`, `2 flechas por disparo`, `Raio 9`; custo = `custo_ouro` da ficha;
  - torre abaixo do nível máximo: título `Evoluir torre`; uma linha por coisa que **muda** no próximo nível, no formato `Ataque por flecha: 15 para 19`, `Raio: 9 para 10,5`, `Flechas por disparo: 2 para 3` (números sem casa decimal quando inteiros, vírgula como separador decimal); custo = `custo_ouro` do próximo nível;
  - torre no nível máximo: título `Torre no nível máximo`; as três linhas do nível atual; custo -1.
  - `pode_comprar`: o Ouro cobre e, na evolução, `era_exigida` do próximo nível não passa de `partida.era`; o motivo acompanha.
- A cada quadro, com o card aberto, a tela refaz o `pode_comprar` (o Ouro muda).
- **`comprar`:** chama `partida.construir_torre(indice)` ou `partida.evoluir_torre(indice)`. Aceito: o card passa a mostrar o próximo estado da mesma torre (depois de construir, o card de evoluir) [C]. Recusado: o card continua como está.
- Abrir o card fecha o painel da onda e o painel do castelo, e vice-versa; entrar no modo bandeira fecha o card. Partida encerrada: o card fecha e não abre.

**Testes** (fase de teste, torre da `Fabrica`: preço 300; base ataque 10, 2 flechas, raio 12; 1ª evolução ataque 15, raio 14, custo 150; 2ª evolução 3 flechas, custo 300; Ouro 1000):

- `ponto_de_torre_em`: no ponto → o índice; a 2 u → o índice; a 3 u → -1; entre dois pontos → o mais próximo.
- Toque no ponto 0 vazio: card `Construir torre`, com `Ataque 10 por flecha`, `2 flechas por disparo`, `Raio 12` e o botão `Construir (300 de Ouro)` ligado.
- `comprar`: uma torre em `partida.torres.construidas`, Ouro 700, último comando `construir_torre` com `ponto == 0`; o card passa a `Evoluir torre` com as linhas `Ataque por flecha: 10 para 15` e `Raio: 12 para 14` e o botão `Evoluir (150 de Ouro)`; depois de um `_process`, o desenho mostra a torre.
- Evoluir duas vezes: na segunda, a linha é `Flechas por disparo: 2 para 3`; depois, `Torre no nível máximo`, sem botão de comprar.
- Com Ouro 100: botão desligado e `Falta Ouro`; `comprar` emitido à força não constrói (a partida recusa) e o card continua.
- Ouro acabando com o card aberto: `partida.economia.ouro = 100` e um `_process` → botão desligado.
- Era: com a 2ª evolução da ficha de teste pedindo a 2ª era → botão desligado e `Exige a 2ª era`.
- Com uma tropa selecionada, toque no ponto de torre: abre o card, nenhum `mover_tropa`, a tropa continua selecionada.
- Toque numa torre já construída abre o card dela; o raio dela aparece.
- Abrir o card fecha o painel da onda; abrir o painel do castelo fecha o card; `%BotaoBandeira` fecha o card.
- Em pausa tática, `comprar` é recusado: nenhuma torre, o card continua.
- Partida encerrada: card escondido; toque no ponto não abre.
- Clique pelo viewport sobre o ponto de torre abre o card; sobre o botão do card constrói e não vaza para o mapa.
- O card aberto não cruza a barra do topo nem os sinalizadores, nas quatro alturas.

## Task 4 · Conferir com os olhos, no PC e na web

Capturas (PC em tempo real em 540 × 960 e 450 × 975; web em 540 × 960):

1. card de construir aberto sobre um ponto vazio;
2. torre construída, com o raio visível e o card de evoluir (o raio do próximo nível mais claro);
3. a onda descendo e a torre atirando: flechas no ar e inimigos morrendo perto dela;
4. duas torres evoluídas (níveis 1 e 2) lado a lado, para comparar a "mudança visual";
5. na web, com toques de verdade: tocar no ponto, construir, e uma captura com flechas no ar.

Confira: dá para ver qual torre está em que nível; as flechas são visíveis sem poluir; o raio não esconde as rotas; o card deixa o campo parcialmente visível.
