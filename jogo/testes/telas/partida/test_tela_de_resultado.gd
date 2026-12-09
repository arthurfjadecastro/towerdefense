extends "res://testes/apoio/base_de_tela.gd"
# A tela de resultado (GDD §3.4): vitória com estrelas ou derrota, com o resumo da partida.

const Fabrica := preload("res://testes/apoio/fabrica.gd")
const ToqueDireto := preload("res://testes/apoio/toque_direto.gd")
const CENA := preload("res://telas/partida/tela_partida.tscn")
const ALTURAS := [1920, 2340, 2520, 1440]

var _vp: SubViewport


func _fase_de_uma_onda(vidas := 20) -> FichaFase:
	var grupos: Array[FichaGrupoDeOnda] = [Fabrica.grupo(Fabrica.inimigo(), 2, 0)]
	var ondas: Array[FichaOnda] = [Fabrica.onda(grupos)]
	var fase := Fabrica.fase_com_ondas(ondas, 10.0)
	fase.vidas = vidas
	return fase


func _montar(altura := 1920, fase: FichaFase = null) -> TelaPartida:
	_vp = SubViewport.new()
	_vp.size = Vector2i(1080, altura)
	add_child_autofree(_vp)
	var tela: TelaPartida = CENA.instantiate()
	tela.configurar_fase(fase if fase != null else _fase_de_uma_onda())
	_vp.add_child(tela)
	tela.set_process(false)
	await wait_process_frames(2)
	return tela


## Uma tela de resultado sozinha, dentro de um controle que faz o papel da tela da partida.
func _sozinha(altura := 1920) -> TelaDeResultado:
	_vp = SubViewport.new()
	_vp.size = Vector2i(1080, altura)
	add_child_autofree(_vp)
	var raiz := Control.new()
	raiz.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_vp.add_child(raiz)
	var resultado := TelaDeResultado.new()
	raiz.add_child(resultado)
	resultado.montar(raiz)
	await wait_process_frames(1)
	return resultado


func _texto(no: Node, nome: String) -> String:
	return no.get_node("%" + nome).text


func _cheios(resultado: TelaDeResultado) -> Array[bool]:
	var lista: Array[bool] = []
	for quadrado: Panel in resultado.get_node("%QuadradosDasEstrelas").get_children():
		var caixa: StyleBoxFlat = quadrado.get_theme_stylebox("panel")
		lista.append(caixa.bg_color == TelaDeResultado.COR_CHEIA)
	return lista


func _avancar_ate_o_fim(tela: TelaPartida, limite := 5000) -> void:
	tela.partida.chamar_primeira_onda()
	var n := 0
	while tela.partida.estado == Partida.Estado.EM_CURSO and n < limite:
		tela.partida.avancar_passo()
		n += 1


func test_nasce_escondida() -> void:
	var resultado := await _sozinha()
	assert_false(resultado.visible)


func test_vitoria_com_tres_estrelas() -> void:
	var resultado := await _sozinha()
	resultado.mostrar(true, 3, 20, 20, 10, 10, 162, 760)
	assert_true(resultado.visible)
	assert_eq(_texto(resultado, "TituloDoResultado"), "Vitória")
	assert_eq(_texto(resultado, "Estrelas"), "3 estrelas")
	assert_eq(_cheios(resultado), [true, true, true] as Array[bool])


func test_vitoria_com_duas_estrelas_tem_dois_quadrados_cheios_e_um_vazio() -> void:
	var resultado := await _sozinha()
	resultado.mostrar(true, 2, 12, 20, 10, 10, 162, 760)
	assert_eq(_texto(resultado, "Estrelas"), "2 estrelas")
	assert_eq(_cheios(resultado), [true, true, false] as Array[bool])


func test_vitoria_com_uma_estrela_no_singular() -> void:
	var resultado := await _sozinha()
	resultado.mostrar(true, 1, 5, 20, 10, 10, 162, 760)
	assert_eq(_texto(resultado, "Estrelas"), "1 estrela")
	assert_eq(_cheios(resultado), [true, false, false] as Array[bool])


