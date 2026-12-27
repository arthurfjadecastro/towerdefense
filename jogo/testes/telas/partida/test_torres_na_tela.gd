extends "res://testes/apoio/base_de_tela.gd"
# Construir e evoluir a torre tocando no ponto do mapa, e ver a torre e as flechas (GDD §9 e §13).

const Fabrica := preload("res://testes/apoio/fabrica.gd")
const TropaNoPonto := preload("res://testes/apoio/tropa_no_ponto.gd")
const ToqueDireto := preload("res://testes/apoio/toque_direto.gd")
const MapaDaPraia := preload("res://testes/apoio/mapa_da_praia.gd")
const CENA := preload("res://telas/partida/tela_partida.tscn")
const ALTURAS := [1920, 2340, 2520, 1440]
## Os pontos de torre da fase de teste.
const PONTO_0 := Vector2(-10, -10)
const PONTO_1 := Vector2(10, -10)
## Uma tela baixa, onde o card cobre chão do mapa e um clique que vazasse teria efeito.
const ALTURA_BAIXA := 1000

var _vp: SubViewport


## Torre da fábrica: preço 300; base ataque 10, 2 flechas, raio 12; 1ª evolução ataque 15, raio 14,
## custo 150; 2ª evolução 3 flechas, custo 300. Ouro 1000.
func _fase(era_da_2a_evolucao := 0) -> FichaFase:
	var grupos: Array[FichaGrupoDeOnda] = []
	for rota in 3:
		grupos.append(Fabrica.grupo(Fabrica.inimigo(), 2, rota))
	var ondas: Array[FichaOnda] = [Fabrica.onda(grupos)]
	var fase := Fabrica.fase_com_ondas(ondas, 10.0)
	fase.torre.niveis[2].era_exigida = era_da_2a_evolucao
	return fase


func _montar(altura := 1920, era_da_2a_evolucao := 0, mapa_da_praia := false) -> TelaPartida:
	_vp = SubViewport.new()
	_vp.size = Vector2i(1080, altura)
	add_child_autofree(_vp)
	var tela: TelaPartida = CENA.instantiate()
	var fase := _fase(era_da_2a_evolucao)
	tela.configurar_fase(MapaDaPraia.aplicar(fase) if mapa_da_praia else fase)
	tela.configurar_cartas(Fabrica.lista([Fabrica.infantaria(), Fabrica.arqueiro(), Fabrica.cavalaria()]))
	_vp.add_child(tela)
	tela.set_process(false)
	await wait_process_frames(2)
	return tela


func _card(tela: TelaPartida) -> CardDaTorre:
	return tela.get_node("%CardDaTorre")


## O balão da torre construída (pedido do John em 20/12/2026): o card fica só para construir.
func _balao(tela: TelaPartida) -> BalaoDaTorre:
	return tela.get_node("%BalaoDaTorre")


## Evoluir pelo balão da torre do `ponto`, abrindo-o antes se ele não está aberto.
func _evoluir(tela: TelaPartida, ponto := PONTO_0) -> void:
	if not _balao(tela).visible:
		_tocar_ponto(tela, ponto)
	tela.get_node("%BotaoEvoluirTorre").pressed.emit()


func _tocar_ponto(tela: TelaPartida, ponto: Vector2) -> void:
	tela.tocar_no_mapa(tela.vista.na_tela(ponto))


func _comprar(tela: TelaPartida) -> void:
	tela.get_node("%BotaoComprarTorre").pressed.emit()


func _texto(tela: TelaPartida, nome: String) -> String:
	return tela.get_node("%" + nome).text


func _comandos(tela: TelaPartida, nome: StringName) -> Array[Comando]:
	var lista: Array[Comando] = []
	for comando in tela.partida.comandos:
		if comando.nome == nome:
			lista.append(comando)
	return lista


## Um clique de verdade, entregue pelo viewport (passa pela escolha de quem recebe o toque).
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


## Compra um preset e põe a tropa parada na rota 0, s = 10.
func _selecionar_uma_tropa(tela: TelaPartida) -> Tropa:
	assert_eq(tela.partida.comprar_preset(0), Recusa.NENHUMA)
	var tropa := TropaNoPonto.parar_no_ponto(tela.partida, tela.partida.tropas.em_campo.back(), Vector2(0, -15))
	tela.tocar_no_mapa(tela.desenho_de_tropas.area_na_tela(tropa, tela.vista.camera).get_center())
	assert_eq(tela.tropa_selecionada, tropa.id)
	return tropa


