extends "res://testes/apoio/base_de_tela.gd"

const Fabrica := preload("res://testes/apoio/fabrica.gd")
const MapaDaPraia := preload("res://testes/apoio/mapa_da_praia.gd")
const CENA := preload("res://telas/partida/tela_partida.tscn")
const ALTURAS := [1920, 2340, 2520, 1440]


## Uma onda com grupos nas três rotas: os três sinalizadores aparecem.
func _fase() -> FichaFase:
	var grupos: Array[FichaGrupoDeOnda] = []
	for rota in 3:
		grupos.append(Fabrica.grupo(Fabrica.inimigo(), 2, rota, 0.0, 1.0))
	var ondas: Array[FichaOnda] = [Fabrica.onda(grupos)]
	return Fabrica.fase_com_ondas(ondas, 10.0)


var _vp: SubViewport


func _montar(altura := 1920, mapa_da_praia := false) -> TelaPartida:
	var vp := SubViewport.new()
	_vp = vp
	vp.size = Vector2i(1080, altura)
	add_child_autofree(vp)
	var tela: TelaPartida = CENA.instantiate()
	tela.configurar_fase(MapaDaPraia.aplicar(_fase()) if mapa_da_praia else _fase())
	vp.add_child(tela)
	tela.set_process(false)
	await wait_process_frames(2)
	return tela


func _nomes_dos_comandos(tela: TelaPartida) -> Array[StringName]:
	var nomes: Array[StringName] = []
	for comando in tela.partida.comandos:
		nomes.append(comando.nome)
	return nomes


## Um clique de verdade, entregue pelo viewport (passa pela escolha de quem recebe o toque).
func _clicar(posicao: Vector2) -> void:
	# Um quadro antes, para o layout de quem acabou de aparecer (a faixa do modo) assentar.
	await wait_process_frames(1)
	for pressionado in [true, false]:
		var evento := InputEventMouseButton.new()
		evento.button_index = MOUSE_BUTTON_LEFT
		evento.pressed = pressionado
		evento.position = posicao
		evento.global_position = posicao
		_vp.push_input(evento)
	await wait_process_frames(1)


func _movimentos(tela: TelaPartida) -> int:
	return _nomes_dos_comandos(tela).count(&"mover_bandeira")


func _entrar_no_modo_bandeira(tela: TelaPartida) -> void:
	tela.get_node("%BotaoBandeira").pressed.emit()


## No mapa do jogo, com as rotas começando no mar (#199: o mapa fica preso embaixo).
func test_ao_entrar_o_modo_e_normal_e_a_barra_de_acoes_cabe_em_toda_altura() -> void:
	for altura in ALTURAS:
		var tela := await _montar(altura, true)
		assert_eq(tela.modo, TelaPartida.Modo.NORMAL)
		assert_false(tela.get_node("%FaixaDoModo").visible)
		var barra: Control = tela.get_node("%BarraDeAcoes")
		assert_true(barra.visible)
		var visivel := Rect2(0, 0, 1080, altura)
		var topo: Rect2 = tela.get_node("%BarraDoTopo").get_global_rect()
		for nome in ["%BotaoBandeira", "%BotaoCastelo"]:
			var rect: Rect2 = tela.get_node(nome).get_global_rect()
			assert_gte(rect.size.x, 120.0, "%s largo em %d" % [nome, altura])
			assert_gte(rect.size.y, 120.0, "%s alto em %d" % [nome, altura])
			assert_true(visivel.encloses(rect), "%s dentro da tela em %d (%s)" % [nome, altura, rect])
			assert_false(rect.intersects(topo), "%s fora da barra do topo em %d" % [nome, altura])
			for sinalizador: Button in tela.get_node("%Sinalizadores").get_children():
				assert_false(rect.intersects(sinalizador.get_global_rect()),
						"%s fora de %s em %d" % [nome, sinalizador.name, altura])


func test_botao_bandeira_entra_no_modo_e_mostra_a_faixa() -> void:
	var tela := await _montar()
	_entrar_no_modo_bandeira(tela)
	assert_eq(tela.modo, TelaPartida.Modo.BANDEIRA)
	assert_true(tela.get_node("%FaixaDoModo").visible)
	assert_eq(tela.get_node("%TextoDoModo").text, "Toque no mapa para mover a bandeira")
	assert_gte(tela.get_node("%BotaoCancelarModo").get_global_rect().size.y, 120.0)


func test_entrar_no_modo_fecha_o_painel_da_onda() -> void:
	var tela := await _montar()
	tela.tocar_sinalizador(0, 1000)
	assert_true(tela.get_node("%PainelDaOnda").visible)
	_entrar_no_modo_bandeira(tela)
	assert_false(tela.get_node("%PainelDaOnda").visible)


