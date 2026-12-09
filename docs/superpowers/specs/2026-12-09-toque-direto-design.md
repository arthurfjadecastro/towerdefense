# Toque direto no castelo e na bandeira, e seleção que fecha ao tocar fora (issue #200)

Data: 2026-12-09. Segunda história do pacote de ajustes do John ("Castle Defense Tactics: ajustes do MVP", 08/12). Sai em cima da história "Tela: área de jogo sem a faixa preta" (#199, PR #215).

## Intenção

Pedido do John: "Remover os botões de bandeira e de castelo: o jogador toca direto no castelo e na bandeira, no mapa, e deve ficar claro que são clicáveis. Com castelo ou torre selecionada, tocar fora fecha a seleção. Com tropa selecionada, tocar na rota ou no raio do castelo move a tropa; tocar em qualquer outro lugar fecha a seleção."

Critérios da issue: (1) não há botões de castelo e de bandeira; castelo e bandeira são tocados no mapa e parecem clicáveis; (2) com castelo ou torre selecionada, tocar fora fecha a seleção; (3) com tropa selecionada, tocar na rota ou no raio do castelo move a tropa; em outro lugar, fecha a seleção; (4) o John testa no celular e confirma.

## Como é hoje (levantamento de 09/12; caminhos em `jogo/telas/partida/`)

- **Botão Castelo:** `barra_de_acoes.gd:38` → `tela_partida.gd` → `dono_dos_paineis.gd:53-65` abre o painel (não abre em pausa nem com a partida encerrada), fecha os outros painéis e tira a seleção de tropa. **Botão Bandeira:** `barra_de_acoes.gd:36` e um segundo dentro do painel do castelo (`painel_do_castelo.gd:122`); os dois chamam `abrir(BANDEIRA)` (`dono_dos_paineis.gd:66-69`), que liga o modo bandeira e mostra a `FaixaDoModo` com Cancelar. O próximo toque no chão move a bandeira e sai do modo (`roteador_do_toque.gd:35-41`); um sinalizador também sai (`tela_partida.gd:271`).
- **Bandeira nas regras** (`nucleo/sistemas/tropas.gd:37-46`): começa no portão; só decide para onde vão as próximas compras. O ponto é encaixado por `Mapa.posicao_mais_proxima` (`nucleo/mapa/mapa.gd:228-245`): dentro do círculo do castelo vale o próprio ponto; fora, o ponto mais perto entre as rotas e a borda do círculo.
- **Toque** (`tela_partida.gd:167` → `roteador_do_toque.gd:31-57`): acima da barra do topo é ignorado; modo bandeira move a bandeira; tropa contra torre ou ponto de torre vence o centro mais perto do dedo, com empate para a tropa (regra do #163, `:43-51`); com tropa selecionada todo o resto do mapa é ordem (`:54`); castelo = caixa do corpo na tela ou chão dentro do círculo (`vista_do_mapa.gd:285-296`); senão, nada.
- **Áreas de toque:** tropa = caixa das unidades + 16 px, mínimo 120×120 (`alvo_do_toque.gd:7-10`); torre = caixa do corpo; ponto de torre vazio = 2,5 u no chão.
- **Nada fecha ao tocar fora hoje.** Card da torre: só pelo Fechar, por outro painel ou pelo fim da partida; um teste exige que o chão não feche (`test_torres_na_tela.gd:272`); tropa selecionada e card convivem (`:201`). Painel do castelo: Fechar, outro painel, pausa ou fim. Tropa: tocar nela alterna; qualquer chão vira ordem.
- **Raio do castelo:** círculo de 7 u em volta do portão (0, 27) (`jogo/dados/fases/praia_de_troia.tres:438-439`), desenhado como `CirculoDoCastelo`. Não há consulta pronta "o ponto está na rota ou no raio"; dá para montar na tela: distância do toque ao ponto encaixado por `posicao_mais_proxima` menor ou igual a meia largura da rota (5 u de largura) mais uma folga.
- **Sobreposição no portão** (estimativa em 1080×1920, a confirmar por teste): caixa do castelo 346–734 × 1584–1812; bandeira desenhada 538–574 × 1603–1635 (36×32 px); tropa de 10 parada na primeira vaga 477–603 × 1613–1669, número em y ≈ 1585. A bandeira fica dentro da tropa parada: centros a cerca de 27 px.
- **A `FaixaDoModo`** cobre de 1640 a 1824 e pega os toques: no modo bandeira ela fica por cima do portão e do castelo.
- **Sinais de "clicável" hoje:** botões do tema nos sinalizadores, número amarelo da tropa selecionada, rota da próxima onda em destaque. Não há animação. A bandeira é amarela, mastro de 3 u e pano de 1,2 × 0,8 u (`desenho_da_bandeira.gd:6-8`).
- **Testes que prendem isso:** `test_botoes_fora_das_rotas.gd` (inteiro), `test_dono_dos_paineis.gd:80-176`, `test_toque_no_mapa.gd:64-286`, `test_painel_do_castelo_na_tela.gd:68,374,383`, `test_torres_na_tela.gd:272,309,319`, `test_selecao_de_tropa.gd:149,204-227,346,423`, `test_pausas_na_tela.gd:260,317`, `test_roteador_do_toque.gd:85-108`; `%BotaoCastelo` em mais 7 arquivos (entre eles `jogo/testes/test_principal.gd:42`).

## Objetivos

1. Não existem os botões Bandeira e Castelo do canto da tela. O castelo e a bandeira são alvos de toque no mapa e mostram que são tocáveis.
2. Uma coisa selecionada por vez (tropa, torre ou ponto de torre, castelo, painel da onda, modo bandeira). Tocar no vazio fecha o que estiver aberto; tocar em outro alvo troca.
3. Com tropa selecionada, só a rota e o raio do castelo são destino; o resto fecha a seleção.

## Fora do objetivo

- `jogo/nucleo/` e os dados do mapa: não mudam.
- O conteúdo do painel do castelo (a história "Compra de tropas" refaz o painel). O botão Bandeira de dentro do painel fica.
- O tamanho do castelo e o formato do raio (história seguinte, "Castelo maior, com raio em meia-lua"): aqui o castelo é tocado só pela **caixa do corpo**, nunca pelo raio, para a meia-lua não virar um alvo de lado a lado.
- O GDD: é atualizado no fim do pacote, depois da homologação.

## O que seria um fracasso

- Tocar numa tropa parada no portão e abrir o castelo ou a bandeira sem querer (ou o contrário).
- Perder a seleção de tropa num toque que o jogador quis dar como ordem na beira da rota.
- Um aviso ou faixa cobrindo o portão justamente quando o jogador vai tocar ali.

## Abordagens

| | Como | Troca |
|---|---|---|
| **A. Alvos no mapa com a regra de distância que já existe, e avisos na linha da onda** (escolhida) | Bandeira e castelo entram no roteador do toque. A bandeira disputa com tropa e torre pela regra do #163; o castelo fica por último. O modo bandeira avisa na linha da onda (como a pausa tática) e a `FaixaDoModo` some | Nada cobre o mapa; reaproveita o que existe. Custa reescrever cerca de 15 arquivos de teste |
| B. Etiquetas flutuantes "Castelo" e "Bandeira" que são botões | Botões ancorados nos objetos | É botão com outro nome: o John pediu toque direto |
| C. Manter a `FaixaDoModo` | Só trocar como se entra no modo | A faixa cobre o portão, que é onde o jogador acabou de tocar |

Decisão técnica minha; o John confere no celular. As escolhas de comportamento que são dele estão em "Com o John".

## Desenho

### Ordem do toque no mapa

1. Acima da base da barra do topo: ignorado (como hoje).
2. **Modo bandeira ligado:** tocar na própria bandeira cancela o modo; um sinalizador sai do modo (como hoje); qualquer outro toque no chão põe a bandeira (encaixada pelo núcleo) e sai do modo.
3. **Tropa, torre, ponto de torre e bandeira** disputam o toque pela regra do #163: vence o alvo cujo centro está mais perto do dedo; no empate, a tropa. O centro da bandeira, para essa conta, é o centro do **pano**. Com tropa selecionada, a bandeira não é alvo (o toque ali é ordem, porque está no raio do castelo).
4. **Com tropa selecionada**, o toque que não caiu em outro alvo: se o ponto está na área de movimento (dentro do raio do castelo, ou a até meia largura da rota mais 1 u do eixo de alguma rota), é ordem de mover; senão, a seleção fecha e o toque acaba aí (não abre castelo nem nada).
5. **Corpo do castelo** (só a caixa do corpo na tela): abre o painel do castelo, com as mesmas recusas de hoje (pausa, partida encerrada).
6. **Vazio:** fecha o que estiver aberto (painel do castelo, card da torre, painel da onda, seleção de tropa). Sem nada aberto, não faz nada.

Tocar em outro alvo troca a seleção: selecionar uma tropa fecha o card da torre e os painéis; abrir o card da torre ou o painel do castelo tira a seleção de tropa. Tocar na barra do topo ou dentro de um painel aberto não é "fora": esse toque não chega ao mapa.

Pausa tática: continua sem ordens (mover tropa, pôr bandeira, abrir castelo são recusados como hoje); "tocar fora fecha" vale também na pausa, porque não é ordem.

### Modo bandeira sem faixa

- Entra tocando na bandeira (ou pelo botão Bandeira de dentro do painel do castelo, que fecha o painel como hoje). Entrar tira a seleção de tropa e fecha os painéis.
- Enquanto dura, a linha da onda da barra do topo mostra, em destaque, "Toque no mapa para pôr a bandeira. Toque nela para cancelar." (mesmo mecanismo da marca da pausa tática; a barra passa a ter um jeito só de mostrar um aviso de modo, e a pausa tática tem prioridade se as duas coisas coincidirem; ligar a pausa sai do modo bandeira, como hoje).
- A bandeira fica realçada enquanto o modo dura (por exemplo o disco da base maior ou mais claro).
- A `FaixaDoModo` é apagada.

### Parecer tocável

- **Bandeira:** maior (mastro e pano), com um disco amarelo na base, no molde do marco do portão. Com uma tropa de 10 parada em cima do ponto da bandeira, o pano fica acima das cabeças e do número da tropa, e sobra pelo menos 60 px de altura do pano fora da caixa de toque da tropa: tocar no pano pega a bandeira, tocar nas unidades pega a tropa. A área de toque da bandeira tem pelo menos 120×120.
- **Castelo:** uma etiqueta "Castelo" no estilo do número das tropas (texto, não botão), acima do portão, que some quando o painel está aberto. A etiqueta não cobre tropa parada no portão nem a bandeira.
- Sem animação nesta história.

### O que sai

- `barra_de_acoes.gd` inteira, a reserva de altura que ela usava em `tela_partida.gd`, e o que a escondia em `dono_dos_paineis.gd` e `ligacao_das_pausas.gd`.
- `faixa_do_modo.gd`.
- `test_botoes_fora_das_rotas.gd`: saem os casos dos botões; o que ele protege e continua valendo (tropas no fim das rotas inteiras e tocáveis) fica, com outro nome de arquivo se fizer sentido.

### Pendência da história anterior

A tela usada para medir a folga de baixo nas telas altas (uma `SubViewport` em `vista_do_mapa.gd`) é solta depois de medir.

### Com o John

Vai num pedido de resposta, sem parar a construção (constrói-se a opção marcada): com tropa selecionada, tocar em cima da bandeira ou do castelo **move a tropa** para lá (opção construída, porque os dois estão dentro do raio do castelo, e o texto dele diz que tocar no raio move). A outra opção seria trocar para a bandeira ou para o castelo.

Ficam para ele avaliar no teste do pacote, escritos no PR: o botão Bandeira de dentro do painel do castelo ficou; selecionar uma tropa fecha o card da torre; tocar fora fecha também o painel da onda; o sinal de "tocável" é estático (bandeira maior com disco, etiqueta "Castelo").

### Testes

- Roteador: cada passo da ordem acima, com os empates (tropa parada no portão em cima da bandeira; tropa ao lado de torre; castelo atrás de tropa).
- Varredura de 1920 a 3000 (as alturas que existem em aparelho; abaixo de 1920 a tela ganha faixas laterais e mantém 1920 lógicos): bandeira no portão com tropa de 10 em cima → o pano tem pelo menos 60 px livres e o toque no pano pega a bandeira; a etiqueta do castelo não cobre tropa, bandeira, rota nem sinalizador.
- Área de movimento: ponto no eixo da rota, na beira (meia largura + 1 u), logo depois da beira, dentro e fora do raio do castelo, no mar e na areia entre rotas.
- "Tocar fora" para cada coisa aberta, inclusive na pausa tática; toque na barra do topo e dentro de painel não fecha.
- Modo bandeira: entrar pela bandeira e pelo painel; sair pondo, tocando nela, por sinalizador e pela pausa; o aviso na linha da onda aparece e some; não existe nó da faixa do modo nem da barra de ações.
- Os testes que hoje usam `%BotaoCastelo` passam a abrir o painel tocando no corpo do castelo (um ajudante de teste só).

### Documentos

`docs/GUIA_TESTE_MARCO_1.md` (linhas 38-39, 55-57, 64, 76) e `docs/MARCO_1_CONFERENCIA.md` (linhas 148, 153): descrever o toque direto e o fechar ao tocar fora.

### Conferência antes do PR

Suíte inteira. Capturas por `SubViewport` em 1080×1920 e 1080×2340: partida com tropas no portão, modo bandeira ligado, painel do castelo aberto, tropa selecionada. Depois do push, eu confiro no export web.

## O que fica com quem constrói

O tamanho exato da bandeira e do disco, a posição da etiqueta, nomes internos, como dividir o roteador, e quais testes antigos são reescritos ou saem (dizendo quais e por quê).
