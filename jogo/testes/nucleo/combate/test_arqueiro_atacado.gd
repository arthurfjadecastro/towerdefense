extends GutTest
# O arqueiro atacado segura e continua atirando (GDD §5.6: "só bloqueia se for alcançado, mantendo
# ataque e intervalo"; §11.4). O inimigo corpo a corpo que toma um arqueiro como presa (decisão
# #64, N9a) e encosta nele passa a ser o alvo dele: o arqueiro atira nesse inimigo em vez de
# escolher o mais avançado, sem sair do lugar, com o mesmo ataque e o mesmo intervalo. Com vários
# encostados, o de menor id [C]. Mudou na N17 (decisão #146, opção B): no passo do contato o
# arqueiro vira o bloqueador desse inimigo, um por vez, e o inimigo conta como bloqueado; a
# unidade corpo a corpo que fica livre ajuda contra ele, sem tomar o bloqueio, e herda-o se o
# arqueiro morrer.
#
# Contas usadas abaixo. Rota 0 reta de (0,-25) a (0,-5). Arqueiro da `Fabrica` com raio 7: ataque
# 10, intervalo 1 s (20 passos), flecha de 1 u por passo. Inimigo de teste: raio 3, contato 1 u,
# ataque 10, intervalo 20 passos; nas cenas abaixo, vida 1000 (aguenta as flechas). Tropa de 2
# arqueiros em rota 0, s = 10: ponto (0,-15), arqueiros em (0,5;-15) (o 1º) e (-0,5;-15).
#
# Cena do inimigo que chega (a de test_excedente_ataca.gd): A nasce em s = 0 antes da chamada 1;
# na 142, em s = 7,05, (0,-17,95), toma o 1º como presa (empate de distância, menor id), anda até
# 1 u dele e encosta na 181, em (0,3329;-15,9859), onde bate pela primeira vez. A mira é decidida
# no começo do passo: o arqueiro o vê encostado a partir da decisão da 182. Flecha de arqueiro
# encostado (a 1 u) chega na mesma chamada em que sai (a flecha lançada na chamada T já anda na T,
# como a da torre). B, parado em s = 15, (0,-10), a 5 u do ponto (no raio 7) e a 5,02 u dos
# arqueiros (fora do raio 3 dele), é o mais avançado (falta 10): as flechas a ele, a 5,0249 u,
# chegam 5 chamadas depois de sair.

const Fabrica := preload("res://testes/apoio/fabrica.gd")
const Ajuda := preload("res://testes/apoio/ajuda.gd")

var partida: Partida


func before_each() -> void:
	partida = Partida.new(Fabrica.fase_de_teste())


func _arqueiro() -> FichaUnidade:
	var ficha := Fabrica.arqueiro()
	ficha.raio = 7.0
	return ficha


func _dois_arqueiros() -> Tropa:
	return Fabrica.tropa_parada_na_rota_0(partida, 10.0, [_arqueiro(), _arqueiro()])


func _duro(velocidade: float = 1.0) -> FichaUnidade:
	var ficha := Fabrica.inimigo(velocidade)
	ficha.vida = 1000.0
	return ficha


## Parado na rota 0, em `s`, com vida 1000.
func _parado(s: float) -> Inimigo:
	var inimigo := partida.criar_inimigo(_duro(0.0), 0)
	inimigo.s = s
	return inimigo


func _ate_a_chamada(chamada: int) -> void:
	Ajuda.rodar(partida, chamada - partida.relogio.passo)


## Roda até a chamada `ultima` e devolve, na ordem dos ids, a chamada e o alvo de cada flecha que
## ficou em voo ao fim de uma chamada. A flecha do arqueiro encostado chega na chamada em que sai e
## não aparece aqui: ela é vista pela vida do alvo.
func _lancamentos_ate(ultima: int) -> Array:
	var vistos: Dictionary = {}
	var lancamentos: Array = []
	while partida.relogio.passo < ultima:
		partida.avancar_passo()
		for projetil in partida.projeteis.em_voo:
			if not vistos.has(projetil.id):
				vistos[projetil.id] = true
				lancamentos.append([partida.relogio.passo, projetil.alvo])
	return lancamentos


