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


func test_arqueiros_dos_dois_lados_20_tropas_mistas_e_60_inimigos_rodam_200_passos_em_menos_de_4_s() -> void:
	# N9b: tropas de 5 infantarias e 5 arqueiros (raio 7) nas três rotas, de s = 1 a s = 19, e 60
	# inimigos com vida alta, um terço deles arqueiros (raio 7): os arqueiros do jogador miram e
	# atiram, os inimigos arqueiros param e atiram, e as flechas voam nos dois sentidos.
	var partida := Partida.new(Fabrica.fase_de_teste())
	var arqueiro := Fabrica.arqueiro()
	arqueiro.raio = 7.0
	var mista: Array[FichaUnidade] = []
	for _i in 5:
		mista.append(Fabrica.infantaria())
	for _i in 5:
		mista.append(arqueiro)
	for i in 20:
		Fabrica.tropa_parada(partida, mista, Posicao.na_rota(i % 3, 1.0 + (i / 3) * 3.0))
	var corpo_a_corpo := Fabrica.inimigo()
	corpo_a_corpo.vida = 1000000.0
	var arqueiro_inimigo := Fabrica.inimigo()
	arqueiro_inimigo.vida = 1000000.0
	arqueiro_inimigo.linha = FichaUnidade.Linha.ARQUEIRO
	arqueiro_inimigo.a_distancia = true
	arqueiro_inimigo.raio = 7.0
	arqueiro_inimigo.velocidade_do_projetil = 20.0
	for i in 60:
		var inimigo := partida.criar_inimigo(arqueiro_inimigo if i % 3 == 0 else corpo_a_corpo, i % 3)
		inimigo.s = (i / 3) * 1.0
	var inicio := Time.get_ticks_msec()
	for _i in 200:
		partida.avancar_passo()
	var gasto := Time.get_ticks_msec() - inicio
	gut.p("arqueiros dos dois lados, 200 passos com 60 inimigos e 200 unidades (100 arqueiros): %d ms" % gasto)
	assert_gt(partida.registro.dano_por_fonte[Fonte.Tipo.ARQUEIRO], 0.0, "os arqueiros do jogador atiraram")
	assert_gt(partida.registro.unidades_perdidas_por_linha_do_inimigo[FichaUnidade.Linha.ARQUEIRO], 0, "os inimigos arqueiros mataram")
	assert_lt(gasto, LIMITE_EM_MS)


func test_pior_caso_dos_arqueiros_sem_ninguem_ao_alcance_roda_em_menos_de_4_s() -> void:
	# N9b: 20 tropas de 10 arqueiros (raio 7) na rota 0, de s = 1 a s = 18,1, e 60 inimigos nas
	# rotas 1 e 2, de s = 0 a 8,7, um terço arqueiros (raio 7). A rota 0 desce por x = 0 até y = -5;
	# a rota 1 corre por y = 0 de x = -25 a x = -16,3, e a 2, por x = 25: ninguém fica a 7 u de
	# ninguém. Todo arqueiro do jogador está pronto e procura alvo em todo passo, e todo arqueiro
	# inimigo procura unidade.
	var partida := Partida.new(Fabrica.fase_de_teste())
	var arqueiro := Fabrica.arqueiro()
	arqueiro.raio = 7.0
	var dez: Array[FichaUnidade] = []
	for _i in 10:
		dez.append(arqueiro)
	for i in 20:
		Fabrica.tropa_parada(partida, dez, Posicao.na_rota(0, 1.0 + i * 0.9))
	var arqueiro_inimigo := Fabrica.inimigo(0.0)
	arqueiro_inimigo.linha = FichaUnidade.Linha.ARQUEIRO
	arqueiro_inimigo.a_distancia = true
	arqueiro_inimigo.raio = 7.0
	arqueiro_inimigo.velocidade_do_projetil = 20.0
	var parado := Fabrica.inimigo(0.0)
	for i in 60:
		var inimigo := partida.criar_inimigo(arqueiro_inimigo if i % 3 == 0 else parado, 1 + i % 2)
		inimigo.s = (i / 2) * 0.3
	var inicio := Time.get_ticks_msec()
	for _i in 200:
		partida.avancar_passo()
	var gasto := Time.get_ticks_msec() - inicio
	gut.p("pior caso dos arqueiros, 200 passos com 60 inimigos e 200 arqueiros sem alvo: %d ms" % gasto)
	assert_eq(partida.projeteis.em_voo.size(), 0, "ninguém ao alcance de ninguém")
	assert_eq(partida.registro.dano_por_fonte[Fonte.Tipo.ARQUEIRO], 0.0)
	assert_lt(gasto, LIMITE_EM_MS)


