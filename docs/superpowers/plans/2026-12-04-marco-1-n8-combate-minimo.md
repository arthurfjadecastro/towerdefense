# Marco 1 · N8 · Combate mínimo: raios, bloqueio, golpes e mortes (#96) · Plano

> História do núcleo da pilha do Marco 1 (épico #57). É a **etapa mínima** do combate que o GDD §2.6 pede antes da completa: um bloqueador por inimigo. Decisões marcadas [C] são do construtor; regras marcadas [P] são proposta aguardando o John.

**Goal:** tropas paradas no ponto de defesa bloqueiam os inimigos que entram no raio delas, uma unidade por inimigo; bloqueador e bloqueado trocam golpes pelo intervalo de cada um, com a fórmula de dano; quem zera a vida morre; inimigo morto dá recompensa, unidade morta devolve 15% do custo; o inimigo que não encontra unidade livre segue a rota. Sem herança de bloqueio, sem ajuda entre unidades, sem arqueiros e sem retirada (histórias N9a, N9b e N9c). Sem tela.

**Architecture:** um sistema puro `Combate` em `jogo/nucleo/combate/`, chamado pela `Partida` em três momentos do passo: decidir bloqueios, mover as unidades, trocar golpes. Ele lê o `Mapa`, as tropas e os inimigos, e só altera o que é de combate (alvo, bloqueador, espera, vida, posição da unidade). Recompensa e retorno passam pela `Economia`; contagens passam pelo `Registro`. A `Partida` continua só coordenando a ordem.

**Spec:** `docs/superpowers/specs/2026-12-04-marco-1-nucleo-design.md`, seções 6 e 7; GDD §4.4, §5.6, §11.1, §11.2, §11.3 (só o primeiro item), §11.5 (o item do intervalo), §11.6 e §11.7; pedido #64.

## Global Constraints

- TDD: teste visto falhando antes do código. Suíte: `bash .github/scripts/rodar-testes-do-jogo.sh`, código 0, sem `SCRIPT ERROR`.
- `jogo/nucleo/` é código puro. A regra do combate fica em `Combate`; `Partida` só chama na ordem.
- Dano sempre por `Dano.por_golpe(ataque, defesa)`. Nenhum número de balanceamento no código: vida, ataque, defesa, intervalo, raio, velocidade e bloqueio vêm das fichas; o retorno vem da fase.
- Tempo em passos: o intervalo vira `Relogio.passos_de(ficha.intervalo)`.
- Listas percorridas em ordem fixa (a que este plano diz); o dano de um passo é **somado primeiro e aplicado depois**.
- Testes de regra usam a `Fabrica` (fase de teste: rota 0 reta de (0,-25) a (0,-5); `infantaria()` e `inimigo()` com vida 100, ataque 10, defesa 0, intervalo 1 s, raio 3, velocidade 1; `arqueiro()` com bloqueio 0). Para pôr uma tropa parada num ponto sem esperar a caminhada, o teste pode criar a tropa pelo sistema `Tropas`, definir o ponto e igualar `tropa.posicao` ao ponto; crie um ajudante para isso no arquivo de apoio.
- Os testes das histórias anteriores continuam passando sem mudança de valor.
- Commits citam `#96`.

## Review Focus

- Dois que se matam no mesmo passo morrem os dois, e as duas recompensas (abate e retorno) são pagas.
- A unidade que mata o alvo antes de o intervalo acabar não ganha golpe grátis no alvo seguinte: a espera continua contando.
- O inimigo bloqueado não anda nem chega ao castelo; solto, volta a andar.
- Inimigo ao alcance de duas tropas é bloqueado por uma unidade só.
- Tropa que perde todas as unidades some, e a vaga dela fica livre.
- Nada depende da ordem de um dicionário: mesma partida, mesmo resultado.

---

## Task 1 · Estado de combate e posição das unidades

**Arquivos:**
- Modificar: `jogo/nucleo/partida/unidade.gd`, `jogo/nucleo/partida/inimigo.gd`
- Criar: `jogo/nucleo/combate/combate.gd`
- Modificar: `jogo/nucleo/partida/partida.gd`, `jogo/testes/apoio/fabrica.gd` (ou um arquivo de apoio novo)
- Teste: `jogo/testes/nucleo/combate/test_unidades_no_lugar.gd`

```gdscript
# Unidade ganha:
var pos: Vector2            # onde a unidade está no mapa
var alvo: int               # id do inimigo que ela bloqueia e ataca; 0 = nenhum
var espera: int             # passos até poder golpear de novo; 0 = pode

# Inimigo ganha:
var bloqueador: int         # id da unidade que o bloqueia; 0 = livre
var espera: int

class_name Combate extends RefCounted
const CONTATO := 1.0        # corpo a corpo bate a até 1 u do alvo [C]
func _init(mapa: Mapa, fase: FichaFase) -> void
func mover_unidades(tropas: Tropas, inimigos: Array[Inimigo]) -> void
```

**Regras:**

- A unidade nasce com `pos` no lugar dela no bloco (`Tropas.lugares`), no portão.
- **Movimento da unidade** (um passo): se tem alvo, anda em linha reta para o ponto do inimigo e para quando a distância fica ≤ `CONTATO`; se não tem alvo, anda em linha reta para o seu lugar no bloco e para nele. Velocidade: `ficha.velocidade × fase.velocidade_base × DURACAO_DO_PASSO` por passo, sem passar do destino.
- O ponto do inimigo é `mapa.rotas[rota].ponto_em(s)`.
- Com a tropa andando, as unidades acompanham o bloco (o lugar anda junto com a tropa, e a unidade é pelo menos tão rápida quanto a tropa).
- Na `Partida`, este movimento vem depois do movimento dos inimigos e das tropas.

**Testes:** unidades de uma tropa recém-comprada estão nos lugares do bloco no portão; tropa mandada para rota 0, s = 10: a cada passo cada unidade está no seu lugar em volta da posição atual da tropa (tolerância 0,001), e na chegada estão em (0.5,-15) e (-0.5,-15); uma unidade tirada do lugar à mão (`unidade.pos = Vector2(3, -15)`) volta 0,05 por passo e para exatamente no lugar.

## Task 2 · Bloqueio

**Arquivos:**
- Modificar: `jogo/nucleo/combate/combate.gd`, `jogo/nucleo/partida/partida.gd`
- Teste: `jogo/testes/nucleo/combate/test_bloqueio.gd`

```gdscript
# Combate ganha:
func decidir_bloqueios(tropas: Tropas, inimigos: Array[Inimigo]) -> void
func ao_alcance(tropa: Tropa, unidade: Unidade, inimigo: Inimigo) -> bool
```

**Regras** (GDD §5.6, §11.1, §11.2 e §11.3):

- **Alcance:** o inimigo está ao alcance de uma unidade quando a **distância a pé** entre o **ponto de defesa da tropa** e a posição do inimigo na rota é ≤ `ficha.raio` da unidade. O raio parte do ponto de defesa, não de onde a unidade está [C]; por isso a tropa na vaga do lado bloqueia igual à do meio (GDD §5.4).
- **Quem pode bloquear:** unidade viva, com `ficha.bloqueio ≥ 1`, sem alvo, de tropa **parada no ponto de defesa**. Tropa andando não começa bloqueio nesta história [C]; a regra do GDD §5.3 ("no caminho, para e luta") entra na N9c.
- **Ordem:** os inimigos livres são vistos do mais avançado para o menos (menor distância até o fim da própria rota; empate, menor id). Para cada um, entre as unidades que podem bloquear e o têm ao alcance, fica a mais próxima em linha reta da posição atual dela; empate, menor id [C].
- **Efeito:** `unidade.alvo = inimigo.id` e `inimigo.bloqueador = unidade.id`. O inimigo bloqueado **para de andar no mesmo passo**, mesmo com o bloqueador ainda a caminho (GDD §11.3: bloqueio garantido). A `Partida` não move inimigo com bloqueador.
- **Excedente:** inimigo sem unidade livre ao alcance segue a rota (GDD §5.6) [P, #64].
- Uma unidade bloqueia um inimigo por vez nesta história (todas as fichas do Marco 1 têm bloqueio 1 ou 0).
- A etapa de bloqueio vem antes do movimento.

**Testes** (tropa de 2 infantarias parada em rota 0, s = 10, salvo indicação; inimigo criado em rota 0, s = 0):

- Sem tropa nenhuma, o inimigo chega ao castelo no passo de sempre (400ª chamada).
- O inimigo anda livre até a distância a pé ao ponto ficar ≤ 3 (s ≥ 7): fica bloqueado nesse passo, e nos 50 passos seguintes o `s` dele não muda.
- O bloqueador é a unidade mais próxima; com as duas à mesma distância, a de menor id.
- Com 3 inimigos seguidos (criados com 20 passos de diferença) e 2 infantarias: os dois primeiros são bloqueados, cada um por uma unidade; o terceiro passa pelos dois e continua andando.
- Tropa de 2 arqueiros (bloqueio 0): ninguém é bloqueado; o inimigo chega ao castelo.
- Tropa andando (mandada para outro ponto, no meio do caminho): não bloqueia o inimigo que passa por ela.
- Alcance a pé, do ponto de defesa: tropa no castelo em (0,-4) bloqueia o inimigo da rota 0 quando ele chega a s = 18 (faltam 2 u de rota e 1 u de castelo); tropa no castelo em (-4,0) não bloqueia o inimigo da rota 0 (a pé são mais de 3 u).
- Tropa na vaga 1 (deslocada 5,5 u para o lado) bloqueia igual à da vaga 0.
- Inimigo ao alcance de duas tropas (pontos em s = 10 e s = 12): fica com um bloqueador só.
- Dois inimigos ao alcance no mesmo passo e duas unidades livres: o mais avançado escolhe primeiro.
- Unidade com alvo anda até ficar a ≤ 1 u do inimigo e para; o inimigo não se mexe nesse tempo.

## Task 3 · Golpes, mortes, recompensa e retorno

**Arquivos:**
- Modificar: `jogo/nucleo/combate/combate.gd`, `jogo/nucleo/partida/partida.gd`, `evento.gd`, `jogo/nucleo/sistemas/tropas.gd`, `economia.gd`, `registro.gd`
- Teste: `jogo/testes/nucleo/combate/test_golpes.gd`, `test_registro.gd` (acrescentar)

```gdscript
# Combate ganha:
func trocar_golpes(tropas: Tropas, inimigos: Array[Inimigo]) -> void   # soma o dano do passo e aplica no fim

# Evento.Tipo ganha: UNIDADE_MORREU (valor = id da unidade), TROPA_ELIMINADA (valor = id da tropa)

# Registro ganha (as listas por fonte têm 4 posições: infantaria, arqueiro, cavalaria, torre; as por linha têm 3):
var dano_por_fonte: Array[float]
var abates_por_fonte: Array[int]
var unidades_perdidas_por_linha: Array[int]
var unidades_perdidas_por_linha_do_inimigo: Array[int]   # quem deu o golpe que matou a unidade
```

**Regras** (GDD §11.2, §11.5, §11.6 e §11.7; §4.4):

- **Espera:** a de toda unidade e de todo inimigo diminui 1 por passo até 0, em combate ou fora dele. O intervalo é estado de quem bate (GDD §11.5).
- **Golpe da unidade:** tem alvo, está a ≤ `CONTATO` dele e `espera == 0` → causa `Dano.por_golpe(ataque, defesa do inimigo)` e a espera volta a `passos_de(intervalo)`. Todo golpe acerta (GDD §11.7).
- **Golpe do inimigo:** tem bloqueador, o bloqueador está a ≤ `CONTATO` e `espera == 0` → golpeia o bloqueador do mesmo jeito. Antes do contato ninguém bate.
- **Aplicação:** os golpes do passo são somados por alvo e descontados da vida só depois de todos baterem.
- **Morte de inimigo** (vida ≤ 0): é a etapa de mortes que já existe (recompensa de abate, `INIMIGO_MORREU`, registro). A unidade que o bloqueava fica sem alvo e volta para o lugar. O abate conta para a linha da unidade que deu o **último** golpe.
- **Morte de unidade** (vida ≤ 0): sai de `tropa.unidades`; a economia recebe o retorno, `Economia.parte_de(ficha.custo_comida, fase.retorno_por_unidade_morta)`, na hora (GDD §4.4); sai `UNIDADE_MORREU`; o registro soma em `unidades_perdidas_por_linha`, em `unidades_perdidas_por_linha_do_inimigo` (a linha do inimigo que a matou) e em `comida_por_retorno`. O inimigo que ela bloqueava fica livre e, se ninguém o bloquear na etapa de bloqueio seguinte, volta a andar.
- **Tropa sem unidades:** sai de `tropas.em_campo` e sai `TROPA_ELIMINADA`. A vaga dela fica livre. Não há reforço (GDD §5.1).
- **Ordem do passo na `Partida`:** ondas; renda; bloqueio; movimento (inimigos livres, tropas, unidades); golpes; mortes (inimigos, depois unidades); castelo; fim de fase; `contar_passo`.
- `Registro.como_texto()` ganha, no fim, as linhas (dano com uma casa decimal, ponto como separador):

```
dano por fonte: 240.0, 0.0, 0.0, 0.0
abates por fonte: 2, 0, 0, 0
unidades perdidas por linha: 1, 0, 0
unidades perdidas por linha do inimigo: 1, 0, 0
```

**Testes** (tropa de 2 infantarias parada em rota 0, s = 10; inimigo da `Fabrica`):

- Ninguém perde vida antes do contato.
- No passo em que a unidade entra em contato, os dois batem: inimigo com 90 e unidade com 90. Nos 19 passos seguintes nada muda; no 20º, 80 e 80.
- Com a infantaria de ataque 25 (ficha de teste própria): o inimigo morre no 4º golpe, 60 passos depois do primeiro; a unidade fica com 60 de vida (levou 4 golpes, o último no mesmo passo em que matou); a Comida sobe 15 e o Ouro 8; `abates_por_fonte == [1, 0, 0, 0]`; `dano_por_fonte[0]` é 100 (o que foi de fato descontado: 25 × 4).
- Duelo igual (100 contra 100, 10 contra 10): os dois morrem no mesmo passo, no 10º golpe. A unidade sai da tropa (sobra 1), o inimigo sai da lista, a recompensa do abate entra e o retorno entra (`parte_de(70, 0.15)` = 11), com `UNIDADE_MORREU` e `INIMIGO_MORREU` no mesmo passo.
- Depois que o alvo morre, a unidade volta para o lugar dela no bloco e fica livre para o próximo inimigo.
- Espera não zera com a troca de alvo: a unidade de ataque 25 mata o primeiro inimigo; um segundo inimigo já ao alcance é bloqueado no passo seguinte; ela só bate nele quando a espera dela chega a 0 (20 passos depois do último golpe), não no primeiro passo de contato.
- Unidade morta solta o inimigo: com um inimigo forte (ataque 100) contra tropa de 2 infantarias, a primeira morre no 1º golpe; no passo seguinte a segunda (livre e com o inimigo ao alcance) passa a bloqueá-lo, e o inimigo não andou.
- Tropa eliminada: com o mesmo inimigo forte e vida alta (1000), as duas infantarias morrem; a tropa sai de `tropas.em_campo`, sai `TROPA_ELIMINADA`, o inimigo volta a andar e chega ao castelo; uma tropa nova mandada para o mesmo ponto recebe a vaga 0.
- Retorno e registro de perda: `comida_por_retorno` soma 11 por infantaria morta; `unidades_perdidas_por_linha == [2, 0, 0]`; `unidades_perdidas_por_linha_do_inimigo == [2, 0, 0]`.
- Inimigo bloqueado nunca chega ao castelo: com um inimigo de vida 10000 e ataque 1 bloqueado, 2000 passos depois as vidas do castelo continuam 20.
- Defesa entra na conta: inimigo com defesa 100 leva 5 por golpe da infantaria de ataque 10.
- `como_texto()` com as quatro linhas novas, no formato acima.
- Partida roteirizada (acrescentar a `test_partida_roteirizada.gd`, com a `Fabrica`): fase com duas ondas, compra de duas tropas, bandeira numa rota e uma ordem de movimento; rodando duas vezes até o fim, `registro.como_texto()`, `comandos_como_texto()` e a vida de cada unidade viva são idênticos.
- Partida na praia com defesa (acrescentar a `jogo/testes/dados/test_partida_na_praia.gd`): comprar o preset "Médio recurso" duas vezes com a bandeira no meio da rota do centro e chamar a primeira onda; rodar 1500 passos; conferir só que nenhum erro acontece, que houve abates (`registro.abates > 0`) e que duas execuções dão o mesmo `registro.como_texto()`.
