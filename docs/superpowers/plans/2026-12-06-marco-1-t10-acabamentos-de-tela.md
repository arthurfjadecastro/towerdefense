# Marco 1 · T10 · Acabamentos de tela (#168) · Plano

> História pequena de tela da pilha do Marco 1 (épico #57). Três acabamentos achados na conferência final (#118). Decisões marcadas [C] são do construtor.

**Goal:** contagens de unidades no plural certo; nenhum botão da barra de ações aparecendo por trás do painel da onda; nas telas altas, o mapa logo abaixo da barra do alto, com a sobra de espaço embaixo.

**Spec:** issue #168; GDD §13 (tela); desenho `docs/superpowers/specs/2026-12-04-marco-1-nucleo-design.md`, seção 10.

## Global Constraints

- TDD. Suíte: `bash .github/scripts/rodar-testes-do-jogo.sh`, código 0, sem `SCRIPT ERROR`.
- `jogo/nucleo/` não muda (o texto do registro da partida, que é do núcleo, fica como está).
- Nada refeito por quadro sem necessidade. `tela_partida.gd` até 450 linhas.
- Em 1080 × 1920 e 1080 × 1440 nenhuma peça muda de lugar nem de tamanho (os testes de posição dessas duas alturas passam sem mudar valor).
- Commits citam `#168`.

## Review Focus

- Singular com 1, plural com 0 e com 2 ou mais, em todo texto de contagem da tela.
- Abrir e fechar o painel da onda devolve a barra de ações como estava (inclusive em pausa tática e no modo bandeira).
- Nas telas altas: toques no mapa caem no lugar certo depois de o mapa subir (tropa, torre, bandeira, castelo), e nenhum painel de baixo passa a cobrir mais mapa do que cobria.

---

## Task 1 · Plural nas contagens

Um ajudante só de tela (por exemplo `jogo/telas/partida/textos.gd`): `contagem(quantos: int, nome: String) -> String`, que devolve `1 Arqueiro`, `2 Arqueiros`, `10 Infantarias`, `3 Cavalarias`, `0 Arqueiros` [C: plural com "s" no fim do nome da ficha; serve para os nomes de hoje; nome que já termina em "s" não ganha outro]. Use em todo lugar da tela que escreve quantidade de unidades ou de inimigos (procure: painel do castelo, faixa da seleção, presets, painel da onda, card e resultado). Liste no relatório cada lugar trocado e cada teste antigo cujo texto esperado mudou (só a letra "s").

**Testes:** o ajudante com 0, 1, 2 e 10 e com um nome que já termina em "s"; painel do castelo com 1 e com 2 arqueiros; faixa da seleção com `2 Infantarias, 1 Arqueiro`; o resumo do painel da onda com mais de um inimigo do mesmo tipo.

## Task 2 · Nada por trás do painel da onda

Com o painel da onda aberto, a barra de ações (`Pausa`, `1x`, `Bandeira`, `Castelo`) some, como já acontece com o painel do castelo e o card da torre; fechado o painel, volta. A regra mora no `DonoDosPaineis`, num lugar só.

**Testes:** abrir o painel da onda esconde a barra; fechar devolve; em pausa tática e depois de antecipar (o painel fecha) a barra está como devia; a matriz dos painéis que já existe continua passando.

## Task 3 · Telas altas

Hoje, em 1080 × 2340 e 2520, o mapa fica embaixo e sobra uma faixa vazia entre a barra do alto e o mapa; os painéis de baixo cobrem o mapa. Passa a ser [C]: nas alturas maiores que 1920, o mapa encosta logo abaixo da barra do alto (com a mesma folga que há em 1920), e a sobra fica embaixo. A barra de ações, a faixa da seleção e os painéis continuam ancorados embaixo da tela.

Meça antes (captura e números: topo e base do mapa na tela, em cada altura) e depois. Se a mudança exigir mexer em mais do que a posição vertical da vista do mapa (por exemplo, a câmera e os toques dependem de um valor espalhado), pare ao fim da Task 2 e relate com os números: esta parte pode virar história própria.

**Testes:** em 2340 e 2520, o topo do mapa na tela fica a no máximo a mesma folga de 1920 abaixo da barra do alto; a parte do mapa coberta pelo painel do castelo aberto é menor que antes (ou zero); toques: tropa, ponto de torre, castelo e bandeira caem no alvo certo nas duas alturas; em 1920 e 1440 os retângulos do mapa na tela são iguais aos de antes.

## Task 4 · Conferir com os olhos

Capturas `t10_` no PC (540 × 960, e 540 × 1170 para a tela alta) e na web (540 × 1170): painel do castelo com plural; painel da onda aberto sem botão por trás; tela alta com o mapa em cima e o painel do castelo aberto embaixo. Na web, na tela alta, a volta principal com toques de verdade (comprar, mover a bandeira, selecionar e mandar, construir torre).
