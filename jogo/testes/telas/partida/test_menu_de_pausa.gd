extends "res://testes/apoio/base_de_tela.gd"
# O menu de pausa (GDD §3.2: "um menu cobre o mapa, sem comandos"), o desistir com confirmação e a
# pausa automática quando o aparelho tira o jogo da frente.

const Fabrica := preload("res://testes/apoio/fabrica.gd")
const CENA := preload("res://telas/partida/tela_partida.tscn")
const ALTURAS := [1920, 2340, 2520, 1440]

var _vp: SubViewport


func _fase() -> FichaFase:
	var grupos: Array[FichaGrupoDeOnda] = []
	for rota in 3:
		grupos.append(Fabrica.grupo(Fabrica.inimigo(), 2, rota))
	var ondas: Array[FichaOnda] = [Fabrica.onda(grupos)]
	return Fabrica.fase_com_ondas(ondas, 10.0)


func _montar(altura := 1920) -> TelaPartida:
	_vp = SubViewport.new()
	_vp.size = Vector2i(1080, altura)
	add_child_autofree(_vp)
	var tela: TelaPartida = CENA.instantiate()
	tela.configurar_fase(_fase())
	tela.configurar_cartas(Fabrica.lista([Fabrica.infantaria(), Fabrica.arqueiro(), Fabrica.cavalaria()]))
	_vp.add_child(tela)
	tela.set_process(false)
	await wait_process_frames(2)
	return tela


func _botao(tela: TelaPartida, nome: String) -> Button:
	return tela.get_node("%" + nome)


func _menu(tela: TelaPartida) -> MenuDePausa:
	return tela.get_node("%MenuDePausa")


func _clicar(posicao: Vector2) -> void:
	await wait_process_frames(1)
	for pressionado in [true, false]:
		var evento := InputEventMouseButton.new()
		evento.button_index = MOUSE_BUTTON_LEFT
		evento.pressed = pressionado
		evento.position = posicao
		evento.global_position = posicao
		_vp.push_input(evento)
	await wait_process_frames(1)


func test_o_menu_nasce_escondido() -> void:
	var tela := await _montar()
	assert_false(_menu(tela).visible)


## A licença das vozes das tropas (CC BY-SA 3.0) exige o crédito à vista no jogo.
func test_o_menu_traz_o_credito_das_vozes_inteiro_na_tela() -> void:
	for altura in ALTURAS:
		var tela := await _montar(altura)
		_menu(tela).abrir()
		await wait_process_frames(2)
		var creditos := tela.get_node("%Creditos") as Label
		for parte in ["0 A.D.", "Wildfire Games", "CC BY-SA 3.0", "adaptadas"]:
			assert_string_contains(creditos.text, parte)
		assert_true(creditos.is_visible_in_tree())
		assert_true(Rect2(0, 0, 1080, altura).encloses(creditos.get_global_rect()), "em %d" % altura)
		assert_gte(creditos.get_global_rect().position.y, _botao(tela, "BotaoDesistir").get_global_rect().end.y)


func test_o_botao_menu_pausa_e_abre_o_menu_cobrindo_a_tela_inteira() -> void:
	for altura in ALTURAS:
		var tela := await _montar(altura)
		_botao(tela, "BotaoMenu").pressed.emit()
		await wait_process_frames(2)
		assert_eq(tela.partida.relogio.pausa, Relogio.Pausa.MENU)
		assert_true(_menu(tela).visible)
		assert_true(_menu(tela).get_global_rect().encloses(Rect2(0, 0, 1080, altura)), "cobre a tela em %d" % altura)
		assert_eq(tela.get_node("%TituloDoMenu").text, "Pausa")


func test_o_fundo_do_menu_e_opaco() -> void:
	var tela := await _montar()
	assert_eq(tela.get_node("%FundoDoMenu").color, Color(0.08, 0.08, 0.09))


