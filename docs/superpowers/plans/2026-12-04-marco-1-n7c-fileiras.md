# Marco 1 · N7c · Fileiras: tropas no mesmo ponto sem sobrepor (#95) · Plano

> História do núcleo da pilha do Marco 1 (épico #57). Decisões marcadas [C] são do construtor: o GDD §5.4 diz o que acontece ("ao lado, acima ou abaixo, em fileiras"), mas não as medidas.

**Goal:** cada unidade passa a ter um lugar no mapa. As unidades de uma tropa formam um bloco; duas tropas mandadas para o mesmo ponto não se sobrepõem: a segunda fica ao lado, a terceira do outro lado, a quarta atrás, e assim por diante (GDD §5.4). Sem combate e sem tela ainda.

**Architecture:** uma classe pura `Formacao` só com geometria (lugares das unidades no bloco, deslocamento de cada vaga, eixos da rota num ponto). O sistema `Tropas` escolhe a vaga quando a tropa recebe um ponto de defesa e responde onde está cada unidade. Nada disso muda o `Mapa`: a posição lógica da tropa continua na linha central da rota; a vaga e o bloco são um deslocamento em volta dela.

**Spec:** `docs/superpowers/specs/2026-12-04-marco-1-nucleo-design.md`, seções 4 e 8; GDD §5.3 e §5.4.

## Global Constraints

- TDD: teste visto falhando antes do código. Suíte: `bash .github/scripts/rodar-testes-do-jogo.sh`, código 0, sem `SCRIPT ERROR`.
- `jogo/nucleo/` é código puro. A geometria fica em `Formacao`; a escolha da vaga fica em `Tropas`; `Partida` só coordena.
- Coordenadas do mapa: `Vector2`, x para a direita, y na direção do castelo.
- Testes de regra usam a fase de teste da `Fabrica` (rota 0: reta de (0,-25) a (0,-5), direção (0,1); rota 1: reta de (-25,0) a (-5,0), direção (1,0); portão em (0,0), raio 5).
- Comparações de ponto flutuante com `assert_almost_eq(..., 0.001)`.
- Commits citam `#95`.

## Review Focus

- Nunca duas tropas com a mesma vaga no mesmo ponto, inclusive quando uma chega depois de outra ter saído.
- A tropa que sai de um ponto libera a vaga; as que ficam não trocam de vaga (ninguém se mexe sozinho).
- Reordenar o mesmo ponto para a mesma tropa não a faz trocar de vaga.
- Tropa de 1 unidade (sobrou uma depois do combate) e de 10 unidades: o bloco continua centrado.
- No círculo do castelo não há rota: os eixos são fixos (frente para o lado de y menor).

---

## Task 1 · `Formacao`: a geometria do bloco e das vagas

**Arquivos:**
- Criar: `jogo/nucleo/sistemas/formacao.gd`
- Teste: `jogo/testes/nucleo/sistemas/test_formacao.gd`

```gdscript
class_name Formacao extends RefCounted
## Geometria das tropas no mapa (GDD §5.4). Tudo em unidades de mapa.
## "Local" quer dizer: x = para o lado (atravessado na rota), y = para trás (na direção do castelo).
const ESPACO_ENTRE_UNIDADES := 1.0     # 1 u = 1 diâmetro de infantaria
const UNIDADES_POR_FILEIRA := 5
const VAGAS_POR_FILEIRA := 3           # no meio, de um lado, do outro
const LARGURA_DA_VAGA := 5.5           # cabe o bloco de 5 unidades mais uma folga
const PROFUNDIDADE_DA_VAGA := 2.5      # cabem as 2 fileiras de um bloco de 10 mais uma folga
const MESMO_PONTO := 2.5               # pontos de defesa mais perto que isso, a pé, são "o mesmo ponto"

## Lugar local de cada unidade de um bloco de `quantidade` unidades. A fileira da frente
## fica em y = 0 e as de trás em y = 1, 2…; cada fileira é centrada em x = 0.
static func lugares(quantidade: int) -> PackedVector2Array
## Deslocamento local da vaga: 0 no meio, 1 de um lado (x negativo), 2 do outro; 3, 4 e 5 na fileira de trás; etc.
static func deslocamento_da_vaga(vaga: int) -> Vector2
## Eixos do mapa num ponto: [para trás, para o lado]. Na rota, "para trás" é a direção da rota
## (rumo ao castelo) e "para o lado" é Vector2(-tras.y, tras.x). No castelo: (0, 1) e (-1, 0).
static func eixos(posicao: Posicao, mapa: Mapa) -> Array[Vector2]
## Um ponto local levado para o mapa: ancora + lado × local.x + tras × local.y.
static func no_mapa(ancora: Vector2, tras: Vector2, lado: Vector2, local: Vector2) -> Vector2
```

**Testes:**

- `lugares(1)` = [(0,0)]. `lugares(2)` = [(-0.5,0), (0.5,0)]. `lugares(5)` = x de -2 a 2, todos em y = 0. `lugares(6)` = os cinco da frente e mais (0,1). `lugares(7)` = cinco na frente e (-0.5,1), (0.5,1). `lugares(10)` = duas fileiras de cinco, em y = 0 e y = 1. `lugares(0)` = vazio.
- `deslocamento_da_vaga`: 0 → (0,0); 1 → (-5.5,0); 2 → (5.5,0); 3 → (0,2.5); 4 → (-5.5,2.5); 5 → (5.5,2.5); 6 → (0,5).
- `eixos` na rota 0 da fase de teste (qualquer `s`): trás = (0,1), lado = (-1,0). Na rota 1: trás = (1,0), lado = (0,1). No castelo: trás = (0,1), lado = (-1,0).
- `no_mapa(Vector2(0,-15), Vector2(0,1), Vector2(-1,0), Vector2(-0.5, 1))` = (0.5, -14).

## Task 2 · Vagas: tropas no mesmo ponto não se sobrepõem

**Arquivos:**
- Modificar: `jogo/nucleo/partida/tropa.gd`, `jogo/nucleo/sistemas/tropas.gd`, `jogo/nucleo/partida/partida.gd` (só onde a tropa recebe o ponto de defesa)
- Teste: `jogo/testes/nucleo/sistemas/test_vagas.gd`

```gdscript
# Tropa ganha:
var vaga: int                       # 0 até receber outra

# Tropas ganha:
## Dá um ponto de defesa à tropa e escolhe a vaga dela nesse ponto.
func definir_ponto(tropa: Tropa, ponto: Posicao, mapa: Mapa) -> void
func no_mesmo_ponto(a: Posicao, b: Posicao, mapa: Mapa) -> bool
```

**Regras** [C]:

- Dois pontos de defesa são **o mesmo ponto** quando são do mesmo tipo (os dois na mesma rota, ou os dois no castelo) e a distância a pé entre eles é menor que `Formacao.MESMO_PONTO`.
- Quando a tropa recebe um ponto de defesa (na compra, pela bandeira; ou em `mover_tropa`), ela fica com a **menor vaga livre** entre as tropas que têm o mesmo ponto de defesa, sem contar ela mesma. As outras tropas não mudam de vaga.
- Receber de novo o mesmo ponto (ou um ponto que ainda é "o mesmo") não troca a vaga da tropa.
- Toda mudança de ponto de defesa passa por `Tropas.definir_ponto`: a compra e o `mover_tropa` da `Partida` usam essa função.

**Testes** (tropas criadas pela `Fabrica` direto no sistema `Tropas`, com o mapa da fase de teste):

- Primeira tropa num ponto (rota 0, s = 10): vaga 0.
- Segunda no mesmo ponto: vaga 1. Terceira: 2. Quarta: 3. Sétima: 6.
- Ponto a 2 u de distância na mesma rota (s = 12) conta como o mesmo ponto: a tropa recebe a próxima vaga livre.
- Ponto a 3 u (s = 13): é outro ponto, vaga 0.
- Mesma distância em linha reta, mas em rotas diferentes (fim da rota 0 e fim da rota 1): pontos diferentes, vaga 0 nas duas.
- Uma tropa no castelo em (0,0) e outra em (1,0): mesmo ponto, vagas 0 e 1. Castelo (0,0) e rota 0 em s = 20 (a borda, a 5 u): pontos diferentes.
- Três tropas nas vagas 0, 1 e 2; a da vaga 1 é mandada para longe: as outras continuam em 0 e 2; uma tropa nova no ponto recebe a vaga 1.
- `definir_ponto` de novo com o mesmo ponto para a tropa da vaga 2: continua na vaga 2.
- Pela `Partida`: comprar três tropas com a bandeira em rota 0, s = 10 → vagas 0, 1 e 2; `mover_tropa` de uma quarta tropa para esse ponto → vaga 3.

## Task 3 · Onde está cada unidade

**Arquivos:**
- Modificar: `jogo/nucleo/sistemas/tropas.gd`
- Teste: `jogo/testes/nucleo/sistemas/test_lugares_das_unidades.gd`

```gdscript
# Tropas ganha:
## Centro da fileira da frente da tropa no mapa: o ponto da posição atual dela mais o deslocamento da vaga.
func ancora(tropa: Tropa, mapa: Mapa) -> Vector2
## Onde está cada unidade da tropa, na ordem de `tropa.unidades`.
func lugares(tropa: Tropa, mapa: Mapa) -> PackedVector2Array
```

**Regras:** os eixos são os da **posição atual** da tropa (`Formacao.eixos(tropa.posicao, mapa)`), então o bloco acompanha a rota enquanto anda. A âncora é `mapa.ponto_de(tropa.posicao)` levado pelo deslocamento da vaga; cada unidade fica na âncora levada pelo seu lugar no bloco. O bloco é recalculado pela quantidade de unidades **vivas** da tropa.

**Testes:**

- Tropa de 2 parada em rota 0, s = 10 (ponto (0,-15)), vaga 0: âncora (0,-15); unidades em (0.5,-15) e (-0.5,-15).
- A mesma tropa na vaga 1: âncora (5.5,-15); unidades em (6,-15) e (5,-15).
- Na vaga 3: âncora (0,-12.5).
- Tropa de 7, vaga 0: cinco unidades em y = -15, com x de 2 a -2, e duas em y = -14, em x = 0.5 e -0.5.
- Na rota 1, s = 10 (ponto (-15,0)), tropa de 2, vaga 0: unidades em (-15,-0.5) e (-15,0.5).
- No castelo, em (1,2), tropa de 2, vaga 0: unidades em (1.5,2) e (0.5,2).
- Andando: uma tropa a caminho, no meio da rota 0, tem os lugares em volta da posição atual, não do ponto de defesa.
- Depois de tirar uma unidade de `tropa.unidades` (ficaram 6 de 7), `lugares` devolve 6 pontos com a fileira de trás recentrada (uma unidade em x = 0).
- Duas tropas de 10 no mesmo ponto, vagas 0 e 1: nenhuma unidade de uma fica a menos de 0,4 u de uma unidade da outra.
