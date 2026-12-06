extends "res://testes/apoio/base_de_tela.gd"
# T10 (#168): nas telas mais altas que 1920 o mapa encosta logo abaixo da barra do alto e a sobra
# fica embaixo. Em 1920 e 1440 nada muda de lugar.

const Fabrica := preload("res://testes/apoio/fabrica.gd")
const CENA := preload("res://telas/partida/tela_partida.tscn")
const PONTO_DE_TORRE := Vector2(-10, -10)
## A caixa na tela dos pontos de enquadramento (x0, x1, y0, y1), medida antes da T10.
const CAIXA_EM_1920 := Rect2(0.0, 310.889, 1080.0, 1461.965)
const CAIXA_EM_1440 := Rect2(147.570, 271.012, 784.860, 1072.988)
## Quanto do chão o painel do castelo aberto cobria antes da T10, em pixels de tela.
const COBERTO_ANTES := { 2340: 358.0, 2520: 188.0 }

var _vp: SubViewport


func _fase() -> FichaFase:
	var grupos: Array[FichaGrupoDeOnda] = []
	for rota in 3:
		grupos.append(Fabrica.grupo(Fabrica.inimigo(), 2, rota, 0.0, 1.0))
	var ondas: Array[FichaOnda] = [Fabrica.onda(grupos)]
	return Fabrica.fase_com_ondas(ondas, 10.0)


func _montar(altura: int, fase: FichaFase = null) -> TelaPartida:
	_vp = SubViewport.new()
	_vp.size = Vector2i(1080, altura)
	add_child_autofree(_vp)
	var tela: TelaPartida = CENA.instantiate()
	tela.configurar_fase(fase if fase != null else Catalogo.fase(&"praia_de_troia"))
	_vp.add_child(tela)
	tela.set_process(false)
	await wait_process_frames(2)
	return tela


func _caixa(tela: TelaPartida) -> Rect2:
	var pontos := tela.vista.pontos_de_enquadramento()
	var caixa := Rect2(tela.vista.camera.unproject_position(pontos[0]), Vector2.ZERO)
	for p in pontos:
		caixa = caixa.expand(tela.vista.camera.unproject_position(p))
	return caixa


func _chao(tela: TelaPartida) -> Rect2:
	var pontos := tela.vista.pontos_de_enquadramento()
	var chao := Rect2(tela.vista.camera.unproject_position(pontos[0]), Vector2.ZERO)
	for i in 4:
		chao = chao.expand(tela.vista.camera.unproject_position(pontos[i]))
	return chao


func _clicar(posicao: Vector2) -> void:
	await wait_process_frames(1)
	for pressionado in [true, false]:
		var evento := InputEventMouseButton.new()
		evento.button_index = MOUSE_BUTTON_LEFT
		evento.pressed = pressionado
		evento.position = posicao
		evento.global_position = posicao
		_vp.push_input(evento)
	await wait_process_frames(1)


func _confere_caixa(caixa: Rect2, esperada: Rect2, nome: String, tolerancia := 0.5) -> void:
	assert_almost_eq(caixa.position.x, esperada.position.x, tolerancia, "x0 " + nome)
	assert_almost_eq(caixa.position.y, esperada.position.y, tolerancia, "y0 " + nome)
	assert_almost_eq(caixa.size.x, esperada.size.x, tolerancia, "largura " + nome)
	assert_almost_eq(caixa.size.y, esperada.size.y, tolerancia, "altura " + nome)


func test_em_1920_e_em_1440_o_mapa_fica_onde_estava() -> void:
	_confere_caixa(_caixa(await _montar(1920)), CAIXA_EM_1920, "1920")
	_confere_caixa(_caixa(await _montar(1440)), CAIXA_EM_1440, "1440")


