extends GutTest
# A fase real rodando de ponta a ponta, sem defesa e com defesa: só os testes de dados leem os `.tres`.
# Sem o herói (#277, em 16/12/2026): o cenário destes testes é de antes dele (`FaseDeEnsaio.sem_heroi`).

const FaseDeEnsaio := preload("res://testes/apoio/fase_de_ensaio.gd")
const Roteiro := preload("res://testes/apoio/roteiro.gd")
const Fabrica := preload("res://testes/apoio/fabrica.gd")
const TropaNoPonto := preload("res://testes/apoio/tropa_no_ponto.gd")
## A torre sozinha evolui as duas vezes no começo (300 + 150 + 300, os 750 do Ouro inicial). Até o #274
## vinha de `Roteiro.EVOLUCOES_DA_PRIMEIRA_TORRE`, que passou a 1 (a 2ª evolução exige a Fortificação).
const EVOLUCOES_DA_TORRE_SOZINHA := 2


func _praia_sem_defesa() -> Partida:
	var partida := Partida.new(FaseDeEnsaio.sem_heroi(Catalogo.fase(&"praia_de_troia")))
	var acoes: Array[Dictionary] = [
		{ "passo": 0, "fazer": func(p: Partida) -> void: p.chamar_primeira_onda() },
	]
	Roteiro.rodar(partida, 20000, acoes)
	return partida


func test_praia_sem_defesa_termina_em_derrota() -> void:
	var partida := _praia_sem_defesa()
	assert_eq(partida.estado, Partida.Estado.DERROTA)
	assert_eq(partida.vidas, 0)


func test_praia_sem_defesa_mesmo_registro_e_mesmos_comandos() -> void:
	var a := _praia_sem_defesa()
	var b := _praia_sem_defesa()
	assert_eq(a.registro.como_texto(), b.registro.como_texto())
	assert_eq(a.comandos_como_texto(), b.comandos_como_texto())
	assert_eq(a.comandos_como_texto(), "0 chamar_primeira_onda")


## Duas compras de 3 infantarias e 2 arqueiros (o que o preset "Médio recurso" tinha quando vinha
## pronto) mandadas para o meio da rota do centro e a primeira onda chamada; 1500 passos.
## Mudou no #252: antes as duas eram compradas para o meio da rota pela regra que escolhia antes o ponto
## das próximas compras (retirada no #252, ver o desenho); depois as duas são compradas e mandadas para
## lá, no mesmo passo. As duas compras vêm antes das duas ordens para que cada uma nasça no portão na
## mesma vaga que vai ocupar no ponto (0 e 1), como antes.
func _praia_com_defesa() -> Partida:
	var partida := Partida.new(FaseDeEnsaio.sem_heroi(Catalogo.fase(&"praia_de_troia")))
	var centro := partida.mapa.rotas[1]
	var meio := centro.ponto_em(centro.comprimento / 2.0)
	var inf := Catalogo.unidade(&"infantaria")
	var arq := Catalogo.unidade(&"arqueiro")
	var medio := Fabrica.lista([inf, inf, inf, arq, arq])
	var acoes: Array[Dictionary] = [
		{ "passo": 0, "fazer": func(p: Partida) -> void: assert_eq(p.comprar_tropa(medio), Recusa.NENHUMA) },
		{ "passo": 0, "fazer": func(p: Partida) -> void: assert_eq(p.comprar_tropa(medio), Recusa.NENHUMA) },
		{ "passo": 0, "fazer": func(p: Partida) -> void: assert_eq(p.mover_tropa(1, meio), Recusa.NENHUMA) },
		{ "passo": 0, "fazer": func(p: Partida) -> void: assert_eq(p.mover_tropa(2, meio), Recusa.NENHUMA) },
		{ "passo": 0, "fazer": func(p: Partida) -> void: assert_eq(p.chamar_primeira_onda(), Recusa.NENHUMA) },
	]
	# Mudou em 29/12/2026, pedido do John (lutas longas, opção B: vida dos dois lados e ataque das torres x 4, metade dos inimigos): a partida dura mais; o limite, antes 1500, depois 5000.
	Roteiro.rodar(partida, 5000, acoes)
	return partida


