extends "res://testes/apoio/base_de_tela.gd"
# A aba Evoluir Castelo do painel do castelo (#272, GDD §8). Mudou em 20/12/2026, pedido do John (proposta
# "escada das eras"): antes os blocos ficavam lado a lado e o Evoluir pedia dois toques (Evoluir,
# Confirmar). Agora as eras sobem de baixo para cima, como uma escada, ligadas por setas; cada bloco tem a
# arte do castelo da era, o selo (atual, próxima, bloqueada, conquistada, em obra), o que a era dá ao
# chegar e as tecnologias, fechadas com "Em breve". O botão de evoluir fica no bloco da próxima era e pede
# a evolução num toque só. A aba não conhece a partida: recebe o estado e a recusa.
# Mudou em 26/12/2026, pedido do John (desenho aprovado): antes o bloco da era dizia o que ela dá e tinha o
# botão da tecnologia do teto; depois, a era fica à esquerda, só com a arte, o nome e o selo ou o Evoluir, e as
# tecnologias são cartas à direita, uma linha por era, com o detalhe e o Comprar embaixo. As que não existem
# ficam esmaecidas, com "Em breve".

const Fabrica := preload("res://testes/apoio/fabrica.gd")

var _aba: AbaDasEras
var _pedidos := 0
var _compras := 0


func before_each() -> void:
	_pedidos = 0
	_compras = 0
	var vp := SubViewport.new()
	vp.size = Vector2i(1080, 1920)
	add_child_autofree(vp)
	_aba = AbaDasEras.new()
	_aba.custom_minimum_size.x = 1000
	vp.add_child(_aba)
	_aba.montar(null)
	_aba.evoluir.connect(func() -> void: _pedidos += 1)
	_aba.ampliar_teto.connect(func() -> void: _compras += 1)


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
	assert_false(_no("SeloDaEra2").visible, "na próxima era o botão Evoluir ocupa o lugar do selo")
	assert_eq(_texto("SeloDaEra3"), "800 de Ouro")
	assert_true(_aba.era_acesa(1))
	assert_false(_aba.era_acesa(2))


func test_o_botao_fica_no_bloco_da_proxima_era_com_o_preco() -> void:
	_mostrar()
	assert_true(_no("BlocoDaEra2").is_ancestor_of(_botao()))
	assert_false(_botao().disabled)
	assert_eq(_botao().text, "Evoluir · 500")


func test_um_toque_so_pede_a_evolucao() -> void:
	_mostrar()
	_botao().pressed.emit()
	assert_eq(_pedidos, 1, "sem o segundo toque de Confirmar")


func test_sem_ouro_o_botao_fica_vermelho_e_desligado() -> void:
	_mostrar(1, 0, 0, Recusa.SEM_OURO)
	assert_true(_botao().disabled)
	assert_eq(_botao().text, "Falta Ouro · 500")
	assert_eq(_aba.cor_de_fundo_do_botao(), AbaDasEras.COR_SEM_OURO)
	_botao().pressed.emit()
	_botao().pressed.emit()
	assert_eq(_pedidos, 0, "a regra é conferida no toque também")


func test_durante_a_obra_o_botao_conta_os_segundos() -> void:
	_mostrar(1, 2, 4, Recusa.OBRA_EM_ANDAMENTO)
	assert_true(_botao().disabled)
	assert_eq(_botao().text, "Construindo… 4 s")
	assert_true(_aba.era_acesa(1))


func test_depois_da_obra_a_era_nova_e_a_atual_e_o_botao_sobe() -> void:
	_mostrar(2)
	assert_eq(_texto("SeloDaEra1"), "Conquistada")
	assert_eq(_texto("SeloDaEra2"), "Era atual")
	assert_true(_aba.era_acesa(2))
	assert_false(_aba.era_acesa(1))
	assert_true(_no("BlocoDaEra3").is_ancestor_of(_botao()))
	assert_eq(_botao().text, "Evoluir · 800")


func test_na_ultima_era_nao_ha_o_que_evoluir() -> void:
	_mostrar(3, 0, 0, Recusa.NIVEL_MAXIMO)
	assert_true(_botao().disabled)
	assert_false(_botao().visible)


func test_em_pausa_o_botao_desliga() -> void:
	_mostrar(1, 0, 0, Recusa.PAUSA)
	assert_true(_botao().disabled)
	assert_eq(_botao().text, "Em pausa")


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
	for nome in ["Era1", "SeloDaEra1", "NomeDoTeto1", "EstadoDoTeto1", "TextoDoDetalhe", "BotaoEvoluirEra", "BotaoComprarTecnologia"]:
		assert_gte(_no(nome).get_theme_font_size("font_size"), 28, nome)


