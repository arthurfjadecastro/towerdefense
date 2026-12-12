# Ondas em blocos, com o triplo de inimigos — desenho (#207)

**Pedido do John (ajustes do MVP, 08/12/2026):** os inimigos andam em blocos, como as tropas do jogador. Triplicar a quantidade de inimigos por onda. Distribuir os blocos em intervalos iguais durante o tempo da onda. Exemplo: em 75 segundos, 30 inimigos saem em 6 blocos de 5, um a cada 12,5 segundos. Combina com o comentário dele no #181: ter inimigo vivo até a onda seguinte.

## Como é hoje
- Cada onda é uma lista de grupos (inimigo, quantidade, rota, atraso, espaçamento). Os inimigos entram um a um, a cada 1,5 s, e toda onda termina de entrar entre 10,5 e 19 s dos 75 s.
- O núcleo só guarda a distância de cada inimigo na rota. O lugar lateral é do desenho: cinco faixas na largura da rota, pela identidade do inimigo.
- A fase tem 179 inimigos (10 a 23 por onda).

## Como fica (opção A do pedido de resposta #240, a recomendada, construída enquanto o John responde)
1. **Triplo:** a quantidade de cada grupo é multiplicada por 3, mantendo tipo, nível e rota. A fase passa a 537 inimigos (30 a 69 por onda).
2. **Blocos de um tipo só, por rota:** em cada rota, cada grupo vira blocos de até 5 inimigos iguais, de tamanhos parecidos: `n = ceil(quantidade / 5)` blocos; os primeiros `quantidade mod n` com um a mais (12 viram 4+4+4; 24 viram 5+5+5+5+4).
3. **Lado a lado:** os inimigos de um bloco entram no mesmo passo e andam juntos, na mesma distância da rota; o desenho já os espalha pelas cinco faixas.
4. **Intervalos iguais:** os blocos de uma rota saem na ordem dos grupos da lista, o primeiro no instante 0 da onda e os seguintes a cada `espera_entre_ondas / número de blocos da rota` (75 s na praia). Cada rota tem o seu ritmo. Onda 1: 6 blocos de 5, um a cada 12,5 s.
5. **Antecipar** continua somando a onda nova às que estão em campo; os blocos dela contam do instante em que ela começa.

## O que sai
- Os campos `atraso` e `espacamento` do grupo: a ordem dos grupos na lista e a regra acima dizem quando cada bloco sai.

## O que não muda
- Movimento, bloqueio, combate e prêmios; o painel da onda (soma por rota e por tipo, lida dos dados); os sinalizadores; o tempo entre ondas (75 s) e a janela de antecipação.

## Consequências que o John vê no teste (vão no PR)
- A pressão deixa de ser um pico no começo da onda e vira fluxo contínuo; o último bloco de uma onda entra pouco antes do sinalizador da seguinte.
- O orçamento de pontos por onda (10 + 3 por onda) triplica junto.
- Com as ondas espalhadas e o triplo de inimigos, o campo pode ter mais de 100 inimigos ao mesmo tempo no fim da fase. O desempenho é medido nesta história (PC, web) e relatado; em celular só no teste do pacote.

## Como é construído
- Peça pura nova no núcleo, `BlocosDaOnda`, que recebe a onda, o tamanho do bloco e a duração e devolve a lista de blocos (rota, grupo, quantidade, instante). `Ondas.iniciar_proxima` cria as entradas a partir dela.
- `FichaFase.tamanho_do_bloco` (5 na praia).
- Dados da praia: quantidades × 3; saem `atraso` e `espacamento`.
- As âncoras de partida inteira e os testes de dados das ondas são regravados, cada um com a nota "Mudou no #207".

## Abordagens
- **A (escolhida): regra no núcleo, dados simples.** Os dados dizem quem vem e por onde; a regra monta os blocos. Trocar a opção do John é trocar a regra num lugar só.
- B: escrever cada bloco à mão nos dados (um grupo por bloco, com o instante). 110 grupos escritos à mão e toda mudança de regra reescreve os dados.
- C: formação de inimigos no núcleo (lugar lateral, velocidade do mais lento). É a opção C do pedido: regra nova de movimento, fora do que o exemplo pede.

## Critérios de aceite (da issue)
- Os inimigos andam em blocos.
- Cada onda tem o triplo de inimigos da lista atual.
- Os blocos saem em intervalos iguais ao longo dos 75 s da onda.
- O John testa no celular e confirma.
