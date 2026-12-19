extends "res://testes/apoio/base_de_tela.gd"

const Fabrica := preload("res://testes/apoio/fabrica.gd")
const ToqueDireto := preload("res://testes/apoio/toque_direto.gd")
const MontagemPelaTela := preload("res://testes/apoio/montagem_pela_tela.gd")
const MapaDaPraia := preload("res://testes/apoio/mapa_da_praia.gd")
const CENA := preload("res://telas/partida/tela_partida.tscn")
const ALTURAS := [1920, 2340, 2520, 1440]

var _vp: SubViewport


## Uma onda com grupos nas três rotas: os três sinalizadores aparecem. Comida 1000.
func _fase() -> FichaFase:
	var grupos: Array[FichaGrupoDeOnda] = []
	for rota in 3:
		grupos.append(Fabrica.grupo(Fabrica.inimigo(), 2, rota))
	var ondas: Array[FichaOnda] = [Fabrica.onda(grupos)]
	var fase := Fabrica.fase_com_ondas(ondas, 10.0)
	fase.eras = Fabrica.eras()
	return fase


## Mudou em 19/12/2026, pedido do John (arrumação do painel, #284): o botão de compra se chama "Confirmar
## Tropa" (antes "Treinar tropa"); os textos esperados neste arquivo trocaram só esse nome.

func _montar(altura := 1920, mapa_da_praia := false) -> TelaPartida:
	_vp = SubViewport.new()
	_vp.size = Vector2i(1080, altura)
	add_child_autofree(_vp)
	var tela: TelaPartida = CENA.instantiate()
	var fase := MapaDaPraia.aplicar(_fase()) if mapa_da_praia else _fase()
	tela.configurar_fase(fase)
	tela.configurar_cartas(Fabrica.lista([Fabrica.infantaria(), Fabrica.arqueiro(), Fabrica.cavalaria()]))
	_vp.add_child(tela)
	tela.set_process(false)
	await wait_process_frames(2)
	return tela


func _painel(tela: TelaPartida) -> PainelDoCastelo:
	return tela.get_node("%PainelDoCastelo")


func _abrir(tela: TelaPartida) -> PainelDoCastelo:
	ToqueDireto.tocar_no_castelo(tela)
	tela._process(0.05)
	return _painel(tela)


func _carta(tela: TelaPartida, indice: int, vezes := 1) -> void:
	for _i in vezes:
		MontagemPelaTela.montar(tela, [indice])


func _comprar(tela: TelaPartida) -> void:
	MontagemPelaTela.comprar(tela)


func _comprar_duas_infantarias(tela: TelaPartida) -> void:
	_abrir(tela)
	MontagemPelaTela.montar_e_comprar(tela, [0, 0])


func _ultimo_comando(tela: TelaPartida) -> Comando:
	return tela.partida.comandos[tela.partida.comandos.size() - 1]


func test_painel_comeca_escondido_e_o_botao_provisorio_saiu() -> void:
	var tela := await _montar()
	assert_false(_painel(tela).visible)
	assert_null(tela.get_node_or_null("%BotaoTropaProvisorio"))


func test_toque_no_castelo_abre_e_o_chao_nao() -> void:
	var tela := await _montar()
	tela.tocar_no_mapa(tela.vista.na_tela(Vector2(2, -15)))
	assert_false(_painel(tela).visible, "chão fora do castelo")
	# #200: o castelo é tocado só pela caixa do corpo; o chão da área do castelo, fora dela, não abre o painel.
	# Com o castelo de 18 u (#201) a caixa cobre o chão até uns 4 u à frente do portão.
	var na_area_sem_corpo := Vector2(-2.4, -4.3)
	assert_lte(na_area_sem_corpo.distance_to(tela.partida.mapa.portao), tela.partida.mapa.raio_do_castelo)
	assert_false(tela.vista.castelo_na_tela(tela.vista.na_tela(na_area_sem_corpo)), "fora do corpo (o teste só vale assim)")
	tela.tocar_no_mapa(tela.vista.na_tela(na_area_sem_corpo))
	assert_false(_painel(tela).visible, "chão da área do castelo fora do corpo")
	tela.tocar_no_mapa(tela.vista.na_tela(Vector2(0, 0)))
	assert_true(_painel(tela).visible, "portão")
	_painel(tela).visible = false
	tela.tocar_no_mapa(tela.vista.na_tela(Vector2(5, 4)))
	assert_true(_painel(tela).visible, "corpo do castelo")


func test_clique_de_verdade_no_castelo_abre_o_painel() -> void:
	var tela := await _montar()
	var ponto := tela.vista.na_tela(Vector2(0, 0))
	for pressionado in [true, false]:
		var evento := InputEventMouseButton.new()
		evento.button_index = MOUSE_BUTTON_LEFT
		evento.pressed = pressionado
		evento.position = ponto
		evento.global_position = ponto
		_vp.push_input(evento)
	await wait_process_frames(1)
	assert_true(_painel(tela).visible)


func test_montar_duas_infantarias_e_comprar_tropa_compra_a_tropa_e_limpa_a_montagem() -> void:
	var tela := await _montar()
	_comprar_duas_infantarias(tela)
	assert_eq(tela.partida.tropas.em_campo.size(), 1)
	assert_eq(tela.partida.economia.comida, 860)
	assert_eq(_ultimo_comando(tela).nome, &"comprar_tropa")
	assert_eq(_ultimo_comando(tela).dados["origem"], &"montagem")
	tela._process(0.05)
	assert_eq(_painel(tela).composicao().quantidade(), 0)
	assert_true(_painel(tela).visible)


func test_a_tropa_comprada_aparece_no_desenho() -> void:
	var tela := await _montar()
	_comprar_duas_infantarias(tela)
	tela._process(0.05)
	assert_eq(tela.desenho_de_tropas.pecas_visiveis(), 2)


