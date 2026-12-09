# Tela: área de jogo sem a faixa preta, com pausa e velocidade no topo (issue #199)

Data: 2026-12-09. Primeiro dos onze ajustes do John ("Castle Defense Tactics: ajustes do MVP", 08/12), autorizado pelo Arthur em 09/12.

## Intenção

O John testou no celular e viu uma faixa preta embaixo do mapa, com Pausa e velocidade por cima do campo. Pedido dele: "Remover a faixa preta da parte inferior e usar esse espaço como área de jogo. Colocar pausa e velocidade no canto superior da tela."

Critérios de aceite da issue: (1) a faixa preta inferior não existe mais e o espaço é área de jogo; (2) pausa e velocidade ficam no canto superior da tela; (3) o John testa no celular e confirma.

## Como é hoje (levantamento de 09/12)

- Tela lógica com 1080 de largura; a altura varia com o aparelho (`jogo/project.godot`, `keep_width`). Testado de 1440 a 3000; o celular do Arthur dá cerca de 1876.
- Câmera com inclinação de 58° e FOV de 30° (`jogo/telas/partida/vista_do_mapa.gd:7-8`). `enquadramento.gd:18-63` aproxima a câmera até todos os pontos caberem na área; os pontos são os 4 cantos dos limites do mapa e o topo da caixa do castelo (`vista_do_mapa.gd:303-313`).
- A área do mapa vai da barra do topo + 16 até `altura − 96` (`tela_partida.gd:350-353`, `pecas_de_painel.gd:9`). Acima de 1920 o mapa é enquadrado como em 1920 e sobe; a sobra fica embaixo (`tela_partida.gd:17`, `vista_do_mapa.gd:146-163`).
- **A faixa preta é fundo vazio** (`vista_do_mapa.gd:11,91-96`): a margem fixa de 96, mais a sobra do centramento, mais toda a altura extra nas telas altas. Em 1920 são 147 px; em 1440, 96 px e ainda cerca de 148 px pretos de cada lado; em 2340, cerca de 560 px; em 3000, cerca de 1220 px.
- Pausa e velocidade nascem em `barra_de_acoes.gd:44-48` (180×120 cada, 16 entre eles), no canto de baixo à esquerda; `ligacao_das_pausas.gd:63-64` liga os dois. A marca "Pausa tática" ocupa os 96 px de baixo (`ligacao_das_pausas.gd:35-48`).
- Barra do topo (`barra_do_topo.gd:6-80`): primeira linha com Vidas, Comida, Ouro e Menu (200×120); segunda linha com o texto da onda (fonte 40). Não há espaço livre na primeira linha.
- Os painéis (onda, castelo, card da torre, faixa do modo, faixa da seleção) ficam presos à base da tela, 96 px acima dela, e crescem por cima do mapa (`pecas_de_painel.gd:67-73`).

## Objetivos

1. Em qualquer altura de 1440 a 3000, não aparece fundo vazio em nenhum lugar da tela: nem embaixo, nem nos lados, nem em cima.
2. O mapa é enquadrado até a borda de baixo da tela e o espaço da faixa vira cenário do jogo (chão atrás da muralha, mar em cima). **Correção de 09/12, depois de medir:** o campo jogável quase não cresce (em 1920, de 1462 para 1475 px de altura), porque o mapa já ocupa a largura inteira da tela e é a largura que limita o enquadramento. Fazer o campo crescer de verdade pediria alongar o mapa (balanceamento, decisão do John) ou mudar a inclinação da câmera (visual 2,5D já decidido): ficam fora deste ajuste e vão descritos no PR para o John.
3. Pausa e velocidade ficam na barra do topo, com área de toque de pelo menos 120 de lado, sem apertar Vidas, Comida, Ouro e Menu.

## Fora do objetivo

- Regras e números: `jogo/nucleo/` e os dados do mapa (`praia_de_troia.tres`) não mudam. O portão, o castelo e as rotas ficam onde estão no mapa.
- Os botões Bandeira e Castelo (somem no ajuste seguinte, "Toque direto no castelo e na bandeira"): aqui só continuam funcionando.
- O tamanho do castelo (ajuste "Castelo maior, com raio em meia-lua").
- A posição dos painéis presos à base.

## O que seria um fracasso

- Deixar aparecer fundo vazio em alguma altura de tela, ou piorar o toque no mapa.
- Pausa ou velocidade difíceis de tocar, ou cobrindo sinalizador de rota.
- Texto da onda cortado por causa dos botões novos.

## Abordagens

| | Como | Troca |
|---|---|---|
| **A. Reenquadrar até a borda e estender o desenho do chão e do mar** (escolhida) | A área do mapa vai até a borda de baixo. Nas telas mais altas que 1920 o mapa fica preso embaixo e a sobra vai para o alto. O chão e o mar passam dos limites só no desenho, para nunca aparecer fundo vazio | Campo maior em toda altura, sem tocar no núcleo. Custa mover a marca da pausa tática e refazer testes de caixa exata |
| B. Descer o portão e o castelo no mapa | Mexe em `praia_de_troia.tres` | Muda o comprimento das rotas, que é balanceamento: decisão do John, fora do pedido |
| C. Aumentar a escala cortando as laterais | Zoom até a faixa sumir | As rotas chegam a ±18,7 com limites de ±20: corta rota |

Decisão técnica minha (o Arthur delegou a execução); o John confere no celular.

