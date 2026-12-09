extends "res://testes/apoio/base_de_tela.gd"
# Os botões de pausa tática e de velocidade e o que a pausa tática deixa fazer (GDD §3.2, D6 e
# a decisão do pedido #69: só olhar o mapa e tocar em tropas e torres para ver as informações).

const Fabrica := preload("res://testes/apoio/fabrica.gd")
const CENA := preload("res://telas/partida/tela_partida.tscn")
const ALTURAS := [1920, 2340, 2520, 1440]
const PONTO_0 := Vector2(-10, -10)
const NOMES_DO_TEMPO := ["BotaoPausaTatica", "BotaoVelocidade"]

var _vp: SubViewport


## Três rotas, os três sinalizadores antes da 1ª onda, torre da fábrica (preço 300), Ouro e Comida 1000.
func _fase() -> FichaFase:
	var grupos: Array[FichaGrupoDeOnda] = []
	for rota in 3:
		grupos.append(Fabrica.grupo(Fabrica.inimigo(), 2, rota, 0.0, 1.0))
	var ondas: Array[FichaOnda] = [Fabrica.onda(grupos)]
	return Fabrica.fase_com_ondas(ondas, 10.0)


func _montar(altura := 1920) -> TelaPartida:
	_vp = SubViewport.new()
	_vp.size = Vector2i(1080, altura)
	add_child_autofree(_vp)
	var tela: TelaPartida = CENA.instantiate()
	tela.configurar_fase(_fase())
	tela.configurar_cartas(Fabrica.lista([Fabrica.infantaria(), Fabrica.arqueiro(), Fabrica.cavalaria()]))
	_vp.add_child(tela)
	tela.set_process(false)
	await wait_process_frames(2)
	return tela


## Um clique de verdade, entregue pelo viewport (passa pela escolha de quem recebe o toque).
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


func _botao(tela: TelaPartida, nome: String) -> Button:
	return tela.get_node("%" + nome)


func _card(tela: TelaPartida) -> CardDaTorre:
	return tela.get_node("%CardDaTorre")


func _comandos(tela: TelaPartida, nome: StringName) -> Array[Comando]:
	var lista: Array[Comando] = []
	for comando in tela.partida.comandos:
		if comando.nome == nome:
			lista.append(comando)
	return lista


## Compra um preset e põe a tropa parada onde a bandeira está, sem selecionar.
func _tropa_parada(tela: TelaPartida) -> Tropa:
	tela.partida.tropas.mover_bandeira(Vector2(0, -15))
	assert_eq(tela.partida.comprar_preset(0), Recusa.NENHUMA)
	var tropa: Tropa = tela.partida.tropas.em_campo.back()
	tropa.posicao = tropa.ponto_de_defesa.copia()
	tela.partida.tropas.colocar_no_lugar(tropa)
	return tropa


func _tocar_na_tropa(tela: TelaPartida, tropa: Tropa) -> void:
	tela.tocar_no_mapa(tela.desenho_de_tropas.area_na_tela(tropa, tela.vista.camera).get_center())


## Compra um preset, põe a tropa parada onde a bandeira está e seleciona.
func _selecionar_uma_tropa(tela: TelaPartida) -> Tropa:
	var tropa := _tropa_parada(tela)
	_tocar_na_tropa(tela, tropa)
	assert_eq(tela.tropa_selecionada, tropa.id)
	return tropa


func test_os_botoes_nascem_com_pausa_e_1x_e_a_marca_escondida() -> void:
	var tela := await _montar()
	assert_eq(_botao(tela, "BotaoPausaTatica").text, "Pausa")
	assert_eq(_botao(tela, "BotaoVelocidade").text, "1x")
	assert_false(tela.get_node("%MarcaDePausa").visible)
	assert_eq(tela.partida.relogio.pausa, Relogio.Pausa.NENHUMA)


func test_pausa_poe_o_relogio_em_pausa_tatica_e_mostra_a_marca() -> void:
	var tela := await _montar()
	_botao(tela, "BotaoPausaTatica").pressed.emit()
	assert_eq(tela.partida.relogio.pausa, Relogio.Pausa.TATICA)
	assert_eq(_botao(tela, "BotaoPausaTatica").text, "Continuar")
	assert_true(tela.get_node("%MarcaDePausa").visible)
	assert_eq(tela.get_node("%TextoDaMarca").text, "Pausa tática: olhe o mapa, sem dar ordens")