func test_praia_com_defesa_tem_abates_e_e_reproduzivel() -> void:
	var a := _praia_com_defesa()
	var b := _praia_com_defesa()
	# Mudou em 18/12/2026, pedido de John (pelotões de 15 a 20 em falange, com arqueiros; abate −40%): a onda 1, em dois pelotões de 15,
	# passa pelas duas tropas e tira as 20 vidas antes do fim do roteiro; antes o roteiro ia até o passo
	# 1500, depois a partida acaba em derrota no passo 1218.
	# Mudou de novo em 18/12/2026, decisão do Claude a pedido do John ("o jogo não pode ficar muito difícil, mas quero uma falange mesmo que menor"): pelotões de até 10, em 2 fileiras de 5 (antes até 15): passo, antes 1218, depois 1418.
	# Mudou em 20/12/2026, pedido do John ("nas ondas não deve haver muito momento de respiro"): 50 s entre ondas (antes 60 s): passo, antes 1418, depois 1285.
	# Mudou em 21/12/2026, pedido do John (a vida sai na muralha do castelo, 4 u depois do portão, não no portão): passo, antes 1285,
	# depois 1324.
	# Mudou em 22/12/2026, pedido do John ("pode mover o ponto para a muralha"): a porta do castelo, antes (0, 31), depois (0, 32,5): a primeira chegada 15 passos depois; antes 1324, depois 1339.
	# Mudou em 23/12/2026, pedido do John (cada tropa com 20% a mais que o inimigo do mesmo nível em vida, ataque e defesa): sobra 1 vida e o roteiro vai até o fim; antes derrota no passo 1339, depois 1500.
	# Mudou em 25/12/2026, pedido do John (ataque do arqueiro -20%: só arqueiros vencia com 20 vidas): volta a perder antes do fim do roteiro; antes 1500, depois 1339.
	# Mudou em 26/12/2026, pedido do John (castelo colado na borda de baixo): a porta do castelo, antes (0, 32,5), depois (0, 33,5): a chegada 10 passos depois; antes 1339, depois 1349.
	# Mudou em 29/12/2026, pedido do John (lutas longas, opção B: vida dos dois lados e ataque das torres x 4, metade dos inimigos): antes 1349.
	# Mudou de novo em 29/12/2026, pedido do John ("a luta em si está demorada": de 4 para 2 vezes; Heitor mais fraco): antes 2204.
	# Mudou em 30/12/2026, pedido do John ("a vinda deve ser constante", mais pressão e pelotão maior: 65% mais inimigos, pelotões de até 12): antes 2214.
	assert_eq(a.relogio.passo, 1700)
	assert_gt(a.registro.abates, 0)
	# Âncoras de regressão, tiradas da execução na N9a; mudam com qualquer regra do combate, das
	# ondas ou do movimento: aí confira e atualize. Antes da N9a eram os mesmos 7 abates e as mesmas
	# 17 vidas, sem nenhuma unidade perdida: o excedente passava pelas unidades ocupadas. Agora 4
	# inimigos param e atacam sem estar bloqueados (decisão #64); as mesmas 3 vidas e nenhuma
	# unidade perdida. (Com o alcance medido pelo s de onde o inimigo saiu, morriam 5 unidades,
	# "3, 2, 0"; pela posição real, quem fica livre perto do ponto de defesa os bloqueia.)
	# Mudou na N9b: os arqueiros passaram a atirar. 18 vidas e 8 abates, 4 deles dos arqueiros.
	# Mudou na N9c (retirada e luta no caminho): as tropas ainda andam para o meio da rota quando a onda
	# chega; agora a unidade de tropa andando serve de presa e a tropa andando bloqueia, atira e para
	# para lutar. Elas seguram a onda no caminho: 20 vidas e 10 abates, 8 deles dos arqueiros; 3
	# atacaram sem bloqueio e nenhum passou.
	# Mudou no #157 (a tropa em marcha não para nem luta): no passo 450, a caminho do ponto de defesa, elas
	# não param mais para atirar na onda 1; chegam no passo 569, como sem inimigo, e lutam paradas no
	# ponto. Os 2 primeiros da onda já tinham passado por elas andando: levam flechas depois da
	# chegada, saem do alcance das duas sem bloqueio (4 passagens, uma por par) e tiram 2 vidas. 18
	# vidas e 8 abates, 4 deles dos arqueiros; 4 atacaram sem bloqueio.
	# Mudou no #201 (a área do castelo vira meia-lua): a rota do centro encurtou 4 u (de 54,19 para
	# 50,19) e a tropa cruza 11 u do portão ao fim da rota em vez de 7. O meio da rota, onde fica o
	# ponto de defesa, subiu 2 u no mapa: a tropa chega mais tarde e mais acima. 16 vidas e 6 abates, 2 deles
	# da infantaria e 4 dos arqueiros; 1 atacou sem bloqueio; nenhuma unidade perdida. Antes eram 18
	# vidas, 8 abates ("4, 4, 0, 0") e 4 que atacaram sem bloqueio. Com o ponto de defesa no mesmo ponto do
	# mapa de antes, os números de antes voltam iguais: a diferença vem do ponto, não da regra.
	# Mudou no #207 (ondas em blocos de até 5, com o triplo de inimigos): a onda 1 passa de 10
	# inimigos, um a cada 1,5 s, a 30 em 6 blocos de 5, um a cada 12,5 s, pela rota do centro. Os
	# blocos chegam espaçados à tropa já parada no ponto: ninguém ataca nem passa sem bloqueio, e mais
	# morrem pelas flechas. Vidas, antes 16, depois 15; abates, antes 6 ("2, 4, 0, 0"), depois 20
	# ("2, 18, 0, 0"); atacaram sem bloqueio por onda, antes "0, 1", depois nenhum; passaram sem
	# bloqueio por onda, antes "0, 4", depois nenhum. Nenhuma unidade perdida, como antes.
	# Mudou no #209 (tropas com −10% de vida e ataque, inimigos com +25%): os mesmos 20 abates e 15 vidas,
	# mas a infantaria, que bloqueia, abate mais e os arqueiros menos: abates por fonte, antes "2, 18, 0,
	# 0", depois "7, 13, 0, 0". Nenhuma unidade perdida e ninguém ataca nem passa sem bloqueio, como antes.
	# Mudou no #250 (todos 40% mais rápidos, abate em dobro, início 50% maior): as tropas chegam antes ao
	# ponto de defesa e a onda também desce mais depressa. Os mesmos 20 abates e 15 vidas, e ninguém ataca nem
	# passa sem bloqueio, como antes; abates por fonte, antes "7, 13, 0, 0", depois "6, 14, 0, 0";
	# unidades perdidas por linha, antes "0, 0, 0", depois "1, 0, 0" (uma infantaria, para a infantaria
	# inimiga).
	# Mudou em 12/12/2026, pedido do John (#264): vagas em fila na rota (decisão #232) e contra-ataque
	# (#237). Os mesmos 20 abates e 15 vidas, e ninguém ataca nem passa sem bloqueio; abates por fonte,
	# antes "6, 14, 0, 0", depois "11, 9, 0, 0";
	# unidades perdidas por linha, antes "1, 0, 0", depois "2, 0, 0".
	# Mudou em 12/12/2026, pedido do John (#264, parte 1): cada linha nas suas fileiras do bloco (cavalaria
	# na frente, infantaria no meio, arqueiros atrás), o arqueiro só bloqueia sem corpo a corpo vivo na tropa,
	# o arqueiro da tropa em marcha para e atira no raio e o arqueiro inimigo mira tropa em marcha.
	# Vidas, antes 15, depois 17; abates, antes 20, depois 22; abates por fonte, antes "11, 9, 0, 0",
	# depois "11, 11, 0, 0"; atacaram sem bloqueio por onda, antes nenhum, depois "0, 3" (os que
	# chegam aos arqueiros com a infantaria viva batem neles sem bloqueio, opção B). Ninguém passa
	# sem bloqueio e as perdas "2, 0, 0" não mudam.
	# Mudou em 12/12/2026, pedido do John (#264): ataque do arqueiro −30% (12,6 → 8,8).
	# Vidas, antes 17, depois 16; abates, antes 22 ("11, 11, 0, 0"), depois 21 ("4, 17, 0, 0");
	# unidades perdidas por linha, antes "2, 0, 0", depois "1, 0, 0"; atacaram sem bloqueio por
	# onda, antes "0, 3", depois "0, 4".
	# Mudou em 12/12/2026, pedido do John (#264: mais difícil e mais curta): abate rendendo a metade e
	# 45 s entre ondas (antes 75).
	# A onda 2 chega antes: abates, antes 21 ("4, 17, 0, 0"), depois 26 ("13, 13, 0, 0"); unidades
	# perdidas por linha, antes "1, 0, 0", depois "6, 2, 0"; atacaram sem bloqueio por onda, antes
	# "0, 4", depois "0, 9". Vidas, 16, não mudam.
	# Mudou em 12/12/2026, pedido do John (#264: suavizar depois da derrota na onda 5): abate −25% em vez
	# de −50% (18 de Comida e 9 de Ouro no nível 1), 60 s entre ondas (antes 45) e inimigos 3% mais
	# fortes por onda (antes 5%).
	# Abates por fonte, antes "13, 13, 0, 0", depois "6, 20, 0, 0"; unidades perdidas por linha, antes
	# "6, 2, 0", depois "3, 0, 0"; atacaram sem bloqueio por onda, antes "0, 9", depois "0, 4". Vidas, 16,
	# e abates, 26, não mudam.
	# Mudou em 14/12/2026, pedido do John (#264, combate distribuído): ajudantes, flechas e presas se
	# dividem entre os alvos em vez de concentrar.
	# Abates, antes 26 ("6, 20, 0, 0"), depois 23 ("15, 8, 0, 0"); unidades perdidas por linha, antes
	# "3, 0, 0", depois "6, 2, 0"; atacaram sem bloqueio por onda, antes "0, 4", depois "0, 9". Vidas, 16,
	# não mudam.
	# Mudou em 15/12/2026, pedido do John (#280): a tropa em marcha não atira mais (os arqueiros só atacam ao chegar; GDD v0.11, §7.3 e §11.5).
	# Vidas, antes 16, depois 15; abates, antes 23 ("15, 8, 0, 0"), depois 22 ("17, 5, 0, 0"); atacaram
	# sem bloqueio por onda, antes "0, 9", depois "0, 6". As perdas "6, 2, 0" não mudam, e ninguém passa
	# sem bloqueio.
	# Mudou em 17/12/2026, pedido de John (herói fraco e recurso escasso na 0c55077: Heitor 1800/60/80, 50% mais rápido e regenerando 10 por segundo, tropas 30% mais rápidas, abate 25% maior, 2000 de Comida e 1200 de Ouro no começo).
	# Vidas, antes 15, depois 20; abates por fonte, antes "17, 5, 0, 0", depois "16, 6, 0, 0" (22, não muda);
	# unidades perdidas por linha, antes "6, 2, 0", depois "6, 4, 0"; atacaram sem bloqueio por onda, antes
	# "0, 6", depois "0, 12".
	# Mudou em 17/12/2026, pedido de John (velocidade geral +20%, ataque das tropas −20%, vida do Heitor −30%): vidas,
	# antes 20, depois 12; abates, antes 21 ("15, 6, 0, 0"), depois 17 ("14, 3, 0, 0"); atacaram sem bloqueio
	# por onda, antes "0, 8", depois "0, 9". Infantaria −17% e arqueiro −10%, decisões do John.
	# Mudou em 18/12/2026, pedido de John (pelotões de 15 a 20 em falange, com arqueiros; abate −40%): vidas, antes 12, depois 0; abates,
	# antes 17 ("14, 3, 0, 0"), depois 3 ("2, 1, 0, 0"); atacaram sem bloqueio por onda, antes "0, 9", depois
	# "0, 10". As perdas ("6, 4, 0") não mudam.
	assert_eq(a.vidas, 0)
	# Mudou em 17/12/2026, pedido de John (Heitor com ataque 50 e regeneração 2 por segundo; Heitor e tropas mais 30% rápidos): abates, antes 22
	# ("16, 6, 0, 0"), depois 21 ("15, 6, 0, 0"); atacaram sem bloqueio por onda, antes "0, 12", depois
	# "0, 8". Vidas (20) e perdas ("6, 4, 0") não mudam.
	# Mudou de novo em 18/12/2026, decisão do Claude a pedido do John ("o jogo não pode ficar muito difícil, mas quero uma falange mesmo que menor"): pelotões de até 10, em 2 fileiras de 5 (antes até 15): abates, antes 3 ("3, 0, 0, 0"), depois 10 ("7, 3, 0, 0"); atacaram sem bloqueio por onda,
	# antes "0, 10", depois "0, 9". Vidas (0) e perdas ("6, 4, 0") não mudam.
	# Mudou em 20/12/2026, pedido do John ("nas ondas não deve haver muito momento de respiro"): 50 s entre ondas (antes 60 s): abates, antes 10 ("7, 3, 0, 0"), depois 8 ("6, 2, 0, 0").
	# Mudou em 22/12/2026, pedido do John (a tropa do contra-ataque para e luta com os inimigos do caminho, e as
	# ajudantes se redistribuem entre os bloqueados): abates, antes 8
	# ("6, 2, 0, 0"), depois 9 ("7, 2, 0, 0").
	# Mudou em 22/12/2026, pedido do John ("se tem inimigo tem que matar antes de avançar"; e a tropa do castelo reage ao arqueiro em qualquer ponto da rota): a tropa do contra-ataque também para e luta na volta, e com o corpo a corpo ao alcance de qualquer unidade dela: abates, antes 9 ("7, 2, 0, 0"), depois 10 ("7, 3, 0, 0").
	# Mudou em 23/12/2026, pedido do John (cada tropa com 20% a mais que o inimigo do mesmo nível em vida, ataque e defesa): vidas, antes 0, depois 1; abates, antes 10 ("7, 3, 0, 0"), depois 11 ("8, 3, 0, 0").
	# Mudou em 25/12/2026, pedido do John (ataque do arqueiro -20%: só arqueiros vencia com 20 vidas): vidas, antes 1, depois 0; abates, antes 11 ("8, 3, 0, 0"), depois 10 ("8, 2, 0, 0").
	# Mudou em 29/12/2026, pedido do John (lutas longas, opção B: vida dos dois lados e ataque das torres x 4, metade dos inimigos): antes 10.
	# Mudou de novo em 29/12/2026, pedido do John ("a luta em si está demorada": de 4 para 2 vezes; Heitor mais fraco): antes 11.
	# Mudou em 30/12/2026, pedido do John ("a vinda deve ser constante", mais pressão e pelotão maior: 65% mais inimigos, pelotões de até 12): antes 15.
	assert_eq(a.registro.abates, 8)
	# Mudou em 18/12/2026, pedido de John (defesa das tropas +20%, 2000 de Ouro no começo, dano das torres +20%): abates por fonte, antes
	# "2, 1, 0, 0", depois "3, 0, 0, 0".
	# Mudou em 26/12/2026, pedido do John (vantagem entre tropas: +50% e -40%): antes 8, 2, 0, 0, depois 3, 7, 0, 0.
	# Mudou em 29/12/2026, pedido do John (lutas longas, opção B: vida dos dois lados e ataque das torres x 4, metade dos inimigos): antes 3, 7, 0, 0.
	# Mudou de novo em 29/12/2026, pedido do John ("a luta em si está demorada": de 4 para 2 vezes; Heitor mais fraco): antes 4, 7, 0, 0.
	# Mudou em 30/12/2026, pedido do John ("a vinda deve ser constante", mais pressão e pelotão maior: 65% mais inimigos, pelotões de até 12): antes 7, 8, 0, 0.
	assert_eq(a.registro.valor_de("abates por fonte"), "3, 5, 0, 0")
	# Mudou de novo em 29/12/2026, pedido do John ("a luta em si está demorada": de 4 para 2 vezes; Heitor mais fraco): antes 6, 4, 0.
	# Mudou em 30/12/2026, pedido do John ("a vinda deve ser constante", mais pressão e pelotão maior: 65% mais inimigos, pelotões de até 12): antes 6, 2, 0.
	assert_eq(a.registro.valor_de("unidades perdidas por linha"), "6, 4, 0")
	# Mudou em 29/12/2026, pedido do John (lutas longas, opção B: vida dos dois lados e ataque das torres x 4, metade dos inimigos): antes 0, 9.
	# Mudou em 30/12/2026, pedido do John ("a vinda deve ser constante", mais pressão e pelotão maior: 65% mais inimigos, pelotões de até 12): antes 0, 5.
	assert_eq(a.registro.valor_de("atacaram sem bloqueio por onda"), "0, 14")
	assert_eq(a.registro.valor_de("passaram sem bloqueio por onda"), "")
	assert_eq(a.registro.como_texto(), b.registro.como_texto())


