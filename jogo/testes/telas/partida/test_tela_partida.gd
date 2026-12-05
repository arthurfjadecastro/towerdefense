extends GutTest

const Fabrica := preload("res://testes/apoio/fabrica.gd")
const CENA := preload("res://telas/partida/tela_partida.tscn")
const ALTURAS := [1920, 2340, 2520, 1440]

var _vp: SubViewport


func _fase_de_uma_onda(vidas := 20) -> FichaFase:
	var grupos: Array[FichaGrupoDeOnda] = [Fabrica.grupo(Fabrica.inimigo(), 2, 0)]
	var ondas: Array[FichaOnda] = [Fabrica.onda(grupos)]
	var fase := Fabrica.fase_com_ondas(ondas, 10.0)
	fase.vidas = vidas
	return fase


func _montar(altura := 1920, fase: FichaFase = null, carga := 0) -> TelaPartida:
	_vp = SubViewport.new()
	_vp.size = Vector2i(1080, altura)
	add_child_autofree(_vp)
	var tela: TelaPartida = CENA.instantiate()
	if fase != null:
		tela.configurar_fase(fase)
	tela.carga = carga
	_vp.add_child(tela)
	await wait_process_frames(1)
	return tela


func _avancar_ate_o_fim(tela: TelaPartida, limite := 5000) -> void:
	var n := 0
	while tela.partida.estado == Partida.Estado.EM_CURSO and n < limite:
		tela.partida.avancar_passo()
		n += 1


func test_ao_entrar_a_partida_comeca_com_a_primeira_onda_chamada() -> void:
	var tela := await _montar(1920, _fase_de_uma_onda())
	assert_eq(tela.get_node("%Vidas").text, "Vidas 20")
	assert_false(tela.get_node("%PainelFim").visible)
	assert_eq(tela.partida.estado, Partida.Estado.EM_CURSO)
	assert_true(tela.partida.ondas.ja_comecou())


func test_o_desenho_mostra_o_inimigo_que_entrou() -> void:
	var tela := await _montar(1920, _fase_de_uma_onda())
	for _i in 5:
		tela.partida.avancar_passo()
	await wait_process_frames(1)
	assert_eq(tela.desenho.instancias_visiveis(FichaUnidade.Linha.INFANTARIA), 1)


func test_derrota_mostra_o_painel_e_zera_as_vidas() -> void:
	var tela := await _montar(1920, _fase_de_uma_onda())
	tela.partida.vidas = 1
	_avancar_ate_o_fim(tela)
	await wait_process_frames(1)
	assert_true(tela.get_node("%PainelFim").visible)
	assert_eq(tela.get_node("%TextoFim").text, "Derrota")
	assert_eq(tela.get_node("%Vidas").text, "Vidas 0")


func test_vitoria_mostra_o_painel() -> void:
	var tela := await _montar(1920, _fase_de_uma_onda(20))
	_avancar_ate_o_fim(tela)
	await wait_process_frames(1)
	assert_eq(tela.partida.estado, Partida.Estado.VITORIA)
	assert_true(tela.get_node("%PainelFim").visible)
	assert_eq(tela.get_node("%TextoFim").text, "Vitória")
	assert_eq(tela.get_node("%Vidas").text, "Vidas 18")


func test_depois_do_fim_a_tela_para_de_avancar() -> void:
	var tela := await _montar(1920, _fase_de_uma_onda())
	_avancar_ate_o_fim(tela)
	await wait_process_frames(1)
	var passo := tela.partida.relogio.passo
	await wait_process_frames(3)
	assert_eq(tela.partida.relogio.passo, passo)
	assert_false(tela.is_processing())


func test_os_dois_botoes_voltar_emitem_o_sinal() -> void:
	var tela := await _montar(1920, _fase_de_uma_onda())
	watch_signals(tela)
	tela.get_node("%BotaoVoltar").pressed.emit()
	assert_signal_emit_count(tela, "voltar", 1)
	tela.get_node("%BotaoVoltarFim").pressed.emit()
	assert_signal_emit_count(tela, "voltar", 2)


