extends "res://testes/apoio/base_de_tela.gd"
# Quem trata o toque no mapa e em que ordem (GDD §5.3, §9 e §13): o `RoteadorDoToque`.

const Fabrica := preload("res://testes/apoio/fabrica.gd")
const TropaNoPonto := preload("res://testes/apoio/tropa_no_ponto.gd")
const ToqueDireto := preload("res://testes/apoio/toque_direto.gd")
const CENA := preload("res://telas/partida/tela_partida.tscn")
const PONTO_DE_TORRE := Vector2(-10, -10)


func _fase() -> FichaFase:
	var grupos: Array[FichaGrupoDeOnda] = []
	for rota in 3:
		grupos.append(Fabrica.grupo(Fabrica.inimigo(), 2, rota))
	var ondas: Array[FichaOnda] = [Fabrica.onda(grupos)]
	return Fabrica.fase_com_ondas(ondas, 10.0)


func _montar() -> TelaPartida:
	var vp := SubViewport.new()
	vp.size = Vector2i(1080, 1920)
	add_child_autofree(vp)
	var tela: TelaPartida = CENA.instantiate()
	tela.configurar_fase(_fase())
	tela.configurar_cartas(Fabrica.lista([Fabrica.infantaria(), Fabrica.arqueiro(), Fabrica.cavalaria()]))
	vp.add_child(tela)
	tela.set_process(false)
	await wait_process_frames(2)
	return tela


## Estica a barra do topo até cobrir `ponto_da_tela`, como numa tela baixa em que ela passa sobre o
## mapa: sem a regra da barra, o toque ali seria tratado como toque no mapa.
func _cobrir_com_a_barra(tela: TelaPartida, ponto_da_tela: Vector2) -> void:
	var barra: Control = tela.get_node("%BarraDoTopo")
	barra.custom_minimum_size.y = ponto_da_tela.y + 40.0
	await wait_process_frames(2)
	assert_gt(barra.get_global_rect().end.y, ponto_da_tela.y, "a barra cobre o ponto (o teste só vale assim)")


func _tropa_selecionada(tela: TelaPartida) -> Tropa:
	assert_eq(tela.partida.comprar_preset(0), Recusa.NENHUMA)
	var tropa := TropaNoPonto.parar_no_ponto(tela.partida, tela.partida.tropas.em_campo.back(), Vector2(0, -15))
	tela.tocar_no_mapa(tela.desenho_de_tropas.area_na_tela(tropa, tela.vista.camera).get_center())
	assert_eq(tela.tropa_selecionada, tropa.id)
	return tropa


func _ordens(tela: TelaPartida) -> int:
	return tela.partida.comandos.filter(func(c: Comando) -> bool: return c.nome == &"mover_tropa").size()


func test_toque_na_barra_do_topo_com_tropa_selecionada_nao_manda_ordem() -> void:
	var tela := await _montar()
	var chao := tela.vista.na_tela(Vector2(2, -15))
	_tropa_selecionada(tela)
	await _cobrir_com_a_barra(tela, chao)
	tela.tocar_no_mapa(chao)
	assert_eq(_ordens(tela), 0)
	assert_ne(tela.tropa_selecionada, 0, "a seleção fica")


func test_toque_na_barra_do_topo_sem_selecao_nao_abre_o_castelo_nem_o_card() -> void:
	var tela := await _montar()
	var castelo := tela.vista.na_tela(Vector2(0, 0))
	var torre := tela.vista.na_tela(PONTO_DE_TORRE)
	await _cobrir_com_a_barra(tela, Vector2(0, maxf(castelo.y, torre.y)))
	tela.tocar_no_mapa(castelo)
	tela.tocar_no_mapa(torre)
	assert_eq(tela._paineis.aberto(), DonoDosPaineis.PainelAberto.NENHUM)


func test_com_tropa_selecionada_o_toque_no_ponto_de_torre_abre_o_card_e_nao_manda() -> void:
	var tela := await _montar()
	_tropa_selecionada(tela)
	tela.tocar_no_mapa(tela.vista.na_tela(PONTO_DE_TORRE))
	assert_true(tela.get_node("%CardDaTorre").visible)
	assert_eq(_ordens(tela), 0)


