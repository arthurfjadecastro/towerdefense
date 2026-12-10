extends "res://testes/apoio/base_de_tela.gd"
# Quem trata o toque no mapa e em que ordem (GDD §5.3, §9 e §13): o `RoteadorDoToque`.

const Fabrica := preload("res://testes/apoio/fabrica.gd")
const ToqueDireto := preload("res://testes/apoio/toque_direto.gd")
const CENA := preload("res://telas/partida/tela_partida.tscn")
const PONTO_DE_TORRE := Vector2(-10, -10)


func _fase() -> FichaFase:
	var grupos: Array[FichaGrupoDeOnda] = []
	for rota in 3:
		grupos.append(Fabrica.grupo(Fabrica.inimigo(), 2, rota, 0.0, 1.0))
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
	tela.partida.tropas.mover_bandeira(Vector2(0, -15))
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
	var tropa: Tropa = tela.partida.tropas.em_campo.back()
	tropa.posicao = tropa.ponto_de_defesa.copia()
	tela.partida.tropas.colocar_no_lugar(tropa)
	tela.tocar_no_mapa(tela.desenho_de_tropas.area_na_tela(tropa, tela.vista.camera).get_center())
	assert_eq(tela.tropa_selecionada, tropa.id)
	return tropa


func _ordens(tela: TelaPartida) -> int:
	return tela.partida.comandos.filter(func(c: Comando) -> bool: return c.nome == &"mover_tropa").size()


func test_toque_na_barra_do_topo_no_modo_bandeira_nao_move_a_bandeira() -> void:
	var tela := await _montar()
	var chao := tela.vista.na_tela(Vector2(2, -15))
	assert_ne(tela.vista.no_mapa(chao), Vector2.INF, "o ponto cai no chão")
	ToqueDireto.tocar_na_bandeira(tela)
	await _cobrir_com_a_barra(tela, chao)
	tela.tocar_no_mapa(chao)
	assert_eq(tela.partida.comandos.size(), 0, "nenhum mover_bandeira")
	assert_eq(tela.modo, TelaPartida.Modo.BANDEIRA, "o modo continua")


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


## #201: a bandeira vai para o portão, não para o chão debaixo da muralha (escondido atrás do desenho).
func test_no_modo_bandeira_o_toque_no_castelo_poe_a_bandeira_no_portao_e_nao_abre_o_painel() -> void:
	var tela := await _montar()
	ToqueDireto.tocar_na_bandeira(tela)
	var muralha := ToqueDireto.ponto_do_castelo(tela)
	assert_gt(tela.vista.no_mapa(muralha).distance_to(tela.partida.mapa.portao), 3.0, "o chão debaixo fica longe do portão")
	tela.tocar_no_mapa(muralha)
	assert_eq(tela.partida.comandos.filter(func(c: Comando) -> bool: return c.nome == &"mover_bandeira").size(), 1)
	assert_eq(tela.partida.mapa.ponto_de(tela.partida.bandeira), tela.partida.mapa.portao)
	assert_false(tela.get_node("%PainelDoCastelo").visible)
	assert_eq(tela.modo, TelaPartida.Modo.NORMAL)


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
## (#201) a caixa cobre, na tela, o chão até uns 4 u à frente do portão, e à direita do mastro fica a
## área de toque da bandeira.
const AREA_DO_CASTELO_SEM_CORPO := Vector2(-2.4, -4.3)


func _tocar(tela: TelaPartida, ponto_do_mapa: Vector2) -> void:
	tela.tocar_no_mapa(tela.vista.na_tela(ponto_do_mapa))


## O painel do castelo, aberto pelo toque no corpo dele.
func _abrir_o_castelo(tela: TelaPartida) -> void:
	_tocar(tela, tela.partida.mapa.portao)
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


func test_com_tropa_selecionada_a_area_do_castelo_e_o_corpo_dele_movem_e_nao_abrem_o_painel() -> void:
	var tela := await _montar()
	assert_false(tela.vista.castelo_na_tela(tela.vista.na_tela(AREA_DO_CASTELO_SEM_CORPO)), "fora do corpo (o teste só vale assim)")
	var tropa := _tropa_selecionada(tela)
	_tocar(tela, AREA_DO_CASTELO_SEM_CORPO)
	assert_eq(_ordens(tela), 1, "na área do castelo")
	assert_true(tropa.ponto_de_defesa.esta_no_castelo())
	assert_lt(tela.partida.mapa.ponto_de(tropa.ponto_de_defesa).distance_to(AREA_DO_CASTELO_SEM_CORPO), 0.01, "no ponto tocado")
	tela.tocar_no_mapa(tela.desenho_de_tropas.area_na_tela(tropa, tela.vista.camera).get_center())
	assert_eq(tela.tropa_selecionada, tropa.id)
	var alto := tela.vista.camera.unproject_position(Vector3(0, VistaDoMapa.ALTURA_DO_CASTELO - 0.5, 3.5))
	assert_true(tela.vista.castelo_na_tela(alto))
	tela.tocar_no_mapa(alto)
	assert_eq(_ordens(tela), 2, "no corpo do castelo")
	assert_eq(tela.partida.mapa.ponto_de(tropa.ponto_de_defesa), tela.partida.mapa.portao)
	assert_eq(tela._paineis.aberto(), DonoDosPaineis.PainelAberto.NENHUM)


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
	# Com a tropa selecionada, o toque no corpo do castelo é ordem: o painel abre por outro caminho.
	assert_true(tela._paineis.abrir(DonoDosPaineis.PainelAberto.CASTELO))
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


