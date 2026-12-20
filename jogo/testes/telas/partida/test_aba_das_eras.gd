extends "res://testes/apoio/base_de_tela.gd"
# A aba Evoluir Castelo do painel do castelo (#272, GDD §8). Mudou em 20/12/2026, pedido do John (proposta
# "escada das eras"): antes os blocos ficavam lado a lado e o Evoluir pedia dois toques (Evoluir,
# Confirmar). Agora as eras sobem de baixo para cima, como uma escada, ligadas por setas; cada bloco tem a
# arte do castelo da era, o selo (atual, próxima, bloqueada, conquistada, em obra), o que a era dá ao
# chegar e as tecnologias, fechadas com "Em breve". O botão de evoluir fica no bloco da próxima era e pede
# a evolução num toque só. A aba não conhece a partida: recebe o estado e a recusa.

const Fabrica := preload("res://testes/apoio/fabrica.gd")

var _aba: AbaDasEras
var _pedidos := 0


func before_each() -> void:
	_pedidos = 0
	var vp := SubViewport.new()
	vp.size = Vector2i(1080, 1920)
	add_child_autofree(vp)
	_aba = AbaDasEras.new()
	_aba.custom_minimum_size.x = 1000
	vp.add_child(_aba)
	_aba.montar(null)
	_aba.evoluir.connect(func() -> void: _pedidos += 1)


func _mostrar(era := 1, em_obra := 0, segundos := 0, recusa := Recusa.NENHUMA) -> void:
	_aba.mostrar(Fabrica.eras(), era, em_obra, segundos, recusa)


func _no(nome: String) -> Control:
	return _aba.get_node("%" + nome)


func _botao() -> Button:
	return _no("BotaoEvoluirEra") as Button


func _texto(nome: String) -> String:
	return (_no(nome) as Label).text


func test_as_eras_sobem_de_baixo_para_cima() -> void:
	_mostrar()
	await wait_process_frames(2)
	var y1 := _no("BlocoDaEra1").get_global_rect().position.y
	var y2 := _no("BlocoDaEra2").get_global_rect().position.y
	var y3 := _no("BlocoDaEra3").get_global_rect().position.y
	assert_lt(y3, y2, "a Conquista fica acima da Fortificação")
	assert_lt(y2, y1, "a Fortificação fica acima da Fundação")


func test_cada_bloco_diz_a_era_e_o_selo() -> void:
	_mostrar()
	assert_eq(_texto("Era1"), "I · Fundação")
	assert_eq(_texto("Era2"), "II · Fortificação")
	assert_eq(_texto("Era3"), "III · Conquista")
	assert_eq(_texto("SeloDaEra1"), "Era atual")
	assert_eq(_texto("SeloDaEra2"), "Próxima era")
	assert_eq(_texto("SeloDaEra3"), "Bloqueada · 800 de Ouro")
	assert_true(_aba.era_acesa(1))
	assert_false(_aba.era_acesa(2))


func test_cada_bloco_diz_o_que_a_era_da_ao_chegar() -> void:
	_mostrar()
	assert_eq(_texto("GanhoDaEra2"), "Ganha: a 2ª evolução da torre")
	assert_eq(_texto("GanhoDaEra3"), "Ganha: nada ainda")
	assert_false(_no("GanhoDaEra1").visible, "a era de começo não tem o que dar")


func test_as_tecnologias_aparecem_fechadas_com_em_breve() -> void:
	_mostrar()
	for n in [1, 2, 3]:
		var tecnologias := _no("TecnologiasDaEra%d" % n) as Label
		assert_eq(tecnologias.text, "Tecnologias: Em breve")
		assert_true(tecnologias.visible)


func test_o_botao_fica_no_bloco_da_proxima_era_com_o_preco() -> void:
	_mostrar()
	assert_true(_no("BlocoDaEra2").is_ancestor_of(_botao()))
	assert_false(_botao().disabled)
	assert_eq(_botao().text, "Evoluir para Fortificação · 500 de Ouro")


func test_um_toque_so_pede_a_evolucao() -> void:
	_mostrar()
	_botao().pressed.emit()
	assert_eq(_pedidos, 1, "sem o segundo toque de Confirmar")


