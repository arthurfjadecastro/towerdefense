extends "res://testes/apoio/base_de_tela.gd"

const Fabrica := preload("res://testes/apoio/fabrica.gd")
const TropaNoPonto := preload("res://testes/apoio/tropa_no_ponto.gd")
const MapaDaPraia := preload("res://testes/apoio/mapa_da_praia.gd")
const CENA := preload("res://telas/partida/tela_partida.tscn")
const Ajuda := preload("res://testes/apoio/ajuda.gd")
const ToqueDireto := preload("res://testes/apoio/toque_direto.gd")
## As rotas da fábrica têm uns 20 u (de 8 a 10 traços): abaixo disto, a rota não foi tracejada.
const MINIMO_DE_TRACOS_NA_FABRICA := 5
## A ponta do tracejado fica a menos de um traço e um vão do começo da rota e do portão.
const ALCANCE_DA_PONTA := DesenhoDaRotaDaOnda.TRACO + DesenhoDaRotaDaOnda.VAO
## Um ponto de torre da fábrica: o toque nele abre o card da torre.
const PONTO_DE_TORRE := Vector2(-10, -10)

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


func _tracejado(tela: TelaPartida) -> DesenhoDaRotaDaOnda:
	return tela.desenho_da_rota_da_onda


func _sinalizador(tela: TelaPartida, rota: int) -> ChamadorDaOnda:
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
	# Mudou em 26/12/2026, pedido do John (rotas sem letra): antes "A\nIniciar", depois só "Iniciar",
	# numa etiqueta debaixo do rosto do inimigo.
	assert_eq(botao.legenda, "Iniciar")
	assert_true(botao.tem_rosto(), "o rosto do inimigo da rota")
	assert_eq(botao.fracao, 1.0, "o anel cheio")
	var rect := botao.get_global_rect()
	assert_gte(rect.size.x, 120.0)
	assert_gte(rect.size.y, 120.0)
	assert_true(Rect2(0, 0, 1080, 1920).encloses(rect), "dentro da tela (%s)" % rect)
	assert_false(tela.get_node("%PainelDaOnda").visible)


## A cor e a altura de cada peça desenhada das rotas, lidas da cena: por rota, os trechos e as juntas
## (na ordem em que a vista as cria: os trechos de uma rota, depois as juntas dela) e a travessia.
func _aparencia_das_rotas(tela: TelaPartida) -> Array[Dictionary]:
	var pecas := tela.vista.get_node("Rotas").get_children()
	var travessias := tela.vista.get_node("Travessias").get_children().filter(
			func(c: Node) -> bool: return c.name != &"MarcoDoPortao")
	var aparencia: Array[Dictionary] = []
	var inicio := 0
	for rota in tela.partida.fase.rotas.size():
		var quantas := 2 * tela.partida.fase.rotas[rota].size() - 1
		var da_rota := []
		for peca: MeshInstance3D in pecas.slice(inicio, inicio + quantas):
			da_rota.append([(peca.mesh.material as StandardMaterial3D).albedo_color, peca.position.y])
		inicio += quantas
		var travessia: MeshInstance3D = travessias[rota]
		aparencia.append({"pecas": da_rota, "cor_da_travessia": (travessia.mesh.material as StandardMaterial3D).albedo_color,
				"altura_da_travessia": travessia.position.y})
	return aparencia


## A rota `da_onda` é desenhada como `fora`: a mesma cor e a mesma altura em toda peça, e a travessia na
## mesma cor.
func _conferir_igual_a_rota_fora_da_onda(aparencia: Array[Dictionary], da_onda: int, fora: int, momento: String) -> void:
	var referencia: Array = aparencia[fora]["pecas"][0]
	for peca: Array in aparencia[da_onda]["pecas"] + aparencia[fora]["pecas"]:
		assert_eq(peca, referencia, "%s: as peças da rota %d como as da %d" % [momento, da_onda, fora])
	assert_eq(aparencia[da_onda]["cor_da_travessia"], aparencia[fora]["cor_da_travessia"], "%s: a travessia" % momento)