func test_o_evoluir_que_pode_ser_tocado_e_dourado() -> void:
	_mostrar()
	assert_eq(_aba.cor_de_fundo_do_botao(), AbaDasEras.COR_DO_EVOLUIR)
	assert_eq(_botao().get_theme_color("font_color"), AbaDasEras.COR_DO_TEXTO_DO_EVOLUIR)


# --- As tecnologias ---

const ERAS_DO_TETO: Array[int] = [2, 3]


func _com_teto(era := 1, compradas := 0, recusa := Recusa.NENHUMA) -> void:
	var eras := Fabrica.fase_com_teto().eras
	_aba.mostrar(eras, era, 0, 0, Recusa.NENHUMA)
	_aba.mostrar_o_teto(10, ERAS_DO_TETO, compradas, recusa)


func _comprar() -> Button:
	return _no("BotaoComprarTecnologia") as Button


func _tocar(nome: String) -> void:
	(_no(nome) as Button).pressed.emit()


func test_cada_era_tem_a_carta_do_teto_na_linha_dela() -> void:
	_com_teto()
	await wait_process_frames(2)
	assert_eq(_texto("NomeDoTeto1"), "Até 10 tropas")
	assert_eq(_texto("NomeDoTeto2"), "Até 12 tropas")
	assert_eq(_texto("NomeDoTeto3"), "Até 15 tropas")
	assert_eq(_texto("EstadoDoTeto1"), "Ativa")
	assert_eq(_texto("EstadoDoTeto2"), "Era II")
	assert_eq(_texto("EstadoDoTeto3"), "Era III")
	for n in [1, 2, 3]:
		var carta := _no("CartaDoTeto%d" % n).get_global_rect()
		var bloco := _no("BlocoDaEra%d" % n).get_global_rect()
		assert_almost_eq(carta.position.y, bloco.position.y, 1.0, "na linha da era %d" % n)
		assert_gt(carta.position.x, bloco.end.x, "ao lado da era %d" % n)


func test_as_que_nao_existem_ficam_esmaecidas_com_em_breve() -> void:
	_com_teto(3, 2, Recusa.NIVEL_MAXIMO)
	for nome in ["EmBreve_1_1", "EmBreve_1_2", "EmBreve_1_3", "EmBreve_2_2", "EmBreve_2_3"]:
		var carta := _no(nome)
		assert_lt(carta.modulate.a, 1.0, nome + " esmaecida")
		assert_false(carta is Button, nome + " não se toca")
		var textos: Array = carta.find_children("*", "Label", true, false).map(func(r: Label) -> String: return r.text)
		assert_has(textos, "Em breve", nome)


func test_a_carta_a_venda_ja_vem_escolhida_e_se_compra_embaixo() -> void:
	_com_teto(2)
	assert_eq(_texto("EstadoDoTeto2"), "300")
	assert_eq(_texto("TituloDoDetalhe"), "Até 12 tropas")
	assert_true(_comprar().visible)
	assert_eq(_comprar().text, "Comprar · 300")
	assert_eq(_aba.cor_de_fundo_do_comprar(), AbaDasEras.COR_DO_EVOLUIR)
	_comprar().pressed.emit()
	assert_eq(_compras, 1)


func test_na_era_seguinte_a_tecnologia_da_anterior_continua_a_venda() -> void:
	_com_teto(3)
	assert_eq(_texto("TituloDoDetalhe"), "Até 12 tropas")
	assert_eq(_comprar().text, "Comprar · 300")


func test_a_tecnologia_pede_a_anterior() -> void:
	_com_teto(3)
	_tocar("CartaDoTeto3")
	assert_eq(_texto("TituloDoDetalhe"), "Até 15 tropas")
	assert_string_contains(_texto("TextoDoDetalhe"), "Compre antes a da Fortificação.")
	assert_false(_comprar().visible)
	_comprar().pressed.emit()
	assert_eq(_compras, 0, "a regra é conferida no toque também")


func test_a_tecnologia_pede_a_era_dela() -> void:
	_com_teto(1)
	_tocar("CartaDoTeto2")
	assert_string_contains(_texto("TextoDoDetalhe"), "Chegue à Fortificação para comprar.")
	assert_false(_comprar().visible)


## O toque duplo não compra duas: depois da compra, o detalhe fica na comprada, sem o botão.
func test_depois_da_compra_o_toque_duplo_nao_compra_a_seguinte() -> void:
	_com_teto(3)
	_comprar().pressed.emit()
	_com_teto(3, 1)
	assert_eq(_texto("EstadoDoTeto2"), "Comprada")
	assert_eq(_texto("TituloDoDetalhe"), "Até 12 tropas")
	assert_false(_comprar().visible)
	_comprar().pressed.emit()
	assert_eq(_compras, 1)
	_tocar("CartaDoTeto3")
	assert_eq(_comprar().text, "Comprar · 500")


