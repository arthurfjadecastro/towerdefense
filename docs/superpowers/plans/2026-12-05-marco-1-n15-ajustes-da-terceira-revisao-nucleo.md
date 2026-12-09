# Marco 1 · N15 · Ajustes da terceira revisão, no núcleo (#151) · Plano

> História do núcleo da pilha do Marco 1 (épico #57). Sai da terceira revisão em dois eixos (regras e padrões) feita sobre tudo o que entrou entre a reorganização do núcleo e a retirada. **Nenhuma regra de jogo muda**: é arrumação de estrutura, corte de trabalho repetido a cada passo e algumas consultas novas para a tela parar de refazer regra. A lista completa dos achados está em `.superpowers/sdd/marco-1/lote3-padroes-achados.md` e `lote3-regras-achados.md` (leia os dois).

**Goal:** o combate com fronteiras claras entre as classes, sem regra repetida em vários lugares, mais leve por passo, e com as consultas que a tela precisa.

**Architecture:** refatoração guiada pelos testes que já existem (1209): eles e as âncoras das partidas inteiras têm de passar **sem mudança de valor**. Código novo (consultas e classes extraídas) entra com teste próprio.

**Spec:** `docs/superpowers/specs/2026-12-04-marco-1-nucleo-design.md`, seções 1, 5, 6 e 7.

## Global Constraints

- Nenhuma mudança de comportamento: todos os testes passam sem mudar valor esperado. Se um teste precisar mudar de **forma** (uma função mudou de lugar ou de assinatura), a asserção e o valor ficam iguais; diga no relatório. Se algum valor mudar, pare e relate: é defeito da refatoração.
- Antes de começar, grave o registro e os comandos (`como_texto`) das partidas inteiras (roteirizadas e da praia) num arquivo fora do repositório; no fim, compare byte a byte.
- Um commit por item, pequeno, com a suíte verde em cada um. Commits citam `#151`.
- `jogo/nucleo/` puro; dependência fixa no construtor, o que muda por chamada vai por parâmetro; listas em ordem fixa; dicionário só para consulta.
- Meça os oito testes de carga antes e depois (3 execuções) e ponha a tabela no relatório. Nenhum pode piorar mais que a variação normal; os casos "sem tropas" e "ninguém ao alcance" devem melhorar.
- Não mexa em `jogo/telas/` além do mínimo para compilar (por exemplo, uma chamada que mudou de nome). A tela é a história seguinte.

## Review Focus

- As âncoras das partidas inteiras idênticas antes e depois.
- Nenhuma classe nova que só repassa chamadas (intermediário sem regra).
- Depois da mudança, cada regra em um lugar só: quem pode ser alvo de quem; em contato; alcance a pé; vínculo de bloqueio.
- Índices do passo: nenhum caminho usa índice velho depois de uma morte ou criação.
- As consultas novas para a tela devolvem exatamente o que os comandos fariam (a recusa mostrada é a recusa do comando).

---

## Task 1 · Dano do passo e índices do passo sem ciclo

- Extrair `DanoDoPasso` (em `jogo/nucleo/combate/`): o acúmulo de golpes do passo (`Golpe`, o que hoje é `_em_inimigos` e `_em_unidades`, `somar_dano*`) e a aplicação. A `Partida` o cria e o injeta em `Combate` e em `Projeteis` no construtor. `Projeteis` deixa de receber o `Combate`.
- `IndicesDoPasso`: a `Partida` (ou o `Combate`, numa função única chamada pela `Partida`) monta os índices no começo das etapas de combate do passo e de novo depois das mortes, e quem precisa os recebe por parâmetro. Sai a flag `valem` e a remontagem sob demanda.

**Testes:** os que existem, sem mudar valor; um teste novo de `DanoDoPasso` sozinho (dois danos no mesmo alvo somam; a fonte do último vale para o abate; aplicar esvazia).

## Task 2 · Cada regra num lugar só

- **Quem pode ser alvo e o pré-filtro do círculo:** métodos em `MedidasDoPasso.Grupo` (por exemplo `longe_de(ponto, limite) -> bool`, `tem_viva_no_raio(ponto, raio) -> bool`, `mais_proxima_no_raio(...)`), usados por `Presas`, `Arqueiros` e `Retirada`. Ninguém fora do `Grupo` mexe em `centro` e `espalhamento`.
- **Em contato:** uma função só (`contato_corpo_a_corpo + folga`), usada por `Combate`, `Arqueiros` e `Retirada`.
- **Alcance a pé:** uma implementação só (com o guardado do passo como detalhe dela); a estática `alcanca()` e a versão com cache viram uma.
- **Vínculo de bloqueio:** `bloquear(inimigo, unidade)` e `soltar(...)` num lugar só, que escrevem `unidade.alvo`, `inimigo.bloqueador` e avisam `Passagens`; as três funções que hoje escrevem a tripla passam a chamar.
- **Corpo a corpo:** `FichaUnidade.e_corpo_a_corpo() -> bool`, usada onde hoje há `bloqueio >= 1` ou `not a_distancia` para dizer a mesma coisa (confira caso a caso se é mesmo a mesma coisa; onde não for, deixe e diga).
- **Maior raio** de quem atira e de corpo a corpo: guardado no `Grupo` (e exposto por `Tropa.alcance_de_quem_atira()` e `Tropa.alcance_do_corpo_a_corpo()`, ver Task 4).
- `Combate.soltar_bloqueador` vira privado se só o `Combate` o usa. `mover_unidades` (que é formação) sai do `Combate` para onde mora a formação, se couber sem ciclo; se não couber, deixe e diga por quê.
- `decidir_bloqueios`: as fases ficam como funções nomeadas chamadas em sequência, uma por linha, para a ordem ser lida no código e não no comentário.

## Task 3 · Menos trabalho por passo

- `decidir_bloqueios` sai cedo quando não há tropa em campo (e as etapas de presa, mira e retirada também não montam nada sem necessidade).
- `Ondas.entradas_de`: saída antecipada quando a menor `passo` da fila é maior que o passo atual; sem reconstruir nem ordenar a fila à toa.
- **Ponto do inimigo uma vez por passo:** `inimigo.ponto` guardado por quem move o inimigo (`Inimigos.mover`, `Presas.mover`, e na criação); `Mapa.ponto_do` vira leitura desse campo (ou some, se todos lerem o campo). Confira que ninguém lê o ponto antes de ele ser atualizado no passo.
- Alocações por passo: `IndicesDoPasso` e os dicionários do `DanoDoPasso` reaproveitados com `clear()`; `Torres._atualizar_mira` sem contêiner novo por torre por passo; `Retirada.podar` não cria nada quando nenhuma tropa tem lista; `Projeteis.avancar` não devolve lista que ninguém usa.
- `Projetil` passa a guardar o **ponto atual do alvo** (atualizado em `Projeteis.avancar`), para a tela desenhar a flecha sem montar índice de inimigos e unidades a cada quadro.

## Task 4 · Consultas para a tela

Tudo com teste, e cada uma devolvendo o mesmo que o comando correspondente faria:

```gdscript
# Partida:
func em_curso() -> bool
## Começa a primeira onda ou antecipa a próxima, conforme o momento. `origem`: &"botao" ou &"toque_duplo".
func pedir_onda(origem: StringName = &"botao") -> StringName
## A recusa que `pedir_onda` daria agora, sem fazer nada (a tela usa para o rótulo do botão).
func recusa_de_pedir_onda() -> StringName

# Torres (repassadas pela Partida, se o padrão for esse):
func recusa_de_construir(indice: int) -> StringName
func recusa_de_evoluir(indice: int, era: int) -> StringName

# Tropa (ou Tropas):
func alcance_de_quem_atira() -> float        # 0 se não tem quem atire
func alcance_do_corpo_a_corpo() -> float     # 0 se não tem corpo a corpo
## Onde o raio dela é medido agora: o ponto de defesa quando está parada nele; a posição atual quando anda ou luta no caminho.
func centro_do_alcance(mapa: Mapa) -> Vector2
## &"parada", &"andando", &"lutando_no_caminho" ou &"recuando".
func situacao() -> StringName

# Composicao:
## Por que mais uma unidade desta ficha não entra: &"" (entra), &"cheia" ou &"sem_saldo".
static func motivo_de_nao_caber(unidades: Array[FichaUnidade], ficha: FichaUnidade, saldo: int) -> StringName
```

- `construir_torre` e `evoluir_torre` passam a usar as mesmas funções de recusa (uma regra, um lugar).
- `Composicao.cabe` continua existindo e passa a ser `motivo_de_nao_caber(...) == &""`.

## Task 5 · Textos do desenho

No desenho (`docs/superpowers/specs/2026-12-04-marco-1-nucleo-design.md`), commit próprio: tirar as marcas `[P] (#105)` das três regras de bloqueio (decididas); onde diz "ao lado; cheio o lado, atrás", alinhar com o GDD §5.4 ("ao lado, acima ou abaixo, em fileiras") sem mudar a regra; atualizar a descrição das classes do combate para a estrutura nova; na tabela "O que depende do John", acrescentar os pedidos abertos #142, #143, #145, #146, #147, #148 e #149 com a opção que o jogo segue. No código, tirar o comentário `[P, #65]` de `torres.gd`.
