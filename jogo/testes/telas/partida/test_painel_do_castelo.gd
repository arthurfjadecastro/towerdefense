extends "res://testes/apoio/base_de_tela.gd"

const Fabrica := preload("res://testes/apoio/fabrica.gd")

var _painel: PainelDoCastelo
var _fichas: Array[FichaUnidade]
var _confirmados: Array = []
var _repeticoes := 0
var _salvos: Array = []
var _fechamentos := 0


## Fichas com nome e números redondos, para os textos das cartas.
func _ficha(base: FichaUnidade, nome: String) -> FichaUnidade:
	base.nome = nome
	base.vida = 200.0
	base.ataque = 20.0
	base.defesa = 20.0
	return base


func _montar(largura := 1080) -> void:
	_confirmados = []
	_repeticoes = 0
	_salvos = []
	_fechamentos = 0
	var vp := SubViewport.new()
	vp.size = Vector2i(largura, 1920)
	add_child_autofree(vp)
	_fichas = Fabrica.lista([_ficha(Fabrica.infantaria(), "Infantaria"),
			_ficha(Fabrica.arqueiro(), "Arqueiro"), _ficha(Fabrica.cavalaria(), "Cavalaria")])
	_painel = PainelDoCastelo.new()
	_painel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_painel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	vp.add_child(_painel)
	_painel.montar(_fichas)
	_painel.visible = true
	_painel.confirmar.connect(func(unidades: Array[FichaUnidade], preset: int, repetida: bool) -> void: _confirmados.append([unidades, preset, repetida]))
	_painel.repetir.connect(func() -> void: _repeticoes += 1)
	_painel.salvar_preset.connect(func(i: int, unidades: Array[FichaUnidade]) -> void: _salvos.append([i, unidades]))
	_painel.fechar.connect(func() -> void: _fechamentos += 1)
	var pequeno := Fabrica.lista([_fichas[0], _fichas[0]])
	var grande := Fabrica.lista([_fichas[0], _fichas[0], _fichas[0], _fichas[1], _fichas[1]])
	_painel.definir_presets(PackedStringArray(["Pequeno", "Grande"]), [pequeno, grande])
	_painel.atualizar(1000, false, 0, "A tropa espera no portão")


func _no(nome: String) -> Control:
	return _painel.get_node("%" + nome)


func _tocar_carta(indice: int, vezes := 1, saldo := 1000) -> void:
	for _i in vezes:
		_no("Carta%d" % indice).pressed.emit()
	_painel.atualizar(saldo, false, 0, "A tropa espera no portão")


func test_ao_montar_tem_tres_cartas_com_o_texto_certo_e_a_montagem_vazia() -> void:
	_montar()
	assert_eq(_no("Carta0").text, "Infantaria\nLinha de frente\n70 de Comida\nVida 200 · Atq 20 · Def 20")
	assert_eq(_no("Carta1").text, "Arqueiro\nDano à distância\n50 de Comida\nVida 200 · Atq 20 · Def 20")
	assert_eq(_no("Carta2").text, "Cavalaria\nReação rápida\n110 de Comida\nVida 200 · Atq 20 · Def 20")
	for i in Composicao.MAXIMO_DE_UNIDADES:
		assert_true(_lugar_vazio(i), "lugar %d vazio" % i)
	assert_true(_no("BotaoComprarTropa").disabled)
	assert_eq(_no("BotaoComprarTropa").text, "Comprar tropa\nEscolha 2 unidades")
	assert_true(_no("BotaoRepetir").disabled)
	assert_eq(_no("BotaoRepetir").text, "Repetir")


func test_comprar_tropa_mostra_o_custo_da_montagem_e_o_destino() -> void:
	_montar()
	_tocar_carta(0, 2)
	_tocar_carta(1)
	assert_false(_no("BotaoComprarTropa").disabled)
	assert_eq(_no("BotaoComprarTropa").text, "Comprar tropa · 190 de Comida\nA tropa espera no portão")


func test_com_uma_unidade_so_comprar_fica_desligado() -> void:
	_montar()
	_tocar_carta(0)
	assert_true(_no("BotaoComprarTropa").disabled)
	_no("BotaoComprarTropa").pressed.emit()
	assert_eq(_confirmados.size(), 0)


func test_carta_sem_saldo_fica_desligada_e_avermelhada_e_nao_acrescenta() -> void:
	_montar()
	_tocar_carta(0)
	_painel.atualizar(139, false, 0, "x")
	assert_true(_no("Carta0").disabled)
	assert_true(_no("Carta2").disabled)
	for i in [0, 2]:
		var fundo := _no("Carta%d" % i).get_theme_stylebox("disabled") as StyleBoxFlat
		assert_not_null(fundo)
		assert_eq(fundo.bg_color, Color(0.42, 0.12, 0.1), "fundo vermelho escuro da carta %d" % i)
		assert_gte(_no("Carta%d" % i).find_child("Detalhe", true, false).get_theme_color("font_color").get_luminance(), 0.7, "texto claro")
	assert_false(_no("Carta1").disabled)
	assert_ne((_no("Carta1").get_theme_stylebox("normal") as StyleBoxFlat).bg_color, Color(0.42, 0.12, 0.1))
	_no("Carta2").pressed.emit()
	assert_eq(_painel.composicao().quantidade(), 1)


func test_com_dez_unidades_todas_as_cartas_ficam_desligadas() -> void:
	_montar()
	_tocar_carta(1, 10, 100000)
	assert_eq(_painel.composicao().quantidade(), 10)
	for i in 3:
		assert_true(_no("Carta%d" % i).disabled, "carta %d" % i)
	_no("Carta0").pressed.emit()
	assert_eq(_painel.composicao().quantidade(), 10)


func test_montagem_acima_do_saldo_nao_compra() -> void:
	_montar()
	_tocar_carta(0, 2)
	_tocar_carta(1)
	_painel.atualizar(189, false, 0, "x")
	assert_true(_no("BotaoComprarTropa").disabled)
	_no("BotaoComprarTropa").pressed.emit()
	assert_eq(_confirmados.size(), 0)


func test_comprar_avisa_com_as_fichas_na_ordem_e_nao_limpa() -> void:
	_montar()
	_tocar_carta(0, 2)
	_tocar_carta(1)
	_no("BotaoComprarTropa").pressed.emit()
	assert_eq(_confirmados.size(), 1)
	assert_eq(_confirmados[0][0], [_fichas[0], _fichas[0], _fichas[1]] as Array[FichaUnidade])
	assert_eq(_confirmados[0][1], -1)
	assert_eq(_painel.composicao().quantidade(), 3)


func test_limpar_e_limpar_montagem_zeram() -> void:
	_montar()
	_tocar_carta(0, 3)
	_no("BotaoLimpar").pressed.emit()
	assert_eq(_painel.composicao().quantidade(), 0)
	_tocar_carta(0, 3)
	_painel.limpar_montagem()
	assert_eq(_painel.composicao().quantidade(), 0)
	for i in Composicao.MAXIMO_DE_UNIDADES:
		assert_true(_lugar_vazio(i), "lugar %d" % i)


