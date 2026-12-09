extends "res://testes/apoio/base_de_tela.gd"
# #200: a bandeira e o castelo são tocados direto no mapa. Saem os botões Bandeira e Castelo do canto e
# a faixa do modo; o modo bandeira avisa na linha da onda da barra do topo, como a pausa tática.

const Fabrica := preload("res://testes/apoio/fabrica.gd")
const ToqueDireto := preload("res://testes/apoio/toque_direto.gd")
const CENA := preload("res://telas/partida/tela_partida.tscn")
const Painel := DonoDosPaineis.PainelAberto
const TEXTO_DO_MODO := "Toque no mapa para pôr a bandeira. Toque nela para cancelar."
const TEXTO_DA_PAUSA := "Pausa tática: olhe o mapa, sem dar ordens"
const PASSO_DA_VARREDURA := 20
## Na fase de teste: o eixo da rota 0 (vertical, de (0, -25) a (0, -5)) e um ponto de torre.
const NA_ROTA_A := Vector2(0, -15)
const PONTO_DE_TORRE := Vector2(-10, -10)
## O pano tem de sobrar acima da caixa de toque da tropa parada em cima da bandeira.
const PANO_LIVRE_MINIMO := 60.0

var _vp: SubViewport


func _fase() -> FichaFase:
	var grupos: Array[FichaGrupoDeOnda] = []
	for rota in 3:
		grupos.append(Fabrica.grupo(Fabrica.inimigo(), 2, rota, 0.0, 1.0))
	var ondas: Array[FichaOnda] = [Fabrica.onda(grupos)]
	return Fabrica.fase_com_ondas(ondas, 10.0)


## `praia`: a praia de Troia de verdade (as rotas, o castelo e as torres que o jogador vê).
func _montar(altura := 1920, praia := false) -> TelaPartida:
	_vp = SubViewport.new()
	_vp.size = Vector2i(1080, altura)
	add_child_autofree(_vp)
	var tela: TelaPartida = CENA.instantiate()
	tela.configurar_fase(Catalogo.fase(&"praia_de_troia") if praia else _fase())
	tela.configurar_cartas(Fabrica.lista([Fabrica.infantaria(), Fabrica.arqueiro(), Fabrica.cavalaria()]))
	_vp.add_child(tela)
	tela.set_process(false)
	await wait_process_frames(2)
	return tela


func _onda(tela: TelaPartida) -> Label:
	return tela.get_node("%Onda")


func _barra(tela: TelaPartida) -> BarraDoTopo:
	return tela.get_node("%BarraDoTopo")


func _comandos(tela: TelaPartida, nome: StringName) -> int:
	return tela.partida.comandos.filter(func(c: Comando) -> bool: return c.nome == nome).size()


func _tocar(tela: TelaPartida, ponto_do_mapa: Vector2) -> void:
	tela.tocar_no_mapa(tela.vista.na_tela(ponto_do_mapa))


## A bandeira longe do portão, sem passar pela partida (nenhum comando fica gravado).
func _bandeira_na_rota_a(tela: TelaPartida) -> void:
	tela.partida.tropas.mover_bandeira(NA_ROTA_A)


func _unidades(quantas: int, ficha: FichaUnidade) -> Array[FichaUnidade]:
	var lista: Array[FichaUnidade] = []
	for _i in quantas:
		lista.append(ficha)
	return lista


## Saiu do modo e a linha da onda voltou ao texto da onda, na cor de sempre.
func _fora_do_modo(tela: TelaPartida, texto_da_onda: String, cor_da_onda: Color, contexto: String) -> void:
	assert_eq(tela.modo, TelaPartida.Modo.NORMAL, contexto + ": fora do modo")
	assert_eq(_onda(tela).text, texto_da_onda, contexto + ": a linha volta ao texto da onda")
	assert_eq(_onda(tela).get_theme_color("font_color"), cor_da_onda, contexto + ": na cor de sempre")
	assert_false(tela.desenho_da_bandeira.realcada(), contexto + ": a bandeira deixa de ficar realçada")


# --- O que saiu ---

