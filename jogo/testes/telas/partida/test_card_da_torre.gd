extends GutTest

var _vp: SubViewport
var _card: CardDaTorre
var _comprados := 0
var _fechados := 0


func _montar(largura := 1080, altura := 1920) -> void:
	_comprados = 0
	_fechados = 0
	_vp = SubViewport.new()
	_vp.size = Vector2i(largura, altura)
	add_child_autofree(_vp)
	_card = CardDaTorre.new()
	_vp.add_child(_card)
	_card.montar()
	_card.comprar.connect(func() -> void: _comprados += 1)
	_card.fechar.connect(func() -> void: _fechados += 1)
	await wait_process_frames(2)


func _no(nome: String) -> Control:
	return _card.get_node("%" + nome)


func _construir(pode := true, motivo := "") -> void:
	_card.mostrar("Construir torre",
			PackedStringArray(["Ataque 10 por flecha", "2 flechas por disparo", "Raio 12"]), 300, pode, motivo)


func test_nasce_escondido() -> void:
	await _montar()
	assert_false(_card.visible)


func test_card_de_construir_mostra_o_titulo_as_linhas_e_o_botao_ligado() -> void:
	await _montar()
	_construir()
	assert_eq(_no("TituloDoCard").text, "Construir torre")
	assert_eq(_no("TextoDoCard").text, "Ataque 10 por flecha\n2 flechas por disparo\nRaio 12")
	var botao: Button = _no("BotaoComprarTorre")
	assert_true(botao.visible)
	assert_eq(botao.text, "Construir (300 de Ouro)")
	assert_false(botao.disabled)
	assert_eq(_no("MotivoDoCard").text, "")


func test_card_de_evoluir_mostra_o_custo_no_botao() -> void:
	await _montar()
	_card.mostrar("Evoluir torre", PackedStringArray(["Ataque por flecha: 10 para 15", "Raio: 12 para 14"]), 150, true)
	assert_eq(_no("BotaoComprarTorre").text, "Evoluir (150 de Ouro)")
	assert_eq(_no("TextoDoCard").text, "Ataque por flecha: 10 para 15\nRaio: 12 para 14")


func test_sem_ouro_o_botao_desliga_e_o_motivo_aparece() -> void:
	await _montar()
	_construir(false, "Falta Ouro")
	assert_true(_no("BotaoComprarTorre").disabled)
	assert_true(_no("BotaoComprarTorre").visible)
	assert_eq(_no("MotivoDoCard").text, "Falta Ouro")
	_construir(true)
	assert_false(_no("BotaoComprarTorre").disabled)
	assert_eq(_no("MotivoDoCard").text, "", "o motivo some junto")


func test_exige_a_era_aparece_como_motivo() -> void:
	await _montar()
	_card.mostrar("Evoluir torre", PackedStringArray(["Raio: 12 para 14"]), 300, false, "Exige a 2ª era")
	assert_eq(_no("MotivoDoCard").text, "Exige a 2ª era")
	assert_true(_no("BotaoComprarTorre").disabled)


func test_no_nivel_maximo_nao_ha_botao_de_comprar() -> void:
	await _montar()
	_card.mostrar("Torre no nível máximo", PackedStringArray(["Ataque 15 por flecha", "3 flechas por disparo", "Raio 14"]), -1, false)
	assert_false(_no("BotaoComprarTorre").visible)
	assert_true(_no("BotaoFecharCard").visible)
	assert_eq(_no("TituloDoCard").text, "Torre no nível máximo")
	_construir()
	assert_true(_no("BotaoComprarTorre").visible, "volta quando há o que comprar")


func test_mostrar_abre_o_card() -> void:
	await _montar()
	_construir()
	assert_true(_card.visible)


func test_o_botao_de_comprar_emite_comprar_e_o_de_fechar_emite_fechar() -> void:
	await _montar()
	_construir()
	_no("BotaoComprarTorre").pressed.emit()
	assert_eq(_comprados, 1)
	assert_eq(_fechados, 0)
	_no("BotaoFecharCard").pressed.emit()
	assert_eq(_fechados, 1)
	assert_eq(_comprados, 1)


func test_o_card_cabe_na_largura_e_os_botoes_tem_120_de_altura() -> void:
	for largura in [1080, 1440]:
		await _montar(largura)
		_construir()
		await wait_process_frames(2)
		var rect := _card.get_global_rect()
		assert_true(Rect2(0, 0, largura, 1920).encloses(rect), "cabe em %d (%s)" % [largura, rect])
		assert_almost_eq(rect.end.y, 1920.0 - CardDaTorre.MARGEM_DE_BAIXO, 1.0, "margem de baixo")
		for nome in ["BotaoComprarTorre", "BotaoFecharCard"]:
			assert_gte(_no(nome).get_global_rect().size.y, 120.0, nome)
			assert_gte(_no(nome).get_theme_font_size("font_size"), 28, nome)
		for nome in ["TituloDoCard", "TextoDoCard", "MotivoDoCard"]:
			assert_gte(_no(nome).get_theme_font_size("font_size"), 28, nome)


func test_a_altura_do_card_nao_muda_com_o_estado() -> void:
	await _montar()
	_construir()
	await wait_process_frames(2)
	var altura := _card.get_global_rect().size.y
	var variacoes := [
		["Construir torre", PackedStringArray(["Ataque 10 por flecha", "2 flechas por disparo", "Raio 12"]), 300, false, "Falta Ouro"],
		["Evoluir torre", PackedStringArray(["Raio: 12 para 14"]), 150, true, ""],
		["Evoluir torre", PackedStringArray(["Flechas por disparo: 2 para 3"]), 300, false, "Exige a 2ª era"],
		["Torre no nível máximo", PackedStringArray(["Ataque 15 por flecha", "3 flechas por disparo", "Raio 14"]), -1, false, ""],
	]
	for v in variacoes:
		_card.mostrar(v[0], v[1], v[2], v[3], v[4])
		await wait_process_frames(2)
		assert_almost_eq(_card.get_global_rect().size.y, altura, 0.5, "%s / %s" % [v[0], v[4]])
		assert_almost_eq(_card.get_global_rect().end.y, 1920.0 - CardDaTorre.MARGEM_DE_BAIXO, 0.5)


func test_o_card_e_o_fundo_do_toque_para_nao_vazar_para_o_mapa() -> void:
	await _montar()
	assert_eq(_card.mouse_filter, Control.MOUSE_FILTER_STOP)
