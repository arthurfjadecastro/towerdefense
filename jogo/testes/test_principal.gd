extends GutTest


func test_abre_na_tela_inicial() -> void:
	var p: Principal = add_child_autofree(load("res://principal.tscn").instantiate())
	assert_true(p.tela_atual is TelaInicial)


func test_jogar_abre_a_partida_e_voltar_retorna() -> void:
	var p: Principal = add_child_autofree(load("res://principal.tscn").instantiate())
	p.tela_atual.get_node("%BotaoJogar").pressed.emit()
	assert_true(p.tela_atual is TelaPartida)
	p.tela_atual.get_node("%BotaoVoltar").pressed.emit()
	assert_true(p.tela_atual is TelaInicial)


func test_a_partida_aberta_recebe_o_caminho_dos_presets_guardados() -> void:
	var p: Principal = add_child_autofree(load("res://principal.tscn").instantiate())
	p.tela_atual.get_node("%BotaoJogar").pressed.emit()
	assert_eq((p.tela_atual as TelaPartida).caminho_dos_presets, PresetsDoJogador.CAMINHO_PADRAO)


func test_toque_duplo_nao_empilha_telas() -> void:
	var p: Principal = add_child_autofree(load("res://principal.tscn").instantiate())
	var creditos: Button = p.tela_atual.get_node("%BotaoCreditos")
	creditos.pressed.emit()
	var em_breve := p.tela_atual
	creditos.pressed.emit()
	assert_same(p.tela_atual, em_breve, "o segundo toque, no botão da tela velha, não troca de tela")
	await wait_physics_frames(2)
	var telas := p.get_children().filter(func(c: Node) -> bool: return c is EmBreve or c is TelaInicial)
	assert_eq(telas.size(), 1)
	assert_true(p.tela_atual is EmBreve)


func test_cena_principal_do_projeto() -> void:
	assert_eq(ProjectSettings.get_setting("application/run/main_scene"), "res://principal.tscn")


func test_configuracoes_abre_em_breve_e_voltar_retorna() -> void:
	var p: Principal = add_child_autofree(load("res://principal.tscn").instantiate())
	p.tela_atual.get_node("%BotaoConfiguracoes").pressed.emit()
	assert_true(p.tela_atual is EmBreve)
	assert_eq(p.tela_atual.get_node("%Titulo").text, "Configurações · Em breve")
	p.tela_atual.get_node("%BotaoVoltar").pressed.emit()
	assert_true(p.tela_atual is TelaInicial)


func test_creditos_abre_em_breve_e_voltar_retorna() -> void:
	var p: Principal = add_child_autofree(load("res://principal.tscn").instantiate())
	p.tela_atual.get_node("%BotaoCreditos").pressed.emit()
	assert_true(p.tela_atual is EmBreve)
	assert_eq(p.tela_atual.get_node("%Titulo").text, "Créditos · Em breve")
	p.tela_atual.get_node("%BotaoVoltar").pressed.emit()
	assert_true(p.tela_atual is TelaInicial)