## Uma tropa montada de 3 infantarias e 3 arqueiros (N9b) mandada para o meio da rota do centro e a
## primeira onda chamada, até a partida acabar. Mudou no #252: antes comprada para o meio da rota pela
## regra que escolhia antes o ponto das próximas compras (retirada no #252); depois comprada e mandada
## para lá no mesmo passo.
func _praia_com_tres_e_tres() -> Partida:
	var partida := Partida.new(FaseDeEnsaio.sem_heroi(Catalogo.fase(&"praia_de_troia")))
	var centro := partida.mapa.rotas[1]
	var meio := centro.ponto_em(centro.comprimento / 2.0)
	var inf := Catalogo.unidade(&"infantaria")
	var arq := Catalogo.unidade(&"arqueiro")
	var tropa := Fabrica.lista([inf, inf, inf, arq, arq, arq])
	var acoes: Array[Dictionary] = [
		{ "passo": 0, "fazer": func(p: Partida) -> void: assert_eq(TropaNoPonto.comprar_e_mandar(p, tropa, meio), Recusa.NENHUMA) },
		{ "passo": 0, "fazer": func(p: Partida) -> void: assert_eq(p.chamar_primeira_onda(), Recusa.NENHUMA) },
	]
	Roteiro.rodar(partida, 20000, acoes)
	return partida