func test_continuar_tira_a_pausa_e_esconde_a_marca() -> void:
	var tela := await _montar()
	_botao(tela, "BotaoPausaTatica").pressed.emit()
	_botao(tela, "BotaoPausaTatica").pressed.emit()
	assert_eq(tela.partida.relogio.pausa, Relogio.Pausa.NENHUMA)
	assert_eq(_botao(tela, "BotaoPausaTatica").text, "Pausa")
	assert_false(tela.get_node("%MarcaDePausa").visible)


func test_em_pausa_tatica_o_tempo_da_partida_nao_anda() -> void:
	var tela := await _montar()
	tela.partida.chamar_primeira_onda()
	_botao(tela, "BotaoPausaTatica").pressed.emit()
	for _i in 60:
		tela._process(1.0 / 60.0)
	assert_eq(tela.partida.relogio.passo, 0)
	_botao(tela, "BotaoPausaTatica").pressed.emit()
	for _i in 60:
		tela._process(1.0 / 60.0)
	assert_eq(tela.partida.relogio.passo, 20)


func test_o_botao_de_velocidade_alterna_1x_e_2x_e_mostra_a_atual() -> void:
	var tela := await _montar()
	_botao(tela, "BotaoVelocidade").pressed.emit()
	assert_eq(tela.partida.relogio.velocidade, 2)
	assert_eq(_botao(tela, "BotaoVelocidade").text, "2x")
	_botao(tela, "BotaoVelocidade").pressed.emit()
	assert_eq(tela.partida.relogio.velocidade, 1)
	assert_eq(_botao(tela, "BotaoVelocidade").text, "1x")


func test_em_2x_sessenta_quadros_rodam_quarenta_passos() -> void:
	var tela := await _montar()
	tela.partida.chamar_primeira_onda()
	_botao(tela, "BotaoVelocidade").pressed.emit()
	for _i in 60:
		tela._process(1.0 / 60.0)
	assert_eq(tela.partida.relogio.passo, 40)


func test_a_velocidade_vale_tambem_em_pausa_tatica_e_volta_ao_continuar() -> void:
	var tela := await _montar()
	_botao(tela, "BotaoVelocidade").pressed.emit()
	_botao(tela, "BotaoPausaTatica").pressed.emit()
	_botao(tela, "BotaoPausaTatica").pressed.emit()
	assert_eq(tela.partida.relogio.velocidade, 2, "pausar e continuar não mexe na velocidade")
	assert_eq(_botao(tela, "BotaoVelocidade").text, "2x")


func test_pausar_fecha_o_painel_do_castelo_e_o_painel_da_onda() -> void:
	var tela := await _montar()
	_botao(tela, "BotaoCastelo").pressed.emit()
	assert_true(tela.get_node("%PainelDoCastelo").visible)
	_botao(tela, "BotaoPausaTatica").pressed.emit()
	assert_false(tela.get_node("%PainelDoCastelo").visible)
	_botao(tela, "BotaoPausaTatica").pressed.emit()
	tela.tocar_sinalizador(0, 1000)
	assert_true(tela.get_node("%PainelDaOnda").visible)
	_botao(tela, "BotaoPausaTatica").pressed.emit()
	assert_false(tela.get_node("%PainelDaOnda").visible)


func test_pausar_no_modo_bandeira_volta_ao_modo_normal() -> void:
	var tela := await _montar()
	_botao(tela, "BotaoBandeira").pressed.emit()
	assert_eq(tela.modo, TelaPartida.Modo.BANDEIRA)
	_botao(tela, "BotaoPausaTatica").pressed.emit()
	assert_eq(tela.modo, TelaPartida.Modo.NORMAL)
	assert_false(tela.get_node("%FaixaDoModo").visible)