## O critério 1 da issue #206: a rota da próxima onda não muda de cor (nem de altura); só o chamador
## aparece. Antes da 1ª onda (onda A, rota 0) e na janela dos 15 s (onda B, rota 1), as peças da rota da
## onda são desenhadas como as de uma rota fora dela; e nada muda entre ter e não ter sinalizador.
func test_a_rota_da_proxima_onda_nao_muda_de_cor_so_o_chamador_aparece() -> void:
	var tela := await _montar(1920, _fase_de_tres_ondas(75.0))
	assert_eq(_nomes(tela), ["Sinalizador0"])
	var antes := _aparencia_das_rotas(tela)
	_conferir_igual_a_rota_fora_da_onda(antes, 0, 1, "antes da 1ª onda")
	tela.partida.chamar_primeira_onda()
	_passar(tela, 1)
	assert_eq(_nomes(tela), [] as Array[String], "fora da janela")
	var sem_sinalizador := _aparencia_das_rotas(tela)
	Ajuda.rodar(tela.partida, 1198)
	_passar(tela, 1)
	assert_eq(_nomes(tela), ["Sinalizador1"], "na janela dos 15 s")
	var na_janela := _aparencia_das_rotas(tela)
	_conferir_igual_a_rota_fora_da_onda(na_janela, 1, 0, "na janela")
	assert_eq(antes, sem_sinalizador, "o sinalizador da onda A não mudou nenhuma peça (nem a altura das travessias)")
	assert_eq(na_janela, sem_sinalizador, "o sinalizador da onda B não mudou nenhuma peça (nem a altura das travessias)")
	assert_eq(_tracejado(tela).rota_mostrada(), -1, "sem toque, sem tracejado")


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
	assert_eq(tela.get_node("%PainelDaOnda").descricao(), "Esquerda: 3 Infantaria")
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
	assert_eq(botao.legenda, "10 s")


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
	assert_eq(tela.get_node("%PainelDaOnda").descricao(), "Esquerda: 1 Infantaria | Direita: 1 Infantaria")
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
	assert_eq(tela.get_node("%Onda").text, "Onda 3/3")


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
	assert_eq(_sinalizador(tela, 1).legenda, "9 s")
	assert_almost_eq(_sinalizador(tela, 1).fracao, 0.85, 0.02, "o anel se esvazia com o tempo")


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


func test_fora_da_janela_nao_ha_sinalizador_mas_a_contagem_fica() -> void:
	var tela := await _montar_na_janela_em(1)
	assert_eq(_nomes(tela), [] as Array[String])
	assert_eq(tela.get_node("%TempoDaOnda").text, "75 s")
	Ajuda.rodar(tela.partida, 1197)
	_passar(tela, 1)
	assert_eq(tela.partida.relogio.passo, 1199)
	assert_eq(_nomes(tela), [] as Array[String], "falta mais de 15 s por um passo")


func test_ao_entrar_na_janela_aparecem_os_sinalizadores_da_proxima_onda_com_15() -> void:
	var tela := await _montar_na_janela_em(1200)
	assert_eq(_nomes(tela), ["Sinalizador1"])
	assert_string_contains(_sinalizador(tela, 1).legenda, "15")
	assert_eq(tela.get_node("%TempoDaOnda").text, "15 s")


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


# --- #206: um toque no sinalizador mostra a rota dele tracejada enquanto o painel da onda está aberto ---


## O tracejado da rota `rota`: à vista, do começo dela até o portão.
func _conferir_tracejado_da_rota(tela: TelaPartida, rota: int) -> void:
	var tracejado := _tracejado(tela)
	assert_eq(tracejado.rota_mostrada(), rota, "a rota tracejada")
	var centros := tracejado.centros_dos_tracos()
	assert_gt(centros.size(), MINIMO_DE_TRACOS_NA_FABRICA, "rota %d tracejada" % rota)
	if centros.is_empty():
		return
	var primeiro := Vector2(centros[0].x, centros[0].z)
	var ultimo := Vector2(centros[centros.size() - 1].x, centros[centros.size() - 1].z)
	assert_lte(primeiro.distance_to(tela.partida.fase.rotas[rota][0]), ALCANCE_DA_PONTA, "começa na rota %d" % rota)
	assert_lte(ultimo.distance_to(tela.partida.fase.portao), ALCANCE_DA_PONTA, "termina no portão")


