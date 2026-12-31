extends GutTest
# As eras da praia de Troia (#272, GDD v0.11 §8): Fundação, Fortificação (500 de Ouro) e Conquista
# (500; até 29/12/2026, 800), cada obra de 5 s; a 2ª evolução da torre exige a Fortificação (#274).


## Mudou em 29/12/2026, pedido do John ("está bem complicado guardar ouro para a última era"): a Conquista, antes 800, depois 500.
func test_a_praia_tem_as_tres_eras() -> void:
	var eras := Catalogo.fase(&"praia_de_troia").eras
	assert_eq(eras.size(), 3)
	var esperado := [["Fundação", 0, 0.0], ["Fortificação", 500, 5.0], ["Conquista", 500, 5.0]]
	for n in eras.size():
		assert_eq(eras[n].nome, esperado[n][0], "nome da era %d" % (n + 1))
		assert_eq(eras[n].custo_ouro, esperado[n][1], "custo da era %d" % (n + 1))
		assert_almost_eq(eras[n].segundos_da_obra, esperado[n][2], 0.0001, "obra da era %d" % (n + 1))
		if n > 0:
			assert_ne(eras[n].libera, "", "a era %d diz o que libera" % (n + 1))
			assert_string_contains(eras[n].libera, "%dª evolução das tropas" % n)
			assert_false(eras[n].libera.contains("em breve"), "as evoluções das tropas já existem")


## Pedido do John em 26/12/2026: 50 tropas no começo, 60 com a tecnologia da Fortificação e 70 com a da Conquista.
## Mudou em 28/12/2026, pedido do John (derrota na onda 10 sem Ouro para a última ampliação): a de 70, antes 500, depois 300.
## Mudou em 29/12/2026, pedido do John (falta Ouro para a última era): a de 70, antes 300, depois 200.
## Mudou em 31/12/2026, pedido do John ("atingi o limite de compra de tropas", na onda 10): o da Conquista, antes 70, depois 80.
func test_o_teto_de_tropas_de_cada_era() -> void:
	var praia := Catalogo.fase(&"praia_de_troia")
	assert_eq(praia.teto_de_tropas, 50)
	assert_eq(praia.eras.map(func(e: FichaEra) -> Array: return [e.teto_de_tropas, e.custo_do_teto]),
			[[0, 0], [60, 300], [80, 200]])


func test_cada_evolucao_das_tropas_tem_nome() -> void:
	# Pedido do John em 21/12/2026: o nome de cada evolução, na ordem (a 1ª e a 2ª).
	var esperado := {
		&"infantaria": ["Infantaria Pesada", "Infantaria Campeã"],
		&"arqueiro": ["Arqueiro Veterano", "Arqueiro de Elite"],
		&"cavalaria": ["Cavalaria Pesada", "Cavalaria Real"],
	}
	for id: StringName in esperado:
		assert_eq(Array(Catalogo.unidade(id).nomes_das_evolucoes), esperado[id], "nomes de %s" % id)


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


## Pedido do John em 27/12/2026: a era pede abates somados desde o começo, para ninguém começar evoluindo.
## Mudou em 28/12/2026, pedido do John ("a espera ficou bem longa"): a 2ª era, antes 100, depois 60.
## Mudou em 29/12/2026, pedido do John (lutas longas, metade dos inimigos): antes 60 e 300, depois 30 e 150.
func test_cada_era_da_praia_pede_abates() -> void:
	var praia := Catalogo.fase(&"praia_de_troia")
	# Mudou em 30/12/2026, pedido do John ("a vinda deve ser constante", mais pressão e pelotão maior: 65% mais inimigos, pelotões de até 12): antes 30 e 150.
	assert_eq(praia.eras.map(func(e: FichaEra) -> int: return e.abates_para_evoluir), [0, 50, 250])
	var partida := Partida.new(praia)
	assert_true(partida.economia.pode_pagar_ouro(500), "o Ouro do começo paga")
	assert_eq(partida.recusa_de_evoluir_era(), Recusa.SEM_ABATES)