func test_derrota_nao_mostra_estrelas() -> void:
	var resultado := await _sozinha()
	resultado.mostrar(false, 0, 0, 20, 4, 10, 30, 300)
	assert_eq(_texto(resultado, "TituloDoResultado"), "Derrota")
	assert_false(resultado.get_node("%LinhaDasEstrelas").visible)


func test_a_vitoria_depois_de_uma_derrota_mostra_as_estrelas_de_novo() -> void:
	var resultado := await _sozinha()
	resultado.mostrar(false, 0, 0, 20, 4, 10, 30, 300)
	resultado.mostrar(true, 3, 20, 20, 10, 10, 162, 760)
	assert_true(resultado.get_node("%LinhaDasEstrelas").visible)


func test_o_resumo_tem_uma_linha_para_cada_numero() -> void:
	var resultado := await _sozinha()
	resultado.mostrar(true, 3, 17, 20, 10, 10, 162, 760)
	assert_eq(_texto(resultado, "ResumoDoResultado"),
			"Vidas: 17 de 20\nOndas: 10 de 10\nInimigos abatidos: 162\nTempo de partida: 12 min 40 s")


func test_o_tempo_abaixo_de_um_minuto() -> void:
	var resultado := await _sozinha()
	resultado.mostrar(false, 0, 0, 20, 2, 10, 5, 45)
	assert_eq(_texto(resultado, "ResumoDoResultado").get_slice("\n", 3), "Tempo de partida: 0 min 45 s")


func test_na_derrota_a_onda_e_a_em_que_parou() -> void:
	var resultado := await _sozinha()
	resultado.mostrar(false, 0, 0, 20, 4, 10, 5, 45)
	assert_eq(_texto(resultado, "ResumoDoResultado").get_slice("\n", 1), "Ondas: 4 de 10")
	assert_eq(_texto(resultado, "ResumoDoResultado").get_slice("\n", 0), "Vidas: 0 de 20")


func test_o_botao_emite_voltar() -> void:
	var resultado := await _sozinha()
	resultado.mostrar(true, 3, 20, 20, 10, 10, 1, 1)
	watch_signals(resultado)
	assert_eq(resultado.get_node("%BotaoVoltarDoResultado").text, "Voltar ao início")
	resultado.get_node("%BotaoVoltarDoResultado").pressed.emit()
	assert_signal_emit_count(resultado, "voltar", 1)


func test_o_fundo_e_a_cor_combinada() -> void:
	var resultado := await _sozinha()
	assert_eq(resultado.get_node("%FundoDoResultado").color, Color(0.08, 0.08, 0.09, 0.92))


func test_na_tela_a_derrota_mostra_o_resultado_com_as_vidas_zero_e_a_onda_em_que_parou() -> void:
	var tela := await _montar(1920, _fase_de_uma_onda())
	tela.partida.vidas = 1
	_avancar_ate_o_fim(tela)
	tela._process(0.0)
	var resultado: TelaDeResultado = tela.get_node("%TelaDeResultado")
	assert_true(resultado.visible)
	assert_eq(_texto(resultado, "TituloDoResultado"), "Derrota")
	assert_eq(_texto(resultado, "ResumoDoResultado").get_slice("\n", 0), "Vidas: 0 de 20")
	assert_eq(_texto(resultado, "ResumoDoResultado").get_slice("\n", 1), "Ondas: 1 de 1")
	assert_false(resultado.get_node("%LinhaDasEstrelas").visible)


func test_na_tela_a_vitoria_mostra_as_estrelas_da_partida_e_o_tempo_de_jogo() -> void:
	var tela := await _montar(1920, _fase_de_uma_onda(20))
	_avancar_ate_o_fim(tela)
	tela._process(0.0)
	assert_eq(tela.partida.estado, Partida.Estado.VITORIA)
	var resultado: TelaDeResultado = tela.get_node("%TelaDeResultado")
	assert_eq(_texto(resultado, "TituloDoResultado"), "Vitória")
	var estrelas := tela.partida.estrelas()
	assert_eq(_texto(resultado, "Estrelas"), "%d estrela%s" % [estrelas, "" if estrelas == 1 else "s"])
	var segundos := tela.partida.registro.passos / Relogio.PASSOS_POR_SEGUNDO
	assert_eq(_texto(resultado, "ResumoDoResultado").get_slice("\n", 3),
			"Tempo de partida: %d min %d s" % [segundos / 60, segundos % 60])
	assert_eq(_texto(resultado, "ResumoDoResultado").get_slice("\n", 2),
			"Inimigos abatidos: %d" % tela.partida.registro.abates)


