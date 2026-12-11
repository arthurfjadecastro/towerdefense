# Acelerar o ritmo da partida: abate em dobro, início 50% maior e todos 40% mais rápidos — desenho (#250)

**Pedido do John (10/12/2026, autorizado pelo Arthur em 11/12):** as partidas estão lentas. O ouro e a comida de cada inimigo derrotado passam a valer o dobro, tropas e inimigos andam 40% mais rápido, e o ouro e a comida do início sobem 50%.

## Como é hoje (topo do pacote de ajustes, PR #249)
- A partida começa com 700 de Comida e 500 de Ouro, sem renda por segundo.
- Abate (Comida, Ouro): nível 1 rende 8 e 4; nível 2, 9 e 5; nível 3, 10 e 5.
- A velocidade 1,0 (infantaria e arqueiro) vale 1,2 unidade de mapa por segundo (`velocidade_base` da fase). Cavalaria do jogador 1,6 vez isso; cavalaria inimiga 1,5 vez.
- A infantaria leva de 41,8 a 43,2 s para atravessar uma rota e de 51,0 a 53,7 s até o portão.

## Como fica
1. **Abate em dobro:** 16 e 8 (nível 1), 18 e 10 (nível 2), 20 e 10 (nível 3), nos nove inimigos.
2. **Início 50% maior:** 1050 de Comida e 750 de Ouro. A renda por segundo continua 0.
3. **Todos 40% mais rápidos:** `velocidade_base` da praia passa de 1,2 para 1,68. Tropas, inimigos, blocos e reagrupamento seguem a base, então todos aceleram na mesma proporção.
4. **Antecipar:** a regra não muda; como o prêmio é uma fração do que a onda rende em abates, ele dobra junto (onda 2 no primeiro passo da janela: de +31 e +16 para +62 e +31).

## Decisões
- **"O dobro do que dá hoje" conta sobre o pacote** [proposta, pedido #257 ao John]: a história foi aberta depois do link do pacote, que é a versão em teste. Sobre a versão principal antiga os números seriam 1500 e 1500 no início e 30 e 16 no abate.
- **A velocidade muda na base da fase, não nas doze fichas** [construtor]: uma linha, mantém a convenção "1,0 é a infantaria" das fichas e da tabela de status, e não toca nos testes de regra feitos com fichas de fábrica.
- **A faixa do tempo de travessia acompanha os 40%** [construtor]: a faixa de 40 a 55 s era ponto de partida (#74). Passa a 28 a 40 s (a mesma faixa dividida por 1,4, com folga), para a rota e para a rota mais a travessia do castelo.
- **Os 40% das tropas e os 50% da história do movimento (#204)** [pedido #258 ao John]: aqui entram só os 40%. A #204 não é tocada.
- **O GDD não muda nesta história:** ele já diverge dos números desde a economia nova (#208) e é atualizado de uma vez depois da homologação do pacote.

## O que não muda
- Nenhum arquivo de `jogo/nucleo/`. Custos de tropas e torres, retorno por unidade morta, extra da antecipação, quantidades e intervalos das ondas (75 s por onda, blocos a cada 12,5 s), vida, ataque e defesa de todos.
- A velocidade das flechas (20 unidades por segundo) e a cadência de tiro.
- A animação de andar (10 quadros por segundo, fixa).

## Consequências que o John vê no teste (vão no PR)
- A infantaria atravessa a rota em cerca de 30 s e chega ao portão em 36 a 38 s (antes 42 a 43 s e 51 a 54 s).
- A torre e os arqueiros dão cerca de 29% menos tiros em quem só passa, porque o inimigo fica menos tempo no raio.
- Com 750 de Ouro cabem a torre e as duas evoluções, ou duas torres e uma evolução, já no começo. Com 1050 de Comida cabem 21 infantarias, 15 arqueiros ou 9 cavalarias.
- A fase inteira passa a render em abates 8928 de Comida e 4572 de Ouro (antes 4464 e 2286).
- Os blocos ficam mais espaçados no mapa (de 15 para 21 unidades entre blocos de infantaria). Numa rota só de cavalaria, o último bloco chega ao portão quase junto com a onda seguinte.
- O pé das unidades "patina" um pouco mais, porque a animação de andar não acompanha a velocidade. Só visual; fica anotado para avaliação.

## Abordagens
- **A (escolhida): base da fase e dados.** Só `praia_de_troia.tres`, nove fichas de inimigo e testes.
- B: multiplicar a velocidade das doze fichas por 1,4. Quebra a convenção das fichas, muda a tabela de status e deixa enganosos os testes que assumem a infantaria em 1,0.

## Critérios de aceite (da issue)
- Cada inimigo derrotado dá o dobro de ouro e o dobro de comida que dá hoje.
- As tropas andam 40% mais rápido que hoje.
- Os inimigos andam 40% mais rápido que hoje.
- O ouro e a comida do início da partida são 50% maiores que hoje.
- Os testes automáticos passam com os valores novos.
