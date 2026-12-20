extends "res://testes/apoio/base_de_tela.gd"
# O segundo toque com o herói selecionado (pedido do John em 20/12/2026): é sempre movimento, mesmo perto
# de outra tropa ou num ponto de torre; só o toque num inimigo (onde a mira mostra as espadas) é ordem de
# ataque. O toque no próprio herói continua tirando a seleção. As tropas comuns não mudam.

const Fabrica := preload("res://testes/apoio/fabrica.gd")
const TropaNoPonto := preload("res://testes/apoio/tropa_no_ponto.gd")
const CENA := preload("res://telas/partida/tela_partida.tscn")
## Um ponto de torre a 2 u da rota 0: o herói pode andar até ele. O (-10,-10) fica longe da rota.
const PONTO_DE_TORRE_NA_ROTA := Vector2(2, -10)
const PONTO_DE_TORRE_LONGE := Vector2(-10, -10)


func _montar() -> TelaPartida:
	var vp := SubViewport.new()
	vp.size = Vector2i(1080, 1920)
	add_child_autofree(vp)
	var tela: TelaPartida = CENA.instantiate()
	var fase := Fabrica.fase_com_heroi()
	fase.pontos_de_torre = PackedVector2Array([PONTO_DE_TORRE_LONGE, Vector2(10, -10), PONTO_DE_TORRE_NA_ROTA])
	tela.configurar_fase(fase)
	tela.configurar_cartas(Fabrica.lista([Fabrica.infantaria(), Fabrica.arqueiro(), Fabrica.cavalaria()]))
	vp.add_child(tela)
	tela.set_process(false)
	await wait_process_frames(2)
	return tela


func _heroi(tela: TelaPartida) -> Tropa:
	return tela.partida.heroi.tropa()


func _selecionar_o_heroi(tela: TelaPartida) -> void:
	(tela.get_node("%BotaoDoRetrato") as Button).pressed.emit()
	assert_eq(tela.tropa_selecionada, _heroi(tela).id)


func _outra_tropa(tela: TelaPartida) -> Tropa:
	assert_eq(tela.partida.comprar_preset(0), Recusa.NENHUMA)
	var tropa := TropaNoPonto.parar_no_ponto(tela.partida, tela.partida.tropas.em_campo.back(), Vector2(0, -15))
	tela._process(0.0)
	return tropa


func _comandos(tela: TelaPartida, nome: StringName) -> Array:
	return tela.partida.comandos.filter(func(c: Comando) -> bool: return c.nome == nome)


func test_com_o_heroi_selecionado_o_toque_perto_de_outra_tropa_move_o_heroi() -> void:
	var tela := await _montar()
	var outra := _outra_tropa(tela)
	_selecionar_o_heroi(tela)
	tela.tocar_no_mapa(tela.desenho_de_tropas.area_na_tela(outra, tela.vista.camera).get_center())
	var ordens := _comandos(tela, &"mover_tropa")
	assert_eq(ordens.size(), 1, "o toque vira ordem de movimento")
	if ordens.size() == 1:
		assert_eq(ordens[0].dados["tropa"], _heroi(tela).id, "quem anda é o herói")
	assert_ne(tela.tropa_selecionada, outra.id, "a outra tropa não é selecionada")


func test_com_o_heroi_selecionado_o_toque_no_ponto_de_torre_perto_da_rota_move_e_nao_abre_o_card() -> void:
	var tela := await _montar()
	_selecionar_o_heroi(tela)
	tela.tocar_no_mapa(tela.vista.na_tela(PONTO_DE_TORRE_NA_ROTA))
	assert_false(tela.get_node("%CardDaTorre").visible, "o card da torre não abre")
	assert_eq(_comandos(tela, &"mover_tropa").size(), 1, "o herói anda até lá")


func test_com_o_heroi_selecionado_o_ponto_de_torre_longe_da_rota_abre_o_card_como_antes() -> void:
	var tela := await _montar()
	_selecionar_o_heroi(tela)
	tela.tocar_no_mapa(tela.vista.na_tela(PONTO_DE_TORRE_LONGE))
	assert_true(tela.get_node("%CardDaTorre").visible, "aonde o herói não anda, o toque é da torre")
	assert_eq(_comandos(tela, &"mover_tropa").size(), 0)


func test_com_o_heroi_selecionado_o_toque_no_inimigo_e_ataque() -> void:
	var tela := await _montar()
	var inimigo := tela.partida.criar_inimigo(Fabrica.inimigo(), 1)
	inimigo.s = 5.0
	tela._process(0.0)
	_selecionar_o_heroi(tela)
	tela.tocar_no_mapa(tela.desenho.area_na_tela(inimigo, tela.vista.camera).get_center())
	var ataques := _comandos(tela, &"atacar_inimigo")
	assert_eq(ataques.size(), 1, "o toque no inimigo é ordem de ataque")
	if ataques.size() == 1:
		assert_eq(ataques[0].dados["tropa"], _heroi(tela).id)
	assert_eq(_comandos(tela, &"mover_tropa").size(), 0)


func test_o_toque_no_proprio_heroi_tira_a_selecao() -> void:
	var tela := await _montar()
	_selecionar_o_heroi(tela)
	tela.tocar_no_mapa(tela.desenho_de_tropas.area_na_tela(_heroi(tela), tela.vista.camera).get_center())
	assert_eq(tela.tropa_selecionada, 0)
	assert_eq(_comandos(tela, &"mover_tropa").size(), 0)


func test_a_tropa_comum_selecionada_continua_trocando_de_selecao_no_toque_em_outra_tropa() -> void:
	var tela := await _montar()
	var outra := _outra_tropa(tela)
	var heroi := _heroi(tela)
	tela.tocar_no_mapa(tela.desenho_de_tropas.area_na_tela(outra, tela.vista.camera).get_center())
	assert_eq(tela.tropa_selecionada, outra.id)
	tela.tocar_no_mapa(tela.desenho_de_tropas.area_na_tela(heroi, tela.vista.camera).get_center())
	assert_eq(tela.tropa_selecionada, heroi.id, "a comum não vira movimento: o toque seleciona")
	assert_eq(_comandos(tela, &"mover_tropa").size(), 0)
