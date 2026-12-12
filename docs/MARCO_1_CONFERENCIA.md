# Marco 1 · conferência do escopo

| Campo | Valor |
|---|---|
| Issue | #118 (R1, última história do Marco 1, épico #57), #163 (T9, tocar na torre com tropas ao lado), #166 (T13, botão Confirmar claro e tropa no portão) #168 (T10, acabamentos de tela), #169 (T11, desempenho medido no registro) e #180 (T15, botões de ação fora das rotas) |
| Data | 2026-12-06 |
| Onde | Branch `marco-1/t11-desempenho-no-registro`, no topo da pilha de PRs do marco (a T11 é a mais recente) |
| Suíte | 1549 testes, todos passando, código 0, nenhum `SCRIPT ERROR` |
| Quem conferiu | O agente da R1 (e os da T9, da T13, da T10, da T11 e da T15, no que mudou), abrindo cada arquivo de teste citado e rodando a suíte inteira |

**Papel deste arquivo:** liga cada item do Marco 1 (`docs/MVP_ESCOPO.md`, seção 3) à história e ao PR que o entregou, aos testes que o provam e às decisões que valem. As regras continuam no GDD e nas decisões; o escopo, no `MVP_ESCOPO.md`. Como testar está no `docs/GUIA_TESTE_MARCO_1.md`.

Os caminhos de teste são relativos a `jogo/testes/`. Todo arquivo citado existe e passa na suíte desta branch.

**Pedidos de decisão:** nenhum aberto. Os 39 pedidos com a etiqueta `decisao` estão fechados como `decidido` (conferido no GitHub em 2026-12-06).

---

## 1. Os 11 itens do Marco 1

### 1.1 Fase "praia de Troia": 3 rotas, 10 ondas, cerca de 15 min