func test_sem_ouro_o_comprar_fica_vermelho() -> void:
	_com_teto(2, 0, Recusa.SEM_OURO)
	assert_true(_comprar().disabled)
	assert_eq(_comprar().text, "Falta Ouro · 300")
	assert_eq(_aba.cor_de_fundo_do_comprar(), AbaDasEras.COR_SEM_OURO)
	_comprar().pressed.emit()
	assert_eq(_compras, 0)


func test_em_pausa_nao_compra() -> void:
	_com_teto(2, 0, Recusa.PAUSA)
	assert_true(_comprar().disabled)
	assert_eq(_comprar().text, "Em pausa")


func test_tocar_na_era_mostra_o_que_ela_da() -> void:
	_com_teto(2)
	_aba.escolher(AbaDasEras.ERA, 2)
	assert_eq(_texto("TituloDoDetalhe"), "II · Fortificação")
	assert_string_contains(_texto("TextoDoDetalhe"), "Ganha: a 2ª evolução da torre.")
	assert_string_contains(_texto("TextoDoDetalhe"), "Libera a tecnologia de 12 tropas.")
	assert_false(_comprar().visible)


func test_sem_nada_a_comprar_o_detalhe_mostra_a_proxima_era() -> void:
	_com_teto(1)
	assert_eq(_texto("TituloDoDetalhe"), "II · Fortificação")


func test_fase_sem_teto_nao_mostra_a_carta() -> void:
	_mostrar()
	_aba.mostrar_o_teto(0, [] as Array[int], 0, Recusa.NIVEL_MAXIMO)
	assert_true((_no("CartaDoTeto1") as Button).disabled)
	assert_eq(_no("CartaDoTeto1").modulate.a, 0.0)


## Nenhum texto das cartas nem do detalhe passa da borda, em qualquer estado.
func test_os_textos_cabem_nas_cartas_e_no_detalhe() -> void:
	for era in [1, 2, 3]:
		_com_teto(era)
		for n in [1, 2, 3]:
			for tipo in [AbaDasEras.TECNOLOGIA, AbaDasEras.ERA]:
				_aba.escolher(tipo, n)
				await wait_process_frames(2)
				var texto := _no("TextoDoDetalhe") as Label
				assert_eq(texto.get_visible_line_count(), texto.get_line_count(), "detalhe %d da era %d" % [tipo, n])
	for nome in ["CartaDoTeto1", "CartaDoTeto2", "CartaDoTeto3", "EmBreve_1_1", "EmBreve_1_2", "EmBreve_1_3", "EmBreve_2_2", "EmBreve_2_3"]:
		var carta := _no(nome).get_global_rect().grow(1.0)
		for rotulo: Label in _no(nome).find_children("*", "Label", true, false):
			assert_true(carta.encloses(rotulo.get_global_rect()), nome + ": " + rotulo.text)


# --- A barra de abates (pedido do John em 27/12/2026) ---


func _pedindo_abates(abates: int, recusa: StringName) -> void:
	var eras := Fabrica.eras()
	eras[1].abates_para_evoluir = 100
	eras[2].abates_para_evoluir = 300
	_aba.mostrar(eras, 1, 0, 0, recusa, abates)


func test_faltando_abates_o_botao_vira_a_barra() -> void:
	_pedindo_abates(72, Recusa.SEM_ABATES)
	assert_eq(_botao().text, "72/100 inimigos")
	assert_true(_botao().disabled)
	var barra := _no("BarraDosAbates") as BarraDeContagem
	assert_true(barra.visible)
	assert_almost_eq(barra.fracao, 0.72, 0.001)
	await wait_process_frames(2)
	assert_true(_botao().get_global_rect().encloses(barra.get_global_rect()))
	_botao().pressed.emit()
	assert_eq(_pedidos, 0)
	_pedindo_abates(73, Recusa.SEM_ABATES)
	assert_eq(_botao().text, "73/100 inimigos")


func test_com_a_barra_cheia_volta_o_preco() -> void:
	_pedindo_abates(100, Recusa.SEM_OURO)
	assert_eq(_botao().text, "Falta Ouro · 500")
	assert_false((_no("BarraDosAbates") as Control).visible)
	_pedindo_abates(140, Recusa.NENHUMA)
	assert_eq(_botao().text, "Evoluir · 500")
	assert_false(_botao().disabled)


func test_o_detalhe_da_era_diz_o_que_ela_pede() -> void:
	_pedindo_abates(10, Recusa.SEM_ABATES)
	_aba.escolher(AbaDasEras.ERA, 3)
	assert_eq(_texto("TituloDoDetalhe"), "III · Conquista · pede 300 inimigos e 800 de Ouro")
	_aba.escolher(AbaDasEras.ERA, 1)
	assert_eq(_texto("TituloDoDetalhe"), "I · Fundação")