# Mudou em 18/12/2026, pedido de John (pelotões de 15 a 20 em falange, com arqueiros; abate −40%): decisão do John de aceitar que,
# nesse cenário pequeno, os arqueiros não abatem mais. A onda 1 chega em dois pelotões de 15 e atropela a
# tropa de 6 antes de os arqueiros abaterem; antes o teste conferia que os arqueiros abatiam (mais de 0),
# depois confere que não abatem (0). Antes
# `test_praia_com_tres_infantarias_e_tres_arqueiros_os_arqueiros_abatem_e_e_reproduzivel`.
# Mudou de novo em 18/12/2026, decisão do Claude a pedido do John ("o jogo não pode ficar muito difícil, mas quero uma falange mesmo que menor"): pelotões de até 10, em 2 fileiras de 5 (antes até 15): com pelotões menores os arqueiros voltam a abater; antes conferia 0, depois volta a
# conferir mais de 0, como antes da falange.
func test_praia_com_tres_infantarias_e_tres_arqueiros_e_reproduzivel() -> void:
	var a := _praia_com_tres_e_tres()
	var b := _praia_com_tres_e_tres()
	assert_ne(a.estado, Partida.Estado.EM_CURSO)
	# Mudou em 25/12/2026, pedido do John (ataque do arqueiro -20%: só arqueiros vencia com 20 vidas): a tropa de 6 cai antes de abater;
	# antes conferia mais de 0 (era 1), depois 0, como já valeu em 18/12/2026.
	# Mudou em 26/12/2026, pedido do John (vantagem entre tropas: +50% e -40%): antes 0, depois 3.
	# Mudou em 29/12/2026, pedido do John (lutas longas, opção B: vida dos dois lados e ataque das torres x 4, metade dos inimigos): antes 3.
	# Mudou de novo em 29/12/2026, pedido do John ("a luta em si está demorada": de 4 para 2 vezes; Heitor mais fraco): antes 2).
	# Mudou em 30/12/2026, pedido do John ("a vinda deve ser constante", mais pressão e pelotão maior: 65% mais inimigos, pelotões de até 12): antes 3).
	assert_eq(a.registro.abates_por_fonte[Fonte.Tipo.ARQUEIRO], 0)
	# Âncoras de regressão, tiradas da execução na N9b: mudam com qualquer regra do combate, das
	# ondas ou do movimento; aí confira e atualize. Uma tropa só não segura as quatro ondas: derrota
	# no passo 4496, com 16 abates (11 dos arqueiros) e as 6 unidades perdidas, 4 delas para os
	# arqueiros inimigos.
	# Mudou na N9c (retirada e luta no caminho): a tropa luta a caminho do ponto de defesa, parada e com os
	# arqueiros atirando, em vez de ser atacada andando. Derrota no passo 5280, com 27 abates (21 dos
	# arqueiros) e só 2 unidades perdidas, para os arqueiros inimigos: a tropa sobrevive, mas os
	# inimigos das outras rotas tiram as vidas.
	# Mudou no #157 (a tropa em marcha não para nem luta): no passo 450 ela não para mais para atirar
	# na onda 1; chega ao ponto de defesa no passo 569 e luta parada. Voltam os números da N9b: derrota no
	# passo 4496, com 16 abates (11 dos arqueiros) e as 6 unidades perdidas, 4 delas para os
	# arqueiros inimigos.
	# Mudou no #201 (a área do castelo vira meia-lua): a rota do centro encurtou 4 u (de 54,19 para
	# 50,19) e a tropa cruza 11 u do portão ao fim da rota em vez de 7. O meio da rota, onde fica o
	# ponto de defesa, subiu 2 u no mapa. Derrota no passo 3772, com os mesmos 16 abates (10 dos arqueiros)
	# e só 1 unidade perdida, uma infantaria, para os arqueiros inimigos: a tropa sobrevive, mas os
	# inimigos das outras rotas tiram as vidas mais cedo.
	# Antes: derrota no passo 4496, abates "5, 11, 0, 0", perdas "3, 3, 0", "2, 4, 0". Com o ponto de defesa
	# no mesmo ponto do mapa de antes, os números de antes voltam iguais: a diferença vem do ponto.
	# Mudou no #207 (ondas em blocos de até 5, com o triplo de inimigos): com o triplo de inimigos as
	# outras rotas tiram as vidas mais cedo, e a tropa do centro enfrenta mais inimigos. Continua
	# derrota: passo, antes 3772, depois 2874; abates, antes 16 ("6, 10, 0, 0"), depois 25 ("4, 21,
	# 0, 0"); unidades perdidas por linha, antes "1, 0, 0", depois "3, 2, 0"; por linha do inimigo,
	# antes "0, 1, 0" (um arqueiro inimigo), depois "5, 0, 0" (todas para a infantaria inimiga).
	# Mudou no #209 (tropas com −10% de vida e ataque, inimigos com +25%): a tropa cai inteira e as vidas
	# acabam mais cedo. Continua derrota: passo, antes 2874, depois 2270; abates, antes 25 ("4, 21, 0,
	# 0"), depois 10 ("2, 8, 0, 0"); unidades perdidas por linha, antes "3, 2, 0", depois "3, 3, 0" (as
	# seis); por linha do inimigo, antes "5, 0, 0", depois "6, 0, 0" (todas para a infantaria inimiga).
	# Mudou no #250 (todos 40% mais rápidos, abate em dobro, início 50% maior): continua derrota, quase no
	# mesmo passo, antes 2270, depois 2263; abates, antes 10 ("2, 8, 0, 0"), depois 11 ("0, 11, 0, 0":
	# todos dos arqueiros); as seis unidades perdidas, todas para a infantaria inimiga, como antes.
	# Mudou em 12/12/2026, pedido do John (#264, parte 1): cada linha nas suas fileiras do bloco (cavalaria
	# na frente, infantaria no meio, arqueiros atrás), o arqueiro só bloqueia sem corpo a corpo vivo na tropa,
	# o arqueiro da tropa em marcha para e atira no raio e o arqueiro inimigo mira tropa em marcha.
	# Abates, antes 11 ("0, 11, 0, 0"), depois 12 ("0, 12, 0, 0"); o resto não muda.
	# Mudou em 12/12/2026, pedido do John (#264): ataque do arqueiro −30% (12,6 → 8,8).
	# Passo, antes 2263, depois 1979; abates, antes 12 ("0, 12, 0, 0"), depois 8 ("1, 7, 0, 0").
	# Mudou em 12/12/2026, pedido do John (#264: mais difícil e mais curta): abate rendendo a metade e
	# 45 s entre ondas (antes 75).
	# Derrota mais cedo: passo, antes 1979, depois 1329; abates, antes 8 ("1, 7, 0, 0"), depois 5
	# ("2, 3, 0, 0"). As perdas não mudam.
	# Mudou em 12/12/2026, pedido do John (#264: suavizar depois da derrota na onda 5): abate −25% em vez
	# de −50% (18 de Comida e 9 de Ouro no nível 1), 60 s entre ondas (antes 45) e inimigos 3% mais
	# fortes por onda (antes 5%).
	# Derrota mais tarde: passo, antes 1329, depois 1729; abates, antes 5 ("2, 3, 0, 0"), depois 7
	# ("3, 4, 0, 0"). As perdas não mudam.
	# Mudou em 14/12/2026, pedido do John (#264, combate distribuído): ajudantes, flechas e presas se
	# dividem entre os alvos em vez de concentrar.
	# Abates por fonte, antes "3, 4, 0, 0", depois "2, 5, 0, 0"; o resto não muda.
	# Mudou em 15/12/2026, pedido do John (#280): a tropa em marcha não atira mais (os arqueiros só atacam ao chegar; GDD v0.11, §7.3 e §11.5).
	# Derrota mais cedo: passo, antes 1729, depois 1529; abates, antes 7 ("2, 5, 0, 0"), depois 5
	# ("3, 2, 0, 0"). As perdas não mudam.
	assert_eq(a.estado, Partida.Estado.DERROTA)
	# Mudou em 17/12/2026, pedido de John (velocidade geral +20%, ataque das tropas −20%, vida do Heitor −30%): derrota
	# mais cedo: passo, antes 1529, depois 1408; abates, antes 5 ("3, 2, 0, 0"), depois 4 ("1, 3, 0, 0"). Com
	# o arqueiro a −20% (7,0) os arqueiros não abatiam ninguém; o John decidiu −10% só no arqueiro (7,9).
	# Mudou em 18/12/2026, pedido de John (pelotões de 15 a 20 em falange, com arqueiros; abate −40%): derrota mais cedo, passo, antes
	# 1408, depois 1208; abates, antes 4 ("1, 3, 0, 0"), depois nenhum. As perdas não mudam.
	# Mudou de novo em 18/12/2026, decisão do Claude a pedido do John ("o jogo não pode ficar muito difícil, mas quero uma falange mesmo que menor"): pelotões de até 10, em 2 fileiras de 5 (antes até 15): passo, antes 1208, depois 1408; abates, antes nenhum, depois 1 ("0, 1, 0, 0").
	# Mudou em 20/12/2026, pedido do John ("nas ondas não deve haver muito momento de respiro"): 50 s entre ondas (antes 60 s): passo, antes 1408, depois 1275.
	# Mudou em 21/12/2026, pedido do John (a vida sai na muralha do castelo, 4 u depois do portão, não no portão): passo, antes 1275,
	# depois 1314.
	# Mudou em 22/12/2026, pedido do John ("pode mover o ponto para a muralha"): a porta do castelo, antes (0, 31), depois (0, 32,5): a primeira chegada 15 passos depois; antes 1314, depois 1329.
	# Mudou em 25/12/2026, pedido do John (ataque do arqueiro -20%: só arqueiros vencia com 20 vidas): passo, antes 1329, depois 1005; abates, antes 1, depois nenhum.
	# Mudou em 26/12/2026, pedido do John (castelo colado na borda de baixo): a porta do castelo, antes (0, 32,5), depois (0, 33,5): a chegada 10 passos depois; antes 1005, depois 1015.
	# Mudou em 26/12/2026, pedido do John (vantagem entre tropas: +50% e -40%): antes 1015, depois 1339.
	# Mudou em 29/12/2026, pedido do John (lutas longas, opção B: vida dos dois lados e ataque das torres x 4, metade dos inimigos): antes 1339.
	# Mudou em 30/12/2026, pedido do John ("a vinda deve ser constante", mais pressão e pelotão maior: 65% mais inimigos, pelotões de até 12): antes 1704.
	assert_eq(a.registro.passos, 1182)
	# Mudou em 26/12/2026, pedido do John (vantagem entre tropas: +50% e -40%): antes 0, depois 3.
	# Mudou em 30/12/2026, pedido do John ("a vinda deve ser constante", mais pressão e pelotão maior: 65% mais inimigos, pelotões de até 12): antes 3.
	assert_eq(a.registro.abates, 0)
	# Mudou em 26/12/2026, pedido do John (vantagem entre tropas: +50% e -40%): antes 0, 0, 0, 0, depois 0, 3, 0, 0.
	# Mudou em 29/12/2026, pedido do John (lutas longas, opção B: vida dos dois lados e ataque das torres x 4, metade dos inimigos): antes 0, 3, 0, 0.
	# Mudou de novo em 29/12/2026, pedido do John ("a luta em si está demorada": de 4 para 2 vezes; Heitor mais fraco): antes 1, 2, 0, 0.
	# Mudou em 30/12/2026, pedido do John ("a vinda deve ser constante", mais pressão e pelotão maior: 65% mais inimigos, pelotões de até 12): antes 0, 3, 0, 0.
	assert_eq(a.registro.valor_de("abates por fonte"), "0, 0, 0, 0")
	assert_eq(a.registro.valor_de("unidades perdidas por linha"), "3, 3, 0")
	# Mudou em 23/12/2026, pedido do John (cada tropa com 20% a mais que o inimigo do mesmo nível em vida, ataque e defesa): antes "6, 0, 0", depois "5, 1, 0".
	# Mudou em 25/12/2026, pedido do John (ataque do arqueiro -20%: só arqueiros vencia com 20 vidas): de volta a "6, 0, 0".
	# Mudou em 26/12/2026, pedido do John (vantagem entre tropas: +50% e -40%): antes 6, 0, 0, depois 4, 2, 0.
	# Mudou em 29/12/2026, pedido do John (lutas longas, opção B: vida dos dois lados e ataque das torres x 4, metade dos inimigos): antes 4, 2, 0.
	# Mudou de novo em 29/12/2026, pedido do John ("a luta em si está demorada": de 4 para 2 vezes; Heitor mais fraco): antes 6, 0, 0.
	# Mudou em 30/12/2026, pedido do John ("a vinda deve ser constante", mais pressão e pelotão maior: 65% mais inimigos, pelotões de até 12): antes 3, 3, 0.
	assert_eq(a.registro.valor_de("unidades perdidas por linha do inimigo"), "4, 2, 0")
	assert_eq(a.registro.como_texto(), b.registro.como_texto())
	assert_eq(a.comandos_como_texto(), b.comandos_como_texto())


