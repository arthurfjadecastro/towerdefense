extends "res://testes/apoio/base_de_tela.gd"
# O teto de tropas na tela (pedido do John, 26/12/2026; GDD §6.6): o contador na barra do topo, em vermelho no
# limite; o painel do castelo, que não deixa comprar além dele; e a tecnologia de cada era, na aba Evoluir
# Castelo. Fase de teste: teto 10, depois 12 (Fortificação, 300) e 15 (Conquista, 500).

const Fabrica := preload("res://testes/apoio/fabrica.gd")
const ToqueDireto := preload("res://testes/apoio/toque_direto.gd")
const MontagemPelaTela := preload("res://testes/apoio/montagem_pela_tela.gd")
const CENA := preload("res://telas/partida/tela_partida.tscn")


func _montar(altura := 1920, fase: FichaFase = null) -> TelaPartida:
	var vp := SubViewport.new()
	vp.size = Vector2i(1080, altura)
	add_child_autofree(vp)
	var tela: TelaPartida = CENA.instantiate()
	tela.configurar_fase(fase if fase != null else Fabrica.fase_com_teto())
	tela.configurar_cartas(Fabrica.lista([Fabrica.infantaria(), Fabrica.arqueiro(), Fabrica.cavalaria()]))
	vp.add_child(tela)
	tela.set_process(false)
	tela.partida.economia.comida = 5000
	tela.partida.economia.ouro = 2000
	await wait_process_frames(2)
	return tela


func _comprar(tela: TelaPartida, quantas: int) -> void:
	var lista: Array[FichaUnidade] = []
	for _i in quantas:
		lista.append(Fabrica.infantaria())
	assert_eq(tela.partida.comprar_tropa(lista), Recusa.NENHUMA)
	tela._process(0.05)


func _abrir(tela: TelaPartida) -> PainelDoCastelo:
	ToqueDireto.tocar_no_castelo(tela)
	tela._process(0.05)
	return tela.get_node("%PainelDoCastelo")


func _texto(tela: TelaPartida, nome: String) -> String:
	return tela.get_node("%" + nome).text


func _vermelho(tela: TelaPartida, nome: String) -> bool:
	return (tela.get_node("%" + nome) as Label).get_theme_color("font_color") == BarraDoTopo.COR_DO_LIMITE


func test_o_contador_segue_as_tropas_e_fica_vermelho_so_no_limite() -> void:
	var tela := await _montar()
	assert_eq(_texto(tela, "Tropas"), "Tropas 0/10")
	assert_true((tela.get_node("%Tropas") as Control).is_visible_in_tree())
	_comprar(tela, 9)
	assert_eq(_texto(tela, "Tropas"), "Tropas 9/10")
	assert_false(_vermelho(tela, "Tropas"))
	tela.partida.tropas.em_campo[0].unidades[0].vida = 0.0
	_comprar(tela, 2)
	assert_eq(_texto(tela, "Tropas"), "Tropas 10/10")
	assert_true(_vermelho(tela, "Tropas"), "no limite, vermelho")
	tela.partida.era = 2
	assert_eq(tela.partida.ampliar_teto_de_tropas(), Recusa.NENHUMA)
	tela._process(0.05)
	assert_eq(_texto(tela, "Tropas"), "Tropas 10/12")
	assert_false(_vermelho(tela, "Tropas"), "com lugar de novo, a cor de sempre")


func test_o_contador_cabe_na_barra_sem_a_fazer_crescer() -> void:
	for altura in [1920, 2340, 1440]:
		var sem_teto := await _montar(altura, Fabrica.fase_com_eras())
		assert_false((sem_teto.get_node("%Tropas") as Control).is_visible_in_tree(), "sem teto, some")
		var tela := await _montar(altura)
		tela.partida.economia.comida = 13779
		tela.partida.economia.ouro = 5246
		_comprar(tela, 10)
		await wait_process_frames(2)
		var barra := tela.get_node("%BarraDoTopo") as BarraDoTopo
		assert_eq(barra.size.y, (sem_teto.get_node("%BarraDoTopo") as Control).size.y, "a mesma altura em %d" % altura)
		var tropas := (tela.get_node("%Tropas") as Control).get_global_rect()
		for nome in ["Vidas", "Comida", "Ouro", "Onda", "BotaoMenu"]:
			var outro := (tela.get_node("%" + nome) as Control).get_global_rect()
			assert_false(tropas.grow(-1.0).intersects(outro), "não cobre %s em %d" % [nome, altura])
		var faixa := barra.faixas()[0]
		faixa.position += barra.global_position
		var letras := Rect2(tropas.position, (tela.get_node("%Tropas") as Label).get_combined_minimum_size())
		assert_true(faixa.grow(0.5).encloses(letras), "sobre a faixa escura em %d: %s em %s" % [altura, letras, faixa])