func test_nao_ha_barra_de_acoes_nem_botoes_do_canto_nem_faixa_do_modo() -> void:
	var tela := await _montar()
	for nome in ["BarraDeAcoes", "GrupoDosComandos", "BotaoBandeira", "BotaoCastelo", "FaixaDoModo",
			"TextoDoModo", "BotaoCancelarModo"]:
		assert_null(tela.get_node_or_null("%" + nome), "%" + nome)
		assert_null(tela.find_child(nome, true, false), nome)
	for caminho in ["res://telas/partida/barra_de_acoes.gd", "res://telas/partida/faixa_do_modo.gd"]:
		assert_false(FileAccess.file_exists(caminho), caminho)
		assert_false(FileAccess.file_exists(caminho + ".uid"), caminho + ".uid")
	assert_not_null(tela.get_node_or_null("%BotaoBandeiraDoPainel"), "o Bandeira de dentro do painel do castelo fica")


# --- Entrar no modo bandeira ---

func test_tocar_na_bandeira_entra_no_modo_e_fecha_o_que_estava_aberto() -> void:
	for qual in [Painel.NENHUM, Painel.CARD_DA_TORRE, Painel.ONDA, Painel.CASTELO]:
		var tela := await _montar()
		_bandeira_na_rota_a(tela)
		match qual:
			Painel.CARD_DA_TORRE:
				_tocar(tela, PONTO_DE_TORRE)
			Painel.ONDA:
				tela.tocar_sinalizador(0, 1000)
			Painel.CASTELO:
				ToqueDireto.tocar_no_castelo(tela)
		assert_eq(tela._paineis.aberto(), qual, "aberto antes: %s" % Painel.find_key(qual))
		ToqueDireto.tocar_na_bandeira(tela)
		var contexto := "com %s aberto" % Painel.find_key(qual)
		assert_eq(tela.modo, TelaPartida.Modo.BANDEIRA, contexto)
		assert_eq(tela._paineis.aberto(), Painel.BANDEIRA, contexto + ": só o modo")
		assert_false(tela.get_node("%PainelDoCastelo").visible, contexto)
		assert_false(tela.get_node("%CardDaTorre").visible, contexto)
		assert_false(tela.get_node("%PainelDaOnda").visible, contexto)
		assert_eq(tela.partida.comandos.size(), 0, contexto + ": entrar não move nada")


func test_o_botao_bandeira_de_dentro_do_painel_do_castelo_continua_entrando_no_modo() -> void:
	var tela := await _montar()
	ToqueDireto.tocar_no_castelo(tela)
	assert_true(tela.get_node("%PainelDoCastelo").visible)
	tela.get_node("%BotaoBandeiraDoPainel").pressed.emit()
	assert_false(tela.get_node("%PainelDoCastelo").visible, "o painel fecha")
	assert_eq(tela.modo, TelaPartida.Modo.BANDEIRA)
	assert_eq(_onda(tela).text, TEXTO_DO_MODO)


func test_em_pausa_tatica_tocar_na_bandeira_nao_entra_no_modo() -> void:
	var tela := await _montar()
	_bandeira_na_rota_a(tela)
	tela.get_node("%BotaoPausaTatica").pressed.emit()
	ToqueDireto.tocar_na_bandeira(tela)
	assert_eq(tela.modo, TelaPartida.Modo.NORMAL)
	assert_eq(_onda(tela).text, TEXTO_DA_PAUSA)


## Com tropa selecionada a bandeira não abre o modo: como o castelo com o portão, o toque na área de
## toque dela é ordem para o ponto da bandeira (não para o chão debaixo do pano, que fica 5 a 6 u à
## frente e, com a bandeira no fim de uma rota, cai fora da área de movimento). A tropa fica no meio da
## rota C; a bandeira no portão, no fim da rota A (95 %) e no meio da rota B. A ordem aceita solta a
## seleção, como toda ordem (`SelecaoDeTropa._mandar`).
func test_com_tropa_selecionada_tocar_na_bandeira_manda_a_tropa_para_o_ponto_da_bandeira() -> void:
	for altura in [1920, 2340, 3000]:
		for caso in [["portão", -1, 0.0], ["fim da rota A", 0, 0.95], ["meio da rota B", 1, 0.5]]:
			var tela := await _montar(altura, true)
			var mapa := tela.partida.mapa
			if caso[1] >= 0:
				var rota_da_bandeira := mapa.rotas[caso[1]]
				tela.partida.tropas.mover_bandeira(rota_da_bandeira.ponto_em(rota_da_bandeira.comprimento * caso[2]))
			var bandeira := DesenhoDaBandeira.ponto_da_bandeira(tela.partida)
			var tropa := Fabrica.tropa_parada(tela.partida, _unidades(4, Fabrica.infantaria()),
					Posicao.na_rota(2, mapa.rotas[2].comprimento * 0.5))
			var contexto := "bandeira no %s em %d" % [caso[0], altura]
			tela.tocar_no_mapa(tela.desenho_de_tropas.area_na_tela(tropa, tela.vista.camera).get_center())
			assert_eq(tela.tropa_selecionada, tropa.id, "selecionada: " + contexto)
			tela.tocar_no_mapa(ToqueDireto.ponto_da_bandeira(tela))
			assert_eq(tela.modo, TelaPartida.Modo.NORMAL, "não entra no modo: " + contexto)
			assert_eq(_comandos(tela, &"mover_tropa"), 1, "a ordem saiu: " + contexto)
			assert_lt(mapa.ponto_de(tropa.ponto_de_defesa).distance_to(bandeira), 0.01, "para o ponto da bandeira: " + contexto)
			assert_eq(tela.partida.bandeira.ponto, mapa.posicao_mais_proxima(bandeira).ponto, "a bandeira não sai do lugar: " + contexto)