## A ordem inviolável (#157; era "retirada e luta no caminho", N9c): duas tropas de 3 infantarias e
## 2 arqueiros compradas no portão, a primeira onda chamada e, só 10 s depois, as duas
## mandadas rota acima, para um quarto da rota do centro: no caminho elas cruzam a onda descendo.
## 3000 passos. Devolve a partida e, da primeira tropa, em quantos passos da marcha ela ficou sem
## andar e o passo em que chegou.
func _praia_mandadas_rota_acima() -> Array:
	var partida := Partida.new(FaseDeEnsaio.sem_heroi(Catalogo.fase(&"praia_de_troia")))
	var centro := partida.mapa.rotas[1]
	var acima := centro.ponto_em(centro.comprimento / 4.0)
	var inf := Catalogo.unidade(&"infantaria")
	var arq := Catalogo.unidade(&"arqueiro")
	var medio := Fabrica.lista([inf, inf, inf, arq, arq])
	assert_eq(partida.comprar_tropa(medio), Recusa.NENHUMA)
	assert_eq(partida.comprar_tropa(medio), Recusa.NENHUMA)
	assert_eq(partida.chamar_primeira_onda(), Recusa.NENHUMA)
	var tropa := partida.tropas.em_campo[0]
	var sem_andar := 0
	var chegou := -1
	for n in 3000:
		if n == 200:
			for id in [1, 2]:
				assert_eq(partida.mover_tropa(id, acima), Recusa.NENHUMA)
		var antes := partida.mapa.ponto_de(tropa.posicao)
		var em_marcha := not partida.tropas.esta_no_ponto(tropa)
		partida.avancar_passo()
		# Mudou em 22/12/2026 (a tropa do contra-ataque para nos inimigos do caminho): conta só a marcha da
		# ordem do jogador, até a primeira chegada.
		if not em_marcha or chegou >= 0:
			continue
		if partida.mapa.ponto_de(tropa.posicao).is_equal_approx(antes):
			sem_andar += 1
		# Mudou em 21/12/2026, pedido do John (contra-ataque em bloco): a tropa que chega pode sair de novo atrás
		# de um arqueiro e voltar; vale a primeira chegada (antes, a última, que era a única).
		if chegou < 0 and partida.tropas.esta_no_ponto(tropa):
			chegou = partida.relogio.passo
	return [partida, sem_andar, chegou]


