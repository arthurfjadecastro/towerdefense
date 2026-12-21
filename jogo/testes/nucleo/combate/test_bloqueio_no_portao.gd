extends GutTest
# Bloqueio dentro do círculo do castelo (N12, #130; decisão do #83: a vida é tirada no portão).
#
# Fase de teste: portão em (0,0), raio do castelo 5. Rota 0 reta de (0,-25) a (0,-5) (20 u) e rota
# 2 de (25,-10) a (25,0) a (5,0) (30 u); as duas terminam a 5 u do portão, então a travessia é de
# 5 u nas duas. Inimigo e infantaria de teste: raio 3, 0,05 u por passo. O inimigo nasce em s = 0
# antes da chamada 1 e anda depois da etapa de bloqueio: na chamada k o bloqueio vê
# s = 0,05 × (k − 1).
# Tropa comprada e não mandada: o ponto de defesa é o portão. A distância a pé do portão a um
# inimigo dentro do círculo é a distância em linha reta: ≤ 3 quando falta 3 u ou menos até o portão.

const Fabrica := preload("res://testes/apoio/fabrica.gd")
const Ajuda := preload("res://testes/apoio/ajuda.gd")

var partida: Partida


func before_each() -> void:
	partida = Partida.new(Fabrica.fase_de_teste())


func _tropa_no_portao(unidades: Array[FichaUnidade] = Fabrica.duas_infantarias()) -> Tropa:
	assert_eq(partida.comprar_tropa(unidades), Recusa.NENHUMA)
	return partida.tropas.em_campo[partida.tropas.em_campo.size() - 1]


## Uma infantaria e um arqueiro: só a infantaria bloqueia (a composição pede ao menos duas unidades).
func _uma_que_bloqueia() -> Array[FichaUnidade]:
	return Fabrica.lista([Fabrica.infantaria(), Fabrica.arqueiro()])


func _inimigo_em(rota: int, s: float) -> Inimigo:
	var inimigo := partida.criar_inimigo(Fabrica.inimigo(), rota)
	inimigo.s = s
	return inimigo


func test_a_tropa_no_portao_segura_o_inimigo_da_rota_0_dentro_do_circulo() -> void:
	_tropa_no_portao()
	var inimigo := partida.criar_inimigo(Fabrica.inimigo(), 0)
	# A 3 u do portão em s = 22: 440 passos, bloqueado na chamada 441, em (0,-3).
	Ajuda.rodar(partida, 440)
	assert_eq(inimigo.bloqueador, 0, "livre até a chamada 440")
	Ajuda.rodar(partida, 1)
	assert_ne(inimigo.bloqueador, 0, "bloqueado na chamada 441")
	assert_almost_eq(inimigo.s, 22.0, 0.0001)
	Ajuda.assert_vetor(self, Ajuda.ponto_do(partida, inimigo), Vector2(0, -3))
	Ajuda.rodar(partida, 100)
	assert_almost_eq(inimigo.s, 22.0, 0.0001, "parou dentro do círculo")
	assert_eq(partida.vidas, 20)


func test_a_tropa_no_portao_segura_o_inimigo_da_rota_2_dentro_do_circulo() -> void:
	var tropa := _tropa_no_portao()
	var inimigo := partida.criar_inimigo(Fabrica.inimigo(), 2)
	# Mudou na N9a (decisão #64 e alcance pela posição real de quem sai do caminho). A rota 2 tem
	# 30 u e o círculo começa em (5,0); o inimigo vem por y = 0 rumo ao portão. A unidade de (0,5;0)
	# fica a 3 u dele, em linha reta, em s = 31,5, (3,5;0), chamada 631, quando ele ainda está a 3,5 u
	# do portão (fora do alcance da tropa): ele para e a toma como presa. Anda 0,05 u por passo rumo
	# a ela, parada no lugar: na decisão da 641 está em (3;0), a 3 u do portão, ao alcance; a mais
	# próxima, ela mesma (a 2,5 u; a outra a 3,5 u), o bloqueia ali. O s fica em 31,5.
	# Mudou em 21/12/2026, pedido do John ("se alguma tropa está sendo atacada, por qualquer combatente
	# inimigo, toda a tropa deve se movimentar para defender"): quem tem de presa uma unidade da tropa é
	# alcançado por ela a até 8 u. Antes, bloqueado na 641, em (3;0); depois, logo na decisão seguinte, a
	# 632, onde ele está, em (3,45;0), pela própria presa, a mais próxima.
	var presa := tropa.unidades[0]
	Ajuda.rodar(partida, 630)
	assert_eq(inimigo.presa, 0)
	Ajuda.rodar(partida, 1)
	assert_eq(inimigo.presa, presa.id, "chamada 631")
	assert_eq(inimigo.bloqueador, 0, "livre até a chamada 631")
	Ajuda.rodar(partida, 1)
	assert_eq(inimigo.bloqueador, presa.id, "bloqueado na chamada 632")
	assert_almost_eq(inimigo.s, 31.5, 0.0001)
	Ajuda.assert_vetor(self, Ajuda.ponto_do(partida, inimigo), Vector2(3.45, 0))
	Ajuda.rodar(partida, 100)
	Ajuda.assert_vetor(self, Ajuda.ponto_do(partida, inimigo), Vector2(3.45, 0))
	assert_eq(partida.vidas, 20)


