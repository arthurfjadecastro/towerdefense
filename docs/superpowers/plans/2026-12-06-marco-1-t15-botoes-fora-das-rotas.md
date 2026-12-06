# Marco 1 · T15 · Botões de ação fora das rotas (#180) · Plano

> História pequena de tela da pilha do Marco 1 (épico #57). Achado do Arthur jogando no celular: a barra de botões da direita cobre o trecho final da rota C, esconde as tropas paradas ali e recebe o toque que era para elas. Decisões marcadas [C] são do construtor; o Arthur confere no celular.

**Goal:** os quatro botões de ação (`Pausa`/`Continuar`, `1x`/`2x`, `Bandeira`, `Castelo`) ficam onde não há rota, em toda altura de tela, sem perder tamanho de toque.

**O achado, com números:** captura do iPhone do Arthur no navegador, onda 9, em pausa tática. Com as barras do navegador, a área do jogo tinha cerca de 1080 × 1876 (entre as alturas que os testes cobrem, 1440 e 1920). A coluna de quatro botões (240 de largura, 140 de altura cada) fica encostada à direita, na metade de baixo do mapa, e a rota C desce justamente por ali até o castelo: as tropas 2 e 4, paradas no fim da rota C, ficaram atrás dos botões `2x` e `Bandeira`.

**Architecture:** só tela. A `BarraDeAcoes` deixa de ser uma coluna única na lateral direita e passa a ter dois grupos, um em cada canto de baixo da área do mapa, onde o chão não tem rota (as três rotas convergem para o castelo, no meio de baixo). Quem decide a posição continua sendo a tela, num lugar só (`_posicionar_as_acoes`); quem esconde e mostra continua sendo o `DonoDosPaineis`.

**Spec:** issue #180; GDD §13 (tela da partida; o mapa não pode ficar escondido pela interface); hipótese H-04 (tocar na tropa certa).

## O desenho novo [C]

1. **Dois grupos de dois botões**, cada grupo com os botões um em cima do outro:
   - canto de baixo à **esquerda**: o tempo, `Pausa` (ou `Continuar`) em cima e `1x` (ou `2x`) embaixo;
   - canto de baixo à **direita**: os comandos, `Bandeira` em cima e `Castelo` embaixo.
2. **Tamanho:** os botões continuam com pelo menos 120 × 120 de área de toque e o mesmo tamanho de letra. A largura pode ser menor que os 240 de hoje se for preciso para não tocar numa rota, desde que `Continuar` caiba sem cortar.
3. **Posição:** cada grupo encostado na margem lateral do seu lado e na base da área do mapa (acima da faixa de baixo, onde aparecem o aviso da pausa tática, o modo bandeira e a tropa selecionada), como a coluna de hoje. Nas telas altas, onde sobra espaço embaixo do mapa, os grupos ficam nessa sobra.
4. **Regra dura:** nenhum botão cobre nenhuma das três rotas (a faixa inteira da rota, com a largura dela), a travessia do castelo, o corpo do castelo, um ponto de torre, uma torre construída nem um sinalizador, em nenhuma altura de 1440 a 3000. Se em alguma altura os cantos não bastarem com botões de 120, não invente outra disposição em silêncio: meça, mostre os números e proponha no relatório (pare ao fim da Task 1 com a suíte verde).
5. O resto não muda: os textos, o botão de pausa que vira `Continuar`, `Bandeira` e `Castelo` desligados na pausa tática, a barra inteira (os dois grupos) sumindo com painel aberto e voltando ao fechar, o modo bandeira.

## Global Constraints

- TDD. Suíte: `bash .github/scripts/rodar-testes-do-jogo.sh`, código 0, sem `SCRIPT ERROR`.
- `jogo/nucleo/` não muda. A tela não decide regra.
- Os nomes únicos dos botões (`%BotaoPausaTatica`, `%BotaoVelocidade`, `%BotaoBandeira`, `%BotaoCastelo`) e o da barra continuam valendo para os testes que já existem; se `%BarraDeAcoes` deixar de ser um nó só, os testes que medem o retângulo dela passam a medir os dois grupos (liste cada teste mudado, com o que media antes e o que mede agora).
- Nada refeito por quadro: a posição só é recalculada quando a tela é enquadrada de novo.
- `tela_partida.gd` até 450 linhas (hoje 443): se a conta da posição crescer, vai para a `BarraDeAcoes` ou para um ajudante.
- Funciona de 1080 × 1440 a 1080 × 3000. Commits citam `#180`.

## Review Focus

- O teste das rotas mede a faixa da rota de verdade (a linha do caminho com a largura da fase, projetada na tela pela câmera), não uma caixa aproximada.
- Alturas reais de celular com as barras do navegador: 1700, 1800, 1876 (a do Arthur) e 1900, além de 1440, 1920, 2160, 2340, 2520 e 3000.
- Tropas no trecho final de cada rota e nas vagas do portão ficam inteiras fora dos botões e são selecionadas pelo toque.
- Com painel aberto os dois grupos somem; nada fica por trás (a história #168 corrigiu isso para a coluna).
- A faixa de baixo (seleção, pausa tática, modo bandeira) não cruza os botões.

---

## Task 1 · Os dois grupos nos cantos

**Arquivos:** `jogo/telas/partida/barra_de_acoes.gd`, `tela_partida.gd` (`_posicionar_as_acoes`), `dono_dos_paineis.gd` se a barra deixar de ser um nó só; testes em `jogo/testes/telas/partida/test_pausas_na_tela.gd` (o teste dos quatro botões) e num arquivo novo `test_botoes_fora_das_rotas.gd`.

**Testes** (para cada altura da lista do Review Focus, com a praia de Troia):
- nenhum dos quatro botões cruza a faixa de nenhuma rota nem da travessia (amostre o caminho a cada 0,5 u, com a largura da fase, e projete na tela);
- nenhum cruza o corpo do castelo, os pontos de torre (com torre construída no nível mais alto), os sinalizadores, a barra do alto nem a faixa de baixo;
- cada botão tem pelo menos 120 × 120 e está inteiro dentro da tela; `Continuar` cabe sem cortar;
- `Pausa` e `1x` estão na metade esquerda da tela, `Bandeira` e `Castelo` na direita;
- uma tropa de 10 parada no último trecho de cada rota (a 3 u do fim) e três tropas nas vagas do portão: a área de cada uma na tela não cruza nenhum botão, e o toque no centro dela a seleciona;
- com cada painel aberto (castelo, card da torre, onda) os quatro botões não estão visíveis; fechando, voltam;
- 10 quadros parados não mudam a posição nem recalculam (contador).
Mutação: voltar os quatro para a coluna da direita derruba o teste das rotas nas alturas de 1700 a 1920.

## Task 2 · Conferir com os olhos e documentos

- Capturas `t15_` no PC (540 × 960 e 540 × 938, que é a proporção do celular do Arthur) e na web (540 × 938 e 540 × 1170): a partida com tropas paradas no fim das três rotas e os botões nos cantos; pausa tática (o botão vira `Continuar`); tropa selecionada com a faixa de baixo. Na web, com toques de verdade: pausar, acelerar, bandeira, castelo, e selecionar uma tropa no fim da rota C. Zero erro no console.
- `docs/GUIA_TESTE_MARCO_1.md`: onde o guia diz que os botões ficam "à direita, embaixo", diga o lugar novo (tempo à esquerda, comandos à direita). `docs/MARCO_1_CONFERENCIA.md`: a linha desta história e o número de testes.
- Desenho, seção 10: a posição dos botões.