func test_o_card_da_torre_fica_aberto_so_para_olhar() -> void:
	var tela := await _montar()
	tela.tocar_no_mapa(tela.vista.na_tela(PONTO_0))
	assert_false(_botao(tela, "BotaoComprarTorre").disabled)
	_botao(tela, "BotaoPausaTatica").pressed.emit()
	assert_true(_card(tela).visible)
	assert_true(_botao(tela, "BotaoComprarTorre").disabled)
	assert_eq(tela.get_node("%MotivoDoCard").text, "Em pausa tática")
	_botao(tela, "BotaoPausaTatica").pressed.emit()
	assert_false(_botao(tela, "BotaoComprarTorre").disabled, "com Ouro, volta a ligar")
	assert_eq(tela.get_node("%MotivoDoCard").text, "")


func test_com_o_card_aberto_o_menu_continua_ao_alcance_e_a_pausa_pelo_relogio_vale() -> void:
	# A barra de ações some com o card aberto; a pausa feita por outro caminho (o menu) já
	# deixa o card em modo de olhar no quadro seguinte.
	var tela := await _montar()
	tela.tocar_no_mapa(tela.vista.na_tela(PONTO_0))
	tela.partida.relogio.pausar_tatica()
	tela._process(0.0)
	assert_true(_botao(tela, "BotaoComprarTorre").disabled)
	assert_eq(tela.get_node("%MotivoDoCard").text, "Em pausa tática")
	assert_true(tela.get_node("%MarcaDePausa").visible)


func test_em_pausa_tatica_tocar_na_tropa_seleciona_e_mostra_a_composicao_e_o_raio() -> void:
	var tela := await _montar()
	var tropa := _tropa_parada(tela)
	_botao(tela, "BotaoPausaTatica").pressed.emit()
	_tocar_na_tropa(tela, tropa)
	tela._process(0.0)
	assert_eq(tela.tropa_selecionada, tropa.id)
	assert_true(tela.get_node("%TextoDaSelecao").visible)
	assert_true(tela.get_node("%TextoDaSelecao").text.begins_with("Tropa %d" % tropa.id))
	assert_true(tela.desenho_da_selecao.raio_visivel())


func test_em_pausa_tatica_tocar_na_torre_abre_o_card_desligado_e_comprar_a_forca_nao_constroi() -> void:
	var tela := await _montar()
	_botao(tela, "BotaoPausaTatica").pressed.emit()
	tela.tocar_no_mapa(tela.vista.na_tela(PONTO_0))
	assert_true(_card(tela).visible)
	assert_true(_botao(tela, "BotaoComprarTorre").disabled)
	assert_eq(tela.get_node("%MotivoDoCard").text, "Em pausa tática")
	_botao(tela, "BotaoComprarTorre").pressed.emit()
	assert_eq(tela.partida.torres.construidas.size(), 0)
	assert_eq(_comandos(tela, &"construir_torre").size(), 0)


func test_em_pausa_tatica_comprar_a_forca_nao_evolui_uma_torre_construida() -> void:
	var tela := await _montar()
	assert_eq(tela.partida.construir_torre(0), Recusa.NENHUMA)
	var ouro := tela.partida.economia.ouro
	_botao(tela, "BotaoPausaTatica").pressed.emit()
	tela.tocar_no_mapa(tela.vista.na_tela(tela.partida.mapa.pontos_de_torre[0]))
	assert_true(_card(tela).visible)
	assert_true(_botao(tela, "BotaoComprarTorre").disabled)
	_botao(tela, "BotaoComprarTorre").pressed.emit()
	assert_eq(tela.partida.torres.no_ponto(0).nivel, 0)
	assert_eq(tela.partida.economia.ouro, ouro)


func test_em_pausa_tatica_o_toque_no_castelo_nao_abre_o_painel() -> void:
	var tela := await _montar()
	_botao(tela, "BotaoPausaTatica").pressed.emit()
	tela.tocar_no_mapa(tela.vista.na_tela(tela.partida.mapa.portao))
	assert_false(tela.get_node("%PainelDoCastelo").visible)
	_botao(tela, "BotaoCastelo").pressed.emit()
	assert_false(tela.get_node("%PainelDoCastelo").visible, "nem pelo botão da barra")


func test_em_pausa_tatica_o_toque_no_sinalizador_nao_abre_o_painel_da_onda_nem_chama_a_onda() -> void:
	var tela := await _montar()
	_botao(tela, "BotaoPausaTatica").pressed.emit()
	tela.tocar_sinalizador(0, 1000)
	tela.tocar_sinalizador(0, 1100)
	assert_false(tela.get_node("%PainelDaOnda").visible)
	assert_false(tela.partida.ondas.ja_comecou())