func test_limpar_esvazia_os_dez_lugares() -> void:
	_montar()
	_tocar_carta(1, 10)
	for i in Composicao.MAXIMO_DE_UNIDADES:
		assert_false(_lugar_vazio(i), "cheio: lugar %d" % i)
	_no("BotaoLimpar").pressed.emit()
	for i in Composicao.MAXIMO_DE_UNIDADES:
		assert_true(_lugar_vazio(i), "lugar %d" % i)
		assert_eq(_no("Lugar%d" % i).text, str(i + 1))


func test_repetir_mostra_o_custo_e_avisa() -> void:
	_montar()
	_painel.atualizar(1000, true, 190, "x", true)
	assert_eq(_no("BotaoRepetir").text, "Repetir (190)")
	assert_false(_no("BotaoRepetir").disabled)
	_no("BotaoRepetir").pressed.emit()
	assert_eq(_repeticoes, 1)
	_painel.atualizar(189, true, 190, "x", false)
	assert_true(_no("BotaoRepetir").disabled)
	_no("BotaoRepetir").pressed.emit()
	assert_eq(_repeticoes, 1)


# Repetir carrega, não compra (#203): quem conhece a última tropa a entrega ao painel, que a põe na
# montagem; a compra é pelo Comprar tropa, que avisa se a montagem ficou como Repetir a carregou.

func _ultima() -> Array[FichaUnidade]:
	return Fabrica.lista([_fichas[0], _fichas[1], _fichas[1]])


func test_carregar_a_ultima_poe_a_tropa_na_montagem_sem_confirmar() -> void:
	_montar()
	_painel.carregar_a_ultima(_ultima())
	assert_eq(_painel.composicao().unidades, _ultima())
	assert_eq(_confirmados.size(), 0, "carregar não compra")
	assert_false(_no("BotaoComprarTropa").disabled)


func test_a_ultima_confirmada_sem_mudanca_vai_como_repetida() -> void:
	_montar()
	_painel.carregar_a_ultima(_ultima())
	_no("BotaoComprarTropa").pressed.emit()
	assert_eq(_confirmados[0], [_ultima(), -1, true])


func test_mexer_na_montagem_depois_de_carregar_a_ultima_desfaz_a_repeticao() -> void:
	_montar()
	_painel.carregar_a_ultima(_ultima())
	_tocar_carta(2)
	_no("BotaoComprarTropa").pressed.emit()
	assert_false(_confirmados[0][2], "carta")
	_confirmados.clear()
	_painel.carregar_a_ultima(_ultima())
	_no("Preset0").pressed.emit()
	_no("BotaoComprarTropa").pressed.emit()
	assert_eq(_confirmados[0].slice(1), [0, false], "preset")
	_confirmados.clear()
	_painel.carregar_a_ultima(_ultima())
	_no("BotaoLimpar").pressed.emit()
	_tocar_carta(0, 1)
	_tocar_carta(1, 2)
	_no("BotaoComprarTropa").pressed.emit()
	assert_eq(_confirmados[0].slice(1), [-1, false], "Limpar")
	_confirmados.clear()
	_no("Preset0").pressed.emit()
	_painel.carregar_a_ultima(_ultima())
	_no("BotaoComprarTropa").pressed.emit()
	assert_eq(_confirmados[0].slice(1), [-1, true], "a última depois do preset desfaz o preset")


func test_a_ultima_acima_do_saldo_nao_entra_na_montagem() -> void:
	_montar()
	_tocar_carta(2)
	# A última custa 170.
	_painel.atualizar(169, false, 0, "x")
	_painel.carregar_a_ultima(_ultima())
	assert_eq(_painel.composicao().unidades, Fabrica.lista([_fichas[2]]), "nada mudou")


func test_carregar_a_ultima_tira_o_aviso() -> void:
	_montar()
	_painel.mostrar_aviso("aviso")
	_painel.carregar_a_ultima(_ultima())
	assert_ne(_aviso_a_vista(), "aviso")


func test_carregar_a_ultima_no_modo_salvar_sai_do_modo_salvar() -> void:
	_montar()
	_tocar_carta(2, 2)
	_no("BotaoSalvarPreset").pressed.emit()
	assert_eq(_no("Preset0").text, "Salvar em Pequeno")
	_painel.carregar_a_ultima(_ultima())
	assert_eq(_no("Preset0").text, "Pequeno (140)", "fora do modo salvar")
	_no("Preset0").pressed.emit()
	assert_eq(_salvos.size(), 0, "o preset carrega, não salva")
	assert_eq(_painel.composicao().unidades, Fabrica.lista([_fichas[0], _fichas[0]]))


func test_preset_troca_a_montagem_e_confirma_como_preset() -> void:
	_montar()
	_no("Preset1").pressed.emit()
	assert_eq(_painel.composicao().unidades, [_fichas[0], _fichas[0], _fichas[0], _fichas[1], _fichas[1]] as Array[FichaUnidade])
	_no("BotaoComprarTropa").pressed.emit()
	assert_eq(_confirmados[0][1], 1)


func test_mexer_na_montagem_depois_do_preset_desfaz_o_preset() -> void:
	_montar()
	_no("Preset0").pressed.emit()
	_tocar_carta(2)
	_no("BotaoComprarTropa").pressed.emit()
	assert_eq(_confirmados[0][1], -1)
	_confirmados.clear()
	_no("Preset0").pressed.emit()
	_no("BotaoLimpar").pressed.emit()
	_tocar_carta(0, 2)
	_no("BotaoComprarTropa").pressed.emit()
	assert_eq(_confirmados[0][1], -1)


func test_carta_recusada_nao_desfaz_o_preset() -> void:
	_montar()
	_no("Preset0").pressed.emit()
	_painel.atualizar(140, false, 0, "x")
	_no("Carta2").pressed.emit()
	_no("BotaoComprarTropa").pressed.emit()
	assert_eq(_confirmados[0][1], 0)


func test_texto_dos_presets_tem_nome_e_custo() -> void:
	_montar()
	assert_eq(_no("Preset0").text, "Pequeno (140)")
	assert_eq(_no("Preset1").text, "Grande (310)")


func test_preset_acima_do_saldo_fica_desligado() -> void:
	_montar()
	_painel.atualizar(300, false, 0, "x")
	assert_false(_no("Preset0").disabled)
	assert_true(_no("Preset1").disabled)
	_no("Preset1").pressed.emit()
	assert_eq(_painel.composicao().quantidade(), 0)


func test_modo_salvar_guarda_a_montagem_no_preset_tocado() -> void:
	_montar()
	assert_true(_no("BotaoSalvarPreset").disabled)
	_tocar_carta(2, 2)
	assert_false(_no("BotaoSalvarPreset").disabled)
	_no("BotaoSalvarPreset").pressed.emit()
	assert_eq(_no("Preset0").text, "Salvar em Pequeno")
	assert_eq(_no("Preset1").text, "Salvar em Grande")
	_no("Preset0").pressed.emit()
	assert_eq(_salvos.size(), 1)
	assert_eq(_salvos[0][0], 0)
	assert_eq(_salvos[0][1], [_fichas[2], _fichas[2]] as Array[FichaUnidade])
	assert_eq(_no("Preset0").text, "Pequeno (140)")
	assert_eq(_confirmados.size(), 0)


