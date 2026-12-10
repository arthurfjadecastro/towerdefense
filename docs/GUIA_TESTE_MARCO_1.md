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

- Jogar a fase "Praia de Troia" inteira: 3 rotas (A, B e C), 10 ondas, uns 12 a 13 minutos.
- Treinar tropas de 2 a 10 unidades no castelo: infantaria, arqueiro e cavalaria.
- Carregar de novo a última tropa (Repetir) e usar 3 presets (que você mesmo salva).
- Mover a bandeira, que diz para onde vão as tropas novas.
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
- A área do castelo é a meia-lua mais escura, com a borda clara, que vai de uma lateral do mapa à outra; as três rotas terminam na borda dela. As tropas e a bandeira podem ficar nela, com duas exceções (#201): tocar no corpo do castelo (a muralha desenhada) manda a tropa, ou a bandeira, para o portão, e não para o chão escondido atrás da muralha; e perto das laterais a tropa para um pouco para dentro, para caber inteira no mapa e na tela.
- A bandeira é a bandeira amarela no mapa, com um disco amarelo no pé. No começo ela está no portão do castelo, com o pano acima das tropas que esperam ali. Toque no pano para escolher outro lugar para ela.
- Não há botões de castelo nem de bandeira: os dois são tocados direto no mapa.
- Tocar num lugar vazio do mapa (a areia entre as rotas, o mar) fecha o que estiver aberto: o painel do castelo, o card de uma torre, o painel da onda ou a tropa selecionada. Tocar na barra do alto ou dentro de um painel aberto não fecha nada.

### Começar a primeira onda

1. Toque no quadrado do sinalizador, no começo da rota (escrito "Iniciar").
2. Abre um painel com os inimigos da onda.
3. Toque em **Começar**.

Prepare a defesa antes: a renda de Comida e Ouro só começa com a primeira onda.

### Mover a bandeira (faça isso antes de treinar)

A tropa nova vai para onde está a bandeira. No começo a bandeira está no portão: a tropa comprada fica parada no portão.

1. Toque no pano da bandeira, no mapa (ou em **Bandeira**, dentro do painel do castelo).
2. A bandeira fica mais clara (e o disco no pé dela, maior), e a linha da onda, no alto, mostra em amarelo "Toque no mapa para pôr a bandeira. Toque nela para cancelar.".
3. Toque no lugar do mapa onde quer a bandeira. Fora da rota, ela vai para o ponto mais perto da rota ou do castelo. Tocar no corpo do castelo põe a bandeira no portão.
4. Só as próximas tropas vão para lá. As que já estão em campo ficam onde estão.

Para desistir de mover, toque de novo na bandeira. Tocar num sinalizador ou ligar a pausa tática também desiste. Com uma tropa selecionada, o toque na bandeira não muda a bandeira: manda a tropa para lá.

### Treinar uma tropa

1. Toque no castelo (na muralha ou na etiqueta **Castelo**). O painel abre na aba **Tropas**. A aba **Evoluções** só avisa que vem depois.
2. Toque nas cartas para montar a tropa. Cada toque põe uma unidade no primeiro dos 10 lugares que estiver vazio, com o nome e a cor dela. A linha de cima dos lugares (1 a 5) é a fileira da frente.
3. Quer tirar uma unidade? Toque no lugar dela (o que tem o **×**). O lugar fica vazio e a próxima unidade escolhida entra nele.
4. Toque no botão **Comprar tropa**. Só ele compra, e só aí a Comida é gasta. Ele mostra o preço e, embaixo, para onde a tropa vai:
   - com a bandeira no portão: **A tropa espera no portão**;
   - com a bandeira numa rota: **A tropa vai para a bandeira, na rota A** (ou B, ou C), e ela anda até lá.
5. Quando não dá para comprar, o botão fica apagado e diz o que falta: **Escolha 2 unidades**, **Escolha mais 1 unidade** ou **Falta Comida**.
6. A tropa sai com as unidades na ordem dos lugares, sem os vazios.
7. Comprou com a bandeira no portão? No lugar dos lugares aparece o aviso: **Tropa no portão. Feche, toque nela e depois toque na rota.** Toque em **Fechar** (ou num lugar vazio do mapa, acima do painel), toque na tropa no portão e depois na rota para onde quer mandá-la. Com várias tropas no portão, cada uma pode ir para uma rota diferente.
8. O painel continua aberto, com os lugares vazios, para a próxima compra. Toque em **Fechar** para sair.

Carta vermelha: falta Comida. Carta apagada: os 10 lugares estão ocupados.

O toque no castelo abre o painel só sem tropa selecionada: com uma tropa selecionada, ele manda a tropa para o portão.

### Repetir a última tropa

1. Toque no castelo.
2. Toque em **Repetir**. A última tropa comprada volta para os lugares, sem comprar.
3. Mude o que quiser e toque em **Comprar tropa**. Ela vai para a bandeira como qualquer compra (com a bandeira no portão, espera lá, e o painel avisa).
4. Toque em **Fechar**.

### Salvar e usar um preset

Os presets começam vazios ("(vazio)"). As cartas só aceitam o que a Comida paga: salve o preset quando tiver Comida para montá-lo.

1. Toque no castelo e monte a tropa nas cartas.
2. Toque em **Salvar preset**.
3. Toque no preset onde quer guardar ("Salvar em ...").
4. Toque em **Limpar** se não quiser comprar agora.
5. Para usar: toque no preset (ele põe a tropa nos lugares, sem comprar) e depois em **Comprar tropa**.

O preset fica guardado no aparelho para a próxima partida.

### Mandar uma tropa para outro lugar

1. Toque na tropa. Aparece o círculo do alcance e, embaixo, o que ela tem. Se um painel ou card estava aberto e a tropa aparece acima dele, o toque nela também o fecha; se o painel a cobre, feche-o antes.
2. Toque no lugar para onde ela deve ir: numa rota (vale até um pouco além da beira) ou dentro da meia-lua do castelo. Perto da lateral, a tropa para um pouco para dentro, para caber inteira no mapa. Tocar no castelo manda para o portão; tocar na bandeira manda para onde ela está.
3. A tropa vai até lá sem parar.

Tocar de novo na tropa selecionada tira a seleção. Tocar em qualquer outro lugar (a areia entre as rotas, o mar) também tira, sem mandar a tropa.

### Construir e evoluir uma torre

1. Toque num dos círculos claros do mapa: são os pontos de torre.
2. O card mostra o que a torre faz e o preço.
3. Toque em **Construir (300 de Ouro)**.
4. Para evoluir, toque na torre e depois em **Evoluir**. Com tropas paradas bem ao lado da torre, vale o que estiver mais perto do seu dedo: toque no meio da torre para abrir o card e no meio da tropa para selecioná-la.
5. Toque em **Fechar**, ou fora do card, para sair dele.

Se faltar Ouro, o card diz "Falta Ouro" e o botão fica apagado.

### Antecipar uma onda

O sinalizador da próxima onda só aparece nos últimos 15 segundos da espera.

1. Toque no sinalizador: o painel mostra os inimigos e quanto você ganha por antecipar.
2. Toque em **Antecipar (+... Comida, +... Ouro)**.

Ou toque duas vezes rápido no sinalizador: antecipa direto, sem o painel.

### Pausa tática

1. Toque em **Pausa**, no alto, à direita da onda. O jogo para, o botão vira **Continuar** e a linha da onda, no alto, passa a mostrar em amarelo "Pausa tática: olhe o mapa, sem dar ordens" (a contagem da onda volta quando você continua). Se você estava escolhendo onde pôr a bandeira, isso se fecha. O botão funciona também com o painel da onda, o painel do castelo ou o card de uma torre aberto.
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

## O que ainda é provisório

- Formas simples no lugar da arte. Não há som.
- As vidas aparecem como número, não como corações.
- Os números de vida, ataque, custo, recompensa e das ondas são ponto de partida, para ajustar depois deste teste (tabela de status do PR #55; pedidos #74, #80 e #81).
- O GDD com todas as decisões está nos PRs #126, #127 e #134, que ainda esperam homologação. O jogo já segue as decisões.

## O que mudou por último e pode surpreender

- **A tropa em marcha não luta até chegar.** Andando, ela não ataca e não é atacada. As torres continuam atirando. Chegando, luta com quem estiver no alcance dela, o círculo que aparece ao selecioná-la (#142, #143, #145, #156).
- **A tropa recém-comprada também está em marcha** até chegar à bandeira: ela não defende no caminho.
- **O arqueiro alcançado segura o inimigo** que encostou nele, um por arqueiro (#146).
- **O inimigo sem bloqueio para e ataca** a unidade sua que estiver perto dele (#64). As lutas ficam mais duras.
- **O arqueiro inimigo atira de longe**: tão longe quanto os seus arqueiros, mais que o dobro do alcance da sua infantaria. Tropa só de infantaria ou cavalaria, parada, apanha sem responder.
- **Ordens repetidas permitem "bater e sair".** Foi aceito (#143, #156); vale observar se incomoda.
- A seleção mostra um círculo só, o do maior alcance da tropa (#149).
- A torre atira no mesmo ritmo do arqueiro; a vantagem dela são as flechas por disparo (#148).
- A fase dura uns 12 a 13 minutos, não 15 (#147).

## Coisas conhecidas

- **Muitos inimigos na mesma unidade:** eles ficam em volta dela, e um número como `x8` mostra quantos são.