func test_o_card_nasce_escondido_e_os_desenhos_vazios() -> void:
	var tela := await _montar()
	assert_false(_card(tela).visible)
	assert_eq(tela.desenho_de_torres.pecas_visiveis(), 0)
	assert_eq(tela.desenho_de_flechas.pecas_visiveis(), 0)


func test_toque_no_ponto_vazio_abre_o_card_de_construir() -> void:
	var tela := await _montar()
	_tocar_ponto(tela, PONTO_0)
	assert_true(_card(tela).visible)
	assert_eq(_texto(tela, "TituloDoCard"), "Construir torre")
	assert_eq(_texto(tela, "TextoDoCard"), "Ataque 10 por flecha\n2 flechas por disparo\nRaio 12")
	var botao: Button = tela.get_node("%BotaoComprarTorre")
	assert_eq(botao.text, "Selecionar · 300 de Ouro")
	assert_false(botao.disabled)
	assert_eq(tela.partida.torres.construidas.size(), 0, "tocar não constrói")


func test_toque_fora_de_ponto_e_de_castelo_nao_abre_o_card() -> void:
	var tela := await _montar()
	_tocar_ponto(tela, Vector2(-10, 5))
	_tocar_ponto(tela, Vector2(2, -15))
	assert_false(_card(tela).visible)


## Mudou em 20/12/2026, pedido do John: antes o card passava a evoluir; agora Selecionar constrói e
## fecha, e a evolução fica no balão da torre, aberto pelo toque nela.
func test_selecionar_constroi_e_fecha_o_card_e_o_toque_na_torre_abre_o_balao() -> void:
	var tela := await _montar()
	_tocar_ponto(tela, PONTO_0)
	_comprar(tela)
	assert_eq(tela.partida.torres.construidas.size(), 1)
	assert_eq(tela.partida.economia.ouro, 700)
	var comando: Comando = _comandos(tela, &"construir_torre").back()
	assert_eq(comando.dados["ponto"], 0)
	assert_false(_card(tela).visible, "construída: o card fecha")
	assert_false(_balao(tela).visible)
	_tocar_ponto(tela, PONTO_0)
	assert_true(_balao(tela).visible)
	assert_false(_card(tela).visible)
	assert_eq(_texto(tela, "TituloDoBalao"), "Torre de flechas · Nível 1")
	assert_eq(_texto(tela, "TextoDoBalao"), "Ataque por flecha: 10 para 15\nRaio: 12 para 14")
	assert_eq(_texto(tela, "BotaoEvoluirTorre"), "Evoluir · 150 de Ouro")
	tela._process(0.05)
	assert_eq(tela.desenho_de_torres.pecas_visiveis(), 1)
	assert_eq(tela.desenho_de_torres.posicao_da_peca(0), PONTO_0)
	# Mudou em 13/12/2026, pedido do John (#264: a torre parecia pequena perto dos arqueiros do topo): a
	# torre desenhada 1,6 vez maior (`DesenhoDeTorres.ESCALA_DA_TORRE`); alturas antes 3, 4 e 5, depois 4,8, 6,4 e 8.
	assert_almost_eq(tela.desenho_de_torres.altura_da_peca(0), 4.8, 0.001)