func test_toque_no_chao_sem_nada_nao_abre_painel_nem_manda() -> void:
	var tela := await _montar()
	tela.tocar_no_mapa(tela.vista.na_tela(Vector2(-10, 5)))
	assert_eq(tela._paineis.aberto(), DonoDosPaineis.PainelAberto.NENHUM)
	assert_eq(tela.partida.comandos.size(), 0)


# --- #200: uma seleção por vez, e o toque no vazio fecha o que está aberto ---
# Na fase de teste: portão (0, 0), raio do castelo 5, rotas de 2 u de largura (a área de movimento vai
# até 2 u do eixo); a rota 1 corre em y = 0 de x = -25 a -5. (-15, -15) é areia entre rotas.

const VAZIO := Vector2(-15, -15)
## Na área do castelo (o círculo de raio 5 da fábrica) e fora da caixa do corpo: com o castelo de 18 u
## (#201) a caixa cobre, na tela, o chão até uns 4 u à frente do portão.
const AREA_DO_CASTELO_SEM_CORPO := Vector2(-2.4, -4.3)


func _tocar(tela: TelaPartida, ponto_do_mapa: Vector2) -> void:
	tela.tocar_no_mapa(tela.vista.na_tela(ponto_do_mapa))


## O painel do castelo, aberto pelo toque no corpo dele.
func _abrir_o_castelo(tela: TelaPartida) -> void:
	ToqueDireto.tocar_no_castelo(tela)
	assert_eq(tela._paineis.aberto(), DonoDosPaineis.PainelAberto.CASTELO, "o toque no corpo abre o painel")


func _nada_aberto(tela: TelaPartida, contexto: String) -> void:
	assert_eq(tela._paineis.aberto(), DonoDosPaineis.PainelAberto.NENHUM, contexto + ": nenhum painel")
	assert_eq(tela.tropa_selecionada, 0, contexto + ": nenhuma tropa")


func test_com_tropa_selecionada_o_eixo_e_a_beira_da_rota_movem() -> void:
	for ponto in [Vector2(-15, 0), Vector2(-15, 1.9), Vector2(-15, -1.9)]:
		var tela := await _montar()
		var tropa := _tropa_selecionada(tela)
		_tocar(tela, ponto)
		assert_eq(_ordens(tela), 1, "ordem em %s" % ponto)
		assert_eq(tropa.ponto_de_defesa.rota, 1, "na rota 1 em %s" % ponto)


func test_com_tropa_selecionada_fora_da_area_fecha_a_selecao_e_nao_faz_mais_nada() -> void:
	# Logo depois da beira, a areia entre rotas, o mar e o escuro fora do chão.
	var tela := await _montar()
	var longe := tela.vista.na_tela(Vector2(-30, -30)) + Vector2(-200, 0)
	assert_false(tela.vista.toca_o_chao(longe), "o escuro não é chão (o teste só vale assim)")
	for ponto in [tela.vista.na_tela(Vector2(-15, 2.3)), tela.vista.na_tela(VAZIO),
			tela.vista.na_tela(Vector2(-15, -28.5)), longe]:
		var tropa := _tropa_selecionada(tela)
		tela.tocar_no_mapa(ponto)
		assert_eq(_ordens(tela), 0, "nenhuma ordem em %s" % ponto)
		_nada_aberto(tela, "fora da área em %s" % ponto)
		assert_eq(tropa.ponto_de_defesa.rota, 0, "a tropa fica onde estava")


