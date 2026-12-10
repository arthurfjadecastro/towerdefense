# Bandeira posicionada tocando no castelo e arrastando (issue #225)

Data: 2026-12-10. Quinta história do pacote de ajustes do Marco 1. Nasceu da decisão do John no pedido #216, com o acordo do Arthur. Sai em cima de "Compra de tropas" (#203, PR #229).

## Intenção

Palavras do John: "A bandeira é um facilitador de posição: deve ajudar a posicionar as tropas sem poluir o mapa. Hoje (#200), o jogador toca nela direto no mapa. Passa a ser assim: o jogador toca no castelo e arrasta o dedo, e a bandeira fica onde o dedo parar. Se ninguém arrastar, ela fica no portão do castelo, que é o ponto de encontro das tropas sem destino."

Critérios da issue: (1) tocar no castelo e arrastar o dedo move a bandeira; ao soltar, ela fica onde o dedo parou; (2) sem arrasto, a bandeira fica no portão do castelo; (3) as tropas sem destino vão para onde a bandeira está; (4) a bandeira não é selecionada por toque no mapa; (5) tocar no castelo sem arrastar abre o castelo, inclusive com uma tropa selecionada (#216: "tocar no castelo, só o castelo, não o raio, tira a seleção e abre o castelo").

## Como é hoje (levantamento de 10/12; tela em `jogo/telas/partida/`)

- **Entrada:** só `_gui_input` (`tela_partida.gd:155-158`), que trata apenas `InputEventMouseButton` esquerdo **apertado** e chama `roteador.tocar` (`:162-163`). O toque do celular chega como mouse emulado (`project.godot:26`); `ScreenTouch` é ignorado de propósito (`:151-154`) e o soltar também. Não existe arrasto, limiar de movimento nem toque longo. Nos testes, `_clicar` empurra o apertar e o soltar pela `SubViewport`; `jogo/testes/apoio/toque_direto.gd:21-31` tem atalhos.
- **Bandeira como alvo e modo bandeira** (o que a história #200 construiu):
  - `roteador_do_toque.gd`: passo 2 com `_tocar_no_modo_bandeira` (`:48-50,105-114`); `ID_DA_BANDEIRA` e `distancia_ate_a_bandeira_tocada` (`:24,90-98`); a disputa da bandeira (`:55-65`); a ordem da tropa para a bandeira (`:72-73`); e a linha `:74-75`, em que o corpo do castelo com tropa selecionada manda a tropa ao portão.
  - `dono_dos_paineis.gd`: `modo_bandeira`, o sinal e `PainelAberto.BANDEIRA` (`:16-30,63,72-73,97,113-114,126-127`).
  - `barra_do_topo.gd`: `Aviso.MODO_BANDEIRA` e o texto (`:23-26,34`); `mostrar_o_aviso` serve também à pausa tática e fica.
  - `desenho_da_bandeira.gd`: `atualizar` e `realcar` (`:69-85`); os tamanhos do pano justificados pelo toque (`:6-12,24-33`) e o `no_depth_test` "por ser alvo" (`:60`).
  - `ligacao_do_castelo.gd`: o sinal `bandeira_pedida` (`:13,39`); `texto_do_destino` (`:88-91`) diz "espera no portão" para qualquer ponto da meia-lua (defeito que já existia).
  - `painel_do_castelo.gd`: `pedir_bandeira` (`:17`) e o botão Bandeira (`:385-388`).
  - `tela_partida.gd`: `Modo` e `modo` (`:9-12,44-50`), as funções de `:166-174`, as ligações `:410` e `:416`, a linha `:262`; a linha `:252` recoloca a bandeira real a cada quadro.
- **Regras da bandeira no núcleo:** começa no portão (`tropas.gd:37`); `mover_bandeira` encaixa o ponto por `Mapa.posicao_mais_proxima` (`mapa.gd:276-296`): dentro da meia-lua fica no ponto, afastado das laterais; fora dela vai para o ponto mais perto entre a rota e a borda do castelo; nunca recusa pelo lugar. Recusa na pausa e com a partida encerrada (`partida.gd:215,259-264`). "Tropas sem destino" hoje são as **próximas compras** (`tropas.gd:40-42,140-141`); as que já esperam no portão não seguem a bandeira. Não há volta automática ao portão.
- **Conflitos de gesto:** o castelo abre no apertar (`tela_partida.gd:157`); o painel do castelo aberto cobre o castelo e para o toque; as tropas paradas no portão ganham do castelo no toque; a tela é a raiz com `STOP` e a barra e os sinalizadores são `IGNORE`, então o `Control` que recebeu o apertar continua recebendo o movimento e o soltar (comportamento do Godot, a confirmar por teste); o roteador ignora tudo acima da barra; `no_mapa` devolve INF fora dos limites mais 2 u (`vista_do_mapa.gd:253-265`).
- **Testes que prendem:** `test_bandeira_e_castelo_no_mapa.gd` (`:90`, `:95-289`, `:303-354`, `:540-595`), `test_toque_no_mapa.gd:72-301`, `test_roteador_do_toque.gd:55,87,163,274-340`, `test_selecao_de_tropa.gd:205,216,325-343`, `test_painel_do_castelo_na_tela.gd:186,257,325`, `test_painel_do_castelo.gd:263`, `test_pausas_na_tela.gd:172,280`, `test_dono_dos_paineis.gd:101,150`, `test_desenho_da_bandeira.gd:44`, `test_fase_inteira_na_tela.gd:146-150`, `test_mapa_nas_telas_altas.gd:207,257`, `test_torres_na_tela.gd:315`, `test_tela_de_resultado.gd:252`. `test_partida_bandeira.gd` (núcleo) fica.
- **Documentos:** GDD §5.2 (linha 185: "definida no painel do castelo") e §13 (linha 385) conflitam com a história; D5 (`docs/MVP_ESCOPO.md:82`: começa no portão, não é removível, só movida) continua compatível; `docs/GUIA_TESTE_MARCO_1.md` (linhas 39-41, 52-61, 90, 116) descreve o jeito antigo.

## Objetivos

1. Um gesto só para a bandeira: apertar no castelo, arrastar, soltar.
2. O mapa fica mais limpo: a bandeira deixa de ser alvo, de ter modo próprio e de ter botão.
3. Tocar no castelo sem arrastar continua abrindo o painel, agora também com tropa selecionada.

## Fora do objetivo

- As regras da bandeira no núcleo (onde pode ficar, recusa na pausa, quem vai para ela): não mudam. As tropas que já esperam no portão não passam a seguir a bandeira.
- Arrastar tropa (a ideia da issue #205).
- O GDD: é atualizado no fim do pacote, depois da homologação.

## O que seria um fracasso

- Abrir o painel sem querer ao tentar arrastar, ou mover a bandeira sem querer ao tentar abrir o painel.
- O gesto falhar quando o dedo passa por cima de tropa, torre, sinalizador ou barra do topo.
- A bandeira ficar num lugar que o jogador não viu antes de soltar.

## Abordagens

| | Como | Troca |
|---|---|---|
| **A. O castelo passa a agir no soltar; os outros toques continuam no apertar** (escolhida) | Só o toque que começa no corpo do castelo fica pendente até soltar ou virar arrasto | Muda o mínimo do toque, que é a parte mais sensível do jogo |
| B. Todos os toques agem no soltar | Um caminho só de entrada | Muda o tempo de resposta de tudo (tropa, torre, sinalizador) sem ninguém ter pedido |
| C. Toque longo no castelo liga o arrasto | Segurar e depois arrastar | Mais lento e invisível; o John pediu tocar e arrastar |

## Desenho

### O gesto

- **Apertar** num ponto em que o roteador escolheria o corpo do castelo (sem tropa nem torre ganhando o toque), com a partida aceitando ordens (fora da pausa tática e da partida encerrada): nada acontece ainda; o toque fica pendente.
- **Mover mais que 24 px** (na tela lógica de 1080 de largura) a partir do ponto do apertar: vira arrasto. Entrar no arrasto tira a seleção de tropa e fecha o card da torre ou o painel da onda, se houver. A partir daí a bandeira é mostrada, realçada, no **ponto encaixado** correspondente ao dedo (o mesmo encaixe do núcleo, `posicao_mais_proxima`, sem gerar comando), com o pano acima do dedo. Com o dedo fora do chão do mapa ou sobre a barra do topo, a bandeira volta a ser mostrada no lugar real.
- **Soltar:**
  - sem ter virado arrasto: abre o painel do castelo. Com tropa selecionada, tira a seleção e abre (decisão #216);
  - arrastando, em chão válido: um único `mover_bandeira` para o ponto que a prévia mostrava;
  - arrastando, de volta em cima do corpo do castelo: a bandeira vai para o **portão** (é o jeito de voltar ao ponto inicial);
  - arrastando, fora do chão do mapa ou na barra do topo: cancela; a bandeira fica onde estava.
- Se a pausa (inclusive a de perda de foco) ou o fim da partida chegar no meio do arrasto, o gesto é desfeito: a prévia some e nada é movido.
- Só o movimento do mouse emulado conta (não tratar `ScreenDrag`, para não contar duas vezes). Um segundo dedo não interfere.
- Os outros toques (tropa, torre, ponto de torre, sinalizador, vazio) continuam agindo no apertar, como hoje.
- Na pausa tática, apertar no castelo não faz nada (como hoje): nem painel, nem arrasto.
- Soltar no mesmo ponto em que a bandeira já está não gera comando.

### O que sai

A bandeira como alvo de toque, a disputa dela com tropas e torres, a ordem "tropa para a bandeira" pelo toque no pano, o modo bandeira inteiro (`modo_bandeira`, `PainelAberto.BANDEIRA`, `Modo`), o aviso "Toque no mapa para pôr a bandeira. Toque nela para cancelar." (`Aviso.MODO_BANDEIRA`), o botão Bandeira do painel do castelo e o sinal dele, e a ordem "tropa para o portão" pelo corpo do castelo.

### O que muda

- **Com tropa selecionada, tocar no corpo do castelo** tira a seleção e abre o painel. Para mandar a tropa ao portão, toca-se no chão da meia-lua.
- **A bandeira no mapa** fica menor (pano de cerca de 1,7 × 1,25 u, metade do de hoje), com o disco na base; ela não precisa mais de área de toque nem ficar acima das cabeças por causa do toque. Continua visível com tropas paradas no ponto dela (o pano acima das unidades).
- **O topo do painel do castelo** fica com `[Tropas] [Evoluções] [Fechar]`.
- **O texto do destino no botão Comprar tropa:** "A tropa espera no portão" só quando a bandeira está no portão; com a bandeira em outro ponto da meia-lua, "A tropa vai para a bandeira, no castelo"; numa rota, o texto de hoje ("A tropa vai para a bandeira, na rota A").

### Com o John (pedido de resposta, sem parar a construção)

As tropas que já esperam no portão seguem a bandeira quando ela muda de lugar? Constrói-se "não: só as compras novas vão para ela, como hoje".

Vão escritos no PR para ele avaliar no teste do pacote: a bandeira encaixa na rota ou no castelo mais perto do dedo, e a prévia mostra onde; soltar em cima do castelo devolve a bandeira ao portão; o botão Bandeira do painel saiu; a ordem "tropa para o portão" tocando no castelo deixou de existir.

### Testes

- Um ajudante `arrastar(de, ate, passos)` em `jogo/testes/apoio/toque_direto.gd`, que manda apertar, movimentos e soltar pela `SubViewport`, e os testes que provam que a tela recebe o movimento e o soltar mesmo passando por cima da barra do topo, de sinalizador, de tropa e de torre.
- Toque curto no castelo (movimento de até 24 px): abre o painel; com tropa selecionada, tira a seleção e abre; a bandeira não se move.
- Arrasto do castelo até um ponto de rota, até um ponto da meia-lua e até a areia fora de rota: a bandeira termina no ponto encaixado pelo núcleo, igual ao que a prévia mostrava no último movimento; um único comando; o painel não abre.
- Arrasto que volta e solta no corpo do castelo: bandeira no portão. Arrasto que solta na barra do topo ou fora do chão: nada muda.
- Durante o arrasto: a bandeira aparece realçada no ponto encaixado e some o realce ao soltar; a seleção de tropa sai ao virar arrasto.
- Pausa tática: apertar e arrastar a partir do castelo não mostra prévia nem move. Pausa ou fim de partida no meio do arrasto: desfaz.
- Apertar numa tropa parada no portão e arrastar: é a tropa que recebe o toque (seleciona), não começa arrasto de bandeira.
- Não existem mais: bandeira como alvo (tocar no pano não faz nada de especial: é chão), modo bandeira, aviso de modo bandeira, botão Bandeira no painel.
- Texto do destino nos três casos (portão, meia-lua, rota).
- As propriedades das histórias anteriores continuam verdes (sem fundo vazio; castelo sem cobrir tropas; painel de compra).

### Documentos

`docs/GUIA_TESTE_MARCO_1.md` (linhas 39-41, 52-61, 90, 116) e `docs/MARCO_1_CONFERENCIA.md`: dizer só como é agora.

### Conferência antes do PR

Suíte inteira. Capturas por `SubViewport` em 1080 × 1920: no meio de um arrasto (bandeira realçada longe do castelo); depois de soltar numa rota; depois de soltar no castelo (portão); painel do castelo aberto sem o botão Bandeira. Depois do push, eu confiro no export web com arrasto de verdade.

## O que fica com quem constrói

Onde guardar o estado do gesto (uma peça pequena e pura, testável sem tela, é o esperado), nomes internos, o tamanho exato da bandeira, e quais testes antigos são reescritos ou saem (dizendo quais e por quê).
