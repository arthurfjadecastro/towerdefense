extends GutTest

const Fabrica := preload("res://testes/apoio/fabrica.gd")
const CENA := preload("res://telas/partida/tela_partida.tscn")

var _vp: SubViewport


## Três ondas: A = 3 na rota 0; B = 2 na rota 1; C = 1 na rota 0 e 1 na rota 2.
func _fase_de_tres_ondas() -> FichaFase:
	var inimigo := Fabrica.inimigo()
	var a: Array[FichaGrupoDeOnda] = [Fabrica.grupo(inimigo, 3, 0)]
	var b: Array[FichaGrupoDeOnda] = [Fabrica.grupo(inimigo, 2, 1)]
	var c: Array[FichaGrupoDeOnda] = [Fabrica.grupo(inimigo, 1, 0), Fabrica.grupo(inimigo, 1, 2)]
	var ondas: Array[FichaOnda] = [Fabrica.onda(a), Fabrica.onda(b), Fabrica.onda(c)]
	return Fabrica.fase_com_ondas(ondas, 10.0)


func _montar(altura := 1920) -> TelaPartida:
	_vp = SubViewport.new()
	_vp.size = Vector2i(1080, altura)
	add_child_autofree(_vp)
	var tela: TelaPartida = CENA.instantiate()
	tela.configurar_fase(_fase_de_tres_ondas())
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
	assert_eq(tela.vista.cor_da_rota(0), VistaDoMapa.COR_DA_ROTA.lightened(0.25))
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
	assert_eq(tela.get_node("%TextoDaOnda").text, "Rota A: 3 Inimigo de teste")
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
	assert_eq(tela.vista.cor_da_rota(1), VistaDoMapa.COR_DA_ROTA.lightened(0.25))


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
	assert_ne(tela.get_node("%BotaoDaOnda").text, antes)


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
	tela.partida.antecipar_onda(&"botao")
	tela.partida.antecipar_onda(&"botao")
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