func test_em_pausa_tatica_o_botao_bandeira_nao_entra_no_modo_bandeira() -> void:
	var tela := await _montar()
	_botao(tela, "BotaoPausaTatica").pressed.emit()
	_botao(tela, "BotaoBandeira").pressed.emit()
	assert_eq(tela.modo, TelaPartida.Modo.NORMAL)


func test_em_pausa_tatica_o_toque_no_chao_com_tropa_selecionada_nao_gera_comando() -> void:
	var tela := await _montar()
	var tropa := _selecionar_uma_tropa(tela)
	_botao(tela, "BotaoPausaTatica").pressed.emit()
	assert_eq(tela.tropa_selecionada, tropa.id, "pausar não solta a seleção")
	tela.tocar_no_mapa(tela.vista.na_tela(Vector2(0, 5)))
	assert_eq(_comandos(tela, &"mover_tropa").size(), 0)
	assert_eq(tela.tropa_selecionada, tropa.id, "a seleção continua")


func test_depois_de_continuar_a_ordem_para_a_tropa_volta_a_valer() -> void:
	var tela := await _montar()
	var tropa := _selecionar_uma_tropa(tela)
	_botao(tela, "BotaoPausaTatica").pressed.emit()
	_botao(tela, "BotaoPausaTatica").pressed.emit()
	tela.tocar_no_mapa(tela.vista.na_tela(Vector2(0, 5)))
	assert_eq(_comandos(tela, &"mover_tropa").size(), 1)
	assert_eq(tela.partida.tropas.por_id(tropa.id).id, tropa.id)


## #199: Pausa e velocidade ficam na segunda linha da barra do topo, à direita, ao lado do texto da
## onda; Bandeira e Castelo continuam no canto de baixo, no grupo dos comandos.
func test_pausa_e_velocidade_ficam_na_segunda_linha_da_barra_do_topo_a_direita() -> void:
	for altura in ALTURAS:
		var tela := await _montar(altura)
		var barra: BarraDoTopo = tela.get_node("%BarraDoTopo")
		var menu: Rect2 = _botao(tela, "BotaoMenu").get_global_rect()
		var onda: Rect2 = tela.get_node("%Onda").get_global_rect()
		var ocupados: Array[Rect2] = [menu, onda]
		for nome in ["%Vidas", "%Comida", "%Ouro"]:
			ocupados.append(tela.get_node(nome).get_global_rect())
		for nome in NOMES_DO_TEMPO:
			var botao := _botao(tela, nome)
			var rect := botao.get_global_rect()
			assert_true(barra.is_ancestor_of(botao), "%s é da barra do topo" % nome)
			assert_true(botao.is_visible_in_tree(), "%s visível em %d" % [nome, altura])
			assert_gte(rect.size.x, 120.0, "%s largo em %d" % [nome, altura])
			assert_gte(rect.size.y, 120.0, "%s alto em %d" % [nome, altura])
			assert_true(Rect2(0, 0, 1080, altura).encloses(rect), "%s dentro da tela em %d (%s)" % [nome, altura, rect])
			assert_true(barra.get_global_rect().grow(1.0).encloses(rect), "%s dentro da barra em %d" % [nome, altura])
			assert_gte(rect.position.y, menu.end.y, "%s na segunda linha, abaixo do Menu, em %d" % [nome, altura])
			assert_gt(rect.position.x, 540.0, "%s à direita em %d" % [nome, altura])
			for outro in ocupados:
				assert_false(rect.intersects(outro), "%s cruza %s em %d" % [nome, outro, altura])
		assert_lt(_botao(tela, "BotaoPausaTatica").get_global_rect().end.x,
				_botao(tela, "BotaoVelocidade").get_global_rect().position.x, "lado a lado, Pausa primeiro")
		assert_almost_eq(_botao(tela, "BotaoVelocidade").get_global_rect().end.x, 1080.0 - BarraDoTopo.MARGEM_LATERAL, 1.0,
				"encostado na margem da direita em %d" % altura)


