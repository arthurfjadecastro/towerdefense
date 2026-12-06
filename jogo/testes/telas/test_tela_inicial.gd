extends "res://testes/apoio/base_de_tela.gd"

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


func test_titulo_cabe_inteiro_na_placa_em_todos_os_formatos():
	for altura in ALTURAS:
		var tela := await _montar(altura)
		var titulo: Label = tela.get_node("%Titulo")
		var fonte := titulo.get_theme_font("font")
		var tamanho := titulo.get_theme_font_size("font_size")
		var texto := fonte.get_string_size(titulo.text, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho)
		var conteudo := titulo.size - titulo.get_theme_stylebox("normal").get_minimum_size()
		assert_lte(texto.x, conteudo.x, "largura do título em %d" % altura)
		assert_lte(texto.y, conteudo.y, "altura do título em %d" % altura)


func test_botoes_placa_e_rodape_visiveis():
	var tela := await _montar(1920)
	for nome in ["%Placa", "%Titulo", "%BotaoJogar", "%BotaoConfiguracoes", "%BotaoCreditos", "%Rodape"]:
		assert_true(tela.get_node(nome).is_visible_in_tree(), "%s visível" % nome)


func _margens(tela: Vector2, janela: Vector2i, segura: Rect2i) -> Dictionary:
	return TelaInicial.margens_seguras(tela, janela, segura)


func test_margens_seguras_sem_recorte_usa_os_minimos():
	var tela := Vector2(1080, 2337)
	var minimos := {
		"margin_top": ceili(2337 * 0.05), "margin_bottom": ceili(2337 * 0.05),
		"margin_left": ceili(1080 * 0.06), "margin_right": ceili(1080 * 0.06),
	}
	assert_eq(_margens(tela, Vector2i(1170, 2532), Rect2i(0, 0, 1170, 2532)), minimos, "janela inteira")
	assert_eq(_margens(tela, Vector2i(1170, 2532), Rect2i()), minimos, "área vazia")


func test_margens_seguras_respeitam_o_recorte_da_camera():
	var tela := Vector2(1080, 2337)
	var janela := Vector2i(1170, 2532)
	var escala := 1170.0 / 1080.0
	var m := _margens(tela, janela, Rect2i(0, 120, 1170, 2532 - 120))
	assert_gte(float(m["margin_top"]), 120.0 / escala, "recorte de 120 px")
	assert_gte(float(m["margin_top"]), 2337 * 0.05, "mínimo de 5%")
	m = _margens(tela, janela, Rect2i(0, 200, 1170, 2532 - 200))
	assert_almost_eq(float(m["margin_top"]), 200.0 / escala, 1.5, "recorte de 200 px passa o mínimo")
	assert_eq(m["margin_bottom"], ceili(2337 * 0.05), "embaixo fica o mínimo")


func test_margens_seguras_respeitam_a_barra_de_baixo():
	var tela := Vector2(1080, 2337)
	var janela := Vector2i(1170, 2532)
	var escala := 1170.0 / 1080.0
	var m := _margens(tela, janela, Rect2i(0, 0, 1170, 2532 - 200))
	assert_almost_eq(float(m["margin_bottom"]), 200.0 / escala, 1.5, "barra de 200 px")
	assert_eq(m["margin_top"], ceili(2337 * 0.05), "em cima fica o mínimo")