func test_o_painel_mostra_o_teto_e_so_deixa_montar_ate_ele() -> void:
	var tela := await _montar()
	_comprar(tela, 7)
	var painel := _abrir(tela)
	assert_eq(_texto(tela, "TropasEmCampo"), "Tropas em campo 7/10")
	MontagemPelaTela.montar(tela, [0, 0, 0, 0])
	assert_eq(painel.composicao().quantidade(), 3, "a quarta não entra")
	assert_eq(painel.motivo_da_carta(0), Composicao.SEM_VAGA)
	MontagemPelaTela.comprar(tela)
	tela._process(0.05)
	assert_eq(tela.partida.unidades_em_campo(), 10)
	assert_eq(_texto(tela, "TropasEmCampo"), "Tropas em campo 10/10")
	assert_true(_vermelho(tela, "TropasEmCampo"))


func test_no_limite_o_confirmar_diz_o_motivo_em_vermelho() -> void:
	var tela := await _montar()
	_comprar(tela, 10)
	var painel := _abrir(tela)
	var botao := MontagemPelaTela.botao_de_comprar(tela)
	assert_true(botao.disabled)
	assert_string_ends_with(botao.text, "Limite de tropas atingido")
	var fundo := botao.get_theme_stylebox("disabled") as StyleBoxFlat
	assert_eq(fundo.bg_color, PainelDoCastelo.COR_DA_CARTA_SEM_SALDO)
	assert_eq(painel.composicao().quantidade(), 0)


func test_com_um_lugar_so_o_confirmar_diz_que_nao_chega_ao_minimo() -> void:
	var tela := await _montar()
	_comprar(tela, 9)
	_abrir(tela)
	var botao := MontagemPelaTela.botao_de_comprar(tela)
	assert_true(botao.disabled)
	assert_string_ends_with(botao.text, "Só há lugar para 1 (mínimo 2)")


func test_repetir_uma_tropa_que_nao_cabe_diz_quantas_cabem() -> void:
	var tela := await _montar()
	_comprar(tela, 7)
	var painel := _abrir(tela)
	(tela.get_node("%BotaoRepetir") as Button).pressed.emit()
	tela._process(0.05)
	assert_eq(painel.composicao().quantidade(), 7, "Repetir carrega sempre")
	var botao := MontagemPelaTela.botao_de_comprar(tela)
	assert_true(botao.disabled)
	assert_string_ends_with(botao.text, "Só há lugar para mais 3")
	botao.pressed.emit()
	assert_eq(tela.partida.unidades_em_campo(), 7)


func test_a_tecnologia_de_cada_era_se_compra_num_toque_e_em_ordem() -> void:
	var tela := await _montar()
	var painel := _abrir(tela)
	painel.mostrar_aba(PainelDoCastelo.Aba.EVOLUCOES)
	tela._process(0.05)
	var segunda := tela.get_node("%BotaoDoTetoDaEra2") as Button
	var terceira := tela.get_node("%BotaoDoTetoDaEra3") as Button
	assert_false((tela.get_node("%BotaoDoTetoDaEra1") as Control).visible, "a Fundação já começa com o teto dela")
	assert_true((tela.get_node("%TecnologiasDaEra1") as Control).is_visible_in_tree())
	assert_false((tela.get_node("%TecnologiasDaEra2") as Control).is_visible_in_tree())
	assert_eq(segunda.text, "Até 12 tropas · 300 de Ouro\nChegue à Fortificação")
	assert_true(segunda.disabled)
	segunda.pressed.emit()
	assert_eq(tela.partida.teto_de_tropas(), 10)
	tela.partida.era = 3
	tela._process(0.05)
	assert_eq(segunda.text, "Até 12 tropas · 300 de Ouro")
	assert_false(segunda.disabled)
	assert_eq(terceira.text, "Até 15 tropas · 500 de Ouro\nCompre antes a da Fortificação")
	terceira.pressed.emit()
	assert_eq(tela.partida.teto_de_tropas(), 10, "fora de ordem não compra")
	segunda.pressed.emit()
	tela._process(0.05)
	assert_eq(tela.partida.teto_de_tropas(), 12)
	assert_eq(segunda.text, "Até 12 tropas · Comprada")
	assert_true(segunda.disabled)
	assert_false(terceira.disabled)
	tela.partida.economia.ouro = 499
	tela._process(0.05)
	assert_eq(terceira.text, "Até 15 tropas · 500 de Ouro\nFalta Ouro")
	assert_eq((terceira.get_theme_stylebox("disabled") as StyleBoxFlat).bg_color, AbaDasEras.COR_SEM_OURO)


## O painel não muda de altura ao trocar de aba e não cobre a barra do topo, em qualquer era.
func test_a_aba_das_eras_com_as_tecnologias_cabe_no_painel() -> void:
	for era in [1, 2, 3]:
		var tela := await _montar()
		tela.partida.era = era
		var painel := _abrir(tela)
		await wait_process_frames(2)
		var antes := painel.size.y
		painel.mostrar_aba(PainelDoCastelo.Aba.EVOLUCOES)
		tela._process(0.05)
		await wait_process_frames(2)
		assert_almost_eq(painel.size.y, antes, 1.0, "a mesma altura na era %d" % era)
		var barra := (tela.get_node("%BarraDoTopo") as Control).get_global_rect()
		assert_gte(painel.get_global_rect().position.y, barra.end.y - 1.0, "abaixo da barra na era %d" % era)
