extends "res://testes/apoio/base_de_tela.gd"

const Fabrica := preload("res://testes/apoio/fabrica.gd")
const MapaDaPraia := preload("res://testes/apoio/mapa_da_praia.gd")
const CENA := preload("res://telas/partida/tela_partida.tscn")
const Ajuda := preload("res://testes/apoio/ajuda.gd")

var _vp: SubViewport


## Três ondas: A = 3 na rota 0; B = 2 na rota 1; C = 1 na rota 0 e 1 na rota 2.
func _fase_de_tres_ondas(espera := 10.0) -> FichaFase:
	var inimigo := Fabrica.inimigo()
	var a: Array[FichaGrupoDeOnda] = [Fabrica.grupo(inimigo, 3, 0)]
	var b: Array[FichaGrupoDeOnda] = [Fabrica.grupo(inimigo, 2, 1)]
	var c: Array[FichaGrupoDeOnda] = [Fabrica.grupo(inimigo, 1, 0), Fabrica.grupo(inimigo, 1, 2)]
	var ondas: Array[FichaOnda] = [Fabrica.onda(a), Fabrica.onda(b), Fabrica.onda(c)]
	return Fabrica.fase_com_ondas(ondas, espera)


func _montar(altura := 1920, fase: FichaFase = null) -> TelaPartida:
	_vp = SubViewport.new()
	_vp.size = Vector2i(1080, altura)
	add_child_autofree(_vp)
	var tela: TelaPartida = CENA.instantiate()
	tela.configurar_fase(fase if fase != null else _fase_de_tres_ondas())
	_vp.add_child(tela)
	tela.set_process(false)
	await wait_process_frames(1)
	return tela


func _sinalizador(tela: TelaPartida, rota: int) -> Button:
	return tela.get_node("%Sinalizadores").get_node_or_null("Sinalizador%d" % rota)


func _nomes(tela: TelaPartida) -> Array[String]:
	var nomes: Array[String] = []
	for filho in tela.get_node("%Sinalizadores").get_children():
		nomes.append(str(filho.name))
	nomes.sort()
	return nomes


func _passar(tela: TelaPartida, quadros: int, delta := 0.05) -> void:
	for _i in quadros:
		tela._process(delta)


func test_ao_entrar_ha_o_sinalizador_da_rota_da_primeira_onda() -> void:
	var tela := await _montar()
	assert_eq(_nomes(tela), ["Sinalizador0"])
	var botao := _sinalizador(tela, 0)
	assert_string_contains(botao.text, "A")
	assert_string_contains(botao.text, "Iniciar")
	var rect := botao.get_global_rect()
	assert_gte(rect.size.x, 120.0)
	assert_gte(rect.size.y, 120.0)
	assert_true(Rect2(0, 0, 1080, 1920).encloses(rect), "dentro da tela (%s)" % rect)
	assert_false(tela.get_node("%PainelDaOnda").visible)


func test_as_rotas_da_proxima_onda_ficam_mais_claras() -> void:
	var tela := await _montar()
	assert_eq(tela.vista.cor_da_rota(0), VistaDoMapa.COR_DA_ROTA_DESTACADA)
	assert_eq(tela.vista.cor_da_rota(1), VistaDoMapa.COR_DA_ROTA)
	assert_eq(tela.vista.cor_da_rota(2), VistaDoMapa.COR_DA_ROTA)


func test_o_sinalizador_fica_sobre_o_inicio_da_rota_ou_puxado_para_dentro_do_mapa() -> void:
	var tela := await _montar()
	var botao := _sinalizador(tela, 0)
	var area := tela._area_do_mapa()
	assert_true(area.grow(1.0).encloses(botao.get_global_rect()), "dentro da área do mapa")
	var inicio := tela.vista.na_tela(tela.partida.fase.rotas[0][0])
	var centro := botao.get_global_rect().get_center()
	var dentro := area.grow(-65.0)
	assert_almost_eq(centro.x, clampf(inicio.x, dentro.position.x, dentro.end.x), 1.0)
	assert_almost_eq(centro.y, clampf(inicio.y, dentro.position.y, dentro.end.y), 1.0)


