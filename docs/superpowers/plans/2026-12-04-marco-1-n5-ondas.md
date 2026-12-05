# Marco 1 · N5 · As 10 ondas, espera e antecipação (#76) · Plano

> Quinta história da pilha do Marco 1 (épico #57). Decisões marcadas [C] são do construtor; regras e números marcados [P] são proposta aguardando o John (#67 e o pedido da lista de ondas).

**Goal:** os inimigos passam a entrar por ondas: a primeira começa por comando (o sinalizador), as seguintes começam sozinhas depois da espera, o jogador pode antecipar, e a praia de Troia ganha as suas 10 ondas como dado.

**Architecture:** um sistema puro `Ondas` guarda quais ondas já começaram, a contagem da espera e a fila de entradas marcadas por passo. `Partida` chama `Ondas` no começo de cada passo e cria os inimigos devidos com o `criar_inimigo` que já existe. As ondas são dados (`FichaOnda` com grupos), e cada grupo aponta direto para a ficha do inimigo.

**Spec:** `docs/superpowers/specs/2026-12-04-marco-1-nucleo-design.md`, seções 3, 5, 6 e 9; GDD §3 (item 3), §3.1, §4.3 e §12; decisões D3 e D4.

## Global Constraints

- TDD: teste visto falhando antes do código. Suíte: `bash .github/scripts/rodar-testes-do-jogo.sh`, código 0, sem `SCRIPT ERROR`.
- `jogo/nucleo/` é código puro. Tempo sempre em passos: use `Relogio.passos_de(segundos)` para converter os segundos das fichas.
- Nenhum número de balanceamento no código: espera, grupos, atrasos e espaçamentos vêm das fichas.
- Testes de regra criam fichas pela `Fabrica`; só `jogo/testes/dados/` lê os `.tres`.
- Os testes da N4 continuam passando sem mudança: uma fase **sem ondas** se comporta como antes (quem alimenta a partida controla `entrada_encerrada` à mão).
- Commits citam `#76`.

## Review Focus

- Antecipar duas vezes no mesmo passo começa duas ondas, e os inimigos das ondas anteriores continuam entrando.
- Dois grupos da mesma onda com entrada no mesmo passo: entram na ordem em que os grupos aparecem na ficha.
- A espera conta do início da onda anterior, com inimigos vivos ou não.
- `entrada_encerrada` só vira verdadeiro quando o último inimigo da última onda já entrou, não quando a última onda começa.
- Grupo com quantidade zero, ou rota que não existe no mapa: não entra ninguém e nada quebra.

---

## Task 1 · Fichas de onda e a `Fabrica`

**Arquivos:**
- Criar: `jogo/nucleo/fichas/ficha_grupo_de_onda.gd`, `jogo/nucleo/fichas/ficha_onda.gd`
- Modificar: `jogo/nucleo/fichas/ficha_fase.gd`, `jogo/testes/apoio/fabrica.gd`
- Teste: `jogo/testes/nucleo/fichas/test_ficha_onda.gd`

```gdscript
class_name FichaGrupoDeOnda extends Resource
@export var inimigo: FichaUnidade
@export var quantidade: int
@export var rota: int
@export var atraso: float          # segundos entre o início da onda e a entrada do primeiro do grupo
@export var espacamento: float     # segundos entre um inimigo do grupo e o seguinte

class_name FichaOnda extends Resource
@export var grupos: Array[FichaGrupoDeOnda]
func pontos() -> int               # soma de quantidade × inimigo.pontos_de_onda (orçamento do GDD §12)
func quantidade_total() -> int

# FichaFase ganha:
@export var ondas: Array[FichaOnda]
@export var espera_entre_ondas: float   # segundos (D4: 75)
```

`Fabrica` ganha:

- `static func grupo(inimigo: FichaUnidade, quantidade: int, rota: int, atraso: float = 0.0, espacamento: float = 1.0) -> FichaGrupoDeOnda`
- `static func onda(grupos: Array[FichaGrupoDeOnda]) -> FichaOnda`
- `static func fase_com_ondas(ondas: Array[FichaOnda], espera: float = 10.0) -> FichaFase`: a fase de teste com essas ondas e essa espera.
- `inimigo(...)` passa a ter `pontos_de_onda = 1`.

**Testes:** onda com um grupo de 3 e outro de 2 inimigos de 1 ponto → `pontos()` 5 e `quantidade_total()` 5; com inimigo de 3 pontos em quantidade 2 → 6; onda sem grupos → 0 e 0.

## Task 2 · Sistema `Ondas` e os comandos da partida

**Arquivos:**
- Criar: `jogo/nucleo/sistemas/ondas.gd`
- Modificar: `jogo/nucleo/partida/partida.gd`, `jogo/nucleo/partida/evento.gd`, `jogo/nucleo/partida/recusa.gd`, `jogo/nucleo/sistemas/registro.gd`
- Teste: `jogo/testes/nucleo/sistemas/test_ondas.gd`, `jogo/testes/nucleo/partida/test_partida_com_ondas.gd`, e os casos novos em `test_registro.gd`

**Interfaces:**

```gdscript
class_name Ondas extends RefCounted
func _init(fichas: Array[FichaOnda], espera_em_passos: int) -> void
var iniciadas: int                              # quantas ondas já começaram
func total() -> int
func ja_comecou() -> bool                       # iniciadas > 0
func ha_proxima() -> bool                       # iniciadas < total
func proxima() -> FichaOnda                     # a próxima a começar, ou nulo
func passos_para_a_proxima(passo: int) -> int   # -1 antes da primeira e quando não há próxima
func iniciar_proxima(passo: int) -> void        # começa a próxima onda neste passo e marca as entradas
func entradas_de(passo: int) -> Array[Dictionary]  # tira da fila e devolve as entradas devidas até este passo: { "ficha": FichaUnidade, "rota": int, "onda": int }
func entrada_encerrada() -> bool                # todas as ondas começaram e a fila está vazia

# Partida ganha:
var ondas: Ondas
func chamar_primeira_onda() -> StringName              # devolve uma Recusa
func antecipar_onda(origem: StringName = &"botao") -> StringName

# Evento.Tipo ganha: ONDA_COMECOU (valor = número da onda, a partir de 1), ONDA_ANTECIPADA (valor = passos pulados)
# Recusa ganha: ONDA_JA_CHAMADA := &"onda_ja_chamada", SEM_PROXIMA_ONDA := &"sem_proxima_onda"

# Registro ganha:
var inicio_das_ondas: Array[int]     # passo em que cada onda começou, na ordem
var antecipacoes: int
var antecipacoes_por_toque_duplo: int
var passos_antecipados: int          # soma dos passos pulados
```

**Regras:**

- **Entradas de um grupo:** o inimigo de índice `k` (0, 1, 2…) entra no passo `início da onda + Relogio.passos_de(atraso + k × espacamento)`.
- **Ordem das entradas no mesmo passo:** pela onda (menor primeiro), depois pela ordem dos grupos na ficha, depois por `k`.
- **Primeira onda:** só começa com `chamar_primeira_onda` (GDD §3, item 3). Antes disso `passos_para_a_proxima` é -1 e nada entra.
- **Ondas seguintes:** começam sozinhas `espera_em_passos` depois do **início** da onda anterior, com inimigos vivos ou não [P, #67].
- **Antecipar:** começa a próxima onda agora, soma com as que estão em campo e pode ser repetido em seguida (cadeia) [P, #67]. Os passos pulados são `passos_para_a_proxima` no momento do comando. A contagem da onda seguinte recomeça a partir deste início.
- **Passo da partida:** a etapa de ondas vem primeiro: se já começou e `passos_para_a_proxima(passo) == 0`, inicia a próxima; depois cria com `criar_inimigo(ficha, rota, onda)` cada entrada de `entradas_de(passo)`. Uma entrada com rota inválida é descartada (o `criar_inimigo` já devolve nulo).
- **`entrada_encerrada`:** se a fase tem ondas, a partida copia `ondas.entrada_encerrada()` a cada passo, depois das entradas. Se a fase não tem ondas, a partida não mexe nesse campo.
- **`chamar_primeira_onda`:** recusas, nesta ordem: `PARTIDA_ENCERRADA`, `PAUSA` (quando `relogio.aceita_comandos()` é falso), `SEM_PROXIMA_ONDA` (fase sem ondas), `ONDA_JA_CHAMADA`. Aceito: inicia a onda 1 no passo atual; os inimigos de atraso zero entram no próprio passo em que o comando foi dado (o comando vem antes de `avancar_passo`).
- **`antecipar_onda(origem)`:** recusas, nesta ordem: `PARTIDA_ENCERRADA`, `PAUSA`, `SEM_PROXIMA_ONDA` (nenhuma onda começou ainda, ou não há próxima). Aceito: emite `ONDA_ANTECIPADA` com os passos pulados e inicia a próxima. `origem` é `&"botao"` ou `&"toque_duplo"`.
- **Eventos:** toda onda que começa (por comando, sozinha ou antecipada) emite `ONDA_COMECOU` com o número dela.
- **Comandos aceitos** entram em `partida.comandos` com `nome` `&"chamar_primeira_onda"` ou `&"antecipar_onda"`; o segundo com `dados = { "origem": origem }`.
- **Registro:** `inicio_das_ondas` recebe o passo de cada início; `antecipacoes` conta os comandos aceitos; `antecipacoes_por_toque_duplo` conta os de origem `&"toque_duplo"`; `passos_antecipados` soma os passos pulados. `como_texto()` ganha, depois de `vidas perdidas por onda`, as linhas:

```
início das ondas em passos: 0, 200, 400
antecipações: 1
antecipações por toque duplo: 0
passos antecipados: 180
```

**Testes de `Ondas`** (espera de 200 passos; inimigo da `Fabrica`):

- Onda A = um grupo de 3 na rota 0, atraso 0, espaçamento 1,5 s; onda B = um grupo de 2 na rota 1, atraso 2 s, espaçamento 1 s.
- Antes de começar: `ja_comecou()` falso, `ha_proxima()` verdadeiro, `proxima()` é a onda A, `passos_para_a_proxima(0)` = -1, `entradas_de(50)` vazio, `entrada_encerrada()` falso.
- `iniciar_proxima(100)`: `iniciadas` 1; `entradas_de(100)` devolve 1 entrada (rota 0, onda 1); `entradas_de(129)` vazio; `entradas_de(130)` 1; `entradas_de(160)` 1; depois vazio.
- Contagem: depois de iniciar no passo 100, `passos_para_a_proxima(100)` = 200, `(150)` = 150, `(300)` = 0.
- Onda B iniciada no passo 300: entradas nos passos 340 e 360, rota 1, onda 2.
- `entrada_encerrada()`: falso logo depois de iniciar a onda B; verdadeiro depois de `entradas_de(360)`.
- Depois da última: `ha_proxima()` falso, `proxima()` nulo, `passos_para_a_proxima` -1.
- Mesmo passo, dois grupos: onda com grupo X (rota 0) e grupo Y (rota 1), ambos com atraso 0 → `entradas_de` devolve X antes de Y.
- Grupo com quantidade 0 não gera entrada.
- `entradas_de` com um passo adiante do devido devolve o que ficou para trás (se pedir 131 sem ter pedido 130, a entrada do 130 vem).

**Testes de `Partida` com ondas** (`Fabrica.fase_com_ondas([A, B], 10.0)`, ou seja, espera de 200 passos):

- Sem chamar: 500 passos sem inimigos, sem eventos de onda, `EM_CURSO`.
- `chamar_primeira_onda()` no passo 0 devolve `Recusa.NENHUMA`; evento `ONDA_COMECOU` valor 1; depois de 1 passo há 1 inimigo (rota 0, `onda` 1); depois de 31 passos, 2; depois de 61, 3.
- A onda 2 começa sozinha: `ONDA_COMECOU` valor 2 com `passo` 200, mesmo com os 3 inimigos da onda 1 vivos; os inimigos dela entram nos passos 240 e 260, rota 1.
- `chamar_primeira_onda()` de novo → `Recusa.ONDA_JA_CHAMADA`; em pausa tática → `Recusa.PAUSA`; em fase sem ondas → `Recusa.SEM_PROXIMA_ONDA`.
- `antecipar_onda()` antes da primeira → `Recusa.SEM_PROXIMA_ONDA`; em pausa → `Recusa.PAUSA`; depois da última onda começar → `Recusa.SEM_PROXIMA_ONDA`.
- Antecipar no passo 20: `Recusa.NENHUMA`; `ONDA_ANTECIPADA` valor 180; `ONDA_COMECOU` valor 2 no passo 20; os inimigos da onda 1 ainda por entrar (passos 30 e 60) entram normalmente; os da onda 2 entram nos passos 60 e 80.
- Em cadeia, com três ondas (A, B e outra A): chamar no passo 0 e antecipar duas vezes no passo 20 → `ondas.iniciadas` 3; a segunda antecipação pula 200 passos (a contagem recomeçou no passo 20).
- Depois de antecipar, a contagem da onda seguinte parte do passo da antecipação: com três ondas, antecipar a 2 no passo 20 faz a 3 começar sozinha no passo 220.
- `entrada_encerrada`: falso enquanto falta entrar alguém da última onda; verdadeiro no passo em que o último entra. Com os inimigos todos chegando ao castelo com vidas sobrando, a partida termina em `VITORIA`.
- `comandos`: `chamar_primeira_onda` e `antecipar_onda` aceitos aparecem com o passo; o segundo com `dados["origem"]`. Recusados não aparecem.
- Registro: `inicio_das_ondas` (por exemplo `[0, 20]` no caso da antecipação), `antecipacoes` 1, `passos_antecipados` 180; com `antecipar_onda(&"toque_duplo")`, `antecipacoes_por_toque_duplo` 1.
- Fase sem ondas: os testes da N4 continuam passando sem alteração (não mexa neles).

**Testes de `Registro`:** `como_texto()` com as quatro linhas novas, no formato acima.

## Task 3 · As 10 ondas da praia de Troia

**Arquivos:**
- Modificar: `jogo/dados/fases/praia_de_troia.tres`
- Teste: `jogo/testes/dados/test_ondas_da_praia.gd`; acrescentar a `jogo/testes/nucleo/partida/test_partida_roteirizada.gd`

`espera_entre_ondas = 75.0` (D4).

**As ondas** [P]. Orçamento do GDD §12: a onda `n` vale `10 + 3 × (n − 1)` pontos; os níveis valem 1, 2 e 3 pontos (D3). Rotas: 0 = esquerda, 1 = centro, 2 = direita. "inf", "arq" e "cav" são `fraco_infantaria_N`, `fraco_arqueiro_N` e `fraco_cavalaria_N`. Em toda onda, o primeiro grupo de cada rota tem atraso 0 e cada grupo seguinte **da mesma rota** começa 4 s depois da última entrada do grupo anterior dessa rota; o espaçamento é 1,5 s em todos os grupos.

| Onda | Pontos | Rota 0 (esquerda) | Rota 1 (centro) | Rota 2 (direita) |
|---|---|---|---|---|
| 1 | 10 | — | 10 inf 1 | — |
| 2 | 13 | 8 inf 1 | — | 5 inf 1 |
| 3 | 16 | — | 8 inf 1, depois 4 arq 1 | 4 cav 1 |
| 4 | 19 | 6 inf 1, depois 2 inf 2 | 5 arq 1 | 4 cav 1 |
| 5 | 22 | 6 cav 1 | 4 inf 2, depois 4 arq 1 | 4 inf 1 |
| 6 | 25 | 5 inf 2, depois 3 arq 2 | — | 3 cav 2, depois 3 inf 1 |
| 7 | 28 | 4 arq 2 | 2 inf 3, depois 4 inf 2 | 3 cav 2 |
| 8 | 31 | 3 inf 3, depois 3 arq 2 | 2 cav 3, depois 4 inf 1 | 3 cav 2 |
| 9 | 34 | 2 cav 3, depois 2 inf 2 | 4 inf 3, depois 2 arq 3 | 3 arq 2 |
| 10 | 37 | 3 inf 3, depois 2 arq 3 | 3 cav 3, depois 2 inf 3 | 2 arq 3, depois 1 inf 1 |

Exemplo do atraso: na onda 3, rota 1, o grupo de 8 inf 1 entra em 0; 1,5; …; 10,5 s; o grupo de 4 arq 1 tem atraso 14,5 s.

O `.tres` é escrito à mão (ou gerado por um script descartável que você não commita), com `ext_resource` para cada ficha de inimigo usada e `sub_resource` para cada grupo e cada onda, no estilo de `jogo/dados/torres/torre.tres`. Mantenha os campos do mapa que já existem no arquivo.

**Testes de dados** (`test_ondas_da_praia.gd`):

- A praia tem 10 ondas e `espera_entre_ondas` 75.
- Para `n` de 1 a 10, `ondas[n − 1].pontos()` = `10 + 3 × (n − 1)`.
- Ondas 1 e 2 só têm inimigos de nível 1 (GDD §12: ondas de farm).
- Todo grupo tem inimigo não nulo do lado inimigo, quantidade ≥ 1, rota entre 0 e 2, atraso ≥ 0 e espaçamento > 0.
- A onda 4 é a primeira com inimigo de nível 2 e a onda 7 é a primeira com inimigo de nível 3 (GDD §12: inimigos melhorados a partir de certa onda).
- A onda 1 usa uma rota só; a onda 10 usa as três (GDD §2.2: as ondas não usam sempre as três rotas).
- Total de inimigos da fase: 142.
- Dois grupos da mesma rota na mesma onda não se sobrepõem: o segundo começa depois da última entrada do primeiro.
- Conta de tempo (H-13): a onda 10 começa em `9 × 75` = 675 s; a última entrada da onda 10 acontece antes de 700 s.

**Partida roteirizada com a praia** (acrescentar): com `Catalogo.fase(&"praia_de_troia")`, chamar a primeira onda no passo 0 e rodar até o fim sem nenhuma defesa: termina em `DERROTA` com 0 vidas; rodando duas vezes, `registro.como_texto()` é idêntico.