# --- No modo: o aviso na linha da onda e as saídas ---

func test_no_modo_a_linha_da_onda_mostra_o_aviso_em_destaque_sem_terceira_linha() -> void:
	for altura in [1920, 3000]:
		var tela := await _montar(altura, true)
		var antes: Array[Rect2] = []
		for nome in ["BotaoPausaTatica", "BotaoVelocidade"]:
			antes.append(tela.get_node("%" + nome).get_global_rect())
		ToqueDireto.tocar_na_bandeira(tela)
		await wait_process_frames(2)
		var onda := _onda(tela)
		assert_eq(onda.text, TEXTO_DO_MODO, "em %d" % altura)
		assert_eq(_barra(tela).aviso_a_vista(), BarraDoTopo.Aviso.MODO_BANDEIRA)
		assert_eq(onda.get_theme_color("font_color"), DesenhoDeTropas.COR_DO_DESTAQUE, "em destaque em %d" % altura)
		assert_lte(onda.get_line_count(), 2, "sem terceira linha em %d" % altura)
		assert_eq(onda.get_visible_line_count(), onda.get_line_count(), "nenhuma linha escondida em %d" % altura)
		assert_lte(onda.get_minimum_size().y, onda.size.y + 0.5, "cabe na altura em %d" % altura)
		for palavra in TEXTO_DO_MODO.split(" "):
			var largura := onda.get_theme_font("font").get_string_size(palavra, HORIZONTAL_ALIGNMENT_LEFT, -1,
					onda.get_theme_font_size("font_size")).x
			assert_lte(largura, onda.size.x + 0.5, "'%s' cabe na largura em %d" % [palavra, altura])
		for i in 2:
			var botao: Rect2 = tela.get_node("%" + ["BotaoPausaTatica", "BotaoVelocidade"][i]).get_global_rect()
			assert_eq(botao, antes[i], "Pausa e velocidade no mesmo lugar em %d" % altura)
			assert_false(onda.get_global_rect().intersects(botao), "o aviso não entra nos botões em %d" % altura)


func test_tocar_no_chao_poe_a_bandeira_encaixada_e_sai_do_modo() -> void:
	var tela := await _montar()
	var texto := _onda(tela).text
	var cor := _onda(tela).get_theme_color("font_color")
	ToqueDireto.tocar_na_bandeira(tela)
	assert_true(tela.desenho_da_bandeira.realcada(), "realçada no modo")
	# Fora da rota, a 1,5 u do eixo: o núcleo encaixa no eixo.
	_tocar(tela, Vector2(1.5, -15))
	assert_eq(_comandos(tela, &"mover_bandeira"), 1)
	assert_eq(tela.partida.bandeira.rota, 0)
	assert_almost_eq(tela.partida.bandeira.s, 10.0, 0.05)
	_fora_do_modo(tela, texto, cor, "pondo a bandeira")


