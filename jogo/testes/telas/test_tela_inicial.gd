extends GutTest

const ALTURAS := [1920, 2340, 2520, 1440]  # 9:16, 9:19,5, 9:21 e 3:4 (rede de segurança)
const CENA := preload("res://telas/tela_inicial/tela_inicial.tscn")


func _montar(altura: int) -> TelaInicial:
	var vp := SubViewport.new()
	vp.size = Vector2i(1080, altura)
	add_child_autofree(vp)
	var tela: TelaInicial = CENA.instantiate()
	vp.add_child(tela)
	await wait_process_frames(2)
	return tela


func test_elementos_dentro_da_area_visivel_em_todos_os_formatos():
	for altura in ALTURAS:
		var tela := await _montar(altura)
		var visivel := Rect2(0, 0, 1080, altura)
		for no in [tela.get_node("%Placa"), tela.get_node("%BotaoJogar"),
				tela.get_node("%BotaoConfiguracoes"), tela.get_node("%BotaoCreditos"),
				tela.get_node("%Rodape")]:
			assert_true(visivel.encloses(no.get_global_rect()), "%s cabe em %d" % [no.name, altura])
		assert_lte(tela.get_node("%Placa").get_global_rect().end.y,
				tela.get_node("%BotaoJogar").get_global_rect().position.y,
				"Placa acima de Jogar em %d" % altura)


func test_margem_de_seguranca_no_topo_e_no_rodape():
	for altura in ALTURAS:
		var tela := await _montar(altura)
		assert_gte(tela.get_node("%Placa").get_global_rect().position.y, altura * 0.05)
		assert_lte(tela.get_node("%Rodape").get_global_rect().end.y, altura * 0.95)


func test_botoes_nao_se_sobrepoem_e_sao_grandes():
	var tela := await _montar(1920)
	var j: Rect2 = tela.get_node("%BotaoJogar").get_global_rect()
	var c: Rect2 = tela.get_node("%BotaoConfiguracoes").get_global_rect()
	var r: Rect2 = tela.get_node("%BotaoCreditos").get_global_rect()
	assert_false(j.intersects(c)); assert_false(c.intersects(r))
	assert_gte(c.size.y, 120.0); assert_gt(j.size.y, c.size.y)


func test_fundo_cobre_a_tela():
	var tela := await _montar(2520)
	assert_true(tela.get_node("%Fundo").get_global_rect().encloses(Rect2(0, 0, 1080, 2520)))
	assert_eq(tela.get_node("%Fundo").stretch_mode, TextureRect.STRETCH_KEEP_ASPECT_COVERED)


func test_textos():
	var tela := await _montar(1920)
	assert_string_contains(tela.get_node("%Placa").find_children("*", "Label")[0].text, "Tower Defense Tactics")
	assert_eq(tela.get_node("%BotaoJogar").text, "Jogar")
	assert_eq(tela.get_node("%BotaoConfiguracoes").text, "Configurações")
	assert_eq(tela.get_node("%BotaoCreditos").text, "Créditos")
	assert_eq(tela.get_node("%Rodape").text, "v0.1.0 · dev")


func test_cada_botao_emite_sua_opcao():
	var tela := await _montar(1920)
	watch_signals(tela)
	tela.get_node("%BotaoJogar").pressed.emit()
	assert_signal_emitted_with_parameters(tela, "opcao_escolhida", ["Jogar"])
	tela.get_node("%BotaoCreditos").pressed.emit()
	assert_signal_emitted_with_parameters(tela, "opcao_escolhida", ["Créditos"])


func test_placa_cobre_o_logo_da_arte_em_todos_os_formatos():
	for altura in ALTURAS:
		var tela := await _montar(altura)
		var placa: Rect2 = tela.get_node("%Placa").get_global_rect()
		var logo := TelaInicial.retangulo_do_logo(Vector2(1080, altura), tela.get_node("%Fundo").texture.get_size())
		assert_lte(absf(placa.get_center().y - logo.get_center().y), 5.0, "centro vertical em %d" % altura)
		assert_gte(placa.size.y, logo.size.y * 0.95, "altura em %d" % altura)