func test_o_arqueiro_alcancado_atira_em_quem_encostou_e_o_outro_no_mais_avancado() -> void:
	# Os dois atiram em B nas chamadas 1, 21, …, 181 (na decisão da 181, A ainda não encostou). A
	# encosta na 181 e o 1º passa a bloqueá-lo (#146, opção B). Na 201 o 1º atira em A, que ele
	# segura (a flecha chega na mesma chamada: A perde 10), e o 2º em B.
	# Mudou em 14/12/2026, pedido do John (#264, combate distribuído): cada arqueiro mira o ao alcance
	# com menos flechas miradas. A entra no raio 7 na 61 (s = 3): dali até a 181 o 1º atira em B, o mais
	# avançado, e o 2º em A (antes, os dois em B); são 7 flechas em A antes do contato.
	var tropa := _dois_arqueiros()
	var a := partida.criar_inimigo(_duro(), 0)
	var b := _parado(15.0)
	var esperado: Array = []
	for chamada in range(1, 182, 20):
		esperado.append([chamada, b.id])
		esperado.append([chamada, b.id if chamada < 61 else a.id])
	esperado.append([201, b.id])
	assert_eq(_lancamentos_ate(200), esperado.slice(0, 20))
	assert_eq(a.bloqueador, tropa.unidades[0].id, "bloqueado pelo 1º desde a 181")
	assert_eq(a.vida, 930.0, "antes do contato, as 7 flechas do 2º")
	assert_eq(tropa.unidades[0].vida, 90.0, "A bateu no 1º na 181")
	assert_eq(_lancamentos_ate(201), esperado.slice(20))
	assert_eq(a.vida, 920.0, "o 1º atirou em A na 201")
	assert_eq(tropa.unidades[0].alvo, a.id, "o 1º é o bloqueador de A")
	assert_eq(tropa.unidades[1].alvo, 0)


func test_os_arqueiros_atacados_nao_saem_do_lugar() -> void:
	var tropa := _dois_arqueiros()
	partida.criar_inimigo(_duro(), 0)
	_parado(15.0)
	for n in range(1, 341):
		_ate_a_chamada(n)
		Ajuda.assert_vetor(self, tropa.unidades[0].pos, Vector2(0.5, -15))
		Ajuda.assert_vetor(self, tropa.unidades[1].pos, Vector2(-0.5, -15))


func test_morto_o_arqueiro_ele_passa_ao_outro_que_atira_nele_e_mortos_os_dois_volta_a_rota() -> void:
	# A bate no 1º na 181, 201, …: o 10º golpe o mata na 361. O 1º atira em A, encostado, na 201,
	# 221, …, 361 (9 flechas, que chegam na hora): A fica com 910. O 2º atira em B até a 361
	# (2 × 10 flechas até a 181 e mais 9 do 2º: B fica com 710 depois da chegada da flecha da 361,
	# na 366). Na 362 A toma o 2º como presa; o bloco se refaz com um só e o 2º anda para (0,-15)
	# até a 371, com A atrás dele, encostado. Na 381 o 2º atira em A, encostado, e não em B. O 10º
	# golpe de A no 2º, na 561, o mata; na 604 A volta ao ponto de onde saiu, em s = 7,05 (contas em
	# test_excedente_ataca.gd).
	# Mudou em 14/12/2026, pedido do John (#264, combate distribuído): da 61 à 181 o 2º atira em A, que
	# entrou no raio, e não em B (7 flechas). A, antes 910, depois 840 na 361; B, com 22 flechas em vez
	# de 29, antes 710, depois 780.
	var tropa := _dois_arqueiros()
	var primeiro := tropa.unidades[0]
	var segundo := tropa.unidades[1]
	var a := partida.criar_inimigo(_duro(), 0)
	var b := _parado(15.0)
	_ate_a_chamada(361)
	assert_false(tropa.unidades.has(primeiro), "o 1º morre na 361")
	assert_eq(a.vida, 840.0)
	_ate_a_chamada(362)
	assert_eq(a.presa, segundo.id)
	_ate_a_chamada(380)
	assert_eq(b.vida, 780.0)
	assert_eq(a.vida, 840.0)
	assert_eq(_lancamentos_ate(381), [], "a flecha da 381 vai em A e chega na hora")
	assert_eq(a.vida, 830.0, "o 2º atira em A, encostado, e não em B")
	assert_eq(b.vida, 780.0)
	_ate_a_chamada(561)
	assert_false(partida.tropas.em_campo.has(tropa), "o 2º morre na 561")
	_ate_a_chamada(603)
	assert_true(a.fora_da_rota)
	_ate_a_chamada(604)
	assert_false(a.fora_da_rota, "de volta ao ponto de onde saiu")
	assert_almost_eq(a.s, 7.05, 0.0001)
	_ate_a_chamada(605)
	assert_almost_eq(a.s, 7.1, 0.0001, "segue a rota")