- **Entregue em:** N3 (#72, PR #75) mapa; N5 (#76, PR #82) e N5b (#85, PR #90) ondas; N11 (#122, PR #133) janela de antecipação; N12 (#130, PR #136) vida no portão; T1 (#77, PR #87) tela.
- **Testes:** `dados/test_fase_praia.gd` (3 rotas de 50 a 65 u, 4 pontos de torre junto à borda da rota, travessia ao portão); `dados/test_ondas_da_praia.gd` (10 ondas, 75 s de espera, quantidade crescendo, 537 inimigos, de 30 a 69 por onda, blocos de 5, conta de tempo de 11 a 14 min); `nucleo/mapa/test_mapa.gd`; `nucleo/sistemas/test_ondas.gd`; `nucleo/sistemas/test_blocos_da_onda.gd` (a regra dos blocos); `dados/test_partida_inteira_com_defesa.gd` e `telas/partida/test_fase_inteira_na_tela.gd` (a fase inteira, R1).
- **Decisões que valem:** D4 (#28), #74 (medidas do mapa), #80 (lista das ondas), #67 (espera e antecipação), #83 (vida no portão), #84 (vitória), #147 (a fase tem 12 a 13 minutos, não 15).
- **Fato medido:** a partida roteirizada da R1 (três ondas antecipadas) durou 13 953 passos, 11 min 38 s de jogo.
- **Mudou no #207 (ondas em blocos misturados; decisão #240, opção C):** cada grupo das ondas tem o triplo de inimigos (179 → 537 na fase; 30, 39, 48, 51, 54, 57, 60, 63, 66 e 69 por onda). Antes entravam um a um, a cada 1,5 s, e toda onda terminava de entrar até 19 s. Hoje, em cada rota, os inimigos de todos os grupos dela entram numa fila misturada, em que cada grupo aparece espalhado por igual, e a fila é cortada em blocos de até 5 de tamanhos parecidos: cada bloco leva os tipos da rota na proporção dela (rota com um tipo só tem blocos de um tipo só). Os inimigos de um bloco entram no mesmo passo; o primeiro bloco da rota sai no começo da onda e os seguintes a cada 75 s ÷ blocos da rota, também na onda antecipada. O bloco anda na velocidade do inimigo mais lento dele, e cada inimigo guarda essa velocidade a vida toda no caminho (fora de onda, a da própria ficha; fora do caminho, atacando, a da ficha); a cavalaria só anda mais rápido num bloco só de cavalaria. A regra fica em `nucleo/sistemas/blocos_da_onda.gd`; a fase tem `tamanho_do_bloco = 5`, e os grupos não têm atraso nem espaçamento. Sem defesa, o último bloco da onda 10 entra 60 s depois do começo dela, e a fase acaba em cerca de 12,9 min (desde o #250, com todos 40% mais rápidos, cerca de 12,8 min). Testes: `nucleo/sistemas/test_blocos_da_onda.gd` (a fila misturada, as partes de cada bloco e a velocidade do mais lento), `nucleo/sistemas/test_ondas.gd`, `nucleo/sistemas/test_inimigos.gd` e `nucleo/partida/test_partida_com_ondas.gd` (o bloco misturado entra no mesmo passo, com identidades seguidas, e anda junto), `dados/test_ondas_da_praia.gd` (a onda 3 misturada e as ondas 6 e 8 na velocidade do mais lento), `telas/partida/test_desenho_de_inimigos.gd` (o desenho adianta pela velocidade de marcha).

### 1.2 Inimigos fracos com 3 níveis, espelhando infantaria, arqueiro e cavalaria; cada um tira 1 vida

- **Entregue em:** N1 (#62, PR #70) fichas e dano; N4 (#73, PR #78) inimigos nas rotas.
- **Testes:** `dados/test_catalogo.gd` (nove inimigos fracos, três linhas em três níveis; todo inimigo fraco tira uma vida; pontos de onda seguem o nível); `dados/test_metas_de_status.gd` (metas M1 a M8 de tempo para matar); `nucleo/sistemas/test_castelo.gd`.
- **Decisões que valem:** D3 (#27, 1/2/3 pontos), D9 (#33: só o caso base, M1, infantaria mata o inimigo fraco nível 1 em 5 a 7 s; as metas M2 a M8 são proposta e esperam a homologação do PR #55), #81 (recompensa por abate).
- **Observação:** os números de vida, ataque e defesa são os da tabela de status v0 (PR #55, ainda aberto para homologação). A ficha `fraco_arqueiro_3` existe no catálogo, mas nenhuma onda da lista do #80 a usa.
- **Mudou no #209 (pedido do John):** vida e ataque de todos os inimigos +25% e das tropas do jogador −10% (infantaria e arqueiro) e −20% (cavalaria), sem arredondar e sem mexer na defesa: infantaria 180 e 18, arqueiro 81 e 12,6, cavalaria 256 e 20,8; inimigos de nível 1, 2 e 3 com vida 125, 212,5 e 287,5 (infantaria), 87,5, 137,5 e 225 (arqueiro), 150, 250 e 337,5 (cavalaria). Os números ficam em `docs/STATUS_V0.md`. Seis metas de tempo para matar saíram da faixa (M1, M2, M3, M6, M7 e M8) e, como a M4, ficam suspensas até o John refazê-las depois do teste: o teste de cada uma prende o valor de hoje e fica pendente. A M4 passou de 8 s para 10 s (o caso base ganhou vida). Provas novas: `dados/test_catalogo.gd` (vida e ataque de cada ficha, defesa de todas igual), `telas/partida/test_painel_do_castelo.gd` (as cartas com as fichas reais: "Vida 180 · Atq 18 · Def 20", "Vida 81 · Atq 13 · Def 0", "Vida 256 · Atq 21 · Def 25"), `telas/partida/test_barras_de_vida.gd` (vida com decimal) e `nucleo/combate/test_dano.gd` (ataque com decimal).

### 1.3 Castelo com 20 vidas, estrelas por vidas restantes

- **Entregue em:** N4 (#73, PR #78); N12 (#130, PR #136); T6 (#113, PR #154) tela de resultado.
- **Testes:** `nucleo/sistemas/test_castelo.gd` (estrelas nos limites, vidas nunca negativas, a vida sai no portão); `dados/test_fase_praia.gd` (vidas e estrelas do GDD); `nucleo/partida/test_partida.gd` (vitória, derrota, desistir); `telas/partida/test_tela_de_resultado.gd`.
- **Decisões que valem:** #83 (vida tirada no portão), #84 (vitória com o último inimigo chegando, se sobram vidas).
- **Diferente do GDD:** vidas como número (`Vidas 20`), não como corações, e o castelo não se deteriora na tela (GDD §3.4). Ver seção 4.

### 1.4 Economia: Comida e Ouro (renda por tempo, abate, retorno de 15%)

- **Entregue em:** N6 (#79, PR #93); N11 (#122, PR #133) prêmio da antecipação na janela.
- **Testes:** `nucleo/sistemas/test_economia.gd` (renda a cada 20 passos desde a primeira onda, arredondamento do retorno); `nucleo/partida/test_partida_economia.gd` (abate paga, antecipar paga a renda pulada e o extra); `nucleo/combate/test_golpes.gd` (`test_retorno_e_registro_das_unidades_perdidas`); `dados/test_fase_praia.gd` (`test_economia_da_praia`); `dados/test_partida_inteira_com_defesa.gd` (a conta da Comida e do Ouro fecha no fim da fase e o saldo nunca fica negativo).
- **Decisões que valem:** #81 (recompensa e arredondamentos), #67 (renda do tempo pulado e extra de até 10%).
- **Mudou no #208 (pedido do John):** a praia começa com 700 de Comida e 500 de Ouro (antes 1000 e 1000), a renda por segundo é 0 nos dados (antes 1 de cada; o mecanismo continua no núcleo) e o abate rende a metade, arredondada para cima: 8 e 4 (nível 1), 9 e 5 (nível 2), 10 e 5 (nível 3), antes 15 e 8, 18 e 9, 20 e 10. Sem renda, antecipar paga só o extra. Testes: `dados/test_fase_praia.gd` (`test_economia_da_praia`), `dados/test_catalogo.gd` (`test_o_abate_rende_a_metade_arredondada_para_cima`), `dados/test_economia_na_praia.gd` (sem abate o saldo não muda; antecipar paga só o extra) e `telas/partida/test_tela_partida.gd` (a barra começa com 700 e 500 e não muda sozinha; o botão de antecipar mostra o que a partida paga).
- **Mudou no #250 (pedido do John):** a praia começa com 1050 de Comida e 750 de Ouro (antes 700 e 500; a renda por segundo continua 0) e o abate rende o dobro: 16 e 8 (nível 1), 18 e 10 (nível 2), 20 e 10 (nível 3), antes 8 e 4, 9 e 5, 10 e 5. O prêmio de antecipar dobra junto (onda 2 no primeiro passo da janela: +62 e +31, antes +31 e +16). Todos andam 40% mais rápido: a `velocidade_base` da praia passou de 1,2 para 1,68 (as fichas não mudam; 1,0 continua sendo a infantaria), e a infantaria atravessa a rota em 28 a 40 s (antes a faixa era 40 a 55 s). Testes: `dados/test_fase_praia.gd` (`test_numeros_da_fase`, `test_velocidades_em_campo_na_praia`, os tempos de travessia e `test_economia_da_praia`), `dados/test_catalogo.gd` (`test_o_abate_rende_o_dobro_do_que_rendia_no_208`), `dados/test_economia_na_praia.gd` e `telas/partida/test_tela_partida.gd` (a barra com 1050 e 750; "Antecipar (+62 Comida, +31 Ouro)").

### 1.5 Tropas: montagem de 2 a 10 unidades em 10 lugares, compra pelo Comprar tropa, Repetir última tropa

- **Entregue em:** N7a (#91, PR #98); T3b (#102, PR #119) painel do castelo; N13 (#131, PR #137) presets vazios; N14 (#138, PR #140) presets guardados no aparelho; T8 (#152, PR #159) cartas mais claras; T13 (#166) botão de compra claro e aviso da tropa no portão; #203 abas Tropas e Evoluções, 10 lugares e botão Comprar tropa.
- **Testes:** `nucleo/sistemas/test_composicao.gd` (com uma unidade não confirma, com dez não aceita mais, 10 vagas e remover por posição); `nucleo/partida/test_partida_tropas.gd` (comprar, Repetir, presets, recusas); `telas/partida/test_painel_do_castelo.gd` e `test_painel_do_castelo_na_tela.gd`.
- **Decisões que valem:** #92 (a partida começa sem preset), #135 (o preset salvo fica no aparelho); #166 (pedido do John depois de testar: o botão de compra mostra o preço e, embaixo, o destino ou o motivo de estar apagado; com a bandeira no portão a tropa espera ali, o painel avisa, e o jogador toca nela e a manda para uma rota; com a bandeira numa rota ela vai sozinha para lá. A #233 deixa sem uso na tela, no Marco 1, a parte da bandeira numa rota, e a #252 tirou a regra do núcleo); #233 (pedido do John: o Marco 1 fica sem bandeira; o destino é sempre **A tropa espera no portão** e o aviso depois da compra, **Tropa no portão: feche e toque nela**); #203 (pedido do John: o castelo abre nas abas Tropas e Evoluções, com Tropas selecionada; a montagem aparece em 10 lugares, 2 linhas de 5, e tocar num lugar ocupado tira a unidade; só o botão **Comprar tropa · N de Comida** compra, com o destino ou o motivo embaixo (**Escolha 2 unidades**, **Escolha mais 1 unidade**, **Falta Comida**); Repetir só carrega a montagem; a tropa sai na ordem dos lugares, sem os vazios; a aba Evoluções só avisa "em breve"); #221 (decisão do John: os presets saem do Marco 1; o painel não tem mais presets nem "Salvar preset", e a partida não lê nem grava presets no aparelho. O núcleo continua com eles, para voltarem depois e para partidas gravadas com compra por preset se reproduzirem).

### 1.6 Tropa nova esperando na frente do castelo, movimento coletivo em bloco único (sem bandeira no Marco 1, #233 e #252)

- **Entregue em:** N7b (#94, PR #99); N7c (#95, PR #100) fileiras; T3a (#101, PR #108) tropas na tela; T4 (#109, PR #120) selecionar e mover; N16 (#157, PR #160) ordem inviolável.
- **Testes:** `telas/partida/test_castelo_no_mapa.gd` (a tropa comprada fica parada no portão até a ordem; até quinze compras, na frente do portão, nos limites, selecionáveis e sem o castelo cobrindo ninguém; a tela sem desenho nem texto da bandeira); `dados/test_espera_no_portao_da_praia.gd` (as tropas que esperam, em fileiras de três para a frente); `nucleo/partida/test_partida_sem_bandeira.gd` (sem estado, comando nem linha de bandeira no registro); `nucleo/partida/test_partida_movimento.gd` (a tropa anda na velocidade da mais lenta); `nucleo/sistemas/test_vagas.gd` e `test_formacao.gd`; `nucleo/combate/test_tropa_em_marcha.gd`; `telas/partida/test_selecao_de_tropa.gd`; `telas/partida/test_toque_no_mapa.gd`.
- **Decisões que valem:** #233 (pedido do John: sem bandeira no Marco 1; a tropa nasce no portão e espera a ordem do jogador. A #252 tirou a regra do núcleo: não há mais estado, comando nem a linha de movimentos da bandeira no registro da partida; a D5, #29, do escopo e o GDD seguem como estão, a rever no pedido #260), #142 (a ordem é inviolável), #143 (chegando, luta com quem estiver no raio), #145 (andando, não para por inimigo nenhum), #156 (andando, não ataca nem é atacada; a torre continua atirando), #149 (a seleção mostra um círculo só, o maior raio).

### 1.7 Combate completo do §11 (raios, bloqueio, arqueiros, retirada, fórmula de dano)

- **Entregue em:** N8 (#96, PR #104); N8b (#106, PR #110); N9a (#111, PR #139) bloqueio completo; N9b (#114, PR #141) arqueiros; N9c (#116, PR #144) retirada; N15 (#151, PR #155) arrumação; N16 (#157, PR #160); N17 (#158, PR #161) arqueiro alcançado.
- **Testes:** tudo em `nucleo/combate/`: `test_dano.gd` e `test_dano_do_passo.gd` (fórmula, dano mínimo 1), `test_bloqueio.gd`, `test_ajuda.gd`, `test_heranca_e_troca.gd`, `test_excedente_ataca.gd`, `test_bloqueio_no_portao.gd`, `test_arqueiros_do_jogador.gd`, `test_arqueiro_inimigo.gd`, `test_arqueiro_atacado.gd`, `test_ordem_durante_o_combate.gd`, `test_tropa_em_marcha.gd`, `test_golpes.gd`, `test_mortes.gd`, `test_projeteis.gd`, `test_registro_do_bloqueio.gd`; e `dados/test_partida_na_praia.gd`.
- **Decisões que valem:** #64 (o inimigo sem bloqueador para e ataca quem está no raio), #65 (arqueiros e torre atiram entre rotas, em linha reta), #66 e #129 (quem recua não é atacado por quem soltou), #105 (regras de bloqueio), #128 (o arqueiro inimigo mede em linha reta), #142, #143, #145 e #156 (tropa em marcha), #146 (o arqueiro alcançado segura o inimigo que encostou nele).

### 1.8 Torre: 1 tipo, 2 flechas, pontos fixos, trava de alvo, 1ª e 2ª evolução

- **Entregue em:** N10 (#103, PR #121); T5 (#112, PR #123) torres na tela.
- **Testes:** `nucleo/partida/test_partida_torres.gd` (construir, evoluir duas vezes, recusas); `nucleo/sistemas/test_disparo_da_torre.gd` (2 flechas; 3 na 2ª evolução); `nucleo/sistemas/test_trava_da_torre.gd`; `dados/test_catalogo.gd` (a torre do GDD, nenhuma evolução exige era no Marco 1); `telas/partida/test_torres_na_tela.gd` e `test_card_da_torre.gd`.
- **Decisões que valem:** D2 (#26), #58 (a 2ª evolução dá a terceira flecha), #68 (a 2ª evolução sem era no Marco 1), #148 (a torre fica como está: mesmo intervalo do arqueiro), #202 (pedido do John: raio e ataque pela metade e os pontos junto à borda da rota).
- **Mudou no #202:** a torre base tem 7,5 de ataque por flecha e raio 4,5 (antes 15 e 9); as evoluções, 9,5 e 5,25 (antes 19 e 10,5). Os quatro pontos ficam com o centro a 3,5 u do eixo da rota (1 u fora da faixa): o 0 na rota A, o 1 e o 3 na C, o 2 na B; o 3 deslizou 0,1 u ao longo da rota C para ficar a 21,5 u do centro do castelo. Cada torre alcança uma rota só (a regra #65, de atirar entre rotas, continua; é a distância que não deixa): cerca de 5,7 u da rota na base e 7,8 u evoluída; a exceção é a torre evoluída do terceiro ponto (rota B), que também alcança cerca de 2,5 u da rota A. O mapa passou a acusar o ponto de torre fora dos limites, na área do castelo (com 1,5 u de folga), a menos de 3,5 u do caminho de uma rota ou a menos de 3 u de outro ponto (`nucleo/mapa/test_mapa.gd`). A meta M4 (torre base mata o caso base em 3 a 4 s) ficou suspensa: dá 8 s, e o John decidiu refazer as metas depois do teste. Provas novas: `dados/test_fase_praia.gd` (cada ponto junto à borda da rota alvo; a torre base alcança a rota alvo e só ela), `dados/test_catalogo.gd` e `dados/test_textos_da_torre.gd` (números e textos com vírgula) e `telas/partida/test_torres_na_tela.gd` (pontos tocáveis, fora dos sinalizadores e do castelo, de 1920 a 3000).
- **Mudou em 12/12/2026 (pedido do John, #264):** raio e ataque da torre 50% maiores: base 11,25 de ataque por flecha e raio 6,75; evoluções 14,25 e 7,875. A torre pode alcançar 2 rotas (`dados/test_fase_praia.gd`, `test_a_torre_base_alcanca_a_rota_alvo`). Os trechos de rota e a medida da meta M4 da linha acima são de antes desse aumento.

### 1.9 Sinalizador e antecipação de onda

- **Entregue em:** N5 (#76, PR #82); T2 (#89, PR #97) HUD e sinalizador; N11 (#122, PR #133).
- **Testes:** `nucleo/sistemas/test_ondas.gd` (antecipar fora da janela é recusado, o extra cai dentro da janela); `nucleo/partida/test_partida_com_ondas.gd`; `telas/partida/test_sinalizador.gd` (um toque abre o painel e traceja a rota do sinalizador; todo jeito de fechar o painel tira o tracejado; toque duplo antecipa uma vez só; as rotas ficam na cor normal); `telas/partida/test_desenho_da_rota_da_onda.gd` (o tracejado do começo da rota ao portão, no eixo dela); `telas/partida/test_toque_duplo.gd`.
- **Decisões que valem:** #67 (sinalizador só nos últimos 15 s, sem cadeia), D6 (#30, comandos valem com ou sem onda), #206 (a rota da próxima onda não muda de cor; o toque no sinalizador mostra a rota dele tracejada enquanto o painel da onda está aberto).

### 1.10 Pausa de menu, pausa tática, aceleração 2x

- **Entregue em:** N2 (#63, PR #71) relógio; T6 (#113, PR #154) pausas, 2x, desistir e resultado.
- **Testes:** `nucleo/partida/test_relogio.gd`; `telas/partida/test_pausas_na_tela.gd`; `telas/partida/test_menu_de_pausa.gd`.
- **Decisões que valem:** D6 (#30, na pausa só se olha), #69 (o painel do castelo fecha na pausa tática).
- **Não conferido num celular:** a pausa quando a aba do navegador sai da frente usa o evento da página (`visibilitychange`); foi conferida por simulação no Chrome do PC, não num celular.

### 1.11 Registro automático da partida para o teste

- **Entregue em:** cresceu a cada história desde a N4 (#73, PR #78); T7 (#117, PR #162) registro na tela; R1 (#118) composição de cada compra.
- **Testes:** `nucleo/sistemas/test_registro.gd`; `nucleo/combate/test_registro_do_bloqueio.gd`; `telas/partida/test_registro_na_tela.gd` (as linhas da tela, o painel selecionável, o arquivo em `user://`); `dados/test_partida_inteira_com_defesa.gd` (coerência do registro); `telas/partida/test_fase_inteira_na_tela.gd` (o registro mostrado no fim).
- **Campo a campo:** seção 3.

---

## 2. Pronto para teste (`MVP_ESCOPO.md`, seção 6)

| Ponto | Situação | Prova |
|---|---|---|
| Joga-se a fase inteira no celular, pelo link de teste, sem travar | Conferido no PC e na web do PC; **não conferido num celular** | No PC: `telas/partida/test_fase_inteira_na_tela.gd` joga a fase inteira pelos botões e toques até o resultado. Na web: a fase inteira jogada só com toques no Chrome do PC, em tela de celular (540 × 960), até o resultado e o registro: vitória com 11 vidas, console sem erros, 64 quadros por segundo na onda 10 (relatório da R1). O celular de verdade é o teste do Arthur e do John |
| Todas as regras do marco têm teste automático passando | Conferido | Seção 1 e a suíte: 1549 testes, código 0 |
| O registro grava o que o roteiro de teste pede | Conferido, com um conserto na R1 | Seção 3. Faltava a composição de cada compra; entrou na R1 |
| Itens do marco fechados no GitHub com link para o commit ou PR | **Ainda não** | As 33 histórias anteriores do marco e o bug #60 estão abertos, em `testes-automaticos`, com os PRs da pilha abertos. A #163 (torre coberta, achada na R1 e consertada na T9) também está aberta. Fecham com o merge, depois da homologação |

---

## 3. O registro contra o roteiro de teste

O roteiro é o do PR #56 (`docs/ROTEIRO_TESTE_MARCO_1.md`, seção 8). O registro do fim da partida tem as linhas do jogo e, depois de uma linha em branco, as da tela.

| O roteiro pede | Linhas do registro |
|---|---|
| Versão do build, data e duração | `versão`, `data` (da tela); `duração em passos` (20 passos = 1 s; a tela de resultado mostra em minutos e segundos) |
| Resultado e vidas no fim | `resultado`, `vidas no fim`, `estrelas` |
| Vidas perdidas por onda e por rota | `vidas perdidas por onda`, `vidas perdidas por rota` (também `chegadas por rota`) |
| Compras: por Repetir, por preset, por montagem; composição de cada uma | `compras por repetir`, `compras por preset`, `compras por montagem`, `composição de cada compra` (por exemplo `3I, 2A, 2I+2A`, com I, A e C para infantaria, arqueiro e cavalaria), `unidades compradas por linha` |
| Inimigos que passaram por uma tropa sem ser bloqueados, por onda | `passaram sem bloqueio por onda` (e `atacaram sem bloqueio por onda`) |
| Unidades mortas, por tipo de inimigo que matou | `unidades perdidas por linha do inimigo` (e `unidades perdidas por linha`) |
| Dano e abates por fonte (torre, infantaria, arqueiro, cavalaria) | `dano por fonte`, `abates por fonte`, na ordem infantaria, arqueiro, cavalaria, torre |
| Comida e Ouro por tempo, por abate e por retorno | `comida por tempo`, `ouro por tempo`, `comida por abate`, `ouro por abate`, `comida por retorno` (e o que veio da antecipação) |
| Antecipações, e quantas por toque duplo | `antecipações`, `antecipações por toque duplo` |
| Vezes e tempo em pausa tática; tempo em 2x | `pausas táticas`, `tempo em pausa tática em segundos`, `tempo em 2x em segundos` (da tela; também as pausas de menu) |
| Desempenho: quadros por segundo em 1x e em 2x, pior quadro e quadros lentos | `quadros por segundo em 1x`, `quadros por segundo em 2x` (cada um com o pior quadro em ms e os lentos de quantos), `travadas de mais de 1 segundo` (da tela, T11 #169) |

Nas listas por onda, a primeira posição é "fora de onda" e as seguintes são as ondas 1, 2, 3...; a lista fica vazia enquanto nada foi contado.

---

## 4. Fora do que foi pedido ou diferente do GDD

O GDD que está no repositório é a v0.10 sem as decisões de dezembro. O GDD com todas as decisões está nos PRs #126, #127 e #134, empilhados nessa ordem, que ainda esperam homologação: o #134 traz, em commits próprios, também #128, #129, #135, #142, #143, #145, #146, #147, #148, #149 e #156. O jogo já segue as decisões.

| O quê | GDD v0.10 | No jogo | Por quê |
|---|---|---|---|
| Vidas | Corações; castelo se deteriora (§3.4) | Número na barra do topo (`Vidas 20`), que fica vermelho quando cai uma; sem deterioração | Símbolos como ♥ viravam quadradinho na web (T1); arte fica para depois |
| Vitória | Quando morre o último inimigo (§3.4) | Também quando o último chega ao portão com vidas sobrando | Decisão #84 |
| Onde a vida sai | Ao chegar ao castelo | No portão, depois de cruzar a área do castelo | Decisão #83 |
| Forma da área do castelo | Não fala em forma; as tropas podem ficar no raio do castelo | Meia-lua de uma lateral do mapa à outra (raio 20 em volta de (0, 36), cortado pelos limites), e o castelo desenhado com 18 u em vez de 14 (+29 %) | Pedido do John (#201) |
| Duração da fase | Cerca de 15 min (§2.2) | Cerca de 13 min sem antecipar (12 a 13 antes do #207) | Decisão #147; blocos em intervalos iguais (#207) e misturados (#240) |
| Torre contra arqueiro | A torre ataca mais rápido (§9) | Mesmo intervalo; a vantagem são as flechas por disparo | Decisão #148 |
| 2ª evolução da torre | Exige a 2ª era; efeito pendente (§9) | Sem era no Marco 1; terceira flecha | Decisões #68 e #58 |
| Ordem de mover | Tropa pode lutar no caminho (§5.3, §11.5) | Vai até o destino sem lutar; chegando, luta | Decisões #142, #143, #145, #156 |
| Arte e som | Personagens, cenário, som | Personagens e castelo com arte provisória (#197); mapa pintado (#255, seção 6); torres construídas em formas simples; sem som | Fora do Marco 1 (`MVP_ESCOPO.md`, seção 5) |
| Ficha sem uso | — | `fraco_arqueiro_3` existe e nenhuma onda usa | Lista das ondas do #80 |

---

## 5. Pendências conhecidas, conferidas no código

| Pendência | Situação |
|---|---|
| Segunda tropa no mesmo canto da meia-lua | **Nova, no #201; fica para a história "Movimento das tropas" (#204).** No castelo, a tropa mandada para perto da lateral para a 3 u dela (meia largura da vaga, 2,75 u, mais 0,25 u de folga) e fica inteira no mapa e na tela. Mas as vagas no castelo têm eixos fixos: a segunda tropa que vai para o mesmo ponto ocupa a vaga 5,5 u para o lado. No canto direito ela para em x = 22,5, com as unidades de 20,5 a 24,5: fora do mapa e fora da tela, e não dá mais para tocá-la para dar outra ordem. Basta mandar duas tropas para o mesmo canto. No canto esquerdo é a terceira, em x = −22,5. Provas do que vale hoje: `nucleo/mapa/test_mapa.gd`, `dados/test_fase_praia.gd`, `telas/partida/test_tropas_no_fim_das_rotas.gd` |
| Uma torre pode ficar sem como ser tocada | **Consertada na T9 (#163).** Achada na R1: tropas em fileira ao lado de uma torre cobriam o toque nela, e na partida jogada pela tela a torre entre as rotas A e B ficou sem lugar livre para o dedo. Agora, quando o dedo cai ao mesmo tempo numa tropa e numa torre, vale o que tem o centro mais perto do dedo (empate, a tropa). Provas: `telas/partida/test_toque_disputado.gd` (toque no centro da torre abre o card, no centro da tropa seleciona, em cada uma das quatro alturas de tela) e `telas/partida/test_fase_inteira_na_tela.gd` (a cada 200 passos da partida inteira, toda torre construída tem onde o dedo a toque; as torres são evoluídas pelo toque com as tropas no lugar) |
| Custo do núcleo com muitas tropas | **Nova, medida na R1.** Na partida roteirizada (21 tropas, 75 unidades), cada passo custa 0,47 ms em média e 1,3 ms no pior caso no PC; a decisão de bloqueios é 52% desse tempo e o passo das unidades, 24%. Na web do PC sobra folga (64 quadros por segundo na onda 10), mas num celular fraco, em 2x (até 16 passos por quadro), pode pesar. **Não medido num celular** (veja a linha seguinte: agora o registro mede) |
| Muitos inimigos com os blocos e o triplo (#207) | **Medido no PC (núcleo e desenho, sem render).** Ondas 9 e 10 da praia, a 10 antecipada assim que a janela abre, sem tropas: pico de 61 inimigos em campo e 0,97 ms por passo nos 1500 passos medidos (`test_desempenho_com_as_ondas_9_e_10_da_praia`, em `telas/partida/test_tela_partida.gd`; limite 6000 ms). Com defesa os inimigos ficam mais tempo em campo. Na web, no PC (Chrome sem janela, 540×960, modo de carga `?carga=N`, sem combate, 25 s cada): 57 quadros por segundo com 23 inimigos (a maior onda de antes), 51 com 70 (a maior onda de agora tem 69) e 43 com 135 (duas ondas grandes sobrepostas). Num celular: **não medido** |
| Desempenho num celular de verdade | **O registro passa a medir (T11, #169); falta o número de um celular de verdade.** O jogo soma o `delta` de cada quadro da partida, sem pausa e só depois que a primeira onda começou, separado em 1x e 2x, e o registro traz as três linhas `quadros por segundo em 1x`, `... em 2x` e `travadas de mais de 1 segundo` (média, pior quadro em ms, quadros lentos acima de 33,4 ms; o quadro acima de 1 s é uma travada e fica fora da média e do pior quadro). Provas: `telas/partida/test_registro_na_tela.gd` (medidas, limites, antes da primeira onda, travadas, pausa, 1x e 2x, sem medida, sem objeto novo por quadro e o texto) e `telas/partida/test_fase_inteira_na_tela.gd` (as linhas no registro da fase inteira). Na web do PC (Chrome sem janela, 540 × 960, 45 s em 1x e 25 s em 2x depois do começo da primeira onda): 72 quadros por segundo em 1x (pior quadro 20 ms; 0 lentos de 3248) e 73 em 2x (pior quadro 92 ms; 2 lentos de 1844), nenhuma travada, console sem erro; por fora, pelo navegador, 71,9 e 73,2 quadros por segundo e pior quadro de 20 ms em 1x. Esse é o PC, não um celular. O que falta é o Arthur e o John colarem o registro de um celular de verdade |
| Texto da seleção no singular | **Consertada na T10 (#168).** Toda contagem de unidades e de inimigos da tela passa por `telas/partida/textos.gd` (`1 Arqueiro`, `2 Arqueiros`, `0 Arqueiros`; inimigos de nome composto usam o plural pronto de uma tabela). Provas: `test_textos.gd`, `test_painel_do_castelo.gd`, `test_selecao_de_tropa.gd`, `test_resumo_da_onda.gd`. O registro da partida (texto do núcleo) e a linha de medição do modo de carga ficam como estavam |
| Botão Castelo com o painel da onda aberto | **Não existe mais (#200).** Não há botão Castelo: o castelo é tocado no mapa. Com o painel da onda aberto por cima do castelo, o jogador fecha o painel (Fechar ou um toque num lugar vazio do mapa) e toca no castelo; a regra de um painel aberto por vez fica no `DonoDosPaineis`. Provas: `test_dono_dos_paineis.gd` e `test_roteador_do_toque.gd` |
| Botões de ação cobriam a rota C | **Consertada na T15 (#180), no #199 e no #200.** Achada pelo Arthur jogando no celular: a coluna de quatro botões da direita cobria o fim da rota C, escondia as tropas paradas ali e recebia o toque delas. Hoje Pausa e velocidade ficam na barra do alto, à direita da linha da onda, sempre à vista, inclusive com painel aberto, e não há mais botões no mapa: o castelo é tocado direto nele (sem bandeira no Marco 1, #233). No portão, com uma tropa de 10 parada nele, cada toque pega o alvo certo: as unidades, a tropa; a muralha, o castelo, também com a tropa selecionada (tira a seleção e abre o painel). Conferido de 1920 a 3000, de 20 em 20 px; as tropas paradas no fim das três rotas e no portão ficam inteiras na tela e o toque nelas as seleciona. Provas: `telas/partida/test_castelo_no_mapa.gd`, `telas/partida/test_tropas_no_fim_das_rotas.gd` e `telas/partida/test_pausas_na_tela.gd` |
| Faixa preta embaixo do mapa | **Consertada no #199.** O John viu no celular uma faixa preta embaixo do mapa: era fundo vazio. Hoje o mapa vai até a borda de baixo, e o chão e o mar são desenhados além dos limites (só desenho: o toque lá não vale). Conferido de 1440 a 3000, de 20 em 20 px: os cantos e as bordas da tela caem em chão ou mar desenhado. Provas: `test_mapa_nas_telas_altas.gd` |
| Telas altas | **Consertada na T10 (#168) e no #199.** Acima de 1920 de altura o mapa fica preso embaixo, à mesma distância da borda de baixo que numa tela de 1920 (calculada na hora, com a barra do alto de agora), com a largura de 1920; a sobra fica no alto, coberta pelo mar, e o painel do castelo aberto cobre do mapa o mesmo que em 1920. Conferido de 1921 a 3000. Provas: `test_mapa_nas_telas_altas.gd` |
| Tempo da suíte | Com os dois testes de ponta a ponta da R1, a suíte inteira passou de 56 s para cerca de 84 s nas medidas da R1 (o revisor mediu 87 s) |
| `Composicao.cabe_no_saldo` e `motivo_de_nao_caber` comparam custo e saldo por fora da `Economia` | Vale. Só diverge com custo negativo nos dados, que não existe |
| A ordem para o lugar onde a tropa já está pode deixar de contar uma passagem em "passaram sem bloqueio" | Vale. Janela de um passo |
| O arqueiro que segura um inimigo não volta ao lugar dele no bloco enquanto segura; no empate fica com o inimigo de menor número, e a infantaria com o mais avançado | Vale, como no desenho (seção 7) |
| A pausa ao sair da aba na web | Conferida por simulação, não num celular |
| Alturas de tela 1440, 2340 e 2520 | Têm teste automático; a 2340 tem captura na web da R1 |
| `Projeteis.avancar` devolve uma lista que só os testes usam | **Já não vale:** desde a T7 a partida usa essa lista para avisar as flechadas de longe |
| Arqueiro com vida 90 | É o número da tabela de status v0 (PR #55); não há diferença entre os dados e a tabela. Mudou no #209: 81 (−10%), nos dados e na tabela |
| Efeitos de jogo para avaliar no teste | Dá para "bater e sair" com ordens repetidas (aceito no #143 e no #156); a tropa recém-comprada espera no portão até ser mandada e, mandada, não defende até chegar; o #64 deixou as lutas mais difíceis; o arqueiro inimigo (7 u em linha reta) castiga tropa corpo a corpo parada |

---

## 6. O cenário pintado da Praia de Troia (#255)

O mapa da fase de verdade passou a ser um cenário pintado. Nenhuma regra de jogo mudou. Os caminhos de teste são relativos a `jogo/testes/`, e todo arquivo citado existe nesta branch.

- **O que foi construído:**
  - o chão pintado no lugar do chão, do mar, das rotas, da área do castelo e das travessias lisos (ficam escondidos; o fundo é a cor de reserva, a grama média da pintura, que aparece nas laterais de tela larga);
  - o castelo novo, com a etiqueta **Castelo** na muralha;
  - o disco de arenito em cada ponto de torre, no lugar da ficha;
  - os enfeites: duas tochas ao lado do portão e uma tenda à esquerda. A tenda da direita saiu porque cobria uma tropa parada no fim da rota da direita; a arte dela não entrou no projeto;
  - a água animada do rio, da cachoeira e do riacho, que acompanha o relógio da partida (para na pausa, anda em dobro no 2x) e pode ser desligada com `?agua=0` no link;
  - contorno e faixa nos textos da barra do topo, contorno na rota tracejada do chamador da onda, nos círculos de alcance e nos avisos, e o marco do portão em aro.
- **Decisões que valem:**
  - o desenho e o registro de origem das artes estão em `docs/superpowers/specs/2026-12-12-mapa-pintado-design.md` e em `jogo/arte/cenarios/praia_de_troia/LEIAME.md`;
  - a pintura vale para a geometria de hoje (rotas, portão, limites, castelo e largura da rota): se algo disso mudar, a trava avisa e a pintura precisa ser refeita. Os pontos de torre não entram na trava, porque os discos são sprites desenhados por cima;
  - se a geometria da fase não bate com a do cenário, a vista avisa e desenha a fase lisa, como antes;
  - as fases dos testes automáticos continuam com o desenho liso;
  - em tablet, as laterais mostram o verde liso de reserva, com a emenda visível (polimento no #222);
  - as torres construídas e as tropas não mudaram; a torre de nível 1, marrom, some um pouco sobre a terra.
- **Testes:**
  - `arte/test_artes_do_cenario.gd`: medidas, importação e que a importação não muda pixel;
  - `dados/test_cenario_da_praia.gd`: a trava da geometria;
  - `telas/partida/test_cenario_pintado.gd`: o chão pintado, a reserva, a cobertura de 1440 a 3000 e a recusa do cenário que não bate;
  - `telas/partida/test_castelo_no_mapa.gd`: o castelo, os discos e que os enfeites não cobrem tropas, rotas nem pontos de torre;
  - `telas/partida/test_agua_do_cenario.gd`: o shader, os dados da água, o ritmo, a chave `?agua=0` e que a água não cai sobre rota, portão ou ponto de torre;
  - `telas/partida/test_legibilidade_sobre_o_cenario.gd`: o contraste do que se desenha por cima da pintura, o marco do portão e a barra do topo.
- **Não medido:** o custo da água num celular de verdade. O guia de teste diz como medir: uma partida com água, outra com `?agua=0`, e comparar os quadros por segundo do registro.