func test_modo_salvar_deixa_todos_os_presets_ligados_e_sai_se_a_montagem_invalida() -> void:
	_montar()
	_tocar_carta(2, 2)
	_no("BotaoSalvarPreset").pressed.emit()
	_painel.atualizar(10, false, 0, "x")
	assert_false(_no("Preset1").disabled)
	_no("BotaoLimpar").pressed.emit()
	assert_eq(_no("Preset0").text, "Pequeno (140)")
	assert_true(_no("BotaoSalvarPreset").disabled)


func test_definir_presets_de_novo_atualiza_textos_e_custos() -> void:
	_montar()
	_painel.definir_presets(PackedStringArray(["Barato", "Caro"]),
			[Fabrica.lista([_fichas[1], _fichas[1]]), Fabrica.lista([_fichas[2], _fichas[2]])])
	assert_eq(_no("Preset0").text, "Barato (100)")
	assert_eq(_no("Preset1").text, "Caro (220)")
	assert_false(_no("Preset2").visible)


## Os três presets como a praia os entrega: com nome e sem tropa nenhuma.
func _presets_vazios() -> void:
	var vazia: Array[FichaUnidade] = []
	_painel.definir_presets(PackedStringArray(["Pouco recurso", "Médio recurso", "Muito recurso"]),
			[vazia, vazia, vazia], [true, true, true])


func test_preset_vazio_mostra_o_nome_e_vazio_e_fica_desligado() -> void:
	_montar()
	_presets_vazios()
	for i in 3:
		assert_true(_no("Preset%d" % i).visible)
		assert_true(_no("Preset%d" % i).disabled, "preset %d" % i)
	assert_eq(_no("Preset0").text, "Pouco recurso\n(vazio)")
	assert_eq(_no("Preset1").text, "Médio recurso\n(vazio)")
	assert_eq(_no("Preset2").text, "Muito recurso\n(vazio)")


func test_tocar_num_preset_vazio_nao_carrega_nada() -> void:
	_montar()
	_presets_vazios()
	_no("Preset0").pressed.emit()
	assert_eq(_painel.composicao().quantidade(), 0)
	assert_eq(_confirmados.size(), 0)
	assert_eq(_salvos.size(), 0)


func test_no_modo_salvar_o_preset_vazio_fica_ligado_e_recebe_a_montagem() -> void:
	_montar()
	_presets_vazios()
	_tocar_carta(0, 2)
	_no("BotaoSalvarPreset").pressed.emit()
	for i in 3:
		assert_false(_no("Preset%d" % i).disabled, "preset %d" % i)
	assert_eq(_no("Preset0").text, "Salvar em Pouco recurso")
	_no("Preset0").pressed.emit()
	assert_eq(_salvos.size(), 1)
	assert_eq(_salvos[0][0], 0)
	assert_eq(_salvos[0][1].size(), 2)


func test_depois_de_salvar_o_botao_mostra_o_nome_e_o_custo() -> void:
	_montar()
	_presets_vazios()
	var duas := Fabrica.lista([_fichas[0], _fichas[0]])
	_painel.definir_presets(PackedStringArray(["Pouco recurso", "Médio recurso", "Muito recurso"]),
			[duas, [] as Array[FichaUnidade], [] as Array[FichaUnidade]], [false, true, true])
	assert_eq(_no("Preset0").text, "Pouco recurso (140)")
	assert_false(_no("Preset0").disabled)
	assert_eq(_no("Preset1").text, "Médio recurso\n(vazio)")
	assert_true(_no("Preset1").disabled)
	_no("Preset0").pressed.emit()
	assert_eq(_painel.composicao().quantidade(), 2)
	_no("BotaoComprarTropa").pressed.emit()
	assert_eq(_confirmados[0][1], 0, "o preset intacto")


func test_limpar_a_montagem_no_modo_salvar_desliga_o_modo_e_os_vazios_nao_salvam() -> void:
	_montar()
	_presets_vazios()
	_tocar_carta(0, 2)
	_no("BotaoSalvarPreset").pressed.emit()
	assert_false(_no("Preset0").disabled)
	_painel.limpar_montagem()
	for i in 3:
		assert_true(_no("Preset%d" % i).disabled, "preset %d" % i)
		assert_true(_no("Preset%d" % i).text.ends_with("(vazio)"), "preset %d" % i)
	_no("Preset0").pressed.emit()
	assert_eq(_salvos.size(), 0)
	assert_eq(_painel.composicao().quantidade(), 0)
	assert_eq(_no("Preset0").text, "Pouco recurso\n(vazio)")


func test_sem_a_lista_de_vazios_o_painel_trata_os_presets_como_preenchidos() -> void:
	_montar()
	assert_eq(_no("Preset0").text, "Pequeno (140)")
	assert_false(_no("Preset0").disabled)


func test_a_altura_do_painel_e_a_mesma_com_presets_vazios_e_preenchidos() -> void:
	_montar()
	_presets_vazios()
	var vazios := await _altura_do_painel()
	var duas := Fabrica.lista([_fichas[0], _fichas[0]])
	_painel.definir_presets(PackedStringArray(["Pouco recurso", "Médio recurso", "Muito recurso"]),
			[duas, duas, duas], [false, false, false])
	assert_eq(await _altura_do_painel(), vazios, "três preenchidos")
	_presets_vazios()
	_tocar_carta(0, 2)
	_no("BotaoSalvarPreset").pressed.emit()
	assert_eq(await _altura_do_painel(), vazios, "modo salvar com vazios")


func test_fechar_avisa() -> void:
	_montar()
	_no("BotaoFecharCastelo").pressed.emit()
	assert_eq(_fechamentos, 1)


func test_cabe_na_largura_e_os_botoes_tem_120_de_altura() -> void:
	_montar(1080)
	await wait_process_frames(2)
	var rect := _painel.get_global_rect()
	assert_gte(rect.position.x, 0.0)
	assert_lte(rect.end.x, 1080.0)
	for nome in ["AbaTropas", "AbaEvolucoes", "BotaoBandeiraDoPainel", "BotaoFecharCastelo", "BotaoLimpar",
			"BotaoRepetir", "BotaoComprarTropa", "BotaoSalvarPreset", "Preset0", "Preset1"]:
		assert_gte(_no(nome).get_global_rect().size.y, 120.0, nome)
	for i in 3:
		assert_gte(_no("Carta%d" % i).get_global_rect().size.y, 120.0, "carta %d" % i)


func test_cartas_tem_texto_confortavel() -> void:
	_montar()
	for i in 3:
		assert_gte(_no("Carta%d" % i).find_child("Detalhe", true, false).get_theme_font_size("font_size"), 28)
		assert_gte(_no("Carta%d" % i).find_child("Nome", true, false).get_theme_font_size("font_size"), 32)
		assert_gte(_no("Carta%d" % i).custom_minimum_size.y, 120.0)


func _altura_do_painel() -> float:
	await wait_process_frames(2)
	return _painel.size.y