func test_toque_no_chao_move_a_bandeira_uma_vez_e_o_modo_acaba() -> void:
	var tela := await _montar()
	_entrar_no_modo_bandeira(tela)
	tela.tocar_no_mapa(tela.vista.na_tela(Vector2(2, -15)))
	assert_eq(tela.partida.bandeira.rota, 0)
	assert_almost_eq(tela.partida.bandeira.s, 10.0, 0.01)
	assert_eq(_nomes_dos_comandos(tela), [&"mover_bandeira"] as Array[StringName])
	assert_eq(tela.modo, TelaPartida.Modo.NORMAL)
	assert_false(tela.get_node("%FaixaDoModo").visible)


func test_toque_fora_do_chao_nao_faz_nada_e_o_modo_continua() -> void:
	var tela := await _montar()
	_entrar_no_modo_bandeira(tela)
	var ceu := Vector2(540, -5000)
	assert_false(tela.vista.toca_o_chao(ceu))
	tela.tocar_no_mapa(ceu)
	assert_eq(tela.partida.comandos.size(), 0)
	assert_eq(tela.modo, TelaPartida.Modo.BANDEIRA)
	assert_true(tela.get_node("%FaixaDoModo").visible)


func test_cancelar_sai_do_modo_sem_mover() -> void:
	var tela := await _montar()
	_entrar_no_modo_bandeira(tela)
	tela.get_node("%BotaoCancelarModo").pressed.emit()
	assert_eq(tela.modo, TelaPartida.Modo.NORMAL)
	assert_eq(tela.partida.comandos.size(), 0)
	assert_false(tela.get_node("%FaixaDoModo").visible)


func test_no_modo_normal_o_toque_no_mapa_nao_faz_nada() -> void:
	var tela := await _montar()
	for ponto in [Vector2(540, 900), tela.vista.na_tela(Vector2(2, -15)), Vector2(540, -5000)]:
		tela.tocar_no_mapa(ponto)
	assert_eq(tela.partida.comandos.size(), 0)
	assert_eq(tela.modo, TelaPartida.Modo.NORMAL)


func test_em_pausa_tatica_a_partida_recusa_e_o_modo_volta_ao_normal() -> void:
	var tela := await _montar()
	var antes := tela.partida.bandeira.copia()
	tela.partida.relogio.pausar_tatica()
	_entrar_no_modo_bandeira(tela)
	tela.tocar_no_mapa(tela.vista.na_tela(Vector2(2, -15)))
	assert_eq(tela.partida.bandeira.rota, antes.rota)
	assert_eq(tela.partida.bandeira.ponto, antes.ponto)
	assert_eq(tela.partida.comandos.size(), 0)
	assert_eq(tela.modo, TelaPartida.Modo.NORMAL)


func test_tropa_comprada_pela_partida_aparece_no_desenho() -> void:
	var tela := await _montar()
	var comida := tela.partida.economia.comida
	tela.partida.comprar_preset(0)
	assert_eq(tela.partida.tropas.em_campo.size(), 1)
	assert_lt(tela.partida.economia.comida, comida)
	tela._process(0.05)
	assert_eq(tela.desenho_de_tropas.pecas_visiveis(), tela.partida.tropas.em_campo[0].unidades.size())
	assert_eq(tela.desenho_de_tropas.numeros_visiveis(), PackedStringArray(["1"]))


func test_um_clique_de_verdade_no_modo_bandeira_move_a_bandeira() -> void:
	var tela := await _montar()
	_entrar_no_modo_bandeira(tela)
	var clique := InputEventMouseButton.new()
	clique.button_index = MOUSE_BUTTON_LEFT
	clique.pressed = true
	clique.position = tela.vista.na_tela(Vector2(2, -15))
	tela._gui_input(clique)
	assert_almost_eq(tela.partida.bandeira.s, 10.0, 0.01)
	assert_eq(tela.modo, TelaPartida.Modo.NORMAL)


func test_so_o_clique_esquerdo_pressionado_conta() -> void:
	var tela := await _montar()
	_entrar_no_modo_bandeira(tela)
	var solto := InputEventMouseButton.new()
	solto.button_index = MOUSE_BUTTON_LEFT
	solto.pressed = false
	solto.position = tela.vista.na_tela(Vector2(2, -15))
	tela._gui_input(solto)
	var direito := InputEventMouseButton.new()
	direito.button_index = MOUSE_BUTTON_RIGHT
	direito.pressed = true
	direito.position = solto.position
	tela._gui_input(direito)
	assert_eq(tela.partida.comandos.size(), 0)
	assert_eq(tela.modo, TelaPartida.Modo.BANDEIRA)


func test_a_raiz_recebe_o_toque_e_os_conteineres_vazios_nao_engolem() -> void:
	var tela := await _montar()
	assert_eq(tela.mouse_filter, Control.MOUSE_FILTER_STOP)
	for nome in ["BarraDoTopo", "Sinalizadores", "BarraDeAcoes"]:
		assert_ne(tela.find_child(nome, true, false).mouse_filter, Control.MOUSE_FILTER_STOP, nome)
	# O menu e o resultado engolem o toque de propósito, mas só enquanto estão à vista.
	for nome in ["MenuDePausa", "TelaDeResultado"]:
		assert_false(tela.get_node("%" + nome).visible, "%s escondido não toma o toque" % nome)