func test_dois_batem_no_mesmo_arqueiro_e_ele_atira_no_de_menor_id() -> void:
	# C1 (id menor) e C2 já fora do caminho, postos à mão encostados no 1º arqueiro, (0,5;-15): C1
	# em (0,5;-16), com s = 9, e C2 em (1,5;-15), com s = 10, mais avançado. Os dois o tomam como
	# presa na chamada 1 (o 2º arqueiro está mais longe dos dois) e batem nele na hora: 80. O 1º
	# atira em C1 (menor id, mesmo sendo o menos avançado), a 1 u: a flecha chega na hora, e passa a
	# bloqueá-lo (#146, opção B). O 2º atira em B, o mais avançado ao alcance. Na 21 o 1º atira de
	# novo em C1, o que ele segura, e não em C2, que continua encostado sem bloqueador.
	var tropa := _dois_arqueiros()
	var primeiro := tropa.unidades[0]
	var c1 := partida.criar_inimigo(_duro(), 0)
	c1.s = 9.0
	c1.fora_da_rota = true
	c1.pos = Vector2(0.5, -16)
	# Desde 14/12/2026 (#264, combate distribuído) o inimigo sem bloqueador toma a unidade com menos
	# inimigos em cima: com o raio 3, C2 (o mais avançado, escolhe primeiro) fica com o 1º e C1 iria
	# no 2º, a 1,41 u. Com raio 1,2 nos dois, só o 1º está ao alcance (C2 a 1 u do 1º e a 2 u do 2º;
	# C1 a 1 u e a 1,41 u), e a cena continua a de dois no mesmo arqueiro.
	c1.ficha.raio = 1.2
	var curto := _duro()
	curto.raio = 1.2
	var c2 := partida.criar_inimigo(curto, 0)
	c2.s = 10.0
	c2.fora_da_rota = true
	c2.pos = Vector2(1.5, -15)
	var b := _parado(15.0)
	assert_eq(_lancamentos_ate(1), [[1, b.id]])
	assert_eq(c1.bloqueador, primeiro.id)
	assert_eq(c2.presa, primeiro.id)
	assert_eq(primeiro.vida, 80.0, "os dois batem nele")
	assert_eq(c1.vida, 990.0, "ele atira no de menor id")
	assert_eq(c2.vida, 1000.0)
	_ate_a_chamada(20)
	assert_eq(c1.vida, 990.0)
	_ate_a_chamada(21)
	assert_eq(primeiro.vida, 60.0)
	assert_eq(c1.vida, 980.0)
	assert_eq(c2.vida, 1000.0)