# #203: Repetir carrega a última tropa na montagem e não compra; a compra vem do Treinar tropa.
func test_repetir_carrega_a_ultima_tropa_e_a_compra_vem_do_botao() -> void:
	var tela := await _montar()
	_comprar_duas_infantarias(tela)
	tela._process(0.05)
	var comandos := tela.partida.comandos.size()
	tela.get_node("%BotaoRepetir").pressed.emit()
	assert_eq(tela.partida.tropas.em_campo.size(), 1, "Repetir não compra")
	assert_eq(tela.partida.economia.comida, 860, "Repetir não paga")
	assert_eq(tela.partida.comandos.size(), comandos, "Repetir não é comando")
	assert_eq(_painel(tela).composicao().unidades, tela.partida.ultima_tropa(), "carregou a última")
	_comprar(tela)
	assert_eq(tela.partida.tropas.em_campo.size(), 2)
	assert_eq(tela.partida.economia.comida, 720)
	assert_eq(_ultimo_comando(tela).dados["origem"], &"repetir")
	assert_eq(tela.partida.registro.compras_por_repetir, 1)
	assert_eq(_painel(tela).composicao().quantidade(), 0, "a montagem esvazia depois da compra")


func test_repetir_alterado_vira_compra_por_montagem() -> void:
	var tela := await _montar()
	_comprar_duas_infantarias(tela)
	tela._process(0.05)
	tela.get_node("%BotaoRepetir").pressed.emit()
	_carta(tela, 1)
	_comprar(tela)
	assert_eq(_ultimo_comando(tela).dados["origem"], &"montagem")
	assert_eq(tela.partida.registro.compras_por_repetir, 0)
	assert_eq(tela.partida.registro.compras_por_montagem, 2)
	assert_eq(tela.partida.tropas.em_campo[1].fichas().size(), 3)


## A segunda linha do Treinar tropa diz sempre que a tropa espera no portão (#233, #252), na fase de
## teste e no mapa da praia, também nos quadros seguintes.
## Mudou no #252: antes conferia também depois de mudar por fora a regra que escolhia antes o ponto das
## próximas compras; a regra saiu.
func test_o_botao_comprar_tropa_diz_sempre_que_a_tropa_espera_no_portao() -> void:
	for praia in [false, true]:
		var tela := await _montar(1920, praia)
		_abrir(tela)
		assert_eq(MontagemPelaTela.botao_de_comprar(tela).text, "Confirmar Tropa\nEscolha 2 unidades")
		_carta(tela, 0, 2)
		assert_eq(MontagemPelaTela.botao_de_comprar(tela).text, "Confirmar Tropa · 140 de Comida\nA tropa espera no portão")
		for _quadro in 3:
			tela._process(0.05)
			assert_eq(MontagemPelaTela.botao_de_comprar(tela).text, "Confirmar Tropa · 140 de Comida\nA tropa espera no portão",
					"nos quadros seguintes, praia %s" % praia)


func test_o_saldo_nao_muda_durante_a_montagem() -> void:
	var tela := await _montar()
	_abrir(tela)
	for i in 10:
		_carta(tela, i % 2)
		tela._process(0.05)
	assert_eq(tela.partida.economia.comida, 1000)
	assert_eq(_painel(tela).composicao().quantidade(), 10)


func test_compra_recusada_pela_partida_mantem_montagem_e_painel() -> void:
	var tela := await _montar()
	_abrir(tela)
	_carta(tela, 0, 2)
	tela.partida.relogio.pausar_tatica()
	_comprar(tela)
	assert_eq(tela.partida.tropas.em_campo.size(), 0)
	assert_eq(_painel(tela).composicao().quantidade(), 2)
	assert_true(_painel(tela).visible)


func test_abrir_um_painel_fecha_o_outro() -> void:
	var tela := await _montar()
	_abrir(tela)
	tela.tocar_sinalizador(0, 1000)
	assert_true(tela.get_node("%PainelDaOnda").visible)
	assert_false(_painel(tela).visible)
	_abrir(tela)
	assert_true(_painel(tela).visible)
	assert_false(tela.get_node("%PainelDaOnda").visible)


func test_fechar_e_reabrir_mantem_a_montagem() -> void:
	var tela := await _montar()
	_abrir(tela)
	_carta(tela, 0, 3)
	tela.get_node("%BotaoFecharCastelo").pressed.emit()
	assert_false(_painel(tela).visible)
	_abrir(tela)
	assert_eq(_painel(tela).composicao().quantidade(), 3)


func test_partida_encerrada_fecha_o_painel_e_ele_nao_abre_mais() -> void:
	var tela := await _montar()
	_abrir(tela)
	tela.partida.desistir()
	tela._process(0.0)
	assert_false(_painel(tela).visible)
	tela.tocar_no_mapa(tela.vista.na_tela(Vector2(0, 0)))
	assert_false(_painel(tela).visible)
	_abrir(tela)
	assert_false(_painel(tela).visible, "nem pela base do corpo")


func test_com_o_painel_aberto_a_area_do_mapa_nao_muda() -> void:
	var tela := await _montar()
	var antes := tela.vista.camera.global_transform
	_abrir(tela)
	await wait_process_frames(2)
	assert_eq(tela.vista.camera.global_transform, antes)


func test_painel_aberto_cabe_na_tela_e_nao_cobre_a_barra_do_topo() -> void:
	for altura in ALTURAS:
		var tela := await _montar(altura)
		_abrir(tela)
		await wait_process_frames(2)
		var rect := _painel(tela).get_global_rect()
		assert_true(Rect2(0, 0, 1080, altura).encloses(rect), "painel dentro da tela em %d (%s)" % [altura, rect])
		assert_false(rect.intersects(tela.get_node("%BarraDoTopo").get_global_rect()), "barra do topo em %d" % altura)