func test_continuar_tira_a_pausa_e_fecha_o_menu() -> void:
	var tela := await _montar()
	_botao(tela, "BotaoMenu").pressed.emit()
	_botao(tela, "BotaoContinuar").pressed.emit()
	assert_eq(tela.partida.relogio.pausa, Relogio.Pausa.NENHUMA)
	assert_false(_menu(tela).visible)


func test_o_menu_por_cima_da_pausa_tatica_volta_para_a_pausa_tatica() -> void:
	var tela := await _montar()
	_botao(tela, "BotaoPausaTatica").pressed.emit()
	_botao(tela, "BotaoMenu").pressed.emit()
	assert_eq(tela.partida.relogio.pausa, Relogio.Pausa.MENU)
	_botao(tela, "BotaoContinuar").pressed.emit()
	assert_eq(tela.partida.relogio.pausa, Relogio.Pausa.TATICA)
	assert_false(_menu(tela).visible)
	assert_eq(tela.get_node("%Onda").text, "Pausa tática: olhe o mapa, sem dar ordens", "a marca volta à linha da onda")
	assert_eq((_botao(tela, "BotaoPausaTatica") as BotaoDeFigura).figura, BotaoDeFigura.Figura.CONTINUAR)


func test_com_o_menu_aberto_o_jogo_nao_anda() -> void:
	var tela := await _montar()
	tela.partida.chamar_primeira_onda()
	_botao(tela, "BotaoMenu").pressed.emit()
	for _i in 60:
		tela._process(1.0 / 60.0)
	assert_eq(tela.partida.relogio.passo, 0)


func test_desistir_mostra_a_confirmacao_e_nao_desiste() -> void:
	var tela := await _montar()
	_botao(tela, "BotaoMenu").pressed.emit()
	_botao(tela, "BotaoDesistir").pressed.emit()
	assert_eq(tela.partida.estado, Partida.Estado.EM_CURSO)
	assert_true(tela.get_node("%TextoDaConfirmacao").visible)
	assert_eq(tela.get_node("%TextoDaConfirmacao").text, "Desistir conta como derrota. Sair da fase?")
	assert_eq(_botao(tela, "BotaoConfirmarDesistir").text, "Sim, desistir")
	assert_eq(_botao(tela, "BotaoCancelarDesistir").text, "Não, voltar")
	assert_false(_botao(tela, "BotaoContinuar").is_visible_in_tree())
	assert_eq(tela.partida.comandos.size(), 0)


func test_nao_voltar_volta_ao_menu() -> void:
	var tela := await _montar()
	_botao(tela, "BotaoMenu").pressed.emit()
	_botao(tela, "BotaoDesistir").pressed.emit()
	_botao(tela, "BotaoCancelarDesistir").pressed.emit()
	assert_true(_botao(tela, "BotaoContinuar").is_visible_in_tree())
	assert_false(tela.get_node("%TextoDaConfirmacao").is_visible_in_tree())
	assert_eq(tela.partida.estado, Partida.Estado.EM_CURSO)
	assert_true(_menu(tela).visible)


func test_o_menu_reaberto_depois_de_cancelar_a_confirmacao_mostra_o_menu_e_nao_a_confirmacao() -> void:
	var tela := await _montar()
	_botao(tela, "BotaoMenu").pressed.emit()
	_botao(tela, "BotaoDesistir").pressed.emit()
	_botao(tela, "BotaoContinuar").pressed.emit()
	_botao(tela, "BotaoMenu").pressed.emit()
	assert_true(_botao(tela, "BotaoContinuar").is_visible_in_tree())
	assert_false(tela.get_node("%TextoDaConfirmacao").is_visible_in_tree())


func test_sim_desistir_da_a_derrota_registra_o_comando_e_fecha_o_menu() -> void:
	var tela := await _montar()
	_botao(tela, "BotaoMenu").pressed.emit()
	_botao(tela, "BotaoDesistir").pressed.emit()
	_botao(tela, "BotaoConfirmarDesistir").pressed.emit()
	assert_eq(tela.partida.estado, Partida.Estado.DERROTA)
	assert_eq(tela.partida.comandos.size(), 1)
	assert_eq(tela.partida.comandos[0].nome, &"desistir")
	assert_false(_menu(tela).visible)


