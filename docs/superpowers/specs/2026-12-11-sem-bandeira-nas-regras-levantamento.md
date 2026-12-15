# Levantamento: #250 (ritmo da partida) e #252 (Marco 1 sem bandeira)

Somente leitura, feito em `C:/sistemas/towerdefense-250` (branch `marco-1/a13-ritmo-da-partida`, HEAD `98da1e3` = topo do PR #249, `marco-1/a12-blocos-misturados`). Worktree limpa ao fim. Linhas citadas são do HEAD.

## Fatos conferidos (e uma correção)

- Relógio: 20 passos/s (`jogo/nucleo/partida/relogio.gd:9-10`, `DURACAO_DO_PASSO = 0,05`). Confirmado.
- Fase real `praia_de_troia`; fase de ensaio = praia com 100.000 vidas (`jogo/testes/apoio/fase_de_ensaio.gd`). Confirmado.
- 7 metas pendentes por `_meta_a_refazer` (`jogo/testes/dados/test_metas_de_status.gd:22`, chamadas nas linhas 32, 39, 46, 57, 74, 81, 88). Confirmado. Elas não dependem de velocidade nem de economia: **não mudam** com o #250.
- Blocos de até 5, na velocidade de marcha do mais lento (`jogo/nucleo/sistemas/blocos_da_onda.gd:108-109`, `jogo/nucleo/partida/inimigo.gd:56-57`). Confirmado.
- Teste pendente do castelo: `jogo/testes/telas/partida/test_castelo_no_mapa.gd:226-238`. Confirmado.
- **Correção:** não há só UMA âncora na fase real. Além de `test_ancora_do_equilibrio_o_roteiro_na_fase_real` (`jogo/testes/dados/test_partida_inteira_com_defesa.gd:319-351`), o arquivo `jogo/testes/dados/test_partida_na_praia.gd` tem **mais 4 âncoras de regressão na fase real** (`Catalogo.fase(&"praia_de_troia")`, não a de ensaio), todas com o padrão "Mudou no #NNN": linhas 50-92 (com defesa: 15 vidas, 20 abates), 113-152 (três e três: passo 2270), 190-222 (mandadas rota acima: chegada no passo 1011, derrota no 2568) e 247-272 (só a torre: passo 1770, dano 656,4). Todas mudam com o #250 e com o #252.

---

## A. #250 Acelerar o ritmo da partida

### A.1 Ouro e comida: início e abate

| O quê | Onde (arquivo:linha) | Hoje (topo do pacote) | Novo | Número quebrado? |
|---|---|---|---|---|
| Comida inicial | `jogo/dados/fases/praia_de_troia.tres:364` | 700 | **1050** | não |
| Ouro inicial | `jogo/dados/fases/praia_de_troia.tres:365` | 500 | **750** | não |
| Renda/s (comida, ouro) | `praia_de_troia.tres:366-367` | 0 e 0 | não pedido (fica 0) | – |
| Abate nível 1 (inf, arq, cav) | `fraco_infantaria_1.tres:22-23`, `fraco_cavalaria_1.tres:22-23`, `fraco_arqueiro_1.tres:23-24` | 8 comida / 4 ouro | **16 / 8** | não |
| Abate nível 2 | `fraco_infantaria_2.tres:22-23`, `fraco_cavalaria_2.tres:22-23`, `fraco_arqueiro_2.tres:23-24` | 9 / 5 | **18 / 10** | não |
| Abate nível 3 | `fraco_infantaria_3.tres:22-23`, `fraco_cavalaria_3.tres:22-23`, `fraco_arqueiro_3.tres:23-24` | 10 / 5 | **20 / 10** | não |

(Os arqueiros têm uma linha a mais, `velocidade_do_projetil`, por isso o abate fica uma linha abaixo.)

- Os campos são `int` (`jogo/nucleo/fichas/ficha_unidade.gd:34-35`, `ficha_fase.gd:94-95`); ×2 e ×1,5 dão inteiros exatos em todos os casos. **Nenhum número quebrado.**
- Onde o abate é pago: `jogo/nucleo/combate/combate.gd:247` (`receber_abate`) e `:249` (o evento `INIMIGO_MORREU` leva a comida do abate em `valor`, mas a tela não usa esse valor). Soma por onda: `jogo/nucleo/fichas/ficha_onda.gd:17-27`, usada no prêmio de antecipar (`jogo/nucleo/sistemas/premio.gd:20-22`).
- Total da fase em abates (537 inimigos): hoje 4464 de comida e 2286 de ouro; novo 8928 e 4572.
- Prêmio de antecipar a onda 2 (39 infantarias nível 1): em abates, hoje 312 e 156, novo 624 e 312. No 1º passo da janela (10%): hoje **+31 / +16**, novo **+62 / +31**. No meio da janela (5%): hoje 16 / 8, novo 31 / 16. No último passo: 0 / 0 nos dois.
- Consequência de jogo: com 750 de ouro cabem torre + 1ª evolução + **2ª evolução** (300+150+300) ou **duas torres + uma evolução** (300+300+150). Com 1050 de comida, 15 infantarias, 21 arqueiros ou 9 cavalarias.

### A.6 Comparação `origin/main` x topo do pacote (pedido: "o dobro do que dá hoje")

`git show origin/main:` (main em `936ac11`; o pacote está 81 commits à frente).

| Valor | `origin/main` | Topo (PR #249) | ×2 / ×1,5 sobre o topo | ×2 / ×1,5 sobre a main |
|---|---|---|---|---|
| Comida / ouro iniciais | 1000 / 1000 | 700 / 500 | 1050 / 750 | 1500 / 1500 |
| Renda por segundo (comida, ouro) | 1 / 1 | 0 / 0 | – | – |
| Abate nível 1 (comida/ouro) | 15 / 8 | 8 / 4 | 16 / 8 | 30 / 16 |
| Abate nível 2 | 18 / 9 | 9 / 5 | 18 / 10 | 36 / 18 |
| Abate nível 3 | 20 / 10 | 10 / 5 | 20 / 10 | 40 / 20 |
| `velocidade_base` (u/s da velocidade 1,0) | 1,2 | 1,2 | 1,68 | 1,68 |
| Multiplicadores (inf/arq/cav; inimigos inf/arq/cav) | 1,0/1,0/1,6; 1,0/1,0/1,5 | iguais | iguais | iguais |

Leitura: o #250 foi aberto pelo John em 10/12 às 23:45 (UTC), depois do PR #249 (10/12 às 16:21), que é o link que ele testa. O "hoje" quase certamente é o topo. Curioso: o abate do topo ×2 fica quase igual ao da main (16/8 contra 15/8; 18/10 contra 18/9; 20/10 igual). Já o início não volta ao da main: 1050/750 contra 1000/1000, e sem renda por segundo.

### A.2 Velocidades de deslocamento

Unidade: a ficha guarda um **multiplicador relativo à infantaria** (`ficha_unidade.gd:22-23`). A fase guarda `velocidade_base` em **u/s da velocidade 1,0** (`ficha_fase.gd:33-34`; praia `praia_de_troia.tres:356` = 1,2). O deslocamento por passo é sempre `multiplicador × velocidade_base × 0,05`.

| Quem | Ficha (arquivo:linha) | Multiplicador | u/s hoje | u/s ×1,4 | u por passo hoje → novo |
|---|---|---|---|---|---|
| Infantaria (jogador) | `dados/unidades/infantaria.tres:17` | 1,0 | 1,2 | 1,68 | 0,06 → 0,084 |
| Arqueiro (jogador) | `dados/unidades/arqueiro.tres:17` | 1,0 | 1,2 | 1,68 | 0,06 → 0,084 |
| Cavalaria (jogador) | `dados/unidades/cavalaria.tres:17` | 1,6 | 1,92 | 2,688 | 0,096 → 0,1344 |
| Fraco de infantaria 1/2/3 | `dados/inimigos/fraco_infantaria_N.tres:17` | 1,0 | 1,2 | 1,68 | 0,06 → 0,084 |
| Fraco arqueiro 1/2/3 | `dados/inimigos/fraco_arqueiro_N.tres:17` | 1,0 | 1,2 | 1,68 | 0,06 → 0,084 |
| Fraco de cavalaria 1/2/3 | `dados/inimigos/fraco_cavalaria_N.tres:17` | 1,5 | 1,8 | 2,52 | 0,09 → 0,126 |
| Reagrupamento da unidade (×1,5) | `praia_de_troia.tres:370` | ×1,5 da própria | 1,8 a 2,88 | 2,52 a 4,03 | segue a base |
| Chefe / inimigo forte | – | não achei (não existem no Marco 1) | – | – | – |
| Flecha (torre e arqueiros) | `torre.tres:36`, fichas `velocidade_do_projetil` | 20 u/s fixo | 20 | não muda | 1,0 |

Onde a velocidade entra na conta (todas multiplicam por `_fase.velocidade_base`):
- `jogo/nucleo/sistemas/inimigos.gd:58` (marcha do inimigo, pela velocidade de marcha do bloco)
- `jogo/nucleo/combate/presas.gd:64` (inimigo fora do caminho, pela ficha dele)
- `jogo/nucleo/sistemas/tropas.gd:286` (tropa, na velocidade da mais lenta: `tropa.gd:65-70`)
- `jogo/nucleo/sistemas/tropas.gd:241` e `:246` (unidade indo ao alvo, e reagrupando ×1,5)
- `jogo/nucleo/sistemas/blocos_da_onda.gd:108-109` e `ondas.gd:92` (velocidade do bloco = menor multiplicador; não usa a base)
- Desenho: `jogo/telas/partida/tela_partida.gd:197` passa `fração do passo × 0,05 × velocidade_base`, e `desenho_de_inimigos.gd:357` multiplica pela velocidade de marcha. Só os inimigos são adiantados entre passos; as tropas são desenhadas no passo (sem interpolação).

**Arredondamento ou aritmética inteira que dependa da velocidade: não achei.** Todas as contas são em `float`; a chegada usa folga (`Mapa.FOLGA_DA_CHEGADA = 1e-6`, `mapa.gd:21`). O instante dos blocos (`j × 75 / n`, a cada 12,5 s) não depende da velocidade. A conversão para passos (`Relogio.passos_de`, `relogio.gd:29`) só é usada para tempos, nunca para distâncias.

Duas formas de aplicar os +40%:
- **A (recomendada): `velocidade_base` 1,2 → 1,68** (uma linha, `praia_de_troia.tres:356`). Acelera todos igualmente, mantém a convenção "1,0 = infantaria" das fichas e da tabela de status (`docs/STATUS_V0.md:19`, tabelas 3.1 e 3.3) e não mexe nos testes que usam a `Fabrica` (base 1,0) nem nos que usam `MapaDaPraia` (que não copia a base: `jogo/testes/apoio/mapa_da_praia.gd:7-16`).
- B: multiplicar as 12 fichas por 1,4 (1,4 / 2,24 / 2,1). Quebra a convenção "infantaria = 1,0", muda a tabela de status e `test_ondas_da_praia.gd:137` e `:156`, e deixa enganosos os testes de travessia que assumem a infantaria em 1,0.

Tempos de travessia (calculados das rotas do `.tres`):

| Rota | Comprimento (rota + travessia) | Infantaria hoje → novo | Cavalaria inimiga hoje → novo |
|---|---|---|---|
| A | 51,82 + 12,57 u | 43,2 s na rota / 53,7 s até o portão → 30,8 / 38,3 s | 35,8 → 25,6 s |
| B | 50,19 + 11,00 u | 41,8 / 51,0 s → 29,9 / 36,4 s | 34,0 → 24,3 s |
| C | 51,64 + 12,39 u | 43,0 / 53,4 s → 30,7 / 38,1 s | 35,6 → 25,4 s |

### A.3 O que muda de comportamento com todos 40% mais rápidos

- **Torre:** o centro do ponto fica a 3,5 u do eixo, então a corda dentro do raio é de cerca de 5,66 u na base (raio 4,5) e 7,83 u evoluída (5,25). Infantaria dentro do raio: base 4,7 s → 3,4 s; evoluída 6,5 s → 4,7 s. Cavalaria: 3,1 s → 2,2 s (base). Com 1 disparo por segundo, a torre dá cerca de 29% menos disparos por inimigo (1/1,4). A M4 (torre mata o caso base em 10 s) já está pendente.
- **Arqueiros (raio 7):** a janela de tiro de quem só passa encolhe na mesma proporção (14 u: 11,7 s → 8,3 s). O arqueiro inimigo para quando tem alguém na mira (`inimigos.gd:56`), então o duelo parado não muda.
- **Bloqueio e encontro:** a aproximação somada (tropa 2,69 + inimigo 2,52 u/s = 0,26 u por passo) continua bem menor que o contato (1,0 u) e o raio (3 u). Ninguém atravessa o alcance num passo só. Tropa em marcha não para (#145), o que não muda.
- **Recuo e retirada:** o reagrupamento é relativo (×1,5), então escala junto.
- **Vida no portão:** pela distância que falta (`castelo.gd:26`), com folga, então não muda.
- **Tempo entre ondas (75 s):** não muda. Os blocos entram a cada 12,5 s e ficam mais espaçados no mapa (15 u → 21 u entre blocos de infantaria). O alcance entre blocos de velocidades diferentes não muda (só depende da razão), e com a travessia mais curta acontece menos.
- **"Inimigo vivo até a onda seguinte" (#181):** o último bloco de uma rota com 6 blocos entra aos 62,5 s e chega ao portão uns 100 s depois do início (antes 116 s). Numa rota só de cavalaria com 3 blocos (onda 3, rota C), o último entra aos 50 s e chega aos 75,5 s, praticamente junto com a onda seguinte (antes 85,8 s).
- **Duração da partida sem defesa:** cerca de 12,97 min → 12,76 min. Continua na faixa de 11 a 14 de `test_ondas_da_praia.gd:192-213`.
- **Desenho:** a animação de andar é fixa em 10 quadros/s (`animacao_da_unidade.gd:27`) e não segue a velocidade, então o pé "patina" 40% mais (só visual). As tropas não são interpoladas entre passos: 0,084 a 0,134 u a cada 3 quadros a 60 fps, um pouco mais de serrilhado. `TEMPO_PARA_PARAR` (0,15 s, `animacao_da_unidade.gd:33`) não depende da velocidade.
- **Desempenho:** menos inimigos ao mesmo tempo em campo (a travessia é mais curta), então só melhora.

### A.4 Testes e documentos que fixam esses números

Legenda: **muda** = trocar o valor esperado; **regravar** = âncora a regravar com "Mudou no #250"; **não muda**.

| Arquivo:linha | O que fixa | Efeito |
|---|---|---|
| `testes/dados/test_fase_praia.gd:131` | `velocidade_base` 1,2 | muda (1,68), se for a forma A |
| `testes/dados/test_fase_praia.gd:140-144` | infantaria atravessa a rota em 40 a 55 s | **quebra**: passa a 29,9 a 30,8 s. A faixa veio do #74 ("ponto de partida, ajustar depois do teste"); é preciso uma faixa nova (por exemplo 28 a 40 s), registrada |
| `testes/dados/test_fase_praia.gd:146-151` | chega ao portão em 40 a 55 s | **quebra**: 36,4 a 38,3 s. Mesma decisão |
| `testes/dados/test_fase_praia.gd:163-170` | 700 / 500 | muda (1050 / 750) |
| `testes/dados/test_catalogo.gd:189-196` | abate 8/4, 9/5, 10/5 | muda (16/8, 18/10, 20/10) e o nome do teste ("metade arredondada") |
| `testes/dados/test_catalogo.gd:129` | velocidade > 0 | não muda |
| `testes/dados/test_economia_na_praia.gd:15-16, 21` | saldo 700 / 500 | muda |
| `testes/dados/test_economia_na_praia.gd:51-53, 57` | onda 2: 312/156; prêmio [31,16]; meio [16,8] | muda (624/312; [62,31]; [31,16]) |
| `testes/telas/partida/test_tela_partida.gd:209-218` | barra "Comida 700", "Ouro 500" | muda |
| `testes/telas/partida/test_tela_partida.gd:232, 237-238` | "Antecipar (+31 Comida, +16 Ouro)" | muda (+62 / +31) |
| `testes/telas/partida/test_tela_partida.gd:243-260` | fim da janela +0 / +0 | não muda (continua 0) |
| `testes/telas/partida/test_tela_partida.gd:438` | meio passo × `velocidade_base` | não muda (lê a base da fase de teste) |
| `testes/telas/partida/test_tela_partida.gd:315-350` | desempenho das ondas 9 e 10 da praia | não muda (só confere a entrada e o tempo; o pico de inimigos cai) |
| `testes/dados/test_ondas_da_praia.gd:137, 156` | velocidades dos blocos 1,5 / 1,0 (multiplicadores) | não muda na forma A; muda na B |
| `testes/dados/test_ondas_da_praia.gd:192-213` | fim da fase entre 11 e 14 min | não muda (12,76 min) |
| `testes/dados/test_partida_na_praia.gd:235` | com 500 de ouro, a 2ª evolução é recusada (`SEM_OURO`) | **quebra de sentido**: com 750 a 2ª evolução cabe. O roteiro do teste precisa mudar (por exemplo, evoluir duas vezes e conferir a recusa da construção de outra torre) |
| `testes/dados/test_partida_na_praia.gd:86-92, 147-152, 215-222, 266-272` | âncoras na fase real | regravar |
| `testes/dados/test_partida_inteira_com_defesa.gd:345-351` | âncora do equilíbrio (derrota no passo 2620, "2, 3, 0, 3", "0, 20") | regravar |
| `testes/dados/test_partida_inteira_com_defesa.gd:207-228` | estrutura (a torre construída depois, compras etc.) | provavelmente não muda, mas confira: com 750, `Roteiro.torre_a_comprar` faz duas torres + uma evolução já no começo, e a "torre construída depois" passa a depender da 3ª torre |
| `testes/apoio/roteiro.gd:80-110` | comentários e escolhas pensados para 500/700 (ANTECIPADAS, tropa da ordem) | revisar os comentários. O roteiro pode passar a gastar diferente, mas não quebra sozinho |
| `testes/telas/partida/test_fase_inteira_na_tela.gd:526-535, 600-612` | ensaio pela tela (afirmações com `>`) | provavelmente não muda. Rodar: os tempos de toque mudam com a velocidade |
| `testes/dados/test_metas_de_status.gd` (7 pendentes) | tempo para matar | não muda |
| `testes/nucleo/**` (Fabrica: base 1,0, abate 15/8, saldo 1000) | – | não muda |
| `testes/nucleo/combate/test_carga_do_combate.gd` | carga (Fabrica) | não muda |
| `docs/GUIA_TESTE_MARCO_1.md:52, 199` | 700/500, 8/4, 9/5, 10/5, "6 cavalarias" | muda o texto |
| `docs/MARCO_1_CONFERENCIA.md:27` ("cerca de 12,9 min"), `:49` (700/500, 8 e 4…) | – | muda o texto |
| `docs/STATUS_V0.md:138` | "8 a 10 de Comida e 4 a 5 de Ouro" | muda o texto |
| `GGD oficial/... v0.10.md:138, 145` | GDD: 1000/1000 e 15 a 20 / 8 a 10 | não muda (o GDD já diverge desde o #208) |

### A.5 A tela mostra recompensa por abate ou velocidade?

- **Recompensa por abate:** não aparece por abate. Aparece indiretamente no botão **"Antecipar (+N Comida, +N Ouro)"** (`Premio.de_antecipar`, que é 10% do que a onda rende em abates) e no **registro da partida** (painel e arquivo `user://registro_da_partida.txt`): linhas "comida por abate" e "ouro por abate", que são totais (`jogo/nucleo/sistemas/registro.gd:225-226`). O evento `INIMIGO_MORREU` carrega o valor, mas nenhuma tela o usa.
- **Velocidade de deslocamento:** não aparece. As cartas do painel do castelo mostram só "Vida · Atq · Def" (`jogo/telas/partida/painel_do_castelo.gd:466`). O "1x/2x" da barra é a velocidade do relógio, outra coisa.

---

## B. #252 Tirar a bandeira do Marco 1

### B.1 Onde a bandeira sobrou

Contagem de linhas com "bandeira" (sem distinguir maiúsculas). Sinônimos: "reunião" só aparece em "bandeira de reunião", nas mesmas linhas; "ponto de encontro" só no GDD e no MVP; `flag` só no addon GUT (não conta).

**Núcleo (a regra):**

| Arquivo | Linhas | Papel |
|---|---|---|
| `jogo/nucleo/sistemas/tropas.gd` | 10 | Estado `bandeira` (`:10-11`), nasce no portão (`:37`), `mover_bandeira` (`:40-46`, registra no registro), destino da compra (`:133`, `:141`: `definir_ponto(tropa, bandeira)`), comentário (`:3`) |
| `jogo/nucleo/partida/partida.gd` | 6 | Propriedade `bandeira` (`:37-40`), comando `mover_bandeira` (`:213-216`, gravado em `comandos` com x e y) |
| `jogo/nucleo/sistemas/registro.gd` | 5 | Contador `movimentos_da_bandeira` (`:36-37`, `:159-160`) e linha **"movimentos da bandeira"** no texto do registro (`:237`). **Aparece para o jogador** no painel do registro e no arquivo, então ainda é "bandeira na tela" |
| `jogo/nucleo/mapa/mapa.gd` | 2 | Só comentários (`:42`, `:282`) |

**Telas (só comentários "sem bandeira no Marco 1 (#233)"):** `telas/partida/tela_partida.gd:225`, `roteador_do_toque.gd:5`, `painel_do_castelo.gd:43`, `ligacao_do_castelo.gd:98`. Sem nó, desenho, toque nem texto: a #233 já tirou.

**Fichas e dados:** nada (0 nos `.tres` e `.tscn`).

**Gravação e reprodução:** `jogo/testes/apoio/roteiro.gd:53-54` (o replay sabe executar `mover_bandeira`). Ajudante `jogo/testes/apoio/bandeira_do_nucleo.gd` (3), que existe só para mover a bandeira por fora nos testes de tela.

**Testes (34 arquivos com a palavra), por papel:**

| Papel | Arquivos (linhas com "bandeira") |
|---|---|
| Testam a regra da bandeira (saem ou são reescritos) | `nucleo/partida/test_partida_bandeira.gd` (30, o arquivo inteiro); `nucleo/sistemas/test_tropas.gd` (13: `:194` nasce no portão, `:202` mover, `:259` comprar manda para a bandeira); `nucleo/sistemas/test_registro.gd` (11: `:37`, `:92`, `:202-207`, `:297`, `:341`, `:384`, `:456-461`) |
| Usam `mover_bandeira` como atalho para pôr a tropa num ponto antes de comprar (cerca de 50 chamadas: trocar por comprar + `mover_tropa`, ou por `Fabrica.tropa_parada`) | `nucleo/partida/test_partida_movimento.gd` (15; `:25` e `:37` têm o nome com bandeira), `test_partida_vagas.gd` (4), `test_partida_roteirizada.gd` (6; `:78` confere "movimentos da bandeira" = 1), `test_ordem_do_roteiro.gd` (1); `nucleo/combate/test_tropa_em_marcha.gd` (5; `:362` tem o nome com bandeira), `test_ajuda.gd`, `test_bloqueio.gd`, `test_bloqueio_no_portao.gd`, `test_excedente_ataca.gd`, `test_registro_do_bloqueio.gd`, `test_unidades_no_lugar.gd` (1 cada); `dados/test_partida_na_praia.gd` (14; âncoras `_praia_com_defesa` e `_praia_com_tres_e_tres`); `dados/test_partida_inteira_com_defesa.gd` (6; `_montar_a_defesa:80-82`, `_gastar:103`, `:224` exige `movimentos_da_bandeira > 0`); telas: `test_dono_dos_paineis.gd` (3), `test_mapa_nas_telas_altas.gd` (2), `test_pausas_na_tela.gd` (3), `test_roteador_do_toque.gd` (3), `test_selecao_de_tropa.gd` (4), `test_sinalizador.gd` (1), `test_torres_na_tela.gd` (3), `test_trabalho_por_quadro.gd` (6), `test_fase_inteira_na_tela.gd` (11; `_por_a_bandeira:225-227`, `:535` exige `movimentos_da_bandeira > 0`) |
| Provam que a tela não mostra a bandeira, mesmo com ela movida no núcleo (#233) | `telas/partida/test_castelo_no_mapa.gd` (29; `_nos_da_bandeira:78`, `_textos_com_bandeira:87`, `test_a_tela_nao_tem_bandeira:115`, `test_a_tela_reproduz_bandeira_movida_no_nucleo_sem_erro:243`); `test_painel_do_castelo_na_tela.gd` (16; `:156-165`, `:388`, `:504`); `test_painel_do_castelo.gd` (5; `:282`); `apoio/toque_direto.gd` (3, comentários); `test_toque_no_mapa.gd` (3); `test_tropas_no_fim_das_rotas.gd` (2) |

**Documentos:**

| Arquivo | Linhas | Papel |
|---|---|---|
| `GGD oficial/GDD Tower Defense Tactics v0.10.md` | 9 | Bandeira de encontro: `:67` (escopo do MVP), `:177` (a compra vai para a bandeira), `:183-185` (§5.2), `:385` (painel do castelo "definir a bandeira"), `:555-556` (pendências §19). **Outro sentido, provavelmente fica:** `:199` (o porta-estandarte, membro da tropa com uma bandeira do emblema) e `:271` (bandeiras do castelo por deus, decoração) |
| `docs/MVP_ESCOPO.md` | 2 | `:44` (escopo: "Bandeira de ponto de encontro") e `:82` (decisão D5: começa no portão, não é removível, só é movida) |
| `docs/GUIA_TESTE_MARCO_1.md` | 3 | `:25`, `:40`, `:68`: já dizem "não há bandeira (#233)" |
| `docs/MARCO_1_CONFERENCIA.md` | 5 | `:55`, `:57`, `:60-61` (citam `test_partida_bandeira.gd` e "a regra continua no núcleo"), `:160` |
| `docs/superpowers/specs` e `plans` | 32 arquivos, 302 linhas | Registro histórico (desenhos e planos de histórias passadas). Sugestão: não mexer |
| `ROTEIRO_TESTE_MARCO_1.md`, `STATUS_V0.md`, `ROADMAP.md`, `TUTORIAL.md` | 0 | – |

### B.2 Partidas gravadas

- **Não há versão de formato** de gravação: `Comando` é passo + nome + dados (`jogo/nucleo/partida/comando.gd`), sem cabeçalho. O registro escrito (`registro_na_tela.gd`) traz a versão do build, mas não traz os comandos.
- **Não há gravação versionada no repositório:** nenhum arquivo de replay. As únicas "gravações" são as listas de comandos feitas em memória pelos próprios testes (`Roteiro.repetir_comandos`, `roteiro.gd:21-34`), que regravam a cada execução. O jogo não salva nem carrega comandos (só o texto do registro, em `user://`).
- Se a regra sair do núcleo: `roteiro.gd:53-54` deixa de ter o caso e um `mover_bandeira` antigo cairia em `&"comando_desconhecido"`, que falha o `assert` do replay. Isso não afeta nada salvo, porque nada está salvo. A justificativa da #233 ("partidas gravadas que moviam a bandeira continuam sendo reproduzidas") não tem objeto concreto no repositório.
- Efeito nos replays dos testes: trocar "mover a bandeira e comprar" por "comprar e mandar" (`mover_tropa` no mesmo passo) dá o mesmo movimento quando a tropa é a única esperando no portão (vaga 0 no portão e vaga calculada no destino, igual a hoje). Mudam o **texto do registro** (some a linha "movimentos da bandeira" e sobe "ordens de movimento") e a **lista de comandos**. Por isso `test_partida_inteira_com_defesa.gd:225` (`ordens_de_movimento == 1`) e `test_partida_roteirizada.gd:78` precisam ser redesenhados.

### B.3 Como a tropa comprada escolhe o lugar hoje

1. `Tropas._comprar` (`jogo/nucleo/sistemas/tropas.gd:134-145`) cria a tropa em `Posicao.no_castelo(mapa.portao)` (portão (0, 27)), chama `definir_ponto(tropa, bandeira)` (a bandeira está no portão desde `:37`) e `colocar_no_lugar`.
2. `definir_ponto` (`tropas.gd:184-195`) dá à tropa a **menor vaga livre** entre as tropas cujo ponto de defesa é "o mesmo ponto" (a menos de `distancia_do_mesmo_ponto` = 2,5 u a pé, `:200-203`).
3. A vaga vira deslocamento em `Formacao.deslocamento_da_vaga` (`jogo/nucleo/sistemas/formacao.gd:41-49`): **3 por fileira** (`vagas_por_fileira`, `praia_de_troia.tres:373`). Coluna 0 no meio, 1 a +5,5 u em x no mapa, 2 a −5,5 (`largura_da_vaga` 5,5, `:374`). As fileiras vão **para trás**, isto é, para y maior, rumo ao castelo, a cada 2,5 u (`profundidade_da_vaga`, `:375`). No castelo os eixos são fixos: "trás" = (0, +1) (`formacao.gd:55-62`).
4. Cada tropa de até 10 forma 2 fileiras de 5 com 1 u de espaço (`formacao.gd:26-36`). A âncora é `ponto + deslocamento` (`tropas.gd:207-211`).

```gdscript
# formacao.gd:41-49
func deslocamento_da_vaga(vaga: int) -> Vector2:
	var fileira := vaga / _fase.vagas_por_fileira
	var coluna := vaga % _fase.vagas_por_fileira
	var lado := 0.0
	if coluna == 1:
		lado = -_fase.largura_da_vaga
	elif coluna == 2:
		lado = _fase.largura_da_vaga
	return Vector2(lado, fileira * _fase.profundidade_da_vaga)
```

Resultado com 10 tropas esperando: fileiras de vagas em y = 27; 29,5; 32; 34,5 (vagas 0-2, 3-5, 6-8, 9), cada tropa ocupando mais 1 u para trás.

**Largura disponível na frente do castelo:** os limites vão de x −20 a 20 (`praia_de_troia.tres:355`). A tropa no castelo para a `margem_das_laterais` = 2,75 + 0,25 = 3 u da lateral (`mapa.gd:43-44`, `:60`), então o centro fica entre −17 e 17. Na linha do portão (y = 27), o arco do castelo (raio 20 em volta de (0, 36)) vai de −17,86 a 17,86. Cabem **até 7 colunas** de 5,5 u (0, ±5,5, ±11, ±16,5). Com 5 colunas (até ±11) a folga é confortável. Em profundidade, à frente do portão, há chão do castelo de y 27 até o arco (y ≈ 16 no meio): 5 fileiras de 2,5 u (27; 24,5; 22; 19,5; 17).

**Por que o castelo cobre as de trás:** o castelo é um `Sprite3D` virado para a câmera, de 18 u de largura e cerca de 7,6 u de altura. A base fica em z = portão.y + `RECUO_DA_MURALHA` (9,75), isto é, y = 36,75 (`jogo/telas/partida/vista_do_mapa.gd:35-47`, `:449-456`). A câmera vem do lado de y maior, inclinada a 58° (`vista_do_mapa.gd:7`). As unidades em y 29,5 a 35,5 estão atrás do plano do sprite e, na tela, embaixo dos pixels opacos dele (as torres da arte sobem mais nas laterais). O teste de profundidade as esconde (só o número da tropa tem `no_depth_test`, `desenho_de_tropas.gd:317`). O recuo de 9,75 foi escolhido no #201 para livrar a fileira y = 27 em 1920 a 3000, e só ela.

Teste pendente (`jogo/testes/telas/partida/test_castelo_no_mapa.gd:221-238`): compra 10 tropas de 2 infantarias pela tela, confere com 4, 5, 6, 8 e 10 tropas e conta os pixels opacos do castelo sobre cada unidade. Em 1920 falha a partir de 5 tropas (vaga 4, (6; 29,5): 20 px); em 3000, a partir de 6; da vaga 6 em diante, 680 a 792 px por unidade. Quando não há falhas, vira `assert_eq` sozinho (`:235-237`).

### B.4 "Fila dentro da rota" ou vagas: o que já existe

- **Fila na rota: não existe no núcleo.** A #177 (fila na rota, decisão #171 A) foi fechada como substituída pela #204 (decisão #213 B) e nunca construída. As decisões que valem: #171 (no mesmo ponto, uma atrás da outra, dentro da rota), #178 (alcance medido do ponto da fila), **#179 A ("no portão fica como hoje: lado a lado, 3 por fileira; a fila vale só nas rotas")** e #232 (comentário do John: "alinhadas nesse ponto, em fileiras… sem espaço para distribuir na rota, a tropa vai logo atrás. Nunca pode ficar fora da rota"). A #204 (aberta, próximo pacote) ainda tem o critério "velocidade 50% maior".
- **O que serve hoje:** o sistema de vagas (`definir_ponto` com a menor vaga livre e "quem sai libera a vaga", `tropas.gd:184-195`, `:263-272`); os eixos que seguem a rota (`Formacao.eixos`, `formacao.gd:55-62`: numa rota, "trás" é a direção da rota, então um deslocamento em y local já anda ao longo do caminho, mas em linha reta, sem acompanhar a curva); `Mapa.andar` e `ponto_no_caminho` (`mapa.gd:123`, `:194`), que dão pontos ao longo do caminho por `s`; e `Mapa.posicao_mais_proxima` (`mapa.gd:283`), que já prende o ponto longe das laterais.
- **Em qual rota a fila se formaria no portão:** o código não responde, porque o portão é `Posicao.no_castelo`, sem rota. A candidata natural é a **rota B (centro, índice 1)**: a travessia dela é reta e alinhada ao eixo do portão, de (0, 16) a (0, 27), 11 u, e continua na rota B por `s` decrescente a partir de 50,19. As travessias A e C são diagonais. Detalhe: "logo atrás" (#232) não existe no portão, porque atrás é o castelo; a fila só pode ir **para a frente**, rumo aos inimigos.

### B.5 Duas formas de agrupar na frente do castelo (sem implementar)

**Forma 1: as fileiras do castelo vão para a frente (3 por fileira, #179 mantida).**
- O quê: no castelo, `deslocamento_da_vaga` passa a dar y negativo (para a frente, rumo às rotas). Pode ser um sinal por tipo de posição em `Tropas.ancora` ou um parâmetro da `Formacao`. Nas rotas nada muda.
- Capacidade: 5 fileiras × 3 = 15 tropas dentro do chão do castelo (y 27 até 17). Da 16ª em diante a fileira sairia pelo arco. É preciso um limite ou a fila na rota B; pode ficar para a #204.
- Custo: baixo, cerca de 10 linhas no núcleo. Testes: `test_formacao.gd:59` (`test_deslocamento_das_vagas`), `test_vagas.gd`, `test_partida_vagas.gd:35`, `test_castelo_no_mapa.gd` (o pendente passa a valer; conferir de novo os limites, a tela e o toque de 1920 a 3000) e as âncoras onde várias tropas esperam no portão (`test_partida_na_praia.gd:161-222`: só a vaga 1, lateral, que não muda).
- Defeito do castelo: **some**. Nenhuma fileira fica atrás do portão.
- Efeito de jogo: as tropas que esperam ficam sobre as travessias, de 0 a 10 u à frente do portão. Bloqueiam e lutam mais cedo, e as das fileiras da frente apanham primeiro. "Em bloco ao lado" vale só para 3 por fileira; "fila" vira fileiras à frente, não fila dentro de uma rota.

**Forma 2: uma fileira larga no portão e, cheia, fila na travessia e na rota do centro.**
- O quê: as vagas no ponto do portão ficam numa fileira só em y = 27, abrindo do meio para os lados (0, +5,5, −5,5, +11, −11; até ±16,5 se couber na tela). Com a fileira cheia, a próxima tropa entra numa fila à frente, ao longo da travessia B (x = 0, y 24,5; 22; 19,5; 17) e, passando do arco, na própria rota B, por `s` (âncora pelo caminho, acompanhando a curva). Isso é o embrião do "fila dentro da rota" da #204.
- Custo: médio a alto. Regra nova em `definir_ponto` e `ancora` (vaga lateral ou índice na fila), a âncora pelo caminho para quem está na fila (pela posição na rota: o ponto de defesa de quem está na fila vira na rota ou continua "no castelo"?), o que acontece quando uma tropa da fila sai (a fila anda ou fica o buraco, como nas vagas de hoje?), e o toque e a seleção em colunas a ±11 e ±16,5 (perto das pontas das travessias A e C e dos sinalizadores). Testes novos de núcleo e tela, e regravar as âncoras com várias tropas no portão.
- Defeito do castelo: **some** para a fileira (y = 27 já foi provada livre). Conferir as colunas laterais contra as torres da arte, que sobem mais nas pontas e passam de ±9 u.
- Efeito de jogo: mais fiel a "em bloco ao lado; sem espaço, em fila na rota" (#204 e #252). Contraria a letra da #179 (3 por fileira no portão), que a #252 parece substituir.

(Fora do pedido: dá para esconder o defeito só na tela, aumentando o recuo do castelo ou desenhando as tropas por cima, mas isso não cumpre o critério 3.)

---

## Riscos

1. **Âncoras na fase real são 5, não 1** (`test_partida_inteira_com_defesa.gd:319` e 4 em `test_partida_na_praia.gd`). Os dois trabalhos as regravam, e no #252 o texto do registro muda (some uma linha). Fazer um depois do outro, na mesma pilha, para não regravar em conflito.
2. **#250 quebra dois testes de faixa** (`test_fase_praia.gd:140-151`, travessia de 40 a 55 s → cerca de 30 a 38 s). Exige uma faixa nova registrada; não é só trocar números.
3. **Ouro 750 muda o sentido de `test_partida_na_praia.gd:235`** (a 2ª evolução passa a caber) e o começo do roteiro de ponta a ponta (`Roteiro.torre_a_comprar` compra mais no passo 0). O teste "torre construída no meio da partida" pode deixar de valer se o ouro do começo pagar tudo o que o roteiro compra.
4. **Velocidade +40% x #204 (+50% das tropas)**: se a #204 for feita depois sem ajuste, as tropas ficam 1,4 × 1,5 = 2,1× a velocidade de hoje.
5. **"Os testes deixam de falar em bandeira" x testes-guarda**: `test_castelo_no_mapa.gd:78-115` procura a palavra "bandeira" na tela para provar que ela não aparece. Tirar a palavra dos testes tira a guarda. Sugestão: manter um guarda genérico (nenhum nó ou texto com "bandeira") e aceitar a palavra nele.
6. **A linha "movimentos da bandeira" do registro é visível ao jogador** (painel do registro e arquivo). O critério 1 ("nem regra") e o 4 pedem que ela saia. Muda o texto do registro, que é âncora em vários testes (`test_registro.gd:37`, `:92`, `:297`, `:384`).
7. **Cerca de 50 chamadas de `mover_bandeira` como atalho de teste**, em 22 arquivos. É uma migração mecânica, mas grande. Um ajudante de teste ("comprar e mandar") reduz o risco.
8. **Visual com +40%:** o pé patina (animação a 10 quadros/s fixos), e as tropas sem interpolação ficam um pouco mais serrilhadas. Só aparece no teste do John.
9. A #233 continua aberta e o desenho dela diz "o núcleo não muda". A #252 a contradiz de propósito: registrar isso no desenho novo.

## Dúvidas para o dono das regras (John)

1. **"O dobro do que dá hoje" é sobre o pacote que você testa (pr-249)?** Então: abate 16/8, 18/10, 20/10 e início 1050 de comida e 750 de ouro. Ou é sobre a versão antiga (main: 1000/1000 com renda de 1/s, abate 15/8…)? A data da issue indica o pacote.
2. **Os +40% das tropas substituem os +50% da #204** ou somam? (A #204 ainda tem "velocidade das tropas 50% maior".)
3. **Na frente do castelo, quantas tropas lado a lado** (3 por fileira, como na #179, ou quantas couberem, até 5 a 7) e, **sem espaço, a fila vai para a frente** (rumo aos inimigos, porque atrás é o castelo) **em qual rota**: a do centro, a mais próxima do toque ou outra?
4. **A bandeira sai só do Marco 1 ou do MVP?** A D5 e a linha `:44` do `docs/MVP_ESCOPO.md` precisam do seu "ok" registrado. **O GDD v0.10 do repositório pode ser editado** para tirar o §5.2 (`:67`, `:177`, `:183-185`, `:385`, `:555-556`), ou isso espera o GDD novo? O porta-estandarte (§5.4, `:199`) e as bandeiras do castelo por deus (`:271`) ficam?

## Sugestão de fatiamento em tarefas (cada uma com teste próprio)

**#250 (P0, fazer primeiro):**
1. **Velocidade +40% pela `velocidade_base` (1,2 → 1,68).** Testes: `test_numeros_da_fase` (1,68); a faixa de travessia refeita (`test_fase_praia.gd:140-151`, nova faixa a registrar); um teste novo "a infantaria da praia anda 1,68 u/s e a cavalaria inimiga 2,52" lido da fase real.
2. **Abate ×2 nas 9 fichas.** Testes: `test_catalogo.gd:189-196` (renomear), `test_economia_na_praia.gd:51-57` (624/312, [62,31], [31,16]), `test_tela_partida.gd:232-238` (+62/+31).
3. **Início ×1,5 (1050/750).** Testes: `test_fase_praia.gd:163-170`, `test_economia_na_praia.gd:15-21`, `test_tela_partida.gd:209-218`; redesenhar `test_partida_na_praia.gd:230-272` (agora a 2ª evolução cabe).
4. **Regravar as 5 âncoras da fase real** com "Mudou no #250: causa, antes, depois" e rodar os ensaios de ponta a ponta (núcleo e tela). Atualizar `GUIA_TESTE_MARCO_1.md:52, 199`, `MARCO_1_CONFERENCIA.md:27, 49` e `STATUS_V0.md:138`.

**#252 (depois do #250, na mesma pilha):**
1. **Ajudante de teste "comprar e mandar" e migração** dos cerca de 50 `mover_bandeira` usados como atalho (22 arquivos), ainda com a regra viva. Prova: a suíte passa igual e as âncoras dão os mesmos números de combate (só o registro e os comandos mudam).
2. **Tirar a regra do núcleo:** `Tropas.bandeira` e `mover_bandeira`, `Partida.bandeira` e `mover_bandeira`, o comando, o caso no `roteiro.gd`, o contador e a linha do registro, `bandeira_do_nucleo.gd` e `test_partida_bandeira.gd`. A compra define o ponto no portão. Testes: `test_tropas.gd` ("comprar cria no portão e fica"), `test_registro.gd` sem a linha, um guarda "a partida não tem comando nem estado de bandeira"; regravar as âncoras (texto do registro).
3. **Agrupamento na frente do castelo** (forma 1 ou 2, conforme a resposta à dúvida 3). Testes: `test_formacao`/`test_vagas` da regra nova, `test_castelo_no_mapa.gd:226-238` deixa de ser pendente, os limites, a tela e o toque de 1920 a 3000 com até 10 (ou 15) tropas e "nenhuma unidade fora do chão ou da rota".
4. **Textos:** GDD e `MVP_ESCOPO.md` (depois do "ok" da dúvida 4), `MARCO_1_CONFERENCIA.md:55-61`, guias. Teste: busca de "bandeira" nos textos da tela e do registro.
5. **Teste do John no celular** (critério 5), no link do topo da pilha.