func test_painel_aberto_nao_cobre_os_sinalizadores_nos_celulares() -> void:
	# Em 1080 x 1440 (tablet 3:4, só rede de segurança) o painel de tamanho confortável pode
	# cobrir os sinalizadores; nos celulares de 9:16 a 9:21 não. No mapa do jogo (#199: preso embaixo).
	for altura in [1920, 2340, 2520]:
		var tela := await _montar(altura, true)
		_abrir(tela)
		await wait_process_frames(2)
		var rect := _painel(tela).get_global_rect()
		for sinalizador: Button in tela.get_node("%Sinalizadores").get_children():
			assert_false(rect.intersects(sinalizador.get_global_rect()), "%s em %d" % [sinalizador.name, altura])


func test_comprar_duas_vezes_seguidas_compra_uma_tropa_so() -> void:
	var tela := await _montar()
	_abrir(tela)
	_carta(tela, 0, 2)
	_comprar(tela)
	_comprar(tela)
	assert_eq(tela.partida.tropas.em_campo.size(), 1)
	assert_eq(tela.partida.economia.comida, 860)


func _clicar(posicao: Vector2) -> void:
	for pressionado in [true, false]:
		var evento := InputEventMouseButton.new()
		evento.button_index = MOUSE_BUTTON_LEFT
		evento.pressed = pressionado
		evento.position = posicao
		evento.global_position = posicao
		_vp.push_input(evento)
	await wait_process_frames(1)


## Um clique que vazasse do painel para o mapa seria um toque no chão: sem seleção, toque no vazio, que
## fecha o painel (#200). Em 1440 de altura o painel cobre chão do mapa; nas telas altas ele fica todo
## abaixo do chão e nada vazaria.
func _painel_aberto_em_1440() -> TelaPartida:
	var tela := await _montar(1440)
	_abrir(tela)
	await wait_process_frames(2)
	return tela


func test_clique_de_verdade_na_carta_acrescenta_e_nao_vaza_para_o_mapa() -> void:
	var tela := await _painel_aberto_em_1440()
	var carta: Vector2 = tela.get_node("%Carta0").get_global_rect().get_center()
	assert_true(tela.vista.toca_o_chao(carta))
	# No corpo do castelo, o toque que vazasse reabriria o painel e o teste não veria o vazamento.
	assert_false(tela.vista.castelo_na_tela(carta), "fora do corpo do castelo (o teste só vale assim)")
	await _clicar(carta)
	assert_eq(_painel(tela).composicao().quantidade(), 1)
	assert_eq(tela.partida.comandos.size(), 0)
	assert_true(_painel(tela).visible, "o toque não vazou para o mapa (lá, seria vazio e fecharia)")


## #280: o toque de verdade no mais e no menos da carta não vaza para o mapa e não põe unidade; o toque na
## carta depois põe as unidades do multiplicador.
func test_clique_de_verdade_no_mais_nao_vaza_nem_poe_unidade_e_a_carta_poe_as_do_multiplicador() -> void:
	var tela := await _painel_aberto_em_1440()
	var mais: Control = tela.get_node("%MaisDaCarta0")
	var ponto_do_mais := mais.get_global_rect().get_center()
	assert_true(tela.vista.toca_o_chao(ponto_do_mais))
	assert_false(tela.vista.castelo_na_tela(ponto_do_mais), "fora do corpo do castelo (o teste só vale assim)")
	await _clicar(ponto_do_mais)
	await _clicar(ponto_do_mais)
	assert_eq(_painel(tela).multiplicador_da_carta(0), 3)
	assert_eq(_painel(tela).composicao().quantidade(), 0, "o mais não põe unidade")
	assert_eq(tela.partida.comandos.size(), 0)
	assert_true(_painel(tela).visible, "o toque não vazou para o mapa")
	await _clicar((tela.get_node("%Carta0") as Control).get_global_rect().get_center())
	assert_eq(_painel(tela).composicao().quantidade(), 3, "a carta pôs as três")


## O Selecionar da carta (arrumação de 19/12/2026, pedido do John, #284): um clique de verdade nele põe as
## unidades do multiplicador uma vez só (o toque não chega também à carta) e não vaza para o mapa.
func test_clique_de_verdade_no_selecionar_poe_as_do_multiplicador_uma_vez_e_nao_vaza() -> void:
	var tela := await _painel_aberto_em_1440()
	var selecionar: Control = tela.get_node("%SelecionarCarta1")
	var ponto := selecionar.get_global_rect().get_center()
	assert_true(tela.vista.toca_o_chao(ponto))
	assert_false(tela.vista.castelo_na_tela(ponto), "fora do corpo do castelo (o teste só vale assim)")
	await _clicar(ponto)
	assert_eq(_painel(tela).composicao().quantidade(), 1, "um clique, uma unidade")
	await _clicar(tela.get_node("%MaisDaCarta1").get_global_rect().get_center())
	await _clicar(ponto)
	assert_eq(_painel(tela).composicao().quantidade(), 3, "com ×2, mais duas")
	assert_eq(tela.partida.comandos.size(), 0)
	assert_true(_painel(tela).visible, "o toque não vazou para o mapa")


