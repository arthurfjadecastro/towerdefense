# Marco 1 · N4 · Partida: inimigos nas rotas, vidas, vitória e derrota (#73) · Plano

> Quarta história da pilha do Marco 1 (épico #57). Decisões marcadas [C] são do construtor.

**Goal:** a partida em si, sem tela e ainda sem ondas: inimigos percorrem as rotas em passos fixos, tiram vidas do castelo ao chegar ao fim, a fase termina em vitória ou derrota com estrelas, e nascem o registro da partida e a partida roteirizada.

**Architecture:** `Partida` é a raiz do estado e o único lugar que muda o estado; avança um passo fixo por vez e guarda o `Relogio`, o `Mapa`, as vidas, os inimigos vivos, os eventos e o `Registro`. Os inimigos entram por `criar_inimigo` (a história N5 vai chamar isso a partir das ondas).

**Spec:** `docs/superpowers/specs/2026-12-04-marco-1-nucleo-design.md`, seções 4, 5, 6, 11 e 12; GDD §3.4, §10 e §12.

## Global Constraints

- TDD: teste visto falhando antes do código. Suíte: `bash .github/scripts/rodar-testes-do-jogo.sh`, código 0, sem `SCRIPT ERROR`.
- `jogo/nucleo/` é código puro, sem nós nem cenas, sem relógio de parede e sem sorteio.
- Nenhum número de balanceamento no código: vidas, limites das estrelas e vidas que o inimigo tira vêm das fichas.
- Testes de regra criam fichas e fase pela `Fabrica` (`jogo/testes/apoio/fabrica.gd`), nunca pelos `.tres`.
- Listas percorridas na ordem de criação (id crescente).
- Commits citam `#73`.

## Review Focus

- O inimigo chega exatamente no passo previsto (velocidade 1, rota de 20 u: passo 400), mesmo com o erro de soma do ponto flutuante: use folga de 0,000001 na comparação com o comprimento.
- Vidas nunca ficam negativas.
- Depois do fim da fase, `avancar_passo` não muda mais nada (nem o passo do relógio).
- Dois inimigos chegando no mesmo passo: as vidas caem na ordem de criação e, se a primeira chegada zera as vidas, é derrota mesmo que a entrada esteja encerrada.
- `criar_inimigo` com rota que não existe: devolve nulo e não muda nada.

---

## Task 1 · Campos novos nas fichas

**Arquivos:**
- Modificar: `jogo/nucleo/fichas/ficha_unidade.gd`, `jogo/nucleo/fichas/ficha_fase.gd`
- Modificar: os 9 arquivos de `jogo/dados/inimigos/*.tres` e `jogo/dados/fases/praia_de_troia.tres`
- Modificar: `jogo/testes/apoio/fabrica.gd`
- Teste: `jogo/testes/dados/test_catalogo.gd` e `jogo/testes/dados/test_fase_praia.gd` (acrescentar casos)

**Campos:**

- `FichaUnidade.vidas_que_tira: int` — quantas vidas o inimigo tira do castelo (GDD §3.4: comum 1). Nos 9 inimigos fracos: `1`. Nas tropas do jogador fica 0.
- `FichaFase.vidas: int` — vidas do castelo. Praia: `20`.
- `FichaFase.estrelas_3_a_partir_de: int` e `FichaFase.estrelas_2_a_partir_de: int` — menor número de vidas que ainda vale 3 e 2 estrelas. Praia: `17` e `10` (GDD §3.4: de 20 a 17, três; de 16 a 10, duas; de 9 a 1, uma).

**`Fabrica`** (acrescentar):

- `fase_de_teste()` passa a ter `vidas = 20`, `estrelas_3_a_partir_de = 17`, `estrelas_2_a_partir_de = 10`.
- `static func inimigo(velocidade: float = 1.0, vidas_que_tira: int = 1) -> FichaUnidade`: `id = &"inimigo_de_teste"`, `nome = "Inimigo de teste"`, `lado = INIMIGO`, `linha = INFANTARIA`, `nivel = 1`, `vida = 100`, `ataque = 10`, `defesa = 0`, `intervalo = 1`, `raio = 3`, `bloqueio = 1`, e a velocidade e as vidas pedidas.

**Testes de dados:** todo inimigo do catálogo tem `vidas_que_tira == 1`; a praia tem 20 vidas e limites de estrelas 17 e 10.

## Task 2 · `Partida`

**Arquivos:**
- Criar: `jogo/nucleo/partida/partida.gd`, `jogo/nucleo/partida/inimigo.gd`, `jogo/nucleo/partida/evento.gd`, `jogo/nucleo/partida/recusa.gd`, `jogo/nucleo/sistemas/registro.gd`
- Teste: `jogo/testes/nucleo/partida/test_partida.gd`, `jogo/testes/nucleo/sistemas/test_registro.gd`

**Interfaces:**

```gdscript
class_name Inimigo extends RefCounted
var id: int                 # crescente a partir de 1, na ordem de criação
var ficha: FichaUnidade
var rota: int
var s: float                # distância percorrida na rota
var vida: float             # começa em ficha.vida
var onda: int               # 0 = fora de onda

class_name Evento extends RefCounted
enum Tipo { INIMIGO_ENTROU, INIMIGO_CHEGOU, FIM_DE_FASE }
var tipo: Tipo
var passo: int              # passo da partida em que aconteceu
var inimigo: int            # id do inimigo, ou 0
var rota: int               # índice da rota, ou -1
var valor: int              # INIMIGO_CHEGOU: vidas tiradas; FIM_DE_FASE: estado final (Partida.Estado)

class_name Recusa extends RefCounted
## Motivo de um comando não ser aceito. NENHUMA quer dizer aceito.
const NENHUMA := &""
const PARTIDA_ENCERRADA := &"partida_encerrada"
const PAUSA := &"pausa"

class_name Registro extends RefCounted
var inimigos_criados: int
var chegadas_por_rota: Array[int]            # um contador por rota
var vidas_perdidas_por_rota: Array[int]      # um contador por rota
var vidas_perdidas_por_onda: Array[int]      # índice = número da onda (0 = fora de onda); cresce conforme a necessidade
var passos: int                              # duração da partida em passos
var resultado: int                           # Partida.Estado
var vidas_no_fim: int
var estrelas: int
func _init(numero_de_rotas: int) -> void
func como_texto() -> String

class_name Partida extends RefCounted
enum Estado { EM_CURSO, VITORIA, DERROTA }
var fase: FichaFase
var mapa: Mapa
var relogio: Relogio
var registro: Registro
var estado: Estado
var vidas: int
var inimigos: Array[Inimigo]                 # só os vivos, na ordem de criação
var entrada_encerrada: bool                  # quem alimenta a partida avisa que não entra mais inimigo
var comandos: Array[Dictionary]              # comandos aceitos: { "passo": int, "nome": StringName, "dados": Dictionary }
func _init(ficha_da_fase: FichaFase) -> void
func avancar(delta_real: float) -> int       # pergunta ao relógio e roda os passos; devolve quantos rodou
func avancar_passo() -> void
func criar_inimigo(ficha: FichaUnidade, rota: int, onda: int = 0) -> Inimigo
func recolher_eventos() -> Array[Evento]     # devolve os eventos acumulados e esvazia a lista
func estrelas() -> int
func desistir() -> StringName                # devolve uma Recusa
```

**Regras:**

- **Movimento:** a cada passo, `s += ficha.velocidade × fase.velocidade_base × Relogio.DURACAO_DO_PASSO`.
- **Chegada:** quando `s ≥ comprimento da rota − 0,000001`, o inimigo sai da lista, o castelo perde `ficha.vidas_que_tira` vidas (nunca abaixo de zero) e sai um evento `INIMIGO_CHEGOU` com o id, a rota e as vidas realmente tiradas.
- **Ordem do passo (o que existe nesta história):** movimento, depois castelo (chegadas, na ordem de criação), depois fim de fase, depois `relogio.contar_passo()`.
- **Derrota:** vidas em zero. É conferida antes da vitória.
- **Vitória:** `entrada_encerrada` verdadeiro, nenhum inimigo vivo e vidas acima de zero. Vale tanto se o último inimigo morreu quanto se chegou ao castelo com vidas sobrando [C].
- **Fim de fase:** muda `estado`, emite `FIM_DE_FASE` uma única vez e preenche `registro.resultado`, `registro.vidas_no_fim`, `registro.estrelas` e `registro.passos`. `registro.passos` é o total de passos rodados, contando o passo em que a fase terminou (ou seja, `relogio.passo` depois de `contar_passo`); na desistência é o `relogio.passo` do momento, porque nenhum passo rodou. Depois disso `avancar_passo` não faz nada e `avancar` devolve 0.
- **Numeração:** o relógio conta de 0. Durante a primeira chamada de `avancar_passo` o passo é 0; o evento guarda o passo que estava rodando. Um inimigo de velocidade 1 criado antes do passo 0 numa rota de 20 u chega durante o passo 399 (a 400ª chamada).
- **Estrelas** (GDD §3.4): só na vitória. Vidas ≥ `estrelas_3_a_partir_de` → 3; ≥ `estrelas_2_a_partir_de` → 2; senão 1. Em curso ou derrota → 0.
- **`desistir`:** em curso, termina em derrota (mesmo caminho do fim de fase) e entra em `comandos` com o passo atual e `nome = &"desistir"`. Funciona também em pausa, porque sai do menu de pausa [C]. Com a partida encerrada devolve `Recusa.PARTIDA_ENCERRADA` e não registra nada.
- **`criar_inimigo`:** rota fora de `0 .. rotas − 1` devolve nulo e não muda nada; partida encerrada também devolve nulo. Senão cria com `s = 0`, `vida = ficha.vida`, id seguinte, soma em `registro.inimigos_criados` e emite `INIMIGO_ENTROU`.
- **Eventos** se acumulam entre passos até alguém chamar `recolher_eventos` (a tela pode rodar vários passos num quadro).
- **Registro:** as chegadas e as vidas perdidas contam por rota e por onda do inimigo.

**`Registro.como_texto()`** devolve exatamente estas linhas, nesta ordem, uma por linha (listas com os números separados por vírgula e espaço):

```
resultado: vitória
estrelas: 3
vidas no fim: 19
duração em passos: 1234
inimigos criados: 3
chegadas por rota: 1, 0, 0
vidas perdidas por rota: 1, 0, 0
vidas perdidas por onda: 1
```

`resultado` é `em curso`, `vitória` ou `derrota`. `vidas perdidas por onda` lista do índice 0 até a maior onda vista (lista vazia vira linha sem números depois dos dois-pontos).

**Testes de `Partida`** (fase de teste da `Fabrica`: rota 0 com 20 u, `velocidade_base` 1; inimigo da `Fabrica` salvo indicação):

- Partida nova: 20 vidas, `EM_CURSO`, sem inimigos, `relogio.passo` 0, `entrada_encerrada` falso, sem eventos.
- `criar_inimigo(ficha, 0)`: `s` 0, `vida` 100, `id` 1; o segundo tem `id` 2; sai um `INIMIGO_ENTROU` com o id e a rota; `registro.inimigos_criados` conta.
- `criar_inimigo(ficha, 3)` e `criar_inimigo(ficha, -1)`: nulo, nenhum inimigo, nenhum evento.
- Um passo: velocidade 1 → `s` 0,05; velocidade 1,5 → 0,075; com `fase.velocidade_base = 2` e velocidade 1 → 0,1.
- Chegada: depois de 399 passos o inimigo ainda está na rota e as vidas são 20; no passo 400 ele some, as vidas são 19 e sai `INIMIGO_CHEGOU` com `inimigo` 1, `rota` 0, `valor` 1 e `passo` 399 (o passo que estava rodando; o relógio conta de 0).
- Inimigo com `vidas_que_tira = 2` tira 2.
- Vidas não ficam negativas: com `partida.vidas = 1` e um inimigo que tira 2, ficam 0 e o evento tem `valor` 1.
- Derrota: com `partida.vidas = 1`, a chegada dá `DERROTA`, um `FIM_DE_FASE` com `valor = Partida.Estado.DERROTA`, `estrelas()` 0.
- Depois do fim: mais 100 chamadas a `avancar_passo` não mudam `relogio.passo`, nem a posição de um segundo inimigo que ainda estava na rota, nem geram eventos; `avancar(1.0)` devolve 0; `criar_inimigo` devolve nulo.
- Sem `entrada_encerrada`, mapa vazio não é vitória (10 passos, continua `EM_CURSO`).
- Com `entrada_encerrada` e um inimigo vivo, continua `EM_CURSO`; quando ele chega com vidas sobrando, `VITORIA` no mesmo passo.
- Com `entrada_encerrada` e nenhum inimigo, um passo dá `VITORIA`.
- Duas chegadas no mesmo passo com `partida.vidas = 1` e `entrada_encerrada`: `DERROTA`, vidas 0.
- Estrelas na vitória: vidas 20 → 3; 17 → 3; 16 → 2; 10 → 2; 9 → 1; 1 → 1.
- `desistir()` em curso: devolve `Recusa.NENHUMA`, `DERROTA`, `comandos` tem uma entrada com `nome == &"desistir"` e o passo atual. De novo: `Recusa.PARTIDA_ENCERRADA`, `comandos` continua com uma entrada.
- `desistir()` em pausa tática (`partida.relogio.pausar_tatica()`): aceito.
- `avancar`: 60 chamadas de `1.0 / 60.0` rodam 20 passos (`relogio.passo` 20); em pausa, 0 passos.
- `recolher_eventos` devolve o que acumulou em vários passos e a segunda chamada devolve vazio.
- Dois inimigos na mesma rota, criados com 10 passos de diferença: chegam com 10 passos de diferença, e os eventos saem na ordem de criação.
- Registro depois de uma chegada na rota 0 de um inimigo da onda 2: `chegadas_por_rota == [1, 0, 0]`, `vidas_perdidas_por_rota == [1, 0, 0]`, `vidas_perdidas_por_onda == [0, 0, 1]`.

**Testes de `Registro`:** `como_texto()` de um registro novo de 3 rotas (resultado `em curso`, zeros, última linha `vidas perdidas por onda:`) e de um preenchido à mão, comparando o texto inteiro com o formato acima.

## Task 3 · Partida roteirizada

**Arquivos:**
- Criar: `jogo/testes/apoio/roteiro.gd` (sem `class_name`)
- Teste: `jogo/testes/nucleo/partida/test_partida_roteirizada.gd`

`roteiro.gd`: `static func rodar(partida: Partida, passos: int, acoes: Array[Dictionary]) -> void`. Cada ação é `{ "passo": int, "fazer": Callable }`; a `Callable` recebe a partida. Antes de rodar cada passo `n`, chama as ações marcadas para `n`, na ordem da lista; depois chama `partida.avancar_passo()`. Para quando rodar `passos` passos ou quando a partida terminar.

**Testes:**

- Roteiro de referência na fase de teste: passo 0 cria um inimigo (velocidade 1) na rota 0; passo 40 cria um na rota 1; passo 100 cria um de velocidade 1,5 na rota 2, onda 1; passo 300 marca `entrada_encerrada = true`. Rodando 2000 passos: `VITORIA`, 17 vidas, 3 estrelas, `chegadas_por_rota == [1, 1, 1]`. Passo do fim: o inimigo da rota 2 (30 u a 0,075 por passo) chega no passo 100 + 400 = 500; o da rota 1 no 40 + 400 = 440; o da rota 0 no 400. Então `registro.passos == 500`.
- Reproduzível: duas partidas novas com o mesmo roteiro dão `registro.como_texto()` idêntico e `comandos` idêntico.
- Sensível: trocar o passo de uma ação (o terceiro inimigo no passo 101) muda `registro.como_texto()` (duração 501).
- Desistir no meio: mesmo roteiro com `desistir` no passo 200 dá `DERROTA`, `registro.passos == 200` e `comandos` com uma entrada no passo 200.
