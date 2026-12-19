extends "res://testes/apoio/base_de_tela.gd"
# O sinalizador da onda do chefe (#279; desenho confirmado pelo John em 16/12/2026, GDD §4.1): na onda
# do chefe todos os sinalizadores dela ficam vermelhos (fundo vinho e borda vermelha grossa) e pulsam
# devagar enquanto estão na tela; o da rota por onde o chefe vem mostra o nome dele no lugar da letra. O
# painel da onda avisa numa linha vermelha à parte, no topo. O toque não muda; ondas comuns ficam iguais.

const Fabrica := preload("res://testes/apoio/fabrica.gd")
const CENA := preload("res://telas/partida/tela_partida.tscn")

var _vp: SubViewport


## Duas ondas: a 1ª comum (rota 0); a 2ª com comuns na rota 0 e o chefe na rota 1.
func _fase() -> FichaFase:
	var comum: Array[FichaGrupoDeOnda] = [Fabrica.grupo(Fabrica.inimigo(), 2, 0)]
	var do_chefe: Array[FichaGrupoDeOnda] = [Fabrica.grupo(Fabrica.inimigo(), 2, 0), Fabrica.grupo(Fabrica.chefe(), 1, 1)]
	var ondas: Array[FichaOnda] = [Fabrica.onda(comum), Fabrica.onda(do_chefe)]
	return Fabrica.fase_com_ondas(ondas, 10.0)


func _montar() -> TelaPartida:
	_vp = SubViewport.new()
	_vp.size = Vector2i(1080, 1920)
	add_child_autofree(_vp)
	var tela: TelaPartida = CENA.instantiate()
	tela.configurar_fase(_fase())
	_vp.add_child(tela)
	tela.set_process(false)
	await wait_process_frames(1)
	return tela


func _sinalizadores(tela: TelaPartida) -> Sinalizadores:
	return tela.get_node("%Sinalizadores")


func _sinalizador(tela: TelaPartida, rota: int) -> Button:
	return _sinalizadores(tela).get_node_or_null("Sinalizador%d" % rota)


## Até a onda do chefe: a 1ª começa e, com 10 s de espera, os sinalizadores da 2ª já estão na janela.
func _ate_a_onda_do_chefe(tela: TelaPartida) -> void:
	tela.partida.chamar_primeira_onda()
	tela._process(0.05)


func _borda(botao: Button) -> Color:
	var caixa := botao.get_theme_stylebox(&"normal") as StyleBoxFlat
	return caixa.border_color if caixa != null else Color.TRANSPARENT


func test_numa_onda_comum_o_sinalizador_e_o_de_sempre() -> void:
	var tela := await _montar()
	var botao := _sinalizador(tela, 0)
	assert_not_null(botao)
	assert_false(_sinalizadores(tela).de_chefe, "a 1ª onda não é do chefe")
	assert_false(botao.has_theme_stylebox_override(&"normal"), "sem estilo próprio")
	assert_eq(botao.text, "A\nIniciar")
	_sinalizadores(tela).pulsar(0.3)
	assert_eq(botao.scale, Vector2.ONE, "não pulsa")


func test_na_onda_do_chefe_todos_os_sinalizadores_ficam_vermelhos() -> void:
	var tela := await _montar()
	await _ate_a_onda_do_chefe(tela)
	assert_true(_sinalizadores(tela).de_chefe)
	for rota in [0, 1]:
		var botao := _sinalizador(tela, rota)
		assert_not_null(botao, "rota %d" % rota)
		for estado in [&"normal", &"hover", &"pressed", &"focus"]:
			var caixa := botao.get_theme_stylebox(estado) as StyleBoxFlat
			assert_not_null(caixa, "%s da rota %d" % [estado, rota])
			if caixa == null:
				continue
			assert_eq(caixa.border_color, Sinalizadores.COR_DA_BORDA_DO_CHEFE, "%s da rota %d" % [estado, rota])
			assert_eq(caixa.border_width_top, Sinalizadores.BORDA_DO_CHEFE)
		assert_eq((botao.get_theme_stylebox(&"normal") as StyleBoxFlat).bg_color, Sinalizadores.FUNDO_DO_CHEFE)


func test_so_a_rota_do_chefe_mostra_o_nome_dele() -> void:
	var tela := await _montar()
	await _ate_a_onda_do_chefe(tela)
	var segundos := _sinalizador(tela, 0).text.get_slice("\n", 1)
	assert_eq(_sinalizador(tela, 0).text, "A\n" + segundos, "a rota 0 segue com a letra")
	assert_eq(_sinalizador(tela, 1).text, "Aquiles\n" + segundos, "a rota do chefe mostra o nome")


func test_o_sinalizador_do_chefe_pulsa_devagar_e_volta_ao_tamanho() -> void:
	var tela := await _montar()
	await _ate_a_onda_do_chefe(tela)
	var botao := _sinalizador(tela, 1)
	var sinalizadores := _sinalizadores(tela)
	var maior := 1.0
	var menor := 2.0
	var tempo := 0.0
	while tempo < Sinalizadores.PERIODO_DO_PULSO:
		sinalizadores.pulsar(0.05)
		tempo += 0.05
		maior = maxf(maior, botao.scale.x)
		menor = minf(menor, botao.scale.x)
		assert_eq(botao.pivot_offset, botao.size / 2.0, "cresce a partir do meio")
	assert_almost_eq(maior, 1.0 + Sinalizadores.PULSO, 0.01, "cresce até o pulso")
	assert_almost_eq(menor, 1.0, 0.01, "volta ao tamanho")
	assert_eq(_sinalizador(tela, 0).scale, botao.scale, "todos juntos")


func test_o_toque_no_sinalizador_do_chefe_abre_o_painel_como_sempre() -> void:
	var tela := await _montar()
	await _ate_a_onda_do_chefe(tela)
	_sinalizador(tela, 1).pressed.emit()
	assert_true(tela.get_node("%PainelDaOnda").visible)
	assert_eq(tela.partida.ondas.iniciadas, 1, "um toque não antecipa")


func test_o_painel_da_onda_do_chefe_avisa_numa_linha_vermelha_no_topo() -> void:
	var tela := await _montar()
	var aviso := tela.get_node("%AvisoDaOnda") as Label
	_sinalizador(tela, 0).pressed.emit()
	assert_false(aviso.visible, "a onda comum não tem aviso")
	tela._paineis.fechar()
	await _ate_a_onda_do_chefe(tela)
	_sinalizador(tela, 1).pressed.emit()
	assert_true(aviso.visible)
	assert_eq(aviso.text, "Onda do chefe: Aquiles")
	assert_eq(aviso.get_theme_color(&"font_color"), PainelDaOnda.COR_DO_AVISO)
	assert_eq(aviso.get_index(), tela.get_node("%TituloDaOnda").get_index() + 1, "logo abaixo do título")
	assert_false((tela.get_node("%TextoDaOnda") as Label).text.contains("chefe"), "o aviso não se repete nas rotas")


func test_a_rota_do_chefe_na_ficha_da_onda() -> void:
	var fase := _fase()
	assert_eq(fase.ondas[0].rota_do_chefe(), -1)
	assert_eq(fase.ondas[1].rota_do_chefe(), 1)
