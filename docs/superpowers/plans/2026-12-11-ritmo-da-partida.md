# Acelerar o ritmo da partida — plano de implementação (#250)

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** o abate rende o dobro, a partida começa com 50% mais Comida e Ouro, e tropas e inimigos andam 40% mais rápido.

**Architecture:** só dados (`praia_de_troia.tres` e as nove fichas de inimigo) e testes; as âncoras da fase real são regravadas e os guias atualizados.

**Tech Stack:** Godot 4.7.2, GDScript, testes GUT em `jogo/testes/`.

**Spec:** `docs/superpowers/specs/2026-12-11-ritmo-da-partida-design.md`

## Restrições globais
- Tudo em português. A palavra que nomeia ciclos com prazo, proibida pelo teste de guarda da esteira, não aparece em texto novo.
- Valores exatos: `velocidade_base = 1.68`; `comida_inicial = 1050`; `ouro_inicial = 750`; rendas por segundo continuam 0. Abate (Comida, Ouro): nível 1 = 16, 8; nível 2 = 18, 10; nível 3 = 20, 10, nas três linhas (infantaria, arqueiro, cavalaria).
- Nenhum arquivo de `jogo/nucleo/` nem de `jogo/telas/` muda. Os multiplicadores de velocidade das fichas de unidade e de inimigo não mudam.
- Custos, retorno por unidade morta, extra da antecipação, ondas, vida, ataque, defesa e velocidade das flechas não mudam.
- Faixa nova do tempo de travessia da infantaria: de 28 a 40 s, na rota e na rota mais a travessia do castelo.
- Toda âncora ou valor regravado leva `Mudou no #250: <causa>, antes <valor>, depois <valor>`.
- Os testes pendentes conhecidos (sete metas de tempo e o do castelo cobrindo tropas no portão) continuam pendentes; não mexa neles.
- O GDD (`GGD oficial/`) não muda.
- TDD: cada teste novo ou alterado é visto falhando com o dado antigo antes de o dado mudar.
- Commits citam `(#250)` e terminam com `Co-Authored-By: Claude Fable 5.2 <noreply@anthropic.com>`.

## Foco da revisão
- Os inimigos de um bloco continuam andando juntos na velocidade do mais lento com a base nova, e o desenho dos inimigos entre um passo e outro não treme (ele adianta a posição pela base da fase).
- O botão "Antecipar (+N Comida, +N Ouro)" mostra exatamente o que a partida paga com o abate em dobro.
- Com 750 de Ouro o saldo nunca fica negativo nas partidas de teste, e nenhuma compra do roteiro é recusada por falta de recurso sem o teste perceber.
- Os testes de partida inteira continuam exercitando o que querem provar com o orçamento maior: torre construída e evoluída, torre construída no meio da partida com o Ouro dos abates, tropas compradas ao longo da partida, antecipações, ordem de movimento.
- Nenhum número novo entrou em código: tudo está nos dados.

---

### Task 1: dados do ritmo, testes e âncoras

**Files:**
- Modify: `jogo/dados/fases/praia_de_troia.tres` (`velocidade_base`, `comida_inicial`, `ouro_inicial`), `jogo/dados/inimigos/fraco_{infantaria,arqueiro,cavalaria}_{1,2,3}.tres` (`comida_por_abate`, `ouro_por_abate`)
- Test: `jogo/testes/dados/test_fase_praia.gd`, `test_catalogo.gd`, `test_economia_na_praia.gd`, `test_partida_na_praia.gd`, `test_partida_inteira_com_defesa.gd`, `jogo/testes/telas/partida/test_tela_partida.gd`, `test_fase_inteira_na_tela.gd`
- Modify: `jogo/testes/apoio/roteiro.gd` (comentários e, se preciso, as escolhas pensadas para 700 e 500)
- Modify: `docs/GUIA_TESTE_MARCO_1.md`, `docs/MARCO_1_CONFERENCIA.md`, `docs/STATUS_V0.md` (onde citam 700 e 500, 8 e 4, 9 e 5, 10 e 5, a duração da fase e o que cabe no saldo inicial)

