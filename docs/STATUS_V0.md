# Tabela de status v0 e metas de tempo para matar

| Campo | Valor |
|---|---|
| Status | **Proposta v0, aguardando o John.** Negócio e regras são a área dele (`docs/TUTORIAL.md`, "Voz final por área") |
| Issue | #21 · depende da decisão D9 (#33) |
| Vale para | Marco 1 (tropas sem evolução, uma torre, inimigos fracos em 3 níveis) |
| Data | 2026-12-04 |

**Papel deste arquivo:** é a fonte única dos números de combate do Marco 1. As regras continuam no GDD. A simulação do combate usa estes números; se um número mudar, muda aqui primeiro.

**De onde vieram os números:** só a meta do caso base foi decidida (John, D9). Todo o resto é proposta do Claude, montada para caber nas faixas do GDD §11.6 e bater com a meta do John. O John ajusta o que quiser; as tabelas da seção 4 mostram na hora o efeito de cada número.

## 1. Como ler

- **Dano por golpe** = ataque × 100 ÷ (100 + defesa do alvo), com dano mínimo 1 (GDD §11.6).
- **Tempo para matar** = número de golpes para zerar a vida × intervalo entre golpes. É a conta de um contra um, sem torre nem ajuda.
- **Intervalo** é o tempo entre dois golpes da mesma unidade, em segundos.
- **Raio** e **velocidade** estão em medidas relativas: o raio em "diâmetros de uma infantaria" (GDD §11.1) e a velocidade em relação à infantaria (1,0). O valor na tela depende das regras de mapa, que ainda estão pendentes (GDD §19).

## 2. Metas de tempo para matar