func test_com_a_infantaria_viva_o_arqueiro_nao_bloqueia_e_so_bloqueia_quando_ela_morre() -> void:
	# Mudou em 12/12/2026, pedido do John (#264, opção B): o arqueiro só bloqueia quando a tropa não
	# tem mais corpo a corpo vivo; no bloco a infantaria fica na frente e o arqueiro atrás. Antes
	# (#146, opção B), lado a lado, A tomava o arqueiro como presa, o arqueiro o bloqueava no
	# contato, a infantaria livre ajudava e herdava o bloqueio quando o arqueiro morria na 361.
	# Agora: tropa de 1 infantaria em (0,-15) e 1 arqueiro em (0,-14), em s = 10. X, parado em
	# s = 11, com ataque 1, é bloqueado pela infantaria na chamada 1. A chega a s = 7 e, na 141,
	# toma a infantaria, a da frente, como presa, sem bloqueio (ela está ocupada). X é zerado à mão
	# depois da 209 e, na 211, a infantaria livre bloqueia A. A mata a infantaria na 340; na 341
	# toma o arqueiro como presa, encosta nele na 350 e só então o arqueiro o bloqueia.
	var mista := Fabrica.lista([Fabrica.infantaria(), _arqueiro()])
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0, mista)
	var infantaria := tropa.unidades[0]
	var arqueiro := tropa.unidades[1]
	var a := partida.criar_inimigo(_duro(), 0)
	var x := _parado(11.0)
	# Desde 12/12/2026 (#264, força por onda) vale o ataque com que o inimigo nasceu, não o da ficha.
	x.ficha.ataque = 1.0
	x.ataque = 1.0
	_parado(15.0)
	_ate_a_chamada(141)
	assert_eq(x.bloqueador, infantaria.id)
	assert_eq(a.presa, infantaria.id, "A vai na infantaria, a da frente")
	assert_eq(a.bloqueador, 0)
	_ate_a_chamada(209)
	x.vida = 0.0
	_ate_a_chamada(211)
	assert_eq(a.bloqueador, infantaria.id, "a infantaria livre bloqueia A")
	_ate_a_chamada(339)
	assert_true(tropa.unidades.has(infantaria))
	_ate_a_chamada(340)
	assert_false(tropa.unidades.has(infantaria), "A mata a infantaria na 340")
	_ate_a_chamada(341)
	assert_eq(a.presa, arqueiro.id, "sem corpo a corpo, A vai no arqueiro")
	assert_eq(a.bloqueador, 0)
	_ate_a_chamada(349)
	assert_eq(a.bloqueador, 0)
	_ate_a_chamada(350)
	assert_eq(a.bloqueador, arqueiro.id, "o arqueiro alcançado bloqueia, sem corpo a corpo na tropa")


func test_a_tropa_de_arqueiros_mandada_embora_deixa_de_ser_presa_e_ele_volta_a_rota() -> void:
	# A toma o 1º como presa na 142 e anda 0,05 por chamada até ele. Depois da 149 (8 passos, a 0,4 u
	# do ponto do caminho), a tropa é mandada para o castelo: a ordem desfaz a presa, e a tropa em
	# marcha não é presa de ninguém (#157; decidido no #156, opção A). Na 150 ele fica sem presa e
	# volta: 0,4 u, 8 passos (150 a 157).
	var tropa := _dois_arqueiros()
	var a := partida.criar_inimigo(_duro(), 0)
	_ate_a_chamada(142)
	assert_eq(a.presa, tropa.unidades[0].id)
	_ate_a_chamada(149)
	assert_eq(partida.mover_tropa(tropa.id, Vector2(0, -2)), Recusa.NENHUMA)
	assert_eq(a.presa, 0, "a ordem desfaz a presa na hora")
	_ate_a_chamada(150)
	assert_eq(a.presa, 0, "desiste")
	_ate_a_chamada(156)
	assert_true(a.fora_da_rota)
	_ate_a_chamada(157)
	assert_false(a.fora_da_rota, "de volta ao caminho")
	assert_almost_eq(a.s, 7.05, 0.0001)
	_ate_a_chamada(158)
	assert_almost_eq(a.s, 7.1, 0.0001)


func test_a_flecha_do_outro_arqueiro_acerta_o_inimigo_fora_da_rota_na_posicao_real() -> void:
	# Sem B, os dois arqueiros atiram em A desde que ele entra no raio 7 (s = 3, chamada 61): 7
	# disparos até a 181, 14 flechas, todas chegadas até a 182: 860. Na 201 o 1º atira nele
	# encostado (chega na hora) e o 2º, que não é presa, também, por ser o mais avançado: do
	# (-0,5;-15) até a posição real, (0,333;-15,986), são 1,29 u, e a flecha chega na 202. (Até o
	# ponto do caminho, (0,-17,95), seriam 2,99 u: chegaria na 203.)
	_dois_arqueiros()
	var a := partida.criar_inimigo(_duro(), 0)
	_ate_a_chamada(200)
	assert_eq(a.vida, 860.0)
	_ate_a_chamada(201)
	assert_eq(a.vida, 850.0)
	_ate_a_chamada(202)
	assert_eq(a.vida, 840.0, "a do 2º chega na 202, na posição real")


