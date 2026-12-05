# Marco 1 · T4 · Selecionar e mover tropas com o dedo (#109) · Plano

> História de tela da pilha do Marco 1 (épico #57). Decisões marcadas [C] são do construtor.

**Goal:** tocar numa tropa a seleciona e mostra o raio dela; com a tropa selecionada, tocar no mapa mostra o caminho e a manda para lá (GDD §5.3 e §11.1). Cada tropa tem a sua área de toque, mesmo em fileiras (GDD §5.4). É a tela da segunda metade da hipótese H-04.

**Architecture:** a tela continua sem regra. O núcleo ganha uma função pequena para a tela desenhar o caminho (`Mapa.caminho`). A escolha de qual tropa foi tocada é uma classe pura da tela (`AlvoDoToque`), testada com retângulos fixos. O destaque da seleção e o caminho são desenhos próprios, no molde dos outros desenhos da tela.

**Spec:** `docs/superpowers/specs/2026-12-04-marco-1-nucleo-design.md`, seções 4, 8 e 10; GDD §5.3, §5.4 e §11.1; hipótese H-04 (#5).

## Global Constraints

- TDD para tudo que tem comportamento testável. Suíte: `bash .github/scripts/rodar-testes-do-jogo.sh`, código 0, sem `SCRIPT ERROR`.
- `jogo/telas/` não muda o estado da partida por conta própria: só o comando `mover_tropa` e leituras.
- Nos testes de tela, processamento automático desligado e `tela._process(delta)` com delta fixo. Cliques de teste que precisam provar o caminho do toque passam pelo viewport (`push_input`).
- Sem `MultiMesh`. Materiais sem luz. Textos em português, só com caracteres comuns.
- Funciona em 1080 × 1920, 2340, 2520 e 1440.
- Conferência visual no PC em tempo real e na web, como manda o `LEIA-PRIMEIRO.md`.
- Commits citam `#109`.

## Review Focus

- Duas tropas em fileira, lado a lado: o toque em cima de uma seleciona essa, não a vizinha.
- Áreas de toque sobrepostas: vale a tropa de centro mais perto do toque.
- Tropa selecionada que é eliminada: a seleção some, sem erro.
- Tocar no castelo com uma tropa selecionada manda a tropa para o castelo; não abre o painel do castelo.
- Ordem recusada (pausa) não deixa caminho desenhado nem seleção presa.
- Toque fora do chão com tropa selecionada não manda ordem.

---

## Task 1 · `Mapa.caminho`: por onde a tropa vai passar

**Arquivos:**
- Modificar: `jogo/nucleo/mapa/mapa.gd`
- Teste: `jogo/testes/nucleo/mapa/test_mapa.gd` (acrescentar)

```gdscript
# Mapa ganha:
## Os pontos do caminho a pé de `de` até `para`, na ordem, começando no ponto de `de` e
## terminando no ponto de `para`: é a linha que a tela desenha. Segue o mesmo caminho de `andar`.
func caminho(de: Posicao, para: Posicao) -> PackedVector2Array
```

Na mesma rota: o ponto de partida, os vértices da rota que ficam entre os dois `s` (na ordem do percurso) e o ponto de chegada. Entre rotas: o resto da rota de saída até o fim dela, a travessia do castelo em linha reta até o fim da outra rota, e a subida da outra rota até o `s` de chegada. Do castelo ou para o castelo: linha reta até o fim da rota e o trecho da rota. Dentro do castelo: os dois pontos. Sem pontos repetidos em sequência.

**Testes** (fase de teste: rota 0 de (0,-25) a (0,-5); rota 1 de (-25,0) a (-5,0); rota 2 de (25,-10) a (25,0) a (5,0)):

- Mesma rota reta: de rota 0, s = 3 para s = 18 → `[(0,-22), (0,-7)]`.
- Mesma rota com vértice no meio: de rota 2, s = 5 para s = 20 → `[(25,-5), (25,0), (15,0)]`; no sentido contrário, os mesmos pontos ao contrário.
- Entre rotas: de rota 0, s = 18 para rota 1, s = 15 → `[(0,-7), (0,-5), (-5,0), (-10,0)]`.
- Castelo para rota: de `no_castelo((3,0))` para rota 0, s = 10 → `[(3,0), (0,-5), (0,-15)]`.
- Dentro do castelo: `[(-2,0), (2,0)]`.
- Origem igual ao destino: um ponto só.
- O comprimento da linha devolvida é igual a `distancia_a_pe(de, para)` em todos os casos acima.

## Task 2 · Qual tropa foi tocada

**Arquivos:**
- Criar: `jogo/telas/partida/alvo_do_toque.gd`
- Modificar: `jogo/telas/partida/desenho_de_tropas.gd`
- Teste: `jogo/testes/telas/partida/test_alvo_do_toque.gd`, `test_desenho_de_tropas.gd` (acrescentar)

```gdscript
class_name AlvoDoToque extends RefCounted
## Escolhe o que foi tocado entre áreas de toque que podem se sobrepor.
## Folga somada em volta de cada área, em pixels da tela base (1080 de largura).
const FOLGA := 16.0
## `areas`: retângulos na tela; `ids`: o id de cada um, na mesma ordem.
## Devolve o id da área que contém o ponto (já com a folga); em sobreposição, a de centro
## mais perto do ponto; empate, o menor id. Sem nenhuma, devolve 0.
static func escolher(ponto: Vector2, areas: Array[Rect2], ids: Array[int]) -> int

# DesenhoDeTropas ganha:
## Área de toque de uma tropa na tela: o retângulo que envolve as caixas das unidades vivas
## dela, projetadas pela câmera (base e topo de cada caixa). Sem folga: quem soma é o AlvoDoToque.
func area_na_tela(tropa: Tropa, camera: Camera3D) -> Rect2
```

**Testes de `AlvoDoToque`:** ponto dentro de uma área só → o id dela; ponto na folga (até 16 px fora) → o id; a 17 px → 0; duas áreas lado a lado com 10 px de vão, ponto no vão mais perto de uma → essa; ponto dentro das duas (sobrepostas) → a de centro mais perto; empate exato → menor id; lista vazia → 0.

**Testes de `area_na_tela`** (num `SubViewport` com a vista enquadrada): a área de uma tropa de 2 contém a projeção do centro de cada unidade; a de uma tropa de 10 é maior que a de uma de 2; duas tropas nas vagas 0 e 1 do mesmo ponto têm áreas que não se cruzam (sem a folga).

## Task 3 · Selecionar, mostrar o raio e mandar

**Arquivos:**
- Criar: `jogo/telas/partida/desenho_da_selecao.gd`
- Modificar: `jogo/telas/partida/tela_partida.gd`
- Teste: `jogo/testes/telas/partida/test_selecao_de_tropa.gd`

```gdscript
class_name DesenhoDaSelecao extends Node3D
## O raio da tropa selecionada e o caminho da última ordem.
func mostrar_raio(centro_no_mapa: Vector2, raio: float) -> void
func esconder_raio() -> void
func mostrar_caminho(pontos: PackedVector2Array) -> void
func esconder_caminho() -> void
func raio_visivel() -> bool
func caminho_visivel() -> bool
func pontos_do_caminho() -> PackedVector2Array

# TelaPartida ganha:
var tropa_selecionada: int      # id da tropa, ou 0
```

**Regras da tela** (modo normal; o modo bandeira não muda):

1. **Toque numa tropa** (`AlvoDoToque.escolher` sobre as áreas de todas as tropas em campo): seleciona essa tropa. Tocar na tropa que já está selecionada tira a seleção.
2. **Com uma tropa selecionada, toque no chão que não caiu em tropa nenhuma:** chama `partida.mover_tropa(id, vista.no_mapa(toque))`. Se aceito, o caminho aparece (`mapa.caminho(posição da tropa, novo ponto de defesa)`) e a seleção **sai** [C]: uma ordem por seleção, para um toque seguinte no castelo não mandar a tropa de novo sem querer. Se recusado, nada muda e a seleção continua.
3. **Sem tropa selecionada, toque no chão:** o que a tela já fazia (nesta altura, abrir o painel do castelo quando o toque é no castelo; se o painel ainda não existir na branch, nada).
4. A ordem de prioridade é essa: tropa tocada; depois ordem para a selecionada; depois o resto.

**O que aparece:**

- **Raio** (GDD §11.1: ao selecionar a tropa, o jogo mostra o raio dela): um disco translúcido no chão, centrado no **ponto de defesa** da tropa, com o maior `ficha.raio` entre as unidades vivas dela. Cor `Color(1, 1, 1, 0.22)`. Acompanha a tropa enquanto selecionada.
- **Texto da seleção** (`%TextoDaSelecao`, na barra do topo, na linha da onda, à direita, ou numa linha própria logo abaixo): `Tropa 3 · 2 Infantaria, 1 Arqueiro` (contagem por nome das unidades vivas, na ordem infantaria, arqueiro, cavalaria). Sem seleção, vazio.
- **Destaque:** o número da tropa selecionada fica amarelo (`Color(1, 0.9, 0.2)`); os outros, brancos. `DesenhoDeTropas` ganha `destacar(id_da_tropa: int)`.
- **Caminho:** uma faixa fina no chão (caixas de 0,4 u de largura entre os pontos, um pouco acima das rotas), cor `Color(1, 0.9, 0.2, 0.8)`. Some quando a tropa chega ao ponto (evento `TROPA_CHEGOU` dela, ou posição igual ao ponto de defesa) ou quando outra ordem é dada.
- Tropa selecionada eliminada (não está mais em `partida.tropas.em_campo`): a seleção, o raio e o texto somem no quadro seguinte.
- Partida encerrada: seleção e caminho somem.

**Testes** (fase de teste com ondas; tropas compradas pela partida com a bandeira em rota 0, s = 10, e postas paradas no ponto; `set_process(false)`):

- Sem seleção ao entrar: `tropa_selecionada == 0`, raio escondido, texto vazio.
- `tocar_no_mapa` no centro da área da tropa 1 → `tropa_selecionada == 1`; depois de um `_process`: raio visível, texto `Tropa 1 · 2 Infantaria`, número da tropa 1 amarelo.
- Tocar de novo na tropa 1 → sem seleção.
- Duas tropas no mesmo ponto (vagas 0 e 1): o toque no centro da área da segunda seleciona a 2, não a 1.
- Com a tropa 1 selecionada, toque no chão em rota 1, s = 10: último comando `mover_tropa` com `tropa == 1`; `tropa_selecionada == 0`; caminho visível, começando perto da posição da tropa e terminando em (-15, 0).
- A tropa chega (avance a partida à mão até `TROPA_CHEGOU` e dê um `_process`): o caminho some.
- Com a tropa 1 selecionada, tocar na tropa 2 → seleciona a 2 e não manda ordem.
- Com a tropa selecionada, toque no castelo (portão) → `mover_tropa` para o castelo; o painel do castelo não abre.
- Em pausa tática, com a tropa selecionada, toque no chão → nenhum comando novo aceito, sem caminho, seleção mantida.
- Toque fora do chão com tropa selecionada → nada.
- Tropa selecionada eliminada (tire-a de `em_campo` à mão e dê um `_process`) → sem seleção, sem raio, texto vazio, sem erro.
- Clique pelo viewport (`push_input`) no centro da área de uma tropa seleciona; sobre um botão da barra de ações com uma tropa selecionada não manda ordem.
- O raio desenhado tem o raio da ficha (3 para infantaria; 7 se a tropa tem arqueiro) e o centro no ponto de defesa, não na posição da vaga.

## Task 4 · Conferir com os olhos, no PC e na web

Capturas (PC em tempo real em 540 × 960 e 450 × 975; web em 540 × 960):

1. três tropas no mesmo ponto do meio da rota do centro (em fileira), uma delas selecionada: o raio, o número amarelo e o texto da seleção;
2. logo depois de mandar a tropa selecionada para outra rota: o caminho desenhado, descendo a rota, cruzando o castelo e subindo a outra;
3. a tropa no meio do caminho, com o caminho ainda desenhado;
4. na web, com toques de verdade: tocar numa tropa (captura com a seleção) e tocar na rota (captura com o caminho). Tire antes uma captura para achar a posição da tropa na tela.

Confira: o raio é visível sem esconder as unidades; o caminho se distingue da rota destacada da próxima onda; o texto da seleção cabe na barra do topo; dá para acertar a tropa do meio de três em fileira.

Para a hipótese H-04, anote no relatório o tamanho em pixels (na base de 1080) da área de toque de uma tropa de 2 e de uma de 10, já com a folga.
