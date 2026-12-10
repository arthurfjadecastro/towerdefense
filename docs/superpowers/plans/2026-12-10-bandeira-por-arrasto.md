# Bandeira posicionada tocando no castelo e arrastando: plano de implementação

> **Para quem executa:** SUB-SKILL OBRIGATÓRIA: use superpowers:subagent-driven-development (recomendado) ou superpowers:executing-plans para implementar este plano tarefa a tarefa. Os passos usam caixas (`- [ ]`).

**Objetivo:** a bandeira deixa de ser tocada no mapa e passa a ser posicionada apertando no castelo e arrastando o dedo; tocar no castelo sem arrastar abre o painel, também com tropa selecionada (issue #225).

**Arquitetura:** só a tela muda (`jogo/telas/partida/`). Primeiro sai o que a bandeira como alvo de toque exigia (modo bandeira, aviso, botão, disputa no roteador). Depois entra o gesto: o toque que começa no corpo do castelo fica pendente e vira painel (ao soltar) ou arrasto (ao passar de 24 px).

**Tecnologia:** Godot 4.7.2 (GDScript), testes com GUT em `jogo/testes/`.

**Desenho:** `docs/superpowers/specs/2026-12-10-bandeira-por-arrasto-design.md` (leia inteiro antes: traz o levantamento com arquivo e linha; em conflito com este plano, vale o desenho).

## Restrições globais

- Tudo em português: identificadores, comentários, textos, testes, commits.
- `jogo/nucleo/` e os dados não mudam. As regras da bandeira ficam como estão.
- Os outros toques (tropa, torre, ponto de torre, sinalizador, vazio) continuam agindo no apertar.
- Sem `MultiMesh` e sem uniformes por instância. Sem animação nova.
- Alturas de tela que existem em aparelho: 1920 a 3000, com largura 1080.
- Suíte do jogo: `GODOT="C:/Users/arthu/ferramentas/godot/4.7.2/Godot_v4.7.2-stable_win64_console.exe" bash .github/scripts/rodar-testes-do-jogo.sh` na raiz (antes da primeira vez: `"$GODOT" --headless --path jogo --import`). Hoje: 1723 de 1723. Verde em todo commit, sem `SCRIPT ERROR` e sem aviso novo.
- Teste antes do código (vermelho, verde, refatorar).
- Antes de cada commit: `git status -sb` tem de mostrar o ramo `marco-1/a5-bandeira-por-arrasto` (nunca "HEAD (no branch)"). Não faça `git checkout` de commit nem mude de ramo.
- Commits citam `#225` e terminam com `Co-Authored-By: Claude Fable 5.2 <noreply@anthropic.com>`.
- Sem acesso de escrita ao GitHub (nada de `gh`, nada de `git push`). Não mexer em `tools/`, `.github/`, `.claude/`, `GGD oficial/`.

## Foco da revisão

1. Toque curto contra arrasto: movimento de até 24 px abre o painel e não move a bandeira; passando de 24 px não abre o painel. (Tarefa 2)
2. O dedo passando por cima de tropa, torre, sinalizador e barra do topo durante o arrasto: a tela continua recebendo o movimento e o soltar; nada é selecionado nem disparado pelo caminho. (Tarefa 2)
3. Soltar fora do chão do mapa, na barra do topo, ou com a pausa ou o fim da partida chegando no meio: nada muda e a prévia some. (Tarefa 2)
4. Apertar numa tropa parada no portão (por cima do castelo): é a tropa que recebe o toque, no apertar, como hoje. (Tarefas 1 e 2)
5. Nenhum resto do modo bandeira: estados, sinais, textos e testes; o aviso da pausa tática continua funcionando. (Tarefa 1)

---

### Task 1: sai a bandeira como alvo de toque, o modo bandeira e o botão

**Arquivos:**
- Modificar: `jogo/telas/partida/roteador_do_toque.gd`, `dono_dos_paineis.gd`, `barra_do_topo.gd`, `desenho_da_bandeira.gd`, `ligacao_do_castelo.gd`, `painel_do_castelo.gd`, `tela_partida.gd`, `alvo_do_toque.gd` (só comentário)
- Testes: os listados no desenho em "Testes que prendem" e o ajudante `jogo/testes/apoio/toque_direto.gd`

**Interfaces:**
- Produz: o roteador sem bandeira (ordem do toque: barra do topo; tropa contra torre e ponto de torre; ordem da tropa selecionada; corpo do castelo; vazio); a `BarraDoTopo` só com o aviso da pausa tática; o painel do castelo com `[Tropas] [Evoluções] [Fechar]`.
- Entre esta tarefa e a próxima não há como mover a bandeira pela tela (ela fica no portão): estado intermediário aceito.
- A Tarefa 2 usa `desenho_da_bandeira.atualizar(ponto)` e `realcar`, que ficam.

- [ ] **Passo 1: testes** (reescreva os que prendiam o jeito antigo; diga no relatório quais saíram e quais mudaram):
  - tocar no pano ou no disco da bandeira não faz nada de especial: é tratado como chão (com tropa selecionada, é ordem para o ponto tocado, se estiver na área de movimento; sem seleção, é vazio);
  - não existem: `modo_bandeira`, `PainelAberto.BANDEIRA`, o aviso de modo bandeira na linha da onda, o botão Bandeira no painel do castelo nem o sinal dele;
  - o aviso da pausa tática na linha da onda continua aparecendo e sumindo como hoje;
  - com tropa selecionada, tocar no corpo do castelo tira a seleção e abre o painel do castelo (nesta tarefa ainda no apertar); a tropa não recebe ordem;
  - com tropa selecionada, tocar no chão da meia-lua continua movendo a tropa;
  - tropa parada no portão por cima do castelo: tocar nas unidades seleciona a tropa; tocar na muralha abre o castelo;
  - a bandeira desenhada: pano de cerca de metade do tamanho de hoje, disco na base, visível acima das unidades de uma tropa de 10 parada no ponto dela, de 1920 a 3000;
  - texto do destino no botão `Comprar tropa`: `A tropa espera no portão` só com a bandeira no portão; com a bandeira noutro ponto da meia-lua, `A tropa vai para a bandeira, no castelo`; numa rota, o texto de hoje.
- [ ] **Passo 2: rode e veja falhar.**
- [ ] **Passo 3: implemente** a remoção e as duas mudanças (castelo com tropa selecionada; texto do destino).
- [ ] **Passo 4: suíte inteira verde.** Onde um teste antigo movia a bandeira pela tela para preparar o cenário, mova-a pela partida (núcleo) até a Tarefa 2 existir.
- [ ] **Passo 5: commit** `Tela: a bandeira deixa de ser alvo de toque; saem o modo bandeira e o botão (#225)`.

---

### Task 2: o gesto de arrastar a bandeira a partir do castelo

**Arquivos:**
- Criar: uma peça pequena e pura para o estado do gesto (por exemplo `jogo/telas/partida/arrasto_da_bandeira.gd`), testável sem tela
- Modificar: `jogo/telas/partida/tela_partida.gd` (entrada: movimento e soltar), `roteador_do_toque.gd`, `desenho_da_bandeira.gd` (prévia), `dono_dos_paineis.gd` (abrir o castelo no soltar)
- Testes: `jogo/testes/apoio/toque_direto.gd` (ajudante `arrastar`), um arquivo novo `test_arrasto_da_bandeira.gd`, e os da Tarefa 1 que abrem o castelo pelo toque
- Modificar: `docs/GUIA_TESTE_MARCO_1.md` (perto das linhas 39-41, 52-61, 90, 116) e `docs/MARCO_1_CONFERENCIA.md`: dizer só como é agora

**Interfaces:**
- Consome: o roteador sem bandeira e o desenho da bandeira (Tarefa 1); `Mapa.posicao_mais_proxima` e `mover_bandeira` do núcleo.
- Produz: a constante do limiar (24 px na tela lógica de 1080) num lugar só; o ajudante de teste `arrastar(de: Vector2, ate: Vector2, passos: int)`.

- [ ] **Passo 1: testes da peça pura** (sem tela): apertou no castelo → pendente; movimento de 24 px ou menos → continua pendente; mais de 24 px → arrasto; soltar pendente → "abrir o castelo"; soltar arrastando em chão válido → "mover para o ponto"; soltar arrastando sobre o corpo do castelo → "portão"; soltar arrastando fora do chão → "cancelar"; cancelar por fora (pausa, fim) → volta ao repouso.
- [ ] **Passo 2: testes pela tela** (com o ajudante `arrastar`):
  - toque curto no castelo abre o painel no soltar (não no apertar) e não move a bandeira; com tropa selecionada, tira a seleção e abre;
  - arrasto do castelo até um ponto de rota, até um ponto da meia-lua e até a areia fora de rota: a bandeira termina no ponto que `posicao_mais_proxima` dá para o dedo; um único comando de mover; o painel não abre;
  - durante o arrasto, a bandeira é desenhada realçada no ponto encaixado do dedo, e a bandeira da partida não mudou ainda; com o dedo sobre a barra do topo ou fora do chão, é desenhada no lugar real;
  - arrasto que volta e solta sobre o corpo do castelo: bandeira no portão; arrasto que solta na barra do topo ou fora do chão: nada muda;
  - soltar no ponto em que a bandeira já está: nenhum comando;
  - o dedo passando por cima de tropa, torre, ponto de torre, sinalizador e barra do topo durante o arrasto: nada é selecionado, aberto ou chamado, e o soltar ainda chega à tela;
  - entrar no arrasto tira a seleção de tropa e fecha o card da torre e o painel da onda;
  - pausa tática: apertar e arrastar a partir do castelo não mostra prévia, não move e não abre o painel; pausa (inclusive por perda de foco) ou fim da partida no meio do arrasto: a prévia some e nada é movido;
  - apertar numa tropa parada no portão e arrastar: a tropa é selecionada no apertar; a bandeira não se move;
  - de 1920 a 3000 (de 60 em 60): o arrasto do centro do corpo do castelo até um ponto fixo da rota do meio deixa a bandeira no mesmo ponto do mapa.
- [ ] **Passo 3: rode e veja falhar.**
- [ ] **Passo 4: implemente.** Só o toque que começa no corpo do castelo fica pendente; os outros continuam agindo no apertar. Trate o movimento do mouse (não `ScreenDrag`).
- [ ] **Passo 5: atualize os dois documentos.**
- [ ] **Passo 6: suíte inteira verde.**
- [ ] **Passo 7: capturas por `SubViewport`** em 1080 × 1920 (no meio de um arrasto; depois de soltar numa rota; depois de soltar no castelo; painel do castelo aberto), em `C:/sistemas/arte-pixellab/capturas/`, prefixo `arrasto225_`, olhadas por quem implementa.
- [ ] **Passo 8: commit** `Tela: a bandeira é posicionada arrastando a partir do castelo (#225)`.