func test_um_toque_abre_o_painel_sem_comecar_a_onda() -> void:
	var tela := await _montar()
	tela.tocar_sinalizador(0, 1000)
	assert_true(tela.get_node("%PainelDaOnda").visible)
	assert_eq(tela.get_node("%TituloDaOnda").text, "Onda 1 de 3")
	assert_eq(tela.get_node("%TextoDaOnda").text, "Rota A: 3 Inimigo de testes")
	assert_eq(tela.get_node("%BotaoDaOnda").text, "Começar")
	assert_false(tela.partida.ondas.ja_comecou())


func test_o_botao_do_painel_comeca_a_primeira_onda() -> void:
	var tela := await _montar()
	tela.tocar_sinalizador(0, 1000)
	tela.get_node("%BotaoDaOnda").pressed.emit()
	assert_eq(tela.partida.ondas.iniciadas, 1)
	assert_false(tela.get_node("%PainelDaOnda").visible)
	tela._process(0.05)
	assert_eq(_nomes(tela), ["Sinalizador1"])
	var botao := _sinalizador(tela, 1)
	assert_string_contains(botao.text, "B")
	assert_string_contains(botao.text, "10")
	assert_eq(tela.vista.cor_da_rota(0), VistaDoMapa.COR_DA_ROTA)
	assert_eq(tela.vista.cor_da_rota(1), VistaDoMapa.COR_DA_ROTA_DESTACADA)


func test_toque_duplo_antes_da_primeira_onda_comeca_a_onda() -> void:
	var tela := await _montar()
	tela.tocar_sinalizador(0, 1000)
	tela.tocar_sinalizador(0, 1200)
	assert_eq(tela.partida.ondas.iniciadas, 1)
	assert_false(tela.get_node("%PainelDaOnda").visible)
	assert_eq(tela.partida.comandos.size(), 1)
	assert_eq(tela.partida.comandos[0].nome, &"chamar_primeira_onda")


func test_toque_duplo_com_a_onda_em_curso_antecipa_uma_vez_so() -> void:
	var tela := await _montar()
	tela.partida.chamar_primeira_onda()
	_passar(tela, 1)
	tela.tocar_sinalizador(1, 5000)
	tela.tocar_sinalizador(1, 5200)
	assert_eq(tela.partida.ondas.iniciadas, 2)
	assert_false(tela.get_node("%PainelDaOnda").visible)
	var antecipacoes := tela.partida.comandos.filter(func(c: Comando) -> bool: return c.nome == &"antecipar_onda")
	assert_eq(antecipacoes.size(), 1)
	assert_eq(antecipacoes[0].dados["origem"], &"toque_duplo")
	assert_eq(tela.partida.comandos.back().nome, &"antecipar_onda")


func test_dois_toques_lentos_so_abrem_o_painel() -> void:
	var tela := await _montar()
	tela.partida.chamar_primeira_onda()
	_passar(tela, 1)
	tela.tocar_sinalizador(1, 5000)
	tela.tocar_sinalizador(1, 5600)
	assert_eq(tela.partida.ondas.iniciadas, 1)
	assert_true(tela.get_node("%PainelDaOnda").visible)
	assert_eq(tela.partida.comandos.size(), 1)


func test_antecipar_pelo_botao_paga_o_que_o_botao_mostra() -> void:
	var tela := await _montar()
	tela.partida.chamar_primeira_onda()
	_passar(tela, 40)
	tela.tocar_sinalizador(1, 5000)
	var premio := tela.partida.premio_de_antecipar_agora()
	assert_gt(premio.comida + premio.ouro, 0)
	assert_eq(tela.get_node("%BotaoDaOnda").text,
			"Antecipar (+%d Comida, +%d Ouro)" % [premio.comida, premio.ouro])
	var comida := tela.partida.economia.comida
	var ouro := tela.partida.economia.ouro
	tela.get_node("%BotaoDaOnda").pressed.emit()
	assert_eq(tela.partida.economia.comida, comida + premio.comida)
	assert_eq(tela.partida.economia.ouro, ouro + premio.ouro)
	assert_eq(tela.partida.comandos.back().dados["origem"], &"botao")
	assert_false(tela.get_node("%PainelDaOnda").visible)