func test_a_altura_do_painel_nao_muda_com_saldo_montagem_ou_nomes_longos() -> void:
	_montar()
	await wait_process_frames(2)
	var normal := _painel.size.y
	_painel.atualizar(0, false, 0, "A tropa espera no portão")
	assert_eq(await _altura_do_painel(), normal, "saldo 0")
	_painel.atualizar(1000, true, 190, "A tropa vai para a bandeira, na rota B")
	_painel.definir_presets(PackedStringArray(["Pouco recurso", "Médio recurso", "Muito recurso"]),
			[Fabrica.lista([_fichas[0], _fichas[0]]), Fabrica.lista([_fichas[1], _fichas[1]]), Fabrica.lista([_fichas[2], _fichas[2]])])
	assert_eq(await _altura_do_painel(), normal, "nomes do catálogo")
	_tocar_carta(0, 3)
	assert_eq(await _altura_do_painel(), normal, "com montagem")
	_no("BotaoSalvarPreset").pressed.emit()
	assert_eq(await _altura_do_painel(), normal, "modo salvar")


func test_botao_bandeira_do_painel_avisa() -> void:
	_montar()
	var pedidos := []
	_painel.pedir_bandeira.connect(func() -> void: pedidos.append(1))
	_no("BotaoBandeiraDoPainel").pressed.emit()
	assert_eq(pedidos.size(), 1)
	assert_gte(_no("BotaoBandeiraDoPainel").custom_minimum_size.y, 120.0)


func test_fechar_o_painel_sai_do_modo_salvar() -> void:
	_montar()
	_tocar_carta(2, 2)
	_no("BotaoSalvarPreset").pressed.emit()
	assert_eq(_no("Preset0").text, "Salvar em Pequeno")
	_painel.visible = false
	_painel.visible = true
	assert_eq(_no("Preset0").text, "Pequeno (140)")


func test_trocar_de_preset_confirma_o_ultimo() -> void:
	_montar()
	_no("Preset0").pressed.emit()
	_no("Preset1").pressed.emit()
	assert_eq(_painel.composicao().quantidade(), 5)
	_no("BotaoComprarTropa").pressed.emit()
	assert_eq(_confirmados[0][1], 1)


func test_entrar_e_sair_do_modo_salvar_sem_salvar_mantem_o_preset_intacto() -> void:
	_montar()
	_no("Preset1").pressed.emit()
	_no("BotaoSalvarPreset").pressed.emit()
	_no("BotaoSalvarPreset").pressed.emit()
	_no("BotaoComprarTropa").pressed.emit()
	assert_eq(_confirmados[0][1], 1)


func test_saldo_que_cai_abaixo_da_montagem_desliga_confirmar_e_marca_as_cartas() -> void:
	_montar()
	_tocar_carta(0, 3)
	_painel.atualizar(100, false, 0, "x")
	assert_true(_no("BotaoComprarTropa").disabled)
	for i in 3:
		assert_true(_no("Carta%d" % i).disabled, "carta %d" % i)


func test_repetir_so_liga_quando_quem_conhece_a_lista_diz_que_pode() -> void:
	_montar()
	_painel.atualizar(10000, true, 190, "x", false)
	assert_true(_no("BotaoRepetir").disabled, "o painel não faz a conta: obedece ao booleano")
	_painel.atualizar(10000, true, 190, "x", true)
	assert_false(_no("BotaoRepetir").disabled)


func test_painel_refaz_o_destino_e_o_custo_do_preset_quando_mudam() -> void:
	_montar()
	_tocar_carta(0, 2)
	_painel.atualizar(1000, false, 0, "A tropa espera no portão")
	_painel.atualizar(1000, false, 0, "A tropa espera no portão")
	_painel.atualizar(1000, false, 0, "A tropa vai para a bandeira, na rota B")
	assert_eq(_no("BotaoComprarTropa").text, "Comprar tropa · 140 de Comida\nA tropa vai para a bandeira, na rota B")
	_painel.definir_presets(PackedStringArray(["Pequeno", "Grande"]),
			[Fabrica.lista([_fichas[2], _fichas[2]]), Fabrica.lista([_fichas[0], _fichas[0], _fichas[0], _fichas[1], _fichas[1]])])
	assert_eq(_no("Preset0").text, "Pequeno (220)")


func _tropa_cheia() -> void:
	_painel.atualizar(100000, false, 0, "A tropa espera no portão")
	_tocar_carta(0, Composicao.MAXIMO_DE_UNIDADES, 100000)


## Mais vermelho que verde e azul: o que o olho lê como "sem saldo".
func _e_vermelho(cor: Color) -> bool:
	return cor.r > cor.g + 0.15 and cor.r > cor.b + 0.15


func test_carta_de_tropa_cheia_com_saldo_sobrando_fica_desligada_e_sem_vermelho() -> void:
	_montar()
	_tropa_cheia()
	for i in 3:
		assert_true(_no("Carta%d" % i).disabled, "carta %d desligada" % i)
		assert_eq(_painel.motivo_da_carta(i), Composicao.CHEIA)
		assert_ne(_painel.cor_de_fundo_da_carta(i), PainelDoCastelo.COR_DA_CARTA_SEM_SALDO)
		assert_false(_e_vermelho(_painel.cor_de_fundo_da_carta(i)), "carta %d sem vermelho" % i)
		assert_lt(_no("Carta%d" % i).modulate.a, 1.0, "apagada")


func test_carta_sem_saldo_fica_desligada_e_vermelha() -> void:
	_montar()
	_painel.atualizar(100, false, 0, "A tropa espera no portão")
	_tocar_carta(1, 1, 100)
	# Saldo 100 e uma Arqueiro (50) montada: sobram 50, e a Infantaria (70) e a Cavalaria (110) não cabem.
	assert_eq(_painel.motivo_da_carta(0), Composicao.SEM_SALDO)
	assert_true(_no("Carta0").disabled)
	assert_eq(_painel.cor_de_fundo_da_carta(0), PainelDoCastelo.COR_DA_CARTA_SEM_SALDO)
	assert_eq(_no("Carta0").modulate, Color.WHITE)
	assert_eq(_painel.motivo_da_carta(1), &"", "mais uma Arqueiro cabe: 50 + 50 = 100")
	assert_false(_no("Carta1").disabled)
	assert_eq(_painel.cor_de_fundo_da_carta(2), PainelDoCastelo.COR_DA_CARTA_SEM_SALDO)


func test_a_carta_volta_ao_normal_quando_a_tropa_deixa_de_estar_cheia() -> void:
	_montar()
	_tropa_cheia()
	_no("BotaoLimpar").pressed.emit()
	for i in 3:
		assert_false(_no("Carta%d" % i).disabled)
		assert_eq(_painel.motivo_da_carta(i), &"")
		assert_eq(_no("Carta%d" % i).modulate, Color.WHITE)


func test_cada_carta_mostra_a_funcao_da_unidade() -> void:
	_montar()
	var funcoes := ["Linha de frente", "Dano à distância", "Reação rápida"]
	for i in 3:
		var detalhe: Label = _no("Carta%d" % i).find_child("Detalhe", true, false)
		assert_true(detalhe.text.begins_with(funcoes[i]), "carta %d: %s" % [i, detalhe.text])


