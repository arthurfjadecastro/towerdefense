# Castelo maior, com raio em meia-lua de uma lateral à outra: plano de implementação

> **Para quem executa:** SUB-SKILL OBRIGATÓRIA: use superpowers:subagent-driven-development (recomendado) ou superpowers:executing-plans para implementar este plano tarefa a tarefa. Os passos usam caixas (`- [ ]`).

**Objetivo:** a área do castelo vira uma meia-lua de uma lateral do mapa à outra, valendo como regra, e o castelo desenhado fica 29 % maior (issue #201, pedido do John).

**Arquitetura:** o núcleo ganha `centro_do_castelo`, separado do portão; a área continua um círculo, cortado pelos limites do mapa. Nos dados da praia: centro (0, 36), raio 20, rotas cortadas no arco novo. A tela desenha a meia-lua, pergunta ao núcleo onde é castelo e aumenta o desenho do castelo.

**Tecnologia:** Godot 4.7.2 (GDScript), testes com GUT em `jogo/testes/`.

**Desenho:** `docs/superpowers/specs/2026-12-09-castelo-maior-meia-lua-design.md` (leia inteiro antes: traz o levantamento com arquivo e linha e os números; em conflito com este plano, vale o desenho).

## Restrições globais

- Tudo em português: identificadores, comentários, textos, testes, commits.
- Esta história muda regra: só o que o desenho diz. Não muda onde o inimigo tira a vida (portão), o caminho dele (rota + reta até o portão), as vagas das tropas, pontos de torre, nem números de combate.
- Dados antigos e a fábrica de teste (`jogo/testes/apoio/fabrica.gd`) continuam valendo sem informar `centro_do_castelo`: nesse caso o centro é o portão.
- Sem `MultiMesh` e sem uniformes por instância (o export web usa o renderizador Compatibility). Sem animação nova.
- Alturas de tela que existem em aparelho: 1920 a 3000, com largura 1080. Varreduras novas de 1920 a 3000, de 20 em 20.
- Suíte do jogo: `GODOT="C:/Users/arthu/ferramentas/godot/4.7.2/Godot_v4.7.2-stable_win64_console.exe" bash .github/scripts/rodar-testes-do-jogo.sh` na raiz (antes da primeira vez: `"$GODOT" --headless --path jogo --import`). Hoje: 1670 de 1670. Verde em todo commit, sem `SCRIPT ERROR` e sem aviso novo.
- Teste antes do código (vermelho, verde, refatorar).
- Antes de cada commit: `git status -sb` tem de mostrar o ramo `marco-1/a3-castelo-maior` (nunca "HEAD (no branch)"). Não faça `git checkout` de commit nem mude de ramo.
- Commits citam `#201` e terminam com `Co-Authored-By: Claude Fable 5.2 <noreply@anthropic.com>`.
- Sem acesso de escrita ao GitHub (nada de `gh`, nada de `git push`). Não mexer em `tools/`, `.github/`, `.claude/`, `GGD oficial/`.

## Foco da revisão

1. Ponto dentro do raio mas fora dos limites do mapa (abaixo de y = 36): não é castelo; `posicao_mais_proxima` nunca devolve ponto fora dos limites. (Tarefa 1)
2. Ficha sem `centro_do_castelo` (fábrica, dados antigos): tudo se comporta como antes, com os mesmos valores esperados nos testes do núcleo. (Tarefa 1)
3. O tempo do inimigo até o portão e os testes que jogam a fase inteira: nenhuma faixa de balanceamento estoura sem aviso. (Tarefa 1)
4. Tropa mandada para um canto da meia-lua (perto de x = ±19, y = 35): o destino é aceito, o caminho não sai do mapa e a tropa aparece inteira na tela. (Tarefas 1 e 2)
5. Castelo com 18 u de largura: não cobre portão, tropas paradas (inclusive fileiras de trás), bandeira, etiqueta nem fim de rota, e o mapa não encolhe na tela, de 1920 a 3000. (Tarefa 2)

---

### Task 1: a área do castelo com centro próprio, e a praia em meia-lua

**Arquivos:**
- Modificar: `jogo/nucleo/` (a ficha da fase com `centro_do_castelo`; `jogo/nucleo/mapa/mapa.gd`), `jogo/dados/fases/praia_de_troia.tres`, `jogo/testes/apoio/mapa_da_praia.gd` (se copia o raio ou o portão), e na tela só o mínimo para a suíte ficar verde (`jogo/telas/partida/vista_do_mapa.gd`: a área de movimento passa a usar `mapa.dentro_do_castelo`)
- Testes: `jogo/testes/nucleo/.../test_mapa.gd`, `test_fase_praia.gd`, e os que afirmam o fim das rotas ou o raio 7

**Interfaces:**
- Produz: `FichaFase.centro_do_castelo: Vector2` (sem valor = portão), `Mapa.centro_do_castelo: Vector2`, `Mapa.dentro_do_castelo(p: Vector2) -> bool` (a até um raio do centro e dentro dos limites).
- A Tarefa 2 usa `mapa.centro_do_castelo`, `mapa.raio_do_castelo`, `mapa.limites` e `mapa.dentro_do_castelo` para desenhar a meia-lua.

- [ ] **Passo 1: testes do núcleo** (num mapa de teste com centro fora do portão, por exemplo limites de −20 a 20 em x e de 0 a 40 em y, portão (0, 31), centro (0, 40), raio 20; e os existentes com a fábrica, sem mudar valor esperado):
  - `dentro_do_castelo`: (0, 31) sim; (19, 39) sim; (0, 20) na borda sim; (0, 19,9) não; (0, 41) não (dentro do raio, fora dos limites);
  - `posicao_mais_proxima`: ponto dentro devolve o próprio ponto; ponto fora, longe das rotas, devolve um ponto do arco a um raio do centro e dentro dos limites; ponto fora dos limites, abaixo de y = 40, devolve ponto com y ≤ 40;
  - `problemas`: fim de rota a mais de 0,05 do arco; portão fora do castelo; ficha sem `centro_do_castelo` usa o portão e não acusa nada novo.
- [ ] **Passo 2: testes dos dados da praia:** centro (0, 36), raio 20, portão (0, 27); cada rota termina a 20 (± 0,05) do centro; rotas de 50 a 65 u; tempo de 40 a 55 s; torres fora do castelo; o comprimento do caminho do inimigo de cada rota = rota + reta até o portão.
- [ ] **Passo 3: rode e veja falhar.**
- [ ] **Passo 4: implemente** o núcleo e corte as três rotas da praia no arco novo (cruzamento exato; nenhum outro ponto de rota muda).
- [ ] **Passo 5: suíte inteira.** Ajuste os testes da tela que afirmavam o círculo de 7 só o necessário para refletir a regra nova (a Tarefa 2 cuida do desenho). Se um teste de balanceamento, de meta de status ou de fase inteira mudar de resultado, PARE e devolva os números (qual teste, valor antes e depois) em vez de mexer na faixa.
- [ ] **Passo 6: commit** `Regra: a área do castelo ganha centro próprio e a praia vira meia-lua (#201)`.

---

### Task 2: a meia-lua desenhada e o castelo maior

**Arquivos:**
- Modificar: `jogo/telas/partida/vista_do_mapa.gd` (meia-lua, castelo, etiqueta, caixa de toque, enquadramento), e o que depender do tamanho do castelo (`alvo_do_toque.gd`, `desenho_da_bandeira.gd` se preciso)
- Testes: `jogo/testes/telas/partida/test_vista_do_mapa.gd`, `test_bandeira_e_castelo_no_mapa.gd`, `test_tropas_no_fim_das_rotas.gd`, `test_roteador_do_toque.gd`, `test_selecao_de_tropa.gd`, `test_painel_do_castelo_na_tela.gd`, `test_mapa_nas_telas_altas.gd`
- Modificar: `docs/GUIA_TESTE_MARCO_1.md` e `docs/MARCO_1_CONFERENCIA.md`, onde descrevem o círculo do castelo e o tamanho dele

**Interfaces:**
- Consome: `mapa.centro_do_castelo`, `mapa.raio_do_castelo`, `mapa.limites`, `mapa.dentro_do_castelo` (Tarefa 1).

- [ ] **Passo 1: testes**
  - a meia-lua desenhada: na base (y = 36) vai de x = −20 a x = +20; o topo fica em y = 16; nenhum ponto da malha fica fora dos limites do mapa; em 1920 ela toca as duas laterais da tela na base (± 4 px);
  - a área de movimento com tropa selecionada bate com `dentro_do_castelo` em pontos dentro, na borda e logo fora do arco, e num canto (19, 35);
  - o castelo: largura 18 u, proporção do desenho mantida, base na borda de baixo do mapa; o topo da muralha não passa da linha do portão; de 1920 a 3000, o desenho e a caixa de toque não cobrem o portão, tropa parada (três tropas de 10 nas vagas do portão, com as fileiras de trás), bandeira, etiqueta `Castelo` nem o fim de nenhuma rota;
  - a etiqueta `Castelo` continua acima do portão desenhado, na mesma posição relativa ao desenho;
  - em 1920, a altura de tela ocupada pelos limites do mapa não diminui em relação ao começo desta história (meça antes de mexer e ponha o número no teste);
  - uma tropa mandada para (19, 35) aparece inteira dentro da tela em 1920 e em 3000;
  - as propriedades das histórias anteriores continuam verdes (sem fundo vazio; disputa no portão; pano com 60 px livres).
- [ ] **Passo 2: rode e veja falhar.**
- [ ] **Passo 3: implemente.**
- [ ] **Passo 4: atualize os dois documentos.**
- [ ] **Passo 5: suíte inteira verde.**
- [ ] **Passo 6: capturas por `SubViewport`** em 1080 × 1920 e 1080 × 2340 (partida com tropas no portão e uma tropa num canto da meia-lua; painel do castelo; modo bandeira com a bandeira dentro da meia-lua), em `C:/sistemas/arte-pixellab/capturas/`, prefixo `castelo201_`, olhadas por quem implementa.
- [ ] **Passo 7: commit** `Tela: a meia-lua do castelo desenhada e o castelo 29 % maior (#201)`.