func test_tocar_na_bandeira_no_modo_cancela_sem_mover() -> void:
	for praia in [false, true]:
		var tela := await _montar(1920, praia)
		var texto := _onda(tela).text
		var cor := _onda(tela).get_theme_color("font_color")
		var antes := tela.partida.bandeira.copia()
		ToqueDireto.tocar_na_bandeira(tela)
		assert_eq(tela.modo, TelaPartida.Modo.BANDEIRA)
		ToqueDireto.tocar_na_bandeira(tela)
		assert_eq(tela.partida.comandos.size(), 0, "nenhum mover_bandeira")
		assert_eq(tela.partida.bandeira.ponto, antes.ponto)
		_fora_do_modo(tela, texto, cor, "tocando na bandeira (praia: %s)" % praia)


func test_um_sinalizador_sai_do_modo_e_a_linha_volta() -> void:
	for duplo in [false, true]:
		var tela := await _montar()
		var texto := _onda(tela).text
		var cor := _onda(tela).get_theme_color("font_color")
		ToqueDireto.tocar_na_bandeira(tela)
		if duplo:
			tela.tocar_sinalizador(0, 1000)
			ToqueDireto.tocar_na_bandeira(tela)
			assert_eq(tela.modo, TelaPartida.Modo.BANDEIRA)
			tela.tocar_sinalizador(0, 1200)
			# O toque duplo começa a onda: a linha mostra o texto novo da onda no quadro seguinte.
			tela._process(0.0)
			texto = _onda(tela).text
			assert_ne(texto, TEXTO_DO_MODO)
		else:
			tela.tocar_sinalizador(0, 1000)
		assert_eq(_comandos(tela, &"mover_bandeira"), 0)
		_fora_do_modo(tela, texto, cor, "pelo sinalizador (duplo: %s)" % duplo)


func test_ligar_a_pausa_tatica_sai_do_modo_e_a_linha_mostra_a_pausa() -> void:
	var tela := await _montar()
	var texto := _onda(tela).text
	var cor := _onda(tela).get_theme_color("font_color")
	ToqueDireto.tocar_na_bandeira(tela)
	tela.get_node("%BotaoPausaTatica").pressed.emit()
	assert_eq(tela.modo, TelaPartida.Modo.NORMAL)
	assert_eq(_onda(tela).text, TEXTO_DA_PAUSA, "a pausa tem a linha")
	assert_eq(_barra(tela).aviso_a_vista(), BarraDoTopo.Aviso.PAUSA_TATICA)
	assert_false(tela.desenho_da_bandeira.realcada())
	tela.get_node("%BotaoPausaTatica").pressed.emit()
	_fora_do_modo(tela, texto, cor, "depois de continuar")


## A barra tem um jeito só de mostrar aviso de modo: com os dois ligados, a pausa tática vence; ao
## desligar a pausa, volta o aviso que ainda vale; sem nenhum, o texto da onda.
func test_a_pausa_tem_prioridade_sobre_o_aviso_do_modo_na_barra() -> void:
	var tela := await _montar()
	var barra := _barra(tela)
	var texto := _onda(tela).text
	barra.mostrar_o_aviso(BarraDoTopo.Aviso.MODO_BANDEIRA, true)
	barra.mostrar_o_aviso(BarraDoTopo.Aviso.PAUSA_TATICA, true)
	assert_eq(_onda(tela).text, TEXTO_DA_PAUSA)
	barra.mostrar_o_aviso(BarraDoTopo.Aviso.PAUSA_TATICA, false)
	assert_eq(_onda(tela).text, TEXTO_DO_MODO)
	assert_eq(_onda(tela).get_theme_color("font_color"), DesenhoDeTropas.COR_DO_DESTAQUE)
	barra.mostrar_o_aviso(BarraDoTopo.Aviso.MODO_BANDEIRA, false)
	assert_eq(_onda(tela).text, texto)
	assert_eq(barra.aviso_a_vista(), BarraDoTopo.Aviso.NENHUM)