func test_praia_tropas_mandadas_rota_acima_cruzam_a_onda_sem_parar_e_e_reproduzivel() -> void:
	var a: Array = _praia_mandadas_rota_acima()
	var b: Array = _praia_mandadas_rota_acima()
	var pa: Partida = a[0]
	var pb: Partida = b[0]
	gut.p("sem andar %d passos; chegou no passo %d; abates %d; vidas %d; tropas %d" % [a[1], a[2], pa.registro.abates, pa.vidas, pa.tropas.em_campo.size()])
	assert_eq(a[1], 0, "em marcha, a primeira tropa anda todo passo")
	# Âncoras de regressão, tiradas da execução no #157. Antes (N9c) elas paravam na onda que descia,
	# lutavam e seguiam. Agora cruzam os 10 inimigos da onda 1 sem lutar e chegam no passo 995, com a
	# onda já abaixo delas: os 10 chegam ao castelo pela rota do centro. A onda 2 vem pelas rotas 0 e
	# 2, fora do alcance delas: nenhum abate, derrota no passo 2703.
	# Mudou no #201 (a área do castelo vira meia-lua): a rota do centro encurtou 4 u (de 54,19 para
	# 50,19) e a tropa cruza 11 u do portão ao fim da rota em vez de 7. Um quarto da rota fica 1 u
	# mais acima: a caminhada tem 1 u a mais e a chegada passa do passo 995 para o 1011. As rotas 0 e
	# 2 ficaram 0,45 s e 0,61 s mais curtas até o portão: derrota no passo 2694 em vez de 2703 (com o
	# ponto de defesa no mesmo ponto do mapa de antes, chega no 995 e perde no mesmo 2694).
	# Mudou no #207 (ondas em blocos de até 5, com o triplo de inimigos): continuam cruzando a onda
	# sem parar e chegam no mesmo passo 1011. Mas a onda 1 (30 inimigos pela rota do centro) agora
	# entra em 6 blocos ao longo de 75 s: os blocos que descem depois da chegada encontram as tropas
	# paradas no ponto. Abates, antes 0, depois 12; chegadas por rota, antes "5, 10, 5", depois "0,
	# 18, 5" (18 da onda 1 pelo centro; da onda 2, só 5 pela rota 2 antes do fim); derrota, antes no
	# passo 2694, depois no 2568.
	# Mudou no #209 (tropas com −10% de vida e ataque, inimigos com +25%): continuam cruzando sem parar e
	# chegam no mesmo passo 1011, com derrota no mesmo passo 2568. Abates, antes 12, depois 11; chegadas
	# por rota, antes "0, 18, 5", depois "0, 19, 5" (o inimigo que não morre chega pelo centro).
	# Mudou no #250 (todos 40% mais rápidos, abate em dobro, início 50% maior): continuam cruzando a onda
	# sem parar (0 passos sem andar) e chegam antes, no passo 780 (antes 1011). Abates, antes 11, depois
	# 15; chegadas por rota, antes "0, 19, 5", depois "0, 15, 5"; derrota mais cedo, antes no passo 2568,
	# depois no 2263 (os inimigos das rotas 0 e 2 também chegam antes).
	# Mudou em 12/12/2026, pedido do John (#264, parte 1): cada linha nas suas fileiras do bloco (cavalaria
	# na frente, infantaria no meio, arqueiros atrás), o arqueiro só bloqueia sem corpo a corpo vivo na tropa,
	# o arqueiro da tropa em marcha para e atira no raio e o arqueiro inimigo mira tropa em marcha.
	# Continuam cruzando sem parar e chegam no mesmo passo 780. Abates, antes 15, depois 20;
	# chegadas por rota, antes "0, 15, 5", depois "5, 10, 5"; derrota, antes no passo 2263, depois
	# no 2267.
	# Mudou em 17/12/2026, pedido de John (herói fraco e recurso escasso na 0c55077: Heitor 1800/60/80, 50% mais rápido e regenerando 10 por segundo, tropas 30% mais rápidas, abate 25% maior, 2000 de Comida e 1200 de Ouro no começo): as tropas 30%
	# mais rápidas chegam antes; passo, antes 780, depois 646.
	# Mudou em 17/12/2026, pedido de John (Heitor com ataque 50 e regeneração 2 por segundo; Heitor e tropas mais 30% rápidos): passo, antes 646,
	# depois 543.
	# Mudou em 17/12/2026, pedido de John (velocidade geral +20%, ataque das tropas −20%, vida do Heitor −30%): antes 543,
	# depois 486.
	assert_eq(a[2], 486, "e chega no passo 486")
	# Mudou em 12/12/2026, pedido do John (#264): ataque do arqueiro −30% (12,6 → 8,8).
	# Abates, antes 20, depois 19; chegadas por rota, antes "5, 10, 5", depois "5, 11, 5".
	# Mudou em 12/12/2026, pedido do John (#264: mais difícil e mais curta): abate rendendo a metade e
	# 45 s entre ondas (antes 75).
	# Continuam chegando no passo 780; abates, antes 19, depois 13; chegadas por rota, antes "5, 11, 5",
	# depois "0, 17, 5"; derrota mais cedo, antes no passo 2267, depois no 1663.
	# Mudou em 12/12/2026, pedido do John (#264: suavizar depois da derrota na onda 5): abate −25% em vez
	# de −50% (18 de Comida e 9 de Ouro no nível 1), 60 s entre ondas (antes 45) e inimigos 3% mais
	# fortes por onda (antes 5%).
	# Abates, antes 13, depois 19; chegadas por rota, antes "0, 17, 5", depois "5, 11, 5"; derrota mais
	# tarde, antes no passo 1663, depois no 1967.
	# Mudou em 15/12/2026, pedido do John (#280): a tropa em marcha não atira mais (os arqueiros só atacam ao chegar; GDD v0.11, §7.3 e §11.5).
	# Continuam chegando no passo 780; abates, antes 19, depois 15; chegadas por rota, antes "5, 11, 5",
	# depois "0, 15, 5"; derrota, antes no passo 1967, depois no 1963.
	# Mudou em 17/12/2026, pedido de John (Heitor com ataque 50 e regeneração 2 por segundo; Heitor e tropas mais 30% rápidos): abates, antes 15,
	# depois 20; chegadas por rota, antes "0, 15, 5", depois "5, 10, 5"; derrota, antes no passo 1963,
	# depois no 1967.
	# Mudou em 17/12/2026, pedido de John (velocidade geral +20%, ataque das tropas −20%, vida do Heitor −30%): abates,
	# antes 20, depois 16; derrota, antes no passo 1967, depois no 1839.
	# Mudou em 18/12/2026, pedido de John (pelotões de 15 a 20 em falange, com arqueiros; abate −40%): abates, antes 16, depois 4;
	# chegadas por rota, antes "5, 10, 5", depois "0, 20, 0"; derrota mais cedo, antes no passo 1839,
	# depois no 1426. Continuam chegando no passo 486, sem parar.
	# Mudou de novo em 18/12/2026, decisão do Claude a pedido do John ("o jogo não pode ficar muito difícil, mas quero uma falange mesmo que menor"): pelotões de até 10, em 2 fileiras de 5 (antes até 15): abates, antes 4, depois 10; derrota mais tarde, antes no passo 1426, depois no 1513.
	# Mudou em 26/12/2026, pedido do John (vantagem entre tropas: +50% e -40%): antes 10, depois 8.
	# Mudou em 29/12/2026, pedido do John (lutas longas, opção B: vida dos dois lados e ataque das torres x 4, metade dos inimigos): antes 8.
	# Mudou em 30/12/2026, pedido do John ("a vinda deve ser constante", mais pressão e pelotão maior: 65% mais inimigos, pelotões de até 12): antes 7.
	assert_eq(pa.registro.abates, 9)
	# Mudou em 26/12/2026, pedido do John (vantagem entre tropas: +50% e -40%): antes 0, 20, 0, depois 0, 22, 0.
	# Mudou em 29/12/2026, pedido do John (lutas longas, opção B: vida dos dois lados e ataque das torres x 4, metade dos inimigos): antes 0, 22, 0.
	# Mudou em 30/12/2026, pedido do John ("a vinda deve ser constante", mais pressão e pelotão maior: 65% mais inimigos, pelotões de até 12): antes 5, 8, 8.
	assert_eq(pa.registro.valor_de("chegadas por rota"), "5, 12, 5")
	assert_eq(pa.estado, Partida.Estado.DERROTA)
	# Mudou em 20/12/2026, pedido do John ("nas ondas não deve haver muito momento de respiro"): 50 s entre ondas (antes 60 s): passo, antes 1513, depois 1424.
	# Mudou em 21/12/2026, pedido do John (contra-ataque em bloco e ajuda a até 8 u): a tropa inteira vai atrás
	# do arqueiro inimigo e volta; passo, antes 1424, depois 1401.
	# Mudou em 21/12/2026, pedido do John (a vida sai na muralha do castelo, 4 u depois do portão, não no portão): passo, antes 1401,
	# depois 1440.
	# Mudou em 22/12/2026, pedido do John (a tropa do contra-ataque para e luta com os inimigos do caminho, e as
	# ajudantes se redistribuem entre os bloqueados): passo, antes 1440,
	# depois 1441.
	# Mudou em 22/12/2026, pedido do John ("pode mover o ponto para a muralha"): a porta do castelo, antes (0, 31), depois (0, 32,5): a primeira chegada 15 passos depois; antes 1441, depois 1456.
	# Mudou em 23/12/2026, pedido do John (cada tropa com 20% a mais que o inimigo do mesmo nível em vida, ataque e defesa): passo, antes 1456, depois 1449.
	# Mudou em 25/12/2026, pedido do John (ataque do arqueiro -20%: só arqueiros vencia com 20 vidas): passo, antes 1449, depois 1448.
	# Mudou em 26/12/2026, pedido do John (castelo colado na borda de baixo): a porta do castelo, antes (0, 32,5), depois (0, 33,5): a chegada 10 passos depois; antes 1448, depois 1458.
	# Mudou em 26/12/2026, pedido do John (vantagem entre tropas: +50% e -40%): antes 1458, depois 1401.
	# Mudou em 29/12/2026, pedido do John (lutas longas, opção B: vida dos dois lados e ataque das torres x 4, metade dos inimigos): antes 1401.
	# Mudou em 30/12/2026, pedido do John ("a vinda deve ser constante", mais pressão e pelotão maior: 65% mais inimigos, pelotões de até 12): antes 1710.
	assert_eq(pa.registro.passos, 1704)
	assert_eq(pa.registro.como_texto(), pb.registro.como_texto())
	assert_eq(pa.comandos_como_texto(), pb.comandos_como_texto())
	assert_eq(a[2], b[2])