func test_a_barra_de_acoes_fica_so_com_bandeira_e_castelo_fora_do_portao_e_dos_pontos_de_torre() -> void:
	for altura in ALTURAS:
		var tela := await _montar(altura)
		var acoes: BarraDeAcoes = tela.get_node("%BarraDeAcoes")
		for nome in NOMES_DO_TEMPO:
			assert_false(acoes.is_ancestor_of(_botao(tela, nome)), "%s saiu da barra de ações" % nome)
		var grupos: Array[Rect2] = acoes.retangulos()
		for nome in ["BotaoBandeira", "BotaoCastelo"]:
			var rect := _botao(tela, nome).get_global_rect()
			assert_gte(rect.size.y, 120.0, "%s alto o bastante em %d" % [nome, altura])
			assert_gte(rect.size.x, 120.0)
			var no_grupo := false
			for grupo in grupos:
				no_grupo = no_grupo or grupo.encloses(rect)
			assert_true(no_grupo, "%s dentro do grupo em %d" % [nome, altura])
		for grupo in grupos:
			assert_true(Rect2(0, 0, 1080, altura).encloses(grupo), "dentro da tela em %d (%s)" % [altura, grupo])
			assert_false(grupo.intersects(tela.get_node("%BarraDoTopo").get_global_rect()), "barra do topo em %d" % altura)
		# Nenhum botão cobre o que o jogador precisa tocar: o portão do castelo e os pontos de torre.
		var alvos: Array[Vector2] = [tela.vista.na_tela(tela.partida.mapa.portao)]
		for ponto in tela.partida.mapa.pontos_de_torre:
			alvos.append(tela.vista.na_tela(ponto))
		for alvo in alvos:
			for nome in ["BotaoBandeira", "BotaoCastelo"]:
				assert_false(_botao(tela, nome).get_global_rect().has_point(alvo), "%s cobre %s em %d" % [nome, alvo, altura])


## Os textos que a linha da onda mostra, montados pela própria `BarraDoTopo.texto_da_onda`: o convite
## antes da primeira onda; onda 10 de 10 com 120 s; o maior que a praia produz (a penúltima onda, com a
## espera inteira pela última); a última, sem próxima. Nenhum precisa de terceira linha.
func test_todo_texto_da_linha_da_onda_cabe_sem_corte_ao_lado_dos_botoes() -> void:
	var praia := Catalogo.fase(&"praia_de_troia")
	var total := praia.ondas.size()
	var textos := [BarraDoTopo.texto_da_onda(false, 0, total, -1), BarraDoTopo.texto_da_onda(true, 10, 10, 120),
			BarraDoTopo.texto_da_onda(true, total - 1, total, ceili(praia.espera_entre_ondas)),
			BarraDoTopo.texto_da_onda(true, total, total, -1)]
	for altura in [1440, 1920]:
		var tela := await _montar(altura)
		var onda: Label = tela.get_node("%Onda")
		var antes: Array[Rect2] = []
		for nome in NOMES_DO_TEMPO:
			antes.append(_botao(tela, nome).get_global_rect())
		var barra_antes: Rect2 = tela.get_node("%BarraDoTopo").get_global_rect()
		for texto in textos:
			onda.text = texto
			await wait_process_frames(2)
			assert_lte(onda.get_line_count(), 2, "no máximo duas linhas: '%s' em %d" % [texto, altura])
			assert_eq(onda.get_visible_line_count(), onda.get_line_count(), "nenhuma linha escondida: '%s' em %d" % [texto, altura])
			assert_lte(onda.get_minimum_size().y, onda.size.y + 0.5, "cabe na altura: '%s' em %d" % [texto, altura])
			assert_eq(onda.text_overrun_behavior, TextServer.OVERRUN_NO_TRIMMING, "sem reticências")
			var rect := onda.get_global_rect()
			for i in NOMES_DO_TEMPO.size():
				var botao := _botao(tela, NOMES_DO_TEMPO[i]).get_global_rect()
				assert_eq(botao, antes[i], "%s não sai do lugar com '%s' em %d" % [NOMES_DO_TEMPO[i], texto, altura])
				assert_false(rect.intersects(botao), "o texto '%s' não entra no botão em %d" % [texto, altura])
			assert_gte(rect.position.x, BarraDoTopo.MARGEM_LATERAL - 0.5, "dentro da margem: '%s'" % texto)
			assert_true(_cabe_na_largura(onda), "'%s' cabe na largura em %d" % [texto, altura])
			assert_eq(tela.get_node("%BarraDoTopo").get_global_rect(), barra_antes, "a barra não muda de altura com '%s'" % texto)


