extends "res://testes/apoio/base_de_tela.gd"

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



# --- A escolha do tipo de torre (#275) ---


func test_sem_tipos_a_linha_da_escolha_nao_aparece() -> void:
	await _montar()
	_construir()
	_card.mostrar_tipos(PackedStringArray(), -1)
	assert_false(_no("EscolhaDaTorre").visible)


func test_com_dois_tipos_mostra_um_botao_por_tipo_e_o_escolhido_aceso() -> void:
	await _montar()
	_construir()
	_card.mostrar_tipos(PackedStringArray(["Torre de flechas · 300", "Catapulta · 450"]), 1)
	assert_true(_no("EscolhaDaTorre").visible)
	assert_eq((_no("BotaoTipoDaTorre0") as Button).text, "Torre de flechas · 300")
	assert_eq((_no("BotaoTipoDaTorre1") as Button).text, "Catapulta · 450")
	assert_false((_no("BotaoTipoDaTorre0") as Button).button_pressed)
	assert_true((_no("BotaoTipoDaTorre1") as Button).button_pressed)


func test_tocar_num_tipo_avisa_qual() -> void:
	await _montar()
	_construir()
	var escolhidos: Array[int] = []
	_card.escolher_tipo.connect(func(indice: int) -> void: escolhidos.append(indice))
	_card.mostrar_tipos(PackedStringArray(["Torre de flechas · 300", "Catapulta · 450"]), 0)
	(_no("BotaoTipoDaTorre1") as Button).pressed.emit()
	assert_eq(escolhidos, [1] as Array[int])


func test_os_botoes_da_escolha_tem_120_de_altura() -> void:
	await _montar()
	_construir()
	_card.mostrar_tipos(PackedStringArray(["Torre de flechas · 300", "Catapulta · 450"]), 0)
	await wait_process_frames(2)
	for nome in ["BotaoTipoDaTorre0", "BotaoTipoDaTorre1"]:
		assert_gte(_no(nome).get_global_rect().size.y, 120.0, nome)
		assert_gte(_no(nome).get_theme_font_size("font_size"), 28, nome)


func test_com_a_escolha_a_altura_nao_muda_entre_construir_e_evoluir() -> void:
	# Na torre construída a linha da escolha fica invisível, mas guarda o lugar: o card não pula.
	await _montar()
	_construir()
	_card.mostrar_tipos(PackedStringArray(["Torre de flechas · 300", "Catapulta · 450"]), 0)
	await wait_process_frames(2)
	var altura := _card.get_global_rect().size.y
	_card.mostrar("Evoluir catapulta", PackedStringArray(["Raio: 10,5 para 11,25"]), 225, true)
	_card.mostrar_tipos(PackedStringArray(["Torre de flechas · 300", "Catapulta · 450"]), -1)
	await wait_process_frames(2)
	assert_almost_eq(_card.get_global_rect().size.y, altura, 0.5)
	assert_eq(_no("EscolhaDaTorre").modulate.a, 0.0, "invisível")
	assert_true((_no("BotaoTipoDaTorre0") as Button).disabled, "não responde ao toque")


func test_o_tipo_escolhido_tem_o_fundo_dourado() -> void:
	await _montar()
	_construir()
	_card.mostrar_tipos(PackedStringArray(["Torre de flechas · 300", "Catapulta · 450"]), 1)
	var aceso := (_no("BotaoTipoDaTorre1") as Button).get_theme_stylebox(&"pressed") as StyleBoxFlat
	assert_eq(aceso.bg_color, CardDaTorre.COR_DO_TIPO_ESCOLHIDO)