func test_evoluir_duas_vezes_e_chegar_ao_nivel_maximo() -> void:
	var tela := await _montar()
	_tocar_ponto(tela, PONTO_0)
	_comprar(tela)
	_evoluir(tela)
	assert_eq(tela.partida.torres.no_ponto(0).nivel, 1)
	assert_eq(tela.partida.economia.ouro, 550)
	assert_eq(_texto(tela, "TituloDoBalao"), "Torre de flechas · Nível 2")
	assert_eq(_texto(tela, "TextoDoBalao"), "Flechas por disparo: 2 para 3")
	assert_eq(_texto(tela, "BotaoEvoluirTorre"), "Evoluir · 300 de Ouro")
	_evoluir(tela)
	assert_eq(tela.partida.torres.no_ponto(0).nivel, 2)
	assert_eq(tela.partida.economia.ouro, 250)
	assert_eq(_texto(tela, "TituloDoBalao"), "Torre de flechas · Nível 3")
	assert_eq(_texto(tela, "MotivoDoBalao"), "Nível máximo")
	assert_eq(_texto(tela, "TextoDoBalao"), "Ataque 15 por flecha\n3 flechas por disparo\nRaio 14")
	assert_false(tela.get_node("%BotaoEvoluirTorre").visible)
	assert_eq(_comandos(tela, &"evoluir_torre").size(), 2)
	tela._process(0.05)
	# Mudou em 13/12/2026, pedido do John (#264: a torre parecia pequena perto dos arqueiros do topo): a
	# torre desenhada 1,6 vez maior (`DesenhoDeTorres.ESCALA_DA_TORRE`); alturas antes 3, 4 e 5, depois 4,8, 6,4 e 8.
	assert_almost_eq(tela.desenho_de_torres.altura_da_peca(0), 8.0, 0.001)


func test_sem_ouro_o_botao_fica_desligado_com_o_motivo_e_comprar_a_forca_nao_constroi() -> void:
	var tela := await _montar()
	tela.partida.economia.ouro = 100
	_tocar_ponto(tela, PONTO_0)
	assert_true(tela.get_node("%BotaoComprarTorre").disabled)
	assert_eq(_texto(tela, "MotivoDoCard"), "Falta Ouro")
	_comprar(tela)
	assert_eq(tela.partida.torres.construidas.size(), 0)
	assert_eq(tela.partida.economia.ouro, 100)
	assert_true(_card(tela).visible, "o card continua")
	assert_eq(_texto(tela, "TituloDoCard"), "Construir torre")


func test_ouro_acabando_com_o_card_aberto_desliga_o_botao_no_quadro_seguinte() -> void:
	var tela := await _montar()
	_tocar_ponto(tela, PONTO_0)
	assert_false(tela.get_node("%BotaoComprarTorre").disabled)
	tela.partida.economia.ouro = 100
	tela._process(0.05)
	assert_true(tela.get_node("%BotaoComprarTorre").disabled)
	assert_eq(_texto(tela, "MotivoDoCard"), "Falta Ouro")
	tela.partida.economia.ouro = 1000
	tela._process(0.05)
	assert_false(tela.get_node("%BotaoComprarTorre").disabled)
	assert_eq(_texto(tela, "MotivoDoCard"), "")


func test_evolucao_que_exige_a_2a_era_desliga_o_botao_com_o_motivo() -> void:
	var tela := await _montar(1920, 2)
	_tocar_ponto(tela, PONTO_0)
	_comprar(tela)
	_evoluir(tela)
	assert_eq(tela.partida.torres.no_ponto(0).nivel, 1)
	assert_true(tela.get_node("%BotaoEvoluirTorre").disabled)
	assert_eq(_texto(tela, "MotivoDoBalao"), "Exige a 2ª era")
	var ouro := tela.partida.economia.ouro
	_evoluir(tela)
	assert_eq(tela.partida.torres.no_ponto(0).nivel, 1, "a partida recusa")
	assert_eq(tela.partida.economia.ouro, ouro)
	tela.partida.era = 2
	tela._process(0.05)
	assert_false(tela.get_node("%BotaoEvoluirTorre").disabled)
	assert_eq(_texto(tela, "MotivoDoBalao"), "")


## #272 e #274: com as eras na fase, o motivo diz o nome da era exigida (sem eras, "Exige a 2ª era").
func test_com_as_eras_na_fase_o_motivo_diz_o_nome_da_era() -> void:
	var tela := await _montar(1920, 2)
	tela.partida.fase.eras = Fabrica.eras()
	_tocar_ponto(tela, PONTO_0)
	_comprar(tela)
	_evoluir(tela)
	assert_true(tela.get_node("%BotaoEvoluirTorre").disabled)
	assert_eq(_texto(tela, "MotivoDoBalao"), "Exige Fortificação")