func _conferir_sem_tracejado(tela: TelaPartida, motivo: String) -> void:
	var tracejado := _tracejado(tela)
	assert_eq(tracejado.rota_mostrada(), -1, motivo)
	assert_eq(tracejado.tracos_visiveis(), 0, motivo)
	for traco in tracejado.get_children():
		assert_false((traco as Node3D).visible, "%s: %s escondido" % [motivo, traco.name])


func test_um_toque_mostra_a_rota_do_sinalizador_tracejada() -> void:
	var tela := await _montar()
	_conferir_sem_tracejado(tela, "antes do toque")
	tela.tocar_sinalizador(0, 1000)
	assert_true(tela.get_node("%PainelDaOnda").visible)
	_conferir_tracejado_da_rota(tela, 0)


func test_tocar_em_outro_sinalizador_troca_a_rota_tracejada() -> void:
	var tela := await _montar(1920, _fase_com_rotas_por_onda([[0, 1, 2]]))
	assert_eq(_nomes(tela), ["Sinalizador0", "Sinalizador1", "Sinalizador2"])
	tela.tocar_sinalizador(0, 1000)
	_conferir_tracejado_da_rota(tela, 0)
	tela.tocar_sinalizador(2, 1100)
	assert_true(tela.get_node("%PainelDaOnda").visible, "o painel continua aberto")
	assert_false(tela.partida.ondas.ja_comecou(), "toques em rotas diferentes não são toque duplo")
	_conferir_tracejado_da_rota(tela, 2)
	tela.tocar_sinalizador(1, 3000)
	_conferir_tracejado_da_rota(tela, 1)


func test_fechar_o_painel_esconde_o_tracejado() -> void:
	var tela := await _montar()
	tela.tocar_sinalizador(0, 1000)
	_conferir_tracejado_da_rota(tela, 0)
	tela.get_node("%BotaoFecharOnda").pressed.emit()
	assert_false(tela.get_node("%PainelDaOnda").visible)
	_conferir_sem_tracejado(tela, "botão Fechar")
	tela.tocar_sinalizador(0, 3000)
	_conferir_tracejado_da_rota(tela, 0)
	# Areia entre as rotas, longe das torres e do castelo: o vazio.
	tela.tocar_no_mapa(tela.vista.na_tela(Vector2(-15, -15)))
	assert_false(tela.get_node("%PainelDaOnda").visible)
	_conferir_sem_tracejado(tela, "toque no vazio")


func test_toque_duplo_nao_deixa_tracejado() -> void:
	var tela := await _montar()
	tela.tocar_sinalizador(0, 1000)
	tela.tocar_sinalizador(0, 1200)
	assert_eq(tela.partida.ondas.iniciadas, 1)
	_conferir_sem_tracejado(tela, "toque duplo que começa")
	_passar(tela, 1)
	tela.tocar_sinalizador(1, 5000)
	tela.tocar_sinalizador(1, 5200)
	assert_eq(tela.partida.ondas.iniciadas, 2)
	_conferir_sem_tracejado(tela, "toque duplo que antecipa")


func test_comecar_pelo_botao_esconde_o_tracejado() -> void:
	var tela := await _montar()
	tela.tocar_sinalizador(0, 1000)
	tela.get_node("%BotaoDaOnda").pressed.emit()
	assert_eq(tela.partida.ondas.iniciadas, 1)
	_conferir_sem_tracejado(tela, "começar pelo botão")
	_passar(tela, 1)
	tela.tocar_sinalizador(1, 5000)
	_conferir_tracejado_da_rota(tela, 1)
	tela.get_node("%BotaoDaOnda").pressed.emit()
	assert_eq(tela.partida.ondas.iniciadas, 2)
	_conferir_sem_tracejado(tela, "antecipar pelo botão")