func test_so_o_sim_emite_desistir_no_menu() -> void:
	var tela := await _montar()
	var menu := _menu(tela)
	watch_signals(menu)
	_botao(tela, "BotaoMenu").pressed.emit()
	_botao(tela, "BotaoDesistir").pressed.emit()
	_botao(tela, "BotaoCancelarDesistir").pressed.emit()
	assert_signal_not_emitted(menu, "desistir")
	_botao(tela, "BotaoContinuar").pressed.emit()
	assert_signal_emit_count(menu, "continuar", 1)
	assert_signal_not_emitted(menu, "desistir")


func test_com_o_menu_aberto_nenhum_botao_de_tras_responde_a_um_clique_de_verdade() -> void:
	var tela := await _montar()
	_botao(tela, "BotaoMenu").pressed.emit()
	await wait_process_frames(2)
	for nome in ["BotaoPausaTatica", "BotaoVelocidade"]:
		var centro := _botao(tela, nome).get_global_rect().get_center()
		await _clicar(centro)
	assert_eq(tela.partida.comandos.size(), 0, "nenhum toque virou comando")
	assert_false(tela.get_node("%PainelDoCastelo").visible)
	assert_eq(tela.partida.relogio.pausa, Relogio.Pausa.MENU)
	assert_eq(tela.partida.relogio.velocidade, 1)
	var sinalizador: Button = tela.get_node("%Sinalizadores").get_child(0)
	await _clicar(sinalizador.get_global_rect().get_center())
	assert_false(tela.partida.ondas.ja_comecou())
	await _clicar(tela.vista.na_tela(tela.partida.mapa.portao))
	assert_false(tela.get_node("%PainelDoCastelo").visible)


func test_perder_o_foco_com_a_partida_em_curso_abre_o_menu_e_pausa() -> void:
	var tela := await _montar()
	tela.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	assert_eq(tela.partida.relogio.pausa, Relogio.Pausa.MENU)
	assert_true(_menu(tela).visible)


func test_perder_o_foco_da_janela_abre_o_menu() -> void:
	var tela := await _montar()
	tela.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	assert_eq(tela.partida.relogio.pausa, Relogio.Pausa.MENU)
	assert_true(_menu(tela).visible)


func test_ao_voltar_o_foco_o_jogo_continua_em_pausa() -> void:
	var tela := await _montar()
	tela.partida.chamar_primeira_onda()
	tela.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	tela.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	tela.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
	for _i in 60:
		tela._process(1.0 / 60.0)
	assert_eq(tela.partida.relogio.passo, 0, "a partida não correu sozinha")
	assert_true(_menu(tela).visible)
	_botao(tela, "BotaoContinuar").pressed.emit()
	assert_eq(tela.partida.relogio.pausa, Relogio.Pausa.NENHUMA)


func test_perder_o_foco_com_a_pausa_tatica_volta_para_ela_ao_continuar() -> void:
	var tela := await _montar()
	_botao(tela, "BotaoPausaTatica").pressed.emit()
	tela.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	assert_eq(tela.partida.relogio.pausa, Relogio.Pausa.MENU)
	_botao(tela, "BotaoContinuar").pressed.emit()
	assert_eq(tela.partida.relogio.pausa, Relogio.Pausa.TATICA)


func test_perder_o_foco_com_a_partida_encerrada_nao_faz_nada() -> void:
	var tela := await _montar()
	tela.partida.desistir()
	tela.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	assert_eq(tela.partida.relogio.pausa, Relogio.Pausa.NENHUMA)
	assert_false(_menu(tela).visible)


