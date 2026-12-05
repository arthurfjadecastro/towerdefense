extends GutTest
# A praia de Troia como dado (GDD §2.2, §9, §10). Números [P]: proposta aguardando o John.

var ficha: FichaFase
var mapa: Mapa


func before_each() -> void:
	ficha = Catalogo.fase(&"praia_de_troia")
	mapa = Mapa.new(ficha)


func test_catalogo_de_fases() -> void:
	assert_eq(Catalogo.FASES, [&"praia_de_troia"])
	assert_not_null(ficha)
	assert_eq(ficha.id, &"praia_de_troia")
	assert_null(Catalogo.fase(&"nao_existe"))


func test_tres_rotas_de_50_a_65_u() -> void:
	assert_eq(mapa.rotas.size(), 3)
	for i in mapa.rotas.size():
		assert_between(mapa.rotas[i].comprimento, 50.0, 65.0, "comprimento da rota %d" % i)


func test_mapa_sem_problemas() -> void:
	assert_eq(mapa.problemas(), PackedStringArray())


func test_todo_fim_de_rota_fica_a_um_raio_do_portao_e_a_travessia_soma_ao_caminho() -> void:
	# N12 (#130, decisão #83): o inimigo cruza o círculo do fim da rota até o portão (7 u).
	for i in mapa.rotas.size():
		assert_almost_eq(mapa.rotas[i].fim().distance_to(ficha.portao), ficha.raio_do_castelo, Mapa.TOLERANCIA_DA_BORDA, "fim da rota %d" % i)
		assert_almost_eq(mapa.comprimento_ate_o_portao(i), mapa.rotas[i].comprimento + ficha.raio_do_castelo, Mapa.TOLERANCIA_DA_BORDA, "caminho da rota %d" % i)


func test_fins_de_rota_espacados() -> void:
	for i in mapa.rotas.size():
		for j in range(i + 1, mapa.rotas.size()):
			assert_gte(mapa.rotas[i].fim().distance_to(mapa.rotas[j].fim()), 5.0, "fins %d e %d" % [i, j])


func test_quatro_pontos_de_torre_em_terreno_livre() -> void:
	assert_eq(ficha.pontos_de_torre.size(), 4)
	var folga := ficha.largura_da_rota / 2.0 + 1.0
	for p in ficha.pontos_de_torre:
		assert_true(ficha.limites.has_point(p), "%s dentro dos limites" % p)
		assert_gt(p.distance_to(ficha.portao), ficha.raio_do_castelo, "%s fora do castelo" % p)
		for i in mapa.rotas.size():
			var r := mapa.rotas[i]
			var perto := p.distance_to(r.ponto_em(r.s_mais_proximo(p)))
			assert_gte(perto, folga, "%s longe da rota %d" % [p, i])


func test_pontos_das_rotas_dentro_dos_limites() -> void:
	for pontos in ficha.rotas:
		for p in pontos:
			assert_true(ficha.limites.has_point(p), "%s dentro dos limites" % p)


func test_numeros_da_fase() -> void:
	assert_almost_eq(ficha.velocidade_base, 1.2, 0.001)
	assert_almost_eq(ficha.raio_do_castelo, 7.0, 0.001)
	assert_eq(ficha.portao, Vector2(0, 27))
	assert_almost_eq(ficha.largura_da_rota, 5.0, 0.001)


func test_infantaria_atravessa_cada_rota_em_40_a_55_s() -> void:
	for i in mapa.rotas.size():
		var tempo := mapa.rotas[i].comprimento / ficha.velocidade_base
		assert_between(tempo, 40.0, 55.0, "tempo da rota %d" % i)


func test_vidas_e_estrelas_do_gdd() -> void:
	# GDD §3.4: de 20 a 17 vidas, três estrelas; de 16 a 10, duas; de 9 a 1, uma.
	assert_eq(ficha.vidas, 20)
	assert_eq(ficha.estrelas_3_a_partir_de, 17)
	assert_eq(ficha.estrelas_2_a_partir_de, 10)


func test_economia_da_praia() -> void:
	assert_eq(ficha.comida_inicial, 1000)
	assert_eq(ficha.ouro_inicial, 1000)
	assert_eq(ficha.renda_de_comida_por_segundo, 1)
	assert_eq(ficha.renda_de_ouro_por_segundo, 1)
	assert_eq(ficha.retorno_por_unidade_morta, 0.15)
	assert_eq(ficha.fator_de_reagrupamento, 1.5)
	assert_eq(ficha.extra_da_antecipacao, 0.10)


func test_tres_presets_da_praia() -> void:
	var esperado := [["Pouco recurso", 140, 2], ["Médio recurso", 310, 5], ["Muito recurso", 650, 9]]
	assert_eq(ficha.presets.size(), 3)
	for i in esperado.size():
		var preset := ficha.presets[i]
		assert_eq(preset.nome, esperado[i][0])
		assert_eq(preset.unidades.size(), esperado[i][2], preset.nome)
		assert_true(Composicao.e_valida(preset.unidades), preset.nome)
		assert_eq(Composicao.custo_de(preset.unidades), esperado[i][1], preset.nome)
		assert_lte(Composicao.custo_de(preset.unidades), ficha.comida_inicial, preset.nome)


func test_medidas_de_formacao_e_de_contato() -> void:
	assert_eq(ficha.espaco_entre_unidades, 1.0)
	assert_eq(ficha.unidades_por_fileira, 5)
	assert_eq(ficha.vagas_por_fileira, 3)
	assert_eq(ficha.largura_da_vaga, 5.5)
	assert_eq(ficha.profundidade_da_vaga, 2.5)
	assert_eq(ficha.distancia_do_mesmo_ponto, 2.5)
	assert_eq(ficha.contato_corpo_a_corpo, 1.0)


func test_a_praia_usa_a_torre_do_catalogo() -> void:
	assert_not_null(ficha.torre)
	assert_eq(ficha.torre.resource_path, "res://dados/torres/torre.tres")
	assert_eq(ficha.torre.custo_ouro, Catalogo.torre().custo_ouro)


func test_janela_de_antecipacao_de_15_s() -> void:
	# Decisão do John no #67: o sinalizador da próxima onda aparece nos últimos 15 s da espera.
	assert_eq(ficha.janela_de_antecipacao, 15.0)
