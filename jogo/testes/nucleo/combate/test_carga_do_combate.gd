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


func test_4_torres_no_nivel_maximo_e_60_inimigos_rodam_200_passos_em_menos_de_4_s() -> void:
	# Inimigos parados e com vida alta, 20 por rota em s = 0, 1, …, 19: as quatro torres atiram os
	# 200 passos inteiros e nenhum inimigo sai da lista. Na mira, com raio 14 (alcança onde
	# dx² + dy² ≤ 196):
	# - (-10,-10): rota 0, (0, −25 + s), e rota 1, (−25 + s, 0), onde (s − 15)² ≤ 96, s de 6 a 19:
	#   14 + 14 = 28; a rota 2 fica a mais de 25 em x.
	# - (10,-10): rota 0, 14; rota 2 no trecho y = 0, (35 − s, 0), onde (25 − s)² ≤ 96, s de 16 a
	#   19: 4; total 18. O trecho x = 25 está a 15 em x, e a rota 1 a 16 ou mais.
	# - (-15,-5): a rota 1 inteira, a 5 em y e no máximo 10 em x: 20; as outras a 15 ou mais em x.
	# - (15,-5): a rota 2 inteira: em x = 25, 100 + (s − 5)² ≤ 196 para s de 0 a 10; em y = 0, a
	#   no máximo 9 em x: 11 + 9 = 20.
	var fase := Fabrica.fase_de_teste()
	fase.pontos_de_torre = PackedVector2Array([Vector2(-10, -10), Vector2(10, -10), Vector2(-15, -5), Vector2(15, -5)])
	fase.ouro_inicial = 10000
	var partida := Partida.new(fase)
	for ponto in 4:
		assert_eq(partida.construir_torre(ponto), Recusa.NENHUMA)
		assert_eq(partida.evoluir_torre(ponto), Recusa.NENHUMA)
		assert_eq(partida.evoluir_torre(ponto), Recusa.NENHUMA)
	var ficha := Fabrica.inimigo(0.0)
	ficha.vida = 1000000.0
	for i in 60:
		var inimigo := partida.criar_inimigo(ficha, i % 3)
		inimigo.s = (i / 3) * 1.0
	var inicio := Time.get_ticks_msec()
	for _i in 200:
		partida.avancar_passo()
	var gasto := Time.get_ticks_msec() - inicio
	gut.p("200 passos com 4 torres no nível máximo e 60 inimigos: %d ms" % gasto)
	assert_eq(partida.inimigos.size(), 60)
	var na_mira: Array[int] = []
	for torre in partida.torres.construidas:
		na_mira.append(torre.na_mira.size())
	assert_eq(na_mira, [28, 18, 20, 20] as Array[int])
	assert_gt(partida.registro.dano_por_fonte[Fonte.Tipo.TORRE], 0.0)
	assert_lt(gasto, LIMITE_EM_MS)


func test_60_inimigos_livres_e_20_tropas_de_10_ocupadas_rodam_200_passos_em_menos_de_4_s() -> void:
	# O pior caso do excedente (decisão #64): toda unidade já bloqueia um inimigo parado e imortal
	# no ponto da tropa (200 bloqueados), então nenhum dos 60 que andam é bloqueado: todos tomam
	# presa entre as 200 unidades já no 1º passo, as unidades com vários atacantes morrem e eles
	# escolhem de novo. As tropas ficam nas três rotas, de s = 1 a s = 19.
	var partida := Partida.new(Fabrica.fase_de_teste())
	var dez: Array[FichaUnidade] = []
	for _i in 10:
		dez.append(Fabrica.infantaria())
	var parado := Fabrica.inimigo(0.0)
	parado.vida = 1000000.0
	for i in 20:
		var ponto := Posicao.na_rota(i % 3, 1.0 + (i / 3) * 3.0)
		var tropa := Fabrica.tropa_parada(partida, dez, ponto)
		for unidade in tropa.unidades:
			var bloqueado := partida.criar_inimigo(parado, ponto.rota)
			bloqueado.s = ponto.s
			bloqueado.bloqueador = unidade.id
			unidade.alvo = bloqueado.id
	var livres: Array[Inimigo] = []
	for i in 60:
		var inimigo := partida.criar_inimigo(Fabrica.inimigo(), i % 3)
		inimigo.s = (i / 3) * 1.0
		livres.append(inimigo)
	var inicio := Time.get_ticks_msec()
	partida.avancar_passo()
	var com_presa := 0
	for inimigo in livres:
		if inimigo.presa != 0:
			com_presa += 1
	for _i in 199:
		partida.avancar_passo()
	var gasto := Time.get_ticks_msec() - inicio
	gut.p("pior caso do excedente, 200 passos com 60 inimigos livres e 200 unidades ocupadas: %d ms" % gasto)
	assert_eq(com_presa, 60, "no 1º passo todos os livres atacam unidades ocupadas")
	for inimigo in livres:
		assert_eq(inimigo.bloqueador, 0)
	assert_lt(gasto, LIMITE_EM_MS)
