extends GutTest
# As eras da praia de Troia (#272, GDD v0.11 §8): Fundação, Fortificação (500 de Ouro) e Conquista
# (800), cada obra de 5 s; a 2ª evolução da torre exige a Fortificação (#274).


func test_a_praia_tem_as_tres_eras() -> void:
	var eras := Catalogo.fase(&"praia_de_troia").eras
	assert_eq(eras.size(), 3)
	var esperado := [["Fundação", 0, 0.0], ["Fortificação", 500, 5.0], ["Conquista", 800, 5.0]]
	for n in eras.size():
		assert_eq(eras[n].nome, esperado[n][0], "nome da era %d" % (n + 1))
		assert_eq(eras[n].custo_ouro, esperado[n][1], "custo da era %d" % (n + 1))
		assert_almost_eq(eras[n].segundos_da_obra, esperado[n][2], 0.0001, "obra da era %d" % (n + 1))
		if n > 0:
			assert_ne(eras[n].libera, "", "a era %d diz o que libera" % (n + 1))


func test_as_evolucoes_das_tropas_do_gdd() -> void:
	# #273, GDD v0.11 §7.7 e §7.6: custos em Ouro e bloqueio 2 na 2ª para infantaria e cavalaria.
	var esperado := {
		&"infantaria": [[130, 220], [1, 2]],
		&"arqueiro": [[90, 160], []],
		&"cavalaria": [[200, 350], [1, 2]],
	}
	for id: StringName in esperado:
		var ficha := Catalogo.unidade(id)
		assert_eq(Array(ficha.custos_das_evolucoes), esperado[id][0], "custos de %s" % id)
		assert_eq(Array(ficha.bloqueios_das_evolucoes), esperado[id][1], "bloqueios de %s" % id)
	var praia := Catalogo.fase(&"praia_de_troia")
	# Mudou em 20/12/2026, pedido do John: as evoluções não acompanhavam os níveis dos inimigos; antes 0,15, depois 0,25.
	assert_almost_eq(praia.ganho_por_evolucao_de_tropa, 0.25, 0.0001)
	assert_almost_eq(praia.aumento_de_comida_por_evolucao_de_tropa, 0.2, 0.0001)