## Com tropa selecionada, o chão da área do castelo (fora do corpo) continua sendo ordem para o ponto
## tocado; o corpo do castelo, na base ou no alto, tira a seleção e abre o painel, sem ordem (#225,
## decisão #216: antes era ordem para o portão).
func test_com_tropa_selecionada_a_area_do_castelo_move_e_o_corpo_dele_abre_o_painel() -> void:
	var tela := await _montar()
	assert_false(tela.vista.castelo_na_tela(tela.vista.na_tela(AREA_DO_CASTELO_SEM_CORPO)), "fora do corpo (o teste só vale assim)")
	var tropa := _tropa_selecionada(tela)
	_tocar(tela, AREA_DO_CASTELO_SEM_CORPO)
	assert_eq(_ordens(tela), 1, "na área do castelo")
	assert_true(tropa.ponto_de_defesa.esta_no_castelo())
	assert_lt(tela.partida.mapa.ponto_de(tropa.ponto_de_defesa).distance_to(AREA_DO_CASTELO_SEM_CORPO), 0.01, "no ponto tocado")
	var meio := tela.vista.centro_do_castelo_na_tela()
	var alto := Vector2(meio.get_center().x, meio.position.y + 2.0)
	for ponto in [alto, ToqueDireto.ponto_do_castelo(tela)]:
		tela._paineis.fechar()
		tela.tocar_no_mapa(tela.desenho_de_tropas.area_na_tela(tropa, tela.vista.camera).get_center())
		assert_eq(tela.tropa_selecionada, tropa.id)
		tela.tocar_no_mapa(ponto)
		assert_eq(_ordens(tela), 1, "o corpo do castelo em %s não manda a tropa" % ponto)
		assert_eq(tela.tropa_selecionada, 0, "tira a seleção em %s" % ponto)
		assert_eq(tela._paineis.aberto(), DonoDosPaineis.PainelAberto.CASTELO, "e abre o painel em %s" % ponto)
	assert_lt(tela.partida.mapa.ponto_de(tropa.ponto_de_defesa).distance_to(AREA_DO_CASTELO_SEM_CORPO), 0.01, "a tropa segue para o ponto da ordem")


## Pedido do John em 27/12/2026: só o meio do castelo o abre. O gramado logo acima da muralha manda a tropa ao ponto
## tocado (antes abria o castelo) e as torres dos lados mandam ao portão.
func test_so_o_meio_do_castelo_abre_e_o_resto_manda_a_tropa() -> void:
	var tela := await _montar()
	var corpo := tela.vista.area_do_castelo_na_tela()
	var meio := tela.vista.centro_do_castelo_na_tela()
	assert_true(corpo.encloses(meio) and meio.size.x < corpo.size.x * 0.7)
	assert_gt(corpo.position.y, tela.vista.na_tela(tela.partida.mapa.portao).y, "o portão, onde as tropas esperam, fica fora")
	var tropa := _tropa_selecionada(tela)
	for heroi in [false, true]:
		for lado in [corpo.position.x + 5.0, corpo.end.x - 5.0]:
			tela.tocar_no_mapa(Vector2(lado, corpo.get_center().y))
			assert_eq(tela._paineis.aberto(), DonoDosPaineis.PainelAberto.NENHUM)
			tela._selecao.selecionar(tropa.id)
			tela.tocar_no_mapa(Vector2(lado, corpo.get_center().y))
			assert_eq(tela.tropa_selecionada, 0)
			assert_lt(tela.partida.mapa.ponto_de(tropa.ponto_de_defesa).distance_to(tela.partida.mapa.portao), 0.01, "ao portão")
		var gramado := tela.vista.na_tela(tela.partida.mapa.portao + Vector2(1.0, 0.8))
		tela._selecao.selecionar(tropa.id)
		tela.tocar_no_mapa(gramado)
		assert_eq(tela._paineis.aberto(), DonoDosPaineis.PainelAberto.NENHUM)
		assert_lt(tela.partida.mapa.ponto_de(tropa.ponto_de_defesa).distance_to(tela.vista.no_mapa(gramado)), 0.01, "ao ponto tocado")
		tropa = tela.partida.heroi.tropa()
		if tropa == null:
			return