## #280 (GDD v0.11, §7.2): o Repetir carrega a última tropa mesmo sem recurso; o Treinar tropa fica
## desligado, vermelho e com "Falta Comida", e nada é cobrado. Com o recurso de volta, treina.
func test_repetir_sem_recurso_carrega_a_ultima_e_o_treinar_so_liga_quando_ha_recurso() -> void:
	var tela := await _montar()
	_comprar_duas_infantarias(tela)
	tela._process(0.05)
	tela.partida.economia.comida = 50
	tela._process(0.05)
	var repetir: Button = tela.get_node("%BotaoRepetir")
	assert_false(repetir.disabled, "ligado, mesmo sem recurso")
	repetir.pressed.emit()
	assert_eq(_painel(tela).composicao().unidades, tela.partida.ultima_tropa(), "carregou a última inteira")
	var treinar := MontagemPelaTela.botao_de_comprar(tela)
	assert_true(treinar.disabled)
	assert_eq(treinar.find_child("Detalhe", true, false).text, "Falta Comida")
	assert_eq((treinar.get_theme_stylebox("disabled") as StyleBoxFlat).bg_color, PainelDoCastelo.COR_DA_CARTA_SEM_SALDO)
	var comandos := tela.partida.comandos.size()
	_comprar(tela)
	assert_eq(tela.partida.comandos.size(), comandos, "nada foi pedido")
	assert_eq(tela.partida.economia.comida, 50, "nada foi cobrado")
	tela.partida.economia.comida = 1000
	tela._process(0.05)
	assert_false(treinar.disabled)
	_comprar(tela)
	assert_eq(tela.partida.tropas.em_campo.size(), 2)
	assert_eq(_ultimo_comando(tela).dados["origem"], &"repetir")


func test_clique_numa_area_vazia_do_painel_nao_vaza_para_o_mapa() -> void:
	var tela := await _painel_aberto_em_1440()
	# Mudou em 19/12/2026, pedido do John (arrumação do painel, #284): o painel ficou mais alto e, em 1440, a
	# borda de cima dele caiu sobre o rio, onde não há chão. O ponto vazio passou a ser a faixa do título
	# "Unidades Disponíveis", à direita do texto (o rótulo não pega o toque; o painel pega); antes, a borda de
	# cima do painel, no meio.
	var titulo := (tela.get_node("%TituloDasUnidades") as Control).get_global_rect()
	var ponto := Vector2(titulo.get_center().x + 200, titulo.get_center().y)
	assert_true(tela.vista.toca_o_chao(ponto))
	assert_false(tela.vista.castelo_na_tela(ponto), "fora do corpo do castelo (o teste só vale assim)")
	await _clicar(ponto)
	assert_eq(tela.partida.comandos.size(), 0)
	assert_true(_painel(tela).visible, "não fecha")
	assert_eq(_painel(tela).composicao().quantidade(), 0)


func test_toque_no_alto_do_corpo_do_castelo_abre_o_painel() -> void:
	var tela := await _montar()
	var fase := tela.partida.fase
	var alto := tela.vista.camera.unproject_position(Vector3(fase.portao.x + 6.5, VistaDoMapa.ALTURA_DO_CASTELO, fase.portao.y))
	tela.tocar_no_mapa(alto)
	assert_true(_painel(tela).visible)


## T13 (#166): na tela inteira, o Treinar tropa com o pior texto (tropa cheia de cavalarias; o destino é
## um só desde o #233) cabe no botão, sem cortar, nas quatro alturas.
func test_o_comprar_tropa_cabe_nas_quatro_alturas_com_o_pior_texto() -> void:
	for altura in ALTURAS:
		var tela := await _montar(altura)
		tela.partida.economia.comida = 100000
		_abrir(tela)
		_carta(tela, 2, Composicao.MAXIMO_DE_UNIDADES)
		tela._process(0.05)
		await wait_process_frames(2)
		var botao: Button = MontagemPelaTela.botao_de_comprar(tela)
		var contexto := "altura %d" % altura
		assert_eq(botao.text, "Confirmar Tropa · 1100 de Comida\nA tropa espera no portão", contexto)
		assert_false(botao.disabled, contexto)
		assert_gte(botao.get_global_rect().size.y, 120.0, contexto)
		var acao: Label = botao.find_child("Acao", true, false)
		var detalhe: Label = botao.find_child("Detalhe", true, false)
		assert_eq(acao.get_line_count(), 1, contexto)
		assert_eq(detalhe.get_line_count(), 1, contexto)
		var conteudo := botao.get_child(0) as Control
		assert_lte(conteudo.get_global_rect().size.y, botao.get_global_rect().size.y, contexto + ": o texto cabe na altura do botão")
		assert_lte(botao.get_global_rect().end.x, 1080.0, contexto)


# --- T13 (#166): a tropa que espera no portão ---

const AVISO := "Tropa no portão: feche e toque nela"
const ROTA_A := Vector2(0, -15)
const ROTA_B := Vector2(-15, 0)
const ROTA_C := Vector2(15, 0)


## A segunda linha do Treinar tropa, onde o aviso aparece.
func _texto_do_alto(tela: TelaPartida) -> String:
	return MontagemPelaTela.botao_de_comprar(tela).find_child("Detalhe", true, false).text


func _centro_da_tropa(tela: TelaPartida, tropa: Tropa) -> Vector2:
	return tela.desenho_de_tropas.area_na_tela(tropa, tela.vista.camera).get_center()


func test_comprar_avisa_que_a_tropa_espera_no_portao() -> void:
	var tela := await _montar()
	_comprar_duas_infantarias(tela)
	assert_eq(_texto_do_alto(tela), AVISO)
	tela._process(0.05)
	assert_eq(_texto_do_alto(tela), AVISO, "o aviso fica nos quadros seguintes")
	assert_eq(tela.partida.tropas.em_campo.size(), 1)


func test_o_aviso_sai_na_proxima_acao_no_painel() -> void:
	var tela := await _montar()
	_comprar_duas_infantarias(tela)
	_carta(tela, 1)
	assert_ne(_texto_do_alto(tela), AVISO)
	assert_eq(_painel(tela).composicao().quantidade(), 1, "os lugares voltam, com a unidade tocada")


func test_o_aviso_nao_volta_ao_reabrir_o_painel() -> void:
	var tela := await _montar()
	_comprar_duas_infantarias(tela)
	tela.get_node("%BotaoFecharCastelo").pressed.emit()
	_abrir(tela)
	assert_ne(_texto_do_alto(tela), AVISO)


