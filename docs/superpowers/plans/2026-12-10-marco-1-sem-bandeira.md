# Marco 1 sem bandeira — plano de implementação

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** a bandeira some da tela e dos textos da partida; a tropa comprada nasce no portão e fica parada até receber ordem.

**Architecture:** só a camada de tela muda (`jogo/telas/partida/`). O núcleo fica intacto: a bandeira dele nasce no portão e a tela não oferece jeito de movê-la.

**Tech Stack:** Godot 4.7.2, GDScript, testes GUT em `jogo/testes/`.

**Spec:** `docs/superpowers/specs/2026-12-10-marco-1-sem-bandeira-design.md`

## Restrições globais
- Tudo em português (código, comentários, testes, commits). A palavra que nomeia ciclos com prazo, proibida pelo teste de guarda da esteira, não aparece em texto novo.
- Nenhum arquivo de `jogo/nucleo/` muda. `Partida.bandeira` e `mover_bandeira` continuam existindo.
- Os resultados das partidas de teste gravadas (âncoras de partida inteira) não mudam.
- Sem MultiMesh e sem uniform por instância. O toque continua chegando por `_gui_input` em `tela_partida.gd`, só com o botão esquerdo do mouse.
- Textos exatos: segunda linha do Comprar tropa = `A tropa espera no portão`; aviso depois da compra aceita = `Tropa no portão: feche e toque nela`.
- Commits citam `(#233)` e terminam com `Co-Authored-By: Claude Fable 5.2 <noreply@anthropic.com>`.
- Base da suíte: 1695 testes passando em `b3e8874`; `d6523e5` acrescentou testes da revisão.

## Foco da revisão
- Tela alta (1920 a 3000): nada que dependia da posição do pano da bandeira (enquadramento, "nenhum fundo vazio", limites) quebra sem ela.
- Compra com o painel aberto, repetida várias vezes: o aviso e a segunda linha continuam certos e não são refeitos a cada quadro (o teste de trabalho por quadro continua valendo).
- Partida gravada que move a bandeira no núcleo: a tela continua reproduzindo sem erro, mesmo sem desenhar a bandeira.
- Tropa comprada com outra já parada no portão: as duas ficam no portão, paradas, e cada uma é selecionável.
- Fim de partida e reinício: nenhuma referência ao nó da bandeira sobra (sem erro de nó nulo).

---

### Task 1: a bandeira sai da tela e dos textos

**Files:**
- Modify: `jogo/telas/partida/tela_partida.gd` (deixa de criar `DesenhoDaBandeira` e de atualizá-lo; `_atualizar_tropas_e_bandeira` vira `_atualizar_tropas`)
- Modify: `jogo/telas/partida/ligacao_do_castelo.gd` (saem `DESTINO_NO_CASTELO`, `DESTINO_NA_ROTA`, `LUGAR_*`, `_lugar_mostrado`, `_lugar_da_bandeira`; o destino é sempre `DESTINO_NO_PORTAO`; o aviso depois da compra aceita é sempre `AVISO_DA_TROPA_NO_PORTAO`)
- Delete: `jogo/telas/partida/desenho_da_bandeira.gd` e `jogo/testes/telas/partida/test_desenho_da_bandeira.gd`, se nenhum outro arquivo de produção usar a classe; se algum usar uma constante ou função estática dela, mova só isso para quem usa
- Modify: comentários de `roteador_do_toque.gd` e `vista_do_mapa.gd` que citam a bandeira; apoio de teste `jogo/testes/apoio/toque_direto.gd`
- Modify: `docs/GUIA_TESTE_MARCO_1.md`, `docs/MARCO_1_CONFERENCIA.md`
- Test: `jogo/testes/telas/partida/test_bandeira_e_castelo_no_mapa.gd` (renomeie para `test_castelo_no_mapa.gd` se sobrar só o castelo), `test_painel_do_castelo_na_tela.gd`, `test_painel_do_castelo.gd`, `test_trabalho_por_quadro.gd`, `test_mapa_nas_telas_altas.gd`, `test_fase_inteira_na_tela.gd`

**Interfaces:**
- Consumes: `Partida.bandeira` (só leitura, em testes), `Partida.mover_bandeira` (só em teste, para simular partida gravada).
- Produces: nada novo.

- [ ] **Step 1: testes que falham.** Em `test_castelo_no_mapa.gd` (ou no arquivo que ficar):
  - `test_a_tela_nao_tem_bandeira`: a tela da partida não tem nó chamado `DesenhoDaBandeira` nem filho do tipo dele; nenhum `Label`, `Button` ou `Label3D` visível da tela contém "andeira" (sem diferenciar maiúsculas), com o painel do castelo fechado e aberto.
  - `test_tropa_comprada_fica_parada_no_portao`: compra uma tropa pela tela; depois de 200 passos da partida a tropa está no portão (`mapa.portao`, dentro da folga de formação já usada nos testes vizinhos) e parada; só depois de uma ordem de movimento pela tela ela sai.
  - `test_duas_compras_ficam_no_portao_e_sao_selecionaveis`: duas compras seguidas; as duas paradas no portão; tocar em cada uma seleciona a tropa certa.
  - `test_a_tela_reproduz_bandeira_movida_no_nucleo_sem_erro`: chama `partida.mover_bandeira` direto no núcleo para um ponto válido de uma rota e roda 50 quadros da tela: sem erro, e a tela continua sem nó de bandeira.
  Em `test_painel_do_castelo_na_tela.gd`: a segunda linha do Comprar tropa é `A tropa espera no portão` e o aviso depois da compra aceita é `Tropa no portão: feche e toque nela`, inclusive depois de `mover_bandeira` no núcleo.
- [ ] **Step 2: rode esses testes e veja falhar** pelo motivo certo (o nó existe; os textos antigos aparecem).
- [ ] **Step 3: implemente** as mudanças da lista de arquivos. Ajuste ou remova os testes antigos que afirmavam coisas sobre o desenho da bandeira; não apague teste que protege outra coisa (telas altas, clique vazando, só botão esquerdo): reescreva-o sem a bandeira.
- [ ] **Step 4: rode a suíte inteira.** `GODOT="C:/Users/arthu/ferramentas/godot/4.7.2/Godot_v4.7.2-stable_win64_console.exe" bash .github/scripts/rodar-testes-do-jogo.sh`. Esperado: tudo passando, sem `SCRIPT ERROR` nem aviso novo; as âncoras de partida inteira com os mesmos números.
- [ ] **Step 5: guias.** Reescreva as partes de `docs/GUIA_TESTE_MARCO_1.md` e `docs/MARCO_1_CONFERENCIA.md` que citam a bandeira: a tropa nasce no portão e espera a ordem; não há bandeira nesta versão.
- [ ] **Step 6: busca final.** `grep -rni "bandeira" jogo/telas docs/GUIA_TESTE_MARCO_1.md docs/MARCO_1_CONFERENCIA.md`: o que sobrar tem de ser comentário histórico curto ("sem bandeira no Marco 1, #233") ou teste que prova a ausência.
- [ ] **Step 7: commit** `Tela: Marco 1 sem bandeira; a tropa comprada espera no portão (#233)`.