func test_abrir_o_castelo_esconde_o_tracejado() -> void:
	var tela := await _montar()
	tela.tocar_sinalizador(0, 1000)
	ToqueDireto.tocar_no_castelo(tela)
	assert_true(tela.get_node("%PainelDoCastelo").visible)
	assert_false(tela.get_node("%PainelDaOnda").visible)
	_conferir_sem_tracejado(tela, "abrir o castelo")


## Compra um preset e põe a tropa parada fora do portão, sem selecionar.
func _tropa_parada(tela: TelaPartida) -> Tropa:
	assert_eq(tela.partida.comprar_preset(0), Recusa.NENHUMA)
	var tropa := TropaNoPonto.parar_no_ponto(tela.partida, tela.partida.tropas.em_campo.back(), Vector2(0, -15))
	return tropa


func test_selecionar_tropa_esconde_o_tracejado() -> void:
	var tela := await _montar()
	await wait_process_frames(1)
	var tropa := _tropa_parada(tela)
	tela.tocar_sinalizador(0, 1000)
	_conferir_tracejado_da_rota(tela, 0)
	tela.tocar_no_mapa(tela.desenho_de_tropas.area_na_tela(tropa, tela.vista.camera).get_center())
	assert_eq(tela.tropa_selecionada, tropa.id)
	assert_false(tela.get_node("%PainelDaOnda").visible)
	_conferir_sem_tracejado(tela, "selecionar tropa")


## Três ondas: A na rota 0, B na 1, C nas rotas 0 e 2. Com a B em campo, a próxima é a C: a rota 1 sai.
func test_a_onda_trocar_com_o_painel_aberto_esconde_o_tracejado_da_rota_que_saiu() -> void:
	var tela := await _montar()
	tela.partida.chamar_primeira_onda()
	_passar(tela, 1)
	tela.tocar_sinalizador(1, 5000)
	_conferir_tracejado_da_rota(tela, 1)
	_passar(tela, 200)
	assert_eq(tela.partida.ondas.iniciadas, 2)
	assert_true(tela.get_node("%PainelDaOnda").visible, "o painel fica, com a onda seguinte")
	assert_eq(_nomes(tela), ["Sinalizador0", "Sinalizador2"])
	_conferir_sem_tracejado(tela, "a rota 1 não está na próxima onda")


func test_a_onda_trocar_com_o_painel_aberto_mantem_o_tracejado_da_rota_que_continua() -> void:
	var tela := await _montar(1920, _fase_com_rotas_por_onda([[0], [1], [1]]))
	tela.partida.chamar_primeira_onda()
	_passar(tela, 1)
	tela.tocar_sinalizador(1, 5000)
	var refeitos := _tracejado(tela).tracos_refeitos
	_passar(tela, 200)
	assert_eq(tela.partida.ondas.iniciadas, 2)
	assert_true(tela.get_node("%PainelDaOnda").visible)
	_conferir_tracejado_da_rota(tela, 1)
	assert_eq(_tracejado(tela).tracos_refeitos, refeitos, "a mesma rota: nada refeito")


func test_fim_da_partida_esconde_o_tracejado() -> void:
	var tela := await _montar()
	tela.tocar_sinalizador(0, 1000)
	_conferir_tracejado_da_rota(tela, 0)
	tela.partida.desistir()
	tela._process(0.0)
	assert_eq(tela.partida.estado, Partida.Estado.DERROTA)
	_conferir_sem_tracejado(tela, "fim da partida")


## O critério 3 da issue: o painel do chamador continua com a quantidade e o tipo por rota.
func test_o_painel_continua_com_quantidade_e_tipo_por_rota() -> void:
	var grupos: Array[FichaGrupoDeOnda] = [Fabrica.grupo(Fabrica.inimigo(), 3, 0), Fabrica.grupo(Fabrica.inimigo(), 2, 2)]
	var ondas: Array[FichaOnda] = [Fabrica.onda(grupos)]
	var tela := await _montar(1920, Fabrica.fase_com_ondas(ondas, 10.0))
	tela.tocar_sinalizador(2, 1000)
	assert_eq(tela.get_node("%TituloDaOnda").text, "Onda 1 de 1")
	assert_eq(tela.get_node("%PainelDaOnda").descricao(), "Esquerda: 3 Infantaria | Direita: 2 Infantaria")
	_conferir_tracejado_da_rota(tela, 2)