func test_a_flecha_da_torre_acerta_o_inimigo_fora_da_rota_na_posicao_real() -> void:
	# Torre no ponto 1, (10,-10), raio 12. No caminho, A para em s = 7,05, (0,-17,95), a 12,78 u
	# dela: fora do raio. Encostado no 1º arqueiro, em (0,333;-15,986), está a 11,37 u: dentro.
	assert_eq(partida.construir_torre(1), Recusa.NENHUMA)
	_dois_arqueiros()
	var a := partida.criar_inimigo(_duro(), 0)
	_ate_a_chamada(300)
	assert_true(a.fora_da_rota)
	assert_gt(partida.mapa.ponto_no_caminho(0, a.s).distance_to(Vector2(10, -10)), 12.0)
	assert_eq(partida.torres.no_ponto(1).alvo, a.id)
	assert_gt(partida.registro.dano_por_fonte[Fonte.Tipo.TORRE], 0.0, "as flechas da torre chegam nele")


# ---- O arqueiro alcançado vira o bloqueador (decisão #146, opção B; GDD §5.6) ----


func test_o_inimigo_fica_bloqueado_pelo_arqueiro_no_passo_do_contato_e_nao_antes() -> void:
	# A cena do inimigo que chega: A anda até o 1º de 142 a 180 sem bloqueador e encosta nele na
	# 181, depois do movimento. Na própria 181 o 1º passa a bloqueá-lo.
	var tropa := _dois_arqueiros()
	var primeiro := tropa.unidades[0]
	var a := partida.criar_inimigo(_duro(), 0)
	_ate_a_chamada(180)
	assert_eq(a.presa, primeiro.id)
	assert_eq(a.bloqueador, 0, "enquanto anda até o arqueiro ele é livre")
	assert_eq(primeiro.alvo, 0)
	_ate_a_chamada(181)
	assert_eq(a.bloqueador, primeiro.id, "no passo do contato o 1º o bloqueia")
	assert_eq(primeiro.alvo, a.id)
	assert_eq(a.presa, 0, "bloqueio vale mais que presa")
	assert_eq(tropa.unidades[1].alvo, 0, "o 2º não bloqueia ninguém")


func test_o_arqueiro_que_bloqueia_atira_no_que_segura_com_ataque_e_intervalo_de_sempre() -> void:
	# Os arqueiros aqui têm vida 1000 (A não mata o 1º) e flecha de 0,5 u por passo: a flecha no
	# encostado, a 1 u, fica uma chamada em voo e é contada. Até a 181 os dois atiram em B, o mais
	# avançado; na 181 A encosta e é bloqueado pelo 1º. Daí o 1º atira em A na 201, 221, …, 381
	# (10 flechas, cada uma chega na chamada seguinte) e o 2º continua em B. Ninguém golpeia A corpo
	# a corpo: ele perde só as 10 flechas, 100.
	var arqueiro := _arqueiro()
	arqueiro.vida = 1000.0
	arqueiro.velocidade_do_projetil = 10.0
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0, [arqueiro, arqueiro])
	var primeiro := tropa.unidades[0]
	var a := partida.criar_inimigo(_duro(), 0)
	var b := _parado(15.0)
	# Mudou em 14/12/2026, pedido do John (#264, combate distribuído): cada arqueiro mira o ao alcance
	# com menos flechas miradas. A entra no raio 7 na 61 (s = 3): dali até a 181 o 1º atira em B, o mais
	# avançado, e o 2º em A (antes, os dois em B); são 7 flechas em A antes do contato.
	var esperado: Array = []
	for chamada in range(1, 182, 20):
		esperado.append([chamada, b.id])
		esperado.append([chamada, b.id if chamada < 61 else a.id])
	for chamada in range(201, 382, 20):
		esperado.append([chamada, a.id])
		esperado.append([chamada, b.id])
	assert_eq(_lancamentos_ate(400), esperado)
	assert_eq(a.bloqueador, primeiro.id)
	assert_eq(a.vida, 830.0, "as 7 flechas do 2º antes do contato e as 10 do 1º")
	assert_eq(primeiro.vida, 890.0, "A bateu nele na 181, 201, …, 381")
	Ajuda.assert_vetor(self, primeiro.pos, Vector2(0.5, -15))