## Várias compras seguidas com o painel aberto: cada compra aceita traz o aviso, a montagem seguinte
## o troca pelo destino, e os dois ficam certos quadro a quadro.
func test_compras_seguidas_com_o_painel_aberto_alternam_aviso_e_destino() -> void:
	var tela := await _montar()
	_abrir(tela)
	for vez in 4:
		_carta(tela, 0, 2)
		tela._process(0.05)
		assert_eq(_texto_do_alto(tela), "A tropa espera no portão", "montagem %d" % vez)
		_comprar(tela)
		assert_eq(tela.partida.tropas.em_campo.size(), vez + 1, "compra %d aceita" % vez)
		for _quadro in 3:
			tela._process(0.05)
			assert_eq(_texto_do_alto(tela), AVISO, "compra %d, quadros seguintes" % vez)


func test_compra_recusada_nao_mostra_o_aviso() -> void:
	var tela := await _montar()
	_abrir(tela)
	_carta(tela, 0, 2)
	tela.partida.relogio.pausar_tatica()
	_comprar(tela)
	assert_ne(_texto_do_alto(tela), AVISO)


func test_o_aviso_cabe_na_largura_e_na_altura_do_texto_nas_quatro_alturas() -> void:
	for altura in ALTURAS:
		var tela := await _montar(altura)
		_comprar_duas_infantarias(tela)
		tela._process(0.05)
		await wait_process_frames(2)
		var botao := MontagemPelaTela.botao_de_comprar(tela)
		var rotulo: Label = botao.find_child("Detalhe", true, false)
		var contexto := "altura %d" % altura
		assert_eq(rotulo.text, AVISO, contexto)
		assert_eq(rotulo.get_line_count(), 1, contexto)
		var fonte := rotulo.get_theme_font("font")
		var tamanho := rotulo.get_theme_font_size("font_size")
		assert_gte(tamanho, 26, contexto)
		assert_lte(fonte.get_string_size(AVISO, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho).x, rotulo.get_global_rect().size.x, contexto)
		assert_lte(rotulo.get_global_rect().end.x, botao.get_global_rect().end.x, contexto)
		assert_lte((botao.get_child(0) as Control).get_global_rect().size.y, botao.get_global_rect().size.y, contexto)
		for i in Composicao.MAXIMO_DE_UNIDADES:
			assert_true(tela.get_node("%" + "Lugar%d" % i).is_visible_in_tree(), contexto + ": lugar %d à vista" % i)


## O caminho que o John descreveu, só por toques: comprar, fechar, tocar na tropa que espera no portão e
## tocar na rota.
func test_do_portao_toca_na_tropa_e_manda_para_a_rota_a() -> void:
	var tela := await _montar()
	_comprar_duas_infantarias(tela)
	tela.get_node("%BotaoFecharCastelo").pressed.emit()
	tela._process(0.05)
	var tropa := tela.partida.tropas.em_campo[0]
	assert_true(tela.partida.tropas.esta_no_ponto(tropa), "esperando no portão")
	tela.tocar_no_mapa(_centro_da_tropa(tela, tropa))
	assert_eq(tela.tropa_selecionada, tropa.id)
	tela.tocar_no_mapa(tela.vista.na_tela(ROTA_A))
	assert_eq(tela.partida.comandos[tela.partida.comandos.size() - 1].nome, &"mover_tropa")
	assert_eq(tropa.ponto_de_defesa.rota, 0)
	for _i in 20:
		tela._process(0.05)
	assert_false(tela.partida.tropas.esta_no_ponto(tropa), "saiu do portão")
	assert_ne(tela.partida.mapa.ponto_de(tropa.posicao), tela.partida.mapa.portao)


func test_tres_tropas_esperando_no_portao_cada_uma_vai_para_uma_rota_diferente() -> void:
	for altura in ALTURAS:
		var tela := await _montar(altura)
		tela.partida.economia.comida = 1000
		for _i in 3:
			_comprar_duas_infantarias(tela)
		tela.get_node("%BotaoFecharCastelo").pressed.emit()
		tela._process(0.05)
		var tropas: Array[Tropa] = tela.partida.tropas.em_campo.duplicate()
		assert_eq(tropas.size(), 3)
		var rotas := [ROTA_A, ROTA_B, ROTA_C]
		for i in 3:
			var contexto := "altura %d, tropa %d" % [altura, i]
			tela.tocar_no_mapa(_centro_da_tropa(tela, tropas[i]))
			assert_eq(tela.tropa_selecionada, tropas[i].id, contexto)
			tela.tocar_no_mapa(tela.vista.na_tela(rotas[i]))
			assert_eq(tropas[i].ponto_de_defesa.rota, i, contexto)


# --- Revisão da T13: a compra pela montagem que Repetir carregou segue a mesma regra do aviso ---

## Repetir carrega a última tropa e o Treinar tropa a compra (#203).
func _repetir(tela: TelaPartida) -> void:
	tela._process(0.05)
	tela.get_node("%BotaoRepetir").pressed.emit()
	_comprar(tela)


func test_repetir_mostra_o_aviso() -> void:
	var tela := await _montar()
	_comprar_duas_infantarias(tela)
	_carta(tela, 1)
	assert_ne(_texto_do_alto(tela), AVISO, "a ação seguinte tirou o aviso")
	_repetir(tela)
	assert_eq(tela.partida.tropas.em_campo.size(), 2)
	assert_eq(_texto_do_alto(tela), AVISO)


## #203: Repetir só carrega (e, como toda ação no painel, tira o aviso); a compra recusada não o traz.
func test_repetir_recusado_nao_muda_o_aviso() -> void:
	var tela := await _montar()
	_comprar_duas_infantarias(tela)
	tela._process(0.05)
	tela.partida.relogio.pausar_tatica()
	_repetir(tela)
	assert_eq(tela.partida.tropas.em_campo.size(), 1, "recusado")
	assert_eq(tela.partida.economia.comida, 860)
	assert_ne(_texto_do_alto(tela), AVISO, "a recusa não traz o aviso de volta")
	assert_eq(_painel(tela).composicao().quantidade(), 2, "a montagem fica para depois da pausa")