## Desenho

**Decisão de 09/12 durante a construção:** as duas partes saem juntas, porque com o mapa mais baixo os botões Pausa e velocidade, no canto de baixo, passam a cobrir a rota da esquerda nas alturas de 1580 a 1840, e não há posição livre para eles ali. Preferência de construção: prender o mapa embaixo pelo caminho mais simples (o mesmo mecanismo que hoje prende em cima, com a sobra do alto coberta por uma faixa na cor exata do mar), sem projeção descentrada e sem refazer a conta do toque, se o resultado ficar sem emenda visível.

### Enquadramento

- A área do mapa passa a ir da base da barra do topo (+16, como hoje) até a **borda de baixo da tela** (sai a margem de 96).
- Telas mais altas que a altura de referência (1920): o mapa é enquadrado como na referência e fica **preso embaixo**; a sobra fica no alto, logo abaixo da barra, coberta pelo mar.
- O chão (areia) e o mar são desenhados além dos limites do mapa: mar para cima, areia para os lados e para baixo (atrás da muralha), o bastante para que, em qualquer altura de 1440 a 3000, os quatro cantos da tela e as bordas caiam em chão ou mar desenhado. Só desenho: os limites do mapa, as rotas e o toque não mudam. Toque fora dos limites continua não valendo como ponto do mapa.
- A cor de fundo vazio deixa de aparecer; ela fica como está no código, como rede de segurança.

### Marca da pausa tática

**Decisão final de 09/12, depois de medir as duas posições:** a marca deixa de ser uma faixa solta e passa a morar dentro da barra do topo. Com a pausa tática ligada, a linha da onda mostra o texto da marca ("Pausa tática: olhe o mapa, sem dar ordens") em destaque, no lugar do texto da onda; ao sair da pausa, o texto da onda volta. O botão de pausa continua mostrando "Continuar". Motivo: embaixo da barra a faixa cobria o alto dos sinalizadores (até 56 px, de 1440 a 1920); nos 96 px de baixo ela cobria a base do castelo e o portão (até 56 px, de 1440 a 1880). Dentro da barra ela não cobre nada do mapa em nenhuma altura. Custo aceito: durante a pausa tática o jogador não lê a contagem da onda nessa linha (a contagem está parada).

### Pausa e velocidade no topo

- Entram na `BarraDoTopo`, na segunda linha, à direita: `Pausa` e a velocidade (`1x`/`2x`), lado a lado, com 120 de altura e pelo menos 120 de largura cada. O texto da onda ocupa o resto da linha, à esquerda.
- A barra cresce o necessário para a segunda linha ter 120 de altura. A área do mapa começa abaixo dela, como hoje.
- Nenhum texto da linha da onda pode ser cortado em 1080 de largura: se o mais comprido não couber ao lado dos botões, o texto quebra em duas linhas ou encolhe a fonte dentro da linha (o que for mais simples no componente), sem empurrar os botões.
- Os dois botões fazem exatamente o que fazem hoje (pausa tática; alternar 1x e 2x) e mostram os mesmos estados. Ficam sempre visíveis, inclusive com painel aberto (hoje somem com painel aberto porque ficavam em cima do mapa). O menu de pausa continua cobrindo tudo.
- Na `BarraDeAcoes` sobram só Bandeira e Castelo, no canto de baixo à direita, com as regras de hoje (não cobrem rota, portão nem ponto de torre de 1440 a 3000; somem com painel aberto).

### Testes

- Os testes que hoje afirmam caixas exatas do mapa (`test_mapa_nas_telas_altas.gd` e os que dependem de `altura − 96`) passam a afirmar propriedades, porque o ajuste do castelo maior vai mexer no enquadramento de novo:
  - de 1440 a 3000, de 20 em 20: nenhum ponto da tela mostra fundo vazio (os cantos e pontos ao longo das quatro bordas caem em chão ou mar desenhado);
  - a base do chão desenhado alcança a borda de baixo; os limites do mapa cabem inteiros na área; nada do mapa jogável fica sob a barra do topo;
  - em 1920 o mapa jogável ocupa pelo menos a altura de tela que ocupava (1462 px).
- Pausa e velocidade: área de toque mínima de 120; não se sobrepõem a Vidas, Comida, Ouro, Menu nem ao texto da onda; continuam ligados às mesmas ações; visíveis com painel aberto; o toque neles não chega ao mapa.
- A varredura de 1440 a 3000 que protege rotas, portão e pontos de torre continua valendo para Bandeira e Castelo.
- Com a pausa tática ligada, a linha da onda mostra o texto da marca, sem corte em 1080 de largura; ao sair, o texto da onda volta. Não existe mais faixa da marca por cima do mapa.

### Documentos

`docs/GUIA_TESTE_MARCO_1.md` (linhas 36-38 e 125) e `docs/MARCO_1_CONFERENCIA.md` (linhas 153-154) descrevem os cantos de baixo: atualizar para o topo.

### Conferência antes do PR

Suíte do jogo inteira. Capturas do export web em 540×960 (metade de 1080×1920), 540×938 (celular do Arthur) e uma tela alta (540×1170), com a partida aberta, com tropas no portão e com a pausa tática ligada.

## O que fica com quem constrói

Quanto estender cada plano, a forma de montar a segunda linha da barra, os nomes internos, e quais testes antigos viram propriedade ou saem (dizendo quais e por quê).
