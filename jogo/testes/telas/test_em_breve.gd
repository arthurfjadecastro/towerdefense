extends GutTest


func test_titulo_e_voltar() -> void:
	var t: EmBreve = add_child_autofree(load("res://telas/em_breve/em_breve.tscn").instantiate())
	t.configurar("Créditos")
	assert_eq(t.get_node("%Titulo").text, "Créditos · Em breve")
	assert_eq(t.get_node("%BotaoVoltar").text, "Voltar")
	watch_signals(t)
	t.get_node("%BotaoVoltar").pressed.emit()
	assert_signal_emitted(t, "voltar")