func test_perder_o_foco_duas_vezes_nao_empilha_nada() -> void:
	var tela := await _montar()
	_botao(tela, "BotaoPausaTatica").pressed.emit()
	tela.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	tela.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	assert_eq(tela.partida.relogio.pausa, Relogio.Pausa.MENU)
	_botao(tela, "BotaoContinuar").pressed.emit()
	assert_eq(tela.partida.relogio.pausa, Relogio.Pausa.TATICA, "um Continuar só volta ao que havia")
	assert_false(_menu(tela).visible)


func test_perder_o_foco_com_a_confirmacao_aberta_nao_a_fecha() -> void:
	var tela := await _montar()
	_botao(tela, "BotaoMenu").pressed.emit()
	_botao(tela, "BotaoDesistir").pressed.emit()
	tela.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	assert_true(tela.get_node("%TextoDaConfirmacao").is_visible_in_tree())


func test_os_botoes_do_menu_tem_pelo_menos_120_de_altura_e_cabem_em_todas_as_telas() -> void:
	for altura in ALTURAS:
		var tela := await _montar(altura)
		_botao(tela, "BotaoMenu").pressed.emit()
		await wait_process_frames(2)
		var visivel := Rect2(0, 0, 1080, altura)
		for nome in ["BotaoContinuar", "BotaoDesistir"]:
			var rect := _botao(tela, nome).get_global_rect()
			assert_gte(rect.size.y, 120.0, "%s em %d" % [nome, altura])
			assert_true(visivel.encloses(rect), "%s cabe em %d" % [nome, altura])
		_botao(tela, "BotaoDesistir").pressed.emit()
		await wait_process_frames(2)
		for nome in ["BotaoConfirmarDesistir", "BotaoCancelarDesistir"]:
			var rect := _botao(tela, nome).get_global_rect()
			assert_gte(rect.size.y, 120.0, "%s em %d" % [nome, altura])
			assert_true(visivel.encloses(rect), "%s cabe em %d" % [nome, altura])
		var texto: Rect2 = tela.get_node("%TextoDaConfirmacao").get_global_rect()
		assert_true(visivel.encloses(texto), "o texto da confirmação cabe em %d (%s)" % [altura, texto])


## No navegador o Godot só avisa a perda de foco do canvas; a aba escondida chega pelo evento
## `visibilitychange` da página, que a ligação das pausas ouve (só no export web).
func test_a_aba_escondida_pausa_pelo_menu() -> void:
	var tela := await _montar()
	tela.partida.chamar_primeira_onda()
	tela._pausas.ao_mudar_a_visibilidade(true)
	assert_eq(tela.partida.relogio.pausa, Relogio.Pausa.MENU)
	assert_true(_menu(tela).visible)


func test_a_aba_que_volta_a_ficar_visivel_nao_tira_a_pausa() -> void:
	var tela := await _montar()
	tela._pausas.ao_mudar_a_visibilidade(true)
	tela._pausas.ao_mudar_a_visibilidade(false)
	assert_eq(tela.partida.relogio.pausa, Relogio.Pausa.MENU, "continua em pausa até o jogador tocar em Continuar")
	assert_true(_menu(tela).visible)


func test_a_aba_visivel_sozinha_nao_pausa() -> void:
	var tela := await _montar()
	tela._pausas.ao_mudar_a_visibilidade(false)
	assert_eq(tela.partida.relogio.pausa, Relogio.Pausa.NENHUMA)


func test_fora_do_navegador_ouvir_a_aba_nao_faz_nada() -> void:
	var tela := await _montar()
	var pausas: LigacaoDasPausas = tela._pausas
	pausas.ouvir_a_aba_do_navegador()
	assert_null(pausas._escuta)
	pausas.parar_de_ouvir_a_aba_do_navegador()
	assert_null(pausas._escuta)
	assert_eq(tela.partida.relogio.pausa, Relogio.Pausa.NENHUMA)
	tela.get_parent().remove_child(tela)
	tela.free()
	assert_engine_error_count(0)