func test_toda_saida_do_modo_devolve_a_linha_da_onda() -> void:
	var saidas := {
		"abrir o castelo pelo dono": func(tela: TelaPartida) -> void: tela._paineis.abrir(Painel.CASTELO),
		"abrir o card": func(tela: TelaPartida) -> void: tela._paineis.abrir(Painel.CARD_DA_TORRE),
		"fechar tudo": func(tela: TelaPartida) -> void: tela._paineis.fechar(),
		"pôr no vazio, depois de um toque fora do chão": func(tela: TelaPartida) -> void:
			var escuro := tela.vista.na_tela(Vector2(-30, -30)) + Vector2(-200, 0)
			assert_false(tela.vista.toca_o_chao(escuro), "o escuro não é chão (o teste só vale assim)")
			tela.tocar_no_mapa(escuro)
			assert_eq(tela.modo, TelaPartida.Modo.BANDEIRA, "fora do chão o modo continua")
			_tocar(tela, Vector2(-15, -15)),
		"fim da partida": func(tela: TelaPartida) -> void:
			tela.partida.desistir()
			tela._process(0.0),
	}
	for nome: String in saidas:
		var tela := await _montar()
		var texto := _onda(tela).text
		var cor := _onda(tela).get_theme_color("font_color")
		ToqueDireto.tocar_na_bandeira(tela)
		assert_eq(_onda(tela).text, TEXTO_DO_MODO, nome)
		(saidas[nome] as Callable).call(tela)
		if nome == "fim da partida":
			texto = _onda(tela).text
			assert_ne(texto, TEXTO_DO_MODO, nome)
		_fora_do_modo(tela, texto, cor, nome)


# --- A bandeira no portão, com a tropa parada em cima e o castelo atrás ---

## De 1920 a 3000, de 20 em 20, na praia: uma tropa de 10 cavalarias (a mais alta) parada no ponto da
## bandeira, no portão. O pano fica acima das cabeças e do número, com pelo menos 60 px fora da caixa
## de toque da tropa; o centro do pano pega a bandeira, o das unidades pega a tropa, e a muralha logo
## abaixo da tropa abre o castelo. A área de toque da bandeira tem pelo menos 120 x 120.
func test_no_portao_cada_toque_pega_o_alvo_certo_de_1920_a_3000() -> void:
	var falhas: Array[String] = []
	for altura in range(1920, 3001, PASSO_DA_VARREDURA):
		var tela := await _montar(altura, true)
		var portao := tela.partida.mapa.portao
		assert_true(tela.partida.bandeira.esta_no_castelo(), "a bandeira começa no portão")
		var tropa := Fabrica.tropa_parada(tela.partida, _unidades(10, Fabrica.cavalaria()), Posicao.no_castelo(portao))
		tela._process(0.0)
		var camera := tela.vista.camera
		var unidades := tela.desenho_de_tropas.area_na_tela(tropa, camera)
		var toque_da_tropa := AlvoDoToque.area_de_toque(unidades)
		var numero: Rect2 = tela.desenho_de_tropas.areas_dos_numeros(camera)[0]
		var pano := ToqueDireto.area_do_pano(tela)
		var toque_da_bandeira := AlvoDoToque.area_de_toque(pano)
		var livre := clampf(toque_da_tropa.position.y, pano.position.y, pano.end.y) - pano.position.y
		if livre < PANO_LIVRE_MINIMO:
			falhas.append("%d: só %.1f px do pano fora da tropa (%s, %s)" % [altura, livre, pano, toque_da_tropa])
		if pano.end.y > numero.position.y or pano.end.y > unidades.position.y:
			falhas.append("%d: o pano (%s) não fica acima do número (%s) e das cabeças" % [altura, pano, numero])
		if toque_da_bandeira.size.x < 120.0 or toque_da_bandeira.size.y < 120.0:
			falhas.append("%d: área de toque da bandeira %s" % [altura, toque_da_bandeira.size])
		tela.tocar_no_mapa(pano.get_center())
		if tela.modo != TelaPartida.Modo.BANDEIRA or tela.tropa_selecionada != 0:
			falhas.append("%d: o centro do pano não pegou a bandeira" % altura)
		tela._paineis.fechar()
		tela.tocar_no_mapa(unidades.get_center())
		if tela.tropa_selecionada != tropa.id or tela.modo != TelaPartida.Modo.NORMAL:
			falhas.append("%d: o centro das unidades não pegou a tropa" % altura)
		tela._selecao.limpar()
		var muralha := Vector2(toque_da_tropa.get_center().x, toque_da_tropa.end.y + 6.0)
		if not tela.vista.castelo_na_tela(muralha) or toque_da_bandeira.has_point(muralha):
			falhas.append("%d: o ponto da muralha %s não serve ao teste" % [altura, muralha])
		tela.tocar_no_mapa(muralha)
		if not tela.get_node("%PainelDoCastelo").visible or tela.tropa_selecionada != 0:
			falhas.append("%d: a muralha abaixo da tropa não abriu o castelo" % altura)
	assert_eq(falhas, [] as Array[String])


