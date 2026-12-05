extends GutTest
# Carga do combate: muitas tropas paradas e muitos inimigos não podem pesar no passo (o jogo roda
# na web, no celular). Limite folgado: só pega um custo que cresce mal.

const Fabrica := preload("res://testes/apoio/fabrica.gd")

const LIMITE_EM_MS := 4000


func test_60_inimigos_e_20_tropas_de_10_rodam_200_passos_em_menos_de_4_s() -> void:
	var partida := Partida.new(Fabrica.fase_de_teste())
	var dez: Array[FichaUnidade] = []
	for _i in 10:
		dez.append(Fabrica.infantaria())
	for i in 20:
		Fabrica.tropa_parada(partida, dez, Posicao.na_rota(i % 3, 1.0 + (i / 3) * 3.0))
	for i in 60:
		var inimigo := partida.criar_inimigo(Fabrica.inimigo(), i % 3)
		inimigo.s = (i / 3) * 1.0
	var inicio := Time.get_ticks_msec()
	for _i in 200:
		partida.avancar_passo()
	var gasto := Time.get_ticks_msec() - inicio
	gut.p("200 passos com 60 inimigos e 200 unidades: %d ms" % gasto)
	assert_lt(gasto, LIMITE_EM_MS)


func test_pior_caso_sem_ninguem_ao_alcance_tambem_roda_em_menos_de_4_s() -> void:
	# Tropas na rota 0, inimigos nas rotas 1 e 2: a pé, entre duas rotas são pelo menos 7 u (a
	# travessia do castelo entre os fins), então ninguém é bloqueado e o bloqueio confere todos
	# os pares em todo passo.
	var partida := Partida.new(Fabrica.fase_de_teste())
	var dez: Array[FichaUnidade] = []
	for _i in 10:
		dez.append(Fabrica.infantaria())
	for i in 20:
		Fabrica.tropa_parada(partida, dez, Posicao.na_rota(0, 1.0 + i * 0.9))
	for i in 60:
		var inimigo := partida.criar_inimigo(Fabrica.inimigo(), 1 + i % 2)
		inimigo.s = (i / 2) * 0.3
	var inicio := Time.get_ticks_msec()
	for _i in 200:
		partida.avancar_passo()
	var gasto := Time.get_ticks_msec() - inicio
	gut.p("pior caso, 200 passos com 60 inimigos livres e 200 unidades: %d ms" % gasto)
	for inimigo in partida.inimigos:
		assert_eq(inimigo.bloqueador, 0)
	assert_lt(gasto, LIMITE_EM_MS)