func test_sem_nada_aberto_o_corpo_do_castelo_abre_o_painel_e_o_chao_da_area_nao() -> void:
	var tela := await _montar()
	_tocar(tela, AREA_DO_CASTELO_SEM_CORPO)
	assert_eq(tela._paineis.aberto(), DonoDosPaineis.PainelAberto.NENHUM, "o chão da área do castelo, fora do corpo, não abre")
	_tocar(tela, VAZIO)
	_nada_aberto(tela, "o vazio sem nada aberto")
	assert_eq(tela.partida.comandos.size(), 0)
	_abrir_o_castelo(tela)


func test_com_o_card_aberto_o_vazio_fecha_a_tropa_troca_e_outra_torre_troca_o_card() -> void:
	var tela := await _montar()
	_tocar(tela, PONTO_DE_TORRE)
	assert_true(tela.get_node("%CardDaTorre").visible)
	_tocar(tela, VAZIO)
	_nada_aberto(tela, "vazio com o card")
	_tocar(tela, PONTO_DE_TORRE)
	_tocar(tela, Vector2(10, -10))
	assert_true(tela.get_node("%CardDaTorre").visible, "outra torre troca o card")
	assert_eq(tela.desenho_de_torres.centro_do_raio(), Vector2(10, -10))
	var tropa := _tropa_selecionada(tela)
	assert_false(tela.get_node("%CardDaTorre").visible, "selecionar a tropa fecha o card")
	assert_eq(tela.tropa_selecionada, tropa.id)
	assert_eq(_ordens(tela), 0)


func test_com_o_painel_do_castelo_aberto_o_vazio_fecha() -> void:
	var tela := await _montar()
	_abrir_o_castelo(tela)
	var ponto := tela.vista.na_tela(VAZIO)
	assert_false(tela.get_node("%PainelDoCastelo").get_global_rect().has_point(ponto), "o painel não cobre o ponto")
	tela.tocar_no_mapa(ponto)
	_nada_aberto(tela, "vazio com o castelo")


func test_com_o_painel_da_onda_aberto_o_vazio_fecha() -> void:
	var tela := await _montar()
	tela.tocar_sinalizador(0, 1000)
	assert_true(tela.get_node("%PainelDaOnda").visible)
	_tocar(tela, VAZIO)
	_nada_aberto(tela, "vazio com a onda")


func test_abrir_o_card_ou_o_castelo_tira_a_selecao_e_selecionar_fecha_os_paineis() -> void:
	var tela := await _montar()
	_tropa_selecionada(tela)
	_tocar(tela, PONTO_DE_TORRE)
	assert_true(tela.get_node("%CardDaTorre").visible)
	assert_eq(tela.tropa_selecionada, 0, "o card tira a seleção")
	_tropa_selecionada(tela)
	ToqueDireto.tocar_no_castelo(tela)
	assert_eq(tela._paineis.aberto(), DonoDosPaineis.PainelAberto.CASTELO)
	assert_eq(tela.tropa_selecionada, 0, "o castelo tira a seleção")
	_tropa_selecionada(tela)
	assert_eq(tela._paineis.aberto(), DonoDosPaineis.PainelAberto.NENHUM, "selecionar fecha o castelo")
	tela.tocar_sinalizador(0, 1000)
	assert_eq(tela.tropa_selecionada, 0, "o painel da onda tira a seleção")
	_tropa_selecionada(tela)
	assert_eq(tela._paineis.aberto(), DonoDosPaineis.PainelAberto.NENHUM, "selecionar fecha a onda")
	assert_eq(_ordens(tela), 0)


func test_em_pausa_tatica_o_vazio_fecha_a_selecao_e_o_card_e_nenhuma_ordem_passa() -> void:
	var tela := await _montar()
	var tropa := _tropa_selecionada(tela)
	tela.partida.relogio.pausar_tatica()
	_tocar(tela, Vector2(-15, 0))
	assert_eq(_ordens(tela), 0, "na rota: nenhuma ordem")
	assert_eq(tela.tropa_selecionada, tropa.id, "e a seleção fica")
	_tocar(tela, VAZIO)
	_nada_aberto(tela, "vazio com a tropa, em pausa")
	_tocar(tela, PONTO_DE_TORRE)
	assert_true(tela.get_node("%CardDaTorre").visible, "o card abre para olhar")
	_tocar(tela, VAZIO)
	_nada_aberto(tela, "vazio com o card, em pausa")
	_tocar(tela, tela.partida.mapa.portao)
	_nada_aberto(tela, "o castelo não abre em pausa")
	assert_eq(_ordens(tela), 0)