## #200, uma seleção por vez: o card tira a seleção, e o toque seguinte na rota não é ordem (fecha o card).
func test_com_uma_tropa_selecionada_o_toque_no_ponto_abre_o_card_tira_a_selecao_e_nao_manda() -> void:
	var tela := await _montar()
	_selecionar_uma_tropa(tela)
	_tocar_ponto(tela, PONTO_0)
	assert_true(_card(tela).visible)
	assert_eq(_comandos(tela, &"mover_tropa").size(), 0)
	assert_eq(tela.tropa_selecionada, 0, "o card tira a seleção")
	_tocar_ponto(tela, Vector2(-15, 0))
	assert_eq(_comandos(tela, &"mover_tropa").size(), 0, "sem seleção, a rota não é ordem")
	assert_false(_card(tela).visible, "o toque fora fecha o card")


func test_a_tropa_em_cima_do_ponto_de_torre_e_selecionada_pelo_centro_dela() -> void:
	var tela := await _montar()
	assert_eq(tela.partida.comprar_preset(0), Recusa.NENHUMA, "a compra foi aceita (o teste só vale assim)")
	assert_eq(TropaNoPonto.mandar_a_comprada(tela.partida, Vector2(0, -15)), Recusa.NENHUMA)
	var tropa: Tropa = tela.partida.tropas.em_campo.back()
	for unidade in tropa.unidades:
		unidade.pos = PONTO_0
	tela.tocar_no_mapa(tela.desenho_de_tropas.area_na_tela(tropa, tela.vista.camera).get_center())
	assert_eq(tela.tropa_selecionada, tropa.id)
	assert_false(_card(tela).visible)


func test_toque_numa_torre_construida_abre_o_balao_dela_com_o_raio() -> void:
	var tela := await _montar()
	tela.partida.construir_torre(1)
	tela._process(0.05)
	assert_false(tela.desenho_de_torres.raio_visivel())
	_tocar_ponto(tela, PONTO_1)
	assert_true(_balao(tela).visible)
	assert_false(_card(tela).visible)
	assert_eq(_texto(tela, "TituloDoBalao"), "Torre de flechas · Nível 1")
	tela._process(0.05)
	assert_true(tela.desenho_de_torres.raio_visivel())
	assert_almost_eq(tela.desenho_de_torres.raio_mostrado(), 12.0, 0.001)
	assert_eq(tela.desenho_de_torres.centro_do_raio(), PONTO_1)
	assert_true(tela.desenho_de_torres.raio_do_proximo_visivel())
	assert_almost_eq(tela.desenho_de_torres.raio_do_proximo_mostrado(), 14.0, 0.001)


func test_o_raio_do_ponto_vazio_some_ao_fechar_o_card() -> void:
	var tela := await _montar()
	_tocar_ponto(tela, PONTO_0)
	tela._process(0.05)
	assert_true(tela.desenho_de_torres.raio_visivel())
	tela.get_node("%BotaoFecharCard").pressed.emit()
	tela._process(0.05)
	assert_false(tela.desenho_de_torres.raio_visivel())
	assert_eq(tela.desenho_de_torres.cor_do_raio(), Color(1, 1, 1, 0.18), "a mesma cor do raio da torre")


func test_o_raio_acompanha_a_evolucao_e_some_no_nivel_maximo_e_ao_fechar() -> void:
	var tela := await _montar()
	_tocar_ponto(tela, PONTO_0)
	tela._process(0.05)
	assert_true(tela.desenho_de_torres.raio_visivel(), "ponto vazio: o raio do nível 0, antes de pagar")
	assert_almost_eq(tela.desenho_de_torres.raio_mostrado(), 12.0, 0.001)
	assert_eq(tela.desenho_de_torres.centro_do_raio(), PONTO_0)
	assert_false(tela.desenho_de_torres.raio_do_proximo_visivel())
	_comprar(tela)
	_evoluir(tela)
	_evoluir(tela)
	tela._process(0.05)
	assert_true(tela.desenho_de_torres.raio_visivel())
	assert_almost_eq(tela.desenho_de_torres.raio_mostrado(), 14.0, 0.001)
	assert_false(tela.desenho_de_torres.raio_do_proximo_visivel(), "nível máximo")
	# O balão fecha pelo toque fora dele, no chão.
	_tocar_ponto(tela, Vector2(-10, 5))
	assert_false(_balao(tela).visible)
	tela._process(0.05)
	assert_false(tela.desenho_de_torres.raio_visivel())


