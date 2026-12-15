# Economia: 500 de Ouro, 700 de Comida, sem renda por segundo e abate pela metade — desenho (#208)

**Pedido do John (ajustes do MVP, 08/12/2026):** começar a partida com 500 de Ouro e 700 de Comida. Remover o ganho de Ouro e Comida por segundo; todo o resto continua (o Favor segue vindo por tempo, e o extra de até 10% ao antecipar continua). Reduzir em 50% o Ouro e a Comida por inimigo abatido, arredondando para cima: nível 1 rende 8 de Comida e 4 de Ouro; nível 2, 9 e 5; nível 3, 10 e 5.

## Como é hoje
- A partida começa com 1000 de Comida e 1000 de Ouro e, depois da primeira onda, rende 1 de cada por segundo.
- Abate: nível 1 rende 15 de Comida e 8 de Ouro; nível 2, 18 e 9; nível 3, 20 e 10.
- Antecipar a onda paga os segundos pulados vezes a renda por segundo, mais um extra de até 10% do que a onda rende em abates.

## Como fica
1. **Saldo inicial:** 700 de Comida e 500 de Ouro.
2. **Sem renda por segundo:** as duas rendas da fase passam a 0. O mecanismo da renda continua no núcleo (o GDD ainda a descreve e ela pode voltar); com 0 nada entra.
3. **Abate pela metade, arredondando para cima:** 8 e 4 (nível 1), 9 e 5 (nível 2), 10 e 5 (nível 3), nos nove inimigos.
4. **Antecipar:** a regra não muda. Sem renda, o prêmio de antecipar fica só com o extra de até 10% do que a onda rende em abates; o botão "Antecipar (+N Comida, +N Ouro)" mostra esse valor.

## O que não muda
- Custos das tropas (50, 70 e 110 de Comida) e da torre (300 para construir, 150 e 300 para evoluir), retorno de 15% por unidade morta, o extra da antecipação.
- O Favor: não existe no jogo ainda (é de um marco futuro); o critério "o Favor continua vindo por tempo" não tem o que conferir agora e fica registrado para quando ele entrar.

## Consequências que o John vê no teste (vão no PR)
- Com 500 de Ouro cabe uma torre e a primeira evolução; a segunda torre só vem com o Ouro dos abates.
- Com 700 de Comida cabem, por exemplo, 10 infantarias, ou 14 arqueiros, ou 6 cavalarias.
- Com o triplo de inimigos e o abate pela metade, a fase rende em abates cerca de 4464 de Comida e 2286 de Ouro (antes: 2843 e 1488 em abates, mais uns 700 de cada pela renda).

## Como é construído
- Só dados e testes: `praia_de_troia.tres` (saldo e rendas) e as nove fichas de inimigo (prêmio por abate).
- O roteiro das partidas de teste é refeito para caber no orçamento novo: hoje ele monta três torres (900 de Ouro) e 930 de Comida em tropas no primeiro passo.

## Abordagens
- **A (escolhida): zerar a renda nos dados e manter o mecanismo.** Cumpre o pedido sem mexer em regra; a renda pode voltar por dados.
- B: tirar a renda do núcleo (campo, chamada por passo, linha do registro). Mais limpo se a renda nunca voltar, mas mexe no registro das partidas e no GDD por uma decisão de balanceamento ainda em teste.

## Critérios de aceite (da issue)
- A partida começa com 500 de Ouro e 700 de Comida.
- Não há ganho de Ouro nem de Comida por segundo.
- O Favor continua vindo por tempo.
- O abate rende metade, arredondado para cima (8/4, 9/5, 10/5).
- O John testa no celular e confirma.