## Texto de botão sem corte: a largura e a altura que o texto pede, com a quebra de palavras, cabem
## dentro do botão menos as margens do estilo.
func _texto_do_botao_cabe(botao: Button, contexto: String) -> void:
	var estilo := botao.get_theme_stylebox("normal")
	var largura := botao.size.x - estilo.get_minimum_size().x
	var fonte := botao.get_theme_font("font")
	var tamanho := botao.get_theme_font_size("font_size")
	var pedido := fonte.get_multiline_string_size(botao.text, HORIZONTAL_ALIGNMENT_CENTER, largura, tamanho)
	assert_lte(pedido.x, largura, contexto + ": largura do texto")
	assert_lte(pedido.y, botao.size.y - estilo.get_minimum_size().y, contexto + ": altura do texto")


## Revisão da T13: Limpar e Repetir, com o Repetir no maior custo, seguem com 120 ou mais e sem corte.
func test_limpar_e_repetir_cabem_nas_quatro_alturas_com_o_maior_custo() -> void:
	for altura in ALTURAS:
		var tela := await _montar(altura)
		tela.partida.economia.comida = 100000
		var cavalarias: Array[FichaUnidade] = []
		for _i in Composicao.MAXIMO_DE_UNIDADES:
			cavalarias.append(Fabrica.cavalaria())
		assert_eq(tela.partida.comprar_tropa(cavalarias), Recusa.NENHUMA)
		_abrir(tela)
		_carta(tela, 2, 2)
		tela._process(0.05)
		await wait_process_frames(2)
		var contexto := "altura %d" % altura
		var repetir: Button = tela.get_node("%BotaoRepetir")
		var limpar: Button = tela.get_node("%BotaoLimpar")
		assert_eq(repetir.text, "Repetir (1100)", contexto)
		assert_false(repetir.disabled, contexto)
		assert_false(limpar.disabled, contexto)
		for botao in [repetir, limpar]:
			assert_gte(botao.get_global_rect().size.x, 120.0, contexto + ": " + botao.name)
			assert_gte(botao.get_global_rect().size.y, 120.0, contexto + ": " + botao.name)
			_texto_do_botao_cabe(botao, contexto + ": " + botao.name)


## Revisão da T13: o saldo muda por fora com o painel aberto e o botão acompanha no quadro seguinte.
func test_o_saldo_que_muda_por_fora_liga_e_desliga_o_comprar_com_o_motivo() -> void:
	var tela := await _montar()
	_abrir(tela)
	_carta(tela, 0, 2)
	tela.partida.economia.comida = 139
	tela._process(0.05)
	var botao: Button = MontagemPelaTela.botao_de_comprar(tela)
	assert_true(botao.disabled)
	assert_eq(botao.text, "Confirmar Tropa · 140 de Comida\nFalta Comida")
	tela.partida.economia.comida = 140
	tela._process(0.05)
	assert_false(botao.disabled)
	assert_eq(botao.text, "Confirmar Tropa · 140 de Comida\nA tropa espera no portão")
	assert_eq(botao.find_child("Detalhe", true, false).text, "A tropa espera no portão", "sem motivo")


# --- #203: abas, 10 lugares e Treinar tropa, na tela inteira ---

func test_abrir_o_castelo_mostra_as_abas_com_tropas_selecionada() -> void:
	var tela := await _montar()
	var painel := _abrir(tela)
	assert_eq(painel.aba(), PainelDoCastelo.Aba.TROPAS)
	assert_true(tela.get_node("%AbaTropas").is_visible_in_tree())
	assert_true(tela.get_node("%AbaEvolucoes").is_visible_in_tree())
	tela.get_node("%AbaEvolucoes").pressed.emit()
	tela.get_node("%BotaoFecharCastelo").pressed.emit()
	_abrir(tela)
	assert_eq(painel.aba(), PainelDoCastelo.Aba.TROPAS, "reabrir volta para Tropas")


## O caminho do John, só por toques de verdade: infantaria, arqueiro e cavalaria; tocar no lugar 2 (o
## arqueiro); comprar. A tropa nasce sem o arqueiro, na ordem dos lugares, e paga só as duas.
func test_montar_tirar_o_lugar_2_e_comprar_pela_tela_ate_a_partida() -> void:
	var tela := await _montar()
	_abrir(tela)
	await wait_process_frames(2)
	for nome in ["Carta0", "Carta1", "Carta2", "Lugar1"]:
		await _clicar(tela.get_node("%" + nome).get_global_rect().get_center())
	assert_true(_painel(tela).composicao().vagas()[1] == null, "o lugar 2 ficou vazio")
	tela._process(0.05)
	await wait_process_frames(1)
	await _clicar(MontagemPelaTela.botao_de_comprar(tela).get_global_rect().get_center())
	assert_eq(tela.partida.tropas.em_campo.size(), 1)
	var linhas := []
	for ficha in tela.partida.tropas.em_campo[0].fichas():
		linhas.append(ficha.linha)
	assert_eq(linhas, [FichaUnidade.Linha.INFANTARIA, FichaUnidade.Linha.CAVALARIA])
	assert_eq(tela.partida.economia.comida, 1000 - 70 - 110, "o custo das duas")
	assert_eq(_ultimo_comando(tela).dados["origem"], &"montagem")
	assert_true(_painel(tela).visible, "o painel continua aberto")
	for i in Composicao.MAXIMO_DE_UNIDADES:
		assert_null(_painel(tela).composicao().vagas()[i], "lugar %d vazio" % i)