## #200: o toque no vazio fecha o card (antes ele ficava).
func test_toque_em_outro_ponto_troca_o_card_e_toque_no_chao_fecha() -> void:
	var tela := await _montar()
	tela.partida.construir_torre(1)
	_tocar_ponto(tela, PONTO_0)
	assert_eq(_texto(tela, "TituloDoCard"), "Construir torre")
	_tocar_ponto(tela, PONTO_1)
	assert_false(_card(tela).visible, "a torre construída troca o card pelo balão")
	assert_eq(_texto(tela, "TituloDoBalao"), "Torre de flechas · Nível 1")
	_tocar_ponto(tela, Vector2(-10, 5))
	assert_false(_card(tela).visible)
	assert_false(_balao(tela).visible)
	tela._process(0.05)
	assert_false(tela.desenho_de_torres.raio_visivel(), "o raio some com o card")


func test_abrir_o_card_fecha_o_painel_da_onda_e_o_do_castelo() -> void:
	var tela := await _montar()
	tela.tocar_sinalizador(0, 1000)
	assert_true(tela.get_node("%PainelDaOnda").visible)
	_tocar_ponto(tela, PONTO_0)
	assert_false(tela.get_node("%PainelDaOnda").visible)
	assert_true(_card(tela).visible)
	ToqueDireto.tocar_no_castelo(tela)
	assert_true(tela.get_node("%PainelDoCastelo").visible)
	assert_false(_card(tela).visible, "abrir o painel do castelo fecha o card")
	_tocar_ponto(tela, PONTO_0)
	assert_true(_card(tela).visible)
	assert_false(tela.get_node("%PainelDoCastelo").visible, "abrir o card fecha o painel do castelo")


func test_abrir_o_painel_da_onda_ou_tocar_no_castelo_fecha_o_card() -> void:
	var tela := await _montar()
	_tocar_ponto(tela, PONTO_0)
	tela.tocar_sinalizador(0, 1000)
	assert_false(_card(tela).visible)
	_tocar_ponto(tela, PONTO_0)
	tela.tocar_no_mapa(tela.vista.centro_do_castelo_na_tela().get_center())
	assert_false(_card(tela).visible)
	assert_true(tela.get_node("%PainelDoCastelo").visible)


func test_em_pausa_tatica_comprar_e_recusado_e_o_card_continua() -> void:
	var tela := await _montar()
	_tocar_ponto(tela, PONTO_0)
	tela.partida.relogio.pausar_tatica()
	_comprar(tela)
	assert_eq(tela.partida.torres.construidas.size(), 0)
	assert_eq(tela.partida.economia.ouro, 1000)
	assert_true(_card(tela).visible)
	assert_eq(_texto(tela, "TituloDoCard"), "Construir torre")
	tela._process(0.05)
	assert_eq(tela.desenho_de_torres.pecas_visiveis(), 0)


func test_partida_encerrada_fecha_o_card_e_o_toque_no_ponto_nao_abre() -> void:
	var tela := await _montar()
	_tocar_ponto(tela, PONTO_0)
	tela.partida.desistir()
	tela._process(0.0)
	assert_false(_card(tela).visible)
	_tocar_ponto(tela, PONTO_0)
	assert_false(_card(tela).visible)


func test_clique_de_verdade_no_ponto_abre_o_card() -> void:
	var tela := await _montar()
	await _clicar(tela.vista.na_tela(PONTO_0))
	assert_true(_card(tela).visible)
	assert_eq(tela.partida.comandos.size(), 0)


## Um clique que vazasse do card para o mapa cairia no chão: com a tropa selecionada viraria
## `mover_tropa`; com o card aberto (que tira a seleção, #200) fecharia o card. Só numa tela baixa
## (1000) o card cobre chão do mapa; nas telas de celular ele fica abaixo do chão.
func test_clique_de_verdade_no_botao_do_card_constroi_e_nao_vaza_para_o_mapa() -> void:
	var tela := await _montar(ALTURA_BAIXA)
	_selecionar_uma_tropa(tela)
	_tocar_ponto(tela, PONTO_0)
	await wait_process_frames(2)
	var centro: Vector2 = tela.get_node("%BotaoComprarTorre").get_global_rect().get_center()
	assert_true(tela.vista.toca_o_chao(centro), "o botão está sobre o chão: um vazamento teria efeito")
	await _clicar(centro)
	assert_eq(tela.partida.torres.construidas.size(), 1)
	assert_eq(_comandos(tela, &"mover_tropa").size(), 0, "nenhuma ordem para a tropa")
	assert_eq(tela.tropa_selecionada, 0, "o card tirou a seleção")
	# Mudou em 20/12/2026, pedido do John: construída, o card fecha (antes passava a evoluir e um
	# vazamento o fecharia; agora isso fica com o teste da área vazia do card, logo abaixo).
	assert_false(_card(tela).visible)