## A carta e o painel têm a mesma altura em todo estado, e os atributos cabem numa linha só.
func test_a_funcao_nao_faz_a_carta_nem_o_painel_crescer() -> void:
	_montar()
	await wait_process_frames(2)
	var painel_vazio := _painel.get_global_rect().size.y
	var alturas: Array[float] = []
	for estado in ["vazio", "cheia", "sem_saldo"]:
		match estado:
			"cheia":
				_tropa_cheia()
			"sem_saldo":
				_no("BotaoLimpar").pressed.emit()
				_painel.atualizar(100, false, 0, "A tropa espera no portão")
				_tocar_carta(1, 1, 100)
		await wait_process_frames(2)
		assert_eq(_painel.get_global_rect().size.y, painel_vazio, "painel: " + estado)
		for i in 3:
			var carta: Control = _no("Carta%d" % i)
			assert_eq(carta.get_global_rect().size.y, float(PainelDoCastelo.ALTURA_DA_CARTA), "carta %d: %s" % [i, estado])
			var soma := 0.0
			for nome in ["Nome", "Detalhe", "Atributos"]:
				soma += (carta.find_child(nome, true, false) as Label).get_minimum_size().y
			assert_lte(soma, carta.get_global_rect().size.y, "o texto cabe na carta %d: %s" % [i, estado])
			var atributos: Label = carta.find_child("Atributos", true, false)
			assert_eq(atributos.get_line_count(), 1, "atributos numa linha só: carta %d" % i)
			assert_eq((carta.find_child("Detalhe", true, false) as Label).get_line_count(), 2, "função e custo")


# --- T13 (#166) e #203: o botão Comprar tropa ---

const NO_PORTAO := "A tropa espera no portão"
const NA_ROTA_B := "A tropa vai para a bandeira, na rota B"


func _linha(nome: String) -> Label:
	return _no("BotaoComprarTropa").find_child(nome, true, false)




func test_comprar_sem_montagem_pede_duas_unidades_e_fica_desligado() -> void:
	_montar()
	_painel.atualizar(1000, false, 0, NO_PORTAO)
	assert_eq(_no("BotaoComprarTropa").text, "Comprar tropa\nEscolha 2 unidades")
	assert_true(_no("BotaoComprarTropa").disabled)
	assert_eq(_linha("Acao").text, "Comprar tropa")
	assert_eq(_linha("Detalhe").text, "Escolha 2 unidades")


func test_comprar_com_uma_unidade_mostra_o_preco_e_pede_mais_uma() -> void:
	_montar()
	_tocar_carta(0)
	_painel.atualizar(1000, false, 0, NO_PORTAO)
	assert_true(_no("BotaoComprarTropa").disabled)
	assert_eq(_linha("Acao").text, "Comprar tropa · 70 de Comida")
	assert_eq(_linha("Detalhe").text, "Escolha mais 1 unidade")
	assert_eq(_no("BotaoComprarTropa").text, "Comprar tropa · 70 de Comida\nEscolha mais 1 unidade")


func test_comprar_com_duas_unidades_e_saldo_liga_e_mostra_preco_e_destino() -> void:
	_montar()
	_tocar_carta(0, 2)
	_painel.atualizar(1000, false, 0, NO_PORTAO)
	assert_false(_no("BotaoComprarTropa").disabled)
	assert_eq(_linha("Acao").text, "Comprar tropa · 140 de Comida")
	assert_eq(_linha("Detalhe").text, NO_PORTAO)


func test_comprar_sem_saldo_para_a_montagem_desliga_e_diz_falta_comida() -> void:
	_montar()
	_tocar_carta(0, 2)
	_painel.atualizar(139, false, 0, NO_PORTAO)
	assert_true(_no("BotaoComprarTropa").disabled)
	assert_eq(_linha("Acao").text, "Comprar tropa · 140 de Comida")
	assert_eq(_linha("Detalhe").text, "Falta Comida")
	_painel.atualizar(140, false, 0, NO_PORTAO)
	assert_false(_no("BotaoComprarTropa").disabled)
	assert_eq(_linha("Detalhe").text, NO_PORTAO)


func test_o_destino_novo_troca_a_segunda_linha_sem_mexer_no_preco() -> void:
	_montar()
	_tocar_carta(0, 2)
	_painel.atualizar(1000, false, 0, NA_ROTA_B)
	assert_eq(_no("BotaoComprarTropa").text, "Comprar tropa · 140 de Comida\n" + NA_ROTA_B)
	_painel.atualizar(1000, false, 0, NO_PORTAO)
	assert_eq(_no("BotaoComprarTropa").text, "Comprar tropa · 140 de Comida\n" + NO_PORTAO)


func test_montar_limpar_e_montar_de_novo_nunca_mostra_preco_velho() -> void:
	_montar()
	_tocar_carta(2, 2)
	assert_eq(_linha("Acao").text, "Comprar tropa · 220 de Comida")
	_no("BotaoLimpar").pressed.emit()
	assert_eq(_linha("Acao").text, "Comprar tropa")
	_tocar_carta(1, 2)
	assert_eq(_linha("Acao").text, "Comprar tropa · 100 de Comida")


func test_preset_carregado_mostra_o_preco_do_preset_no_comprar() -> void:
	_montar()
	_no("Preset1").pressed.emit()
	assert_eq(_linha("Acao").text, "Comprar tropa · 310 de Comida")
	assert_false(_no("BotaoComprarTropa").disabled)


func test_dez_quadros_iguais_nao_refazem_o_texto_do_comprar() -> void:
	_montar()
	_tocar_carta(0, 2)
	_painel.atualizar(1000, false, 0, NO_PORTAO)
	_linha("Acao").text = "marca"
	_linha("Detalhe").text = "marca"
	for _i in 10:
		_painel.atualizar(1000, false, 0, NO_PORTAO)
	assert_eq(_linha("Acao").text, "marca")
	assert_eq(_linha("Detalhe").text, "marca")
	_painel.atualizar(1000, false, 0, NA_ROTA_B)
	assert_eq(_linha("Detalhe").text, NA_ROTA_B, "mudou o destino: refaz")


func test_o_comprar_nao_muda_de_altura_nem_o_painel_entre_os_estados() -> void:
	_montar()
	await wait_process_frames(2)
	var painel := _painel.size.y
	var botao := _no("BotaoComprarTropa").size.y
	assert_gte(botao, 120.0)
	for estado in [0, 1, 2, 3]:
		match estado:
			1:
				_tocar_carta(0)
			2:
				_tocar_carta(0)
				_painel.atualizar(1000, false, 0, NA_ROTA_B)
			3:
				_painel.atualizar(50, false, 0, NA_ROTA_B)
		await wait_process_frames(2)
		assert_eq(_painel.size.y, painel, "painel no estado %d" % estado)
		assert_eq(_no("BotaoComprarTropa").size.y, botao, "botão no estado %d" % estado)