func test_abrir_o_card_de_torre_esconde_o_tracejado() -> void:
	var tela := await _montar()
	tela.tocar_sinalizador(0, 1000)
	_conferir_tracejado_da_rota(tela, 0)
	tela.tocar_no_mapa(tela.vista.na_tela(PONTO_DE_TORRE))
	assert_true(tela.get_node("%CardDaTorre").visible)
	assert_false(tela.get_node("%PainelDaOnda").visible)
	_conferir_sem_tracejado(tela, "abrir o card da torre")


## O sinalizador some sem toque: a onda começa sozinha e a seguinte ainda não está na janela, ou a
## última onda começa e não há próxima. O painel fecha e leva o tracejado.
func test_o_sinalizador_sumir_sozinho_esconde_o_tracejado() -> void:
	var tela := await _montar_na_janela_em(1200)
	tela.tocar_sinalizador(1, 5000)
	_conferir_tracejado_da_rota(tela, 1)
	Ajuda.rodar(tela.partida, 300)
	_passar(tela, 1)
	assert_eq(tela.partida.ondas.iniciadas, 2)
	assert_eq(_nomes(tela), [] as Array[String], "a próxima fora da janela")
	_conferir_sem_tracejado(tela, "a onda começou sozinha")

	var ultima := await _montar(1920, _fase_com_rotas_por_onda([[0], [1]]))
	ultima.partida.chamar_primeira_onda()
	_passar(ultima, 1)
	ultima.tocar_sinalizador(1, 5000)
	_conferir_tracejado_da_rota(ultima, 1)
	_passar(ultima, 200)
	assert_eq(ultima.partida.ondas.iniciadas, 2)
	assert_false(ultima.partida.ondas.ha_proxima(), "era a última")
	assert_eq(_nomes(ultima), [] as Array[String])
	_conferir_sem_tracejado(ultima, "a última onda começou sozinha")


# --- O painel com imagens (pedido do John em 26/12/2026) ---


## A onda mais cheia da praia (a do chefe) cabe na tela sem cobrir os chamadores, do celular curto ao comprido.
func test_a_onda_do_chefe_da_praia_cabe_no_painel_com_uma_imagem_por_tipo() -> void:
	for altura in [1440, 1920, 2340]:
		var tela := await _montar(altura, Catalogo.fase(&"praia_de_troia"))
		var painel: PainelDaOnda = tela.get_node("%PainelDaOnda")
		var ondas := tela.partida.fase.ondas
		painel.mostrar_onda("Onda 10 de 10", ondas[ondas.size() - 1], "Antecipar")
		painel.visible = true
		await wait_process_frames(2)
		assert_string_contains(painel.descricao(), "Meio: 1 Aquiles, ")
		for linha: LinhaDeUnidade in painel.find_children("*", "LinhaDeUnidade", true, false):
			assert_not_null(linha.imagem.texture, linha.texto())
		var area := painel.get_global_rect()
		assert_true(Rect2(0, 0, 1080, altura).encloses(area), "na tela em %d: %s" % [altura, area])
		for chamador: ChamadorDaOnda in tela.get_node("%Sinalizadores").get_children():
			assert_false(area.intersects(chamador.get_global_rect()), "%s em %d" % [chamador.name, altura])


func test_as_colunas_so_sao_refeitas_quando_a_onda_muda() -> void:
	var tela := await _montar()
	tela.tocar_sinalizador(0, 1000)
	var painel: PainelDaOnda = tela.get_node("%PainelDaOnda")
	var antes := painel.colunas_refeitas
	_passar(tela, 10)
	assert_eq(painel.colunas_refeitas, antes)
	assert_eq(tela.get_node("%SubtituloDaOnda").text, "3 inimigos em 1 rota")
