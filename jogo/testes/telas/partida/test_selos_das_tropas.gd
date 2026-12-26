extends "res://testes/apoio/base_de_tela.gd"
# Os selos das tropas no HUD (pedido do John em 20/12/2026, desenho aprovado no chat): acima do selo da era,
# no canto inferior direito, um medalhão por tropa que pode evoluir agora (a era permite e o Ouro paga), com
# o rosto da tropa, a seta dourada e o preço. Um toque evolui na hora, sem a janela da carta. Sem a era, sem
# Ouro ou no nível máximo, o selo daquela tropa sai; com um painel de baixo aberto, saem todos.

const Fabrica := preload("res://testes/apoio/fabrica.gd")
const CENA := preload("res://telas/partida/tela_partida.tscn")


func _montar(fase: FichaFase = null) -> TelaPartida:
	var vp := SubViewport.new()
	vp.size = Vector2i(1080, 1920)
	add_child_autofree(vp)
	var tela: TelaPartida = CENA.instantiate()
	tela.configurar_fase(fase if fase != null else Fabrica.fase_com_eras())
	tela.configurar_cartas(Fabrica.lista([Fabrica.infantaria(), Fabrica.arqueiro(), Fabrica.cavalaria()]))
	vp.add_child(tela)
	tela.set_process(false)
	await wait_process_frames(2)
	return tela


func _selos(tela: TelaPartida) -> SelosDasTropas:
	return tela.get_node("%SelosDasTropas") as SelosDasTropas


func _botao(tela: TelaPartida, indice: int) -> Button:
	return tela.get_node("%" + "BotaoDoSeloDaTropa%d" % indice) as Button


func _custo(tela: TelaPartida, indice: int) -> Label:
	return tela.get_node("%" + "CustoDoSeloDaTropa%d" % indice) as Label


func _quadro(tela: TelaPartida) -> void:
	tela._process(0.0)


## A era 2 já feita: a 1ª evolução de cada tropa está liberada.
func _na_era_2(tela: TelaPartida, ouro := 1000) -> void:
	tela.partida.castelo.era = 2
	tela.partida.economia.ouro = ouro
	_quadro(tela)


func test_sem_a_era_nao_ha_selo_de_tropa() -> void:
	var tela := await _montar()
	tela.partida.economia.ouro = 1000
	_quadro(tela)
	assert_eq(_selos(tela).visiveis(), [] as Array[int])


func test_com_a_era_e_o_ouro_aparecem_as_tres_com_o_preco() -> void:
	var tela := await _montar()
	_na_era_2(tela)
	assert_eq(_selos(tela).visiveis(), [0, 1, 2] as Array[int])
	assert_eq(_custo(tela, 0).text, "130")
	assert_eq(_custo(tela, 1).text, "90")
	assert_eq(_custo(tela, 2).text, "200")


func test_so_aparece_a_que_o_ouro_paga() -> void:
	var tela := await _montar()
	_na_era_2(tela, 100)
	assert_eq(_selos(tela).visiveis(), [1] as Array[int], "só o arqueiro (90) cabe em 100 de Ouro")
	assert_false(_botao(tela, 0).is_visible_in_tree())
	assert_false(_botao(tela, 2).is_visible_in_tree())


func test_um_toque_evolui_a_tropa_na_hora() -> void:
	var tela := await _montar()
	_na_era_2(tela)
	_botao(tela, 0).pressed.emit()
	assert_eq(tela.partida.comandos[-1].nome, &"evoluir_tropa")
	assert_eq(tela.partida.nivel_da_linha(FichaUnidade.Linha.INFANTARIA), 1)
	assert_eq(tela.partida.economia.ouro, 1000 - 130)
	assert_eq(tela._paineis.aberto(), DonoDosPaineis.PainelAberto.NENHUM, "o painel do castelo não abre")
	_quadro(tela)
	assert_eq(_selos(tela).visiveis(), [1, 2] as Array[int], "a 2ª evolução pede a era 3")


func test_o_toque_recusado_nao_faz_nada() -> void:
	var tela := await _montar()
	_na_era_2(tela)
	tela.partida.economia.ouro = 50
	var comandos := tela.partida.comandos.size()
	_botao(tela, 0).pressed.emit()
	assert_eq(tela.partida.comandos.size(), comandos)
	assert_eq(tela.partida.nivel_da_linha(FichaUnidade.Linha.INFANTARIA), 0)


func test_no_nivel_maximo_o_selo_sai() -> void:
	var tela := await _montar()
	tela.partida.castelo.era = 3
	tela.partida.economia.ouro = 5000
	_quadro(tela)
	_botao(tela, 1).pressed.emit()
	_quadro(tela)
	_botao(tela, 1).pressed.emit()
	_quadro(tela)
	assert_eq(tela.partida.nivel_da_linha(FichaUnidade.Linha.ARQUEIRO), 2)
	assert_false(1 in _selos(tela).visiveis())


func test_com_um_painel_aberto_os_selos_saem() -> void:
	var tela := await _montar()
	_na_era_2(tela)
	tela._paineis.abrir(DonoDosPaineis.PainelAberto.CASTELO)
	_quadro(tela)
	assert_false(_selos(tela).visible)


func test_empilhados_acima_do_selo_da_era_dentro_da_tela() -> void:
	var tela := await _montar()
	_na_era_2(tela)
	var era := (tela.get_node("%SeloDaEra") as Control).get_global_rect()
	var anterior := era
	for indice in [0, 1, 2]:
		var area := _botao(tela, indice).get_global_rect()
		assert_lte(area.end.y, anterior.position.y + 0.5, "a tropa %d acima da anterior" % indice)
		assert_gt(area.end.x, 1080.0 - 60.0, "encostada à direita")
		assert_lte(area.end.x, 1080.0)
		assert_gte(area.position.y, 0.0)
		anterior = area


func test_os_selos_compactam_quando_falta_um() -> void:
	var tela := await _montar()
	_na_era_2(tela, 100)
	var era := (tela.get_node("%SeloDaEra") as Control).get_global_rect()
	var area := _botao(tela, 1).get_global_rect()
	assert_lt(era.position.y - area.end.y, 40.0, "o arqueiro sozinho fica logo acima do castelo")


func test_sem_o_selo_da_era_as_tropas_descem_para_o_lugar_dele() -> void:
	var tela := await _montar()
	tela.partida.castelo.era = 3
	tela.partida.economia.ouro = 1000
	_quadro(tela)
	assert_false((tela.get_node("%SeloDaEra") as Control).visible)
	var area := _botao(tela, 0).get_global_rect()
	assert_gt(area.end.y, 1920.0 - PecasDePainel.MARGEM_DE_BAIXO - RetratoDoHeroi.ESPACO_DA_FAIXA - 40.0)


func test_o_selo_desenha_o_rosto_da_tropa() -> void:
	var tela := await _montar()
	_na_era_2(tela)
	assert_not_null(_selos(tela).rosto_no_desenho(0))
	assert_ne(_selos(tela).rosto_no_desenho(0), _selos(tela).rosto_no_desenho(1))