## Os piores textos: 10 cavalarias (1100) com o destino mais longo, e os motivos.
func test_os_textos_do_comprar_cabem_no_botao_com_letra_de_26_ou_mais() -> void:
	_montar()
	_painel.atualizar(100000, false, 0, NA_ROTA_B)
	_tocar_carta(2, Composicao.MAXIMO_DE_UNIDADES, 100000)
	await wait_process_frames(2)
	var botao := _no("BotaoComprarTropa")
	for estado in ["destino", "falta", "nenhuma", "mais_uma"]:
		match estado:
			"falta":
				_painel.atualizar(100, false, 0, NA_ROTA_B)
			"nenhuma":
				_no("BotaoLimpar").pressed.emit()
				_painel.atualizar(100000, false, 0, NA_ROTA_B)
			"mais_uma":
				_tocar_carta(2, 1, 100000)
		await wait_process_frames(2)
		var acao := _linha("Acao")
		var detalhe := _linha("Detalhe")
		assert_eq(acao.get_line_count(), 1, "ação em uma linha: " + estado)
		assert_eq(detalhe.get_line_count(), 1, "detalhe em uma linha: " + estado)
		assert_gte(acao.get_theme_font_size("font_size"), 26)
		assert_gte(detalhe.get_theme_font_size("font_size"), 26)
		assert_lt(detalhe.get_theme_font_size("font_size"), acao.get_theme_font_size("font_size") + 1)
		assert_lte((botao.get_child(0) as Control).get_global_rect().size.y, botao.get_global_rect().size.y, "o texto cabe na altura do botão: " + estado)
		for rotulo in [acao, detalhe]:
			assert_lte(rotulo.get_global_rect().end.x, botao.get_global_rect().end.x, "sem passar da borda: " + estado)
			assert_gte(rotulo.get_global_rect().position.x, botao.get_global_rect().position.x)


# --- O aviso da tropa que espera no portão (T13) ---

const AVISO := "Tropa no portão: feche e toque nela"


## A segunda linha do botão Comprar tropa, onde o aviso aparece.
func _aviso_a_vista() -> String:
	return _linha("Detalhe").text


func test_o_aviso_do_portao_vai_na_segunda_linha_do_comprar_e_some_na_proxima_acao() -> void:
	_montar()
	assert_eq(_aviso_a_vista(), "Escolha 2 unidades")
	_painel.mostrar_aviso(AVISO)
	assert_eq(_aviso_a_vista(), AVISO, "no lugar de Escolha 2 unidades")
	assert_eq(_no("BotaoComprarTropa").text, "Comprar tropa\n" + AVISO)
	assert_null(_painel.find_child("AvisoDoPainel", true, false), "não há mais o rótulo à parte")
	for i in Composicao.MAXIMO_DE_UNIDADES:
		assert_true(_lugar(i).is_visible_in_tree(), "os lugares não somem: lugar %d" % i)
		assert_eq(_lugar(i).text, str(i + 1))
	_painel.atualizar(1000, false, 0, NO_PORTAO)
	assert_eq(_aviso_a_vista(), AVISO, "um quadro parado não tira o aviso")
	_tocar_carta(0)
	assert_eq(_aviso_a_vista(), "Escolha mais 1 unidade")
	assert_false(_lugar_vazio(0))


func test_o_aviso_some_ao_limpar_ao_tocar_num_preset_e_ao_fechar_o_painel() -> void:
	_montar()
	for acao in ["limpar", "preset", "fechar"]:
		_painel.limpar_montagem()
		_painel.mostrar_aviso("aviso")
		assert_eq(_aviso_a_vista(), "aviso")
		match acao:
			"limpar":
				_painel.limpar_montagem()
			"preset":
				_no("Preset0").pressed.emit()
			"fechar":
				_painel.visible = false
				_painel.visible = true
		assert_ne(_aviso_a_vista(), "aviso", "ação: " + acao)


## A brecha que havia (`carregar` sem conferir as fichas) fechou: a montagem não recebe ficha do
## inimigo, e o botão segue pelo que ela tem.
func test_a_montagem_nao_aceita_ficha_do_inimigo_e_o_botao_segue_o_que_ela_tem() -> void:
	_montar()
	_tocar_carta(0, 2)
	assert_false(_painel.composicao().carregar(Fabrica.lista([_fichas[0], Fabrica.inimigo()])))
	_painel.atualizar(5000, false, 0, NO_PORTAO)
	assert_eq(_painel.composicao().unidades, Fabrica.lista([_fichas[0], _fichas[0]]))
	assert_false(_no("BotaoComprarTropa").disabled)
	assert_eq(_linha("Detalhe").text, NO_PORTAO)


# --- #203: abas Tropas e Evoluções ---

func _aba(nome: String) -> Button:
	return _no(nome) as Button


func test_ao_abrir_ha_as_abas_tropas_e_evolucoes_com_tropas_selecionada() -> void:
	_montar()
	assert_eq(_aba("AbaTropas").text, "Tropas")
	assert_eq(_aba("AbaEvolucoes").text, "Evoluções")
	assert_eq(_painel.aba(), PainelDoCastelo.Aba.TROPAS)
	assert_true(_painel.aba_em_destaque(PainelDoCastelo.Aba.TROPAS))
	assert_false(_painel.aba_em_destaque(PainelDoCastelo.Aba.EVOLUCOES))
	assert_true(_no("BotaoBandeiraDoPainel").is_visible_in_tree())
	assert_true(_no("BotaoFecharCastelo").is_visible_in_tree())


func test_a_aba_em_destaque_tem_outro_fundo() -> void:
	_montar()
	var tropas := _painel.cor_de_fundo_da_aba(PainelDoCastelo.Aba.TROPAS)
	var evolucoes := _painel.cor_de_fundo_da_aba(PainelDoCastelo.Aba.EVOLUCOES)
	assert_ne(tropas, evolucoes)
	_aba("AbaEvolucoes").pressed.emit()
	assert_eq(_painel.cor_de_fundo_da_aba(PainelDoCastelo.Aba.EVOLUCOES), tropas, "o destaque trocou de aba")
	assert_eq(_painel.cor_de_fundo_da_aba(PainelDoCastelo.Aba.TROPAS), evolucoes)


## Os textos que saíram: o título "Castelo" e a linha "Tropa N de 10 · X de Comida".
func test_nao_ha_titulo_castelo_nem_o_texto_da_montagem() -> void:
	_montar()
	_tocar_carta(0, 2)
	assert_null(_painel.find_child("TextoDaMontagem", true, false))
	for no in _painel.find_children("*", "Control", true, false):
		var texto := str(no.get("text")) if no.get("text") != null else ""
		assert_ne(texto, "Castelo", "título: %s" % no.name)
		assert_false(texto.begins_with("Tropa ") and texto.contains(" de 10"), "contagem: %s" % no.name)


func test_a_aba_evolucoes_avisa_que_vem_em_breve_e_nao_tem_o_que_comprar() -> void:
	_montar()
	_tocar_carta(0, 2)
	_aba("AbaEvolucoes").pressed.emit()
	assert_eq(_painel.aba(), PainelDoCastelo.Aba.EVOLUCOES)
	assert_true(_painel.aba_em_destaque(PainelDoCastelo.Aba.EVOLUCOES))
	assert_false(_painel.aba_em_destaque(PainelDoCastelo.Aba.TROPAS))
	var texto := _no("TextoDasEvolucoes") as Label
	assert_true(texto.is_visible_in_tree())
	assert_eq(texto.text, "Evoluções das tropas: em breve.")
	var tocaveis := ["BotaoComprarTropa", "BotaoLimpar", "BotaoRepetir", "BotaoSalvarPreset"]
	for i in 3:
		tocaveis.append("Carta%d" % i)
		tocaveis.append("Preset%d" % i)
	for i in Composicao.MAXIMO_DE_UNIDADES:
		tocaveis.append("Lugar%d" % i)
	for nome: String in tocaveis:
		assert_false(_no(nome).is_visible_in_tree(), nome)
	for nome in ["AbaTropas", "AbaEvolucoes", "BotaoBandeiraDoPainel", "BotaoFecharCastelo"]:
		assert_true(_no(nome).is_visible_in_tree(), nome)


