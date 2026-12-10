# Balanceamento: tropas mais fracas, inimigos mais fortes — plano de implementação

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** vida e ataque das tropas e dos inimigos com os percentuais do John; defesa intacta; metas fora da faixa pendentes; tabela de status atualizada.

**Architecture:** só dados (`jogo/dados/unidades/*.tres`, `jogo/dados/inimigos/*.tres`), testes e `docs/STATUS_V0.md`.

**Tech Stack:** Godot 4.7.2, GDScript, testes GUT em `jogo/testes/`.

**Spec:** `docs/superpowers/specs/2026-12-10-balanceamento-design.md`

## Restrições globais
- Tudo em português. A palavra que nomeia ciclos com prazo, proibida pelo teste de guarda da esteira, não aparece em texto novo.
- Valores exatos (vida; ataque): infantaria 180; 18. Arqueiro 81; 12,6. Cavalaria 256; 20,8. Inimigos: infantaria 125; 15 / 212,5; 20 / 287,5; 25. Arqueiro 87,5; 12,5 / 137,5; 16,25 / 225; 20. Cavalaria 150; 17,5 / 250; 22,5 / 337,5; 27,5.
- Defesa, intervalo, raio, velocidade, bloqueio, custo e prêmio por abate de todos NÃO mudam. A torre NÃO muda. Nenhum arquivo de `jogo/nucleo/` nem de `jogo/telas/` muda.
- Metas de `test_metas_de_status.gd` que saírem da faixa: `pending` condicional com o motivo ("metas refeitas depois do teste, decisão do John na #209") e o número medido, no molde que a M4 já usa; não apague a meta nem mude a faixa.
- A âncora do equilíbrio (fase real com o roteiro) é regravada com `Mudou no #209: <causa>, antes <valor>, depois <valor>`.
- Commits citam `(#209)` e terminam com `Co-Authored-By: Claude Fable 5.2 <noreply@anthropic.com>`.

## Foco da revisão
- Nenhum inimigo ficou mais fraco que o do nível anterior (vida e ataque crescem por nível; defesa não diminui).
- As cartas do painel do castelo mostram os números novos arredondados (Vida 180 · Atq 18; Vida 81 · Atq 13; Vida 256 · Atq 21) sem casas decimais sobrando.
- A barra de vida de inimigo com vida decimal (87,5) enche e esvazia certo; um golpe que deixa menos de 1 de vida não mostra barra vazia com o inimigo vivo.
- Dano mínimo de 1 por golpe continua valendo com ataque decimal contra defesa alta.
- Os testes de ponta a ponta (fase de ensaio) continuam atravessando as dez ondas.

---

### Task 1: números do balanceamento

**Files:**
- Modify: `jogo/dados/unidades/*.tres` (3), `jogo/dados/inimigos/*.tres` (9)
- Test: `jogo/testes/dados/test_catalogo.gd` (tabela nova, por linha e nível), `test_metas_de_status.gd`, a âncora do equilíbrio, `jogo/testes/telas/partida/` onde uma carta ou barra usa dados reais
- Modify: `docs/STATUS_V0.md`, `docs/GUIA_TESTE_MARCO_1.md` e `docs/MARCO_1_CONFERENCIA.md` onde citam vida ou ataque

**Interfaces:** nada novo.

- [ ] **Step 1: testes que falham.** Em `test_catalogo.gd`: `test_vida_e_ataque_das_tropas_do_balanceamento` e `test_vida_e_ataque_dos_inimigos_do_balanceamento`, com a tabela das restrições; `test_a_defesa_de_ninguem_mudou` (valores de hoje, lidos antes de mexer e escritos no teste). Em teste de tela com dados reais: as três cartas mostram "Vida 180 · Atq 18 · Def 20", "Vida 81 · Atq 13 · Def 0", "Vida 256 · Atq 21 · Def 25".
- [ ] **Step 2: rode e veja falhar.**
- [ ] **Step 3: mude os dados.**
- [ ] **Step 4: metas.** Rode `test_metas_de_status.gd`; para cada meta fora da faixa, `pending` condicional com o número medido. Liste no relatório as oito metas com antes → depois.
- [ ] **Step 5: âncora do equilíbrio** regravada; confirme que os testes de ponta a ponta continuam verdes na fase de ensaio (se algum deixar de valer, pare e relate).
- [ ] **Step 6: barra de vida com decimal.** Se não houver teste, acrescente um pequeno em `test_barras_de_vida.gd`: inimigo com vida 87,5 de 87,5 não mostra barra; com 0,4 de 87,5 mostra barra com largura maior que zero.
- [ ] **Step 7: suíte inteira**, sem `SCRIPT ERROR` nem aviso novo.
- [ ] **Step 8: `docs/STATUS_V0.md`** com as tabelas novas e a nota das metas; guias onde citam números.
- [ ] **Step 9: commit** `Dados: vida e ataque das tropas reduzidos e dos inimigos aumentados (#209)`.
