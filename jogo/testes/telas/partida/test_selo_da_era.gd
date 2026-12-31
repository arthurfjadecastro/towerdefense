extends "res://testes/apoio/base_de_tela.gd"
# O selo da era no HUD (pedido do John em 20/12/2026, desenho aprovado): um medalhão no canto inferior
# direito com o castelo da próxima era, a seta subindo, o número da era e o custo embaixo. Um toque evolui
# a era sem abrir o castelo. Sem Ouro, o aro e o custo ficam vermelhos e o toque não faz nada. Na obra, o
# aro enche e o selo conta os segundos. Na era máxima, e com um painel de baixo aberto, sai da tela.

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


func _selo(tela: TelaPartida) -> SeloDaEra:
	return tela.get_node("%SeloDaEra") as SeloDaEra


func _quadro(tela: TelaPartida) -> void:
	tela._process(0.0)


func test_o_selo_fica_no_canto_inferior_direito_acima_da_faixa() -> void:
	var tela := await _montar()
	_quadro(tela)
	var selo := _selo(tela)
	assert_true(selo.visible)
	var area := selo.get_global_rect()
	assert_gt(area.end.x, 1080.0 - 60.0, "encostado à direita")
	assert_gt(area.position.y, 1920.0 / 2.0, "na metade de baixo")
	assert_lte(area.end.y, 1920.0 - PecasDePainel.MARGEM_DE_BAIXO - RetratoDoHeroi.ESPACO_DA_FAIXA + 0.5,
			"acima do lugar da faixa da seleção")


func test_com_ouro_mostra_o_custo_a_era_e_o_aro_dourado() -> void:
	var tela := await _montar()
	_quadro(tela)
	var selo := _selo(tela)
	assert_eq((tela.get_node("%CustoDoSelo") as Label).text, "500")
	assert_eq((tela.get_node("%NumeroDoSelo") as Label).text, "II")
	assert_eq(selo.cor_do_aro(), SeloDaEra.COR_DO_ARO)
	assert_true(selo.seta_no_desenho())


func test_um_toque_evolui_a_era_sem_abrir_o_castelo() -> void:
	var tela := await _montar()
	_quadro(tela)
	var ouro := tela.partida.economia.ouro
	(tela.get_node("%BotaoDoSelo") as Button).pressed.emit()
	assert_eq(tela.partida.comandos[-1].nome, &"evoluir_era")
	assert_eq(tela.partida.economia.ouro, ouro - 500)
	assert_eq(tela.partida.castelo.era_em_obra, 2)
	assert_eq(tela._paineis.aberto(), DonoDosPaineis.PainelAberto.NENHUM, "o painel do castelo não abre")


func test_sem_ouro_fica_vermelho_e_o_toque_nao_faz_nada() -> void:
	var tela := await _montar()
	tela.partida.economia.ouro = 100
	_quadro(tela)
	var selo := _selo(tela)
	assert_eq(selo.cor_do_aro(), SeloDaEra.COR_SEM_OURO)
	assert_eq((tela.get_node("%CustoDoSelo") as Label).get_theme_color("font_color"), SeloDaEra.COR_DO_CUSTO_SEM_OURO)
	assert_false(selo.seta_no_desenho(), "sem a seta: o cadeado no lugar")
	var comandos := tela.partida.comandos.size()
	(tela.get_node("%BotaoDoSelo") as Button).pressed.emit()
	assert_eq(tela.partida.comandos.size(), comandos)
	assert_eq(tela.partida.castelo.era_em_obra, 0)


func test_na_obra_o_selo_conta_os_segundos_e_nao_responde() -> void:
	var tela := await _montar()
	assert_eq(tela.partida.evoluir_era(), Recusa.NENHUMA)
	_quadro(tela)
	assert_eq((tela.get_node("%CustoDoSelo") as Label).text, "5 s")
	assert_almost_eq(_selo(tela).fracao_da_obra(), 0.0, 0.01)
	for _i in Relogio.passos_de(2.0):
		tela.partida.avancar_passo()
	_quadro(tela)
	assert_almost_eq(_selo(tela).fracao_da_obra(), 0.4, 0.05)
	var comandos := tela.partida.comandos.size()
	(tela.get_node("%BotaoDoSelo") as Button).pressed.emit()
	assert_eq(tela.partida.comandos.size(), comandos)


func test_depois_da_obra_mostra_a_era_seguinte() -> void:
	var tela := await _montar()
	tela.partida.economia.ouro = 5000
	tela.partida.evoluir_era()
	for _i in Relogio.passos_de(5.0):
		tela.partida.avancar_passo()
	_quadro(tela)
	assert_eq((tela.get_node("%NumeroDoSelo") as Label).text, "III")
	assert_eq((tela.get_node("%CustoDoSelo") as Label).text, "800")


func test_na_era_maxima_o_selo_sai() -> void:
	var tela := await _montar()
	tela.partida.castelo.era = 3
	_quadro(tela)
	assert_false(_selo(tela).visible)


func test_fase_sem_eras_nao_tem_selo() -> void:
	var tela := await _montar(Fabrica.fase_de_teste())
	_quadro(tela)
	assert_false(_selo(tela).visible)


func test_com_o_painel_do_castelo_aberto_o_selo_sai() -> void:
	var tela := await _montar()
	_quadro(tela)
	tela._paineis.abrir(DonoDosPaineis.PainelAberto.CASTELO)
	_quadro(tela)
	assert_false(_selo(tela).visible)


func test_o_selo_desenha_o_castelo_da_proxima_era() -> void:
	var tela := await _montar(Catalogo.fase(&"praia_de_troia"))
	_quadro(tela)
	assert_not_null(_selo(tela).arte_no_desenho())
	assert_eq(_selo(tela).arte_no_desenho(), tela.vista.arte_fechada_da_era(2))


func test_o_custo_e_legivel() -> void:
	var tela := await _montar()
	assert_gte((tela.get_node("%CustoDoSelo") as Label).get_theme_font_size("font_size"), 28)


## Pedido do John em 27/12/2026: enquanto faltam abates, o selo mostra a contagem e o aro enche; o preço vem depois.
func test_faltando_abates_o_selo_mostra_a_contagem_e_nao_responde() -> void:
	var fase := Fabrica.fase_com_eras()
	fase.eras[1].abates_para_evoluir = 100
	var tela := await _montar(fase)
	var selo := _selo(tela)
	var custo := tela.get_node("%CustoDoSelo") as Label
	_quadro(tela)
	assert_eq(custo.text, "0/100")
	tela.partida.registro.abates = 72
	_quadro(tela)
	assert_eq(custo.text, "72/100")
	assert_almost_eq(selo.fracao_dos_abates(), 0.72, 0.001)
	assert_false(selo.seta_no_desenho(), "o cadeado no lugar da seta")
	assert_ne(custo.get_theme_color("font_color"), SeloDaEra.COR_DO_CUSTO_SEM_OURO, "não é falta de Ouro")
	(tela.get_node("%BotaoDoSelo") as Button).pressed.emit()
	assert_eq(tela.partida.comandos.size(), 0)
	tela.partida.relogio.pausar_tatica()
	_quadro(tela)
	assert_eq(custo.text, "72/100", "na pausa também")
	tela.partida.relogio.retomar()
	tela.partida.registro.abates = 100
	_quadro(tela)
	assert_eq(custo.text, "500")
	assert_true(selo.seta_no_desenho())
	assert_eq(selo.fracao_dos_abates(), 1.0)