func test_voltar_para_tropas_mantem_a_montagem_e_nada_e_comprado() -> void:
	_montar()
	_tocar_carta(0)
	_tocar_carta(2)
	_no("Lugar0").pressed.emit()
	_tocar_carta(1)
	var vagas := _painel.composicao().vagas()
	_aba("AbaEvolucoes").pressed.emit()
	_aba("AbaTropas").pressed.emit()
	assert_eq(_painel.aba(), PainelDoCastelo.Aba.TROPAS)
	assert_eq(_painel.composicao().vagas(), vagas)
	assert_true(_no("Lugar0").is_visible_in_tree())
	assert_eq(_confirmados.size(), 0)


func test_as_duas_abas_tem_a_mesma_altura() -> void:
	_montar()
	var tropas := await _altura_do_painel()
	_aba("AbaEvolucoes").pressed.emit()
	assert_eq(await _altura_do_painel(), tropas)
	_aba("AbaTropas").pressed.emit()
	assert_eq(await _altura_do_painel(), tropas)


func test_fechar_e_reabrir_volta_para_a_aba_tropas() -> void:
	_montar()
	_aba("AbaEvolucoes").pressed.emit()
	_painel.visible = false
	_painel.visible = true
	assert_eq(_painel.aba(), PainelDoCastelo.Aba.TROPAS)
	assert_true(_no("Carta0").is_visible_in_tree())


## Só o botão compra: Repetir, um preset, trocar de aba e fechar não pedem compra.
func test_so_o_botao_comprar_tropa_pede_a_compra() -> void:
	_montar()
	_painel.atualizar(1000, true, 190, NO_PORTAO, true)
	_no("BotaoRepetir").pressed.emit()
	_painel.carregar_a_ultima(_ultima())
	_no("Preset1").pressed.emit()
	_aba("AbaEvolucoes").pressed.emit()
	_aba("AbaTropas").pressed.emit()
	_no("BotaoFecharCastelo").pressed.emit()
	_painel.visible = false
	_painel.visible = true
	assert_eq(_confirmados.size(), 0)
	_no("BotaoComprarTropa").pressed.emit()
	assert_eq(_confirmados.size(), 1)


# --- #203: os 10 lugares ---

func _lugar(indice: int) -> Button:
	return _no("Lugar%d" % indice) as Button


func _lugar_vazio(indice: int) -> bool:
	return _painel.composicao().vagas()[indice] == null and _lugar(indice).text == str(indice + 1)


func test_dez_lugares_em_duas_linhas_de_cinco_com_120_de_toque_dentro_do_painel() -> void:
	_montar(1080)
	await wait_process_frames(2)
	var painel := _painel.get_global_rect()
	for i in Composicao.MAXIMO_DE_UNIDADES:
		var rect := _lugar(i).get_global_rect()
		assert_gte(rect.size.x, 120.0, "largura do lugar %d" % i)
		assert_gte(rect.size.y, 120.0, "altura do lugar %d" % i)
		assert_true(painel.encloses(rect), "lugar %d dentro do painel" % i)
		var linha := i / 5
		var coluna := i % 5
		assert_eq(rect.position.y, _lugar(linha * 5).get_global_rect().position.y, "lugar %d na linha %d" % [i, linha])
		if coluna > 0:
			assert_gt(rect.position.x, _lugar(i - 1).get_global_rect().end.x - 0.5, "lugar %d à direita do anterior" % i)
	assert_gt(_lugar(5).get_global_rect().position.y, _lugar(0).get_global_rect().end.y - 0.5,
			"a linha de cima (lugares 1 a 5) é a fileira da frente")
	assert_true(_lugar(4).get_global_rect().end.x <= painel.end.x)


func test_lugar_vazio_mostra_o_numero_e_nao_faz_nada_ao_toque() -> void:
	_montar()
	for i in Composicao.MAXIMO_DE_UNIDADES:
		assert_eq(_lugar(i).text, str(i + 1))
		assert_false(_lugar(i).find_child("Marca", true, false).visible, "sem × no lugar vazio %d" % i)
	_lugar(3).pressed.emit()
	assert_eq(_painel.composicao().quantidade(), 0)


func test_tocar_numa_carta_preenche_o_primeiro_lugar_vazio_com_o_nome_e_a_cor_do_tipo() -> void:
	_montar()
	_tocar_carta(0)
	_tocar_carta(2)
	_tocar_carta(1)
	var linhas := [FichaUnidade.Linha.INFANTARIA, FichaUnidade.Linha.CAVALARIA, FichaUnidade.Linha.ARQUEIRO]
	var nomes := ["Infantaria", "Cavalaria", "Arqueiro"]
	for i in 3:
		assert_eq(_lugar(i).text, nomes[i], "nome no lugar %d" % i)
		assert_eq(_painel.cor_de_fundo_do_lugar(i), DesenhoDeTropas.cor_de(linhas[i]), "cor no lugar %d" % i)
		var marca := _lugar(i).find_child("Marca", true, false) as Label
		assert_true(marca.visible, "× no lugar %d" % i)
		assert_eq(marca.text, "×")
		assert_false(_lugar(i).disabled)
	assert_true(_lugar_vazio(3))
	assert_ne(_painel.cor_de_fundo_do_lugar(3), DesenhoDeTropas.cor_de(FichaUnidade.Linha.INFANTARIA))


func test_tocar_num_lugar_ocupado_o_esvazia_e_a_proxima_unidade_entra_nele() -> void:
	_montar()
	_tocar_carta(0)
	_tocar_carta(1)
	_tocar_carta(2)
	_lugar(1).pressed.emit()
	assert_true(_lugar_vazio(1))
	assert_eq(_lugar(0).text, "Infantaria")
	assert_eq(_lugar(2).text, "Cavalaria")
	assert_eq(_painel.composicao().custo(), 180)
	assert_eq(_linha("Acao").text, "Comprar tropa · 180 de Comida")
	_tocar_carta(0)
	assert_eq(_lugar(1).text, "Infantaria", "a próxima entra no buraco")


func test_comprar_com_buraco_avisa_as_unidades_na_ordem_dos_lugares() -> void:
	_montar()
	_tocar_carta(0)
	_tocar_carta(1)
	_tocar_carta(2)
	_lugar(1).pressed.emit()
	_no("BotaoComprarTropa").pressed.emit()
	assert_eq(_confirmados[0][0], Fabrica.lista([_fichas[0], _fichas[2]]))
	assert_eq(_confirmados[0].slice(1), [-1, false])


