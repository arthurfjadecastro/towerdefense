# Marco 1 · N7a · Montar e comprar tropas, Repetir e presets (#91) · Plano

> História do núcleo da pilha do Marco 1 (épico #57). Decisões marcadas [C] são do construtor; números marcados [P] são proposta aguardando o John (pedido dos presets).

**Goal:** o jogador monta uma tropa de 2 a 10 unidades, paga em Comida e a tropa nasce no portão; pode repetir a última tropa e comprar por preset (GDD §5.1). Ainda sem movimento, bandeira e combate (histórias N7b, N7c e N8) e sem tela (T3).

**Architecture:** três peças puras. `Composicao` é a tropa que está sendo montada (a regra do que cabe e do que pode ser confirmado). `Tropas` é o sistema que guarda as tropas em campo, a última composição e os presets. `Partida` só valida o momento (pausa, fim), cobra na `Economia`, repassa para `Tropas`, registra o comando e emite o evento.

**Spec:** `docs/superpowers/specs/2026-12-04-marco-1-nucleo-design.md`, seções 1, 5 e 8; GDD §4.1, §5 e §5.1; D6.

## Global Constraints

- TDD: teste visto falhando antes do código. Suíte: `bash .github/scripts/rodar-testes-do-jogo.sh`, código 0, sem `SCRIPT ERROR`.
- `jogo/nucleo/` é código puro. Cada sistema novo é classe própria em `nucleo/sistemas/`; `Partida` só coordena.
- Nenhum número de balanceamento no código: custos vêm das fichas das unidades; os presets vêm da ficha da fase. O tamanho da tropa (2 a 10) é regra do GDD §5 e fica como constante nomeada em `Composicao`.
- Testes de regra criam fichas pela `Fabrica`; só `jogo/testes/dados/` lê os `.tres`.
- Comida é inteira; o saldo nunca fica negativo.
- Commits citam `#91`.

## Review Focus

- Compra recusada não muda nada: nem saldo, nem tropas, nem última composição, nem registro, nem comandos.
- A lista de unidades entregue no comando não fica presa à tropa nem à "última composição": mudar a lista depois da compra não muda o que foi comprado.
- Repetir sem nunca ter comprado, e preset de índice inexistente, são recusados sem erro.
- Tropa mista (GDD §5: é permitida) custa a soma das unidades.
- Comprar antes da primeira onda funciona (D6: todo comando vale em tempo de partida); em pausa não.

---

## Task 1 · `Composicao`: a tropa que está sendo montada

**Arquivos:**
- Criar: `jogo/nucleo/sistemas/composicao.gd`
- Modificar: `jogo/testes/apoio/fabrica.gd`
- Teste: `jogo/testes/nucleo/sistemas/test_composicao.gd`

```gdscript
class_name Composicao extends RefCounted
## A tropa que o jogador está montando (GDD §5.1). O saldo não muda durante a montagem:
## a tela mostra o custo acumulado, abatido só ao confirmar.
const MINIMO_DE_UNIDADES := 2     # GDD §5: tropas de 2 a 10 unidades
const MAXIMO_DE_UNIDADES := 10
var unidades: Array[FichaUnidade]            # na ordem em que foram escolhidas
func adicionar(ficha: FichaUnidade) -> bool  # falso se está cheia, se a ficha é nula ou não é do jogador
func remover_ultima() -> void
func limpar() -> void
func quantidade() -> int
func custo() -> int                          # soma de custo_comida
func pode_confirmar() -> bool                # entre o mínimo e o máximo
## A carta fica vermelha quando isto é falso: a tropa está cheia, ou o saldo não cobre
## o acumulado mais esta unidade (GDD §5.1).
func cabe(ficha: FichaUnidade, saldo_de_comida: int) -> bool
## Vale a mesma regra para uma lista pronta (Repetir e presets usam).
static func e_valida(unidades_: Array[FichaUnidade]) -> bool
static func custo_de(unidades_: Array[FichaUnidade]) -> int
```

`Fabrica` ganha `static func tropa_de(linha: FichaUnidade.Linha, custo: int) -> FichaUnidade`: ficha do lado `JOGADOR`, com `id` e `nome` pela linha (`&"infantaria_de_teste"` e `"Infantaria de teste"`, e o mesmo para arqueiro e cavalaria), `vida = 100`, `ataque = 10`, `defesa = 0`, `intervalo = 1`, `raio = 3`, `velocidade = 1`, `bloqueio = 1` (0 para arqueiro), `a_distancia` verdadeiro só para arqueiro, e o `custo_comida` pedido. Atalhos: `infantaria()` custa 70, `arqueiro()` custa 50, `cavalaria()` custa 110.

**Testes:**

- Vazia: quantidade 0, custo 0, `pode_confirmar()` falso.
- `adicionar` de infantaria e arqueiro: quantidade 2, custo 120, `pode_confirmar()` verdadeiro, ordem preservada.
- Com 1 unidade, `pode_confirmar()` é falso.
- Com 10, `pode_confirmar()` é verdadeiro e `adicionar` devolve falso (continua com 10).
- `adicionar(null)` e `adicionar(Fabrica.inimigo())` devolvem falso e não mudam nada.
- `remover_ultima()` tira a última; em composição vazia não dá erro. `limpar()` zera.
- `cabe`: com infantaria (70) já na composição e saldo 139, não cabe outra infantaria; com saldo 140, cabe; com 10 unidades e saldo enorme, não cabe; `cabe(null, 1000)` é falso.
- `e_valida`: lista com 2 e com 10 fichas do jogador → verdadeiro; com 1, com 11, vazia, com um nulo no meio ou com um inimigo → falso.
- `custo_de`: 3 infantarias e 2 arqueiros → 310; lista vazia → 0.

## Task 2 · Tropas em campo e os comandos de compra

**Arquivos:**
- Criar: `jogo/nucleo/partida/unidade.gd`, `jogo/nucleo/partida/tropa.gd`, `jogo/nucleo/sistemas/tropas.gd`
- Modificar: `jogo/nucleo/partida/partida.gd`, `evento.gd`, `recusa.gd`, `jogo/nucleo/sistemas/registro.gd`
- Teste: `jogo/testes/nucleo/sistemas/test_tropas.gd`, `jogo/testes/nucleo/partida/test_partida_tropas.gd`, `test_registro.gd` (acrescentar)

```gdscript
class_name Unidade extends RefCounted     # um combatente do jogador
var id: int                 # crescente a partir de 1, na ordem de criação, entre todas as tropas
var ficha: FichaUnidade
var vida: float             # começa em ficha.vida
var tropa: int              # id da tropa

class_name Tropa extends RefCounted
var id: int                 # crescente a partir de 1
var unidades: Array[Unidade]
var posicao: Posicao        # nesta história, sempre o portão
func fichas() -> Array[FichaUnidade]   # a composição, na ordem
func custo() -> int

class_name Tropas extends RefCounted
var em_campo: Array[Tropa]                  # na ordem de criação
var ultima_composicao: Array[FichaUnidade]  # vazia até a primeira compra
func criar(unidades: Array[FichaUnidade], posicao: Posicao) -> Tropa   # cria a tropa e as unidades, guarda cópia como última composição
func tem_ultima() -> bool
func por_id(id: int) -> Tropa               # nulo se não existe

# Partida ganha:
var tropas: Tropas
func comprar_tropa(unidades: Array[FichaUnidade]) -> StringName   # devolve uma Recusa
func repetir_ultima_tropa() -> StringName

# Evento.Tipo ganha: TROPA_CRIADA (valor = id da tropa; inimigo = 0; rota = -1)
# Recusa ganha: TROPA_INVALIDA := &"tropa_invalida", SEM_COMIDA := &"sem_comida", SEM_TROPA_ANTERIOR := &"sem_tropa_anterior"

# Registro ganha:
var tropas_compradas: int
var compras_por_montagem: int
var compras_por_repetir: int
var compras_por_preset: int                 # preenchido na Task 3
var unidades_compradas_por_linha: Array[int]  # três contadores: infantaria, arqueiro, cavalaria (ordem do enum FichaUnidade.Linha)
var comida_gasta_em_tropas: int
```

**Regras:**

- **`comprar_tropa(unidades)`** — recusas, nesta ordem: `PARTIDA_ENCERRADA`; `PAUSA` (`relogio.aceita_comandos()` falso); `TROPA_INVALIDA` (`Composicao.e_valida` falso); `SEM_COMIDA` (o saldo não cobre `Composicao.custo_de`). Aceito: paga a Comida, cria a tropa no portão (`Posicao.no_castelo(mapa.portao)`), emite `TROPA_CRIADA`, soma no registro (`compras_por_montagem`) e registra o comando `comprar_tropa` com `dados = { "unidades": "<ids separados por vírgula>", "origem": &"montagem" }` (por exemplo `"infantaria_de_teste,arqueiro_de_teste"`).
- **`repetir_ultima_tropa()`** — recusas, nesta ordem: `PARTIDA_ENCERRADA`; `PAUSA`; `SEM_TROPA_ANTERIOR`; `SEM_COMIDA`. Aceito: igual à compra, com a última composição, contando em `compras_por_repetir` e com `origem = &"repetir"` no comando.
- A compra é instantânea (GDD §5.1). Funciona antes da primeira onda e entre ondas (D6).
- Sem teto de tropas em campo (GDD §5.1): a Comida é o limite.
- A tropa e a "última composição" guardam **cópias** da lista recebida.
- `Registro.como_texto()` ganha, depois das linhas da economia, as linhas:

```
tropas compradas: 3
compras por montagem: 1
compras por repetir: 1
compras por preset: 1
unidades compradas por linha: 4, 2, 0
comida gasta em tropas: 620
```

**Testes de `Tropas`:** `criar` com 2 infantarias e 1 arqueiro dá uma tropa de id 1 com 3 unidades de ids 1, 2 e 3, cada uma com a vida da ficha e `tropa == 1`; a segunda tropa tem id 2 e as unidades continuam a numeração (4, 5…); `em_campo` na ordem; `por_id(2)` devolve a segunda e `por_id(9)` devolve nulo; `tem_ultima()` falso antes e verdadeiro depois; mudar a lista original depois de `criar` não muda `tropa.fichas()` nem `ultima_composicao`; `tropa.custo()` soma os custos.

**Testes de `Partida`** (fase de teste da `Fabrica`, saldo 1000 de Comida):

- Comprar 2 infantarias (140): `Recusa.NENHUMA`; Comida 860; `tropas.em_campo` tem 1 tropa, no portão (`mapa.ponto_de(tropa.posicao)` = portão); evento `TROPA_CRIADA` com `valor` 1; comando `comprar_tropa` com as unidades e `origem == &"montagem"`; registro com `tropas_compradas` 1, `compras_por_montagem` 1, `unidades_compradas_por_linha` `[2, 0, 0]` e `comida_gasta_em_tropas` 140.
- Tropa mista de 1 infantaria, 1 arqueiro e 1 cavalaria custa 230.
- Com 1 unidade, com 11, com lista vazia e com um inimigo na lista: `TROPA_INVALIDA`, e nada muda (saldo, tropas, registro, comandos, eventos).
- Sem Comida: com `economia.comida = 139`, comprar 2 infantarias → `SEM_COMIDA`, nada muda; com 140 → aceito e sobra 0.
- Em pausa tática → `PAUSA`; com a partida encerrada (depois de `desistir()`) → `PARTIDA_ENCERRADA`.
- Antes da primeira onda (fase com ondas, sem chamar) a compra é aceita.
- `repetir_ultima_tropa()` sem compra anterior → `SEM_TROPA_ANTERIOR`. Depois de comprar 2 infantarias e 1 arqueiro (190): repetir cria a tropa 2 com a mesma composição, Comida 620, `compras_por_repetir` 1, e o comando tem `origem == &"repetir"`.
- Repetir sem saldo → `SEM_COMIDA`, nada muda.
- Dez compras seguidas de 2 arqueiros (100 cada) esvaziam o saldo; a décima primeira dá `SEM_COMIDA`.
- `como_texto()` com as seis linhas novas, no formato acima.

## Task 3 · Presets

**Arquivos:**
- Criar: `jogo/nucleo/fichas/ficha_preset.gd`
- Modificar: `jogo/nucleo/fichas/ficha_fase.gd`, `jogo/nucleo/sistemas/tropas.gd`, `jogo/nucleo/partida/partida.gd`, `recusa.gd`, `jogo/dados/fases/praia_de_troia.tres`, `jogo/testes/apoio/fabrica.gd`
- Teste: `jogo/testes/nucleo/partida/test_partida_tropas.gd` (acrescentar), `jogo/testes/dados/test_fase_praia.gd` (acrescentar)

```gdscript
class_name FichaPreset extends Resource
@export var nome: String
@export var unidades: Array[FichaUnidade]

# FichaFase ganha:
@export var presets: Array[FichaPreset]     # os presets com que a partida começa

# Tropas ganha:
var presets: Array                          # cada item é um Array[FichaUnidade]; começa como cópia dos presets da fase
func nome_do_preset(indice: int) -> String

# Partida ganha:
func comprar_preset(indice: int) -> StringName
func salvar_preset(indice: int, unidades: Array[FichaUnidade]) -> StringName

# Recusa ganha: PRESET_INVALIDO := &"preset_invalido"
```

**Regras** (GDD §5.1: o jogador salva composições para pouco, médio e muito recurso):

- A partida começa com os presets da ficha da fase. `salvar_preset` troca a composição de um preset durante a partida (não há gravação entre partidas no Marco 1).
- **`comprar_preset(indice)`** — recusas, nesta ordem: `PARTIDA_ENCERRADA`; `PAUSA`; `PRESET_INVALIDO` (índice fora da lista, ou preset com composição inválida); `SEM_COMIDA`. Aceito: igual à compra, contando em `compras_por_preset`, com `origem = &"preset"` e `"preset": indice` no comando. Passa a ser a "última composição".
- **`salvar_preset(indice, unidades)`** — recusas: `PARTIDA_ENCERRADA`; `PRESET_INVALIDO` (índice fora da lista); `TROPA_INVALIDA`. Não vale em pausa (D6); corrigido na história N8b. Aceito: guarda cópia e registra o comando `salvar_preset` com `"preset"` e `"unidades"`, porque muda o que as compras seguintes fazem.

**Presets da praia** [P]: três, nesta ordem:

| Nome | Composição | Custo |
|---|---|---|
| Pouco recurso | 2 infantarias | 140 |
| Médio recurso | 3 infantarias e 2 arqueiros | 310 |
| Muito recurso | 4 infantarias, 3 arqueiros e 2 cavalarias | 650 |

A `Fabrica.fase_de_teste()` passa a ter dois presets: "Pequeno" (2 infantarias de teste) e "Grande" (3 infantarias e 2 arqueiros de teste).

**Testes:**

- `comprar_preset(0)` na fase de teste: cria tropa de 2 infantarias, Comida 860, `compras_por_preset` 1, comando com `origem == &"preset"` e `preset == 0`; depois `repetir_ultima_tropa()` repete essa composição.
- `comprar_preset(1)` custa 310.
- `comprar_preset(2)` e `comprar_preset(-1)` → `PRESET_INVALIDO`, nada muda. Sem saldo → `SEM_COMIDA`. Em pausa → `PAUSA`.
- `salvar_preset(0, [cavalaria, cavalaria])` → aceito; `comprar_preset(0)` passa a custar 220; o preset da ficha da fase não foi alterado (`fase.presets[0].unidades` continua com 2 infantarias).
- `salvar_preset(5, …)` → `PRESET_INVALIDO`; com 1 unidade → `TROPA_INVALIDA`; em pausa tática → `PAUSA` (corrigido na N8b).
- `tropas.nome_do_preset(0)` devolve o nome da ficha; índice inválido devolve texto vazio.
- Dados: a praia tem 3 presets com os nomes e custos da tabela, todos válidos e pagáveis com o saldo inicial.
