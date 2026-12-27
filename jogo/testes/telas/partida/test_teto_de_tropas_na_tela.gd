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
	assert_eq(_texto(tela, "Tropas"), "0/10")
	assert_true((tela.get_node("%Tropas") as Control).is_visible_in_tree())
	_comprar(tela, 9)
	assert_eq(_texto(tela, "Tropas"), "9/10")
	assert_false(_vermelho(tela, "Tropas"))
	tela.partida.tropas.em_campo[0].unidades[0].vida = 0.0
	_comprar(tela, 2)
	assert_eq(_texto(tela, "Tropas"), "10/10")
	assert_true(_vermelho(tela, "Tropas"), "no limite, vermelho")
	assert_true((tela.get_node("%BarraDoTopo") as BarraDoTopo).populacao_no_limite(), "e a caixa inteira também")
	tela.partida.era = 2
	assert_eq(tela.partida.ampliar_teto_de_tropas(), Recusa.NENHUMA)
	tela._process(0.05)
	assert_eq(_texto(tela, "Tropas"), "10/12")
	assert_false(_vermelho(tela, "Tropas"), "com lugar de novo, a cor de sempre")
	assert_false((tela.get_node("%BarraDoTopo") as BarraDoTopo).populacao_no_limite())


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
		assert_true(barra.area_do_quadro().encloses(tropas), "dentro do quadro em %d" % altura)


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


## Mudou em 27/12/2026, pedido do John (uma jogadora não entendeu o limite nem que ele se compra): antes, com
## ampliação à venda, o botão ficava vermelho e desligado; depois ele leva à tecnologia. Sem mais nenhuma, continua.
func test_no_limite_maximo_o_confirmar_diz_o_motivo_em_vermelho() -> void:
	var tela := await _montar()
	tela.partida.teto.compradas = 2
	_comprar(tela, 10)
	_comprar(tela, 5)
	var painel := _abrir(tela)
	var botao := MontagemPelaTela.botao_de_comprar(tela)
	assert_true(botao.disabled)
	assert_string_ends_with(botao.text, "Limite de tropas atingido")
	var fundo := botao.get_theme_stylebox("disabled") as StyleBoxFlat
	assert_eq(fundo.bg_color, PainelDoCastelo.COR_DA_CARTA_SEM_SALDO)
	assert_eq(painel.composicao().quantidade(), 0)


func test_no_limite_o_botao_leva_a_tecnologia_que_o_aumenta() -> void:
	for era in [1, 2]:
		for quantas in [10, 9]:
			var tela := await _montar()
			tela.partida.era = era
			_comprar(tela, quantas)
			var painel := _abrir(tela)
			var botao := MontagemPelaTela.botao_de_comprar(tela)
			assert_false(botao.disabled)
			assert_eq(botao.text, "Aumentar o limite de tropas\nLimite de 10 atingido: compre o de 12" if quantas == 10
					else "Aumentar o limite de tropas\nSó há lugar para 1: compre o limite de 12")
			botao.pressed.emit()
			tela._process(0.05)
			assert_eq(tela.partida.unidades_em_campo(), quantas, "não compra tropa")
			assert_eq(painel.aba(), PainelDoCastelo.Aba.EVOLUCOES)
			var comprar := tela.get_node("%BotaoComprarTecnologia") as Button
			assert_eq(comprar.is_visible_in_tree(), era == 2, "a tecnologia aberta; na 1ª era ela ainda pede a Fortificação")
			if era == 2:
				comprar.pressed.emit()
				painel.mostrar_aba(PainelDoCastelo.Aba.TROPAS)
				tela._process(0.05)
				assert_eq(tela.partida.teto_de_tropas(), 12)
				assert_string_starts_with(botao.text, PainelDoCastelo.TEXTO_DO_COMPRAR, "com lugar, volta a confirmar")


func test_no_limite_maximo_com_um_lugar_so_o_confirmar_diz_que_nao_chega_ao_minimo() -> void:
	var tela := await _montar()
	tela.partida.teto.compradas = 2
	_comprar(tela, 10)
	_comprar(tela, 4)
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


## Mudou em 26/12/2026, pedido do John (a tela nova da evolução do castelo): antes cada era tinha um botão de
## compra ao lado do nome; depois, a tecnologia é uma carta e se compra no detalhe embaixo.
func test_a_tecnologia_de_cada_era_se_compra_pela_carta_e_em_ordem() -> void:
	var tela := await _montar()
	var painel := _abrir(tela)
	painel.mostrar_aba(PainelDoCastelo.Aba.EVOLUCOES)
	tela._process(0.05)
	var comprar := tela.get_node("%BotaoComprarTecnologia") as Button
	assert_eq((tela.get_node("%NomeDoTeto1") as Label).text, "Até 10 tropas")
	(tela.get_node("%CartaDoTeto2") as Button).pressed.emit()
	assert_false(comprar.visible, "a Fundação não vende a da Fortificação")
	comprar.pressed.emit()
	assert_eq(tela.partida.teto_de_tropas(), 10)
	tela.partida.era = 3
	tela._process(0.05)
	(tela.get_node("%CartaDoTeto3") as Button).pressed.emit()
	comprar.pressed.emit()
	assert_eq(tela.partida.teto_de_tropas(), 10, "fora de ordem não compra")
	(tela.get_node("%CartaDoTeto2") as Button).pressed.emit()
	assert_eq(comprar.text, "Comprar · 300")
	comprar.pressed.emit()
	tela._process(0.05)
	assert_eq(tela.partida.teto_de_tropas(), 12)
	assert_eq((tela.get_node("%EstadoDoTeto2") as Label).text, "Comprada")
	assert_false(comprar.visible, "o toque duplo não compra a seguinte")
	(tela.get_node("%CartaDoTeto3") as Button).pressed.emit()
	assert_eq(comprar.text, "Comprar · 500")
	tela.partida.economia.ouro = 499
	tela._process(0.05)
	assert_eq(comprar.text, "Falta Ouro · 500")
	assert_true(comprar.disabled)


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


func test_a_compra_que_enche_o_teto_ainda_diz_que_a_tropa_esta_no_portao() -> void:
	var tela := await _montar()
	_comprar(tela, 7)
	_abrir(tela)
	MontagemPelaTela.montar(tela, [0, 0, 0])
	MontagemPelaTela.comprar(tela)
	tela._process(0.05)
	assert_eq(MontagemPelaTela.botao_de_comprar(tela).text, "Aumentar o limite de tropas\n" + LigacaoDoCastelo.AVISO_DA_TROPA_NO_PORTAO)


func test_o_botao_que_muda_no_meio_do_toque_nao_faz_nada() -> void:
	var tela := await _montar()
	_comprar(tela, 8)
	_comprar(tela, 2)
	var painel := _abrir(tela)
	(tela.get_node("%BotaoRepetir") as Button).pressed.emit()
	var botao := MontagemPelaTela.botao_de_comprar(tela)
	botao.button_down.emit()
	for unidade in tela.partida.tropas.em_campo[1].unidades:
		unidade.vida = 0.0
	tela.partida.avancar_passo()
	tela._process(0.05)
	assert_eq(tela.partida.unidades_em_campo(), 8)
	botao.pressed.emit()
	assert_eq(tela.partida.unidades_em_campo(), 8, "o toque era no atalho: não compra")
	assert_eq(painel.aba(), PainelDoCastelo.Aba.TROPAS)
	botao.button_down.emit()
	botao.pressed.emit()
	assert_eq(tela.partida.unidades_em_campo(), 10, "o toque seguinte compra")
