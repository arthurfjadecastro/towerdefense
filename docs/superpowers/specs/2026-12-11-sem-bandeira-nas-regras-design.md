# Marco 1 sem bandeira nas regras: a tropa comprada fica na frente do castelo — desenho (#252)

**Pedido do John (11/12/2026, autorizado pelo Arthur no mesmo dia):** a bandeira sai do Marco 1 para simplificar. A tropa comprada nasce e para na frente do castelo; o jogador continua movendo as tropas por toque. Não existe bandeira: nem desenho, nem toque, nem regra. O agrupamento vale na frente do castelo: com espaço, a nova tropa fica em bloco ao lado das que já estão; sem espaço, em fila na rota.

## Como é hoje (topo da pilha, depois do #250)
- A história "Marco 1 sem bandeira" (#233) tirou a bandeira da tela e dos textos, mas deixou a regra no núcleo de propósito: `Tropas.bandeira`, `Partida.mover_bandeira`, o comando gravado, o contador e a linha "movimentos da bandeira" do registro da partida (que o jogador vê no painel do registro).
- Cerca de 50 testes, em 22 arquivos, usam `mover_bandeira` só como atalho para pôr uma tropa num ponto antes de comprar.
- A tropa comprada espera no portão (0, 27). Várias tropas esperando ocupam vagas de 3 por fileira, e as fileiras crescem **para trás**, na direção do castelo (y 27; 29,5; 32; 34,5). O desenho do castelo fica em y 36,75, virado para a câmera, e cobre as unidades das fileiras de trás: a partir da quinta tropa em telas de 1920 de altura, da sexta em 3000. Há um teste pendente de propósito para isso.

## Como fica
1. **A regra da bandeira sai do núcleo.** Não há estado, comando, contador nem linha de registro de bandeira. A tropa comprada tem como ponto de defesa o portão.
2. **As fileiras de quem espera no castelo crescem para a frente**, na direção das rotas: y 27; 24,5; 22; 19,5; 17, três por fileira (meio, depois os lados), como hoje. Cabem 15 tropas no chão do castelo. Nas rotas, nada muda.
3. **Da 16ª tropa em diante** (caso raro: 16 tropas esperando sem ordem), as vagas seguem na coluna do meio, uma por fileira, para a frente. [construtor]
4. **O castelo não cobre mais ninguém que espera:** nenhuma vaga fica atrás do portão. O teste pendente passa a valer.
5. **O registro da partida** perde a linha "movimentos da bandeira".
6. **Os testes** deixam de usar e de citar a bandeira, com uma exceção: um teste de guarda que prova que a tela e o registro não têm nada com esse nome.

## Decisões
- **Arrumação na frente do castelo** [proposta, pedido #259 ao John]: fileiras de 3 para a frente (a opção A do pedido). É a mudança menor, mantém a decisão #179 (3 por fileira no portão) e acaba com o defeito do castelo. A fila dentro da rota, acompanhando a curva, é o assunto da história do movimento (#204) e não é construída aqui. Se o John escolher a fileira larga com fila na rota do meio, a regra de vagas é refeita.
- **Alcance da retirada** [pedido #260 ao John]: Marco 1 ou MVP inteiro. Enquanto ele não responde, os textos dizem "no Marco 1 não há bandeira" e **o GDD e o escopo do MVP não são editados**: a mudança de escopo do MVP só entra com o "ok" registrado, e os três PRs antigos do GDD (#126, #127, #134), homologados e esperando aprovação, mexem nas mesmas seções.
- **Partidas gravadas:** o jogo não salva nem carrega comandos, e não há gravação no repositório. Tirar o comando não quebra nada salvo. [construtor]
- **Efeito de jogo que o John vê:** as tropas que esperam passam a ficar de 0 a 10 unidades à frente do portão, sobre as travessias do castelo. Elas encontram os inimigos mais cedo. Medido na construção: contra a infantaria que desce pelo meio, só a tropa da frente do meio luta (ver "O que mudou na construção").

## O que não muda
- Compra, custos, tamanho da tropa, toque, seleção e ordem de mover.
- As vagas nos pontos das rotas (3 por fileira, crescendo para trás ao longo da rota).
- O porta-estandarte da tropa e as bandeirinhas decorativas do castelo, que são outra coisa.
- Os desenhos e planos antigos em `docs/superpowers/` (registro histórico).

## Abordagens
- **A (escolhida): tirar a regra e virar o sentido das fileiras no castelo.** Migração mecânica dos testes primeiro, com a regra viva, para a suíte provar que nada de combate mudou; depois a retirada; depois as fileiras.
- B: manter a regra escondida no núcleo (como o #233). Não cumpre "nem regra".
- C: fileira larga no portão e fila pela rota do meio. Mais fiel ao texto do pedido, mas é regra nova de vagas e de âncora pelo caminho; espera a resposta do John (#259) e a história do movimento.

## Critérios de aceite (da issue)
- Não existe bandeira no mapa: nem desenho, nem toque, nem regra.
- A tropa comprada para na frente do castelo.
- O agrupamento (em bloco ao lado; sem espaço, em fila na rota) vale na frente do castelo.
- O GDD e os testes deixam de falar em bandeira. (O GDD espera o pedido #260.)
- O John testa no celular e confirma.

## O que mudou na construção
- **As fileiras para a frente valem só para o grupo que espera no portão** (o ponto de defesa a menos da distância de mesmo ponto do portão, a regra que agrupa as vagas). Nos outros pontos da área do castelo a arrumação é a de antes: fileiras de 3 crescendo para trás.
- **Cabem 19 tropas esperando.** O número de fileiras de 3 vem do mapa (5 na praia, y 27 a 17); da 16ª à 19ª, a coluna do meio sobre a rota do meio. A 20ª fica com duas unidades cerca de meio passo fora da faixa da rota do meio, onde ela vira; caso raro, aceito.
- **Fato medido de combate:** com 6 ou com 10 tropas de 10 infantarias esperando, contra 5 infantarias inimigas descendo pelo meio, só a tropa da frente do meio luta (o alcance é medido do portão, e os inimigos param na frente dela); ela vence, mas perde 7 ou 8 das 10 unidades, e a luta dura cerca de três vezes mais. Com as fileiras para trás, as tropas do portão lutavam juntas, sem perdas. A decisão é do John (pedido #259).
- **Caso conhecido:** uma tropa mandada pelo jogador para a meia-lua, longe do portão, fica fora do grupo de quem espera, e uma compra posterior pode nascer em cima dela (com 7 ou mais esperando e uma tropa perto de (0; 22)). Efeito visual e de toque, registrado para a história do movimento (#204).
