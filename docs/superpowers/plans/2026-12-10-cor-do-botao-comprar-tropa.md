# Botão Comprar tropa com cor própria — plano de implementação

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** o botão Comprar tropa aceso usa uma cor que nenhum outro botão do painel usa.

**Architecture:** só `jogo/telas/partida/painel_do_castelo.gd` (o estilo do botão aceso) e testes.

**Tech Stack:** Godot 4.7.2, GDScript, testes GUT em `jogo/testes/`.

**Spec:** `docs/superpowers/specs/2026-12-10-cor-do-botao-comprar-tropa-design.md`

## Restrições globais
- Tudo em português. A palavra que nomeia ciclos com prazo, proibida pelo teste de guarda da esteira, não aparece em texto novo.
- Cor do botão aceso: fundo `Color(0.16, 0.42, 0.78)` (azul), letra clara (a cor de letra clara que o painel já usa nos botões escuros, contraste 4,6:1; se a conta do teste der menos de 4,5:1, use branco, 5,2:1), com constante de nome próprio.
- Quando acende: exatamente a condição de hoje (dá para comprar: 2 a 10 unidades e Comida suficiente). Textos, motivos, mínimo de 2 unidades e a carta vermelha não mudam. Nada no núcleo muda.
- Nada é refeito por quadro sem mudança (`test_trabalho_por_quadro.gd` continua valendo).
- Commits citam `(#234)` e terminam com `Co-Authored-By: Claude Fable 5.2 <noreply@anthropic.com>`.

## Foco da revisão
- O azul do botão é distinguível, de verdade e não só por nome, das outras cores de fundo do painel: o dourado da aba e as três cores dos lugares ocupados (diferença de matiz maior que 60 graus para cada uma).
- O estado pressionado e o estado com foco do botão aceso continuam legíveis (não voltam ao dourado nem ao escuro).
- Com 1 unidade, sem Comida, e logo depois da compra: apagado.
- A aba selecionada continua dourada.

---

### Task 1: cor própria do botão aceso

**Files:**
- Modify: `jogo/telas/partida/painel_do_castelo.gd`
- Test: `jogo/testes/telas/partida/test_painel_do_castelo.gd`, `test_painel_do_castelo_na_tela.gd`
- Modify: `docs/GUIA_TESTE_MARCO_1.md` (onde descreve o botão dourado)

**Interfaces:** nada novo.

- [ ] **Step 1: testes que falham.** `test_o_comprar_tropa_aceso_tem_cor_propria`: com 2 unidades e Comida, a cor de fundo do botão é diferente da cor da aba selecionada, diferente da cor dos botões apagados, e com matiz a mais de 60 graus do matiz da aba selecionada e de cada lugar ocupado (infantaria, arqueiro, cavalaria); `test_a_letra_do_botao_aceso_tem_contraste` (razão de contraste entre letra e fundo ≥ 4,5, calculada no teste pela luminância relativa); `test_apagado_com_lugares_vazios_com_uma_unidade_sem_comida_e_depois_da_compra`; `test_pressionado_e_com_foco_continuam_na_cor_do_aceso` (os estilos `pressed`/`hover`/`focus` do botão aceso não são o dourado nem o escuro).
- [ ] **Step 2: rode e veja falhar** (hoje a cor é a da aba).
- [ ] **Step 3: implemente** a cor nova no estilo do botão aceso.
- [ ] **Step 4: suíte inteira**, sem `SCRIPT ERROR` nem aviso novo.
- [ ] **Step 5: guia** com a cor nova.
- [ ] **Step 6: commit** `Tela: o botão Comprar tropa aceso tem cor própria (#234)`.
