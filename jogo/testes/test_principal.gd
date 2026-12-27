extends "res://testes/apoio/base_de_tela.gd"

const ToqueDireto := preload("res://testes/apoio/toque_direto.gd")
const MontagemPelaTela := preload("res://testes/apoio/montagem_pela_tela.gd")


func test_abre_na_tela_inicial() -> void:
	var p: Principal = add_child_autofree(load("res://principal.tscn").instantiate())
	assert_true(p.tela_atual is TelaInicial)


func test_jogar_abre_a_partida_e_voltar_retorna() -> void:
	var p: Principal = add_child_autofree(load("res://principal.tscn").instantiate())
	p.caminho_do_registro = ""
	p.caminho_do_som = ""
	p.tela_atual.get_node("%BotaoJogar").pressed.emit()
	assert_true(p.tela_atual is TelaPartida)
	var tela: TelaPartida = p.tela_atual
	tela.get_node("%BotaoMenu").pressed.emit()
	tela.get_node("%BotaoDesistir").pressed.emit()
	tela.get_node("%BotaoConfirmarDesistir").pressed.emit()
	tela.get_node("%BotaoVoltarDoResultado").pressed.emit()
	assert_true(p.tela_atual is TelaInicial)


## Os presets saíram do painel no #203 (pedido #221): a partida não lê nem grava o arquivo deles.
func test_a_partida_nao_le_nem_grava_os_presets_do_aparelho() -> void:
	var existia := FileAccess.file_exists(PresetsDoJogador.CAMINHO_PADRAO)
	var modificado := FileAccess.get_modified_time(PresetsDoJogador.CAMINHO_PADRAO) if existia else 0
	var p: Principal = add_child_autofree(load("res://principal.tscn").instantiate())
	assert_false("caminho_dos_presets" in p)
	p.caminho_do_registro = ""
	p.caminho_do_som = ""
	p.tela_atual.get_node("%BotaoJogar").pressed.emit()
	var tela: TelaPartida = p.tela_atual
	assert_false("caminho_dos_presets" in tela)
	ToqueDireto.tocar_no_castelo(tela)
	assert_true(tela.get_node("%PainelDoCastelo").visible)
	MontagemPelaTela.montar_e_comprar(tela, [0, 0])
	# Mudou em 16/12/2026, pedido do John (#277): o herói já está em campo na praia; antes contava as
	# tropas em campo (1), depois conta as compradas (1).
	assert_eq(tela.partida.registro.tropas_compradas, 1)
	assert_eq(FileAccess.file_exists(PresetsDoJogador.CAMINHO_PADRAO), existia)
	if existia:
		assert_eq(FileAccess.get_modified_time(PresetsDoJogador.CAMINHO_PADRAO), modificado)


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


func test_o_registro_vai_para_o_aparelho_e_a_partida_aberta_recebe_o_caminho() -> void:
	var p: Principal = add_child_autofree(load("res://principal.tscn").instantiate())
	assert_eq(p.caminho_do_registro, RegistroNaTela.CAMINHO_PADRAO)
	p.caminho_do_registro = "user://teste_principal_registro_que_nao_existe.txt"
	p.caminho_do_som = ""
	p.tela_atual.get_node("%BotaoJogar").pressed.emit()
	assert_eq((p.tela_atual as TelaPartida).caminho_do_registro, "user://teste_principal_registro_que_nao_existe.txt")
