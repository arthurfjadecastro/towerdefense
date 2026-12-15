# Marco 1 sem bandeira: desenho curto (#233)

**Pedido do John (10/12/2026):** para simplificar o teste do núcleo, a bandeira sai do Marco 1. Toda tropa comprada nasce no portão do castelo e fica parada até o jogador mandá-la para algum lugar. Se a bandeira volta, depende da avaliação com outros jogadores. O escopo do MVP (D5) e o GDD §5.2 não mudam por enquanto.

**Decisão do Arthur (10/12/2026):** esta história entra no pacote atual no lugar da "Bandeira posicionada tocando no castelo e arrastando" (#225), que foi para o futuro. O desenho e o plano da #225 (`2026-12-10-bandeira-por-arrasto-*`) ficam no repositório como registro; não valem para o Marco 1.

## O que já está feito (commits da #225 reaproveitados)
- A bandeira não é alvo de toque; saíram o modo bandeira, o aviso "Toque no mapa para pôr a bandeira" e o botão Bandeira do painel do castelo.
- Tocar no corpo do castelo com uma tropa selecionada tira a seleção e abre o painel.

## O que falta
1. **A bandeira some da tela.** A tela da partida deixa de criar e de atualizar o desenho da bandeira (pano, mastro e disco). Se nada mais usar `desenho_da_bandeira.gd`, o arquivo e o teste dele saem.
2. **Os textos deixam de falar em bandeira.** A segunda linha do Comprar tropa é sempre "A tropa espera no portão". Depois de uma compra aceita, o aviso é sempre "Tropa no portão: feche e toque nela". Saem os textos "A tropa vai para a bandeira, …" e a contabilidade do lugar da bandeira que os escolhia.
3. **Os guias de teste** (`docs/GUIA_TESTE_MARCO_1.md`, `docs/MARCO_1_CONFERENCIA.md`) descrevem o jogo sem bandeira.

## O que não muda
- O núcleo: `Partida.bandeira`, `mover_bandeira` e o destino das tropas novas continuam como estão. A bandeira do núcleo nasce no portão e a tela não oferece jeito de movê-la, então a tropa comprada nasce no portão e fica parada. Partidas gravadas que moviam a bandeira continuam sendo reproduzidas.
- Combate, economia, ondas, seleção e movimento das tropas.
- `docs/MVP_ESCOPO.md` e o GDD.

## Abordagens
- **A (escolhida): esconder na tela, manter no núcleo.** Cumpre os quatro critérios, não mexe em regra nem em partidas gravadas, e a volta da bandeira é só religar a tela.
- B: tirar a bandeira também do núcleo. Mexe em regra e em gravações por uma decisão que o John chamou de provisória.
- C: deixar o desenho e só esconder (`visible = false`). Sobra código vivo que ninguém vê e que os testes continuariam exercitando.

## Critérios de aceite (da issue)
- No Marco 1, a bandeira não aparece no mapa nem no painel do castelo.
- A tropa comprada nasce no portão e fica parada até o jogador mandá-la.
- Tocar no castelo só abre o castelo, sem modo bandeira.
- Nenhuma outra regra do núcleo muda (combate, economia, ondas).