func test_o_botao_de_antecipar_se_atualiza_a_cada_quadro_com_o_painel_aberto() -> void:
	var tela := await _montar()
	tela.partida.chamar_primeira_onda()
	_passar(tela, 1)
	tela.tocar_sinalizador(1, 5000)
	var antes: String = tela.get_node("%BotaoDaOnda").text
	_passar(tela, 100)
	var premio := tela.partida.premio_de_antecipar_agora()
	var esperado := "Antecipar (+%d Comida, +%d Ouro)" % [premio.comida, premio.ouro]
	assert_ne(tela.get_node("%BotaoDaOnda").text, antes)
	assert_eq(tela.get_node("%BotaoDaOnda").text, esperado)


func test_a_onda_que_comeca_sozinha_troca_o_painel_aberto() -> void:
	var tela := await _montar()
	tela.partida.chamar_primeira_onda()
	_passar(tela, 1)
	tela.tocar_sinalizador(1, 5000)
	assert_eq(tela.get_node("%TituloDaOnda").text, "Onda 2 de 3")
	_passar(tela, 200)
	assert_eq(tela.partida.ondas.iniciadas, 2)
	assert_true(tela.get_node("%PainelDaOnda").visible)
	assert_eq(tela.get_node("%TituloDaOnda").text, "Onda 3 de 3")
	assert_eq(tela.get_node("%TextoDaOnda").text, "Rota A: 1 Inimigo de teste\nRota C: 1 Inimigo de teste")
	assert_eq(_nomes(tela), ["Sinalizador0", "Sinalizador2"])


func test_depois_da_ultima_onda_nao_sobra_sinalizador_nem_painel() -> void:
	var tela := await _montar()
	tela.partida.chamar_primeira_onda()
	_passar(tela, 1)
	tela.tocar_sinalizador(1, 5000)
	tela.get_node("%BotaoDaOnda").pressed.emit()
	_passar(tela, 1)
	assert_eq(tela.partida.ondas.iniciadas, 2)
	tela.tocar_sinalizador(0, 9000)
	assert_eq(tela.get_node("%TituloDaOnda").text, "Onda 3 de 3")
	tela.get_node("%BotaoDaOnda").pressed.emit()
	_passar(tela, 1)
	assert_eq(tela.partida.ondas.iniciadas, 3)
	assert_eq(_nomes(tela), [] as Array[String])
	assert_false(tela.get_node("%PainelDaOnda").visible)
	assert_eq(tela.get_node("%Onda").text, "Onda 3 de 3")


func test_fechar_esconde_o_painel_sem_mandar_comando() -> void:
	var tela := await _montar()
	tela.tocar_sinalizador(0, 1000)
	tela.get_node("%BotaoFecharOnda").pressed.emit()
	assert_false(tela.get_node("%PainelDaOnda").visible)
	assert_eq(tela.partida.comandos.size(), 0)


func test_em_pausa_o_botao_e_recusado_e_o_painel_fecha() -> void:
	var tela := await _montar()
	tela.tocar_sinalizador(0, 1000)
	tela.partida.relogio.pausar_tatica()
	tela.get_node("%BotaoDaOnda").pressed.emit()
	assert_false(tela.partida.ondas.ja_comecou())
	assert_false(tela.get_node("%PainelDaOnda").visible)


func test_a_contagem_do_sinalizador_acompanha_o_relogio() -> void:
	var tela := await _montar()
	tela.partida.chamar_primeira_onda()
	_passar(tela, 30)
	assert_string_contains(_sinalizador(tela, 1).text, "9")


func test_o_painel_cabe_na_tela_acima_da_margem_de_baixo_em_todos_os_formatos() -> void:
	for altura in [1920, 2340, 2520, 1440]:
		var tela := await _montar(altura)
		tela.tocar_sinalizador(0, 1000)
		await wait_process_frames(2)
		var painel: Rect2 = tela.get_node("%PainelDaOnda").get_global_rect()
		assert_true(Rect2(0, 0, 1080, altura - 96).grow(1.0).encloses(painel), "painel em %d (%s)" % [altura, painel])
		for nome in ["%BotaoDaOnda", "%BotaoFecharOnda"]:
			assert_gte(tela.get_node(nome).get_global_rect().size.y, 120.0)
		for sinalizador in tela.get_node("%Sinalizadores").get_children():
			var rect: Rect2 = sinalizador.get_global_rect()
			assert_true(Rect2(0, 0, 1080, altura).encloses(rect), "sinalizador em %d (%s)" % [altura, rect])
			assert_gte(rect.size.x, 120.0)
			assert_gte(rect.size.y, 120.0)


