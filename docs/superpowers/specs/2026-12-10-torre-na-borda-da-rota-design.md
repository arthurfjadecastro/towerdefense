# Torre na borda da rota, com raio e ataque pela metade — desenho (#202)

**Pedido do John (ajustes do MVP, 08/12/2026):** posicionar todos os pontos de construção de torre junto à borda da rota. Reduzir o raio da torre em 50% e o ataque em 50%. Os números novos passam a valer e as metas de tempo para matar (`docs/STATUS_V0.md`) são refeitas depois do teste. A evolução continua como decidido no #68: no Marco 1 a torre evolui 2 vezes só com Ouro.

## Como é hoje
- Quatro pontos de torre entre as rotas, a 4,2 a 8,5 u do eixo da rota mais próxima (a rota tem 5 u de largura).
- Torre base: ataque 15, raio 9. Evoluções 1 e 2: ataque 19, raio 10,5. Com esses raios uma torre alcança mais de uma rota.

## Como fica (opção A do pedido de resposta #241, a recomendada, construída enquanto o John responde)
1. **Raio e ataque exatamente pela metade, em todos os níveis:** base 7,5 de ataque e 4,5 de raio; evoluções 9,5 e 5,25. Flechas, intervalo, custos (300, 150, 300 de Ouro) e as duas evoluções não mudam.
2. **Cada ponto vai para junto da borda da rota mais próxima dele hoje:** o primeiro para a rota A, o segundo para a rota C, o terceiro para a rota B, o quarto para a rota C. "Junto à borda" = o centro do ponto a 3,5 u do eixo da rota (1,0 u fora da borda): a base da torre (1,2 de raio) quase toca a borda e nada passa por cima dela.
3. **Como cada ponto é movido:** acha-se o ponto do eixo da rota mais próximo do ponto atual e anda-se dali 3,5 u para o mesmo lado em que o ponto já está. Assim cada torre fica o mais perto possível de onde estava.
4. **Restrições de posição:** o ponto fica dentro dos limites do mapa, fora da área do castelo (a meia-lua) com folga de 1,5 u (o raio do disco), a 3,5 u ou mais do eixo de qualquer outra rota e das travessias até o portão, e a 3,0 u ou mais (dois discos) de outro ponto. Se o ponto movido ferir uma restrição, desliza-se ao longo da rota, afastando-se do castelo, até caber.

## Consequências que o John vê no teste (vão no PR)
- Cada torre passa a alcançar uma rota só: a base cobre cerca de 5,7 u do comprimento da rota; a evoluída, 7,8 u.
- O dano por rajada cai pela metade; a meta "torre base mata um inimigo fraco em 3 a 4 s" deixa de valer (o teste dela fica pendente, com o motivo, até as metas serem refeitas).
- A rota A fica com um ponto, a B com um e a C com dois.

## O que não muda
- Regras da torre no núcleo (alvo, flechas, evolução, custo), o card da torre, o toque no ponto.

## Como é construído
- Só dados e testes: `jogo/dados/fases/praia_de_troia.tres` (pontos) e a ficha da torre (ataque e raio por nível).
- Validação nova em `Mapa.problemas()`/`FichaFase.problemas()`: ponto de torre dentro dos limites, fora da área do castelo e a pelo menos 3,5 u do eixo de toda rota (hoje só um teste confere isso).
- Os textos do card saem dos dados (duas casas, como já é).

## Abordagens
- **A (escolhida): encostada na borda (3,5 u do eixo).** Junto à borda sem invadir o caminho; é a distância mínima que o teste da fase já exige.
- B: centro em cima da borda (2,5 u). Cobre mais rota (7,5 e 9,2 u), mas metade da base fica dentro da faixa e as tropas largas passam por cima do desenho. É a opção B do pedido #241; trocar é mudar quatro posições.
- C: manter os pontos e só reduzir o raio. Dois dos quatro pontos deixam de alcançar qualquer rota.

## Critérios de aceite (da issue)
- Todos os pontos de torre ficam junto à borda da rota.
- Raio e ataque da torre são 50% dos valores atuais, em todas as evoluções.
- No Marco 1 a torre continua evoluindo 2 vezes só com Ouro (#68).
- O John testa no celular e confirma.