## Mudou no #202: cada torre alcança uma rota só, e a onda 1 vem só pela rota B. Antes torres nos
## pontos 0 e 3 (que alcançavam a rota B); depois uma torre no ponto 2, junto à rota B, evoluída duas
## vezes no começo (300 + 150 + 300 de Ouro, dos 1000 iniciais).
## Mudou no #208: com 500 de Ouro cabem a torre e uma evolução (300 + 150); antes evoluída duas vezes. A
## primeira onda chamada, sem tropas; 2000 passos ou até o fim.
## Mudou no #250: com 750 de Ouro cabem a torre e as duas evoluções (300 + 150 + 300); antes evoluída uma
## vez, com a segunda evolução recusada por falta de Ouro; depois evoluída duas vezes, com o Ouro em 0 e
## outra torre (no ponto 0) recusada por falta de Ouro.
## Mudou em 16/12/2026 (#274): a 2ª evolução exige a Fortificação; aqui a era é escrita direto (sem pagar
## os 500 nem esperar a obra), para a âncora seguir medindo só a torre. Os números não mudam.
func _praia_com_torres() -> Partida:
	var partida := Partida.new(FaseDeEnsaio.sem_heroi(Catalogo.fase(&"praia_de_troia")))
	var acoes: Array[Dictionary] = [
		{ "passo": 0, "fazer": func(p: Partida) -> void: assert_eq(p.construir_torre(2), Recusa.NENHUMA) },
		# A 2ª evolução exige a Fortificação (#274), que o Ouro do começo não paga junto: o teste é da torre
		# sozinha, então pula a era escrevendo nela, como os testes de tela.
		{ "passo": 0, "fazer": func(p: Partida) -> void: p.era = 2 },
	]
	for _i in EVOLUCOES_DA_TORRE_SOZINHA:
		acoes.append({ "passo": 0, "fazer": func(p: Partida) -> void: assert_eq(p.evoluir_torre(2), Recusa.NENHUMA) })
	acoes.append_array([
		# Mudou em 16/12/2026, pedido de John (balanceamento depois da derrota na 5ª onda: Heitor com vida 1200 e defesa 60, abate a 100% da ficha, 1500 de Comida e 900 de Ouro no começo, retorno de 25%):
		# o Ouro que sobra depois da torre e das duas evoluções, antes 0 (750 − 150 − 300 − 300), depois 150.
		# Mudou em 17/12/2026, pedido de John (herói fraco e recurso escasso na 0c55077: Heitor 1800/60/80, 50% mais rápido e regenerando 10 por segundo, tropas 30% mais rápidas, abate 25% maior, 2000 de Comida e 1200 de Ouro no começo): sobram 450 de
		# Ouro (antes 150) e a segunda torre já cabe (antes SEM_OURO, depois NENHUMA); o roteiro não a constrói.
		# Mudou em 18/12/2026, pedido de John (defesa das tropas +20%, 2000 de Ouro no começo, dano das torres +20%): sobram 1250 de Ouro
		# (antes 450).
		# Mudou em 20/12/2026, pedido do John (1300 de Ouro no começo): sobram 550 de Ouro (antes 1250).
		# Mudou em 21/12/2026, pedido do John ("quero que volte o ouro inicial para o padrão anterior"): Ouro inicial de volta a 2000 (antes 1300); o Ouro do abate continua 0,8: sobram 1250 de novo.
		{ "passo": 0, "fazer": func(p: Partida) -> void: assert_eq(p.economia.ouro, 1250) },
		{ "passo": 0, "fazer": func(p: Partida) -> void: assert_eq(p.recusa_de_construir_torre(0), Recusa.NENHUMA) },
		{ "passo": 0, "fazer": func(p: Partida) -> void: assert_eq(p.chamar_primeira_onda(), Recusa.NENHUMA) },
	])
	# Mudou em 29/12/2026, pedido do John (lutas longas, opção B: vida dos dois lados e ataque das torres x 4, metade dos inimigos): o limite, antes 2000, depois 5000.
	Roteiro.rodar(partida, 5000, acoes)
	return partida