func test_o_tempo_e_o_de_jogo_e_nao_o_de_parede() -> void:
	var tela := await _montar(1920, _fase_de_uma_onda(20))
	tela.partida.chamar_primeira_onda()
	tela.partida.relogio.passo = 1200 - 1
	tela.partida.desistir()
	tela._process(0.0)
	var resultado: TelaDeResultado = tela.get_node("%TelaDeResultado")
	assert_eq(_texto(resultado, "ResumoDoResultado").get_slice("\n", 3), "Tempo de partida: 0 min 59 s")


func test_o_resultado_aparece_uma_vez_e_os_numeros_nao_mudam() -> void:
	var tela := await _montar(1920, _fase_de_uma_onda())
	tela.partida.vidas = 1
	_avancar_ate_o_fim(tela)
	tela._process(0.0)
	var resultado: TelaDeResultado = tela.get_node("%TelaDeResultado")
	var antes := _texto(resultado, "ResumoDoResultado")
	var mostradas := resultado.vezes_mostrada
	assert_eq(mostradas, 1)
	tela.partida.registro.abates += 7
	tela.partida.vidas = 9
	tela._mostrar_fim()
	tela._process(0.5)
	assert_eq(resultado.vezes_mostrada, 1, "mostrar não foi chamado de novo")
	assert_eq(_texto(resultado, "ResumoDoResultado"), antes)
	assert_eq(tela.get_children().filter(func(no: Node) -> bool: return no is TelaDeResultado).size(), 1)


func test_desistir_pelo_menu_mostra_derrota() -> void:
	var tela := await _montar()
	tela.get_node("%BotaoMenu").pressed.emit()
	tela.get_node("%BotaoDesistir").pressed.emit()
	tela.get_node("%BotaoConfirmarDesistir").pressed.emit()
	var resultado: TelaDeResultado = tela.get_node("%TelaDeResultado")
	assert_true(resultado.visible)
	assert_eq(_texto(resultado, "TituloDoResultado"), "Derrota")
	assert_false(tela.get_node("%MenuDePausa").visible)


func test_o_voltar_do_resultado_vira_o_voltar_da_tela() -> void:
	var tela := await _montar()
	_avancar_ate_o_fim(tela)
	tela._process(0.0)
	watch_signals(tela)
	tela.get_node("%BotaoVoltarDoResultado").pressed.emit()
	assert_signal_emit_count(tela, "voltar", 1)


func test_com_o_resultado_na_tela_a_partida_nao_avanca_mais() -> void:
	var tela := await _montar()
	_avancar_ate_o_fim(tela)
	tela._process(0.0)
	var fracao := tela.partida.relogio.fracao_do_passo()
	tela._process(0.013)
	assert_eq(tela.partida.relogio.fracao_do_passo(), fracao, "o relógio nem foi consultado")
	assert_false(tela.is_processing())


func test_o_resultado_fecha_o_que_estava_aberto() -> void:
	var tela := await _montar()
	ToqueDireto.tocar_no_castelo(tela)
	assert_true(tela.get_node("%PainelDoCastelo").visible)
	tela.partida.desistir()
	tela._process(0.0)
	assert_false(tela.get_node("%PainelDoCastelo").visible)
	assert_ne(tela.get_node("%Onda").text, "Pausa tática: olhe o mapa, sem dar ordens", "sem a marca da pausa")
	assert_false(tela.get_node("%GrupoDoTempo").visible, "Pausa e velocidade somem com o fim (#199)")


