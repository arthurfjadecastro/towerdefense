# Ondas em blocos misturados, na velocidade do mais lento — plano de implementação

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** os blocos de cada rota misturam os tipos de inimigo na proporção da rota e cada inimigo marcha na velocidade do mais lento do bloco em que entrou.

**Architecture:** `BlocosDaOnda` (núcleo, peça pura) monta a fila misturada por rota e devolve blocos com partes; `Ondas.iniciar_proxima` cria as entradas com a velocidade de marcha do bloco; o inimigo guarda essa velocidade e o movimento a usa.

**Tech Stack:** Godot 4.7.2, GDScript, testes GUT em `jogo/testes/`.

**Spec:** `docs/superpowers/specs/2026-12-10-blocos-misturados-design.md`

## Restrições globais
- Tudo em português. A palavra que nomeia ciclos com prazo, proibida pelo teste de guarda da esteira, não aparece em texto novo.
- Regra exata, por rota: `total` = soma das quantidades dos grupos da rota, na ordem da lista da onda; `n = ceil(total / tamanho_do_bloco)`; tamanhos: os primeiros `total mod n` blocos com `total div n + 1`, os outros com `total div n`. Fila misturada de `total` posições: para a posição `p` (de 0 a `total − 1`), entra o grupo `i` com o maior valor de `quantidade_i × (p + 1) / total − já_colocados_i`; no empate, o grupo de menor índice na lista. Os blocos cortam a fila na ordem. Dentro de um bloco, os inimigos entram agrupados por grupo, na ordem da lista (para as identidades de um mesmo grupo ficarem seguidas). O bloco `j` da rota entra em `j × duracao / n` segundos; todos no mesmo passo.
- Velocidade de marcha: a menor `velocidade` entre as fichas dos inimigos do bloco. Cada inimigo do bloco marcha com ela a vida toda. A conta do movimento continua `velocidade de marcha × velocidade_base × passo`.
- `tamanho_do_bloco = 5`; `duracao = espera_entre_ondas`. As quantidades, tipos, níveis e rotas dos dados da praia NÃO mudam.
- Combate, bloqueio, mira dos arqueiros, prêmios, economia, torre, sinalizadores, painel da onda e a tela não mudam de regra. O desenho continua pondo cada inimigo numa faixa por `id % 5`.
- O núcleo continua determinístico: ordenações com ordem total; nada depende de ordem de dicionário.
- Toda âncora ou teste de dados regravado leva `Mudou no #207 (decisão #240, opção C): <causa>, antes <valor>, depois <valor>`.
- Os 8 testes pendentes conhecidos continuam pendentes; não mexa neles (se o valor medido de uma meta mudar, pare e relate: as metas não dependem das ondas).
- Commits citam `(#207)` e terminam com `Co-Authored-By: Claude Fable 5.2 <noreply@anthropic.com>`.

## Foco da revisão
- Rota com um grupo só: mesmos blocos de antes (nada a misturar), mesma velocidade do tipo.
- Rota com um grupo grande e um pequeno (12 e 3): o grupo pequeno aparece espalhado (no máximo um a mais num bloco que em outro), não todo no último bloco.
- A soma por grupo é preservada: nenhum inimigo some nem sobra; nenhum bloco passa do tamanho.
- Bloco com cavalaria e infantaria: a cavalaria marcha na velocidade da infantaria e os dois ficam na mesma distância da rota enquanto ninguém é bloqueado; bloco só de cavalaria marcha na velocidade da cavalaria.
- Identidades: as de um bloco são seguidas, mesmo com outro bloco de outra rota entrando no mesmo passo; a numeração `k` de cada grupo continua sem buraco nem repetição ao longo dos blocos.
- Partida gravada antes desta mudança: o formato dos comandos não muda (as âncoras mudam de número, não de formato).

---

### Task 1: fila misturada e velocidade do bloco