func test_dois_encostam_no_mesmo_passo_o_de_menor_id_fica_bloqueado_e_morto_ele_o_outro_passa_a_bloqueado() -> void:
	# A cena de C1 e C2 postos à mão encostados no 1º (test_dois_batem_no_mesmo_arqueiro…), com C1,
	# o de menor id e menos avançado, de vida 15. Na 1 o 1º bloqueia C1 (menor id, a mesma regra da
	# mira do alcançado [C]); C2 continua com ele como presa, sem bloqueador, e os dois batem nele.
	# A flecha da 1 deixa C1 com 5 e a da 21 o mata. Na 22 C2, ainda encostado, passa a bloqueado.
	var tropa := _dois_arqueiros()
	var primeiro := tropa.unidades[0]
	var fraco := _duro()
	fraco.vida = 15.0
	var c1 := partida.criar_inimigo(fraco, 0)
	c1.s = 9.0
	c1.fora_da_rota = true
	c1.pos = Vector2(0.5, -16)
	# Desde 14/12/2026 (#264, combate distribuído) o inimigo sem bloqueador toma a unidade com menos
	# inimigos em cima: com o raio 3, C2 (o mais avançado, escolhe primeiro) fica com o 1º e C1 iria
	# no 2º, a 1,41 u. Com raio 1,2 nos dois, só o 1º está ao alcance (C2 a 1 u do 1º e a 2 u do 2º;
	# C1 a 1 u e a 1,41 u), e a cena continua a de dois no mesmo arqueiro.
	c1.ficha.raio = 1.2
	var curto := _duro()
	curto.raio = 1.2
	var c2 := partida.criar_inimigo(curto, 0)
	c2.s = 10.0
	c2.fora_da_rota = true
	c2.pos = Vector2(1.5, -15)
	_parado(15.0)
	_ate_a_chamada(1)
	assert_eq(c1.bloqueador, primeiro.id, "o de menor id fica bloqueado")
	assert_eq(primeiro.alvo, c1.id)
	assert_eq(c2.bloqueador, 0, "o outro não")
	assert_eq(c2.presa, primeiro.id, "e continua atacando o arqueiro")
	assert_eq(primeiro.vida, 80.0, "os dois batem nele")
	_ate_a_chamada(21)
	assert_false(partida.inimigos.has(c1), "C1 morre na 21")
	assert_eq(c2.bloqueador, 0)
	_ate_a_chamada(22)
	assert_eq(c2.bloqueador, primeiro.id, "no passo seguinte, ainda encostado, C2 passa a bloqueado")
	assert_eq(primeiro.alvo, c2.id)
	assert_eq(c2.presa, 0)


func test_morto_o_arqueiro_que_bloqueia_sem_herdeira_o_inimigo_fica_livre_no_mesmo_passo() -> void:
	# A bate no 1º na 181, 201, …: o 10º golpe o mata na 361. O 2º é arqueiro e não ajuda: não há
	# herdeira, e A fica livre na própria 361, sem bloqueador morto. Na 362 toma o 2º como presa.
	var tropa := _dois_arqueiros()
	var primeiro := tropa.unidades[0]
	var segundo := tropa.unidades[1]
	var a := partida.criar_inimigo(_duro(), 0)
	_ate_a_chamada(360)
	assert_eq(a.bloqueador, primeiro.id)
	_ate_a_chamada(361)
	assert_false(tropa.unidades.has(primeiro), "o 1º morre na 361")
	assert_eq(a.bloqueador, 0, "sem herdeira, livre no mesmo passo")
	assert_eq(segundo.alvo, 0)
	_ate_a_chamada(362)
	assert_eq(a.presa, segundo.id)


func test_a_ordem_de_mover_a_tropa_do_arqueiro_solta_o_inimigo_no_passo_da_ordem() -> void:
	var tropa := _dois_arqueiros()
	var primeiro := tropa.unidades[0]
	var a := partida.criar_inimigo(_duro(), 0)
	_ate_a_chamada(190)
	assert_eq(a.bloqueador, primeiro.id)
	assert_eq(partida.mover_tropa(tropa.id, Vector2(0, -2)), Recusa.NENHUMA)
	assert_eq(a.bloqueador, 0, "a ordem o solta na hora")
	assert_eq(primeiro.alvo, 0)
	_ate_a_chamada(191)
	assert_eq(a.bloqueador, 0)
	assert_eq(a.presa, 0, "a tropa em marcha não é presa de ninguém")