func test_sem_ouro_o_botao_fica_vermelho_e_desligado() -> void:
	_mostrar(1, 0, 0, Recusa.SEM_OURO)
	assert_true(_botao().disabled)
	assert_eq(_botao().text, "Evoluir para Fortificação · 500 de Ouro\nFalta Ouro")
	assert_eq(_aba.cor_de_fundo_do_botao(), AbaDasEras.COR_SEM_OURO)
	_botao().pressed.emit()
	_botao().pressed.emit()
	assert_eq(_pedidos, 0, "a regra é conferida no toque também")


func test_durante_a_obra_o_botao_conta_os_segundos() -> void:
	_mostrar(1, 2, 4, Recusa.OBRA_EM_ANDAMENTO)
	assert_true(_botao().disabled)
	assert_eq(_botao().text, "Construindo Fortificação… 4 s")
	assert_eq(_texto("SeloDaEra2"), "Em obra")
	assert_true(_aba.era_acesa(1))


func test_depois_da_obra_a_era_nova_e_a_atual_e_o_botao_sobe() -> void:
	_mostrar(2)
	assert_eq(_texto("SeloDaEra1"), "Conquistada")
	assert_eq(_texto("SeloDaEra2"), "Era atual")
	assert_eq(_texto("SeloDaEra3"), "Próxima era")
	assert_true(_aba.era_acesa(2))
	assert_false(_aba.era_acesa(1))
	assert_true(_no("BlocoDaEra3").is_ancestor_of(_botao()))
	assert_eq(_botao().text, "Evoluir para Conquista · 800 de Ouro")


func test_na_ultima_era_nao_ha_o_que_evoluir() -> void:
	_mostrar(3, 0, 0, Recusa.NIVEL_MAXIMO)
	assert_true(_botao().disabled)
	assert_eq(_botao().text, "Todas as eras conquistadas")


func test_em_pausa_o_botao_desliga() -> void:
	_mostrar(1, 0, 0, Recusa.PAUSA)
	assert_true(_botao().disabled)
	assert_eq(_botao().text, "Evoluir para Fortificação · 500 de Ouro\nEm pausa")


func test_fase_sem_eras_avisa() -> void:
	var nenhuma: Array[FichaEra] = []
	_aba.mostrar(nenhuma, 1, 0, 0, Recusa.NIVEL_MAXIMO)
	assert_true(_botao().disabled)
	assert_eq(_botao().text, "Sem eras nesta fase")


func test_cada_bloco_mostra_a_arte_do_castelo_da_era() -> void:
	var artes: Array[Texture2D] = [
		load("res://arte/castelo/troia_castelo.png"),
		load("res://arte/castelo/troia_castelo_era_2.png"),
		load("res://arte/castelo/troia_castelo_era_3.png"),
	]
	_aba.artes_das_eras = artes
	_mostrar()
	for n in [1, 2, 3]:
		assert_eq((_no("ArteDaEra%d" % n) as TextureRect).texture, artes[n - 1])


func test_sem_arte_o_bloco_nao_mostra_imagem() -> void:
	_mostrar()
	assert_false(_no("ArteDaEra1").visible)


func test_uma_seta_liga_cada_era_a_de_cima() -> void:
	_mostrar()
	await wait_process_frames(2)
	for n in [2, 3]:
		var seta := _no("SetaDaEra%d" % n)
		assert_lt(seta.get_global_rect().position.y, _no("BlocoDaEra%d" % (n - 1)).get_global_rect().position.y)
		assert_gt(seta.get_global_rect().position.y, _no("BlocoDaEra%d" % n).get_global_rect().position.y)


func test_os_textos_sao_legiveis() -> void:
	_mostrar()
	for nome in ["Era1", "SeloDaEra1", "GanhoDaEra2", "TecnologiasDaEra1", "BotaoEvoluirEra"]:
		assert_gte(_no(nome).get_theme_font_size("font_size"), 28, nome)


func test_o_evoluir_que_pode_ser_tocado_e_dourado() -> void:
	_mostrar()
	assert_eq(_aba.cor_de_fundo_do_botao(), AbaDasEras.COR_DO_EVOLUIR)
	assert_eq(_botao().get_theme_color("font_color"), AbaDasEras.COR_DO_TEXTO_DO_EVOLUIR)