## A quebra automática nunca corta uma palavra ao meio: o texto cabe na largura do rótulo se cabe
## inteiro numa linha ou se cada palavra cabe (aí ele quebra entre palavras).
func _cabe_na_largura(rotulo: Label) -> bool:
	var fonte := rotulo.get_theme_font("font")
	var tamanho := rotulo.get_theme_font_size("font_size")
	var largura := rotulo.size.x + 0.5
	if fonte.get_string_size(rotulo.text, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho).x <= largura:
		return true
	if rotulo.autowrap_mode == TextServer.AUTOWRAP_OFF:
		return false
	for palavra in rotulo.text.split(" "):
		if fonte.get_string_size(palavra, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho).x > largura:
			return false
	return true


func test_com_o_castelo_ou_o_card_abertos_pausa_e_velocidade_continuam_visiveis_e_funcionam() -> void:
	for qual in ["castelo", "card"]:
		var tela := await _montar()
		if qual == "castelo":
			_botao(tela, "BotaoCastelo").pressed.emit()
			assert_true(tela.get_node("%PainelDoCastelo").visible)
		else:
			tela.tocar_no_mapa(tela.vista.na_tela(PONTO_0))
			assert_true(_card(tela).visible)
		await wait_process_frames(1)
		for nome in ["BotaoBandeira", "BotaoCastelo"]:
			assert_false(_botao(tela, nome).is_visible_in_tree(), "%s some com o %s aberto" % [nome, qual])
		for nome in NOMES_DO_TEMPO:
			assert_true(_botao(tela, nome).is_visible_in_tree(), "%s visível com o %s aberto" % [nome, qual])
		await _clicar(_botao(tela, "BotaoVelocidade").get_global_rect().get_center())
		assert_eq(tela.partida.relogio.velocidade, 2, "a velocidade muda com o %s aberto" % qual)
		await _clicar(_botao(tela, "BotaoPausaTatica").get_global_rect().get_center())
		assert_eq(tela.partida.relogio.pausa, Relogio.Pausa.TATICA, "a pausa liga com o %s aberto" % qual)
		assert_eq(_botao(tela, "BotaoPausaTatica").text, "Continuar")


func test_o_toque_em_pausa_ou_na_velocidade_nao_chega_ao_mapa() -> void:
	# No modo bandeira: o toque nos botões não move a bandeira.
	var tela := await _montar()
	_botao(tela, "BotaoBandeira").pressed.emit()
	await _clicar(_botao(tela, "BotaoVelocidade").get_global_rect().get_center())
	assert_eq(_comandos(tela, &"mover_bandeira").size(), 0, "a bandeira não se move")
	assert_eq(tela.partida.relogio.velocidade, 2)
	# Sem tropa selecionada: o toque nos botões não seleciona; com tropa, não manda nem solta.
	var com_tropa := await _montar()
	var tropa := _tropa_parada(com_tropa)
	await _clicar(_botao(com_tropa, "BotaoVelocidade").get_global_rect().get_center())
	assert_eq(com_tropa.tropa_selecionada, 0, "nenhuma tropa selecionada pelo toque no botão")
	_tocar_na_tropa(com_tropa, tropa)
	assert_eq(com_tropa.tropa_selecionada, tropa.id)
	for nome in NOMES_DO_TEMPO:
		await _clicar(_botao(com_tropa, nome).get_global_rect().get_center())
	assert_eq(_comandos(com_tropa, &"mover_tropa").size(), 0, "nenhuma ordem para a tropa")
	assert_eq(com_tropa.tropa_selecionada, tropa.id, "a seleção continua")
	assert_eq(com_tropa.partida.relogio.pausa, Relogio.Pausa.TATICA, "o toque chegou ao botão de pausa")


