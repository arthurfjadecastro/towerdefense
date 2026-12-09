# Marco 1 · N8b · Ajustes de regra da segunda revisão (#106) · Plano

> História de ajuste da pilha do Marco 1 (épico #57), nascida da segunda revisão em dois eixos (regras e padrões), que cobriu economia, tropas, fileiras e combate mínimo. Decisões marcadas [C] são do construtor; regras marcadas [P] são proposta aguardando o John.

**Goal:** uma ordem do jogador encerra o combate da tropa (GDD §11.2); salvar preset deixa de valer em pausa (D6); e o desenho passa a dizer, com a marca certa, as decisões de bloqueio que a revisão achou não ditas.

**Spec:** GDD §5.3, §11.2 e §11.5; `docs/MVP_ESCOPO.md` decisão D6; `docs/superpowers/specs/2026-12-04-marco-1-nucleo-design.md`, seções 5 e 7; pedidos #66 e #105.

## Global Constraints

- TDD: teste visto falhando antes do código. Suíte: `bash .github/scripts/rodar-testes-do-jogo.sh`, código 0, sem `SCRIPT ERROR`.
- `jogo/nucleo/` é código puro. A regra de soltar os vínculos fica no `Combate`; `Partida` só chama.
- Testes de regra usam a `Fabrica`. Passos exatos calculados à mão, com a conta no comentário.
- Os testes das histórias anteriores continuam passando; os que mudam de valor por causa destas regras são atualizados dizendo por quê.
- Commits citam `#106`.

## Review Focus

- Depois da ordem, nenhuma unidade da tropa tem alvo e nenhum inimigo tem bloqueador dessa tropa.
- O inimigo solto volta a andar no passo seguinte, a não ser que outra tropa parada o bloqueie.
- A espera (intervalo) de quem estava lutando continua contando: a ordem não zera nem dá golpe grátis.
- Ordem recusada (pausa, tropa inexistente) não solta ninguém.
- Ordem para o ponto onde a tropa já está também encerra o combate.

---

## Task 1 · A ordem encerra o combate

**Arquivos:**
- Modificar: `jogo/nucleo/combate/combate.gd`, `jogo/nucleo/partida/partida.gd`
- Teste: `jogo/testes/nucleo/combate/test_ordem_durante_o_combate.gd`

```gdscript
# Combate ganha:
## Solta todos os vínculos de combate de uma tropa: as unidades ficam sem alvo e os
## inimigos que elas bloqueavam ficam livres.
func soltar_tropa(tropa: Tropa, inimigos: Array[Inimigo]) -> void
```

**Regra** (GDD §11.2: o combate "só termina quando uma das unidades morre ou quando o jogador dá uma ordem"; §11.5: a ordem "interrompe os ataques, solta os inimigos bloqueados, e a tropa toda segue para o novo destino"): quando `mover_tropa` é **aceito**, antes de definir o ponto novo, a `Partida` chama `combate.soltar_tropa`. As unidades voltam para os seus lugares no bloco, que agora anda com a tropa. O inimigo solto segue a rota no passo seguinte, como qualquer inimigo livre. Como tropa andando não começa bloqueio (regra da N8), a tropa em retirada não volta a prender quem soltou; o resto da retirada (lutar com outros inimigos no caminho, e os arqueiros) é da história N9c.

**Testes** (tropa de 2 infantarias parada em rota 0, s = 10; inimigo da `Fabrica`):

- Uma unidade bloqueando e em contato; `mover_tropa` para o portão → aceito; no mesmo instante nenhuma unidade da tropa tem alvo e o inimigo tem `bloqueador == 0`; no passo seguinte o `s` do inimigo cresce 0,05.
- As duas unidades andam com o bloco: 200 passos depois as duas estão a menos de 1,5 u dos seus lugares, e nenhuma ficou perto do ponto antigo.
- O inimigo solto chega ao castelo (não é bloqueado de novo pela tropa que saiu).
- Com uma segunda tropa parada 5 u adiante na mesma rota: o inimigo solto pela primeira é bloqueado pela segunda quando entra no raio dela.
- A espera continua: a unidade bateu há 5 passos (espera 15); depois da ordem e de 10 passos, a espera dela é 5.
- `mover_tropa` em pausa tática com a tropa em combate → `PAUSA`, e os vínculos continuam.
- Ordem para o próprio ponto de defesa com a tropa em combate → aceito e solta os vínculos; como a tropa já está parada no ponto, no passo seguinte o inimigo (ainda ao alcance) é bloqueado de novo. Fixe esse comportamento no teste, com um comentário dizendo que é assim até a N9c.
- Tropa sem ninguém em combate: a ordem não muda nada além do ponto de defesa.

## Task 2 · Salvar preset não vale em pausa

**Arquivos:**
- Modificar: `jogo/nucleo/partida/partida.gd`
- Teste: `jogo/testes/nucleo/partida/test_partida_tropas.gd` (trocar o caso que hoje espera aceitação em pausa)

**Regra:** a D6 diz que "a pausa só deixa ver o mapa e o HUD, sem ação do jogador". `salvar_preset` passa a recusar com `PAUSA` em qualquer pausa, depois de `PARTIDA_ENCERRADA` e antes de `PRESET_INVALIDO` e `TROPA_INVALIDA`.

**Testes:** em pausa tática e em pausa de menu → `PAUSA`, e o preset não muda; partida encerrada e em pausa → `PARTIDA_ENCERRADA`; fora de pausa continua aceito.

## Task 3 · O desenho diz as decisões de bloqueio

**Arquivos:**
- Modificar: `docs/superpowers/specs/2026-12-04-marco-1-nucleo-design.md`
- Modificar: `docs/superpowers/plans/2026-12-04-marco-1-n7a-compra-de-tropas.md` (só a frase sobre salvar preset em pausa)

Trocas de texto, sem mexer no resto:

1. Seção 5, na frase "Em pausa só funcionam `retomar`, as próprias pausas, `definir_velocidade` e `desistir`…": acrescentar ao fim "Montar a tropa e salvar preset também não valem em pausa."
2. Seção 7, no item "De onde o raio é medido": trocar a marca `[C]` por `[P]` e acrescentar "(#105)".
3. Seção 7, no item "Quem bloqueia quem": trocar `[C]` por `[P]` e acrescentar "(#105)".
4. Seção 7, acrescentar depois do item "Quem bloqueia quem" um item novo: "**O inimigo bloqueado para na hora**, mesmo que a unidade ainda precise andar até ele; nesse tempo nenhum dos dois bate. [P] (#105)"
5. Seção 7, acrescentar um item: "**O raio do inimigo corpo a corpo** só é usado contra arqueiros do jogador (história dos arqueiros). Contra corpo a corpo, quem decide o encontro é o raio da tropa. [C]"
6. Seção 7, no item "Retirada": acrescentar ao começo "A ordem de mover encerra o combate da tropa na hora (GDD §11.2)."
7. Seção 9, no item do extra da antecipação: acrescentar "A renda do tempo pulado conta só os segundos inteiros, porque Comida e Ouro são inteiros. [C]"
8. Na tabela "O que depende do John", acrescentar a linha `| Regras de bloqueio: raio do ponto de defesa, inimigo para na hora, o mais avançado primeiro | Como está no combate mínimo | #105 |`.
9. No plano da N7a, onde diz que `salvar_preset` "Funciona em pausa [C]", trocar por "Não vale em pausa (D6); corrigido na história N8b."

Esta tarefa é só documento: um commit próprio, sem teste. Se algum trecho "antes" não existir como citado, procure a frase equivalente; se não achar, relate.
