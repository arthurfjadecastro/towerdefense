# Chamador da onda sem destaque e com rota tracejada — plano de implementação

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** a rota da próxima onda deixa de mudar de cor; um toque no sinalizador mostra a rota dele em linha tracejada enquanto o painel da onda está aberto.

**Architecture:** só a camada de tela (`jogo/telas/partida/`). Sai o destaque de `VistaDoMapa`; entra a peça `DesenhoDaRotaDaOnda`, comandada pela tela da partida junto com o painel da onda.

**Tech Stack:** Godot 4.7.2, GDScript, testes GUT em `jogo/testes/`.

**Spec:** `docs/superpowers/specs/2026-12-10-chamador-da-onda-design.md`

## Restrições globais
- Tudo em português. A palavra que nomeia ciclos com prazo, proibida pelo teste de guarda da esteira, não aparece em texto novo.
- Nenhum arquivo de `jogo/nucleo/` muda. As âncoras de partida inteira não mudam de número.
- Sem MultiMesh, sem uniform por instância, sem shader com `TIME`. Nada é refeito por quadro sem mudança (`test_trabalho_por_quadro.gd` continua valendo e ganha um caso).
- Valores exatos: traço 1,5 u de comprimento, 0,6 u de largura, 0,02 u de espessura; vão 1,0 u; y = 0,045; cor `Color(0.93, 0.89, 0.72)`, opaca, sem luz. Rotas na cor normal `VistaDoMapa.COR_DA_ROTA` sempre.
- Não mexer em `ToqueDuplo`, em `DesenhoDosAvisos` (a `TravessiaVermelha` é o aviso de vida perdida) nem nos textos e na posição dos sinalizadores.
- Commits citam `(#206)` e terminam com `Co-Authored-By: Claude Fable 5.2 <noreply@anthropic.com>`.

## Foco da revisão
- Onda com três rotas: tocar no sinalizador A e depois no B deixa só a rota B tracejada; o painel continua aberto.
- Todo jeito de fechar o painel da onda esconde o tracejado: Fechar, toque no vazio, abrir o castelo, selecionar tropa, pausa tática, começar/antecipar a onda (botão e toque duplo), sinalizador sumindo, fim da partida.
- Próxima onda muda com o painel aberto: se a rota mostrada não está na nova onda, o tracejado some; se está, fica.
- Painel aberto e parado por 10 quadros: nenhum traço é refeito nem reposicionado.
- Telas de 1920 a 3000 de altura: o tracejado vai do começo da rota até o portão, sem sair da faixa da rota (cada traço dentro da meia largura da rota).

---

### Task 1: sai o destaque, entra o tracejado ao tocar

**Files:**
- Create: `jogo/telas/partida/desenho_da_rota_da_onda.gd`
- Create: `jogo/testes/telas/partida/test_desenho_da_rota_da_onda.gd`
- Modify: `jogo/telas/partida/vista_do_mapa.gd` (saem `destacar_rotas`, `COR_DA_ROTA_DESTACADA`, a subida da travessia destacada e os leitores que só serviam a isso)
- Modify: `jogo/telas/partida/sinalizadores.gd` (deixa de chamar `destacar_rotas`)
- Modify: `jogo/telas/partida/tela_partida.gd` (cria a peça; mostra no toque simples; esconde quando o painel da onda não está aberto ou a rota sai da próxima onda)
- Modify: `jogo/telas/partida/aquecimento_dos_materiais.gd` só se o material novo precisar (opaco e sem luz como as rotas: confira antes)
- Test: `jogo/testes/telas/partida/test_vista_do_mapa.gd`, `test_sinalizador.gd`, `test_trabalho_por_quadro.gd`, `test_pausas_na_tela.gd`
- Modify: `docs/GUIA_TESTE_MARCO_1.md`, `docs/MARCO_1_CONFERENCIA.md`

**Interfaces:**
- Consumes: `Mapa.rotas[i]` (pontos da rota) e `Mapa.portao`; `ResumoDaOnda.rotas(onda)`; `DonoDosPaineis.aberto()` e `PainelAberto.ONDA`; `TelaPartida.tocar_sinalizador(rota, ms)`.
- Produces, em `DesenhoDaRotaDaOnda` (Node3D):
  - `montar(mapa: Mapa) -> void`
  - `mostrar(rota: int) -> void` (índice fora das rotas: não mostra nada e não dá erro)
  - `esconder() -> void`
  - `rota_mostrada() -> int` (−1 quando escondido)
  - `tracos_visiveis() -> int`
  - `centros_dos_tracos() -> PackedVector3Array` (só os visíveis, na ordem do começo da rota para o portão)
  - `var tracos_refeitos: int` (soma 1 cada vez que os traços são reposicionados)
  - constantes `TRACO := 1.5`, `VAO := 1.0`, `LARGURA := 0.6`, `ESPESSURA := 0.02`, `ALTURA := 0.045`, `COR := Color(0.93, 0.89, 0.72)`