func test_os_textos_de_pausa_e_velocidade_so_sao_refeitos_quando_mudam() -> void:
	var tela := await _montar()
	tela._process(0.0)
	var barra: BarraDoTopo = tela.get_node("%BarraDoTopo")
	var antes := barra.textos_do_tempo_refeitos
	for _i in 30:
		tela._process(1.0 / 60.0)
	assert_eq(barra.textos_do_tempo_refeitos, antes, "sem mudança, nenhum texto refeito")
	_botao(tela, "BotaoVelocidade").pressed.emit()
	assert_eq(barra.textos_do_tempo_refeitos, antes + 1)
	for _i in 30:
		tela._process(1.0 / 60.0)
	assert_eq(barra.textos_do_tempo_refeitos, antes + 1)


## #199: os 96 px de baixo agora são mapa; a marca vira uma faixa logo abaixo da barra do topo, na
## largura da tela, por cima do mar, e não recebe toque (o toque passa para o mapa, como antes).
func test_a_marca_de_pausa_fica_logo_abaixo_da_barra_do_topo_na_largura_da_tela_sem_receber_toque() -> void:
	for altura in ALTURAS:
		var tela := await _montar(altura)
		_botao(tela, "BotaoPausaTatica").pressed.emit()
		await wait_process_frames(2)
		var no_da_marca: PanelContainer = tela.get_node("%MarcaDePausa")
		assert_true(no_da_marca.is_visible_in_tree(), "visível com a pausa ligada em %d" % altura)
		var marca := no_da_marca.get_global_rect()
		var barra: Rect2 = tela.get_node("%BarraDoTopo").get_global_rect()
		assert_almost_eq(marca.position.y, barra.end.y, 0.5, "logo abaixo da barra em %d (%s)" % [altura, marca])
		assert_false(marca.intersects(barra), "não cobre a barra em %d" % altura)
		assert_eq(marca.position.x, 0.0, "da borda esquerda em %d" % altura)
		assert_eq(marca.size.x, 1080.0, "na largura da tela em %d" % altura)
		assert_gt(marca.size.y, 0.0)
		assert_lte(marca.end.y, float(altura - PecasDePainel.MARGEM_DE_BAIXO), "fora dos 96 px de baixo em %d" % altura)
		assert_eq(no_da_marca.mouse_filter, Control.MOUSE_FILTER_IGNORE, "a marca não recebe toque")
		assert_eq(tela.get_node("%TextoDaMarca").mouse_filter, Control.MOUSE_FILTER_IGNORE, "nem o texto dela")


func test_a_marca_de_pausa_acompanha_a_barra_quando_a_janela_muda_de_tamanho() -> void:
	var tela := await _montar(1920)
	_botao(tela, "BotaoPausaTatica").pressed.emit()
	for altura in [2340, 1440, 1920]:
		_vp.size = Vector2i(1080, altura)
		await wait_process_frames(3)
		var marca: Rect2 = tela.get_node("%MarcaDePausa").get_global_rect()
		var barra: Rect2 = tela.get_node("%BarraDoTopo").get_global_rect()
		assert_almost_eq(marca.position.y, barra.end.y, 0.5, "logo abaixo da barra em %d" % altura)
		assert_eq(marca.size.x, 1080.0, "na largura da tela em %d" % altura)
		assert_lte(marca.end.y, float(altura - PecasDePainel.MARGEM_DE_BAIXO), "fora dos 96 px de baixo em %d" % altura)


func test_com_o_texto_continuar_pausa_e_velocidade_nao_mudam_de_lugar_nem_de_tamanho() -> void:
	for altura in ALTURAS:
		var tela := await _montar(altura)
		var antes: Array[Rect2] = []
		for nome in NOMES_DO_TEMPO:
			antes.append(_botao(tela, nome).get_global_rect())
		_botao(tela, "BotaoPausaTatica").pressed.emit()
		await wait_process_frames(2)
		var pausa := _botao(tela, "BotaoPausaTatica")
		assert_eq(pausa.text, "Continuar")
		assert_lte(pausa.get_minimum_size().x, pausa.size.x, "o texto cabe sem alargar o botão em %d" % altura)
		for i in NOMES_DO_TEMPO.size():
			assert_eq(_botao(tela, NOMES_DO_TEMPO[i]).get_global_rect(), antes[i], "%s no mesmo lugar em %d" % [NOMES_DO_TEMPO[i], altura])
