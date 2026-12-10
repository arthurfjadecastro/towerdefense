# Compra de tropas: painel Tropas e Evoluções, 10 espaços e botão Comprar tropa (issue #203)

Data: 2026-12-09. Quarta história do pacote de ajustes do John ("Castle Defense Tactics: ajustes do MVP", 08/12). Sai em cima de "Castelo maior, com raio em meia-lua" (#201, PR #219).

## Intenção

Pedido do John: "A parte da tropa é a mais sensível: deve ser bem trabalhada para simplificar a jogabilidade. Ao tocar no castelo, mostrar as opções Tropas e Evoluções, com Tropas já selecionada. Mostrar na parte inferior 10 espaços, preenchidos conforme o jogador escolhe as unidades. Tocar num espaço ocupado remove a unidade e libera a vaga. Mínimo 2 e máximo 10 unidades por tropa. A montagem só termina pelo botão Comprar tropa. Complementa a #166."

Critérios da issue: (1) tocar no castelo abre Tropas e Evoluções, com Tropas selecionada; (2) há 10 espaços na parte inferior, preenchidos conforme as unidades escolhidas; (3) tocar num espaço ocupado remove a unidade e libera a vaga; (4) a tropa tem de 2 a 10 unidades; (5) a compra só acontece pelo botão Comprar tropa; (6) o John testa no celular e confirma que ficou simples.

## Como é hoje (levantamento de 09/12; tela em `jogo/telas/partida/`)

- **Árvore do painel** (`painel_do_castelo.gd:87-162`): topo com o título "Castelo", `TextoDaMontagem` (2 linhas), `BotaoBandeiraDoPainel` e `BotaoFecharCastelo` (largura 190); três cartas `Carta0..2` (altura 176); `BotaoLimpar` | `BotaoRepetir` | `BotaoConfirmar` (altura 120); `Preset0..2` + `BotaoSalvarPreset` (altura 150). Altura total cerca de 596; ancorado 96 acima da base e a 40 das laterais (`pecas_de_painel.gd:8-9,86-92`); em 1920 ocupa y ≈ 1228–1824.
- **Botões:** Bandeira emite `pedir_bandeira` (`:125`); Fechar (`:129`); Limpar (`:141,203`); **Repetir compra na hora** (`ligacao_do_castelo.gd:108-110`, `_partida.repetir_ultima_tropa()`); Confirmar (`:232`); preset carrega a montagem, ou salva no modo salvar (`:251-273`). Textos de destino em `ligacao_do_castelo.gd:91-95`; aviso do portão em `:9`; motivos de botão apagado em `painel_do_castelo.gd:28-29`.
- **Quem guarda a montagem:** a tela, numa instância de `Composicao` (classe do núcleo, `painel_do_castelo.gd:59`); a partida só recebe a lista ao confirmar (`ligacao_do_castelo.gd:99-104`).
- **Regras no núcleo:** `MINIMO_DE_UNIDADES := 2` e `MAXIMO := 10` (`composicao.gd:7-8`, conferidos em `e_valida`, `:77-83`): o mínimo de 2 já vale. Custos: infantaria 70, arqueiro 50, cavalaria 110. O saldo é conferido no painel (`cabe`/`cabe_no_saldo`, `:52,87`) e de novo no núcleo (`tropas.gd:135`). Não há limite de tropas no mapa (GDD §5.1). Compra (`tropas.gd:133-144`): paga, cria a tropa no portão e manda para a bandeira. Repetir em `tropas.gd:122`. Presets: salvar em `:94`, comprar em `:112`; começam vazios (#92) e são guardados no aparelho pela tela (#138, `presets_do_jogador.gd:12,31`).
- **A ordem das unidades importa:** a unidade i ocupa o lugar i do bloco, e as 5 primeiras formam a fileira da frente (`formacao.gd:24-35`, `tropas.gd:214-227`). Hoje a ordem é a dos toques nas cartas (`composicao.gd:15`).
- **Remover uma unidade:** só existe `Composicao.remover_ultima` (`composicao.gd:30`), usada apenas em teste. Não há remover por posição.
- **Testes que prendem:** `test_composicao.gd` (1 unidade não confirma, 10 não aceitam mais, motivos); `test_partida_tropas.gd` (compra, Repetir, presets, recusas); `test_painel_do_castelo.gd` (3 cartas `:58`, textos do Confirmar `:585-686`, altura fixa `:352,397,665`, mínimo de 120 `:372`); `test_painel_do_castelo_na_tela.gd` (preset intacto e alterado `:120,129`; Repetir `:139,554-574`; cabe nas alturas e não cobre a barra do topo `:276` nem os sinalizadores `:286`; aviso do portão `:440-491`); ajudantes que montam tropa pela interface em `test_fase_inteira_na_tela.gd` (`_treinar :153-159`, `_montar_a_defesa :204-221`, `_gastar :231-253`; exige compras por montagem, por preset e por Repetir `:363-366` e o replay igual `:467`), `test_principal.gd:46-49`, `test_presets_guardados_na_tela.gd:47,85-90`, `test_trabalho_por_quadro.gd:122` (texto exato do Confirmar), `test_bandeira_e_castelo_no_mapa.gd:90,121,383`.
- **GDD v0.10:** §5.1 (linhas 173-181: Confirmar com 2 a 10 unidades, Repetir e presets); §13 (linha 385: abas "Treinar" e Evoluções); evoluções de tropa são do Marco 2 (§5.7, `docs/MVP_ESCOPO.md:53-58`).
- **Medidas:** largura útil do painel 988. Dez espaços numa linha dão cerca de 93 cada, menos que o mínimo de toque de 120. Duas linhas de 5 dão cerca de 193 × 120 cada, 246 de altura no total, e coincidem com as duas fileiras de 5 do bloco.

## Objetivos

1. Montar uma tropa fica legível num olhar: o jogador vê os 10 lugares, quais estão ocupados e com quê, quanto custa e o que falta para comprar.
2. Tirar uma unidade é um toque no lugar dela.
3. Nada compra tropa a não ser o botão "Comprar tropa".
4. O painel anuncia Evoluções sem fingir que elas existem.

## Fora do objetivo

- Evoluções de tropa (Marco 2): a aba existe e só avisa.
- Custos, saldo, mínimo e máximo de unidades, o que acontece depois da compra (portão, bandeira): não mudam.
- Agrupamento, vagas no mapa e velocidade (história "Movimento das tropas").
- O GDD: é atualizado no fim do pacote, depois da homologação.

## O que seria um fracasso

- O painel ficar mais difícil que o de hoje (mais toques para a mesma compra, ou texto demais).
- Uma compra acontecer sem o jogador tocar em "Comprar tropa".
- Os lugares mostrarem uma ordem e a tropa sair no mapa em outra.

## Abordagens

| | Como | Troca |
|---|---|---|
| **A. Os 10 lugares são a montagem, guardada no núcleo** (escolhida) | `Composicao` passa a ter 10 vagas, com adicionar na primeira vaga livre e remover por posição; a tela só desenha as vagas | A regra de "onde entra a próxima unidade" fica testada no núcleo e num lugar só |
| B. Vagas só na tela | A tela guarda quais lugares estão ocupados e monta a lista ao comprar | Duas verdades (a lista do núcleo e a grade da tela) |
| C. Uma linha de 10 lugares | Lugares de 93 de largura | Abaixo do mínimo de toque de 120 |

## Desenho

### Regra (núcleo)

- `Composicao` guarda **10 vagas**. `adicionar(tipo)` ocupa a primeira vaga livre (recusa com as 10 ocupadas, como hoje). `remover(indice)` esvazia a vaga (sem efeito se já estiver vazia). A lista de unidades que vai para a compra, para o custo, para o saldo e para `e_valida` é a das vagas ocupadas, **na ordem das vagas, sem os buracos**. Limpar esvazia tudo. Carregar uma lista (preset, última tropa) preenche as vagas a partir da primeira.
- Mínimo 2 e máximo 10 continuam; custos e saldo não mudam.
- **Repetir deixa de comprar na hora:** passa a carregar a última tropa comprada nas vagas; a compra acontece pelo botão. O registro da partida continua sabendo de onde veio a tropa comprada: se a montagem carregada por Repetir (ou por um preset) é comprada sem alteração, a compra conta como "por Repetir" (ou "por preset"), como hoje conta o preset intacto; alterada, conta como montagem. O replay de uma partida continua dando o mesmo resultado.

### Painel (tela)

De cima para baixo, com as alturas de hoje onde nada muda:

1. **Topo (120):** `[Tropas] [Evoluções] [Bandeira] [Fechar]`. Sai o título "Castelo". Tropas vem selecionada ao abrir; a aba selecionada fica em destaque.
2. **Aba Tropas:**
   - as três cartas de hoje (176), sem mudança;
   - **os 10 lugares (2 linhas de 5, cada lugar com pelo menos 120 de altura):** a linha de cima é a fileira da frente. Lugar ocupado: a cor do tipo (as cores-base que o jogo já usa para cada tipo de unidade), o nome do tipo e um "×" pequeno; lugar vazio: contorno apagado com o número do lugar. Tocar num lugar ocupado remove aquela unidade e o lugar fica vazio; a próxima unidade escolhida entra no primeiro lugar vazio. Tocar num lugar vazio não faz nada;
   - **ações (120):** `[Limpar] [Repetir] [Comprar tropa · N de Comida]`. O botão de comprar mostra o custo da montagem e, na segunda linha, o destino da tropa (os textos de hoje: "A tropa espera no portão", "A tropa vai para a bandeira, na rota A") ou, quando não dá para comprar, o motivo ("Escolha mais 1 unidade", "Escolha 2 unidades", "Falta Comida"). Fica ligado só quando a montagem é válida e cabe no saldo. É o único caminho de compra;
   - **presets (150):** como hoje (carregam a montagem; "Salvar preset").
   - Sai o texto "Tropa N de 10 · X de Comida": os lugares mostram a contagem e o botão mostra o custo. O aviso do portão continua aparecendo quando vale.
3. **Aba Evoluções:** mesma altura da aba Tropas, com o texto "Evoluções das tropas: em breve." e nada tocável além das abas, de Bandeira e de Fechar.

O painel continua preso à base da tela, 96 acima dela, abrindo por cima do mapa, e fecha ao tocar fora, como hoje. Com os lugares, ele fica mais alto (cerca de 850 em vez de 596): não pode cobrir a barra do topo nem os sinalizadores em nenhuma altura de 1920 a 3000.

Ao comprar: a tropa é criada como hoje, as vagas se esvaziam e o painel continua aberto (como hoje), pronto para a próxima.

### Decisões do John depois deste desenho (10/12/2026)

- **Pedido #220, opção A (registrada):** Repetir carrega a última tropa nos lugares; a compra é pelo botão. É o que este desenho já dizia.
- **Pedido #221, opção B (registrada):** os presets saem do Marco 1. "Simples para testar o básico: só as tropas em cartas; tocar na carta preenche um lugar e tocar no lugar remove. Presets ficam para depois." **Onde este desenho fala da faixa de presets e do "Salvar preset" no painel, vale o contrário:** o painel não tem presets. As regras de preset do núcleo, os dados e o formato gravado ficam como estão, sem uso na tela, para o replay de partidas antigas e para voltarem depois.
- Também saiu deste desenho, na revisão: o aviso do portão não ocupa mais o lugar dos 10 lugares; vira a segunda linha do botão Comprar tropa ("Tropa no portão: feche e toque nela"). E o botão ligado tem o destaque dourado da aba selecionada.

### Com o John (pedidos de resposta, sem parar a construção)

- **Repetir:** construído "carrega a última tropa nos lugares; a compra é pelo botão". Alternativas: sair, ou continuar comprando na hora (contra o critério 5).
- **Presets:** construído "ficam na aba Tropas". Alternativas: saem do Marco 1, ou vão para trás de um botão.

Vão escritos no PR para ele avaliar no teste do pacote: a aba Evoluções é tocável e só avisa "em breve"; o lugar liberado fica vazio e a próxima unidade o ocupa; na compra, as unidades vão para o mapa na ordem dos lugares, sem os buracos; o nome da aba é "Tropas" (o GDD §13 dizia "Treinar"); o painel ficou mais alto e cobre mais mapa.

### Testes

- **Núcleo:** adicionar ocupa a primeira vaga livre; remover por posição esvazia só aquela; depois de remover a vaga 1 de três ocupadas, a próxima unidade entra na vaga 1; a lista da compra sai na ordem das vagas, sem buracos; 10 ocupadas recusam; `e_valida` e o custo ignoram buracos; carregar lista preenche do começo; Limpar; origem da compra (montagem, preset intacto, Repetir intacto, alterado) e o replay igual.
- **Tela:** abrir o castelo mostra as duas abas com Tropas selecionada; trocar de aba e voltar mantém a montagem; a aba Evoluções mostra o aviso e não tem carta, lugar nem botão de comprar; 10 lugares em 2 linhas de 5, cada um com pelo menos 120 × 120 de área de toque; tocar numa carta preenche o primeiro lugar vazio com o tipo certo; tocar num lugar ocupado o esvazia; o botão de comprar mostra o custo e o motivo ou o destino, e só liga com montagem válida e saldo; **nenhum outro botão compra** (Repetir e preset só carregam: o número de tropas e o saldo não mudam até tocar em Comprar tropa); a tropa comprada tem as unidades na ordem dos lugares; o painel não cobre a barra do topo nem os sinalizadores de 1920 a 3000.
- Os ajudantes de teste que montam tropa pela interface passam a usar o botão novo, por um ajudante só.

### Documentos

`docs/GUIA_TESTE_MARCO_1.md` (linhas 79-96 e onde descreve a compra) e `docs/MARCO_1_CONFERENCIA.md` (linha 52 e onde descreve o painel): dizer só como é agora.

### Conferência antes do PR

Suíte inteira. Capturas por `SubViewport` em 1080 × 1920 e 1080 × 2340: painel aberto vazio; com 7 unidades de tipos misturados e um buraco no meio; pronto para comprar; sem saldo; aba Evoluções. Depois do push, eu confiro no export web.

## O que fica com quem constrói

A aparência exata de cada lugar e da aba selecionada (com as cores e peças que a interface já tem), nomes internos, a forma de guardar as vagas, e quais testes antigos são reescritos ou saem (dizendo quais e por quê).