func test_duas_infantarias_no_portao_seguram_um_inimigo_de_cada_rota() -> void:
	var tropa := _tropa_no_portao()
	var da_rota_0 := _inimigo_em(0, 21.0)
	var da_rota_2 := _inimigo_em(2, 31.0)
	# Mudou na N9a (decisão #64 e alcance pela posição real). O da rota 2 começa em (4;0) e fica a
	# 3 u da unidade de (0,5;0) em s = 31,5, (3,5;0), chamada 11: presa, fora do caminho. Em 10
	# passos chega a (3;0), a 3 u do portão: ao alcance na decisão da 21. Na mesma 21 o da rota 0
	# chega a s = 22, (0,-3), a 3 u do portão a pé. O da rota 0 é o mais avançado (falta 3 u, contra
	# 3,5 u do outro, cujo s ficou em 31,5) e escolhe primeiro: as duas estão a √9,25 dele, fica a de
	# menor id. O da rota 2 fica com a outra, a única livre (a 3,5 u).
	# Mudou em 21/12/2026, pedido do John (a tropa atacada defende: quem tem de presa uma unidade dela é
	# alcançado a até 8 u): o da rota 2 é bloqueado já na 12, em (3,45;0), pela presa, a mais próxima; na 21
	# o da rota 0 fica com a outra, a única livre. Antes, os dois na 21: o da rota 0 com a 1ª, o da rota 2 com
	# a 2ª, em (3;0).
	Ajuda.rodar(partida, 10)
	assert_eq(da_rota_2.presa, 0)
	Ajuda.rodar(partida, 1)
	assert_eq(da_rota_2.presa, tropa.unidades[0].id, "chamada 11")
	Ajuda.rodar(partida, 1)
	assert_eq(da_rota_2.bloqueador, tropa.unidades[0].id, "rota 2 bloqueada na 12")
	Ajuda.rodar(partida, 8)
	assert_eq(da_rota_0.bloqueador, 0)
	Ajuda.rodar(partida, 1)
	assert_eq(da_rota_0.bloqueador, tropa.unidades[1].id, "rota 0 bloqueada na 21")
	var s_0 := da_rota_0.s
	var s_2 := da_rota_2.s
	Ajuda.rodar(partida, 100)
	assert_eq(da_rota_0.s, s_0)
	assert_eq(da_rota_2.s, s_2)
	assert_lte(Ajuda.ponto_do(partida, da_rota_0).length(), 3.0 + Mapa.FOLGA_DO_ALCANCE)
	assert_lte(Ajuda.ponto_do(partida, da_rota_2).length(), 3.45 + Mapa.FOLGA_DO_ALCANCE)
	assert_eq(partida.vidas, 20)
	assert_eq(tropa.unidades.size(), 2)


func test_o_inimigo_um_pouco_mais_longe_que_o_raio_passa() -> void:
	_tropa_no_portao()
	# Em s = 21,9 faltam 3,1 u: fora do raio de 3. Anda para dentro e é bloqueado quando passa de 3.
	var inimigo := _inimigo_em(0, 21.9)
	Ajuda.rodar(partida, 2)
	assert_eq(inimigo.bloqueador, 0, "s = 21,95 na chamada 2: ainda a 3,05 u")
	Ajuda.rodar(partida, 1)
	assert_ne(inimigo.bloqueador, 0, "s = 22,0 na chamada 3")


func test_tropa_na_rota_alcanca_quem_ja_esta_dentro_do_circulo_pela_distancia_a_pe() -> void:
	# Tropa parada em s = 18 (2 u antes do fim). O inimigo 1 u dentro do círculo (s = 21) está a
	# 2 + 1 = 3 u a pé: ao alcance. O que está a 1,5 u dentro (s = 21,5) está a 3,5 u: fora, e
	# anda para longe dela.
	Fabrica.tropa_parada_na_rota_0(partida, 18.0)
	var perto := _inimigo_em(0, 21.0)
	Ajuda.rodar(partida, 1)
	assert_ne(perto.bloqueador, 0, "1 u dentro do círculo: 3 u a pé")
	partida = Partida.new(Fabrica.fase_de_teste())
	Fabrica.tropa_parada_na_rota_0(partida, 18.0)
	var longe := _inimigo_em(0, 21.5)
	Ajuda.rodar(partida, 10)
	assert_eq(longe.bloqueador, 0, "1,5 u dentro do círculo: 3,5 u a pé")