func _fase_com_rotas_por_onda(rotas_por_onda: Array) -> FichaFase:
	var ondas: Array[FichaOnda] = []
	for rotas in rotas_por_onda:
		var grupos: Array[FichaGrupoDeOnda] = []
		for rota in rotas:
			grupos.append(Fabrica.grupo(Fabrica.inimigo(), 1, rota))
		ondas.append(Fabrica.onda(grupos))
	return Fabrica.fase_com_ondas(ondas, 10.0)


func _antecipacoes(tela: TelaPartida) -> int:
	return tela.partida.comandos.filter(func(c: Comando) -> bool: return c.nome == &"antecipar_onda").size()


func test_o_toque_duplo_nao_atravessa_a_troca_de_onda() -> void:
	var tela := await _montar(1920, _fase_com_rotas_por_onda([[0], [1], [1]]))
	tela.partida.chamar_primeira_onda()
	_passar(tela, 1)
	tela.tocar_sinalizador(1, 5000)
	_passar(tela, 200)
	assert_eq(tela.partida.ondas.iniciadas, 2)
	tela.tocar_sinalizador(1, 5200)
	assert_eq(tela.partida.ondas.iniciadas, 2)
	assert_eq(_antecipacoes(tela), 0)
	assert_true(tela.get_node("%PainelDaOnda").visible)
	assert_eq(tela.get_node("%TituloDaOnda").text, "Onda 3 de 3")


func test_quatro_toques_rapidos_antecipam_uma_onda_so() -> void:
	var tela := await _montar(1920, _fase_com_rotas_por_onda([[0], [1], [1], [1]]))
	tela.partida.chamar_primeira_onda()
	_passar(tela, 1)
	for agora in [5000, 5150, 5300, 5450]:
		tela.tocar_sinalizador(1, agora)
	assert_eq(_antecipacoes(tela), 1)
	assert_eq(tela.partida.ondas.iniciadas, 2)
	assert_true(tela.get_node("%PainelDaOnda").visible)


func test_passada_a_trava_um_novo_toque_duplo_antecipa_de_novo() -> void:
	var tela := await _montar(1920, _fase_com_rotas_por_onda([[0], [1], [1], [1]]))
	tela.partida.chamar_primeira_onda()
	_passar(tela, 1)
	tela.tocar_sinalizador(1, 5000)
	tela.tocar_sinalizador(1, 5150)
	tela.tocar_sinalizador(1, 6300)
	tela.tocar_sinalizador(1, 6450)
	assert_eq(_antecipacoes(tela), 2)


func test_o_resumo_da_onda_so_e_recalculado_quando_a_proxima_muda() -> void:
	var tela := await _montar()
	tela.partida.chamar_primeira_onda()
	_passar(tela, 1)
	tela.tocar_sinalizador(1, 5000)
	var antes := tela.recomposicoes_do_resumo
	_passar(tela, 50)
	assert_eq(tela.recomposicoes_do_resumo, antes, "mesma próxima onda, mesmo resumo")
	_passar(tela, 160)
	assert_eq(tela.partida.ondas.iniciadas, 2)
	assert_eq(tela.recomposicoes_do_resumo, antes + 1, "a próxima mudou: recalcula uma vez")


func test_partida_encerrada_apaga_sinalizadores_e_fecha_o_painel() -> void:
	var tela := await _montar()
	tela.tocar_sinalizador(0, 1000)
	assert_true(tela.get_node("%PainelDaOnda").visible)
	tela.partida.desistir()
	tela._process(0.0)
	assert_eq(tela.partida.estado, Partida.Estado.DERROTA)
	assert_eq(_nomes(tela), [] as Array[String])
	assert_false(tela.get_node("%PainelDaOnda").visible)
	assert_eq(tela.vista.cor_da_rota(0), VistaDoMapa.COR_DA_ROTA)