## Só o filtro da tela de resultado protege estes alvos: a partida segue em curso (o resultado é
## mostrado direto, só no teste), então nenhum estado da partida recusaria o toque.
func test_com_o_resultado_na_tela_nenhum_clique_chega_ao_mapa_nem_aos_botoes_de_tras() -> void:
	var tela := await _montar()
	tela._mostrar_fim()
	await wait_process_frames(2)
	assert_eq(tela.partida.estado, Partida.Estado.EM_CURSO)
	var alvos: Array[Vector2] = [
		tela.get_node("%BotaoMenu").get_global_rect().get_center(),
		tela.get_node("%BotaoVelocidade").get_global_rect().get_center(),
		ToqueDireto.ponto_do_castelo(tela),
		ToqueDireto.ponto_da_bandeira(tela),
		tela.vista.na_tela(tela.partida.mapa.portao),
		tela.vista.na_tela(tela.partida.mapa.pontos_de_torre[0]),
	]
	for ponto in alvos:
		await wait_process_frames(1)
		for pressionado in [true, false]:
			var evento := InputEventMouseButton.new()
			evento.button_index = MOUSE_BUTTON_LEFT
			evento.pressed = pressionado
			evento.position = ponto
			evento.global_position = ponto
			_vp.push_input(evento)
		await wait_process_frames(1)
	assert_eq(tela.partida.relogio.pausa, Relogio.Pausa.NENHUMA, "o Menu não respondeu")
	assert_false(tela.get_node("%MenuDePausa").visible)
	assert_eq(tela.partida.relogio.velocidade, 1, "a velocidade não mudou")
	assert_false(tela.get_node("%PainelDoCastelo").visible)
	assert_false(tela.get_node("%CardDaTorre").visible)
	assert_eq(tela.modo, TelaPartida.Modo.NORMAL, "a bandeira não respondeu")


func test_o_resultado_cobre_a_tela_nas_quatro_alturas_e_o_botao_tem_120_de_altura() -> void:
	for altura in ALTURAS:
		var tela := await _montar(altura)
		tela.partida.desistir()
		tela._process(0.0)
		await wait_process_frames(2)
		var visivel := Rect2(0, 0, 1080, altura)
		var resultado: TelaDeResultado = tela.get_node("%TelaDeResultado")
		assert_true(resultado.get_global_rect().encloses(visivel), "cobre a tela em %d" % altura)
		var botao: Button = tela.get_node("%BotaoVoltarDoResultado")
		assert_gte(botao.get_global_rect().size.y, 120.0)
		assert_true(visivel.encloses(botao.get_global_rect()), "o botão cabe em %d" % altura)
		for nome in ["TituloDoResultado", "ResumoDoResultado"]:
			assert_true(visivel.encloses(tela.get_node("%" + nome).get_global_rect()), "%s cabe em %d" % [nome, altura])


func test_as_estrelas_cabem_na_tela_na_vitoria() -> void:
	for altura in ALTURAS:
		var resultado := await _sozinha(altura)
		resultado.mostrar(true, 2, 12, 20, 10, 10, 162, 760)
		await wait_process_frames(2)
		var visivel := Rect2(0, 0, 1080, altura)
		for nome in ["LinhaDasEstrelas", "TituloDoResultado", "ResumoDoResultado", "BotaoVoltarDoResultado"]:
			assert_true(visivel.encloses(resultado.get_node("%" + nome).get_global_rect()), "%s cabe em %d" % [nome, altura])


## Os limites da fase de teste são os da fábrica: 3 estrelas a partir de 17 vidas, 2 a partir de 10.
func test_as_estrelas_nas_bordas_na_vitoria_pela_tela() -> void:
	var casos := [[17, 3, "3 estrelas"], [16, 2, "2 estrelas"], [10, 2, "2 estrelas"],
			[9, 1, "1 estrela"], [1, 1, "1 estrela"]]
	for caso in casos:
		var tela := await _montar(1920, _fase_de_uma_onda(20))
		tela.partida.chamar_primeira_onda()
		# Os dois inimigos da fase chegam ao castelo e tiram 1 vida cada.
		tela.partida.vidas = caso[0] + 2
		_avancar_ate_o_fim(tela)
		tela._process(0.0)
		var resultado: TelaDeResultado = tela.get_node("%TelaDeResultado")
		assert_eq(tela.partida.estado, Partida.Estado.VITORIA, "vitória com %d vidas" % caso[0])
		assert_eq(tela.partida.vidas, caso[0])
		assert_eq(_texto(resultado, "Estrelas"), caso[2], "texto com %d vidas" % caso[0])
		var cheios: Array[bool] = []
		for i in 3:
			cheios.append(i < caso[1])
		assert_eq(_cheios(resultado), cheios, "quadrados com %d vidas" % caso[0])