# --- #200, Tarefa 2: a bandeira é alvo do toque (passos 2 e 3) ---

## Ao longo da linha entre o centro do pano e o do ponto de torre, todo toque que cai nas duas áreas vai
## para quem tem o centro mais perto do dedo (a regra do #163, com a bandeira no lugar da tropa).
func test_a_bandeira_e_o_ponto_de_torre_disputam_pelo_centro_mais_perto() -> void:
	var tela := await _montar()
	tela.partida.tropas.mover_bandeira(Vector2(-10, 0))
	var pano := ToqueDireto.ponto_da_bandeira(tela)
	var torre := tela.vista.na_tela(PONTO_DE_TORRE)
	var disputados := 0
	for passo in 81:
		var ponto := pano.lerp(torre, passo / 80.0)
		var da_bandeira := tela._roteador.distancia_ate_a_bandeira_tocada(ponto)
		var da_torre := tela._torres.distancia_ate_a_torre_tocada(ponto)
		if da_bandeira == INF or da_torre == INF:
			continue
		disputados += 1
		tela.tocar_no_mapa(ponto)
		if da_bandeira < da_torre:
			assert_eq(tela.modo, TelaPartida.Modo.BANDEIRA, "a bandeira, mais perto, em %s" % ponto)
			assert_false(tela.get_node("%CardDaTorre").visible)
		else:
			assert_true(tela.get_node("%CardDaTorre").visible, "o ponto de torre, mais perto, em %s" % ponto)
			assert_eq(tela.modo, TelaPartida.Modo.NORMAL)
		tela._paineis.fechar()
	assert_gt(disputados, 2, "a linha passa pelas duas áreas (o teste só vale assim)")
	tela.tocar_no_mapa(pano)
	assert_eq(tela.modo, TelaPartida.Modo.BANDEIRA, "o centro do pano")
	tela._paineis.fechar()
	tela.tocar_no_mapa(torre)
	assert_true(tela.get_node("%CardDaTorre").visible, "o centro do ponto de torre")


## A tropa parada no ponto da bandeira: entre o centro das unidades e o do pano, quem tem o centro mais
## perto ganha; empate, a tropa.
func test_a_tropa_e_a_bandeira_disputam_pelo_centro_mais_perto_e_o_empate_e_da_tropa() -> void:
	var tela := await _montar()
	var tropa := Fabrica.tropa_parada(tela.partida, Fabrica.lista([Fabrica.infantaria(), Fabrica.infantaria(),
			Fabrica.infantaria(), Fabrica.infantaria()]), tela.partida.bandeira.copia())
	var unidades := tela.desenho_de_tropas.area_na_tela(tropa, tela.vista.camera).get_center()
	var pano := ToqueDireto.ponto_da_bandeira(tela)
	for passo in 41:
		var ponto := unidades.lerp(pano, passo / 40.0)
		var da_tropa := tela._selecao.distancia_ate_a_tropa_tocada(ponto)
		var da_bandeira := tela._roteador.distancia_ate_a_bandeira_tocada(ponto)
		if da_tropa == INF and da_bandeira == INF:
			continue
		tela.tocar_no_mapa(ponto)
		if da_tropa < INF and (da_tropa < da_bandeira or is_equal_approx(da_tropa, da_bandeira)):
			assert_eq(tela.tropa_selecionada, tropa.id, "a tropa em %s" % ponto)
			assert_eq(tela.modo, TelaPartida.Modo.NORMAL)
		else:
			assert_eq(tela.modo, TelaPartida.Modo.BANDEIRA, "a bandeira em %s" % ponto)
			assert_eq(tela.tropa_selecionada, 0)
		tela._paineis.fechar_o_que_esta_aberto()


func test_no_modo_bandeira_tocar_na_bandeira_cancela_e_o_ponto_de_torre_poe_a_bandeira() -> void:
	var tela := await _montar()
	ToqueDireto.tocar_na_bandeira(tela)
	ToqueDireto.tocar_na_bandeira(tela)
	assert_eq(tela.modo, TelaPartida.Modo.NORMAL, "tocar nela cancela")
	assert_eq(tela.partida.comandos.size(), 0, "sem mover")
	ToqueDireto.tocar_na_bandeira(tela)
	_tocar(tela, PONTO_DE_TORRE)
	assert_false(tela.get_node("%CardDaTorre").visible, "no modo, o ponto de torre não abre o card")
	assert_eq(tela.partida.comandos.filter(func(c: Comando) -> bool: return c.nome == &"mover_bandeira").size(), 1)
	assert_eq(tela.modo, TelaPartida.Modo.NORMAL)


func test_com_a_partida_encerrada_a_bandeira_nao_e_alvo() -> void:
	var tela := await _montar()
	var pano := ToqueDireto.ponto_da_bandeira(tela)
	tela.partida.desistir()
	assert_eq(tela._roteador.distancia_ate_a_bandeira_tocada(pano), INF)
	tela.tocar_no_mapa(pano)
	assert_eq(tela.modo, TelaPartida.Modo.NORMAL)
