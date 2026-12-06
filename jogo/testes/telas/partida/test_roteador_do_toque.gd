extends "res://testes/apoio/base_de_tela.gd"
# Quem trata o toque no mapa e em que ordem (GDD §5.3, §9 e §13): o `RoteadorDoToque`.

const Fabrica := preload("res://testes/apoio/fabrica.gd")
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
	tela.get_node("%BotaoBandeira").pressed.emit()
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


func test_no_modo_bandeira_o_toque_no_castelo_move_a_bandeira_e_nao_abre_o_painel() -> void:
	var tela := await _montar()
	tela.get_node("%BotaoBandeira").pressed.emit()
	tela.tocar_no_mapa(tela.vista.na_tela(Vector2(0, 0)))
	assert_eq(tela.partida.comandos.filter(func(c: Comando) -> bool: return c.nome == &"mover_bandeira").size(), 1)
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