func test_o_mais_avancado_e_o_que_falta_menos_ate_o_portao_mesmo_com_travessias_diferentes() -> void:
	# Fase montada aqui: a rota 2 termina em (3,0), a 3 u do portão; as outras seguem a 5 u. A
	# infantaria (raio 5) no portão alcança os dois. A (rota 0, id 1, s = 21) falta 20 + 5 − 21 = 4;
	# B (rota 2, id 2, s = 32, o fim da rota de 10 + 22 = 32 u) falta 3. Por falta até o portão, B
	# é o primeiro e o bloqueado. Pela conta antiga (comprimento − s) A daria −1 e B 0: A primeiro.
	var fase := Fabrica.fase_de_teste()
	fase.rotas[2] = PackedVector2Array([Vector2(25, -10), Vector2(25, 0), Vector2(3, 0)])
	partida = Partida.new(fase)
	var infantaria := Fabrica.infantaria()
	infantaria.raio = 5.0
	_tropa_no_portao(Fabrica.lista([infantaria, Fabrica.arqueiro()]))
	var a := _inimigo_em(0, 21.0)
	var b := _inimigo_em(2, 32.0)
	Ajuda.rodar(partida, 1)
	assert_ne(b.bloqueador, 0, "B, com falta 3, é bloqueado")
	assert_eq(a.bloqueador, 0, "A, com falta 4, fica livre")


func test_o_mais_avancado_e_o_que_esta_mais_perto_do_portao_de_qualquer_rota() -> void:
	# Guarda de regressão: com todo fim de rota no círculo, à mesma distância do portão, a falta até
	# o portão e `comprimento − s` diferem pela mesma constante em todas as rotas e ordenam igual;
	# o teste acima, com travessias diferentes, é o que distingue as duas contas.
	# Uma só unidade que bloqueia no portão. A (rota 0, s = 22,5) falta 2,5 u; B (rota 2, s = 32,8) falta 2,2 u.
	# Os dois estão no raio: o mais perto do portão, B, é o bloqueado, mesmo com id maior.
	_tropa_no_portao(_uma_que_bloqueia())
	var a := _inimigo_em(0, 22.5)
	var b := _inimigo_em(2, 32.8)
	Ajuda.rodar(partida, 1)
	assert_ne(b.bloqueador, 0)
	assert_eq(a.bloqueador, 0)


func test_so_o_inimigo_dentro_do_raio_e_bloqueado_mesmo_sendo_o_menos_avancado() -> void:
	# A (rota 0, falta 4 u) fica fora do raio de 3; B (rota 2, falta 3 u) está no raio: B é o bloqueado.
	_tropa_no_portao(_uma_que_bloqueia())
	var a := _inimigo_em(0, 21.0)
	var b := _inimigo_em(2, 32.0)
	Ajuda.rodar(partida, 1)
	assert_eq(a.bloqueador, 0)
	assert_ne(b.bloqueador, 0)


func test_inimigo_que_morre_dentro_do_circulo_nao_tira_vida_e_rende_o_abate() -> void:
	var inimigo := _inimigo_em(0, 23.0)
	inimigo.vida = 0.0
	Ajuda.rodar(partida, 1)
	assert_eq(partida.vidas, 20)
	assert_true(partida.inimigos.is_empty())
	assert_eq(partida.registro.abates, 1)
	assert_eq(partida.registro.chegadas_por_rota[0], 0)
	assert_eq(partida.economia.comida, 1000 + 15)
	assert_eq(partida.economia.ouro, 1000 + 8)


func test_a_flecha_chega_ao_ponto_do_inimigo_dentro_do_circulo() -> void:
	partida.construir_torre(1)
	var ficha := Fabrica.inimigo(0.0)
	var inimigo := partida.criar_inimigo(ficha, 0)
	# s = 21,5: ponto (0,-3,5), a √(10² + 6,5²) = 11,93 da torre do ponto 1, (10,-10): dentro do raio
	# de 12. A flecha lançada no passo 0 anda 1 u por passo e chega quando faltam 1 u ou menos:
	# 11,93 − k ≤ 1 com k = 11, no passo 11.
	inimigo.s = 21.5
	Ajuda.rodar(partida, 1)
	var flecha := partida.projeteis.em_voo[0]
	Ajuda.rodar(partida, 10)
	assert_true(partida.projeteis.em_voo.has(flecha), "ainda no ar no passo 10")
	Ajuda.rodar(partida, 1)
	assert_false(partida.projeteis.em_voo.has(flecha), "chegou no passo 11")
	Ajuda.assert_vetor(self, flecha.pos, Vector2(0, -3.5))
	assert_eq(inimigo.vida, 90.0)