**Files:**
- Modify: `jogo/nucleo/sistemas/blocos_da_onda.gd`, `jogo/nucleo/sistemas/bloco_da_onda.gd` (o bloco passa a ter partes por grupo e a velocidade de marcha), `jogo/nucleo/sistemas/ondas.gd`, `jogo/nucleo/sistemas/entrada_de_onda.gd` (leva a velocidade de marcha), `jogo/nucleo/sistemas/inimigos.gd` e a classe do inimigo (guarda e usa a velocidade de marcha)
- Test: `jogo/testes/nucleo/sistemas/test_blocos_da_onda.gd`, `test_ondas.gd`, o teste do movimento dos inimigos, `jogo/testes/dados/test_ondas_da_praia.gd`, `jogo/testes/apoio/blocos.gd`, as âncoras (`test_partida_na_praia.gd`, `test_partida_inteira_com_defesa.gd`), `jogo/testes/telas/partida/test_fase_inteira_na_tela.gd`
- Modify: `docs/GUIA_TESTE_MARCO_1.md`, `docs/MARCO_1_CONFERENCIA.md`

**Interfaces:**
- Produces: `BlocoDaOnda` com `rota: int`, `instante: float`, `velocidade: float` e `partes` (cada parte com `grupo: int`, `quantidade: int`, `primeiro_k: int`), mais `quantidade() -> int` (soma das partes). `BlocosDaOnda.calcular(onda, tamanho_do_bloco, duracao) -> Array[BlocoDaOnda]`, ordenado por instante e, no empate, por rota. O inimigo passa a ter a velocidade de marcha como dado próprio (nome a escolher no molde do arquivo), lida pelo movimento.

- [ ] **Step 1: testes da peça pura que falham** (`test_blocos_da_onda.gd`):
  - `test_rota_de_um_tipo_so_continua_igual`: 30 iguais → 6 blocos de 5, uma parte cada, instantes 0 a 62,5.
  - `test_dois_grupos_do_mesmo_tamanho_se_misturam_meio_a_meio`: 10 e 10 → 4 blocos de 5; cada bloco com 2 ou 3 de cada grupo; soma por grupo 10 e 10.
  - `test_o_grupo_pequeno_fica_espalhado`: 12 e 3 → 3 blocos de 5, cada um com exatamente 1 do grupo pequeno.
  - `test_a_fila_misturada_do_exemplo`: grupos de 4 e 2 com bloco de 3 → fila (por índice de grupo) `0, 0, 1, 0, 0, 1`, blocos `[2 do 0, 1 do 1]` e `[2 do 0, 1 do 1]`.
  - `test_a_soma_por_grupo_e_preservada` e `test_nenhum_bloco_passa_do_tamanho` para todas as ondas da praia; `test_a_numeracao_k_de_cada_grupo_nao_tem_buraco_nem_repeticao`.
  - `test_a_velocidade_do_bloco_e_a_do_mais_lento`: bloco com infantaria (1,0) e cavalaria (1,5) → 1,0; bloco só de cavalaria → 1,5.
- [ ] **Step 2: rode e veja falhar.**
- [ ] **Step 3: implemente** a fila misturada, as partes e a velocidade em `BlocosDaOnda`/`BlocoDaOnda`.
- [ ] **Step 4: testes do sistema que falham** (`test_ondas.gd` e o teste de movimento, com fichas da fábrica): os inimigos de um bloco misturado entram no mesmo passo, com identidades seguidas; depois de 100 passos sem tropas, cavalaria e infantaria do mesmo bloco estão na mesma distância da rota; um bloco só de cavalaria andou mais que um bloco misturado no mesmo tempo; a onda antecipada convive com a anterior sem perder nem duplicar entradas.
- [ ] **Step 5: implemente** em `Ondas`, na entrada e no inimigo/movimento.
- [ ] **Step 6: dados e âncoras.** `test_ondas_da_praia.gd`: o exemplo dos blocos da onda 3 (rota do centro: infantaria e arqueiros misturados) com os valores novos; totais e crescimento por onda continuam. Rode as partidas de teste e regrave as âncoras com a nota desta mudança; liste no relatório quem mudou. Se uma afirmação de FLUXO (fase de ensaio) deixar de valer, NÃO afrouxe: pare esse teste e relate.
- [ ] **Step 7: suíte inteira**, sem `SCRIPT ERROR` nem aviso novo; 8 pendentes conhecidos.
- [ ] **Step 8: guias** (`GUIA_TESTE_MARCO_1.md`, `MARCO_1_CONFERENCIA.md`): blocos misturados na proporção da rota, andando juntos na velocidade do mais lento.
- [ ] **Step 9: commit** `Núcleo: blocos da onda misturados, na velocidade do mais lento (#207)`.
