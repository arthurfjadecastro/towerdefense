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
| M1 | Infantaria mata o fraco de infantaria de nível 1 (caso base) | 5 a 7 s | **John, D9 (#33)** |
| M2 | Arqueiro mata o mesmo inimigo | 7 a 9 s | Proposta |
| M3 | Cavalaria mata o mesmo inimigo | 4 a 5 s | Proposta |
| M4 | Torre (2 flechas por disparo) mata o mesmo inimigo | 3 a 4 s | Proposta; suspensa no #202 (ver 4.3) |
| M5 | Inimigo de nível 2 leva cerca de 2 vezes o tempo do nível 1; o de nível 3, cerca de 3 vezes | 1,7 a 2,3 vezes e 2,5 a 3,3 vezes | Proposta, seguindo a D3 (níveis valem 1, 2 e 3 pontos) |
| M6 | Fraco de infantaria de nível 1 mata uma infantaria | 18 a 22 s (ela aguenta cerca de 3 duelos seguidos) | Proposta |
| M7 | O mesmo inimigo mata um arqueiro | 7 a 9 s (frágil: morre rápido se for alcançado, GDD §5.5) | Proposta |
| M8 | O mesmo inimigo mata uma cavalaria | 30 a 36 s (mais vida, GDD §5.5) | Proposta |

Por que essas faixas: o inimigo de nível 3 leva mais tempo para morrer do que leva para matar uma infantaria sozinha. Isso é de propósito: é o "sinal para evoluir, não um muro" do GDD §12. Quem responde é o jogador, com mais unidades, torre ou evolução.

## 3. Tabela de status v0

### 3.1 Tropas do jogador

| Unidade | Custo (GDD §4.1) | Vida | Ataque | Defesa | Intervalo | Raio | Velocidade | Bloqueia (GDD §5.6) |
|---|---|---|---|---|---|---|---|---|
| Infantaria | 70 de Comida | 200 | 20 | 20 | 1 s | 3 | 1,0 | 1 |
| Arqueiro | 50 de Comida | 90 | 14 | 0 | 1 s | 7 | 1,0 | 0 |
| Cavalaria | 110 de Comida | 320 | 26 | 25 | 1 s | 3 | 1,6 | 1 |

### 3.2 Torre

| Torre | Custo (GDD §9) | Ataque por flecha | Flechas por disparo | Intervalo | Raio |
|---|---|---|---|---|---|
| Base | 300 de Ouro | 7,5 | 2 | 1 s | 4,5 |
| 1ª evolução ("mais raio e mais ataque", GDD §9) | 150 de Ouro | 9,5 | 2 | 1 s | 5,25 |
| 2ª evolução (#58: a terceira flecha) | 300 de Ouro | 9,5 | 3 | 1 s | 5,25 |

Mudou no #202 (pedido do John): raio e ataque pela metade em todos os níveis. Antes, base 15 de ataque e raio 9; evoluções 19 e 10,5. Flechas, intervalo e custos não mudaram. Os pontos de torre foram para junto da borda da rota (o centro a 3,5 u do eixo): cada torre alcança uma rota só, cerca de 5,7 u dela na base e 7,8 u evoluída (a exceção: a torre evoluída do terceiro ponto, na rota B, também alcança cerca de 2,5 u da rota A). O John decidiu que os números novos valem e que **as metas de tempo para matar são refeitas depois do teste**; até lá a M4 fica suspensa (seção 4.3).

O efeito da 2ª evolução no GDD (§9 e §19) segue pendente; no Marco 1 vale a decisão do #58 (a terceira flecha) e a do #68 (sem era).

### 3.3 Inimigos fracos

| Inimigo | Pontos no orçamento da onda (D3) | Vida | Ataque | Defesa | Intervalo | Raio | Velocidade |
|---|---|---|---|---|---|---|---|
| Fraco de infantaria, nível 1 | 1 | 100 | 12 | 10 | 1 s | 3 | 1,0 |
| Fraco de infantaria, nível 2 | 2 | 170 | 16 | 25 | 1 s | 3 | 1,0 |
| Fraco de infantaria, nível 3 | 3 | 230 | 20 | 40 | 1 s | 3 | 1,0 |
| Fraco arqueiro, nível 1 | 1 | 70 | 10 | 0 | 1,2 s | 7 | 1,0 |
| Fraco arqueiro, nível 2 | 2 | 110 | 13 | 10 | 1,2 s | 7 | 1,0 |
| Fraco arqueiro, nível 3 | 3 | 180 | 16 | 20 | 1,2 s | 7 | 1,0 |
| Fraco de cavalaria, nível 1 | 1 | 120 | 14 | 15 | 1 s | 3 | 1,5 |
| Fraco de cavalaria, nível 2 | 2 | 200 | 18 | 30 | 1 s | 3 | 1,5 |
| Fraco de cavalaria, nível 3 | 3 | 270 | 22 | 45 | 1 s | 3 | 1,5 |

Cada inimigo tira 1 vida do castelo, em qualquer nível (GDD §2.2). O fraco arqueiro só ataca unidades, nunca torre nem castelo (GDD §11.4).

## 4. Conferência: o que os números dão

Calculado com as fórmulas da seção 1 a partir das tabelas da seção 3. Se um número da seção 3 mudar, estas duas tabelas precisam ser refeitas.

### 4.1 Tempo para o jogador matar cada inimigo (segundos)

| Inimigo | Infantaria | Arqueiro | Cavalaria | Torre | Torre, 1ª evolução | Torre, 2ª evolução |
|---|---|---|---|---|---|---|
| Fraco de infantaria, nível 1 | 6 | 8 | 5 | 8 | 6 | 4 |
| Fraco de infantaria, nível 2 | 11 | 16 | 9 | 15 | 12 | 8 |
| Fraco de infantaria, nível 3 | 17 | 23 | 13 | 22 | 17 | 12 |
| Fraco arqueiro, nível 1 | 4 | 5 | 3 | 5 | 4 | 3 |
| Fraco arqueiro, nível 2 | 7 | 9 | 5 | 9 | 7 | 5 |
| Fraco arqueiro, nível 3 | 11 | 16 | 9 | 15 | 12 | 8 |
| Fraco de cavalaria, nível 1 | 7 | 10 | 6 | 10 | 8 | 5 |
| Fraco de cavalaria, nível 2 | 13 | 19 | 10 | 18 | 14 | 10 |
| Fraco de cavalaria, nível 3 | 20 | 28 | 16 | 27 | 21 | 14 |

Mudou no #202: com metade do ataque, a torre leva cerca do dobro do tempo (antes, base 4, 8, 11, 3, 5, 8, 5, 9 e 14 s; 1ª evolução 3, 6, 9, 2, 4, 6, 4, 7 e 11 s). Na praia, um inimigo fica uns 4,7 s no raio da torre base (5,5 s no ponto 3): a torre base sozinha não mata um fraco de infantaria de nível 1 que passa por ela (sobram 32 de 100 de vida); com a 2ª evolução, mata.

### 4.2 Tempo para cada inimigo matar uma unidade (segundos)

| Inimigo | Infantaria | Arqueiro | Cavalaria |
|---|---|---|---|
| Fraco de infantaria, nível 1 | 20 | 8 | 34 |
| Fraco de infantaria, nível 2 | 15 | 6 | 25 |
| Fraco de infantaria, nível 3 | 12 | 5 | 20 |
| Fraco arqueiro, nível 1 | 28,8 | 10,8 | 48 |
| Fraco arqueiro, nível 2 | 22,8 | 8,4 | 37,2 |
| Fraco arqueiro, nível 3 | 18 | 7,2 | 30 |
| Fraco de cavalaria, nível 1 | 18 | 7 | 29 |
| Fraco de cavalaria, nível 2 | 14 | 5 | 23 |
| Fraco de cavalaria, nível 3 | 11 | 5 | 19 |

### 4.3 As metas, uma a uma

| Meta | Resultado | Situação |
|---|---|---|
| M1 · 5 a 7 s | 6 s | dentro |
| M2 · 7 a 9 s | 8 s | dentro |
| M3 · 4 a 5 s | 5 s | dentro |
| M4 · 3 a 4 s | 8 s (antes 4 s) | **suspensa no #202**: o John decidiu que as metas são refeitas depois do teste; o teste dela fica pendente, com a faixa como está |
| M5 · níveis 2 e 3 contra a infantaria | fraco de infantaria: 1,8 e 2,8 vezes; fraco arqueiro: 1,8 e 2,8 vezes; fraco de cavalaria: 1,9 e 2,9 vezes | dentro |
| M6 · 18 a 22 s | 20 s | dentro |
| M7 · 7 a 9 s | 8 s | dentro |
| M8 · 30 a 36 s | 34 s | dentro |

## 5. O que não está aqui

- **Evoluções de tropa e eras:** Marco 2. O GDD §11.6 já dá a faixa (defesa +10 a +25 e ataque +10% a +20% por nível).
- **Herói (Heitor):** Marco 3.
- **Lista das 10 ondas** (quantos inimigos, de que nível, em que rota): não está aqui; é o item P0-03 do Marco 1.
- **Medidas do mapa** (tamanho real dos raios, comprimento das rotas, pontos de torre): pendentes no GDD §19. O raio e a velocidade aqui são relativos.
- **Efeito da 2ª evolução da torre:** pendente (seção 3.2).
- **Recompensa por abate:** fica no GDD §4.2 (15 a 20 de Comida e 8 a 10 de Ouro por fraco). Desde o #208 os dados pagam a metade, arredondada para cima: 8 a 10 de Comida e 4 a 5 de Ouro por fraco.

## 6. Para o John aprovar

1. As metas M2 a M8 fazem sentido? Elas dizem o quanto cada tropa é melhor ou pior que a infantaria.
2. Os números da seção 3 podem ser o ponto de partida da simulação?
3. O que mudar. Basta dizer o número novo; as tabelas da seção 4 são refeitas.

A aprovação é a homologação do PR desta issue pelo John.
