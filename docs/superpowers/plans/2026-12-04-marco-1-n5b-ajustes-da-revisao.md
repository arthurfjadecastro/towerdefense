# Marco 1 · N5b · Ajustes da revisão do núcleo (#85) · Plano

> História de ajuste da pilha do Marco 1 (épico #57), nascida da revisão em dois eixos (padrões e regras) das histórias N1 a N5. Decisões marcadas [C] são do construtor; números marcados [P] são proposta aguardando o John (#80).

**Goal:** a lista de ondas da praia passa a crescer em quantidade e dificuldade como o GDD §12 pede; o 2x deixa de ser anulado em quadro lento; e três limpezas apontadas pela revisão de padrões.

**Spec:** `docs/superpowers/specs/2026-12-04-marco-1-nucleo-design.md` (seções 1, 5, 9 e 12); GDD §3.2 e §12; decisões D3 e D4.

## Global Constraints

- TDD: teste visto falhando antes do código. Suíte: `bash .github/scripts/rodar-testes-do-jogo.sh`, código 0, sem `SCRIPT ERROR`.
- `jogo/nucleo/` é código puro.
- Refatoração (Tasks 3 e 4) não muda comportamento: os testes que já existem continuam passando; onde o teste lê a estrutura trocada, ele é adaptado para o tipo novo sem afrouxar o que confere.
- Testes de regra criam fichas pela `Fabrica`; só `jogo/testes/dados/` lê os `.tres`.
- Commits citam `#85`.

## Review Focus

- Em 1x o teto continua 8 passos por quadro; em 2x passa a 16; o que passa do teto continua descartado.
- Dois comandos iguais (mesmo passo, nome e dados) são iguais na comparação de partidas roteirizadas; um dado diferente os torna diferentes.
- Depois da troca dos dicionários, a ordem das entradas de onda no mesmo passo (onda, grupo, k) é a mesma de antes.
- A lista nova de ondas: nenhuma onda com menos inimigos que a anterior, nenhuma com dificuldade menor.

---

## Task 1 · A lista de ondas cresce em quantidade e dificuldade

**Arquivos:**
- Modificar: `jogo/dados/fases/praia_de_troia.tres` (só as ondas), `jogo/testes/dados/test_ondas_da_praia.gd`

**Por quê:** o GDD §12 diz que "a cada onda sobem a dificuldade e a quantidade". Na lista atual a quantidade é 10, 13, 16, 17, 18, 14, 13, 15, 13, 13.

**A lista nova** [P]. Mesmo orçamento (onda `n` = `10 + 3 × (n − 1)` pontos; níveis valendo 1, 2 e 3). Rotas: 0 = esquerda, 1 = centro, 2 = direita. Mesma regra de tempo de antes: o primeiro grupo de cada rota tem atraso 0; cada grupo seguinte **da mesma rota** começa 4 s depois da última entrada do grupo anterior dessa rota; espaçamento de 1,5 s em todos.

| Onda | Pontos | Inimigos | Rota 0 (esquerda) | Rota 1 (centro) | Rota 2 (direita) |
|---|---|---|---|---|---|
| 1 | 10 | 10 | — | 10 inf 1 | — |
| 2 | 13 | 13 | 8 inf 1 | — | 5 inf 1 |
| 3 | 16 | 16 | — | 8 inf 1, depois 4 arq 1 | 4 cav 1 |
| 4 | 19 | 17 | 6 inf 1, depois 2 inf 2 | 5 arq 1 | 4 cav 1 |
| 5 | 22 | 18 | 6 cav 1 | 4 inf 2, depois 4 arq 1 | 4 inf 1 |
| 6 | 25 | 19 | 5 inf 1, depois 3 inf 2 | 4 arq 1 | 4 inf 1, depois 3 cav 2 |
| 7 | 28 | 20 | 4 arq 1, depois 2 arq 2 | 2 inf 3, depois 6 inf 1 | 4 cav 1, depois 2 cav 2 |
| 8 | 31 | 21 | 5 inf 1, depois 3 inf 2 | 2 cav 3, depois 4 arq 1 | 4 inf 1, depois 3 arq 2 |
| 9 | 34 | 22 | 4 cav 1, depois 3 cav 2 | 3 inf 3, depois 5 inf 1 | 4 arq 1, depois 3 arq 2 |
| 10 | 37 | 23 | 4 inf 1, depois 3 inf 2, depois 1 inf 3 | 2 cav 3, depois 4 cav 1, depois 2 cav 2 | 4 arq 1, depois 3 arq 2 |

"inf", "arq" e "cav" seguidos do nível são `fraco_infantaria_N`, `fraco_arqueiro_N` e `fraco_cavalaria_N`. As ondas 1 a 5 não mudam. Total da fase: 179 inimigos.

**Testes de dados** (em `test_ondas_da_praia.gd`; primeiro acrescente os novos e veja falhar com os dados atuais, depois troque os dados):

- Novo: `quantidade_total()` de cada onda é maior que a da anterior (GDD §12). Com os dados atuais falha na onda 6.
- Novo: a dificuldade de cada onda é maior que a da anterior, medida como a soma, sobre os inimigos da onda, de `vida × (100 + defesa) ÷ 100`. Com os dados atuais falha na onda 9.
- Novo: as quantidades são exatamente 10, 13, 16, 17, 18, 19, 20, 21, 22 e 23.
- Trocar: o total de inimigos da fase passa de 142 para 179.
- Trocar o teste da conta de tempo (H-13) por um que diga a verdade: a onda 10 começa aos 675 s (`9 × 75`); a última entrada da fase acontece antes de 700 s; e a fase sem defesa e sem antecipação termina entre 11 e 14 minutos de tempo de partida (some à última entrada o tempo de a infantaria atravessar a rota mais longa; não rode a partida inteira neste teste).
- Os demais testes do arquivo continuam valendo sem mudança (orçamento por onda, ondas 1 e 2 só de nível 1, onda 4 é a primeira com nível 2, onda 7 é a primeira com nível 3, onda 1 numa rota só e onda 10 nas três, grupos da mesma rota sem sobreposição).

## Task 2 · O teto de passos acompanha a velocidade

**Arquivos:**
- Modificar: `jogo/nucleo/partida/relogio.gd`, `jogo/testes/nucleo/partida/test_relogio.gd`

**Regra** [C]: o teto de passos por chamada de `consumir` é `MAXIMO_DE_PASSOS_POR_QUADRO × velocidade` (8 em 1x, 16 em 2x). Assim um quadro lento não anula o 2x (GDD §3.2). O que passa do teto continua descartado.

**Testes:**
- Trocar `test_teto_vale_tambem_em_2x`: em 2x, `consumir(30.0)` devolve 16, e o `consumir(0.05)` seguinte devolve 2 (a sobra foi descartada; 0,05 s em 2x são 2 passos).
- Novo: quadro lento em 2x roda o dobro do 1x: `consumir(0.3)` devolve 6 em 1x e 12 em 2x.
- `test_quadro_enorme_tem_teto` (1x, 8 passos) não muda.

## Task 3 · Tipos próprios no lugar de dicionários

**Arquivos:**
- Criar: `jogo/nucleo/partida/comando.gd`, `jogo/nucleo/sistemas/entrada_de_onda.gd`
- Modificar: `jogo/nucleo/partida/partida.gd`, `jogo/nucleo/sistemas/ondas.gd` e os testes que leem `partida.comandos` ou o resultado de `entradas_de`
- Teste: `jogo/testes/nucleo/partida/test_comando.gd`

```gdscript
class_name Comando extends RefCounted
## Um comando de jogo aceito: é o que permite repetir uma partida igual.
var passo: int
var nome: StringName
var dados: Dictionary            # argumentos do comando; vazio quando não há
func _init(passo_: int, nome_: StringName, dados_: Dictionary = {}) -> void
func como_texto() -> String      # "passo nome chave=valor chave=valor", com as chaves em ordem alfabética
func igual_a(outro: Comando) -> bool

class_name EntradaDeOnda extends RefCounted
## Um inimigo marcado para entrar: quem, por onde, de qual onda e quando.
var passo: int
var onda: int                    # número da onda, a partir de 1
var grupo: int                   # posição do grupo na ficha da onda
var k: int                       # posição do inimigo dentro do grupo
var ficha: FichaUnidade
var rota: int
func vem_antes_de(outra: EntradaDeOnda) -> bool   # ordem: passo, onda, grupo, k
```

- `Partida.comandos` passa a ser `Array[Comando]`. `Partida` ganha `func comandos_como_texto() -> String` (um comando por linha), que é o que os testes de partida roteirizada comparam entre duas execuções.
- `Ondas.entradas_de(passo)` passa a devolver `Array[EntradaDeOnda]`, e a fila interna usa o mesmo tipo. `Partida` lê `entrada.ficha`, `entrada.rota` e `entrada.onda`.
- `_terminar` passa a gravar `registro.passos` (hoje `desistir` e `avancar_passo` gravam cada um por si). O valor continua o mesmo nos dois casos: na desistência, o `relogio.passo` do momento; no fim por passo, o `relogio.passo` depois de `contar_passo`. Organize a ordem das chamadas para isso valer sem um `if` de caso especial espalhado.

**Testes:**
- `Comando`: `como_texto()` de `Comando.new(20, &"antecipar_onda", {"origem": &"botao"})` é `20 antecipar_onda origem=botao`; sem dados, `0 chamar_primeira_onda`; com duas chaves, em ordem alfabética. `igual_a`: iguais com mesmo passo, nome e dados; diferentes se qualquer um muda.
- `EntradaDeOnda.vem_antes_de`: passo menor vem antes; no mesmo passo, onda menor; na mesma onda, grupo menor; no mesmo grupo, `k` menor; uma entrada não vem antes de si mesma.
- Os testes que já existem de `Ondas`, de `Partida` com ondas e da partida roteirizada continuam passando, adaptados só na forma de ler (`entrada.rota` no lugar de `entrada["rota"]`, `comando.nome` no lugar de `comando["nome"]`).

## Task 4 · O teste da fase real vai para os testes de dados

**Arquivos:**
- Mover: os testes de `jogo/testes/nucleo/partida/test_partida_roteirizada.gd` que usam `Catalogo.fase(&"praia_de_troia")` para um arquivo novo `jogo/testes/dados/test_partida_na_praia.gd`.

Os testes roteirizados que usam a `Fabrica` ficam onde estão. No arquivo novo, mantenha as duas conferências (sem defesa termina em `DERROTA` com 0 vidas; duas execuções dão `registro.como_texto()` idêntico) e acrescente a comparação de `comandos_como_texto()`.

## Task 5 · O desenho reflete as decisões

**Arquivos:**
- Modificar: `docs/superpowers/specs/2026-12-04-marco-1-nucleo-design.md`

Trocas de texto, sem mexer no resto:

1. Seção 1, na lista de regras, acrescentar: "Cada sistema novo (economia, tropas, combate, torres) entra como classe própria em `nucleo/sistemas/` ou `nucleo/combate/`. `Partida` só coordena: guarda a ordem do passo e repassa os comandos."
2. Seção 4, o item "O inimigo tira a vida e some ao chegar ao fim da rota…": trocar a marca `[C]` por `[P]` e acrescentar "(#83)".
3. Seção 5: na frase que começa com "A D6 vale", trocar o trecho "Em pausa só funcionam `retomar`, as próprias pausas e `desistir` (que sai do menu de pausa)." por "Em pausa só funcionam `retomar`, as próprias pausas, `definir_velocidade` e `desistir` (que sai do menu de pausa)."
4. Seção 5: trocar "Os comandos aceitos ficam numa lista `(passo, comando, dados)`: é o que permite repetir uma partida igual." por "Os comandos de jogo aceitos ficam numa lista de `Comando` (passo, nome, dados): é o que permite repetir uma partida igual. Pausa e velocidade não entram na lista, porque não mudam o resultado, só quando os passos rodam."
5. Seção 6, em "Fim de fase": trocar a marca `[C]` depois de "com vidas sobrando" por `[P]` e acrescentar "(#84)".
6. Seção 9: trocar "(é o que faz a conta de 15 minutos fechar, H-13)" por "(a fase fica com cerca de 12 a 13 minutos mais a preparação, dentro da estimativa de 12 a 16 da H-13)".
7. Na tabela "O que depende do John", acrescentar três linhas: `| Onde o inimigo tira a vida | No fim da rota, na borda do círculo | #83 |`, `| Vitória com o último inimigo chegando ao castelo | Vale, se sobram vidas | #84 |` e trocar a linha "Lista das 10 ondas" para `| Lista das 10 ondas | Orçamento do GDD §12 com os pontos da D3, quantidade crescendo de 10 a 23 | #80 |`. Trocar também os "quando a proposta existir" das linhas de medidas do mapa e de recompensa por abate por `#74` e `#81`.

Esta tarefa é só documento: um commit próprio, sem teste.
