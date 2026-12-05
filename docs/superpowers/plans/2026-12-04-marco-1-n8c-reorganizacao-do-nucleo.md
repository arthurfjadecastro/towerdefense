# Marco 1 · N8c · Reorganização do núcleo antes da torre (#107) · Plano

> História de ajuste da pilha do Marco 1 (épico #57), nascida da segunda revisão de padrões. É **refatoração**: nenhum comportamento do jogo muda. Decisões marcadas [C] são do construtor.

**Goal:** a `Partida` volta a só coordenar; o `Registro` deixa de ser lido por posição de linha; a fonte de dano vira um tipo; os ajudantes de teste repetidos vão para um lugar só; e as medidas de formação e de contato saem do código para os dados. Tudo isso antes de entrarem a torre, os projéteis, os arqueiros e a retirada, que mexem exatamente nesses trechos.

**Por quê:** o desenho do marco (seção 1) diz que cada sistema é classe própria e que a `Partida` só coordena a ordem do passo e repassa os comandos. Hoje `partida.gd` tem mais de 400 linhas e guarda regra de morte, de chegada ao castelo, de renda, de ondas, de compra e de bandeira. A causa raiz é que só a `Partida` consegue emitir eventos.

**Spec:** `docs/superpowers/specs/2026-12-04-marco-1-nucleo-design.md`, seções 1, 2, 5 e 6.

## Global Constraints

- **Nenhum resultado muda.** A suíte inteira é a rede de segurança: depois de **cada** tarefa, `bash .github/scripts/rodar-testes-do-jogo.sh` sai com código 0, sem `SCRIPT ERROR`, e as âncoras de regressão das partidas roteirizadas (vitória, vidas, passos, abates) continuam com os mesmos valores.
- Teste só muda de **forma** (como lê o registro, de onde importa um ajudante, como constrói um objeto), nunca de valor esperado. Se um valor esperado precisar mudar, pare e relate: é sinal de que o comportamento mudou.
- A ordem do passo não muda: ondas; renda; bloqueio; movimento (inimigos livres, tropas, unidades); golpes; mortes (inimigos, depois unidades); castelo; fim de fase; `contar_passo`. Ela continua escrita num lugar só, em `Partida.avancar_passo`, como uma lista de chamadas.
- A fachada da `Partida` continua valendo para a tela e para os testes: `inimigos`, `vidas`, `economia`, `tropas`, `bandeira`, `ondas`, `registro`, `comandos`, `relogio`, `mapa`, `fase`, `estado`, `entrada_encerrada`, `recolher_eventos()`, `criar_inimigo(...)`, `estrelas()`, `comandos_como_texto()`, `premio_de_antecipar_agora()` e todos os comandos, com as mesmas assinaturas e os mesmos retornos. O que mudar de dono fica acessível pela `Partida` por uma propriedade ou função que repassa.
- `jogo/nucleo/` continua código puro. Um commit por tarefa, citando `#107`. Arquivos em LF.

## Review Focus

- Alguma regra ficou escrita em dois lugares depois da mudança (na `Partida` e no sistema novo).
- Evento emitido com passo diferente do de antes, ou em ordem diferente dentro do mesmo passo.
- Lista de inimigos ou de tropas trocando de instância (a tela guarda a referência).
- Teste que passou a conferir menos do que conferia.
- Dado novo na ficha da fase com valor diferente da constante que ele substitui.

---

## Task 1 · Ajudantes de teste num lugar só

**Arquivos:** `jogo/testes/apoio/` (novos ou ampliados) e os testes que hoje repetem ajudantes.

Leve para `jogo/testes/apoio/` (sem `class_name`, usados por `preload`) o que está repetido em mais de um arquivo de teste, e troque as cópias por chamadas: rodar N passos (com e sem recolher eventos), filtrar eventos por tipo, montar lista de fichas, montar tropa parada num ponto, cavalaria rápida de teste, infantarias de teste, ondas A e B de teste, ponto de um inimigo, comparação de vetor com tolerância. Procure com `grep` por `func _rodar`, `func _eventos_do_tipo`, `func _lista`, `func _cavalaria_rapida`, `func _infantarias`, `func _onda_a`, `func _ponto`, `func _assert_vetor` e variantes.

Regra: um ajudante só vai para o apoio se as cópias fazem **a mesma coisa**; variante com comportamento diferente fica no arquivo dela, com um nome que diga a diferença. Nenhum teste muda de valor esperado.

## Task 2 · `Fonte`: quem causou o dano

**Arquivos:**
- Criar: `jogo/nucleo/combate/fonte.gd`
- Modificar: `jogo/nucleo/sistemas/registro.gd`, `jogo/nucleo/combate/combate.gd`, `jogo/nucleo/partida/inimigo.gd`, `unidade.gd`, `partida.gd` e os testes que usam o índice solto
- Teste: `jogo/testes/nucleo/combate/test_fonte.gd`

```gdscript
class_name Fonte extends RefCounted
## Quem causou um dano, para o registro (dano e abates por fonte).
enum Tipo { INFANTARIA, ARQUEIRO, CAVALARIA, TORRE, NENHUMA }
const QUANTIDADE := 4                       # as que contam no registro; NENHUMA não tem lugar nas listas
static func de_linha(linha: FichaUnidade.Linha) -> Tipo
static func nome(fonte: Tipo) -> String     # "infantaria", "arqueiro", "cavalaria", "torre", "nenhuma"
```

Troque o `int` solto e o sentinela `-1` por `Fonte.Tipo` (com `NENHUMA`) em todo lugar que hoje usa a fonte como índice. As listas do registro nascem com `Fonte.QUANTIDADE` posições. A linha do inimigo que matou uma unidade continua sendo `FichaUnidade.Linha` (é outro conceito: não misture com `Fonte`).

**Testes:** `de_linha` para as três linhas; `QUANTIDADE == 4`; `NENHUMA` não é índice válido das listas do registro (o registro ignora dano e abate de fonte `NENHUMA` nas listas por fonte).

## Task 3 · `Registro` lido por título

**Arquivos:**
- Modificar: `jogo/nucleo/sistemas/registro.gd` e todos os testes que leem `como_texto()` por posição de linha
- Teste: `jogo/testes/nucleo/sistemas/test_registro.gd`

```gdscript
# Registro ganha:
func linhas() -> Array                      # pares [título, valor em texto], na ordem de `como_texto()`
func valor_de(titulo: String) -> String     # o valor de uma linha pelo título; texto vazio se o título não existe
func titulos() -> PackedStringArray
```

- `como_texto()` passa a ser montado a partir de `linhas()` e devolve **exatamente** o mesmo texto de hoje.
- Fica **um** teste de texto completo (o "texto de ouro"), com todas as linhas de um registro preenchido. Todos os outros testes que hoje fatiam `como_texto()` por posição (`linhas[8]`, `slice(...)`) passam a usar `valor_de("título")`, conferindo o mesmo valor que conferiam.
- Quem soma no registro passa por função do `Registro`, não por campo solto: crie as funções de contagem que faltam (por exemplo `registrar_inimigo_criado`, `registrar_antecipacao(passos, por_toque_duplo)`, `registrar_inicio_de_onda(passo)`, `registrar_movimento_da_bandeira`, `registrar_ordem_de_movimento`, `registrar_fim(...)`) e use-as nos lugares que hoje fazem `registro.campo += …`. Os campos continuam públicos para leitura.

**Testes:** `valor_de` para cada título existente; título inexistente devolve vazio; `titulos()` na ordem; o texto de ouro; cada função de contagem nova soma no campo certo.

## Task 4 · Eventos fora da `Partida`

**Arquivos:**
- Criar: `jogo/nucleo/partida/eventos.gd`
- Modificar: `jogo/nucleo/partida/partida.gd` e os sistemas que passarem a emitir
- Teste: `jogo/testes/nucleo/partida/test_eventos.gd`

```gdscript
class_name Eventos extends RefCounted
## A lista de eventos da partida. Quem emite não precisa conhecer a `Partida`.
func _init(relogio: Relogio) -> void
func emitir(tipo: Evento.Tipo, inimigo: int = 0, rota: int = -1, valor: int = 0) -> void   # o passo é o do relógio no momento
func recolher() -> Array[Evento]            # devolve os acumulados e esvazia
```

A `Partida` cria um `Eventos` e o entrega aos sistemas que precisam emitir. `partida.recolher_eventos()` repassa para `eventos.recolher()`. Nenhum evento muda de tipo, de campos, de passo nem de ordem.

**Testes:** emitir guarda o passo do relógio; recolher devolve na ordem e esvazia; os testes de eventos que já existem na `Partida` continuam passando sem mudança.

## Task 5 · Cada regra no seu sistema

**Arquivos:**
- Criar: `jogo/nucleo/sistemas/castelo.gd`, `jogo/nucleo/sistemas/inimigos.gd`
- Modificar: `jogo/nucleo/partida/partida.gd`, `jogo/nucleo/sistemas/ondas.gd`, `economia.gd`, `tropas.gd`, `jogo/nucleo/combate/combate.gd`, `jogo/nucleo/fichas/ficha_fase.gd`
- Teste: um arquivo de teste por sistema novo, em `jogo/testes/nucleo/sistemas/`

Tire da `Partida`, uma coisa por vez, rodando a suíte a cada passo, e leve para o dono:

| O que sai da `Partida` | Vai para |
|---|---|
| Vidas do castelo, chegada do inimigo ao fim da rota (vidas tiradas, registro, evento) e as estrelas | `Castelo` (novo). Os limites das estrelas continuam vindo da ficha da fase |
| Criar inimigo (id, vida inicial, registro, evento) e mover os inimigos livres | `Inimigos` (novo). A lista de vivos continua sendo a mesma instância que `partida.inimigos` devolve |
| A etapa de mortes: inimigo morto (recompensa, registro, evento, soltar o bloqueador) e unidade morta (retorno, registro, eventos, soltar o bloqueado, tropa eliminada) | `Combate` (uma função de resolver mortes), usando `Economia`, `Registro` e `Eventos` |
| A conta de quando a renda por tempo entra | `Economia` |
| A regra de "a próxima onda venceu a espera" e a entrega das entradas do passo | `Ondas` |
| Pagar, criar, posicionar e registrar uma compra; presets | `Tropas` (ou uma classe `Compras` ao lado, se `Tropas` ficar grande demais) |
| A bandeira e os contadores dela | `Tropas` |

Ao fim, cada comando da `Partida` faz três coisas e só: confere o momento (pausa, partida encerrada), repassa para o sistema dono (que devolve a `Recusa`) e, se aceito, registra o `Comando`. E `avancar_passo` é a lista das etapas, na ordem, cada uma numa linha. `partida.gd` deve ficar com menos de 250 linhas; se não ficar, diga no relatório o que sobrou e por quê.

Corrija também o comentário de `jogo/nucleo/partida/inimigo.gd` que diz que só a `Partida` muda o inimigo.

**Testes:** para cada sistema novo, testes diretos das regras que ele recebeu (sem passar pela `Partida`), com os mesmos casos que hoje só são cobertos pela `Partida`: no `Castelo`, vidas nunca negativas, duas chegadas no mesmo passo, estrelas nos limites; em `Inimigos`, id crescente, rota inválida, onda negativa, lista de mesma instância. Os testes que já existem pela `Partida` continuam passando sem mudança de valor.

## Task 6 · Medidas de formação e de contato viram dado

**Arquivos:**
- Modificar: `jogo/nucleo/fichas/ficha_fase.gd`, `jogo/dados/fases/praia_de_troia.tres`, `jogo/testes/apoio/fabrica.gd`, `jogo/nucleo/sistemas/formacao.gd`, `tropas.gd`, `jogo/nucleo/combate/combate.gd` e os testes que usam as constantes
- Teste: `jogo/testes/dados/test_fase_praia.gd` (acrescentar)

O desenho tem como anti-objetivo número de jogo escrito no código. Estes números, hoje constantes, passam a ser campos da ficha da fase, **com os mesmos valores**:

| Campo novo em `FichaFase` | Valor | Constante que substitui |
|---|---|---|
| `espaco_entre_unidades` | 1.0 | `Formacao.ESPACO_ENTRE_UNIDADES` |
| `unidades_por_fileira` | 5 | `Formacao.UNIDADES_POR_FILEIRA` |
| `vagas_por_fileira` | 3 | `Formacao.VAGAS_POR_FILEIRA` |
| `largura_da_vaga` | 5.5 | `Formacao.LARGURA_DA_VAGA` |
| `profundidade_da_vaga` | 2.5 | `Formacao.PROFUNDIDADE_DA_VAGA` |
| `distancia_do_mesmo_ponto` | 2.5 | `Formacao.MESMO_PONTO` |
| `contato_corpo_a_corpo` | 1.0 | `Combate.CONTATO` |

`Formacao` deixa de ter funções estáticas com constantes e passa a ser criada a partir da ficha da fase (`Formacao.new(fase)`), com as mesmas funções. A `Fabrica.fase_de_teste()` e a praia ganham esses campos com os valores da tabela. O tamanho da tropa (2 a 10) e o dano mínimo continuam como constantes: são regra escrita do GDD.

**Testes:** os da `Formacao`, das vagas, dos lugares e do combate continuam com os mesmos valores, só construindo a `Formacao` pela fase de teste. Dados: a praia tem os sete campos com os valores da tabela. Um teste novo prova que o dado manda: com `largura_da_vaga = 8` na fase de teste, a âncora da vaga 1 fica a 8 u, não a 5,5.

## Task 7 · O desenho registra as exceções

**Arquivos:** `docs/superpowers/specs/2026-12-04-marco-1-nucleo-design.md`

Na seção 1, depois da regra "`telas/` não muda estado por conta própria", acrescente: "Duas exceções, as duas da tela: o modo de carga cria inimigos direto (`criar_inimigo`), porque existe só para medir desempenho e não é partida de verdade; e a tela recolhe os eventos a cada quadro para a lista não crescer." E na lista de pastas da seção 1, acrescente os sistemas novos (`castelo`, `inimigos`) na linha de `sistemas/`.

Só documento: um commit próprio.