func test_os_sinalizadores_acompanham_o_inicio_da_rota_quando_a_tela_muda_de_tamanho() -> void:
	var tela := await _montar(1920, _fase_com_rotas_por_onda([[0, 1, 2]]))
	await wait_process_frames(2)
	var antes := _sinalizador(tela, 1).get_global_rect().position
	_vp.size = Vector2i(1080, 2520)
	_vp.size_changed.emit()
	await wait_process_frames(2)
	assert_ne(_sinalizador(tela, 1).get_global_rect().position, antes)
	var area := tela._area_do_mapa()
	for rota in 3:
		var botao := _sinalizador(tela, rota)
		var inicio := tela.vista.na_tela(tela.partida.fase.rotas[rota][0])
		var dentro := area.grow(-65.0)
		var centro := botao.get_global_rect().get_center()
		assert_almost_eq(centro.x, clampf(inicio.x, dentro.position.x, dentro.end.x), 1.0, "x da rota %d" % rota)
		assert_almost_eq(centro.y, clampf(inicio.y, dentro.position.y, dentro.end.y), 1.0, "y da rota %d" % rota)


func test_o_painel_aberto_nao_cobre_nenhum_sinalizador() -> void:
	# No mapa do jogo, com as rotas começando no mar (#199: o mapa fica preso embaixo).
	for altura in [1920, 2340, 2520, 1440]:
		var tela := await _montar(altura, MapaDaPraia.aplicar(_fase_com_rotas_por_onda([[0, 1, 2]])))
		tela.tocar_sinalizador(0, 1000)
		await wait_process_frames(2)
		var painel: Rect2 = tela.get_node("%PainelDaOnda").get_global_rect()
		for rota in 3:
			var rect := _sinalizador(tela, rota).get_global_rect()
			assert_false(painel.intersects(rect), "painel %s cruza o sinalizador %d %s em %d" % [painel, rota, rect, altura])


# --- O sinalizador só na janela de 15 s da decisão #67 (espera de 75 s = 1500 passos) ---


## Chama a primeira onda e leva a partida ao `passo`, deixando o último passo para a tela.
func _montar_na_janela_em(passo: int) -> TelaPartida:
	var tela := await _montar(1920, _fase_de_tres_ondas(75.0))
	tela.partida.chamar_primeira_onda()
	Ajuda.rodar(tela.partida, passo - 1)
	_passar(tela, 1)
	assert_eq(tela.partida.relogio.passo, passo)
	return tela


func test_fora_da_janela_nao_ha_sinalizador_nem_rota_destacada_mas_a_contagem_fica() -> void:
	var tela := await _montar_na_janela_em(1)
	assert_eq(_nomes(tela), [] as Array[String])
	for rota in 3:
		assert_eq(tela.vista.cor_da_rota(rota), VistaDoMapa.COR_DA_ROTA, "rota %d sem destaque" % rota)
	assert_string_contains(tela.get_node("%Onda").text, "próxima em 75 s")
	Ajuda.rodar(tela.partida, 1197)
	_passar(tela, 1)
	assert_eq(tela.partida.relogio.passo, 1199)
	assert_eq(_nomes(tela), [] as Array[String], "falta mais de 15 s por um passo")


func test_ao_entrar_na_janela_aparecem_os_sinalizadores_da_proxima_onda_com_15() -> void:
	var tela := await _montar_na_janela_em(1200)
	assert_eq(_nomes(tela), ["Sinalizador1"])
	assert_string_contains(_sinalizador(tela, 1).text, "15")
	assert_eq(tela.vista.cor_da_rota(1), VistaDoMapa.COR_DA_ROTA_DESTACADA)
	assert_eq(tela.vista.cor_da_rota(0), VistaDoMapa.COR_DA_ROTA)
	assert_string_contains(tela.get_node("%Onda").text, "próxima em 15 s")