func test_clique_de_verdade_numa_area_vazia_do_card_nao_vaza_para_o_mapa() -> void:
	var tela := await _montar(ALTURA_BAIXA)
	_selecionar_uma_tropa(tela)
	_tocar_ponto(tela, PONTO_0)
	await wait_process_frames(2)
	var rect := _card(tela).get_global_rect()
	# Na margem da esquerda do card, à meia altura (mudou em 20/12/2026, pedido do John: com as cartas
	# lado a lado o card ficou mais alto, e a borda de cima dele já não fica sobre o chão).
	var ponto := Vector2(rect.position.x + 8, rect.get_center().y)
	assert_true(tela.vista.toca_o_chao(ponto), "ali o chão do mapa existe")
	await _clicar(ponto)
	assert_eq(_comandos(tela, &"mover_tropa").size(), 0)
	assert_eq(tela.tropa_selecionada, 0, "o card tirou a seleção")
	assert_true(_card(tela).visible, "não fecha: um vazamento fecharia")
	assert_eq(tela.partida.torres.construidas.size(), 0)


## No mapa do jogo, com as rotas começando no mar (#199: o mapa fica preso embaixo).
func test_o_card_aberto_cabe_na_tela_e_nao_cruza_a_barra_do_topo_nem_os_sinalizadores() -> void:
	for altura in ALTURAS:
		var tela := await _montar(altura, 0, true)
		_tocar_ponto(tela, tela.partida.mapa.pontos_de_torre[0])
		await wait_process_frames(2)
		var rect := _card(tela).get_global_rect()
		assert_true(Rect2(0, 0, 1080, altura).encloses(rect), "dentro da tela em %d (%s)" % [altura, rect])
		assert_false(rect.intersects(tela.get_node("%BarraDoTopo").get_global_rect()), "barra do topo em %d" % altura)
		for sinalizador: Button in tela.get_node("%Sinalizadores").get_children():
			assert_false(rect.intersects(sinalizador.get_global_rect()), "%s em %d" % [sinalizador.name, altura])


## #202: os pontos de torre foram para junto da borda das rotas; o 0 ficou mais perto do sinalizador
## da rota A e o 3 do castelo. Em toda altura de 1920 a 3000, no mapa do jogo, com os três
## sinalizadores à vista (a onda da fase usa as três rotas): o disco de cada ponto fica na área do
## mapa, fora dos sinalizadores e do corpo do castelo; o toque no centro do ponto abre o card dele e,
## com a torre construída, o toque no centro dela também.
const ALTURAS_DE_1920_A_3000 := [1920, 2000, 2160, 2340, 2400, 2520, 2600, 2800, 2900, 3000]