func test_20_tropas_andando_em_meio_a_60_inimigos_rodam_200_passos_em_menos_de_4_s() -> void:
	# N9c: tropas de 5 infantarias e 5 arqueiros (raio 7) nas três rotas, de s = 1 a s = 19, e 60
	# inimigos com vida alta, um terço arqueiros (raio 7). Depois de 20 passos de luta, cada tropa é
	# mandada para a outra ponta da sua rota: todas recuam dos que soltaram (as listas de quem elas
	# ignoram têm vários ids) e, no caminho, param para lutar com os outros. Os 200 passos medidos
	# têm tropas andando, recuando e lutando no caminho ao mesmo tempo.
	var partida := Partida.new(Fabrica.fase_de_teste())
	var arqueiro := Fabrica.arqueiro()
	arqueiro.raio = 7.0
	var mista: Array[FichaUnidade] = []
	for _i in 5:
		mista.append(Fabrica.infantaria())
	for _i in 5:
		mista.append(arqueiro)
	for i in 20:
		Fabrica.tropa_parada(partida, mista, Posicao.na_rota(i % 3, 1.0 + (i / 3) * 3.0))
	var corpo_a_corpo := Fabrica.inimigo()
	corpo_a_corpo.vida = 1000000.0
	var arqueiro_inimigo := Fabrica.inimigo()
	arqueiro_inimigo.vida = 1000000.0
	arqueiro_inimigo.linha = FichaUnidade.Linha.ARQUEIRO
	arqueiro_inimigo.a_distancia = true
	arqueiro_inimigo.raio = 7.0
	arqueiro_inimigo.velocidade_do_projetil = 20.0
	for i in 60:
		var inimigo := partida.criar_inimigo(arqueiro_inimigo if i % 3 == 0 else corpo_a_corpo, i % 3)
		inimigo.s = (i / 3) * 1.0
	for _i in 20:
		partida.avancar_passo()
	var recuando := 0
	for tropa in partida.tropas.em_campo:
		var rota := partida.mapa.rotas[tropa.ponto_de_defesa.rota]
		var ponta := rota.ponto_em(0.0) if tropa.ponto_de_defesa.s > rota.comprimento / 2.0 else rota.ponto_em(rota.comprimento)
		assert_eq(partida.mover_tropa(tropa.id, ponta), Recusa.NENHUMA)
		recuando += tropa.recuando_de.size()
	var inicio := Time.get_ticks_msec()
	var lutando := 0
	for _i in 200:
		partida.avancar_passo()
		for tropa in partida.tropas.em_campo:
			if tropa.lutando_no_caminho:
				lutando += 1
	var gasto := Time.get_ticks_msec() - inicio
	gut.p("20 tropas andando entre 60 inimigos, 200 passos: %d ms (%d ids em recuando_de na ordem; %d tropa-passos parados para lutar)" % [gasto, recuando, lutando])
	assert_gt(recuando, 20, "as tropas recuam de vários inimigos")
	assert_gt(lutando, 0, "e param para lutar no caminho")
	assert_lt(gasto, LIMITE_EM_MS)


func test_20_tropas_paradas_com_listas_grandes_rodam_200_passos_em_menos_de_4_s() -> void:
	# Segunda rodada da revisão da N9c: o caso em que a poda de `recuando_de` trabalha. Tropas de 10
	# arqueiros de raio 60 (alcançam o mapa todo) nas três rotas, de s = 1 a s = 19, e 60 inimigos
	# imortais andando. Todas recebem ordem para o próprio ponto: cada uma recua dos 60 e fica parada
	# no ponto, então em todo passo a poda confere 20 × 60 ids (ao alcance e engajado com outra
	# tropa, que inclui o arqueiro inimigo contra as unidades das outras tropas).
	var partida := Partida.new(Fabrica.fase_de_teste())
	var arqueiro := Fabrica.arqueiro()
	arqueiro.raio = 60.0
	var dez: Array[FichaUnidade] = []
	for _i in 10:
		dez.append(arqueiro)
	for i in 20:
		Fabrica.tropa_parada(partida, dez, Posicao.na_rota(i % 3, 1.0 + (i / 3) * 3.0))
	var corpo_a_corpo := Fabrica.inimigo()
	corpo_a_corpo.vida = 1000000.0
	var arqueiro_inimigo := Fabrica.inimigo()
	arqueiro_inimigo.vida = 1000000.0
	arqueiro_inimigo.linha = FichaUnidade.Linha.ARQUEIRO
	arqueiro_inimigo.a_distancia = true
	arqueiro_inimigo.raio = 2.0
	arqueiro_inimigo.velocidade_do_projetil = 20.0
	for i in 60:
		var inimigo := partida.criar_inimigo(arqueiro_inimigo if i % 3 == 0 else corpo_a_corpo, i % 3)
		inimigo.s = (i / 3) * 1.0
	var ids := 0
	for tropa in partida.tropas.em_campo:
		assert_eq(partida.mover_tropa(tropa.id, partida.mapa.ponto_de(tropa.ponto_de_defesa)), Recusa.NENHUMA)
		assert_true(partida.tropas.esta_no_ponto(tropa))
		ids += tropa.recuando_de.size()
	assert_eq(ids, 1200, "cada tropa recua dos 60")
	var inicio := Time.get_ticks_msec()
	var conferidos := 0
	for _i in 200:
		for tropa in partida.tropas.em_campo:
			conferidos += tropa.recuando_de.size()
		partida.avancar_passo()
	var gasto := Time.get_ticks_msec() - inicio
	gut.p("20 tropas paradas com listas grandes, 200 passos: %d ms (%d ids conferidos pela poda)" % [gasto, conferidos])
	assert_gt(conferidos, 100000, "as listas continuam grandes: a poda trabalha em todo passo")
	assert_lt(gasto, LIMITE_EM_MS)