func test_na_janela_o_botao_antecipa_e_paga_o_que_mostra_e_os_sinalizadores_somem() -> void:
	var tela := await _montar_na_janela_em(1200)
	tela.tocar_sinalizador(1, 5000)
	var premio := tela.partida.premio_de_antecipar_agora()
	assert_gt(premio.comida + premio.ouro, 0)
	assert_eq(tela.get_node("%BotaoDaOnda").text,
			"Antecipar (+%d Comida, +%d Ouro)" % [premio.comida, premio.ouro])
	var comida := tela.partida.economia.comida
	var ouro := tela.partida.economia.ouro
	tela.get_node("%BotaoDaOnda").pressed.emit()
	assert_eq(tela.partida.economia.comida, comida + premio.comida)
	assert_eq(tela.partida.economia.ouro, ouro + premio.ouro)
	assert_eq(tela.partida.ondas.iniciadas, 2)
	_passar(tela, 1)
	assert_eq(_nomes(tela), [] as Array[String])
	assert_eq(tela.vista.cor_da_rota(1), VistaDoMapa.COR_DA_ROTA)
	assert_false(tela.get_node("%PainelDaOnda").visible)


func test_toque_duplo_na_janela_antecipa() -> void:
	var tela := await _montar_na_janela_em(1200)
	tela.tocar_sinalizador(1, 5000)
	tela.tocar_sinalizador(1, 5200)
	assert_eq(tela.partida.ondas.iniciadas, 2)
	assert_eq(_antecipacoes(tela), 1)


func test_fora_da_janela_um_toque_onde_estaria_o_sinalizador_nao_antecipa_nem_abre_painel() -> void:
	var tela := await _montar_na_janela_em(600)
	tela.tocar_sinalizador(1, 5000)
	tela.tocar_sinalizador(1, 5200)
	assert_eq(tela.partida.ondas.iniciadas, 1)
	assert_eq(_antecipacoes(tela), 0)
	assert_false(tela.get_node("%PainelDaOnda").visible)


func test_a_onda_que_comeca_sozinha_com_o_painel_aberto_fecha_o_painel_e_apaga_os_sinalizadores() -> void:
	var tela := await _montar_na_janela_em(1200)
	tela.tocar_sinalizador(1, 5000)
	assert_true(tela.get_node("%PainelDaOnda").visible)
	# O passo 1500 é processado ao passar de 1500 para 1501: aí a espera vence.
	Ajuda.rodar(tela.partida, 300)
	_passar(tela, 1)
	assert_eq(tela.partida.relogio.passo, 1501)
	assert_eq(tela.partida.ondas.iniciadas, 2)
	assert_false(tela.get_node("%PainelDaOnda").visible)
	assert_eq(_nomes(tela), [] as Array[String])


func test_com_a_ultima_onda_em_campo_nao_ha_sinalizador() -> void:
	var tela := await _montar_na_janela_em(1200)
	tela.partida.antecipar_onda()
	Ajuda.rodar(tela.partida, 1199)
	_passar(tela, 1)
	assert_eq(_nomes(tela), ["Sinalizador0", "Sinalizador2"], "a janela da onda 3 abriu")
	tela.partida.antecipar_onda()
	_passar(tela, 1)
	assert_eq(tela.partida.ondas.iniciadas, 3)
	assert_eq(_nomes(tela), [] as Array[String])


func test_toque_depois_de_a_onda_comecar_sozinha_nao_antecipa_nem_abre_painel() -> void:
	var tela := await _montar_na_janela_em(1200)
	tela.tocar_sinalizador(1, 5000)
	assert_true(tela.get_node("%PainelDaOnda").visible)
	Ajuda.rodar(tela.partida, 300)
	_passar(tela, 1)
	assert_eq(tela.partida.ondas.iniciadas, 2)
	assert_false(tela.get_node("%PainelDaOnda").visible)
	tela.tocar_sinalizador(1, 5100)
	assert_false(tela.get_node("%PainelDaOnda").visible, "um toque sem sinalizador não abre o painel")
	tela.tocar_sinalizador(1, 5200)
	assert_eq(tela.partida.ondas.iniciadas, 2)
	assert_eq(_antecipacoes(tela), 0)
	assert_eq(tela.partida.registro.antecipacoes, 0)
	assert_false(tela.get_node("%PainelDaOnda").visible)