func test_os_pontos_de_torre_ficam_tocaveis_e_fora_dos_sinalizadores_de_1920_a_3000() -> void:
	for altura: int in ALTURAS_DE_1920_A_3000:
		var tela := await _montar(altura, 0, true)
		var pontos := tela.partida.mapa.pontos_de_torre
		var sinalizadores := tela.get_node("%Sinalizadores").get_children()
		assert_eq(sinalizadores.size(), 3, "os três sinalizadores à vista em %d" % altura)
		var topo := (tela.get_node("%BarraDoTopo") as Control).get_global_rect().end.y
		var area_do_mapa := Rect2(0, topo, 1080, altura - topo)
		for k in pontos.size():
			var disco := tela.vista.area_do_ponto_de_torre_na_tela(k)
			assert_true(area_do_mapa.encloses(disco), "o disco do ponto %d na área do mapa em %d (%s)" % [k, altura, disco])
			for sinalizador: Button in sinalizadores:
				assert_false(disco.intersects(sinalizador.get_global_rect()), "o ponto %d e o %s em %d" % [k, sinalizador.name, altura])
			assert_false(disco.intersects(tela.vista.area_do_castelo_na_tela()), "o ponto %d e o castelo em %d" % [k, altura])
			_tocar_ponto(tela, pontos[k])
			tela._process(0.0)
			assert_true(_card(tela).visible, "o toque no ponto %d abre o card em %d" % [k, altura])
			assert_eq(_texto(tela, "TituloDoCard"), "Construir torre")
			assert_eq(tela.desenho_de_torres.centro_do_raio(), pontos[k], "o card do ponto %d em %d" % [k, altura])
			tela.get_node("%BotaoFecharCard").pressed.emit()
		# Mudou em 13/12/2026, pedido do John (#264): 7 pontos de torre; antes 1000 de Ouro pagavam as 4.
		tela.partida.economia.ouro += tela.partida.fase.torre.custo_ouro * pontos.size()
		for k in pontos.size():
			assert_eq(tela.partida.construir_torre(k), Recusa.NENHUMA)
		tela._process(0.0)
		for k in pontos.size():
			tela.tocar_no_mapa(tela.vista.centro_da_torre_na_tela(tela.partida.torres.no_ponto(k)))
			tela._process(0.0)
			assert_true(_balao(tela).visible, "o toque na torre %d abre o balão em %d" % [k, altura])
			assert_eq(_texto(tela, "TituloDoBalao"), "Torre de flechas · Nível 1")
			assert_eq(tela.desenho_de_torres.centro_do_raio(), pontos[k], "o balão da torre %d em %d" % [k, altura])
			var balao := _balao(tela).get_global_rect()
			assert_true(Rect2(0, topo, 1080, altura - topo).encloses(balao), "o balão da torre %d abaixo da barra em %d (%s)" % [k, altura, balao])
			assert_false(balao.intersects(tela.vista.area_da_torre_na_tela(tela.partida.torres.no_ponto(k))),
					"o balão não cobre a torre %d em %d" % [k, altura])


func test_a_area_do_mapa_nao_muda_com_o_card_aberto() -> void:
	var tela := await _montar()
	var antes := tela.vista.camera.global_transform
	_tocar_ponto(tela, PONTO_0)
	await wait_process_frames(2)
	assert_eq(tela.vista.camera.global_transform, antes)


## Uma torre, um inimigo na rota 0 dentro do raio: a torre trava, atira e as flechas aparecem
## em voo, uma peça por flecha, sem peça sobrando quando elas chegam.
func test_as_flechas_aparecem_em_voo_e_somem_ao_chegar() -> void:
	var tela := await _montar()
	_tocar_ponto(tela, PONTO_0)
	_comprar(tela)
	tela.partida.criar_inimigo(Fabrica.inimigo(), 0).s = 12.0
	var maximo := 0
	for _i in 40:
		tela._process(0.05)
		var em_voo := tela.partida.projeteis.em_voo.size()
		assert_eq(tela.desenho_de_flechas.pecas_visiveis(), em_voo, "uma peça por flecha em voo")
		maximo = maxi(maximo, em_voo)
	assert_gt(maximo, 0, "alguma flecha voou")


func _topo_da_torre(tela: TelaPartida, ponto: Vector2, nivel: int) -> Vector2:
	return tela.vista.camera.unproject_position(
			Vector3(ponto.x, DesenhoDeTorres.altura_do_nivel(nivel) - 0.2, ponto.y))


func test_toque_no_alto_de_uma_torre_de_nivel_2_abre_o_card_dela() -> void:
	var tela := await _montar()
	tela.partida.construir_torre(1)
	tela.partida.evoluir_torre(1)
	tela.partida.evoluir_torre(1)
	tela._process(0.05)
	var topo := _topo_da_torre(tela, PONTO_1, 2)
	assert_eq(tela.vista.ponto_de_torre_em(tela.vista.no_mapa(topo)), -1, "pelo chão, o toque erraria")
	tela.tocar_no_mapa(topo)
	assert_true(_balao(tela).visible)
	assert_eq(_texto(tela, "TituloDoBalao"), "Torre de flechas · Nível 3")


func test_o_mesmo_toque_sem_torre_construida_nao_abre() -> void:
	var tela := await _montar()
	tela.tocar_no_mapa(_topo_da_torre(tela, PONTO_1, 2))
	assert_false(_card(tela).visible)