func test_voltar_nao_desiste_da_partida() -> void:
	var tela := await _montar(1920, _fase_de_uma_onda())
	tela.get_node("%BotaoVoltar").pressed.emit()
	assert_eq(tela.partida.estado, Partida.Estado.EM_CURSO)


func test_barra_e_painel_de_fim_cabem_na_tela_em_todos_os_formatos() -> void:
	for altura in ALTURAS:
		var tela := await _montar(altura, _fase_de_uma_onda())
		_avancar_ate_o_fim(tela)
		await wait_process_frames(2)
		var visivel := Rect2(0, 0, 1080, altura)
		for no in [tela.get_node("%BarraDoTopo"), tela.get_node("%PainelFim"), tela.get_node("%BotaoVoltarFim")]:
			assert_true(visivel.encloses(no.get_global_rect()), "%s cabe em %d (%s)" % [no.name, altura, no.get_global_rect()])
		assert_gte(tela.get_node("%BotaoVoltar").get_global_rect().size.y, 120.0)
		assert_gte(tela.get_node("%BotaoVoltarFim").get_global_rect().size.y, 120.0)
		assert_gte(tela.get_node("%Vidas").get_global_rect().position.y, 72.0, "margem do recorte em %d" % altura)


func test_o_mapa_inteiro_aparece_abaixo_da_barra_e_acima_da_margem_de_baixo() -> void:
	for altura in ALTURAS:
		var tela := await _montar(altura, _fase_de_uma_onda())
		await wait_process_frames(1)
		var barra: Rect2 = tela.get_node("%BarraDoTopo").get_global_rect()
		var area := Rect2(0, barra.end.y, 1080, altura - barra.end.y - 96)
		for p in tela.vista.pontos_de_enquadramento():
			assert_true(area.grow(1.0).has_point(tela.vista.camera.unproject_position(p)), "%s na área em %d" % [p, altura])


func test_tela_nova_com_fase_do_catalogo_por_padrao() -> void:
	var tela := await _montar(1920)
	assert_eq(tela.partida.fase.id, &"praia_de_troia")
	assert_eq(tela.get_node("%Vidas").text, "Vidas %d" % tela.partida.fase.vidas)


func test_modo_de_carga_mantem_os_inimigos_em_campo() -> void:
	var tela := await _montar(1920, Fabrica.fase_de_teste(), 50)
	await wait_process_frames(3)
	assert_eq(tela.partida.inimigos.size(), 50)
	assert_true(tela.get_node("%Medidas").visible)
	assert_string_contains(tela.get_node("%Medidas").text, "50 inimigos")
	for _i in 2000:
		tela.partida.avancar_passo()
	assert_eq(tela.partida.estado, Partida.Estado.EM_CURSO)


func test_modo_de_carga_repoe_quem_chegou_ao_castelo() -> void:
	var tela := await _montar(1920, Fabrica.fase_de_teste(), 30)
	await wait_process_frames(3)
	for _i in 1500:
		tela.partida.avancar_passo()
	await wait_process_frames(3)
	assert_eq(tela.partida.inimigos.size(), 30)


func test_modo_de_carga_nao_mexe_na_fase_original() -> void:
	var fase := Fabrica.fase_de_teste()
	await _montar(1920, fase, 10)
	assert_eq(fase.vidas, 20)


func test_sem_carga_a_linha_de_medidas_fica_escondida() -> void:
	var tela := await _montar(1920, _fase_de_uma_onda())
	assert_false(tela.get_node("%Medidas").visible)


func test_desempenho_com_300_inimigos() -> void:
	var tela := await _montar(1920, Fabrica.fase_de_teste())
	var ficha := Fabrica.inimigo()
	for k in 300:
		tela.partida.criar_inimigo(ficha, k % 3)
	var inicio := Time.get_ticks_msec()
	for _i in 200:
		tela.partida.avancar_passo()
		tela.desenho.atualizar(tela.partida.inimigos, 0.5)
	var gasto := Time.get_ticks_msec() - inicio
	assert_lt(gasto, 3000, "200 passos com 300 inimigos levaram %d ms" % gasto)