## Âncora do que a torre sozinha faz hoje na fase real: atira, fere e a partida é reproduzível. Que a
## flecha abate e o abate é creditado à torre é regra do núcleo, provada com fichas de fábrica em
## `nucleo/sistemas/test_disparo_da_torre.gd` (`test_cada_flecha_tira_10_e_o_inimigo_morre_com_a_decima`).
## Mudou no #209: antes `test_praia_com_torres_abate_pelas_flechas_e_e_reproduzivel`; com inimigos de 25%
## mais vida a torre evoluída uma vez não abate mais ninguém da onda 1.
## Mudou no #250: com 750 de Ouro a torre evolui duas vezes e volta a abater (6 da onda 1).
func test_praia_so_com_a_torre_evoluida_ela_fere_e_e_reproduzivel() -> void:
	var a := _praia_com_torres()
	var b := _praia_com_torres()
	assert_gt(a.registro.dano_por_fonte[Fonte.Tipo.TORRE], 0.0, "a torre fere")
	assert_eq(a.registro.abates_por_fonte[Fonte.Tipo.TORRE], a.registro.abates, "sem tropas, todo abate é da torre")
	assert_eq(a.registro.valor_de("torres construídas"), "1")
	assert_eq(a.registro.evolucoes_de_torre, EVOLUCOES_DA_TORRE_SOZINHA)
	# Âncoras de regressão. Mudou no #202 (torre com metade do raio e do ataque, uma rota por torre):
	# antes torres nos pontos 0 e 3, em curso no passo 2000 com 12 vidas, 16 abates da torre e
	# chegadas "0, 8, 0"; depois uma torre no ponto 2 evoluída duas vezes: em curso no passo 2000, 4
	# vidas, 6 abates da torre, 1014,5 de dano da torre e chegadas "0, 16, 0".
	# Mudou no #208: a torre evolui uma vez só (o Ouro inicial passou de 1000 para 500): com uma flecha a
	# menos por disparo, dano da torre, antes 1014,5, depois 703,6; o resto igual (em curso no passo 2000,
	# 4 vidas, 6 abates da torre, chegadas "0, 16, 0").
	# Mudou no #209: inimigos com 25% mais de vida; antes 6 abates e 703,6 de dano (1014,5 era antes do
	# #208, com duas evoluções), depois 0 abates e 656,4 de dano. Sem abate, os 20 que chegam pela rota B
	# tiram as 20 vidas: antes em curso no passo 2000 com 4 vidas e chegadas "0, 16, 0", depois derrota no
	# passo 1770 com 0 vidas e chegadas "0, 20, 0".
	# Mudou no #250: com 750 de Ouro a torre evolui duas vezes (a terceira flecha) e os inimigos passam
	# 40% mais rápido pelo raio dela. Evoluções, antes 1, depois 2; abates da torre, antes 0, depois 6;
	# dano da torre, antes 656,4, depois 750,0 (os 6 abatidos, 125 de vida cada); continua derrota com 0
	# vidas e chegadas "0, 20, 0", mais cedo: antes no passo 1770, depois no 1729.
	# Mudou em 12/12/2026, pedido do John (#264): torre com ataque e raio 50% maiores (11,25 por flecha,
	# raio 6,75 na base). Deixa de ser derrota: antes derrota no passo 1729 com 0 vidas, depois em curso no
	# passo 2000 (fim do roteiro) com 2 vidas; abates da torre, antes 6, depois 14; dano da torre, antes
	# 750,0, depois 1983,2; chegadas, antes "0, 20, 0", depois "0, 18, 0".
	# Mudou em 12/12/2026, pedido do John (#264: mais difícil e mais curta): abate rendendo a metade e
	# 45 s entre ondas (antes 75).
	# A onda 2 chega antes do fim do roteiro: volta a ser derrota, antes em curso no passo 2000 com 2
	# vidas, depois derrota no passo 1663 com 0 vidas; abates da torre, antes 14, depois 16; dano da
	# torre, antes 1983,2, depois 2272,0; chegadas, antes "0, 18, 0", depois "0, 18, 5".
	assert_eq(a.estado, Partida.Estado.DERROTA)
	# Mudou em 17/12/2026, pedido de John (velocidade geral +20%, ataque das tropas −20%, vida do Heitor −30%): passo,
	# antes 1963, depois 1836; abates, antes 16, depois 14; dano da torre, antes 2243,2, depois 1910,2.
	# Mudou em 18/12/2026, pedido de John (pelotões de 15 a 20 em falange, com arqueiros; abate −40%): passo, antes 1836, depois 1218;
	# abates, antes 14, depois 4; dano da torre, antes 1910,2, depois 585,5; chegadas por rota, antes
	# "0, 18, 5", depois "0, 21, 0" (a derrota vem ainda na onda 1).
	# Mudou de novo em 18/12/2026, decisão do Claude a pedido do John ("o jogo não pode ficar muito difícil, mas quero uma falange mesmo que menor"): pelotões de até 10, em 2 fileiras de 5 (antes até 15): passo, antes 1218, depois 1418; abates, antes 4, depois 6; dano da torre, antes 695,9,
	# depois 936,5; chegadas por rota, antes "0, 21, 0", depois "0, 24, 0".
	# Mudou em 18/12/2026, pedido de John (cada torre com um papel: a de flechas caça o mais forte, com +40% de dano e o raio que era da catapulta; a catapulta com área −25% e o raio que era da torre de flechas): a torre evoluída alcança mais e fere mais; passo, antes 1418, depois 1846; abates, antes 6,
	# depois 23; dano da torre, antes 936,5, depois 3012,1; chegadas por rota, antes "0, 24, 0", depois
	# "0, 12, 8". Vidas (0) não mudam.
	# Mudou em 20/12/2026, pedido do John (avaliação de balanceamento): torre de flechas sem os 20% do
	# `ataque_da_torre` e inimigos 2% mais fortes por onda; a torre fere menos e a derrota vem antes; passo,
	# antes 1846, depois 1836; abates, antes 23, depois 15; dano da torre, antes 3012,1, depois 2214,2;
	# chegadas por rota, antes "0, 12, 8", depois "0, 18, 5". Vidas (0) não mudam.
	# Mudou em 20/12/2026, pedido do John ("nas ondas não deve haver muito momento de respiro"): 50 s entre ondas (antes 60 s): passo, antes 1836, depois 1636; abates, antes 15, depois 16; dano da torre, antes 2214,2,
	# depois 2341,7.
	# Mudou em 21/12/2026, pedido do John (a vida sai na muralha do castelo, 4 u depois do portão, não no portão): passo, antes 1636,
	# depois 1675; abates, antes 16, depois 17; dano da torre, antes 2341,7, depois 2414,9.
	# Mudou em 22/12/2026, pedido do John ("pode mover o ponto para a muralha"): a porta do castelo, antes (0, 31), depois (0, 32,5): a primeira chegada 15 passos depois; antes 1675, depois 1690.
	# Mudou em 26/12/2026, pedido do John (castelo colado na borda de baixo): a porta do castelo, antes (0, 32,5), depois (0, 33,5): a chegada 10 passos depois; antes 1690, depois 1700.
	# Mudou em 29/12/2026, pedido do John (lutas longas, opção B: vida dos dois lados e ataque das torres x 4, metade dos inimigos): antes 1700.
	# Mudou em 30/12/2026, pedido do John ("a vinda deve ser constante", mais pressão e pelotão maior: 65% mais inimigos, pelotões de até 12): antes 2204.
	assert_eq(a.relogio.passo, 1700)
	assert_eq(a.vidas, 0)
	# Mudou em 12/12/2026, pedido do John (#264): inimigos 5% mais fortes por onda, somado; a onda 2 vem
	# com 5% mais vida e defesa: abates da torre, antes 16, depois 15; dano da torre, antes 2272,0,
	# depois 2255,5.
	# Mudou em 12/12/2026, pedido do John (#264: suavizar depois da derrota na onda 5): abate −25% em vez
	# de −50% (18 de Comida e 9 de Ouro no nível 1), 60 s entre ondas (antes 45) e inimigos 3% mais
	# fortes por onda (antes 5%).
	# Continua derrota com 0 vidas, mais tarde: passo, antes 1663, depois 1963; abates da torre, antes
	# 15, depois 16; dano da torre, antes 2255,5, depois 2248,2.
	# Mudou em 14/12/2026, pedido do John (#264): a vida volta à original (o dobro e o +50% testados nesse
	# dia foram desfeitos), inimigos 2% mais fortes por onda (antes 3%) e Comida do abate +5% por onda a
	# partir da 4ª.
	# A onda 2 vem com 2% a mais de vida e defesa em vez de 3%: dano da torre, antes 2248,2, depois 2243,2.
	# Mudou em 29/12/2026, pedido do John (lutas longas, opção B: vida dos dois lados e ataque das torres x 4, metade dos inimigos): antes 17.
	# Mudou em 30/12/2026, pedido do John ("a vinda deve ser constante", mais pressão e pelotão maior: 65% mais inimigos, pelotões de até 12): antes 14.
	# Mudou em 30/12/2026, pedido do John (de 1 a 3 inimigos avulsos entre os pelotões, até o Aquiles cair): antes 11.
	assert_eq(a.registro.abates, 13)
	# Mudou em 18/12/2026, pedido de John (defesa das tropas +20%, 2000 de Ouro no começo, dano das torres +20%): dano da torre, antes 585,5,
	# depois 695,9.
	# Mudou em 22/12/2026, pedido do John ("a partida está bem difícil"; avaliação de balanceamento): sem os 2% por onda (antes 2%) e 2500 de Comida no começo (antes 2000): os inimigos da onda 2 sem os 2%; dano da torre, antes 2414,9, depois 2475,0.
	# Mudou em 22/12/2026, pedido do John ("pode mover o ponto para a muralha"): a porta do castelo, antes (0, 31), depois (0, 32,5): a primeira chegada 15 passos depois; o dano da torre, antes 2475,0, depois 2529,4.
	# Mudou em 26/12/2026, pedido do John (castelo colado na borda de baixo; a porta 1 u abaixo): antes 2529.4, depois 2547.6.
	# Mudou em 29/12/2026, pedido do John (lutas longas, opção B: vida dos dois lados e ataque das torres x 4, metade dos inimigos): antes 2547.6.
	# Mudou de novo em 29/12/2026, pedido do John ("a luta em si está demorada": de 4 para 2 vezes; Heitor mais fraco): antes 8828.1.
	# Mudou em 30/12/2026, pedido do John ("a vinda deve ser constante", mais pressão e pelotão maior: 65% mais inimigos, pelotões de até 12): antes 4414.1.
	# Mudou em 30/12/2026, pedido do John (de 1 a 3 inimigos avulsos entre os pelotões, até o Aquiles cair): antes 3294.1.
	assert_eq(a.registro.valor_de("dano por fonte"), "0.0, 0.0, 0.0, 3610.3")
	# Mudou em 29/12/2026, pedido do John (lutas longas, opção B: vida dos dois lados e ataque das torres x 4, metade dos inimigos): antes 0, 18, 5.
	# Mudou em 30/12/2026, pedido do John ("a vinda deve ser constante", mais pressão e pelotão maior: 65% mais inimigos, pelotões de até 12): antes 5, 7, 8.
	assert_eq(a.registro.valor_de("chegadas por rota"), "0, 15, 5")
	assert_eq(a.registro.como_texto(), b.registro.como_texto())
	assert_eq(a.comandos_como_texto(), b.comandos_como_texto())


func test_praia_comeca_com_os_tres_presets_vazios() -> void:
	var partida := Partida.new(FaseDeEnsaio.sem_heroi(Catalogo.fase(&"praia_de_troia")))
	assert_eq(partida.tropas.quantidade_de_presets(), 3)
	for i in 3:
		assert_true(partida.tropas.preset_vazio(i))
	var comida := partida.economia.comida
	assert_eq(partida.comprar_preset(0), Recusa.PRESET_VAZIO)
	assert_eq(partida.economia.comida, comida)
	assert_false(partida.tropas.tem_ultima())
	assert_eq(partida.comprar_preset(3), Recusa.PRESET_INVALIDO)


func test_praia_salvar_e_comprar_o_preset_e_outra_partida_comeca_vazia() -> void:
	var partida := Partida.new(FaseDeEnsaio.sem_heroi(Catalogo.fase(&"praia_de_troia")))
	assert_eq(partida.salvar_preset(0, Fabrica.duas_infantarias()), Recusa.NENHUMA)
	assert_eq(partida.comprar_preset(0), Recusa.NENHUMA)
	assert_eq(partida.registro.compras_por_preset, 1)
	var outra := Partida.new(FaseDeEnsaio.sem_heroi(Catalogo.fase(&"praia_de_troia")))
	assert_true(outra.tropas.preset_vazio(0))
	assert_eq(outra.comprar_preset(0), Recusa.PRESET_VAZIO)
