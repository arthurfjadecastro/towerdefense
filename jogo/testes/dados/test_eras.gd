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