## As outras linhas, nas três alturas de referência, com a mesma conta.
func test_no_portao_o_pano_sobra_acima_da_tropa_de_infantaria_e_de_arqueiros() -> void:
	for altura in [1920, 2340, 3000]:
		for ficha: FichaUnidade in [Fabrica.infantaria(), Fabrica.arqueiro()]:
			var tela := await _montar(altura, true)
			var tropa := Fabrica.tropa_parada(tela.partida, _unidades(10, ficha), Posicao.no_castelo(tela.partida.mapa.portao))
			tela._process(0.0)
			var toque_da_tropa := AlvoDoToque.area_de_toque(tela.desenho_de_tropas.area_na_tela(tropa, tela.vista.camera))
			var pano := ToqueDireto.area_do_pano(tela)
			var contexto := "%s em %d" % [FichaUnidade.Linha.find_key(ficha.linha), altura]
			assert_gte(clampf(toque_da_tropa.position.y, pano.position.y, pano.end.y) - pano.position.y, PANO_LIVRE_MINIMO, contexto)
			assert_lte(pano.end.y, tela.desenho_de_tropas.areas_dos_numeros(tela.vista.camera)[0].position.y, contexto + ": acima do número")
			tela.tocar_no_mapa(pano.get_center())
			assert_eq(tela.modo, TelaPartida.Modo.BANDEIRA, contexto)


# --- A etiqueta do castelo ---

func test_a_etiqueta_castelo_fica_no_corpo_do_castelo_e_some_com_o_painel_aberto() -> void:
	var tela := await _montar(1920, true)
	var etiqueta := tela.vista.etiqueta_do_castelo
	assert_eq(etiqueta.text, "Castelo")
	assert_true(etiqueta.visible)
	assert_eq(etiqueta.font_size, DesenhoDeTropas.TAMANHO_DA_FONTE, "no estilo do número das tropas")
	assert_eq(etiqueta.outline_size, DesenhoDeTropas.CONTORNO)
	assert_eq(etiqueta.billboard, BaseMaterial3D.BILLBOARD_ENABLED)
	assert_true(etiqueta.is_visible_in_tree(), "à vista na árvore")
	# A posição: na base da muralha (no portão, recuada para o lado da câmera) e subida pelo offset.
	var portao := tela.partida.mapa.portao
	assert_eq(etiqueta.position, Vector3(portao.x, 0, portao.y + VistaDoMapa.RECUO_DA_MURALHA))
	assert_eq(etiqueta.offset, Vector2(0, VistaDoMapa.ALTURA_DA_ETIQUETA / DesenhoDeTropas.TAMANHO_DO_PIXEL))
	var area := tela.vista.area_da_etiqueta_do_castelo_na_tela()
	var castelo := tela.vista.area_do_castelo_na_tela()
	assert_true(castelo.encloses(area), "dentro da caixa do corpo: tocar nela é tocar no castelo")
	assert_almost_eq(area.get_center().x, tela.vista.na_tela(portao).x, 2.0, "no meio, acima do portão do desenho")
	assert_gt(area.position.y, tela.vista.na_tela(portao).y, "na muralha, abaixo do portão do jogo na tela")
	assert_lt(area.end.y, castelo.end.y - castelo.size.y / 4.0, "e acima da porta do desenho, no quarto de baixo")
	# Não é botão: o toque nela passa para o castelo.
	tela.tocar_no_mapa(area.get_center())
	assert_true(tela.get_node("%PainelDoCastelo").visible, "tocar na etiqueta abre o castelo")
	assert_false(etiqueta.visible, "some com o painel aberto")
	assert_false(etiqueta.is_visible_in_tree())
	tela.get_node("%BotaoFecharCastelo").pressed.emit()
	assert_true(etiqueta.is_visible_in_tree(), "volta ao fechar")
	ToqueDireto.tocar_no_castelo(tela)
	assert_false(etiqueta.is_visible_in_tree(), "some de novo ao abrir pelo toque no corpo")
	tela._paineis.fechar()
	assert_true(etiqueta.is_visible_in_tree(), "volta ao fechar pelo dono")