| # | Caso | Meta | Quem definiu |
|---|---|---|---|
| M1 | Infantaria mata o fraco de infantaria de nível 1 (caso base) | 5 a 7 s | **John, D9 (#33)**; suspensa no #209 (ver 4.3) |
| M2 | Arqueiro mata o mesmo inimigo | 7 a 9 s | Proposta; suspensa no #209 (ver 4.3) |
| M3 | Cavalaria mata o mesmo inimigo | 4 a 5 s | Proposta; suspensa no #209 (ver 4.3) |
| M4 | Torre (2 flechas por disparo) mata o mesmo inimigo | 3 a 4 s | Proposta; suspensa no #202 (ver 4.3) |
| M5 | Inimigo de nível 2 leva cerca de 2 vezes o tempo do nível 1; o de nível 3, cerca de 3 vezes | 1,7 a 2,3 vezes e 2,5 a 3,3 vezes | Proposta, seguindo a D3 (níveis valem 1, 2 e 3 pontos) |
| M6 | Fraco de infantaria de nível 1 mata uma infantaria | 18 a 22 s (ela aguenta cerca de 3 duelos seguidos) | Proposta; suspensa no #209 (ver 4.3) |
| M7 | O mesmo inimigo mata um arqueiro | 7 a 9 s (frágil: morre rápido se for alcançado, GDD §5.5) | Proposta; suspensa no #209 (ver 4.3) |
| M8 | O mesmo inimigo mata uma cavalaria | 30 a 36 s (mais vida, GDD §5.5) | Proposta; suspensa no #209 (ver 4.3) |

Por que essas faixas: o inimigo de nível 3 leva mais tempo para morrer do que leva para matar uma infantaria sozinha. Isso é de propósito: é o "sinal para evoluir, não um muro" do GDD §12. Quem responde é o jogador, com mais unidades, torre ou evolução.

## 3. Tabela de status v0

### 3.1 Tropas do jogador

| Unidade | Custo (GDD §4.1) | Vida | Ataque | Defesa | Intervalo | Raio | Velocidade | Bloqueia (GDD §5.6) |
|---|---|---|---|---|---|---|---|---|
| Infantaria | 70 de Comida | 180 | 18 | 20 | 1 s | 3 | 1,0 | 1 |
| Arqueiro | 50 de Comida | 81 | 8,8 | 0 | 1 s | 7 | 1,0 | 0 |
| Cavalaria | 110 de Comida | 256 | 20,8 | 25 | 1 s | 3 | 1,6 | 1 |

Mudou no #209 (pedido do John): vida e ataque da infantaria e do arqueiro −10% e da cavalaria −20%, sem arredondar; a defesa e o resto não mudaram. Antes: infantaria 200 e 20, arqueiro 90 e 14, cavalaria 320 e 26. A carta do painel do castelo mostra o número arredondado (o ataque 12,6 do arqueiro aparece como 13 e o 20,8 da cavalaria como 21).

Mudou em 12/12/2026 (pedido do John, #264): ataque do arqueiro −30%, de 12,6 para 8,8 (30% a menos dá 8,82; uma casa decimal, como na ficha). A carta mostra 9.

### 3.2 Torre

| Torre | Custo (GDD §9) | Ataque por flecha | Flechas por disparo | Intervalo | Raio |
|---|---|---|---|---|---|
| Base | 300 de Ouro | 11,25 | 2 | 1 s | 6,75 |
| 1ª evolução ("mais raio e mais ataque", GDD §9) | 150 de Ouro | 14,25 | 2 | 1 s | 7,875 |
| 2ª evolução (#58: a terceira flecha) | 300 de Ouro | 14,25 | 3 | 1 s | 7,875 |

Mudou em 12/12/2026 (pedido do John, #264): raio e ataque 50% maiores em todos os níveis (7,5 × 1,5 = 11,25 e 4,5 × 1,5 = 6,75 na base; 9,5 × 1,5 = 14,25 e 5,25 × 1,5 = 7,875 nas evoluções). A torre pode alcançar 2 rotas. Os trechos de rota do parágrafo abaixo são de antes desse aumento.

Mudou no #202 (pedido do John): raio e ataque pela metade em todos os níveis. Antes, base 15 de ataque e raio 9; evoluções 19 e 10,5. Flechas, intervalo e custos não mudaram. Os pontos de torre foram para junto da borda da rota (o centro a 3,5 u do eixo): cada torre alcança uma rota só, cerca de 5,7 u dela na base e 7,8 u evoluída (a exceção: a torre evoluída do terceiro ponto, na rota B, também alcança cerca de 2,5 u da rota A). O John decidiu que os números novos valem e que **as metas de tempo para matar são refeitas depois do teste**; até lá a M4 fica suspensa (seção 4.3).

O efeito da 2ª evolução no GDD (§9 e §19) segue pendente; no Marco 1 vale a decisão do #58 (a terceira flecha) e a do #68 (sem era).

### 3.3 Inimigos fracos

| Inimigo | Pontos no orçamento da onda (D3) | Vida | Ataque | Defesa | Intervalo | Raio | Velocidade |
|---|---|---|---|---|---|---|---|
| Fraco de infantaria, nível 1 | 1 | 125 | 15 | 10 | 1 s | 3 | 1,0 |
| Fraco de infantaria, nível 2 | 2 | 212,5 | 20 | 25 | 1 s | 3 | 1,0 |
| Fraco de infantaria, nível 3 | 3 | 287,5 | 25 | 40 | 1 s | 3 | 1,0 |
| Fraco arqueiro, nível 1 | 1 | 87,5 | 12,5 | 0 | 1,2 s | 7 | 1,0 |
| Fraco arqueiro, nível 2 | 2 | 137,5 | 16,25 | 10 | 1,2 s | 7 | 1,0 |
| Fraco arqueiro, nível 3 | 3 | 225 | 20 | 20 | 1,2 s | 7 | 1,0 |
| Fraco de cavalaria, nível 1 | 1 | 150 | 17,5 | 15 | 1 s | 3 | 1,5 |
| Fraco de cavalaria, nível 2 | 2 | 250 | 22,5 | 30 | 1 s | 3 | 1,5 |
| Fraco de cavalaria, nível 3 | 3 | 337,5 | 27,5 | 45 | 1 s | 3 | 1,5 |

Mudou no #209 (pedido do John): vida e ataque de todos os inimigos +25%, sem arredondar; a defesa e o resto não mudaram. Antes, vida e ataque por nível: infantaria 100 e 12, 170 e 16, 230 e 20; arqueiro 70 e 10, 110 e 13, 180 e 16; cavalaria 120 e 14, 200 e 18, 270 e 22.

Cada inimigo tira 1 vida do castelo, em qualquer nível (GDD §2.2). O fraco arqueiro só ataca unidades, nunca torre nem castelo (GDD §11.4).

## 4. Conferência: o que os números dão

Calculado com as fórmulas da seção 1 a partir das tabelas da seção 3. Se um número da seção 3 mudar, estas duas tabelas precisam ser refeitas.

### 4.1 Tempo para o jogador matar cada inimigo (segundos)

| Inimigo | Infantaria | Arqueiro | Cavalaria | Torre | Torre, 1ª evolução | Torre, 2ª evolução |
|---|---|---|---|---|---|---|
| Fraco de infantaria, nível 1 | 8 | 16 | 7 | 10 | 8 | 5 |
| Fraco de infantaria, nível 2 | 15 | 31 | 13 | 18 | 14 | 10 |
| Fraco de infantaria, nível 3 | 23 | 46 | 20 | 27 | 22 | 15 |
| Fraco arqueiro, nível 1 | 5 | 10 | 5 | 6 | 5 | 4 |
| Fraco arqueiro, nível 2 | 9 | 18 | 8 | 11 | 8 | 6 |
| Fraco arqueiro, nível 3 | 15 | 31 | 13 | 18 | 15 | 10 |
| Fraco de cavalaria, nível 1 | 10 | 20 | 9 | 12 | 10 | 7 |
| Fraco de cavalaria, nível 2 | 19 | 37 | 16 | 22 | 18 | 12 |
| Fraco de cavalaria, nível 3 | 28 | 56 | 24 | 33 | 26 | 18 |

Mudou em 12/12/2026 (pedido do John, #264): ataque do arqueiro de 12,6 para 8,8; a coluna do arqueiro, antes 11, 22, 32, 7, 13, 22, 14, 26 e 39 s.

Mudou no #202: com metade do ataque, a torre leva cerca do dobro do tempo (antes, base 4, 8, 11, 3, 5, 8, 5, 9 e 14 s; 1ª evolução 3, 6, 9, 2, 4, 6, 4, 7 e 11 s). Na praia, um inimigo fica uns 4,7 s no raio da torre base (5,5 s no ponto 3): a torre base sozinha não mata um fraco de infantaria de nível 1 que passa por ela (sobram 32 de 100 de vida); com a 2ª evolução, mata.

Mudou no #250: todos 40% mais rápidos; o inimigo fica uns 3,4 s no raio da torre base (cerca de 3,9 s no ponto 3), antes 4,7 s e 5,5 s. É conta (os valores de antes divididos por 1,4), não medida.

Mudou no #209: com tropas mais fracas e inimigos mais fortes, todos os tempos subiram. Antes (depois do #202), por linha da tabela: infantaria 6, 11, 17, 4, 7, 11, 7, 13 e 20 s; arqueiro 8, 16, 23, 5, 9, 16, 10, 19 e 28 s; cavalaria 5, 9, 13, 3, 5, 9, 6, 10 e 16 s; torre base 8, 15, 22, 5, 9, 15, 10, 18 e 27 s; 1ª evolução 6, 12, 17, 4, 7, 12, 8, 14 e 21 s; 2ª evolução 4, 8, 12, 3, 5, 8, 5, 10 e 14 s. A torre base sozinha agora deixa o fraco de infantaria de nível 1 com cerca de 57 de 125 de vida.

### 4.2 Tempo para cada inimigo matar uma unidade (segundos)

| Inimigo | Infantaria | Arqueiro | Cavalaria |
|---|---|---|---|
| Fraco de infantaria, nível 1 | 15 | 6 | 22 |
| Fraco de infantaria, nível 2 | 11 | 5 | 16 |
| Fraco de infantaria, nível 3 | 9 | 4 | 13 |
| Fraco arqueiro, nível 1 | 21,6 | 8,4 | 31,2 |
| Fraco arqueiro, nível 2 | 16,8 | 6 | 24 |
| Fraco arqueiro, nível 3 | 13,2 | 6 | 19,2 |
| Fraco de cavalaria, nível 1 | 13 | 5 | 19 |
| Fraco de cavalaria, nível 2 | 10 | 4 | 15 |
| Fraco de cavalaria, nível 3 | 8 | 3 | 12 |

Mudou no #209: antes, por linha da tabela: infantaria 20, 15, 12, 28,8, 22,8, 18, 18, 14 e 11 s; arqueiro 8, 6, 5, 10,8, 8,4, 7,2, 7, 5 e 5 s; cavalaria 34, 25, 20, 48, 37,2, 30, 29, 23 e 19 s.

### 4.3 As metas, uma a uma

| Meta | Resultado | Situação |
|---|---|---|
| M1 · 5 a 7 s | 8 s (antes 6 s) | **suspensa no #209** |
| M2 · 7 a 9 s | 11 s (antes 8 s) | **suspensa no #209** |
| M3 · 4 a 5 s | 7 s (antes 5 s) | **suspensa no #209** |
| M4 · 3 a 4 s | 10 s (antes 8 s no #202 e 4 s antes dele) | **suspensa no #202**: o John decidiu que as metas são refeitas depois do teste; o teste dela fica pendente, com a faixa como está. No #209 a torre não mudou, mas o caso base ganhou vida |
| M5 · níveis 2 e 3 contra a infantaria | fraco de infantaria: 1,9 e 2,9 vezes; fraco arqueiro: 1,8 e 3,0 vezes; fraco de cavalaria: 1,9 e 2,8 vezes (antes 1,8 e 2,8; 1,8 e 2,8; 1,9 e 2,9) | dentro |
| M6 · 18 a 22 s | 15 s (antes 20 s) | **suspensa no #209** |
| M7 · 7 a 9 s | 6 s (antes 8 s) | **suspensa no #209** |
| M8 · 30 a 36 s | 22 s (antes 34 s) | **suspensa no #209** |

Mudou no #209 (pedido do John): com tropas mais fracas e inimigos mais fortes, seis metas saíram da faixa (M1, M2, M3, M6, M7 e M8; a M4 já estava suspensa e a M5 continua dentro). O John decidiu na issue que **as metas são refeitas depois do teste**: até lá o teste de cada uma prende o valor de hoje e fica pendente, com a meta e a faixa como estão.

## 5. O que não está aqui

- **Evoluções de tropa e eras:** Marco 2. O GDD §11.6 já dá a faixa (defesa +10 a +25 e ataque +10% a +20% por nível).
- **Herói (Heitor):** Marco 3.
- **Lista das 10 ondas** (quantos inimigos, de que nível, em que rota): não está aqui; é o item P0-03 do Marco 1.
- **Medidas do mapa** (tamanho real dos raios, comprimento das rotas, pontos de torre): pendentes no GDD §19. O raio e a velocidade aqui são relativos.
- **Efeito da 2ª evolução da torre:** pendente (seção 3.2).
- **Recompensa por abate:** fica no GDD §4.2 (15 a 20 de Comida e 8 a 10 de Ouro por fraco). Desde o #208 os dados pagam a metade, arredondada para cima: 8 a 10 de Comida e 4 a 5 de Ouro por fraco. Mudou no #250 (pedido do John): o dobro disso, 16 a 20 de Comida e 8 a 10 de Ouro por fraco (16 e 8, 18 e 10, 20 e 10 por nível).
- **Velocidade em campo:** a velocidade das tabelas é relativa; em campo ela é multiplicada pela base da fase. Mudou no #250 (pedido do John): na praia a base passou de 1,2 para 1,68 unidade de mapa por segundo (todos 40% mais rápidos; a tabela não muda). Com isso o inimigo fica uns 29% menos tempo no raio da torre: uns 3,4 s no raio da torre base (antes 4,7 s, seção 4.1). Os tempos da seção 4 não mudam: eles medem o duelo parado.

## 6. Para o John aprovar

1. As metas M2 a M8 fazem sentido? Elas dizem o quanto cada tropa é melhor ou pior que a infantaria.
2. Os números da seção 3 podem ser o ponto de partida da simulação?
3. O que mudar. Basta dizer o número novo; as tabelas da seção 4 são refeitas.

A aprovação é a homologação do PR desta issue pelo John.
