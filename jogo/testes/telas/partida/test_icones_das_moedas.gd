extends "res://testes/apoio/base_de_tela.gd"
# Os ícones das moedas (pedido do John em 21/12/2026: a esposa dele sentiu falta de saber o que se paga com
# Ouro e o que se paga com Comida): ao lado de todo preço de compra ou de evolução, e dos contadores do topo,
# a moeda para o Ouro e a comida para a Comida. A arte da comida é a de `icone_comida.png` (a carne vem
# pela #303, no mesmo arquivo).

const Fabrica := preload("res://testes/apoio/fabrica.gd")
const CENA := preload("res://telas/partida/tela_partida.tscn")
const MontagemPelaTela := preload("res://testes/apoio/montagem_pela_tela.gd")


func _montar() -> TelaPartida:
	var vp := SubViewport.new()
	vp.size = Vector2i(1080, 1920)
	add_child_autofree(vp)
	var tela: TelaPartida = CENA.instantiate()
	tela.configurar_fase(Fabrica.fase_com_eras())
	tela.configurar_cartas(Fabrica.lista([Fabrica.infantaria(), Fabrica.arqueiro(), Fabrica.cavalaria()]))
	vp.add_child(tela)
	tela.set_process(false)
	await wait_process_frames(2)
	return tela


func _ouro() -> Texture2D:
	return IconeDaMoeda.textura(IconeDaMoeda.Moeda.OURO)


func _comida() -> Texture2D:
	return IconeDaMoeda.textura(IconeDaMoeda.Moeda.COMIDA)


func _botao(tela: TelaPartida, nome: String) -> Button:
	return tela.get_node("%" + nome) as Button


func _icone_dentro(no: Node) -> TextureRect:
	for filho in no.get_children():
		if filho is TextureRect:
			return filho
	return null


func test_as_artes_sao_as_do_painel() -> void:
	assert_eq(_ouro().resource_path, "res://arte/painel/icone_ouro.png")
	assert_eq(_comida().resource_path, "res://arte/painel/icone_comida.png")


func test_o_topo_mostra_a_comida_e_a_moeda_antes_dos_contadores() -> void:
	var tela := await _montar()
	var comida := tela.get_node("%IconeDaComidaNoTopo") as TextureRect
	var ouro := tela.get_node("%IconeDoOuroNoTopo") as TextureRect
	assert_eq(comida.texture, _comida())
	assert_eq(ouro.texture, _ouro())
	var contador_da_comida := tela.get_node("%Comida") as Control
	var contador_do_ouro := tela.get_node("%Ouro") as Control
	assert_eq(comida.get_index() + 1, contador_da_comida.get_index(), "a comida vem logo antes do contador")
	assert_eq(ouro.get_index() + 1, contador_do_ouro.get_index(), "a moeda vem logo antes do contador")
	assert_gt(comida.size.x, 0.0)
	assert_gt(ouro.size.x, 0.0)


func test_os_botoes_que_custam_ouro_tem_a_moeda() -> void:
	var tela := await _montar()
	for nome in ["BotaoComprarTorre", "BotaoEvoluirTorre"]:
		assert_eq(_botao(tela, nome).icon, _ouro(), nome)


func test_a_seta_de_evolucao_das_cartas_tem_a_moeda() -> void:
	var tela := await _montar()
	for i in 3:
		assert_eq(_botao(tela, "SetaDaCarta%d" % i).icon, _ouro(), "carta %d" % i)


func test_o_treinar_tem_a_comida_depois_do_preco() -> void:
	var tela := await _montar()
	var comida := tela.get_node("%IconeDaComidaDoComprar") as TextureRect
	assert_eq(comida.texture, _comida())
	assert_false(comida.visible, "sem tropa na montagem, o Treinar não tem preço")
	tela._paineis.abrir(DonoDosPaineis.PainelAberto.CASTELO)
	var painel := tela.get_node("%PainelDoCastelo") as PainelDoCastelo
	painel.atualizar(1000, false, 0)
	for indice in [0, 0, 1]:
		MontagemPelaTela.montar(painel, [indice])
	painel.atualizar(1000, false, 0)
	await wait_process_frames(2)
	assert_true(comida.visible)
	var acao := comida.get_parent().get_child(0) as Label
	var treinar := _botao(tela, "BotaoComprarTropa")
	assert_string_contains(acao.text, "de Comida")
	assert_gte(comida.global_position.x, acao.global_position.x + acao.size.x, "a comida vem depois do preço, sem cobri-lo")
	assert_lte(comida.global_position.x + comida.size.x, treinar.global_position.x + treinar.size.x, "e cabe no botão")


func test_o_evoluir_da_era_so_tem_a_moeda_com_preco() -> void:
	var tela := await _montar()
	var botao := _botao(tela, "BotaoEvoluirEra")
	assert_string_contains(botao.text, "Evoluir · ")
	assert_eq(botao.icon, _ouro())
	var painel := tela.get_node("%PainelDoCastelo") as PainelDoCastelo
	var eras := tela.partida.fase.eras
	painel.eras.mostrar(eras, eras.size(), 0, 0, Recusa.NIVEL_MAXIMO)
	assert_null(botao.icon, "sem próxima era, sem preço: " + botao.text)


func test_o_preco_do_selo_da_era_e_dos_selos_das_tropas_tem_a_moeda() -> void:
	var tela := await _montar()
	var icone := _icone_dentro(tela.get_node("%CustoDoSelo"))
	assert_not_null(icone, "selo da era")
	if icone != null:
		assert_eq(icone.texture, _ouro())
	for i in 3:
		var da_tropa := _icone_dentro(tela.get_node("%" + "CustoDoSeloDaTropa%d" % i))
		assert_not_null(da_tropa, "selo da tropa %d" % i)
		if da_tropa != null:
			assert_eq(da_tropa.texture, _ouro())


func test_o_icone_do_selo_nao_cobre_o_numero() -> void:
	var tela := await _montar()
	tela.partida.castelo.era = 2
	tela.partida.economia.ouro = 1000
	tela._process(0.0)
	var custo := tela.get_node("%" + "CustoDoSeloDaTropa0") as Label
	var icone := _icone_dentro(custo)
	var margem := custo.get_theme_stylebox("normal").get_margin(SIDE_LEFT)
	assert_gte(margem, icone.position.x + icone.size.x, "o texto começa depois do ícone")
	assert_lte(custo.get_minimum_size().x, custo.size.x + 0.5, "e o preço cabe no selo")


func test_o_titulo_da_janela_de_evolucao_tem_a_moeda() -> void:
	var tela := await _montar()
	var icone := tela.get_node("%IconeDoOuroDaEvolucao") as TextureRect
	assert_eq(icone.texture, _ouro())