## Só o botão compra: Repetir, trocar de aba, fechar e reabrir não mexem no saldo nem nas tropas.
func test_so_o_botao_comprar_tropa_compra() -> void:
	var tela := await _montar()
	_comprar_duas_infantarias(tela)
	tela._process(0.05)
	var comida := tela.partida.economia.comida
	var comandos := tela.partida.comandos.size()
	tela.get_node("%BotaoRepetir").pressed.emit()
	tela.get_node("%AbaEvolucoes").pressed.emit()
	tela.get_node("%AbaTropas").pressed.emit()
	tela.get_node("%BotaoFecharCastelo").pressed.emit()
	tela._process(0.05)
	_abrir(tela)
	tela._process(0.05)
	assert_eq(tela.partida.economia.comida, comida)
	assert_eq(tela.partida.tropas.em_campo.size(), 1)
	assert_eq(tela.partida.comandos.size(), comandos)
	assert_eq(_painel(tela).composicao().unidades, tela.partida.ultima_tropa(), "Repetir carregou a última")
	_comprar(tela)
	assert_eq(tela.partida.tropas.em_campo.size(), 2)
	assert_eq(_ultimo_comando(tela).dados["origem"], &"repetir")


## A ligação só conta "por Repetir" quando a lista enviada é a última tropa; senão, é montagem.
func test_repetida_com_lista_diferente_da_ultima_conta_como_montagem() -> void:
	var tela := await _montar()
	_comprar_duas_infantarias(tela)
	tela._process(0.05)
	var outra := Fabrica.lista([Fabrica.arqueiro(), Fabrica.arqueiro()])
	_painel(tela).comprar.emit(outra, PainelDoCastelo.Origem.ULTIMA_TROPA)
	assert_eq(_ultimo_comando(tela).dados["origem"], &"montagem")
	assert_eq(tela.partida.registro.compras_por_repetir, 0)
	assert_eq(tela.partida.tropas.em_campo[1].fichas()[0].linha, FichaUnidade.Linha.ARQUEIRO, "comprou a lista enviada")
	_painel(tela).comprar.emit(tela.partida.ultima_tropa(), PainelDoCastelo.Origem.ULTIMA_TROPA)
	assert_eq(_ultimo_comando(tela).dados["origem"], &"repetir", "igual à última: por Repetir")


## Um ponto do mapa entre a barra do topo e o painel, fora dos sinalizadores e do castelo.
func _ponto_fora_do_painel(tela: TelaPartida, painel: Rect2) -> Vector2:
	var barra: Rect2 = tela.get_node("%BarraDoTopo").get_global_rect()
	for y in [barra.end.y + 30.0, (barra.end.y + painel.position.y) / 2.0, painel.position.y - 30.0]:
		for x in [540.0, 300.0, 780.0, 150.0, 930.0]:
			var ponto := Vector2(x, y)
			var livre := not tela.vista.castelo_na_tela(ponto)
			for sinalizador: Control in tela.get_node("%Sinalizadores").get_children():
				if sinalizador.get_global_rect().grow(20).has_point(ponto):
					livre = false
			if livre:
				return ponto
	return Vector2.INF


## De 1920 a 3000 (de 20 em 20), nas duas abas: o painel aberto não cobre a barra do topo nem os
## sinalizadores, e tocar fora dele fecha.
func test_de_1920_a_3000_o_painel_nao_cobre_barra_nem_sinalizadores_e_tocar_fora_fecha() -> void:
	var falhas: Array[String] = []
	var maior := 0.0
	# A menor distância entre o alto do painel e o que fica acima dele (barra ou sinalizador), e em que altura.
	var folga := Vector2(INF, 0)
	for altura in range(1920, 3001, 20):
		var tela := await _montar(altura, true)
		var sinalizadores := tela.get_node("%Sinalizadores").get_children()
		assert_gt(sinalizadores.size(), 0, "há sinalizadores em %d" % altura)
		for aba in ["AbaTropas", "AbaEvolucoes"]:
			_abrir(tela)
			tela.get_node("%" + aba).pressed.emit()
			await wait_process_frames(2)
			var rect := _painel(tela).get_global_rect()
			maior = maxf(maior, rect.size.y)
			var contexto := "%d, %s (%s)" % [altura, aba, rect]
			var de_cima: float = tela.get_node("%BarraDoTopo").get_global_rect().end.y
			for sinalizador: Control in sinalizadores:
				de_cima = maxf(de_cima, sinalizador.get_global_rect().end.y)
			if rect.position.y - de_cima < folga.x:
				folga = Vector2(rect.position.y - de_cima, altura)
			if not Rect2(0, 0, 1080, altura).encloses(rect):
				falhas.append("fora da tela: " + contexto)
			if rect.intersects(tela.get_node("%BarraDoTopo").get_global_rect()):
				falhas.append("barra do topo: " + contexto)
			for sinalizador: Control in sinalizadores:
				if rect.intersects(sinalizador.get_global_rect()):
					falhas.append("%s: %s" % [sinalizador.name, contexto])
			var fora := _ponto_fora_do_painel(tela, rect)
			if fora == Vector2.INF:
				falhas.append("sem ponto fora: " + contexto)
				continue
			await _clicar(fora)
			if _painel(tela).visible:
				falhas.append("tocar fora em %s não fechou: %s" % [fora, contexto])
		_vp.queue_free()
	assert_eq(falhas, [] as Array[String])
	gut.p("altura do painel: %.0f; menor folga até a barra ou um sinalizador: %.0f px, em %d" % [maior, folga.x, folga.y])


# --- #272: a aba Eras e Tecnologias, na tela inteira ---

