extends GutTest
# As 10 ondas da praia de Troia como dado (GDD §2.2 e §12, D3, D4). Números [P]: proposta aguardando o John.

var ficha: FichaFase


func before_each() -> void:
	ficha = Catalogo.fase(&"praia_de_troia")


func _niveis_da_onda(onda: FichaOnda) -> Array[int]:
	var niveis: Array[int] = []
	for g in onda.grupos:
		if not niveis.has(g.inimigo.nivel):
			niveis.append(g.inimigo.nivel)
	return niveis


func _maior_nivel(onda: FichaOnda) -> int:
	var maior := 0
	for n in _niveis_da_onda(onda):
		maior = maxi(maior, n)
	return maior


func _rotas_da_onda(onda: FichaOnda) -> Array[int]:
	var rotas: Array[int] = []
	for g in onda.grupos:
		if not rotas.has(g.rota):
			rotas.append(g.rota)
	return rotas


func _ultima_entrada(g: FichaGrupoDeOnda) -> float:
	return g.atraso + (g.quantidade - 1) * g.espacamento


func test_dez_ondas_e_a_espera() -> void:
	assert_eq(ficha.ondas.size(), 10)
	assert_eq(ficha.espera_entre_ondas, 75.0)


func test_orcamento_de_cada_onda() -> void:
	for n in range(1, 11):
		assert_eq(ficha.ondas[n - 1].pontos(), 10 + 3 * (n - 1), "pontos da onda %d" % n)


func test_ondas_1_e_2_so_de_nivel_1() -> void:
	for n in [1, 2]:
		assert_eq(_maior_nivel(ficha.ondas[n - 1]), 1, "onda %d" % n)


func test_cada_grupo_e_valido() -> void:
	for n in ficha.ondas.size():
		for g in ficha.ondas[n].grupos:
			assert_not_null(g.inimigo, "onda %d" % (n + 1))
			assert_eq(g.inimigo.lado, FichaUnidade.Lado.INIMIGO)
			assert_gte(g.quantidade, 1)
			assert_between(g.rota, 0, 2)
			assert_gte(g.atraso, 0.0)
			assert_gt(g.espacamento, 0.0)


func test_inimigos_melhorados_a_partir_da_onda_4_e_da_7() -> void:
	for n in range(1, 4):
		assert_lt(_maior_nivel(ficha.ondas[n - 1]), 2, "onda %d" % n)
	assert_eq(_maior_nivel(ficha.ondas[3]), 2)
	for n in range(1, 7):
		assert_lt(_maior_nivel(ficha.ondas[n - 1]), 3, "onda %d" % n)
	assert_eq(_maior_nivel(ficha.ondas[6]), 3)


func test_a_onda_1_usa_uma_rota_e_a_10_usa_tres() -> void:
	assert_eq(_rotas_da_onda(ficha.ondas[0]).size(), 1)
	assert_eq(_rotas_da_onda(ficha.ondas[9]).size(), 3)


func test_total_de_inimigos() -> void:
	var total := 0
	for onda in ficha.ondas:
		total += onda.quantidade_total()
	assert_eq(total, 179)


func test_grupos_da_mesma_rota_nao_se_sobrepoem() -> void:
	for n in ficha.ondas.size():
		var grupos := ficha.ondas[n].grupos
		for i in grupos.size():
			for j in range(i + 1, grupos.size()):
				if grupos[i].rota != grupos[j].rota:
					continue
				var primeiro := grupos[i]
				var segundo := grupos[j]
				if segundo.atraso < primeiro.atraso:
					primeiro = grupos[j]
					segundo = grupos[i]
				assert_gt(segundo.atraso, _ultima_entrada(primeiro), "onda %d, rota %d" % [n + 1, primeiro.rota])


func test_a_onda_3_na_rota_do_centro_segue_o_exemplo_do_plano() -> void:
	var centro: Array[FichaGrupoDeOnda] = []
	for g in ficha.ondas[2].grupos:
		if g.rota == 1:
			centro.append(g)
	assert_eq(centro.size(), 2)
	assert_eq(centro[0].atraso, 0.0)
	assert_eq(_ultima_entrada(centro[0]), 10.5)
	assert_eq(centro[1].atraso, 14.5)
	assert_eq(centro[1].inimigo.linha, FichaUnidade.Linha.ARQUEIRO)


func _dificuldade(onda: FichaOnda) -> float:
	var soma := 0.0
	for g in onda.grupos:
		soma += g.quantidade * g.inimigo.vida * (100.0 + g.inimigo.defesa) / 100.0
	return soma


func test_a_quantidade_cresce_a_cada_onda() -> void:
	for n in range(2, 11):
		assert_gt(ficha.ondas[n - 1].quantidade_total(), ficha.ondas[n - 2].quantidade_total(), "onda %d" % n)


func test_a_dificuldade_cresce_a_cada_onda() -> void:
	for n in range(2, 11):
		assert_gt(_dificuldade(ficha.ondas[n - 1]), _dificuldade(ficha.ondas[n - 2]), "onda %d" % n)


func test_quantidades_de_inimigos_por_onda() -> void:
	var quantidades: Array[int] = []
	for onda in ficha.ondas:
		quantidades.append(onda.quantidade_total())
	assert_eq(quantidades, [10, 13, 16, 17, 18, 19, 20, 21, 22, 23] as Array[int])


func test_conta_de_tempo_da_fase() -> void:
	var inicio := 9 * ficha.espera_entre_ondas
	assert_eq(inicio, 675.0)
	var ultima := 0.0
	for g in ficha.ondas[9].grupos:
		ultima = maxf(ultima, _ultima_entrada(g))
	assert_lt(inicio + ultima, 700.0)
	# Sem defesa e sem antecipação: a última entrada mais a infantaria na rota mais longa.
	var mapa := Mapa.new(ficha)
	var mais_longa := 0.0
	for rota in mapa.rotas:
		mais_longa = maxf(mais_longa, rota.comprimento)
	var infantaria := ficha.ondas[0].grupos[0].inimigo
	assert_eq(infantaria.linha, FichaUnidade.Linha.INFANTARIA)
	var travessia := mais_longa / (infantaria.velocidade * ficha.velocidade_base)
	var fim := inicio + ultima + travessia
	assert_between(fim / 60.0, 11.0, 14.0, "minutos de partida")