**Interfaces:** nada novo.

- [ ] **Step 1: testes de dados que falham.**
  - `test_numeros_da_fase`: `velocidade_base` 1,68.
  - `test_infantaria_atravessa_cada_rota_em_28_a_40_s` e `test_infantaria_chega_ao_portao_em_28_a_40_s` (renomeados; `assert_between(tempo, 28.0, 40.0, ...)`), com a nota "Mudou no #250".
  - Teste novo em `test_fase_praia.gd`, `test_velocidades_em_campo_na_praia`: multiplicador da ficha vezes a base da fase dá 1,68 para a infantaria e o arqueiro do jogador, 2,688 para a cavalaria do jogador, 1,68 para a infantaria e o arqueiro inimigos de nível 1 e 2,52 para a cavalaria inimiga de nível 1 (tolerância 0,001), lendo as fichas pelo `Catalogo`.
  - `test_economia_da_praia`: 1050 e 750; rendas 0 e 0.
  - Em `test_catalogo.gd`, o teste do abate vira `test_o_abate_rende_o_dobro_do_pacote` com a tabela (16, 8), (18, 10), (20, 10) por nível, nas três linhas.
- [ ] **Step 2: testes de economia e de tela que falham.** `test_economia_na_praia.gd`: saldo 1050 e 750; onda 2 rende 624 e 312 em abates; prêmio no primeiro passo da janela [62, 31]; no meio [31, 16]; no último passo continua [0, 0]. `test_tela_partida.gd`: barra "Comida 1050" e "Ouro 750"; "Antecipar (+62 Comida, +31 Ouro)".
- [ ] **Step 3: mude os dados** (uma fase e nove fichas). Rode os testes dos passos 1 e 2: verdes.
- [ ] **Step 4: `_praia_com_torres` em `test_partida_na_praia.gd`.** Com 750 de Ouro cabem a torre e as duas evoluções (300 + 150 + 300). O roteiro passa a construir, evoluir duas vezes e conferir que **construir outra torre é recusado por falta de Ouro** (saldo 0). Use a consulta de recusa de construir que a `Partida` já oferece; se não existir consulta sem efeito para construir, confira a recusa do próprio comando. Nota "Mudou no #250" no comentário do ajudante.
- [ ] **Step 5: roteiro de ponta a ponta.** Rode `test_partida_inteira_com_defesa.gd` e `test_fase_inteira_na_tela.gd`. Onde uma afirmação estrutural deixar de valer por causa do orçamento maior (por exemplo "torre construída depois, com o Ouro dos abates"), ajuste o roteiro em `roteiro.gd` para continuar provando a mesma coisa (por exemplo gastando o Ouro inicial e deixando uma compra para depois), sem enfraquecer a afirmação. Atualize os comentários do roteiro que falam em 700 e 500.
- [ ] **Step 6: âncoras da fase real.** Regrave as cinco (`test_partida_inteira_com_defesa.gd`, a do equilíbrio; e as quatro de `test_partida_na_praia.gd`) com "Mudou no #250: causa, antes, depois". No relatório, uma tabela: âncora, resultado antes, resultado depois (vitória ou derrota, onda, passo, abates, vidas).
- [ ] **Step 7: suíte inteira** (`GODOT=... bash .github/scripts/rodar-testes-do-jogo.sh`), código 0, sem `SCRIPT ERROR` nem aviso novo. Os pendentes continuam sendo os oito conhecidos.
- [ ] **Step 8: guias.** Saldo inicial, abate, o que cabe no começo, duração da fase sem defesa (recalcule pelo teste que a mede) e o resultado novo da partida de referência.
- [ ] **Step 9: commit** `Dados: abate em dobro, início com 1050 de Comida e 750 de Ouro, e todos 40% mais rápidos (#250)`.
