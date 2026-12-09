# Marco 1 · T9 · Tocar na torre com tropas ao lado (#163) · Plano

> História pequena de tela da pilha do Marco 1 (épico #57), aberta por um defeito de uso achado na conferência final (#118). Vem depois da R1. Decisões marcadas [C] são do construtor.

**Goal:** com tropas paradas ao lado de uma torre ou de um ponto de torre, o jogador consegue tocar na torre e abrir o card dela, sem perder o toque nas tropas.

**O problema, como foi achado:** na fase jogada pela tela (`test_fase_inteira_na_tela.gd`), a partir dos 5 min 30 s a torre do ponto entre as rotas A e B ficou sem nenhum lugar livre para o dedo. As tropas em fileira ao lado dela têm área de toque com folga e lado mínimo (`AlvoDoToque`: folga 16, lado mínimo 120), que cobre a torre; e o roteador (`roteador_do_toque.gd`) dá o toque à tropa antes de olhar a torre. Leia a seção "A torre coberta pelo toque das tropas" de `.superpowers/sdd/marco-1/r1-relatorio.md`.

**Architecture:** a prioridade continua num lugar só, o `RoteadorDoToque`. Muda uma coisa: tropa e torre deixam de ser "primeiro uma, depois a outra" e passam a disputar o toque pelo centro mais perto do dedo. A seleção de tropa e a ligação das torres ganham cada uma uma consulta sem efeito ("o que este toque pegaria e a que distância do centro"); o roteador decide e só então chama quem ganhou.

**Spec:** GDD §5.4 (cada tropa tem a sua área de toque), §9 e §13; desenho `docs/superpowers/specs/2026-12-04-marco-1-nucleo-design.md`, seção 10 (prioridade do toque).

## A regra [C]

1. No modo normal, o toque abaixo da barra do topo é testado contra as tropas (como hoje, pelo `AlvoDoToque`) e contra as torres e pontos de torre (como hoje: o corpo da torre na tela e, depois, o ponto no chão).
2. Só um dos dois pegou: é dele, como hoje.
3. Os dois pegaram: ganha o que tem o **centro na tela mais perto do dedo**. O centro da tropa é o centro da área dela na tela (o mesmo que o `AlvoDoToque` usa). O centro da torre é o centro do que foi tocado: o do corpo da torre na tela, se o toque caiu no corpo; o do ponto de torre na tela, se caiu no chão do ponto.
4. Empate (distâncias iguais): a tropa, como era.
5. O resto da prioridade não muda: ordem para a tropa selecionada, castelo, nada. Modo bandeira, pausa tática, partida encerrada: como hoje.

## Global Constraints

- TDD. Suíte: `bash .github/scripts/rodar-testes-do-jogo.sh`, código 0, sem `SCRIPT ERROR`.
- `jogo/nucleo/` não muda. A tela não decide regra de jogo: isto é só "o que o dedo quis tocar".
- As consultas novas não têm efeito (não selecionam, não abrem card): quem age é o roteador, uma vez.
- Os testes de prioridade do toque que existem passam sem mudar valor esperado, salvo os que fixavam "tropa ganha da torre em sobreposição" (liste cada um, com antes e depois).
- `tela_partida.gd` não passa de 450 linhas.
- Funciona em 1080 × 1920, 2340, 2520 e 1440.
- Commits citam `#163`.

## Review Focus

- O toque nunca é tratado duas vezes (seleciona a tropa E abre o card) nem cai no vazio quando os dois pegaram.
- A tropa de 2 unidades ao lado da torre continua selecionável tocando em cima dela (hipótese H-04: 10 seleções sem erro).
- Com a tropa em cima do ponto de torre vazio (parada ali por ordem), dá para tocar nos dois.
- Pausa tática: o toque na torre com tropa ao lado abre o card só para olhar, como hoje.

---

## Task 1 · O toque disputado pelo centro mais perto

**Arquivos:** `jogo/telas/partida/roteador_do_toque.gd`, `selecao_de_tropa.gd`, `ligacao_das_torres.gd` (e `vista_do_mapa.gd` se o centro do corpo da torre na tela precisar de consulta); testes em `jogo/testes/telas/partida/test_toque_no_mapa.gd` (ou no arquivo de testes do roteador).

**Testes:**
- torre construída com uma tropa parada na vaga ao lado, de modo que as duas áreas contenham o ponto: toque no centro do corpo da torre → abre o card, a seleção não muda; toque no centro da tropa → seleciona a tropa, o card não abre;
- ponto de torre vazio com tropa ao lado: o mesmo, tocando no centro do ponto;
- tropa parada exatamente em cima de um ponto de torre vazio: toque no centro da tropa → tropa; toque na borda do ponto, do lado oposto à tropa → ponto;
- distâncias iguais (monte com um ponto no meio do caminho entre os dois centros) → tropa;
- só tropa no toque e só torre no toque: como antes;
- com tropa selecionada, toque na torre com outra tropa ao lado → abre o card, e a ordem não é dada;
- pausa tática: o toque na torre com tropa ao lado abre o card; nenhuma ordem; a seleção por toque na tropa continua valendo;
- cada toque produz no máximo um efeito (conte seleções mudadas e cards abertos);
- nas quatro alturas: a cena "torre entre duas tropas em fileira" tem pelo menos um ponto da torre que abre o card e, para cada tropa, pelo menos um ponto que a seleciona.

## Task 2 · A fase inteira com as torres tocáveis

- Em `test_fase_inteira_na_tela.gd`: se o roteiro contornava o problema (evoluía a torre antes de as tropas chegarem, ou tirava tropas de perto), volte ao jeito natural: evoluir a torre com as tropas no lugar. Acrescente a asserção de que, em nenhum momento da partida, uma torre construída fica sem ponto tocável (amostre a cada 200 passos: tocar no centro do corpo de cada torre abriria o card).
- Tire do `docs/GUIA_TESTE_MARCO_1.md` a "coisa conhecida" da torre atrás das tropas e, em `docs/MARCO_1_CONFERENCIA.md`, mude a pendência para "consertada na T9 (#163)".
- Atualize a seção 10 do desenho (prioridade do toque) com a regra.

## Task 3 · Conferir com os olhos

Capturas `t9_` no PC (540 × 960) e na web: a torre entre tropas em fileira, o card aberto por toque de verdade em cima da torre, e a tropa ao lado selecionada por toque de verdade em cima dela.
