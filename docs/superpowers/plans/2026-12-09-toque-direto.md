# Toque direto no castelo e na bandeira, e seleção que fecha ao tocar fora: plano de implementação

> **Para quem executa:** SUB-SKILL OBRIGATÓRIA: use superpowers:subagent-driven-development (recomendado) ou superpowers:executing-plans para implementar este plano tarefa a tarefa. Os passos usam caixas (`- [ ]`).

**Objetivo:** tirar os botões Bandeira e Castelo do canto da tela, tornar a bandeira e o castelo alvos de toque no mapa, e fazer o toque no vazio fechar o que estiver aberto (issue #200, pedido do John).

**Arquitetura:** só a tela muda (`jogo/telas/partida/`). O `roteador_do_toque.gd` ganha a ordem nova de alvos; a seleção passa a ser uma coisa por vez; o modo bandeira avisa na linha da onda da barra do topo; saem `barra_de_acoes.gd` e `faixa_do_modo.gd`.

**Tecnologia:** Godot 4.7.2 (GDScript), testes com GUT em `jogo/testes/`.

**Desenho:** `docs/superpowers/specs/2026-12-09-toque-direto-design.md` (leia inteiro antes: traz o levantamento com arquivo e linha, a ordem do toque e os textos exatos; em conflito com este plano, vale o desenho).

## Restrições globais

- Tudo em português: identificadores, comentários, textos, testes, commits.
- `jogo/nucleo/` e os dados do mapa não mudam. O GDD (`GGD oficial/`) não muda nesta história.
- Sem `MultiMesh` e sem uniformes por instância (o export web usa o renderizador Compatibility). Sem animação nova.
- Área de toque mínima: 120 de lado.
- Alturas de tela que existem em aparelho: 1920 a 3000, com largura 1080 (abaixo de 1920 a janela ganha faixas laterais e mantém 1920 lógicos). As varreduras novas vão de 1920 a 3000, de 20 em 20; não apague varreduras antigas só por começarem em 1440.
- Suíte do jogo: `GODOT="C:/Users/arthu/ferramentas/godot/4.7.2/Godot_v4.7.2-stable_win64_console.exe" bash .github/scripts/rodar-testes-do-jogo.sh` na raiz (antes da primeira vez: `"$GODOT" --headless --path jogo --import`). Hoje: 1649 de 1649. Verde em todo commit, sem `SCRIPT ERROR` e sem aviso novo.
- Teste antes do código (vermelho, verde, refatorar).
- Commits citam `#200` e terminam com `Co-Authored-By: Claude Fable 5.2 <noreply@anthropic.com>`.
- Sem acesso de escrita ao GitHub (nada de `gh`, nada de `git push`). Não mexer em `tools/`, `.github/`, `.claude/`.

## Foco da revisão

1. Tropa parada no portão em cima da bandeira, com o castelo logo atrás: cada toque pega o alvo certo (unidades → tropa; pano → bandeira; muralha → castelo). (Tarefas 1 e 2)
2. Toque na beira da rota com tropa selecionada: até meia largura da rota mais 1 u do eixo é ordem; logo depois, fecha a seleção e não faz mais nada. (Tarefa 1)
3. Tocar na barra do topo ou dentro de um painel aberto: não fecha nada. (Tarefa 1)
4. Pausa tática: nenhuma ordem passa (mover, pôr bandeira, abrir castelo); "tocar fora fecha" continua valendo; ligar a pausa sai do modo bandeira. (Tarefas 1 e 2)
5. Modo bandeira com painel aberto ou tropa selecionada: entrar no modo fecha e tira a seleção; o aviso da linha da onda some em todas as saídas do modo e não briga com o aviso da pausa tática. (Tarefa 2)

---

### Task 1: uma seleção por vez, e o toque no vazio fecha

**Arquivos:**
- Modificar: `jogo/telas/partida/roteador_do_toque.gd`, `selecao_de_tropa.gd`, `dono_dos_paineis.gd`, `tela_partida.gd`, `vista_do_mapa.gd` (consulta da área de movimento e do corpo do castelo), e o que mais a seleção usar (`ligacao_das_torres.gd`, `card_da_torre.gd`)
- Testes: `jogo/testes/telas/partida/test_roteador_do_toque.gd`, `test_selecao_de_tropa.gd`, `test_torres_na_tela.gd`, `test_painel_do_castelo_na_tela.gd`, `test_dono_dos_paineis.gd`, `test_toque_no_mapa.gd`, `test_pausas_na_tela.gd`

**Interfaces:**
- Produz: uma consulta na tela `esta_na_area_de_movimento(chao: Vector2) -> bool` (dentro do raio do castelo, ou a até meia largura da rota + 1 u do eixo de alguma rota; montada sobre `Mapa.posicao_mais_proxima`, sem mudar o núcleo) e uma forma de o roteador pedir "feche o que estiver aberto" ao `DonoDosPaineis`/seleção.
- Produz: o castelo é alvo só pela caixa do corpo na tela (sai o "chão dentro do círculo").
- Nesta tarefa os botões Bandeira e Castelo e a `FaixaDoModo` continuam existindo e funcionando (a Tarefa 2 os apaga); o modo bandeira continua como hoje.

- [ ] **Passo 1: testes** (adapte os existentes; os que exigiam o contrário mudam de propósito, diga quais no relatório):
  - com tropa selecionada: toque no eixo de uma rota, e na beira (meia largura + 1 u), move; toque logo depois da beira, no mar e na areia entre rotas fecha a seleção, não dá ordem e não abre nada; toque dentro do raio do castelo (inclusive em cima do corpo do castelo) move;
  - com o card da torre aberto: toque no vazio fecha; toque numa tropa fecha o card e seleciona a tropa; toque em outra torre troca o card;
  - com o painel do castelo aberto: toque no vazio (parte do mapa que o painel não cobre) fecha;
  - com o painel da onda aberto: toque no vazio fecha;
  - sem nada aberto: toque no vazio não faz nada; toque no corpo do castelo abre o painel; toque no chão dentro do círculo do castelo, fora do corpo, não abre o painel;
  - abrir o card da torre ou o painel do castelo tira a seleção de tropa; selecionar tropa fecha card e painéis;
  - na pausa tática: toque no vazio fecha a seleção e os painéis que a pausa não fechou; nenhuma ordem passa;
  - toque na barra do topo e dentro de um painel aberto não fecha nada (o toque não chega ao roteador);
  - `esta_na_area_de_movimento`: eixo, beira, logo depois da beira, dentro e fora do raio, mar.
- [ ] **Passo 2: rode e veja falhar.**
- [ ] **Passo 3: implemente** a ordem do desenho, passos 1, 3 (sem a bandeira ainda), 4, 5 e 6.
- [ ] **Passo 4: suíte inteira verde.**
- [ ] **Passo 5: commit** `Tela: uma seleção por vez, e o toque no vazio fecha o que está aberto (#200)`.

---

### Task 2: bandeira e castelo tocados no mapa; saem os botões e a faixa do modo

**Arquivos:**
- Apagar: `jogo/telas/partida/barra_de_acoes.gd`, `jogo/telas/partida/faixa_do_modo.gd` (e os `.uid` deles)
- Modificar: `roteador_do_toque.gd`, `alvo_do_toque.gd`, `desenho_da_bandeira.gd`, `vista_do_mapa.gd`, `barra_do_topo.gd`, `dono_dos_paineis.gd`, `ligacao_do_castelo.gd`, `ligacao_das_pausas.gd`, `tela_partida.gd`
- Testes: os da Tarefa 1 mais `test_botoes_fora_das_rotas.gd` (saem os casos dos botões; o que protege as tropas no fim das rotas fica), `jogo/testes/test_principal.gd` e os outros arquivos que usam `%BotaoCastelo` (passam a abrir o painel tocando no corpo do castelo, por um ajudante de teste só em `jogo/testes/apoio/`)
- Modificar: `docs/GUIA_TESTE_MARCO_1.md` (perto das linhas 38-39, 55-57, 64, 76) e `docs/MARCO_1_CONFERENCIA.md` (perto das linhas 148, 153): dizer só como é agora

**Interfaces:**
- Consome: a ordem do toque e o "feche o que estiver aberto" da Tarefa 1; o mecanismo da linha da onda da `BarraDoTopo` (hoje `mostrar_a_pausa_tatica`).
- Produz: a `BarraDoTopo` com um jeito só de mostrar aviso de modo na linha da onda (pausa tática e modo bandeira; a pausa tem prioridade).

- [ ] **Passo 1: testes**
  - não existem na tela a barra de ações, os botões Bandeira e Castelo do canto, nem a faixa do modo;
  - tocar na bandeira entra no modo bandeira, tira a seleção de tropa e fecha os painéis; o botão Bandeira de dentro do painel do castelo continua entrando no modo;
  - no modo: a linha da onda mostra, em destaque, `Toque no mapa para pôr a bandeira. Toque nela para cancelar.` sem terceira linha em 1080; tocar no chão põe a bandeira (encaixada pelo núcleo) e sai; tocar na bandeira cancela sem mover; um sinalizador sai; ligar a pausa tática sai e a linha passa a mostrar o aviso da pausa; ao sair por qualquer caminho, a linha volta ao texto da onda;
  - com tropa selecionada, tocar em cima da bandeira é ordem de mover (a bandeira não é alvo);
  - disputa no portão, de 1920 a 3000 (de 20 em 20), com tropa de 10 parada no ponto da bandeira: o pano da bandeira tem pelo menos 60 px de altura fora da caixa de toque da tropa; tocar no centro do pano pega a bandeira; tocar no centro das unidades pega a tropa; tocar na muralha, fora das duas, abre o castelo; a área de toque da bandeira tem pelo menos 120×120;
  - a etiqueta `Castelo` aparece acima do portão, some com o painel do castelo aberto e, de 1920 a 3000, não cobre tropa parada no portão, bandeira, rota nem sinalizador;
  - a bandeira tem o disco na base e fica realçada enquanto o modo dura;
  - a tela de medida da folga de baixo (`SubViewport` em `vista_do_mapa.gd`) não existe mais na árvore depois de medir, e as propriedades das telas altas da história anterior continuam verdes.
- [ ] **Passo 2: rode e veja falhar.**
- [ ] **Passo 3: implemente** os passos 2 e 3 da ordem do toque (bandeira), o aviso de modo na barra, a bandeira maior com disco, a etiqueta do castelo; apague a barra de ações, a faixa do modo e as reservas de altura delas; solte a tela de medida.
- [ ] **Passo 4: atualize os dois documentos.**
- [ ] **Passo 5: suíte inteira verde.**
- [ ] **Passo 6: capturas por `SubViewport`** em 1080×1920 e 1080×2340 (partida com tropas no portão; modo bandeira; painel do castelo aberto; tropa selecionada) em `C:/sistemas/arte-pixellab/capturas/`, prefixo `toque200_`, olhadas por quem implementa.
- [ ] **Passo 7: commit** `Tela: bandeira e castelo tocados no mapa; saem os botões e a faixa do modo (#200)`.