## De 1920 para cima o mapa fica no alto, com a folga de 1920 embaixo da barra e a sobra de tela toda
## embaixo. Pode ficar um pouco menor que em 1920 e muda pouco de uma altura alta para outra (sem tremor
## quando a barra do navegador do celular aparece e some).
func test_nas_telas_altas_o_mapa_fica_no_alto_com_a_folga_de_1920_e_igual_em_toda_altura() -> void:
	var de_1920 := _chao(await _montar(1920))
	var primeiro := Rect2()
	for altura in [1921, 2000, 2160, 2340, 2400, 2520, 2600, 2800, 3000]:
		var tela := await _montar(altura)
		var chao := _chao(tela)
		assert_almost_eq(chao.position.y, de_1920.position.y, 3.0, "topo em %d" % altura)
		assert_between(chao.size.x, de_1920.size.x * 0.95, de_1920.size.x + 0.5, "largura em %d" % altura)
		assert_between(chao.size.y, de_1920.size.y * 0.95, de_1920.size.y + 0.5, "altura em %d" % altura)
		if primeiro.size == Vector2.ZERO:
			primeiro = chao
		# O topo é o mesmo em toda altura; a largura e a altura mudam um pouco (a perspectiva depende da
		# altura da tela): até 5 px na largura e 40 px (3%) na altura.
		assert_almost_eq(chao.position.y, primeiro.position.y, 1.0, "topo igual ao de 1921 em %d" % altura)
		assert_almost_eq(chao.size.x, primeiro.size.x, 5.0, "largura parecida com a de 1921 em %d" % altura)
		assert_almost_eq(chao.size.y, primeiro.size.y, 40.0, "altura parecida com a de 1921 em %d" % altura)
		var barra: Rect2 = tela.get_node("%BarraDoTopo").get_global_rect()
		assert_gte(chao.position.y, barra.end.y, "o mapa não entra na barra em %d" % altura)
		# O mapa inteiro (todos os pontos de enquadramento, castelo incluído) cabe na tela. Se o ajuste da
		# câmera ficasse sem candidato ele avisaria com `push_warning`, e o GUT falha o teste por isso.
		var caixa := _caixa(tela)
		assert_gte(caixa.position.y, barra.end.y, "topo de todos os pontos abaixo da barra em %d" % altura)
		assert_lte(caixa.end.y, float(altura), "base de todos os pontos dentro da tela em %d" % altura)
		assert_gte(caixa.position.x, 0.0, "lado esquerdo dentro da tela em %d" % altura)
		assert_lte(caixa.end.x, 1080.0, "lado direito dentro da tela em %d" % altura)


func test_o_painel_do_castelo_aberto_cobre_menos_do_mapa_nas_telas_altas() -> void:
	for altura in [2340, 2520]:
		var tela := await _montar(altura)
		tela.get_node("%BotaoCastelo").pressed.emit()
		tela._process(0.05)
		await wait_process_frames(2)
		var painel: Rect2 = tela.get_node("%PainelDoCastelo").get_global_rect()
		var chao := _chao(tela)
		var coberto := maxf(0.0, chao.end.y - maxf(painel.position.y, chao.position.y))
		assert_lt(coberto, COBERTO_ANTES[altura] - 100.0, "cobre bem menos que os %d px de antes em %d" % [COBERTO_ANTES[altura], altura])


## Guarda: os toques usam a mesma câmera que o desenho (`na_tela` e `no_mapa`), então este teste não
## prova a conta de novo; trava que castelo, torre, bandeira e tropa seguem tocáveis depois de o mapa subir.
func test_toques_nas_telas_altas_caem_no_alvo_certo() -> void:
	for altura in [2340, 2520]:
		# O castelo abre o painel de treinar.
		var tela := await _montar(altura, _fase())
		tela.tocar_no_mapa(tela.vista.na_tela(tela.partida.mapa.portao + Vector2(0, 3)))
		assert_true(tela.get_node("%PainelDoCastelo").visible, "castelo em %d" % altura)
		# Um ponto de torre abre o card.
		var com_torre := await _montar(altura, _fase())
		com_torre.tocar_no_mapa(com_torre.vista.na_tela(PONTO_DE_TORRE))
		assert_true(com_torre.get_node("%CardDaTorre").visible, "ponto de torre em %d" % altura)
		# A bandeira vai para o chão tocado, com clique de verdade.
		var com_bandeira := await _montar(altura, _fase())
		com_bandeira.get_node("%BotaoBandeira").pressed.emit()
		await _clicar(com_bandeira.vista.na_tela(Vector2(2, -15)))
		assert_eq(com_bandeira.partida.bandeira.rota, 0, "bandeira em %d" % altura)
		assert_almost_eq(com_bandeira.partida.bandeira.s, 10.0, 0.5, "bandeira em %d" % altura)
		# Uma tropa tocada fica selecionada.
		var com_tropa := await _montar(altura, _fase())
		com_tropa.partida.tropas.mover_bandeira(Vector2(0, -15))
		assert_eq(com_tropa.partida.comprar_preset(0), Recusa.NENHUMA)
		var tropa: Tropa = com_tropa.partida.tropas.em_campo.back()
		tropa.posicao = tropa.ponto_de_defesa.copia()
		com_tropa.partida.tropas.colocar_no_lugar(tropa)
		com_tropa.tocar_no_mapa(com_tropa.desenho_de_tropas.area_na_tela(tropa, com_tropa.vista.camera).get_center())
		assert_eq(com_tropa.tropa_selecionada, tropa.id, "tropa em %d" % altura)


func test_o_toque_devolve_o_ponto_do_mapa_que_a_tela_mostra_nas_telas_altas() -> void:
	for altura in [1921, 2340, 2520, 2600, 1920, 1440]:
		var tela := await _montar(altura)
		for ponto in [Vector2(0, 0), Vector2(-15, -20), Vector2(12, 25), Vector2(2, -15)]:
			var volta := tela.vista.no_mapa(tela.vista.na_tela(ponto))
			assert_almost_eq(volta.x, ponto.x, 0.01, "x de %s em %d" % [ponto, altura])
			assert_almost_eq(volta.y, ponto.y, 0.01, "y de %s em %d" % [ponto, altura])