func test_tirar_uma_unidade_desfaz_o_preset_e_a_repeticao() -> void:
	_montar()
	_no("Preset1").pressed.emit()
	_lugar(4).pressed.emit()
	_no("BotaoComprarTropa").pressed.emit()
	assert_eq(_confirmados[0].slice(1), [-1, false], "preset")
	_confirmados.clear()
	_painel.carregar_a_ultima(_ultima())
	_lugar(0).pressed.emit()
	_no("BotaoComprarTropa").pressed.emit()
	assert_eq(_confirmados[0].slice(1), [-1, false], "Repetir")
	assert_eq(_confirmados[0][0], Fabrica.lista([_fichas[1], _fichas[1]]))


func test_tirar_tira_o_aviso() -> void:
	_montar()
	_tocar_carta(0, 2)
	_painel.limpar_montagem()
	_painel.mostrar_aviso("aviso")
	_tocar_carta(0, 2)
	_painel.mostrar_aviso("aviso")
	_lugar(0).pressed.emit()
	assert_ne(_aviso_a_vista(), "aviso")


func test_presets_e_salvar_preset_funcionam_com_os_lugares() -> void:
	_montar()
	_no("Preset1").pressed.emit()
	var nomes := ["Infantaria", "Infantaria", "Infantaria", "Arqueiro", "Arqueiro"]
	for i in 5:
		assert_eq(_lugar(i).text, nomes[i], "preset no lugar %d" % i)
	assert_true(_lugar_vazio(5))
	_lugar(1).pressed.emit()
	_no("BotaoSalvarPreset").pressed.emit()
	_no("Preset0").pressed.emit()
	assert_eq(_salvos[0][1], Fabrica.lista([_fichas[0], _fichas[0], _fichas[1], _fichas[1]]), "salva sem o buraco")


func test_lugares_nao_mudam_a_altura_do_painel() -> void:
	_montar()
	var vazio := await _altura_do_painel()
	_tocar_carta(2, Composicao.MAXIMO_DE_UNIDADES, 100000)
	assert_eq(await _altura_do_painel(), vazio, "cheio")
	_lugar(4).pressed.emit()
	assert_eq(await _altura_do_painel(), vazio, "com buraco")


## O nome do tipo cabe no lugar, numa linha, sem passar da borda.
func test_o_nome_cabe_no_lugar() -> void:
	_montar()
	_tocar_carta(0)
	_tocar_carta(1)
	_tocar_carta(2)
	await wait_process_frames(2)
	for i in 3:
		var lugar := _lugar(i)
		var estilo := lugar.get_theme_stylebox("normal")
		var largura := lugar.size.x - estilo.get_minimum_size().x
		var fonte := lugar.get_theme_font("font")
		var tamanho := lugar.get_theme_font_size("font_size")
		assert_gte(tamanho, 26)
		assert_lte(fonte.get_string_size(lugar.text, HORIZONTAL_ALIGNMENT_CENTER, -1, tamanho).x, largura, lugar.text)


# --- Onda de consertos (#203) ---

## O fundo que o botão mostra agora (o estilo desligado, se está desligado).
func _fundo_do_botao(nome: String) -> Color:
	var botao := _no(nome) as Button
	return (botao.get_theme_stylebox("disabled" if botao.disabled else "normal") as StyleBoxFlat).bg_color


func test_comprar_ligado_fica_em_destaque_e_desligado_nao() -> void:
	_montar()
	assert_true(_no("BotaoComprarTropa").disabled)
	assert_ne(_fundo_do_botao("BotaoComprarTropa"), PainelDoCastelo.COR_DA_ABA_EM_DESTAQUE, "desligado")
	_tocar_carta(0, 2)
	assert_false(_no("BotaoComprarTropa").disabled)
	assert_eq(_fundo_do_botao("BotaoComprarTropa"), PainelDoCastelo.COR_DA_ABA_EM_DESTAQUE, "ligado")
	assert_eq(_linha("Acao").get_theme_color("font_color"), PainelDoCastelo.COR_DO_TEXTO_DA_ABA_EM_DESTAQUE, "letra escura")
	for nome in ["BotaoLimpar", "BotaoSalvarPreset"]:
		assert_false(_no(nome).disabled, nome)
		assert_ne(_fundo_do_botao(nome), PainelDoCastelo.COR_DA_ABA_EM_DESTAQUE, nome)
	_painel.atualizar(100, false, 0, NO_PORTAO)
	assert_true(_no("BotaoComprarTropa").disabled)
	assert_ne(_fundo_do_botao("BotaoComprarTropa"), PainelDoCastelo.COR_DA_ABA_EM_DESTAQUE, "desligado de novo")
	assert_ne(_linha("Acao").get_theme_color("font_color"), PainelDoCastelo.COR_DO_TEXTO_DA_ABA_EM_DESTAQUE)


func test_o_x_do_lugar_ocupado_tem_32_e_fica_no_canto() -> void:
	_montar()
	_tocar_carta(0)
	await wait_process_frames(2)
	var marca := _lugar(0).find_child("Marca", true, false) as Label
	assert_gte(marca.get_theme_font_size("font_size"), 32)
	var lugar := _lugar(0).get_global_rect()
	var canto := marca.get_global_rect()
	assert_true(lugar.encloses(canto), "dentro do lugar")
	assert_gt(canto.get_center().x, lugar.get_center().x, "à direita")
	assert_lt(canto.get_center().y, lugar.get_center().y, "em cima")


## Sem Comida para chegar ao mínimo, pedir mais unidades seria pedir o impossível: o motivo é a Comida.
func test_sem_comida_para_nenhuma_carta_o_motivo_e_falta_comida() -> void:
	_montar()
	_painel.atualizar(40, false, 0, NO_PORTAO)
	assert_eq(_linha("Detalhe").text, "Falta Comida", "nenhuma montada, nenhuma carta cabe")
	_painel.atualizar(120, false, 0, NO_PORTAO)
	_tocar_carta(0, 1, 120)
	assert_eq(_linha("Detalhe").text, "Escolha mais 1 unidade", "70 montados, o arqueiro (50) cabe")
	_painel.atualizar(100, false, 0, NO_PORTAO)
	assert_eq(_linha("Detalhe").text, "Falta Comida", "uma montada, nenhuma carta cabe")
	_painel.limpar_montagem()
	_painel.atualizar(60, false, 0, NO_PORTAO)
	assert_eq(_linha("Detalhe").text, "Falta Comida", "cabe um arqueiro, mas não dois")
	_painel.atualizar(100, false, 0, NO_PORTAO)
	assert_eq(_linha("Detalhe").text, "Escolha 2 unidades", "dois arqueiros cabem")


func test_trocar_de_aba_sai_do_modo_salvar() -> void:
	_montar()
	_tocar_carta(2, 2)
	_no("BotaoSalvarPreset").pressed.emit()
	assert_eq(_no("Preset0").text, "Salvar em Pequeno")
	_aba("AbaEvolucoes").pressed.emit()
	_aba("AbaTropas").pressed.emit()
	assert_eq(_no("Preset0").text, "Pequeno (140)")
	_no("Preset0").pressed.emit()
	assert_eq(_salvos.size(), 0, "o preset carrega, não salva")