func test_partida_encerrada_esconde_a_barra_de_acoes_e_sai_do_modo() -> void:
	var tela := await _montar()
	_entrar_no_modo_bandeira(tela)
	tela.partida.desistir()
	tela._process(0.0)
	assert_false(tela.get_node("%BarraDeAcoes").visible)
	assert_false(tela.get_node("%FaixaDoModo").visible)
	assert_eq(tela.modo, TelaPartida.Modo.NORMAL)


func test_clique_pelo_viewport_no_chao_move_a_bandeira() -> void:
	var tela := await _montar()
	_entrar_no_modo_bandeira(tela)
	await _clicar(tela.vista.na_tela(Vector2(2, -15)))
	assert_eq(_movimentos(tela), 1)
	assert_eq(tela.modo, TelaPartida.Modo.NORMAL)


func test_clique_pelo_viewport_em_cima_dos_botoes_nao_move_a_bandeira() -> void:
	for nome in ["%BotaoBandeira", "%BotaoCastelo"]:
		var tela := await _montar()
		_entrar_no_modo_bandeira(tela)
		await _clicar(tela.get_node(nome).get_global_rect().get_center())
		assert_eq(_movimentos(tela), 0, "%s não vaza o toque para o mapa" % nome)


func test_clique_pelo_viewport_no_sinalizador_nao_move_a_bandeira() -> void:
	var tela := await _montar()
	_entrar_no_modo_bandeira(tela)
	var sinalizador: Button = tela.get_node("%Sinalizadores").get_child(0)
	await _clicar(sinalizador.get_global_rect().get_center())
	assert_eq(_movimentos(tela), 0)


func test_clique_pelo_viewport_no_painel_da_onda_aberto_nao_move_a_bandeira() -> void:
	var tela := await _montar()
	tela.tocar_sinalizador(0, 1000)
	var painel: Control = tela.get_node("%PainelDaOnda")
	assert_true(painel.visible)
	await _clicar(tela.get_node("%TextoDaOnda").get_global_rect().get_center())
	assert_eq(_movimentos(tela), 0)
	assert_true(painel.visible, "#200: o toque dentro do painel não é toque fora, não fecha")


func test_toque_de_tela_entregue_direto_nao_conta_duas_vezes() -> void:
	var tela := await _montar()
	_entrar_no_modo_bandeira(tela)
	var toque := InputEventScreenTouch.new()
	toque.pressed = true
	toque.position = tela.vista.na_tela(Vector2(2, -15))
	tela._gui_input(toque)
	assert_eq(tela.partida.comandos.size(), 0)
	assert_eq(tela.modo, TelaPartida.Modo.BANDEIRA)


func test_tocar_num_sinalizador_sai_do_modo_bandeira_sem_mover() -> void:
	var tela := await _montar()
	_entrar_no_modo_bandeira(tela)
	tela.tocar_sinalizador(0, 1000)
	assert_eq(tela.modo, TelaPartida.Modo.NORMAL)
	assert_false(tela.get_node("%FaixaDoModo").visible)
	assert_true(tela.get_node("%PainelDaOnda").visible)
	assert_eq(_movimentos(tela), 0)


func test_toque_duplo_no_sinalizador_tambem_sai_do_modo() -> void:
	var tela := await _montar()
	_entrar_no_modo_bandeira(tela)
	tela.tocar_sinalizador(0, 1000)
	_entrar_no_modo_bandeira(tela)
	tela.tocar_sinalizador(0, 1200)
	assert_eq(tela.modo, TelaPartida.Modo.NORMAL)
	assert_eq(_movimentos(tela), 0)


func test_toque_no_escuro_ao_lado_do_mapa_nao_move_e_o_modo_continua() -> void:
	var tela := await _montar()
	_entrar_no_modo_bandeira(tela)
	var longe := tela.vista.na_tela(Vector2(-30, -30)) + Vector2(-200, 0)
	assert_false(tela.vista.toca_o_chao(longe))
	tela.tocar_no_mapa(longe)
	assert_eq(_movimentos(tela), 0)
	assert_eq(tela.modo, TelaPartida.Modo.BANDEIRA)


func test_toque_sobre_o_texto_da_barra_do_topo_nao_move_e_o_modo_continua() -> void:
	var tela := await _montar()
	_entrar_no_modo_bandeira(tela)
	await _clicar(tela.get_node("%Vidas").get_global_rect().get_center())
	await _clicar(tela.get_node("%Onda").get_global_rect().get_center())
	assert_eq(_movimentos(tela), 0)
	assert_eq(tela.modo, TelaPartida.Modo.BANDEIRA)