func test_toque_na_barra_do_topo_com_o_card_aberto_nao_fecha() -> void:
	var tela := await _montar()
	var vazio := tela.vista.na_tela(VAZIO)
	_tocar(tela, PONTO_DE_TORRE)
	await _cobrir_com_a_barra(tela, vazio)
	tela.tocar_no_mapa(vazio)
	assert_true(tela.get_node("%CardDaTorre").visible)


# --- Um ponto acima do chão ao lado não disputa o toque (#225, #233) ---

## Ao longo da linha entre um ponto acima do chão (a altura de uma tropa parada) e o centro
## do ponto de torre, todo toque na área do ponto de torre abre o card; fora dela, o toque é vazio.
func test_o_ponto_de_torre_ganha_o_toque_em_toda_a_area_dele() -> void:
	var tela := await _montar()
	var acima := ToqueDireto.ponto_acima_do_chao(tela, Vector2(-10, 0))
	var torre := tela.vista.na_tela(PONTO_DE_TORRE)
	var na_torre := 0
	for passo in 81:
		var ponto := acima.lerp(torre, passo / 80.0)
		if tela._selecao.distancia_ate_a_tropa_tocada(ponto) < INF or tela.vista.castelo_na_tela(ponto):
			continue
		tela.tocar_no_mapa(ponto)
		if tela._torres.distancia_ate_a_torre_tocada(ponto) < INF:
			na_torre += 1
			assert_true(tela.get_node("%CardDaTorre").visible, "o ponto de torre em %s" % ponto)
		else:
			_nada_aberto(tela, "fora da torre, em %s" % ponto)
		tela._paineis.fechar()
	assert_gt(na_torre, 2, "a linha passa pela área do ponto de torre (o teste só vale assim)")
	tela.tocar_no_mapa(acima)
	_nada_aberto(tela, "o ponto acima do chão é vazio")
	assert_eq(tela.partida.comandos.size(), 0)


## Uma tropa parada na rota A: do centro das unidades, passando pelo ponto acima do chão dela, até
## o dobro dessa distância, todo toque na área da tropa a seleciona; o resto é vazio.
func test_a_tropa_parada_ganha_o_toque_em_toda_a_area_dela() -> void:
	var tela := await _montar()
	var tropa := Fabrica.tropa_parada(tela.partida, Fabrica.lista([Fabrica.infantaria(), Fabrica.infantaria(),
			Fabrica.infantaria(), Fabrica.infantaria()]), Posicao.na_rota(0, 10.0))
	var unidades := tela.desenho_de_tropas.area_na_tela(tropa, tela.vista.camera).get_center()
	var acima := ToqueDireto.ponto_acima_do_chao(tela, tela.partida.mapa.ponto_de(tropa.posicao))
	var na_tropa := 0
	var fora := 0
	for passo in 41:
		var ponto := unidades.lerp(acima, passo / 20.0)
		tela.tocar_no_mapa(ponto)
		if tela._selecao.distancia_ate_a_tropa_tocada(ponto) < INF:
			na_tropa += 1
			assert_eq(tela.tropa_selecionada, tropa.id, "a tropa em %s" % ponto)
		else:
			fora += 1
			_nada_aberto(tela, "fora da tropa, em %s" % ponto)
		tela._paineis.fechar_o_que_esta_aberto()
	assert_gt(na_tropa, 0, "a linha começa na tropa (o teste só vale assim)")
	assert_gt(fora, 0, "e sai dela (o teste só vale assim)")
	gut.p("da tropa ao ponto acima do chão: %d toques na tropa, %d fora" % [na_tropa, fora])
	assert_eq(tela.partida.comandos.size(), 0)