func test_com_duas_torres_o_toque_no_alto_abre_a_certa() -> void:
	var tela := await _montar()
	tela.partida.economia.ouro = 2000
	tela.partida.construir_torre(0)
	tela.partida.construir_torre(1)
	tela.partida.evoluir_torre(1)
	tela.partida.evoluir_torre(1)
	tela._process(0.05)
	tela.tocar_no_mapa(_topo_da_torre(tela, PONTO_1, 2))
	assert_eq(_texto(tela, "TituloDoBalao"), "Torre de flechas · Nível 3")
	tela.tocar_no_mapa(_topo_da_torre(tela, PONTO_0, 0))
	assert_eq(_texto(tela, "TituloDoBalao"), "Torre de flechas · Nível 1")
	assert_eq(tela.desenho_de_torres.centro_do_raio(), PONTO_0)


func test_o_card_so_e_refeito_quando_ouro_nivel_era_ou_ponto_mudam() -> void:
	var tela := await _montar()
	_tocar_ponto(tela, PONTO_0)
	var antes: int = tela._torres.remontagens
	for _i in 10:
		tela._process(0.05)
	assert_eq(tela._torres.remontagens, antes, "nada mudou: nada refeito")
	tela.partida.economia.ouro = 100
	tela._process(0.05)
	assert_eq(tela._torres.remontagens, antes + 1, "o Ouro mudou")
	tela.partida.era = 2
	tela._process(0.05)
	assert_eq(tela._torres.remontagens, antes + 2, "a era mudou")
	_tocar_ponto(tela, PONTO_1)
	assert_eq(tela._torres.remontagens, antes + 3, "outro ponto")



# --- A seta dourada sobre a torre que o Ouro evolui (pedido do John em 20/12/2026) ---


func _setas(tela: TelaPartida) -> SetasDeEvoluir:
	return tela._torres.setas


func test_a_seta_aparece_sobre_a_torre_quando_o_ouro_paga_a_evolucao() -> void:
	var tela := await _montar()
	tela.partida.construir_torre(0)
	tela._process(0.05)
	assert_eq(_setas(tela).quantas(), 1, "1000 de Ouro pagam os 150")
	var area := tela.vista.area_da_torre_na_tela(tela.partida.torres.no_ponto(0))
	var ponta := _setas(tela).pontos()[0]
	assert_almost_eq(ponta.x, area.get_center().x, 1.0, "no meio da torre")
	assert_almost_eq(ponta.y, area.position.y, 1.0, "em cima dela")
	tela.partida.economia.ouro = 100
	tela._process(0.05)
	assert_eq(_setas(tela).quantas(), 0, "sem Ouro, sem seta")
	tela.partida.economia.ouro = 1000
	tela._process(0.05)
	assert_eq(_setas(tela).quantas(), 1, "volta com o Ouro")


func test_sem_seta_no_nivel_maximo_nem_quando_a_era_nao_deixa() -> void:
	var tela := await _montar(1920, 2)
	tela.partida.economia.ouro = 5000
	tela.partida.construir_torre(0)
	tela.partida.evoluir_torre(0)
	tela._process(0.05)
	assert_eq(_setas(tela).quantas(), 0, "a 2ª evolução exige a 2ª era")
	tela.partida.era = 2
	tela._process(0.05)
	assert_eq(_setas(tela).quantas(), 1)
	tela.partida.evoluir_torre(0)
	tela._process(0.05)
	assert_eq(_setas(tela).quantas(), 0, "nível máximo")


func test_a_seta_nao_recebe_toque() -> void:
	var tela := await _montar()
	assert_eq(_setas(tela).mouse_filter, Control.MOUSE_FILTER_IGNORE)


func test_clique_de_verdade_no_evoluir_do_balao_evolui_e_nao_vaza() -> void:
	var tela := await _montar()
	tela.partida.construir_torre(0)
	tela._process(0.05)
	_tocar_ponto(tela, PONTO_0)
	await wait_process_frames(2)
	await _clicar(tela.get_node("%BotaoEvoluirTorre").get_global_rect().get_center())
	assert_eq(tela.partida.torres.no_ponto(0).nivel, 1)
	assert_true(_balao(tela).visible, "o balão continua, no nível seguinte")
	assert_eq(_texto(tela, "TituloDoBalao"), "Torre de flechas · Nível 2")
