extends "res://testes/apoio/base_de_tela.gd"
# Como o toque chega ao mapa: só o clique esquerdo apertado, entregue pela raiz da tela, sem contar o
# toque de tela duas vezes e sem vazar dos botões e painéis. Os caminhos se provam no castelo (o toque abre
# o painel) e na tropa selecionada (o toque é ordem).

const Fabrica := preload("res://testes/apoio/fabrica.gd")
const ToqueDireto := preload("res://testes/apoio/toque_direto.gd")
const MapaDaPraia := preload("res://testes/apoio/mapa_da_praia.gd")
const CENA := preload("res://telas/partida/tela_partida.tscn")
const ALTURAS := [1920, 2340, 2520, 1440]


## Uma onda com grupos nas três rotas: os três sinalizadores aparecem.
func _fase() -> FichaFase:
	var grupos: Array[FichaGrupoDeOnda] = []
	for rota in 3:
		grupos.append(Fabrica.grupo(Fabrica.inimigo(), 2, rota))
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
	# Um quadro antes, para o layout de quem acabou de aparecer assentar.
	await wait_process_frames(1)
	for pressionado in [true, false]:
		var evento := InputEventMouseButton.new()
		evento.button_index = MOUSE_BUTTON_LEFT
		evento.pressed = pressionado
		evento.position = posicao
		evento.global_position = posicao
		_vp.push_input(evento)
	await wait_process_frames(1)


func _ordens(tela: TelaPartida) -> int:
	return _nomes_dos_comandos(tela).count(&"mover_tropa")


func _castelo_aberto(tela: TelaPartida) -> bool:
	return tela.get_node("%PainelDoCastelo").visible


## Uma tropa parada no meio da rota A, selecionada pelo toque nela.
func _tropa_selecionada(tela: TelaPartida) -> Tropa:
	var tropa := Fabrica.tropa_parada(tela.partida, Fabrica.lista([Fabrica.infantaria(), Fabrica.infantaria()]),
			Posicao.na_rota(0, 10.0))
	tela.tocar_no_mapa(tela.desenho_de_tropas.area_na_tela(tropa, tela.vista.camera).get_center())
	assert_eq(tela.tropa_selecionada, tropa.id, "a tropa selecionada")
	return tropa


## No mapa do jogo, com as rotas começando no mar (#199: o mapa fica preso embaixo). Desde o #200 o
## castelo é tocado no mapa: a área de toque dele fica inteira na tela, abaixo da barra do topo e fora
## dos sinalizadores.
func test_ao_entrar_o_castelo_cabe_em_toda_altura() -> void:
	for altura in ALTURAS:
		var tela := await _montar(altura, true)
		assert_eq((tela.get_node("%BarraDoTopo") as BarraDoTopo).aviso_a_vista(), BarraDoTopo.Aviso.NENHUM)
		var visivel := Rect2(0, 0, 1080, altura)
		var topo: Rect2 = tela.get_node("%BarraDoTopo").get_global_rect()
		var rect := tela.vista.area_do_castelo_na_tela()
		if altura < 1920:
			# Mudou no #201: o castelo de 18 u tem a base 0,75 u abaixo da borda de baixo do mapa (senão as
			# torres da arte cobririam a fileira de trás das tropas do portão). Abaixo de 1920 o mapa
			# encosta na borda de baixo da tela, e o pé da muralha sai dela (15 px em 1440); vale a parte
			# à vista, com o mesmo lado mínimo.
			assert_lte(rect.end.y - altura, 20.0, "o castelo sai pouco da tela em %d (%s)" % [altura, rect])
			rect = rect.intersection(visivel)
		assert_gte(rect.size.x, 120.0, "castelo largo em %d" % altura)
		# Mudou em 27/12/2026, pedido do John: o toque não sobe mais pelo gramado; no tablet (1440) sobram 85 px.
		assert_gte(rect.size.y, 80.0, "castelo alto em %d" % altura)
		# A base encosta na borda de baixo da tela (pedido do John em 26/12/2026): um pixel de arredondamento.
		assert_true(visivel.grow(1.0).encloses(rect), "castelo dentro da tela em %d (%s)" % [altura, rect])
		assert_false(rect.intersects(topo), "castelo fora da barra do topo em %d" % altura)
		for sinalizador: Button in tela.get_node("%Sinalizadores").get_children():
			assert_false(rect.intersects(sinalizador.get_global_rect()), "castelo fora de %s em %d" % [sinalizador.name, altura])


## Sem nada selecionado, o toque no chão, no céu ou acima do chão de uma rota não gera comando.
func test_sem_selecao_o_toque_no_mapa_nao_gera_comando() -> void:
	var tela := await _montar()
	for ponto in [tela.vista.na_tela(Vector2(-15, -15)), tela.vista.na_tela(Vector2(2, -15)), Vector2(540, -5000),
			ToqueDireto.ponto_acima_do_chao(tela, Vector2(0, -15)), tela.vista.na_tela(Vector2(0, -15))]:
		tela.tocar_no_mapa(ponto)
	assert_eq(tela.partida.comandos.size(), 0)
	assert_false(_castelo_aberto(tela))