## Dois cliques de verdade no botão (Evoluir, Confirmar) pagam a Fortificação e abrem a obra; o botão
## conta os segundos e, no fim da obra, a era nova acende.
func test_evoluir_a_era_pela_aba_com_cliques_de_verdade() -> void:
	var tela := await _montar()
	_abrir(tela)
	tela.get_node("%AbaEvolucoes").pressed.emit()
	tela._process(0.05)
	await wait_process_frames(2)
	var botao := tela.get_node("%BotaoEvoluirEra") as Button
	var ouro := tela.partida.economia.ouro
	await _clicar(botao.get_global_rect().get_center())
	tela._process(0.05)
	assert_eq(tela.partida.castelo.era_em_obra, 0, "o primeiro toque só pede confirmação")
	assert_eq(botao.text, "Confirmar: Fortificação · 500 de Ouro")
	await _clicar(botao.get_global_rect().get_center())
	tela._process(0.05)
	assert_eq(tela.partida.economia.ouro, ouro - 500)
	assert_eq(tela.partida.castelo.era_em_obra, 2)
	assert_eq(tela.partida.comandos[-1].nome, &"evoluir_era")
	assert_true(botao.disabled)
	assert_eq(botao.text, "Construindo Fortificação… 5 s")
	for _i in Relogio.passos_de(5.0):
		tela.partida.avancar_passo()
	tela._process(0.05)
	assert_eq(tela.partida.era, 2)
	assert_true(_painel(tela).eras.era_acesa(2))


## Fechar o painel no meio da confirmação: ao reabrir, o botão volta ao primeiro toque.
func test_fechar_cancela_a_confirmacao_da_era() -> void:
	var tela := await _montar()
	_abrir(tela)
	tela.get_node("%AbaEvolucoes").pressed.emit()
	tela._process(0.05)
	tela.get_node("%BotaoEvoluirEra").pressed.emit()
	tela.get_node("%BotaoFecharCastelo").pressed.emit()
	_abrir(tela)
	tela.get_node("%AbaEvolucoes").pressed.emit()
	tela._process(0.05)
	assert_eq((tela.get_node("%BotaoEvoluirEra") as Button).text, "Evoluir para Fortificação · 500 de Ouro")
	tela.get_node("%BotaoEvoluirEra").pressed.emit()
	assert_eq(tela.partida.castelo.era_em_obra, 0)


# --- #273: a evolução das tropas na carta, na tela inteira ---

## Com a Fortificação, a seta da carta abre a janela; Confirmar paga o Ouro, a linha evolui, a carta
## passa a mostrar a Comida nova e a compra seguinte sai evoluída.
func test_evoluir_a_infantaria_pela_carta() -> void:
	var tela := await _montar()
	tela.partida.era = 2
	_abrir(tela)
	tela._process(0.05)
	var seta := tela.get_node("%SetaDaCarta0") as Button
	assert_true(seta.is_visible_in_tree())
	assert_eq(seta.text, "▲ 130")
	var ouro := tela.partida.economia.ouro
	seta.pressed.emit()
	tela.get_node("%BotaoConfirmarEvolucao").pressed.emit()
	tela._process(0.05)
	assert_eq(tela.partida.economia.ouro, ouro - 130)
	assert_eq(tela.partida.nivel_da_linha(FichaUnidade.Linha.INFANTARIA), 1)
	assert_false(seta.visible, "a 2ª exige a Conquista")
	assert_eq((tela.get_node("%DivisaDaCarta0") as Label).text, "I")
	var detalhe := tela.get_node("%Carta0").find_child("Detalhe", true, false) as Label
	assert_true(detalhe.text.ends_with("84 de Comida"), detalhe.text)
	var comida := tela.partida.economia.comida
	_carta(tela, 0, 2)
	tela._process(0.05)
	_comprar(tela)
	assert_eq(tela.partida.economia.comida, comida - 168)
	assert_eq(tela.partida.tropas.em_campo[-1].unidades[0].ficha.nivel, 2)


## Sem a era, nenhuma carta mostra a seta.
func test_sem_a_fortificacao_nao_ha_seta_nas_cartas() -> void:
	var tela := await _montar()
	_abrir(tela)
	tela._process(0.05)
	for i in 3:
		assert_false(tela.get_node("%%SetaDaCarta%d" % i).visible, "carta %d" % i)



## Mudou em 18/12/2026, pedido do John (arte do painel, #300): a carta mostra o retrato da linha. O quadro parado da
## arte do mapa (#276) deixou de ser a imagem da carta e ficou como o recurso da linha sem retrato; as
## conferências dele continuam as mesmas, agora em `quadro_parado_da_linha` (antes em `imagem_da_carta`,
## no teste `test_na_tela_cada_carta_mostra_a_imagem_parada_da_unidade`).
func test_na_tela_cada_carta_mostra_o_retrato_e_o_quadro_parado_fica_de_recurso() -> void:
	var tela := await _montar()
	for i in 3:
		var linha: int = [FichaUnidade.Linha.INFANTARIA, FichaUnidade.Linha.ARQUEIRO, FichaUnidade.Linha.CAVALARIA][i]
		assert_eq(_painel(tela).imagem_da_carta(i), PainelDoCastelo.retrato_da_linha(linha), "carta %d" % i)
		var imagem := _painel(tela).quadro_parado_da_linha(linha)
		assert_not_null(imagem, "carta %d" % i)
		assert_true(imagem is AtlasTexture, "um quadro da folha")
		# Recortada em volta da figura, não a célula inteira com a folga das animações.
		var arte := tela.folhas.arte(FolhasDasUnidades.LADO_DO_JOGADOR, [FichaUnidade.Linha.INFANTARIA,
				FichaUnidade.Linha.ARQUEIRO, FichaUnidade.Linha.CAVALARIA][i])
		var regiao := (imagem as AtlasTexture).region
		assert_lte(regiao.size.y, float(arte.altura_visivel + 4), "carta %d" % i)
		assert_almost_eq(regiao.size.x, regiao.size.y, 0.01, "quadrada")
