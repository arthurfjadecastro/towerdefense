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


## Os blocos da onda pela regra da fase (#207).
func _blocos(onda: FichaOnda) -> Array[Dictionary]:
	return BlocosDaOnda.calcular(onda, ficha.tamanho_do_bloco, ficha.espera_entre_ondas)


func _da_rota(blocos: Array[Dictionary], rota: int) -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	for bloco in blocos:
		if bloco["rota"] == rota:
			lista.append(bloco)
	return lista


func _campo(blocos: Array[Dictionary], nome: String) -> Array:
	var lista := []
	for bloco in blocos:
		lista.append(bloco[nome])
	return lista


func test_dez_ondas_e_a_espera() -> void:
	assert_eq(ficha.ondas.size(), 10)
	assert_eq(ficha.espera_entre_ondas, 75.0)


# Mudou no #207: o triplo de inimigos em cada grupo triplica o orçamento, antes 10 + 3 por onda
# (10 a 37), depois 3 × (10 + 3 por onda) (30 a 111).
func test_orcamento_de_cada_onda() -> void:
	for n in range(1, 11):
		assert_eq(ficha.ondas[n - 1].pontos(), 3 * (10 + 3 * (n - 1)), "pontos da onda %d" % n)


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


func test_ondas_sem_problemas_e_blocos_de_5() -> void:
	assert_eq(ficha.problemas(), PackedStringArray())
	assert_eq(ficha.tamanho_do_bloco, 5)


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
	# Mudou no #207: o triplo de cada grupo, antes 179, depois 537.
	assert_eq(total, 537)


# Mudou no #207: antes os grupos de uma rota se seguiam pelos atrasos (o segundo começava depois do
# último do primeiro); depois cada rota solta um bloco por vez, em instantes crescentes, e o último
# entra antes da onda seguinte.
func test_blocos_da_mesma_rota_nao_se_sobrepoem() -> void:
	for n in ficha.ondas.size():
		var blocos := _blocos(ficha.ondas[n])
		for rota in 3:
			var instantes := _campo(_da_rota(blocos, rota), "instante")
			for j in range(1, instantes.size()):
				assert_gt(instantes[j], instantes[j - 1], "onda %d, rota %d" % [n + 1, rota])
			if not instantes.is_empty():
				assert_lt(instantes.back(), ficha.espera_entre_ondas, "onda %d, rota %d" % [n + 1, rota])


# Mudou no #207: antes, na rota do centro, 8 infantarias a cada 1,5 s (a última em 10,5 s) e os 4
# arqueiros a partir de 14,5 s; depois, 24 infantarias em 5 blocos e 12 arqueiros em 3 blocos, os
# 8 blocos a cada 75 / 8 = 9,375 s, as infantarias primeiro (ordem da lista). Na rota C, 12
# cavalarias em 3 blocos de 4, a cada 25 s.
func test_os_blocos_da_onda_3() -> void:
	var blocos := _blocos(ficha.ondas[2])
	var centro := _da_rota(blocos, 1)
	assert_eq(_campo(centro, "quantidade"), [5, 5, 5, 5, 4, 4, 4, 4])
	var instantes := []
	for j in 8:
		instantes.append(j * 9.375)
	assert_eq(_campo(centro, "instante"), instantes)
	for bloco in centro:
		var linha := ficha.ondas[2].grupos[bloco["grupo"]].inimigo.linha
		var esperada := FichaUnidade.Linha.INFANTARIA if bloco["instante"] < 45.0 else FichaUnidade.Linha.ARQUEIRO
		assert_eq(linha, esperada, "bloco do instante %s" % bloco["instante"])
	var rota_c := _da_rota(blocos, 2)
	assert_eq(_campo(rota_c, "quantidade"), [4, 4, 4])
	assert_eq(_campo(rota_c, "instante"), [0.0, 25.0, 50.0])
	assert_eq(_da_rota(blocos, 0).size(), 0)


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
	# Mudou no #207: o triplo de cada grupo, antes [10, 13, 16, 17, 18, 19, 20, 21, 22, 23].
	assert_eq(quantidades, [30, 39, 48, 51, 54, 57, 60, 63, 66, 69] as Array[int])


# Mudou no #207: a última entrada da onda 10 passa a ser o último bloco da rota com mais blocos (a
# rota B, 7 blocos: 6 × 75 / 7 = 64,3 s), antes 15,5 s (o último inimigo entrava antes de 700 s);
# agora entra antes do fim da espera (750 s). O fim da partida sem defesa, antes 12,2 min, depois
# 13,0 min, continua entre 11 e 14.
func test_conta_de_tempo_da_fase() -> void:
	var inicio := 9 * ficha.espera_entre_ondas
	assert_eq(inicio, 675.0)
	var ultima := 0.0
	for bloco in _blocos(ficha.ondas[9]):
		ultima = maxf(ultima, bloco["instante"])
	assert_almost_eq(ultima, 6 * 75.0 / 7, 0.001)
	assert_lt(inicio + ultima, inicio + ficha.espera_entre_ondas)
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
