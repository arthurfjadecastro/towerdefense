extends "res://testes/apoio/base_de_tela.gd"
# O sinalizador da onda do chefe (#279; desenho confirmado pelo John em 16/12/2026, GDD §4.1): na onda
# do chefe todos os sinalizadores dela ficam vermelhos e pulsam devagar enquanto estão na tela. O painel da
# onda avisa em vermelho abaixo do título. Mudou em 26/12/2026, pedido do John (chamador novo): antes o botão
# de fundo vinho com o nome do chefe na rota dele; depois o medalhão com o rosto dele, anel e etiqueta vermelhos. O toque não muda; ondas comuns ficam iguais.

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


func _sinalizador(tela: TelaPartida, rota: int) -> ChamadorDaOnda:
	return _sinalizadores(tela).get_node_or_null("Sinalizador%d" % rota)


## Até a onda do chefe: a 1ª começa e, com 10 s de espera, os sinalizadores da 2ª já estão na janela.
func _ate_a_onda_do_chefe(tela: TelaPartida) -> void:
	tela.partida.chamar_primeira_onda()
	tela._process(0.05)


func test_numa_onda_comum_o_sinalizador_e_o_de_sempre() -> void:
	var tela := await _montar()
	var botao := _sinalizador(tela, 0)
	assert_not_null(botao)
	assert_false(_sinalizadores(tela).de_chefe, "a 1ª onda não é do chefe")
	assert_eq(botao.cor(), ChamadorDaOnda.COR)
	assert_eq(botao.legenda, "Iniciar")
	_sinalizadores(tela).pulsar(0.3)
	assert_eq(botao.scale, Vector2.ONE, "não pulsa")


func test_na_onda_do_chefe_todos_os_sinalizadores_ficam_vermelhos() -> void:
	var tela := await _montar()
	await _ate_a_onda_do_chefe(tela)
	assert_true(_sinalizadores(tela).de_chefe)
	for rota in [0, 1]:
		var botao := _sinalizador(tela, rota)
		assert_not_null(botao, "rota %d" % rota)
		assert_eq(botao.cor(), ChamadorDaOnda.COR_DO_CHEFE)


func test_so_a_rota_do_chefe_mostra_o_rosto_dele() -> void:
	var tela := await _montar()
	await _ate_a_onda_do_chefe(tela)
	assert_false(_sinalizador(tela, 0).ficha.chefe)
	assert_true(_sinalizador(tela, 1).ficha.chefe)
	assert_true(_sinalizador(tela, 1).tem_rosto())
	assert_eq(_sinalizador(tela, 1).legenda, _sinalizador(tela, 0).legenda, "os segundos são os mesmos")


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
	var aviso := tela.get_node("%SubtituloDaOnda") as Label
	_sinalizador(tela, 0).pressed.emit()
	assert_eq(aviso.text, "2 inimigos em 1 rota", "a onda comum não tem aviso")
	tela._paineis.fechar()
	await _ate_a_onda_do_chefe(tela)
	_sinalizador(tela, 1).pressed.emit()
	assert_eq(aviso.text, "Onda do chefe: Aquiles")
	assert_eq(aviso.get_theme_color(&"font_color"), PainelDaOnda.COR_DO_AVISO)
	assert_eq(aviso.get_index(), tela.get_node("%TituloDaOnda").get_index() + 1, "logo abaixo do título")
	assert_string_contains(tela.get_node("%PainelDaOnda").descricao(), "Meio: 1 Aquiles")


func test_a_rota_do_chefe_na_ficha_da_onda() -> void:
	var fase := _fase()
	assert_eq(fase.ondas[0].rota_do_chefe(), -1)
	assert_eq(fase.ondas[1].rota_do_chefe(), 1)


# --- A rota do ataque pesado (pedido do John em 27/12/2026) ---


func test_so_o_sinalizador_da_rota_pesada_fica_vermelho_e_pulsa() -> void:
	var fase := _fase()
	var grupos: Array[FichaGrupoDeOnda] = [Fabrica.grupo(Fabrica.inimigo(), 2, 0), Fabrica.grupo(Fabrica.inimigo(), 5, 1)]
	fase.ondas = [Fabrica.onda(grupos)] as Array[FichaOnda]
	fase.ondas[0].rota_pesada = 1
	_vp = SubViewport.new()
	_vp.size = Vector2i(1080, 1920)
	add_child_autofree(_vp)
	var tela: TelaPartida = CENA.instantiate()
	tela.configurar_fase(fase)
	_vp.add_child(tela)
	tela.set_process(false)
	await wait_process_frames(1)
	assert_eq(_sinalizador(tela, 0).cor(), ChamadorDaOnda.COR)
	assert_eq(_sinalizador(tela, 1).cor(), ChamadorDaOnda.COR_DO_CHEFE)
	_sinalizadores(tela).pulsar(Sinalizadores.PERIODO_DO_PULSO / 2.0)
	assert_eq(_sinalizador(tela, 0).scale, Vector2.ONE)
	assert_gt(_sinalizador(tela, 1).scale.x, 1.0)
