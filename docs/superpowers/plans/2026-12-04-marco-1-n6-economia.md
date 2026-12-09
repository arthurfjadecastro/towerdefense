# Marco 1 · N6 · Economia: saldo, renda por tempo, abate e antecipação (#79) · Plano

> Sexta história da pilha do Marco 1 (épico #57). Decisões marcadas [C] são do construtor; regras e números marcados [P] são proposta aguardando o John (#67 e o pedido da economia).

**Goal:** a partida passa a ter Comida e Ouro: saldo inicial, renda por tempo a partir da primeira onda, recompensa por inimigo morto, o que o jogador recebe ao antecipar uma onda e a regra do retorno por unidade morta (que a história do combate vai usar). Sem tela.

**Architecture:** um sistema puro `Economia` (classe própria em `nucleo/sistemas/`) guarda os dois saldos, sempre inteiros, e só ele soma e subtrai. `Partida` só coordena. `Partida` chama a economia na etapa de renda de cada passo, na etapa de mortes (nova) e no comando de antecipar. O `Registro` ganha os totais por fonte.

**Spec:** `docs/superpowers/specs/2026-12-04-marco-1-nucleo-design.md`, seções 2, 5, 6 e 9; GDD §4, §4.1, §4.2, §4.3 e §4.4.

## Global Constraints

- TDD: teste visto falhando antes do código. Suíte: `bash .github/scripts/rodar-testes-do-jogo.sh`, código 0, sem `SCRIPT ERROR`.
- `jogo/nucleo/` é código puro.
- **Comida e Ouro são sempre inteiros.** Nenhuma soma de fração por passo.
- Nenhum número de balanceamento no código: saldo inicial, renda, percentuais e recompensas vêm das fichas.
- Testes de regra criam fichas pela `Fabrica`; só `jogo/testes/dados/` lê os `.tres`.
- Os testes das histórias anteriores continuam passando sem mudança.
- Commits citam `#79`.

## Review Focus

- Saldo nunca fica negativo: pagar mais do que tem é recusado e não muda nada.
- Renda por tempo só começa quando a primeira onda é chamada, e conta em passos (em 2x rende o dobro por segundo real, o mesmo por tempo de partida).
- Inimigo que morre no mesmo passo em que chegaria ao castelo não tira vida.
- Inimigo que chega ao castelo não dá recompensa.
- Arredondamento do meio para cima: 10,5 → 11; 7,5 → 8; 2,7 → 3; 1,44 → 1.

---

## Task 1 · Campos da fase e a `Economia`

**Arquivos:**
- Criar: `jogo/nucleo/sistemas/economia.gd`
- Modificar: `jogo/nucleo/fichas/ficha_fase.gd`, `jogo/dados/fases/praia_de_troia.tres`, `jogo/testes/apoio/fabrica.gd`
- Teste: `jogo/testes/nucleo/sistemas/test_economia.gd`, `jogo/testes/dados/test_fase_praia.gd` (acrescentar)

`FichaFase` ganha (valores da praia entre parênteses, GDD §4.1, §4.2, §4.3 e §4.4):

```gdscript
@export var comida_inicial: int               # (1000)
@export var ouro_inicial: int                 # (1000)
@export var renda_de_comida_por_segundo: int  # (1)
@export var renda_de_ouro_por_segundo: int    # (1)
@export var retorno_por_unidade_morta: float  # fração do custo devolvida em Comida (0.15)
@export var extra_da_antecipacao: float       # fração máxima do que a onda rende em abates (0.10)
```

A `Fabrica.fase_de_teste()` passa a ter esses mesmos valores. `Fabrica.inimigo(...)` passa a ter `comida_por_abate = 15` e `ouro_por_abate = 8`.

```gdscript
class_name Economia extends RefCounted
var comida: int
var ouro: int
func _init(comida_inicial: int, ouro_inicial: int) -> void
func receber_comida(quantia: int) -> void      # quantia negativa é ignorada
func receber_ouro(quantia: int) -> void
func pagar_comida(quantia: int) -> bool        # falso (e nada muda) se não há saldo ou se a quantia é negativa
func pagar_ouro(quantia: int) -> bool
## Fração de uma quantia, arredondada para o inteiro mais próximo, meio para cima.
## Some uma folga de 0,000000001 antes de arredondar, para 10,5 não virar 10 por erro de conta.
static func parte_de(quantia: int, fracao: float) -> int
```

**Testes de `Economia`:**

- Começa com os saldos dados. `receber_comida(15)` soma; `receber_comida(-5)` não muda nada.
- `pagar_comida(70)` com 100 → verdadeiro, sobra 30. `pagar_comida(31)` com 30 → falso, continua 30. `pagar_comida(30)` com 30 → verdadeiro, sobra 0. `pagar_comida(-1)` → falso.
- O mesmo para o Ouro. Pagar Comida não mexe no Ouro, e vice-versa.
- `parte_de`: (70, 0.15) → 11; (50, 0.15) → 8; (110, 0.15) → 17; (30, 0.1) → 3; (16, 0.09) → 1; (0, 0.15) → 0; (100, 0.0) → 0.

**Testes de dados:** a praia tem 1000 de Comida e 1000 de Ouro, renda 1 e 1, retorno 0,15 e extra 0,10.

## Task 2 · Renda por tempo e recompensa por abate na `Partida`

**Arquivos:**
- Modificar: `jogo/nucleo/partida/partida.gd`, `jogo/nucleo/partida/evento.gd`, `jogo/nucleo/sistemas/registro.gd`
- Teste: `jogo/testes/nucleo/partida/test_partida_economia.gd`, `jogo/testes/nucleo/sistemas/test_registro.gd` (acrescentar)

```gdscript
# Partida ganha:
var economia: Economia                      # criada com os saldos iniciais da fase

# Evento.Tipo ganha: INIMIGO_MORREU (inimigo = id, rota = rota dele, valor = Comida recebida)

# Registro ganha:
var abates: int
var comida_por_tempo: int
var ouro_por_tempo: int
var comida_por_abate: int
var ouro_por_abate: int
var comida_por_retorno: int                 # preenchido pela história do combate
var comida_por_antecipacao: int
var ouro_por_antecipacao: int
```

**Regras:**

- **Renda por tempo** (GDD §4.2): começa quando a primeira onda é chamada. A cada `Relogio.PASSOS_POR_SEGUNDO` passos rodados depois disso, a economia recebe `renda_de_comida_por_segundo` e `renda_de_ouro_por_segundo`. Chamando a onda antes do passo 0, a primeira renda entra ao fim do 20º passo (depois de 20 chamadas de `avancar_passo`). Antes da primeira onda, e em fase sem ondas, não há renda.
- **Mortes:** nova etapa do passo, entre o movimento e o castelo. Todo inimigo com `vida ≤ 0` sai da lista (na ordem de criação, sem trocar a instância da lista), a economia recebe `ficha.comida_por_abate` e `ficha.ouro_por_abate`, sai `INIMIGO_MORREU` e o registro soma. Nesta história ninguém causa dano ainda: os testes zeram a vida do inimigo à mão. As histórias do combate e da torre só precisam baixar `inimigo.vida`.
- **Ordem do passo agora:** ondas, renda, movimento, mortes, castelo, fim de fase, `contar_passo`.
- Inimigo que chega ao castelo não dá recompensa. Inimigo morto não chega ao castelo.
- `Registro.como_texto()` ganha, depois de `passos antecipados`, as linhas:

```
abates: 3
comida por tempo: 10
ouro por tempo: 10
comida por abate: 45
ouro por abate: 24
comida por retorno: 0
comida por antecipação: 12
ouro por antecipação: 10
```

**Testes** (fase de teste com ondas pela `Fabrica.fase_com_ondas`; onda A = 3 inimigos na rota 0, espaçamento 1,5 s; onda B = 2 inimigos na rota 1; espera 10 s = 200 passos; o inimigo vale 15 de Comida e 8 de Ouro):

- Partida nova: `economia.comida` 1000 e `economia.ouro` 1000.
- Sem chamar a onda: 1000 passos depois, 1000 e 1000.
- Chamando no passo 0: depois de 19 passos, 1000 e 1000; depois de 20, 1001 e 1001; depois de 200, 1010 e 1010. O registro mostra `comida_por_tempo` 10 e `ouro_por_tempo` 10.
- Chamando no passo 7 (rode 7 passos antes): a primeira renda entra depois do passo 27.
- Com `renda_de_comida_por_segundo = 3` e `renda_de_ouro_por_segundo = 0` na fase: depois de 40 passos, 1006 e 1000.
- Fase sem ondas: nenhuma renda em 1000 passos.
- Abate: com um inimigo em campo, `inimigo.vida = 0` e um passo → ele sai de `partida.inimigos`, 1015 de Comida e 1008 de Ouro (sem renda no meio: use uma fase sem ondas e `criar_inimigo`), sai `INIMIGO_MORREU` com o id, a rota e `valor` 15, e o registro tem `abates` 1, `comida_por_abate` 15, `ouro_por_abate` 8.
- Vida negativa também é morte (`inimigo.vida = -30`).
- A lista `partida.inimigos` continua sendo a mesma instância depois de uma morte.
- Morrer no passo em que chegaria: inimigo com `s` a um passo do fim da rota e `vida = 0` → morre, dá recompensa e o castelo continua com 20 vidas.
- Chegar ao castelo não dá recompensa: o saldo não muda quando um inimigo vivo chega.
- Dois inimigos mortos no mesmo passo: recompensa dos dois, eventos na ordem de criação.
- Vitória por abate: fase sem ondas, `entrada_encerrada = true`, um inimigo com vida zerada → `VITORIA` no mesmo passo, 20 vidas, 3 estrelas.
- `como_texto()` com as oito linhas novas no formato acima.

## Task 3 · O que o jogador recebe ao antecipar

**Arquivos:**
- Modificar: `jogo/nucleo/partida/partida.gd` (e `jogo/nucleo/fichas/ficha_onda.gd`, se precisar de um total)
- Teste: `jogo/testes/nucleo/partida/test_partida_economia.gd` (acrescentar), `jogo/testes/nucleo/fichas/test_ficha_onda.gd` (acrescentar)

`FichaOnda` ganha `func comida_em_abates() -> int` e `func ouro_em_abates() -> int`: a soma de `quantidade × inimigo.comida_por_abate` (e do Ouro) dos grupos.

**Regra** (GDD §4.3) [P, #67]: quando `antecipar_onda` é aceito, com `pulados` = passos que faltavam para a onda começar e `espera` = a espera em passos, o jogador recebe na hora:

- a **renda do tempo pulado**: `(pulados ÷ PASSOS_POR_SEGUNDO, só a parte inteira) × renda por segundo`, de cada recurso;
- o **extra**: `Economia.parte_de(o que a onda antecipada rende em abates, extra_da_antecipacao × pulados ÷ espera)`, de cada recurso. É máximo antecipando logo que a onda aparece e perto de zero no fim da espera.

O registro soma os dois em `comida_por_antecipacao` e `ouro_por_antecipacao` (a renda do tempo pulado entra aqui, não em `comida_por_tempo`).

A conta fica numa função só, que a tela também vai usar para mostrar o prêmio no botão de antecipar antes de o jogador decidir:

```gdscript
class_name Premio extends RefCounted      # jogo/nucleo/sistemas/premio.gd
var comida: int
var ouro: int

# Partida ganha:
func premio_de_antecipar_agora() -> Premio   # o que `antecipar_onda` pagaria neste passo; zeros se não há o que antecipar
```

`antecipar_onda` paga exatamente o que `premio_de_antecipar_agora` devolve no mesmo passo.

**Testes** (mesmas ondas A e B):

- `FichaOnda`: a onda B (2 inimigos de 15 e 8) rende 30 de Comida e 16 de Ouro em abates; onda sem grupos rende 0.
- Chamar no passo 0, rodar 20 passos (saldo 1001 e 1001) e antecipar no passo 20: `pulados` = 180; renda do tempo pulado = 9 e 9; extra = `parte_de(30, 0.1 × 180 ÷ 200)` = 3 de Comida e `parte_de(16, 0.09)` = 1 de Ouro. Saldo logo depois do comando: 1013 de Comida e 1011 de Ouro. Registro: `comida_por_antecipacao` 12, `ouro_por_antecipacao` 10.
- Antecipar com 1 passo faltando (rode 199 passos, saldo 1009 e 1009, e antecipe): renda 0 e extra 0; o saldo não muda.
- Antecipação recusada (sem próxima onda, ou em pausa) não muda o saldo.
- `premio_de_antecipar_agora()`: antes da primeira onda → 0 e 0; no passo 20 do primeiro caso → 12 de Comida e 10 de Ouro, e o saldo depois de `antecipar_onda` sobe exatamente isso; depois da última onda começar → 0 e 0. Chamar a função não muda o saldo nem o registro.
- Em cadeia com três ondas (A, B, A): chamar no passo 0 e antecipar duas vezes no passo 0. A primeira pula 200 passos: renda 10 e 10, extra `parte_de(30, 0.1)` = 3 e `parte_de(16, 0.1)` = 2. A segunda pula 200 de novo: renda 10 e 10, extra da onda A (3 inimigos: 45 e 24) = `parte_de(45, 0.1)` = 5 (4,5 arredonda para cima) e `parte_de(24, 0.1)` = 2. Saldo final: 1028 de Comida e 1024 de Ouro.