## De 1920 a 3000: com três tropas de 10 cavalarias paradas no portão e a bandeira lá, realçada (o modo
## ligado, com o disco maior), a etiqueta não cobre tropa, bandeira, rota (com a travessia) nem
## sinalizador.
func test_a_etiqueta_nao_cobre_tropa_bandeira_rota_nem_sinalizador_de_1920_a_3000() -> void:
	var falhas: Array[String] = []
	for altura in range(1920, 3001, PASSO_DA_VARREDURA):
		var tela := await _montar(altura, true)
		var portao := tela.partida.mapa.portao
		var obstaculos := {}
		for _vaga in 3:
			var tropa := Fabrica.tropa_parada(tela.partida, _unidades(10, Fabrica.cavalaria()), Posicao.no_castelo(portao))
			obstaculos["tropa %d" % tropa.id] = tela.desenho_de_tropas.area_na_tela(tropa, tela.vista.camera)
		ToqueDireto.tocar_na_bandeira(tela)
		assert_eq(tela.modo, TelaPartida.Modo.BANDEIRA)
		var camera := tela.vista.camera
		obstaculos["pano"] = DesenhoDaBandeira.area_do_pano_na_tela(portao, camera)
		obstaculos["mastro"] = DesenhoDaBandeira.area_do_mastro_na_tela(portao, camera)
		obstaculos["disco realçado"] = DesenhoDaBandeira.area_do_disco_na_tela(portao, camera, true)
		for sinalizador: Button in tela.get_node("%Sinalizadores").get_children():
			obstaculos[sinalizador.name] = sinalizador.get_global_rect()
		tela._process(0.0)
		var etiqueta := tela.vista.area_da_etiqueta_do_castelo_na_tela()
		if not tela.vista.etiqueta_do_castelo.visible:
			falhas.append("%d: a etiqueta sumiu" % altura)
		for nome in obstaculos:
			if (obstaculos[nome] as Rect2).intersects(etiqueta):
				falhas.append("%d: a etiqueta %s cobre %s %s" % [altura, etiqueta, nome, obstaculos[nome]])
		for rota in tela.partida.mapa.rotas.size():
			for poligono in tela.vista.faixa_da_rota_na_tela(rota):
				if _cruza(poligono, etiqueta):
					falhas.append("%d: a etiqueta cobre a rota %d" % [altura, rota])
					break
	assert_eq(falhas, [] as Array[String])


# --- A bandeira parece tocável ---

func test_a_bandeira_tem_o_disco_na_base_e_fica_realcada_enquanto_o_modo_dura() -> void:
	var tela := await _montar()
	var bandeira := tela.desenho_da_bandeira
	var ponto := DesenhoDaBandeira.ponto_da_bandeira(tela.partida)
	assert_not_null(bandeira.disco, "o disco existe")
	assert_true(bandeira.disco.is_visible_in_tree(), "e está à vista")
	assert_eq(bandeira.disco.get_parent(), bandeira)
	assert_eq(bandeira.disco.position, Vector3(0, DesenhoDaBandeira.Y_DO_DISCO, 0), "no pé do mastro, por cima do marco do portão")
	assert_almost_eq(bandeira.disco.global_position.x, ponto.x, 0.001, "na base da bandeira, no mapa")
	assert_almost_eq(bandeira.disco.global_position.z, ponto.y, 0.001)
	assert_almost_eq(bandeira.raio_do_disco(), DesenhoDaBandeira.RAIO_DO_DISCO, 0.0001, "com o raio esperado")
	assert_true(DesenhoDaBandeira.area_do_disco_na_tela(ponto, tela.vista.camera).has_point(tela.vista.na_tela(ponto)),
			"na tela, o disco envolve o pé")
	assert_false(bandeira.realcada())
	var raio := bandeira.raio_do_disco()
	ToqueDireto.tocar_na_bandeira(tela)
	assert_true(bandeira.realcada())
	assert_gt(bandeira.raio_do_disco(), raio, "o disco cresce")
	tela.modo = TelaPartida.Modo.NORMAL
	assert_false(bandeira.realcada(), "o realce segue o modo, mesmo mudado à força (só em teste)")
	assert_almost_eq(bandeira.raio_do_disco(), raio, 0.0001)


func _cruza(poligono: PackedVector2Array, rect: Rect2) -> bool:
	var retangulo := PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y), rect.end,
			Vector2(rect.position.x, rect.end.y)])
	return not Geometry2D.intersect_polygons(poligono, retangulo).is_empty()