func test_tropa_comprada_pela_partida_aparece_no_desenho() -> void:
	var tela := await _montar()
	var comida := tela.partida.economia.comida
	tela.partida.comprar_preset(0)
	assert_eq(tela.partida.tropas.em_campo.size(), 1)
	assert_lt(tela.partida.economia.comida, comida)
	tela._process(0.05)
	assert_eq(tela.desenho_de_tropas.pecas_visiveis(), tela.partida.tropas.em_campo[0].unidades.size())
	assert_eq(tela.desenho_de_tropas.numeros_visiveis(), PackedStringArray(["1"]))


func test_um_clique_de_verdade_no_castelo_abre_o_painel() -> void:
	var tela := await _montar()
	var clique := InputEventMouseButton.new()
	clique.button_index = MOUSE_BUTTON_LEFT
	clique.pressed = true
	clique.position = ToqueDireto.ponto_do_castelo(tela)
	tela._gui_input(clique)
	assert_true(_castelo_aberto(tela))


func test_so_o_clique_esquerdo_pressionado_conta() -> void:
	var tela := await _montar()
	var solto := InputEventMouseButton.new()
	solto.button_index = MOUSE_BUTTON_LEFT
	solto.pressed = false
	solto.position = ToqueDireto.ponto_do_castelo(tela)
	tela._gui_input(solto)
	var direito := InputEventMouseButton.new()
	direito.button_index = MOUSE_BUTTON_RIGHT
	direito.pressed = true
	direito.position = solto.position
	tela._gui_input(direito)
	assert_false(_castelo_aberto(tela), "nem o soltar nem o botão direito abrem o castelo")
	var tropa := _tropa_selecionada(tela)
	solto.position = tela.vista.na_tela(Vector2(-15, 0))
	direito.position = solto.position
	tela._gui_input(solto)
	tela._gui_input(direito)
	assert_eq(_ordens(tela), 0, "nem mandam a tropa")
	assert_eq(tela.tropa_selecionada, tropa.id)


func test_a_raiz_recebe_o_toque_e_os_conteineres_vazios_nao_engolem() -> void:
	var tela := await _montar()
	assert_eq(tela.mouse_filter, Control.MOUSE_FILTER_STOP)
	for nome in ["BarraDoTopo", "Sinalizadores"]:
		assert_ne(tela.find_child(nome, true, false).mouse_filter, Control.MOUSE_FILTER_STOP, nome)
	# O menu e o resultado engolem o toque de propósito, mas só enquanto estão à vista.
	for nome in ["MenuDePausa", "TelaDeResultado"]:
		assert_false(tela.get_node("%" + nome).visible, "%s escondido não toma o toque" % nome)


func test_clique_pelo_viewport_no_chao_manda_a_tropa_selecionada() -> void:
	var tela := await _montar()
	var tropa := _tropa_selecionada(tela)
	await _clicar(tela.vista.na_tela(Vector2(-15, 0)))
	assert_eq(_ordens(tela), 1)
	assert_eq(tropa.ponto_de_defesa.rota, 1)


func test_clique_pelo_viewport_no_sinalizador_nao_manda_a_tropa() -> void:
	var tela := await _montar()
	_tropa_selecionada(tela)
	var sinalizador: Button = tela.get_node("%Sinalizadores").get_child(0)
	await _clicar(sinalizador.get_global_rect().get_center())
	assert_eq(_ordens(tela), 0)
	assert_true(tela.get_node("%PainelDaOnda").visible, "o toque foi do sinalizador")


func test_clique_pelo_viewport_no_painel_da_onda_aberto_nao_chega_ao_mapa() -> void:
	var tela := await _montar()
	tela.tocar_sinalizador(0, 1000)
	var painel: Control = tela.get_node("%PainelDaOnda")
	assert_true(painel.visible)
	await _clicar(tela.get_node("%SubtituloDaOnda").get_global_rect().get_center())
	assert_eq(tela.partida.comandos.size(), 0)
	assert_true(painel.visible, "#200: o toque dentro do painel não é toque fora, não fecha")


func test_toque_de_tela_entregue_direto_nao_conta_duas_vezes() -> void:
	var tela := await _montar()
	var toque := InputEventScreenTouch.new()
	toque.pressed = true
	toque.position = ToqueDireto.ponto_do_castelo(tela)
	tela._gui_input(toque)
	assert_false(_castelo_aberto(tela), "o toque de tela não abre o castelo: só o clique emulado conta")
	var tropa := _tropa_selecionada(tela)
	toque.position = tela.vista.na_tela(Vector2(-15, 0))
	tela._gui_input(toque)
	assert_eq(_ordens(tela), 0, "nem manda a tropa")
	assert_eq(tela.tropa_selecionada, tropa.id)


func test_toque_sobre_o_texto_da_barra_do_topo_nao_chega_ao_mapa() -> void:
	var tela := await _montar()
	var tropa := _tropa_selecionada(tela)
	await _clicar(tela.get_node("%Vidas").get_global_rect().get_center())
	await _clicar(tela.get_node("%Onda").get_global_rect().get_center())
	assert_eq(tela.partida.comandos.size(), 0)
	assert_eq(tela.tropa_selecionada, tropa.id, "a seleção fica")
