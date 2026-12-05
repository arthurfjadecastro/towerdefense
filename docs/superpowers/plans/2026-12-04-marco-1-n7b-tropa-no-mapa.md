# Marco 1 · N7b · Tropa no mapa: bandeira, movimento em bloco e ponto de defesa (#94) · Plano

> História do núcleo da pilha do Marco 1 (épico #57). Decisões marcadas [C] são do construtor.

**Goal:** a tropa comprada sai do portão e anda até a bandeira; o jogador move a bandeira e manda qualquer tropa para outro ponto das rotas ou do castelo; a tropa anda em bloco único e fica no seu ponto de defesa (GDD §5.2 e §5.3; D5). Ainda sem fileiras (N7c), sem combate (N8) e sem tela (T3 e T4).

**Architecture:** a posição e o ponto de defesa de cada tropa são `Posicao` do mapa lógico, e o andar é o `Mapa.andar` que já existe. O sistema `Tropas` ganha a etapa de movimento; `Partida` guarda a bandeira, valida os comandos e chama a etapa na ordem do passo.

**Spec:** `docs/superpowers/specs/2026-12-04-marco-1-nucleo-design.md`, seções 4, 5, 6 e 8; GDD §5.2 e §5.3; decisões D5 e D6.

## Global Constraints

- TDD: teste visto falhando antes do código. Suíte: `bash .github/scripts/rodar-testes-do-jogo.sh`, código 0, sem `SCRIPT ERROR`.
- `jogo/nucleo/` é código puro. A regra de movimento das tropas fica no sistema `Tropas`; `Partida` só coordena.
- Velocidade em unidades de mapa por segundo: `ficha.velocidade × fase.velocidade_base`; por passo, multiplicada por `Relogio.DURACAO_DO_PASSO`.
- Testes de regra criam fichas pela `Fabrica` (fase de teste: portão em (0,0), raio do castelo 5, rota 0 de (0,-25) a (0,-5), rota 1 de (-25,0) a (-5,0), `velocidade_base` 1).
- Comandos aceitos entram em `partida.comandos`; recusados não mudam nada.
- Commits citam `#94`.

## Review Focus

- Toque fora das rotas e do castelo: o destino é o ponto válido mais próximo (o `Mapa.posicao_mais_proxima` já faz).
- Nova ordem no meio do caminho: a tropa parte de onde está, sem voltar ao ponto antigo.
- Mover a bandeira não mexe nas tropas que já existem: só as próximas compras vão para o lugar novo.
- A tropa nunca passa do destino e para exatamente nele.
- Tropa mista anda na velocidade da unidade mais lenta.

---

## Task 1 · A bandeira

**Arquivos:**
- Modificar: `jogo/nucleo/partida/partida.gd`, `jogo/nucleo/sistemas/registro.gd`
- Teste: `jogo/testes/nucleo/partida/test_partida_bandeira.gd`, `test_registro.gd` (acrescentar)

```gdscript
# Partida ganha:
var bandeira: Posicao                                   # começa no portão (D5)
func mover_bandeira(ponto: Vector2) -> StringName       # devolve uma Recusa

# Registro ganha:
var movimentos_da_bandeira: int
var ordens_de_movimento: int                            # preenchido na Task 3
```

**Regras** (GDD §5.2, D5): há uma única bandeira; ela começa no portão (`Posicao.no_castelo(mapa.portao)`), não pode ser removida, só movida. `mover_bandeira(ponto)` recusa com `PARTIDA_ENCERRADA` e `PAUSA`, nessa ordem; aceito, a bandeira passa a ser `mapa.posicao_mais_proxima(ponto)`, o registro soma e entra o comando `mover_bandeira` com `dados = { "x": ponto.x, "y": ponto.y }` (o ponto pedido, não o ajustado).

`Registro.como_texto()` ganha, no fim, as linhas:

```
movimentos da bandeira: 2
ordens de movimento: 5
```

**Testes:** bandeira nova no portão; `mover_bandeira(Vector2(2, -15))` → rota 0, s = 10; `mover_bandeira(Vector2(1, 1))` → no castelo, ponto (1,1); ponto longe de tudo `(-40, 3)` → rota 1, s = 0; em pausa tática → `PAUSA` e a bandeira não muda; depois de `desistir()` → `PARTIDA_ENCERRADA`; o comando guarda `x` e `y`; o registro conta; `como_texto()` com as duas linhas.

## Task 2 · A tropa nasce no portão e anda até a bandeira

**Arquivos:**
- Modificar: `jogo/nucleo/partida/tropa.gd`, `jogo/nucleo/sistemas/tropas.gd`, `jogo/nucleo/partida/partida.gd`, `evento.gd`
- Teste: `jogo/testes/nucleo/sistemas/test_tropas.gd` (acrescentar), `jogo/testes/nucleo/partida/test_partida_movimento.gd`

```gdscript
# Tropa ganha:
var ponto_de_defesa: Posicao          # para onde a tropa foi mandada; depois de cada combate ela volta para cá
func velocidade() -> float            # a menor `ficha.velocidade` entre as unidades (bloco único)

# Tropas ganha:
func mover(mapa: Mapa, velocidade_base: float) -> Array[Tropa]   # um passo de movimento; devolve as que chegaram neste passo
func esta_no_ponto(tropa: Tropa, mapa: Mapa) -> bool

# Evento.Tipo ganha: TROPA_CHEGOU (valor = id da tropa)
```

**Regras:**

- Ao ser comprada (por montagem, Repetir ou preset), a tropa nasce no portão com `ponto_de_defesa` = cópia da bandeira **naquele momento**.
- **Etapa de movimento das tropas** no passo, logo depois do movimento dos inimigos: cada tropa que não está no ponto de defesa anda `velocidade() × velocidade_base × DURACAO_DO_PASSO` pelo `mapa.andar(posicao, ponto_de_defesa, distancia)`. Quando chega (distância a pé até o ponto ≤ 0,000001), a posição passa a ser uma cópia do ponto e sai um `TROPA_CHEGOU`, uma vez só por chegada.
- A tropa parada no ponto não gera evento nem muda de posição.
- Tropa comprada com a bandeira no portão já nasce no ponto: não anda e não emite `TROPA_CHEGOU`.

**Testes:**

- `Tropa.velocidade()`: só infantaria (1,0) → 1,0; infantaria e cavalaria (1,6) → 1,0; só cavalaria → 1,6.
- Bandeira no portão: comprar tropa, rodar 100 passos → continua no portão, nenhum `TROPA_CHEGOU`.
- Bandeira em rota 0, s = 10 (10 u do fim da rota, e o fim fica a 5 u do portão: 15 u a pé): comprar 2 infantarias; depois de 1 passo a tropa andou 0,05 (distância a pé até o ponto = 14,95); ela chega no 300º passo, com `TROPA_CHEGOU` de `valor` = id dela, e depois disso não anda mais nem emite outro evento.
- A mesma compra com 2 cavalarias (1,6) chega no 188º passo (15 ÷ 0,08 = 187,5).
- Tropa mista de infantaria e cavalaria chega no 300º passo.
- Mover a bandeira depois da compra não muda o `ponto_de_defesa` da tropa já comprada; a tropa seguinte vai para a bandeira nova.
- A tropa passa do castelo para a rota: no meio do caminho (depois de 60 passos, 3 u andados) a posição ainda é do tipo castelo; depois de 120 passos (6 u) já está na rota 0.
- Com a partida encerrada, as tropas param (o passo não roda).

## Task 3 · Mandar a tropa para outro ponto

**Arquivos:**
- Modificar: `jogo/nucleo/partida/partida.gd`, `recusa.gd`
- Teste: `jogo/testes/nucleo/partida/test_partida_movimento.gd` (acrescentar)

```gdscript
# Partida ganha:
func mover_tropa(id_da_tropa: int, ponto: Vector2) -> StringName
# Recusa ganha: TROPA_INEXISTENTE := &"tropa_inexistente"
```

**Regras** (GDD §5.3): `mover_tropa` recusa, nesta ordem, com `PARTIDA_ENCERRADA`, `PAUSA` e `TROPA_INEXISTENTE`. Aceito: o `ponto_de_defesa` da tropa passa a ser `mapa.posicao_mais_proxima(ponto)`, o registro soma em `ordens_de_movimento` e entra o comando `mover_tropa` com `dados = { "tropa": id, "x": ponto.x, "y": ponto.y }`. A tropa passa a andar para lá a partir de onde está. Controle coletivo: não existe ordem para uma unidade só.

**Testes:**

- Tropa parada no portão; `mover_tropa(1, Vector2(-15, 0))` (rota 1, s = 10; 15 u a pé) → aceito; chega no 300º passo com `TROPA_CHEGOU`.
- De uma rota para outra: tropa parada em rota 0, s = 10; `mover_tropa` para rota 1, s = 10 → distância a pé `10 + 7,0711 + 10` = 27,0711; depois de 200 passos (10 u) ela está no fim da rota 0 ou já no castelo; chega no 542º passo.
- Nova ordem no meio do caminho: a caminho de rota 0, s = 10, depois de 100 passos (5 u, está na borda do castelo), `mover_tropa` para o portão → volta e chega em 100 passos, sem passar pelo ponto antigo.
- Ordem para o ponto onde a tropa já está: aceito, nenhum movimento e nenhum `TROPA_CHEGOU`.
- Toque fora do mapa `(40, -40)`: o ponto de defesa é o ponto válido mais próximo (`mapa.posicao_mais_proxima`).
- `mover_tropa(99, …)` → `TROPA_INEXISTENTE`; em pausa tática → `PAUSA`; nada muda nos dois casos.
- O comando guarda a tropa e o ponto pedido; o registro conta as ordens aceitas.
- Duas tropas mandadas para o mesmo ponto chegam as duas (ficam sobrepostas nesta história; as fileiras são a N7c).
- Partida roteirizada (acrescentar a `test_partida_roteirizada.gd`): comprar uma tropa no passo 0, mover a bandeira no passo 10, comprar outra no passo 20, mover a primeira no passo 50; rodando duas vezes, `registro.como_texto()` e `comandos_como_texto()` são idênticos, e as posições finais das duas tropas também.