- [ ] **Step 1: testes da peça que falham** (`test_desenho_da_rota_da_onda.gd`), com o mapa da fase real:
  - `test_escondido_no_comeco`: `rota_mostrada() == -1`, `tracos_visiveis() == 0`.
  - `test_mostrar_traceja_do_comeco_da_rota_ate_o_portao`: para cada rota, o primeiro centro fica a no máximo `TRACO + VAO` do começo da rota e o último a no máximo `TRACO + VAO` do portão; todos em `y == ALTURA`.
  - `test_os_tracos_ficam_no_eixo_da_rota`: cada centro está a menos de 0,01 u da linha quebrada rota + portão.
  - `test_ha_vao_entre_tracos_seguidos_no_mesmo_trecho`: distância entre centros seguidos de um mesmo trecho = `TRACO + VAO` (folga 0,01).
  - `test_mostrar_outra_rota_reaproveita_os_nos`: depois de mostrar a rota mais longa, mostrar outra não aumenta o número de filhos.
  - `test_mostrar_a_mesma_rota_de_novo_nao_refaz`: `tracos_refeitos` não muda.
  - `test_esconder_esconde_tudo` e `test_rota_inexistente_nao_mostra_nem_da_erro`.
  - `test_material_e_malha_sao_compartilhados`: todos os traços usam a mesma malha e o mesmo material, opaco, sem luz, com `COR`.
- [ ] **Step 2: rode e veja falhar** (classe inexistente).
- [ ] **Step 3: implemente `DesenhoDaRotaDaOnda`.** Cada trecho reto da linha quebrada (pontos da rota + portão) recebe `n = floor((comprimento + VAO) / (TRACO + VAO))` traços, centrados no trecho; trecho mais curto que `TRACO` não recebe traço.
- [ ] **Step 4: testes de tela que falham.**
  - Em `test_vista_do_mapa.gd`: troque os testes do destaque por `test_as_rotas_ficam_sempre_na_cor_normal` (com sinalizadores à vista e sem) e `test_as_travessias_ficam_sempre_na_altura_normal`; `VistaDoMapa` não tem mais o método `destacar_rotas`.
  - Em `test_sinalizador.gd`: os três testes que afirmavam rota destacada passam a afirmar cor normal; novos: `test_um_toque_mostra_a_rota_do_sinalizador_tracejada`, `test_tocar_em_outro_sinalizador_troca_a_rota_tracejada` (onda com mais de uma rota), `test_fechar_o_painel_esconde_o_tracejado` (botão Fechar e toque no vazio), `test_toque_duplo_nao_deixa_tracejado`, `test_comecar_pelo_botao_esconde_o_tracejado`, `test_abrir_o_castelo_esconde_o_tracejado`, `test_selecionar_tropa_esconde_o_tracejado`, `test_a_onda_trocar_com_o_painel_aberto_esconde_o_tracejado_da_rota_que_saiu`, `test_fim_da_partida_esconde_o_tracejado`, `test_o_painel_continua_com_quantidade_e_tipo_por_rota`.
  - Em `test_pausas_na_tela.gd`: `test_a_pausa_tatica_esconde_o_tracejado`.
  - Em `test_trabalho_por_quadro.gd`: `test_o_tracejado_nao_e_refeito_por_quadro` (painel aberto, 10 quadros, `tracos_refeitos` igual).
- [ ] **Step 5: implemente na tela** (vista, sinalizadores, tela da partida).
- [ ] **Step 6: suíte inteira.** `GODOT="C:/Users/arthu/ferramentas/godot/4.7.2/Godot_v4.7.2-stable_win64_console.exe" bash .github/scripts/rodar-testes-do-jogo.sh`: tudo passando, sem `SCRIPT ERROR` nem aviso novo.
- [ ] **Step 7: guias.** Em `docs/GUIA_TESTE_MARCO_1.md`, no trecho do sinalizador: um toque abre o painel e mostra a rota tracejada até o castelo; fechar o painel tira o tracejado; a rota não muda mais de cor. Ajuste `docs/MARCO_1_CONFERENCIA.md` (seção do sinalizador).
- [ ] **Step 8: busca final.** `grep -rn "destacar_rotas\|COR_DA_ROTA_DESTACADA\|destacada" jogo`: nada em produção; em testes, só os que provam a ausência.
- [ ] **Step 9: commit** `Tela: a rota da próxima onda não muda de cor; o sinalizador mostra a rota tracejada (#206)`.