func test_o_bloqueado_pelo_arqueiro_contou_um_ataque_sem_bloqueio_e_nao_passa_pela_tropa_dele() -> void:
	# O 2º arqueiro, de velocidade 0, é posto à mão em (4,-10): a mais de 3 u do caminho, nunca é
	# presa de A, e mantém a tropa em campo e parada no ponto. A entra no alcance da tropa (raio 7)
	# no caminho, toma o 1º como presa na 142 (atacou sem bloqueio: conta uma vez) e é bloqueado
	# por ele na 181. O 10º golpe de A mata o 1º na 361; sem herdeira, A fica livre, sem presa
	# possível, volta ao caminho em s = 7,05 e segue: sai do alcance da tropa pelo lado do castelo
	# em s = 17. Bloqueado pela tropa, ele não passou por ela: "passaram sem bloqueio" fica vazio.
	# (Sem o bloqueio do arqueiro, A sairia do alcance sem nunca ter sido bloqueado por ela: 1.)
	var parado := _arqueiro()
	parado.velocidade = 0.0
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0, [_arqueiro(), parado])
	tropa.unidades[1].pos = Vector2(4, -10)
	var a := partida.criar_inimigo(_duro(), 0)
	_ate_a_chamada(180)
	assert_eq(partida.registro.atacaram_sem_bloqueio_por_onda[0], 1)
	assert_true(a.ao_alcance_de.has(tropa.id))
	_ate_a_chamada(181)
	assert_eq(a.bloqueador, tropa.unidades[0].id)
	assert_true(a.passagens_encerradas.has(tropa.id), "bloqueado pela tropa do arqueiro")
	assert_false(a.ao_alcance_de.has(tropa.id))
	_ate_a_chamada(361)
	assert_eq(tropa.unidades.size(), 1, "o 1º morre na 361")
	assert_eq(a.bloqueador, 0)
	while a.s <= 17.5 and partida.relogio.passo < 1200:
		partida.avancar_passo()
	assert_false(a.fora_da_rota, "de volta ao caminho")
	assert_gt(a.s, 17.5, "saiu do alcance da tropa pelo lado do castelo")
	assert_true(partida.tropas.em_campo.has(tropa), "a tropa continua parada no ponto")
	assert_eq(partida.registro.atacaram_sem_bloqueio_por_onda[0], 1, "uma vez só")
	assert_true(partida.registro.passaram_sem_bloqueio_por_onda.is_empty(), "não passou pela tropa que o bloqueou")


func test_a_infantaria_livre_bloqueia_antes_do_contato_e_o_arqueiro_nunca_bloqueia() -> void:
	# Mudou em 12/12/2026, pedido do John (#264): no bloco a infantaria fica na frente, em (0,-15),
	# e o arqueiro atrás, em (0,-14), em s = 10; A, de raio 5, toma a infantaria como presa, não mais
	# o arqueiro (antes os dois ficavam lado a lado e o arqueiro, de menor id, ganhava o empate).
	# Ao entrar no alcance, ainda longe do contato, a infantaria livre o bloqueia pela regra de
	# sempre: o arqueiro nunca chega a bloqueá-lo.
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0, Fabrica.lista([_arqueiro(), Fabrica.infantaria()]))
	var arqueiro := tropa.unidades[0]
	var infantaria := tropa.unidades[1]
	var ficha := _duro()
	ficha.raio = 5.0
	var a := partida.criar_inimigo(ficha, 0)
	var foi_presa := false
	while a.bloqueador == 0 and partida.relogio.passo < 400:
		partida.avancar_passo()
		foi_presa = foi_presa or a.presa == infantaria.id
	assert_true(foi_presa, "A tomou a infantaria, a da frente, como presa antes")
	assert_eq(a.bloqueador, infantaria.id, "a infantaria livre o bloqueia")
	assert_gt(arqueiro.pos.distance_to(partida.mapa.ponto_do(a)), 1.5, "longe do contato com o arqueiro")
	_ate_a_chamada(partida.relogio.passo + 200)
	assert_eq(a.bloqueador, infantaria.id)
	assert_eq(arqueiro.alvo, 0, "o arqueiro nunca bloqueia")
