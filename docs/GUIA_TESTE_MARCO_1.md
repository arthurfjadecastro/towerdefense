# Guia de teste do Marco 1

| Campo | Valor |
|---|---|
| Para quem | Arthur e John |
| Issue | #118 |
| Data | 2026-12-06 |

**Papel deste guia:** diz o que dá para fazer nesta versão e como fazer cada coisa. **O que observar, o que perguntar e onde anotar** está no roteiro de teste (`docs/ROTEIRO_TESTE_MARCO_1.md`, PR #56). Siga o roteiro; use este guia quando não souber onde tocar.

## Antes de jogar

1. O link de teste é o que aparece quando você diz `testar` ao Claude (o do PR mais novo do Marco 1).
2. Abra o link no navegador do celular, com o celular em pé.
3. Na tela inicial, anote a versão escrita embaixo. Os dois precisam testar a mesma.
4. Toque em **Jogar**.

**Um pedido:** o jogo ainda não foi medido num celular de verdade. Agora ele mede sozinho (veja "Como ler a medida de desempenho", abaixo), mas se ficar lento ou travar, anote também em que onda foi e se estava em 2x: o número diz quanto, a sua anotação diz onde.

## O que dá para fazer nesta versão

- Jogar a fase "Praia de Troia" inteira: 3 rotas (A, B e C), 10 ondas, uns 13 minutos.
- Treinar tropas de 2 a 10 unidades no castelo: infantaria, arqueiro e cavalaria.
- Carregar de novo a última tropa (Repetir). Os presets saíram do Marco 1 (decisão do pedido #221).
- A tropa comprada espera na frente do castelo, a partir do portão, até você mandá-la para outro lugar. No Marco 1 não há bandeira nem regra de bandeira (#233, #252; veja "Onde a tropa nova fica", abaixo).
- Selecionar uma tropa e mandá-la para outro lugar.
- Construir torres nos 4 pontos de torre e evoluir cada uma duas vezes.
- Começar a primeira onda e antecipar as seguintes.
- Pausa tática, menu (com desistir) e velocidade 2x.
- Ver o resultado com as estrelas e copiar o registro da partida.

## Como fazer cada coisa

### A tela

- No alto: Vidas, Comida, Ouro e o botão **Menu**. Embaixo deles, a onda e quanto falta para a próxima e, à direita, **Pausa** e **1x** (a velocidade). Pausa e velocidade ficam sempre à vista, mesmo com um painel aberto.
- O mapa vai até a borda de baixo da tela: não há mais faixa preta embaixo.
- O castelo fica embaixo, no fim das três rotas, com a etiqueta **Castelo** na muralha, acima do portão. Toque no castelo para abrir o painel de treinar (a etiqueta some enquanto o painel está aberto).
- A área do castelo é a meia-lua de chão na frente do castelo, que vai de uma lateral do mapa à outra; as três rotas terminam na borda dela. Com o mapa pintado (veja "O que olhar no mapa novo") ela não tem cor nem borda próprias: a pintura a mostra como chão, e o limite continua valendo para as tropas. As tropas podem ficar nela; perto das laterais a tropa para um pouco para dentro, para caber inteira no mapa e na tela (#201). Tocar no corpo do castelo (a muralha desenhada) abre o painel do castelo, mesmo com uma tropa selecionada (#225).
- Não há bandeira nem regra de bandeira nesta versão (#233, #252). As tropas novas esperam na frente do castelo, a partir do portão.
- Não há botão de castelo: o castelo é tocado direto no mapa.
- Tocar num lugar vazio do mapa (a grama entre as rotas, o rio no alto) fecha o que estiver aberto: o painel do castelo, o card de uma torre, o painel da onda ou a tropa selecionada. Tocar na barra do alto ou dentro de um painel aberto não fecha nada.

### Começar a primeira onda

1. Toque no quadrado do sinalizador, no começo da rota (escrito "Iniciar").
2. Abre um painel com os inimigos da onda (quantos e de que tipo, rota por rota), e a rota desse sinalizador aparece em linha tracejada clara, do começo dela até o portão do castelo (#206).
3. Toque em **Começar**.

A rota da próxima onda não muda mais de cor: só o sinalizador mostra onde a onda entra. O tracejado fica enquanto o painel da onda está aberto e some quando ele fecha (**Fechar**, toque num lugar vazio, abrir o castelo ou um card de torre, tocar numa tropa, **Pausa**, a onda começar, o sinalizador sumir sozinho, o fim da partida). Some também quando a próxima onda muda e não usa mais aquela rota. Com uma onda em mais de uma rota, tocar no sinalizador de outra rota passa o tracejado para ela.

Prepare a defesa antes: a partida começa com 1050 de Comida e 750 de Ouro e não há ganho por segundo (#208, #250). O saldo só cresce com os abates, com o retorno das unidades que morrem e com o prêmio de antecipar uma onda.

### Como os inimigos entram (#207)

- Cada onda tem o triplo de inimigos de antes: de 30 (onda 1) a 69 (onda 10), 537 na fase.
- Eles entram em blocos de até 5 inimigos, que entram juntos, lado a lado, e andam juntos.
- Os blocos são misturados, como a tropa do jogador (decisão do John no #240): numa rota com mais de um tipo de inimigo, cada bloco leva os tipos da rota na proporção dela. Exemplo: na onda 3, a rota do centro tem 24 infantarias e 12 arqueiros, e todo bloco dela tem infantaria e arqueiro (3 e 2, ou 4 e 1, e assim por diante), em vez de cinco blocos só de infantaria seguidos de três só de arqueiros. O tipo que vem em pouca quantidade aparece espalhado pelos blocos, não todo no fim. Uma rota com um tipo só (como a onda 1) continua com blocos de um tipo só.
- O bloco anda na velocidade do inimigo mais lento dele: a cavalaria que vem no mesmo bloco de infantaria ou de arqueiros anda junto com eles e não chega mais na frente; um bloco só de cavalaria anda na velocidade da cavalaria. Cada inimigo guarda essa velocidade do começo ao fim, mesmo que os mais lentos do bloco morram. Na praia isso aparece na onda 6 (rota C, infantaria com cavalaria) e na onda 8 (rota do centro, cavalaria com arqueiros).
- No combate o bloco se abre: o arqueiro inimigo para para atirar quando alcança alguém, e a infantaria do mesmo bloco segue até o contato. Quem sai do caminho para atacar uma tropa corre na velocidade dele (a cavalaria, mais rápido) e, de volta ao caminho, segue na velocidade do bloco.
- Em cada rota, os blocos dividem os 75 segundos da onda em intervalos iguais: o intervalo é 75 segundos dividido pelo número de blocos da rota. O primeiro sai quando a onda começa, e o último sai um intervalo antes do fim dos 75 segundos. Exemplo: a onda 1 tem 30 infantarias na rota B, em 6 blocos de 5, um a cada 12,5 segundos (o último aos 62,5 s); uma rota com 3 blocos solta um a cada 25 segundos (o último aos 50 s).
- Cada rota tem o seu ritmo: a rota com menos blocos os solta mais espaçados.
- A onda antecipada começa a soltar os blocos dela na hora, junto com os que ainda faltam da onda anterior.
- Por isso quase sempre há inimigo no mapa até a onda seguinte. Se ficar lento com muitos inimigos, anote a onda.

### Onde a tropa nova fica

Toda tropa comprada espera na frente do castelo, a partir do portão, até você mandá-la para algum lugar (veja "Mandar uma tropa para outro lugar"). As que esperam ficam em fileiras de três lado a lado, que crescem para a frente, na direção das rotas. Cabem 15 tropas em cinco fileiras de três; da 16ª em diante, uma por fileira, pela coluna do meio. Cabem 19 esperando; a 20ª fica com duas unidades um pouco fora da rota do meio (caso raro, aceito). O castelo não cobre nenhuma tropa que espera. As fileiras para a frente valem só para quem espera no portão: tropa mandada para outro ponto da área do castelo se arruma como antes.

No Marco 1 não há bandeira nem regra de bandeira (#252; a tela já não a mostrava desde o #233, pedido do John para simplificar o teste), e o registro da partida não tem mais a linha de movimentos da bandeira.

### Treinar uma tropa

1. Toque no castelo (na muralha ou na etiqueta **Castelo**). O painel abre na aba **Tropas**. A aba **Evoluções** só avisa que vem depois.
2. Toque nas cartas para montar a tropa. Cada toque põe uma unidade no primeiro dos 10 lugares que estiver vazio, com o nome e a cor dela. A linha de cima dos lugares (1 a 5) é a fileira da frente.
3. Quer tirar uma unidade? Toque no lugar dela (o que tem o **×**). O lugar fica vazio e a próxima unidade escolhida entra nele.
4. Toque no botão **Comprar tropa**. Só ele compra, e só aí a Comida é gasta. Ele mostra o preço e, embaixo, **A tropa espera no portão**. Quando dá para comprar (2 a 10 unidades e Comida suficiente), o botão fica **azul**, uma cor que nenhum outro botão do painel usa; com os lugares vazios, com 1 unidade ou sem Comida, ele fica apagado.
5. Quando não dá para comprar, o botão fica apagado e diz o que falta: **Escolha 2 unidades**, **Escolha mais 1 unidade** ou **Falta Comida**.
6. A tropa sai com as unidades na ordem dos lugares, sem os vazios.
7. Depois da compra, embaixo do **Comprar tropa** aparece o aviso **Tropa no portão: feche e toque nela**. Toque em **Fechar** (ou num lugar vazio do mapa, acima do painel), toque na tropa no portão e depois na rota para onde quer mandá-la. Com várias tropas no portão, cada uma pode ir para uma rota diferente.
8. O painel continua aberto, com os lugares vazios, para a próxima compra. Toque em **Fechar** para sair.

Carta vermelha: falta Comida. Carta apagada: os 10 lugares estão ocupados.

O toque no castelo abre o painel também com uma tropa selecionada: a seleção sai e a tropa fica onde está (#225).

### Repetir a última tropa

1. Toque no castelo.
2. Toque em **Repetir**. A última tropa comprada volta para os lugares, sem comprar.
3. Mude o que quiser e toque em **Comprar tropa**. Ela espera no portão como qualquer compra, e o painel avisa.
4. Toque em **Fechar**.

### Mandar uma tropa para outro lugar

1. Toque na tropa. Aparece o círculo do alcance e, embaixo, o que ela tem. Se um painel ou card estava aberto e a tropa aparece acima dele, o toque nela também o fecha; se o painel a cobre, feche-o antes.
2. Toque no lugar para onde ela deve ir: numa rota (vale até um pouco além da beira) ou dentro da meia-lua do castelo. Perto da lateral, a tropa para um pouco para dentro, para caber inteira no mapa. Tocar no corpo do castelo não manda a tropa: tira a seleção e abre o painel do castelo; para levá-la ao castelo, toque no chão da meia-lua, fora da muralha.
3. A tropa vai até lá sem parar.

Tocar de novo na tropa selecionada tira a seleção. Tocar em qualquer outro lugar (a grama entre as rotas, o rio no alto) também tira, sem mandar a tropa.

### Construir e evoluir uma torre

1. Toque num dos discos de arenito do mapa: são os pontos de torre. Ficam junto à borda das rotas: um na rota A, um na B e dois na C (#202).
2. O card mostra o que a torre faz e o preço. A torre base tem 11,25 de ataque por flecha e raio 6,75; evoluída, 14,25 e 7,875 (50% a mais desde 12/12, #264; antes 7,5 e 4,5, e 9,5 e 5,25). O raio aparece com o card aberto.
3. Toque em **Construir (300 de Ouro)**.
4. Para evoluir, toque na torre e depois em **Evoluir**. Com tropas paradas bem ao lado da torre, vale o que estiver mais perto do seu dedo: toque no meio da torre para abrir o card e no meio da tropa para selecioná-la.
5. Toque em **Fechar**, ou fora do card, para sair dele.

Se faltar Ouro, o card diz "Falta Ouro" e o botão fica apagado.

### Antecipar uma onda

O sinalizador da próxima onda só aparece nos últimos 15 segundos da espera.

1. Toque no sinalizador: o painel mostra os inimigos e quanto você ganha por antecipar, e a rota dele aparece tracejada até o castelo.
2. Toque em **Antecipar (+... Comida, +... Ouro)**.

Ou toque duas vezes rápido no sinalizador: antecipa direto, sem o painel e sem sobrar tracejado.

O prêmio é um extra de até 10% do que a onda rende em abates: o máximo quando o sinalizador aparece, e cai até zero no fim dos 15 segundos. Exemplo: a onda 2 rende 624 de Comida e 312 de Ouro em abates; antecipada assim que o sinalizador aparece, paga +62 Comida e +31 Ouro (#208: não há mais a parte dos segundos pulados, que vinha da renda por segundo; #250: com o abate em dobro, o prêmio dobrou junto, antes +31 e +16).

### Pausa tática

1. Toque em **Pausa**, no alto, à direita da onda. O jogo para, o botão vira **Continuar** e a linha da onda, no alto, passa a mostrar em amarelo "Pausa tática: olhe o mapa, sem dar ordens" (a contagem da onda volta quando você continua). O botão funciona também com o painel da onda, o painel do castelo ou o card de uma torre aberto.
2. Dá para olhar o mapa e tocar em tropas e torres para ver as informações.
3. Não dá para dar ordens nem comprar.
4. Toque em **Continuar** para voltar.

### Velocidade

- Toque em **1x** para jogar em 2x. Toque de novo para voltar.
- Na 1ª partida do roteiro, não use o 2x.

### Menu e desistir

1. Toque em **Menu**. O jogo para.
2. **Continuar** volta ao jogo.
3. **Desistir** pede confirmação; **Sim, desistir** termina em derrota.

Se você trocar de aplicativo ou de aba, o jogo deve pausar sozinho, pelo menu. Isso só foi conferido no computador: se não pausar no seu celular, anote.

### O fim da partida

A tela de resultado mostra vitória ou derrota, as estrelas, as vidas, as ondas, os inimigos abatidos, o tempo de partida e as vidas perdidas por rota.

## Como mandar o registro da partida

Faça isso antes de tocar em **Voltar ao início**: depois não dá para abrir o registro de novo.

1. Na tela de resultado, toque em **Registro da partida**.
2. Toque em **Copiar**.
3. Se não colar: toque e segure no texto, selecione tudo e copie.
4. Cole o texto num comentário do mesmo PR do link de teste, dizendo quem jogou e qual partida foi (1ª, 2ª...).
5. Depois, o resultado de cada hipótese vai na issue dela, como diz a seção 7 do roteiro.

Para ler o registro:

- As rotas são A, B e C, na ordem de cada lista.
- Nas listas "por onda", o primeiro número é "fora de onda"; depois vêm as ondas 1, 2, 3...
- "Por fonte" segue a ordem infantaria, arqueiro, cavalaria, torre.
- "Composição de cada compra" usa I, A e C (infantaria, arqueiro, cavalaria). Exemplo: `2I+2A` são 2 infantarias e 2 arqueiros.
- A duração e o começo das ondas vêm em passos; 20 passos são 1 segundo. Por exemplo, 15 909 passos são 13 min 15 s. A tela de resultado já mostra o tempo em minutos.

### Como ler a medida de desempenho

No fim do registro há três linhas que dizem se o jogo rodou liso no seu celular. Exemplo:

```
quadros por segundo em 1x: 58 (pior quadro 41 ms; 12 lentos de 20431)
quadros por segundo em 2x: 55 (pior quadro 64 ms; 30 lentos de 5120)
travadas de mais de 1 segundo: 0
```

- **Quadros por segundo** é quantas imagens o jogo desenha a cada segundo, na média da partida. Acima de 50, está liso. Abaixo de 30, está lento e dá para sentir. Entre os dois, dá para jogar, mas já não é liso. Há uma linha para o jogo em 1x e outra para o jogo em 2x. Pausa não entra na conta, e a medida só começa quando a primeira onda começa (o tempo de preparação antes dela fica de fora). Se você não usou o 2x, a linha dele diz `sem medida`.
- **Pior quadro** é a imagem que mais demorou, em milésimos de segundo (ms). Quanto menor, melhor. No exemplo, a pior demorou 41 ms: foi um pequeno engasgo.
- **Lentos** são os quadros que demoraram demais (mais de 33 ms). O número depois de "de" é o total de quadros medidos. No exemplo, 12 de 20431: quase nenhum. Se os lentos forem muitos, o jogo estava engasgando.
- **Travadas de mais de 1 segundo:** o ideal é 0. Se aparecer algum número, o jogo congelou esse tanto de vezes; diga em que onda foi. Esses quadros ficam de fora da média e do pior quadro.

Ao colar o registro, não precisa explicar nada: o número já diz. Anote só em que onda sentiu travar, se sentiu.

## O que olhar no mapa novo

O mapa da fase agora é um cenário pintado (#255). Nenhuma regra de jogo mudou. O que conferir no celular:

- **O desenho do mapa:** grama, três rotas de terra, o rio, a cachoeira, o castelo novo, duas tochas ao lado do portão e uma tenda à esquerda. A tenda da direita saiu porque cobria uma tropa parada no fim da rota da direita.
- **Pontos de torre:** são discos de arenito, no mesmo lugar de antes. As torres construídas continuam as caixas de antes, ainda sem arte própria; a de nível 1, marrom, some um pouco sobre a terra.
- **A água anima:** o rio e a cachoeira se mexem (o riacho, mais acima, só aparece em telas mais altas; numa tela de proporção comum de celular aparecem o rio e a cachoeira). Na pausa (a tática e a do menu) a água para; no 2x ela anda em dobro.
- **A barra do topo e os avisos:** os textos têm contorno escuro e uma faixa leve atrás. A rota tracejada do chamador da onda, os círculos de alcance e os avisos têm contorno. O marco do portão virou um aro.
- **Tablet:** numa tela mais larga em relação à altura (tablet), as laterais mostram um verde liso onde a pintura acaba. É esperado; o polimento de tablet está no backlog (#222).

O que observar no celular, e anotar se acontecer:

- a partida demora para abrir ou congela ao abrir;
- a água tem listras, treme ou mostra faixas fora do lugar;
- os discos de arenito dos pontos de torre ou o aro do portão piscam;
- aparece uma faixa verde lisa nas laterais (acontece em telas mais largas, ou com a barra do navegador à vista);
- tropas parecem andar por cima de árvores perto das bordas do mapa;
- o jogo perde fluidez com muitas tropas e barras de vida na tela.

### Medir a água no celular

A água custa desempenho, e só um celular de verdade diz quanto. Para comparar:

1. Jogue uma partida com o link de sempre (a água ligada) e copie o registro da partida no fim (veja "Como mandar o registro da partida").
2. Jogue outra partida com `?agua=0` no fim do endereço do link, que deixa a água parada. Exemplo: `https://arthurfjadecastro.github.io/towerdefense/teste/?agua=0`.
3. Nos dois registros, olhe as linhas `quadros por segundo em 1x` e `em 2x` (veja "Como ler a medida de desempenho"): acima de 50 está liso; abaixo de 30, lento.
4. Diga ao Claude: o aparelho, o número com água e o número sem água. Se ficar lento, diga também em que onda.

Dica: use o mesmo modo de jogo nas duas partidas (as duas só em 1x, por exemplo), para a comparação valer.

Essa comparação, com e sem `?agua=0`, mede só o custo da **água**. Para saber o custo do mapa pintado inteiro, compare com um registro de partida anterior ao mapa novo, do mesmo aparelho, se você tiver um guardado (os quadros por segundo aparecem no registro da partida). Diga ao Claude o aparelho e os números dos dois registros.

### Se uma regra mudar

A pintura é feita para a geometria de hoje. Se uma rota, o portão ou o tamanho da área do castelo mudar, um teste automático avisa que a pintura precisa ser refeita (os pontos de torre podem mudar à vontade: são discos desenhados por cima). As fases dos testes automáticos continuam com o desenho liso.

## O que ainda é provisório

- Formas simples no lugar da arte, menos o mapa, o castelo e os discos dos pontos de torre, que já têm arte (as torres construídas e as tropas continuam como estavam; as tropas e o castelo têm a arte provisória do #197). Não há som.
- As vidas aparecem como número, não como corações.
- Os números de vida, ataque, custo, recompensa e das ondas são ponto de partida, para ajustar depois deste teste (tabela de status do PR #55; pedidos #74, #80 e #81).
- O GDD com todas as decisões está nos PRs #126, #127 e #134, que ainda esperam homologação. O jogo já segue as decisões.

## O que mudou por último e pode surpreender

- **O mapa da fase é um cenário pintado** (#255): grama, rotas de terra, rio e cachoeira animados, castelo novo, discos de arenito nos pontos de torre e contorno nos textos e avisos. Nenhuma regra mudou. Veja "O que olhar no mapa novo", acima.
- **A tropa em marcha não luta até chegar.** Andando, ela não ataca e não é atacada. As torres continuam atirando. Chegando, luta com quem estiver no alcance dela, o círculo que aparece ao selecioná-la (#142, #143, #145, #156).
- **A tropa recém-comprada espera na frente do castelo, a partir do portão,** até você mandá-la (#233, #252). Mandada, ela está em marcha até chegar: não defende no caminho.
- **Aviso para o teste: tropas esperando no portão e o alcance.** O alcance de uma tropa é medido do ponto que ela defende, que para todas as que esperam é o portão. Com várias tropas esperando, as da frente ficam adiante desse alcance: a infantaria inimiga para na tropa da frente do meio e só ela luta. Na simulação, medida com 6 e com 10 tropas esperando (tropas de 10 infantarias, 5 infantarias inimigas pela rota do meio), essa tropa vence mas perde 7 ou 8 das 10 unidades e a luta dura cerca de três vezes mais; com as fileiras para trás, as tropas do portão lutavam juntas e não perdiam ninguém. A decisão sobre isso é do John (pedido #259).
- **O arqueiro alcançado segura o inimigo** que encostou nele, um por arqueiro (#146).
- **O inimigo sem bloqueio para e ataca** a unidade sua que estiver perto dele (#64). As lutas ficam mais duras.
- **O arqueiro inimigo atira de longe**: tão longe quanto os seus arqueiros, mais que o dobro do alcance da sua infantaria. Tropa só de infantaria ou cavalaria, parada, apanha sem responder.
- **Ordens repetidas permitem "bater e sair".** Foi aceito (#143, #156); vale observar se incomoda.
- A seleção mostra um círculo só, o do maior alcance da tropa (#149).
- A torre atira no mesmo ritmo do arqueiro; a vantagem dela são as flechas por disparo (#148).
- **A torre fica junto à borda da rota** (#202) **e, desde 12/12, tem raio e ataque 50% maiores** (pedido do John, #264): base com 11,25 de ataque por flecha e raio 6,75; evoluída, 14,25 e 7,875. Com o raio maior, a torre pode alcançar duas rotas. Quanto de cada rota ela alcança e quanto tempo leva para matar não foram medidos de novo depois do aumento. As metas de tempo para matar são refeitas depois deste teste.
- A fase dura uns 12 a 13 minutos, não 15 (#147). Sem defesa, cerca de 12,8 min (#250; antes cerca de 13,0).
- **Comida e Ouro mais apertados** (#208). A partida começa com 700 de Comida e 500 de Ouro (antes 1000 e 1000), não há mais ganho por segundo e cada abate rende a metade: 8 de Comida e 4 de Ouro (nível 1), 9 e 5 (nível 2), 10 e 5 (nível 3). Com 500 de Ouro cabem uma torre e a primeira evolução; a segunda torre vem com o Ouro dos abates. Com 700 de Comida cabem, por exemplo, 10 infantarias, 14 arqueiros ou 6 cavalarias (mudou no #250, ver abaixo).
- **Partida mais rápida** (#250, pedido do John). Todos andam 40% mais rápido, tropas e inimigos: a infantaria atravessa uma rota em cerca de 30 s e chega ao portão em 36 a 38 s (antes 42 a 43 s e 51 a 54 s). Cada abate rende o dobro do que rendia: 16 de Comida e 8 de Ouro (nível 1), 18 e 10 (nível 2), 20 e 10 (nível 3). A partida começa com 1050 de Comida e 750 de Ouro (antes 700 e 500), ainda sem ganho por segundo. Com 750 de Ouro cabem a torre e as duas evoluções, ou duas torres e uma evolução. Com 1050 de Comida cabem, por exemplo, 15 infantarias, 21 arqueiros ou 9 cavalarias. A torre e os arqueiros dão menos tiros em quem só passa, porque o inimigo fica menos tempo no raio. O pé das unidades "patina" um pouco mais, porque a animação de andar não acelerou junto (só visual). Na partida de referência dos testes (o roteiro de defesa na fase real), continua derrota na onda 2, um pouco mais tarde: no passo 2881 (2 min 24 s), com 18 abates (antes no passo 2620, com 8).
- **Tropas mais fracas e inimigos mais fortes** (#209). Vida e ataque das suas tropas caíram (infantaria e arqueiro −10%, cavalaria −20%) e os de todos os inimigos subiram 25%; a defesa de ninguém mudou. As cartas do castelo mostram: infantaria Vida 180 · Atq 18 · Def 20, arqueiro Vida 81 · Atq 13 · Def 0 (o ataque é 12,6, arredondado na carta), cavalaria Vida 256 · Atq 21 · Def 25 (ataque 20,8). As metas de tempo para matar são refeitas depois deste teste.

## Coisas conhecidas

- **Muitos inimigos na mesma unidade:** eles ficam em volta dela, e um número como `x8` mostra quantos são.
