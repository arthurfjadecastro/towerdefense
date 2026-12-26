extends "res://testes/apoio/base_de_tela.gd"
# Os botões de pausa tática e de velocidade e o que a pausa tática deixa fazer (GDD §3.2, D6 e
# a decisão do pedido #69: só olhar o mapa e tocar em tropas e torres para ver as informações).

const Fabrica := preload("res://testes/apoio/fabrica.gd")
const TropaNoPonto := preload("res://testes/apoio/tropa_no_ponto.gd")
const ToqueDireto := preload("res://testes/apoio/toque_direto.gd")
const CENA := preload("res://telas/partida/tela_partida.tscn")
const ALTURAS := [1920, 2340, 2520, 1440]
const PONTO_0 := Vector2(-10, -10)
const NOMES_DO_TEMPO := ["BotaoPausaTatica", "BotaoVelocidade"]
const TEXTO_DA_MARCA := "Pausa tática: olhe o mapa, sem dar ordens"

var _vp: SubViewport


## Três rotas, os três sinalizadores antes da 1ª onda, torre da fábrica (preço 300), Ouro e Comida 1000.
func _fase() -> FichaFase:
	var grupos: Array[FichaGrupoDeOnda] = []
	for rota in 3:
		grupos.append(Fabrica.grupo(Fabrica.inimigo(), 2, rota))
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


func _onda(tela: TelaPartida) -> Label:
	return tela.get_node("%Onda")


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


## Compra um preset e põe a tropa parada na rota 0, s = 10, sem selecionar.
func _tropa_parada(tela: TelaPartida) -> Tropa:
	assert_eq(tela.partida.comprar_preset(0), Recusa.NENHUMA)
	var tropa := TropaNoPonto.parar_no_ponto(tela.partida, tela.partida.tropas.em_campo.back(), Vector2(0, -15))
	return tropa


func _tocar_na_tropa(tela: TelaPartida, tropa: Tropa) -> void:
	tela.tocar_no_mapa(tela.desenho_de_tropas.area_na_tela(tropa, tela.vista.camera).get_center())


## Compra um preset, põe a tropa parada na rota 0, s = 10 e seleciona.
func _selecionar_uma_tropa(tela: TelaPartida) -> Tropa:
	var tropa := _tropa_parada(tela)
	_tocar_na_tropa(tela, tropa)
	assert_eq(tela.tropa_selecionada, tropa.id)
	return tropa


func test_os_botoes_nascem_com_pausa_e_1x_e_a_marca_escondida() -> void:
	var tela := await _montar()
	assert_eq((_botao(tela, "BotaoPausaTatica") as BotaoDeFigura).figura, BotaoDeFigura.Figura.PAUSA)
	assert_eq(_botao(tela, "BotaoVelocidade").text, "1x")
	assert_eq(_onda(tela).text, "Toque no sinalizador para começar", "a linha da onda mostra a onda")
	assert_eq(tela.partida.relogio.pausa, Relogio.Pausa.NENHUMA)


func test_pausa_poe_o_relogio_em_pausa_tatica_e_mostra_a_marca() -> void:
	var tela := await _montar()
	_botao(tela, "BotaoPausaTatica").pressed.emit()
	assert_eq(tela.partida.relogio.pausa, Relogio.Pausa.TATICA)
	assert_eq((_botao(tela, "BotaoPausaTatica") as BotaoDeFigura).figura, BotaoDeFigura.Figura.CONTINUAR)
	assert_eq(_onda(tela).text, TEXTO_DA_MARCA, "a marca mora na linha da onda (#199)")


func test_continuar_tira_a_pausa_e_esconde_a_marca() -> void:
	var tela := await _montar()
	_botao(tela, "BotaoPausaTatica").pressed.emit()
	_botao(tela, "BotaoPausaTatica").pressed.emit()
	assert_eq(tela.partida.relogio.pausa, Relogio.Pausa.NENHUMA)
	assert_eq((_botao(tela, "BotaoPausaTatica") as BotaoDeFigura).figura, BotaoDeFigura.Figura.PAUSA)
	assert_eq(_onda(tela).text, "Toque no sinalizador para começar", "a linha volta ao texto da onda")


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
	ToqueDireto.tocar_no_castelo(tela)
	assert_true(tela.get_node("%PainelDoCastelo").visible)
	_botao(tela, "BotaoPausaTatica").pressed.emit()
	assert_false(tela.get_node("%PainelDoCastelo").visible)
	_botao(tela, "BotaoPausaTatica").pressed.emit()
	tela.tocar_sinalizador(0, 1000)
	assert_true(tela.get_node("%PainelDaOnda").visible)
	_botao(tela, "BotaoPausaTatica").pressed.emit()
	assert_false(tela.get_node("%PainelDaOnda").visible)


## #206: o tracejado da rota vive com o painel da onda; a pausa tática fecha o painel e o leva junto.
func test_a_pausa_tatica_esconde_o_tracejado() -> void:
	var tela := await _montar()
	tela.tocar_sinalizador(1, 1000)
	assert_eq(tela.desenho_da_rota_da_onda.rota_mostrada(), 1)
	assert_gt(tela.desenho_da_rota_da_onda.tracos_visiveis(), 0)
	_botao(tela, "BotaoPausaTatica").pressed.emit()
	assert_false(tela.get_node("%PainelDaOnda").visible)
	assert_eq(tela.desenho_da_rota_da_onda.rota_mostrada(), -1)
	assert_eq(tela.desenho_da_rota_da_onda.tracos_visiveis(), 0)
	tela.tocar_sinalizador(1, 3000)
	assert_eq(tela.desenho_da_rota_da_onda.rota_mostrada(), -1, "na pausa, o toque no sinalizador não traceja")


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


## #200: "tocar fora fecha" não é ordem e vale na pausa: o card que a pausa deixou aberto e a tropa
## selecionada fecham com o toque no vazio; o toque na rota continua sem ordem.
func test_em_pausa_tatica_o_toque_no_vazio_fecha_o_card_e_a_selecao() -> void:
	var tela := await _montar()
	var tropa := _tropa_parada(tela)
	tela.tocar_no_mapa(tela.vista.na_tela(PONTO_0))
	_botao(tela, "BotaoPausaTatica").pressed.emit()
	assert_true(_card(tela).visible, "a pausa não fecha o card")
	tela.tocar_no_mapa(tela.vista.na_tela(Vector2(-15, -15)))
	assert_false(_card(tela).visible, "o vazio fecha o card")
	_tocar_na_tropa(tela, tropa)
	assert_eq(tela.tropa_selecionada, tropa.id)
	tela.tocar_no_mapa(tela.vista.na_tela(Vector2(-15, 0)))
	assert_eq(_comandos(tela, &"mover_tropa").size(), 0, "na rota, nenhuma ordem")
	assert_eq(tela.tropa_selecionada, tropa.id, "e a seleção fica")
	tela.tocar_no_mapa(tela.vista.na_tela(Vector2(-15, -15)))
	assert_eq(tela.tropa_selecionada, 0, "o vazio fecha a seleção")
	assert_eq(_comandos(tela, &"mover_tropa").size(), 0)


func test_com_o_card_aberto_o_menu_continua_ao_alcance_e_a_pausa_pelo_relogio_vale() -> void:
	# A pausa feita por outro caminho (o menu) já deixa o card em modo de olhar no quadro seguinte.
	var tela := await _montar()
	tela.tocar_no_mapa(tela.vista.na_tela(PONTO_0))
	tela.partida.relogio.pausar_tatica()
	tela._process(0.0)
	assert_true(_botao(tela, "BotaoComprarTorre").disabled)
	assert_eq(tela.get_node("%MotivoDoCard").text, "Em pausa tática")
	assert_eq(_onda(tela).text, TEXTO_DA_MARCA)


func test_em_pausa_tatica_tocar_na_tropa_seleciona_e_mostra_a_composicao_e_o_raio() -> void:
	var tela := await _montar()
	var tropa := _tropa_parada(tela)
	_botao(tela, "BotaoPausaTatica").pressed.emit()
	_tocar_na_tropa(tela, tropa)
	tela._process(0.0)
	assert_eq(tela.tropa_selecionada, tropa.id)
	assert_string_starts_with(tela.get_node("%PainelDeInformacao").descricao(), "Sua tropa")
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
	# Desde 20/12/2026 (pedido do John) a torre construída abre o balão, não o card.
	assert_true((tela.get_node("%BalaoDaTorre") as Control).visible)
	assert_true(_botao(tela, "BotaoEvoluirTorre").disabled)
	assert_eq(tela.get_node("%MotivoDoBalao").text, "Em pausa tática")
	_botao(tela, "BotaoEvoluirTorre").pressed.emit()
	assert_eq(tela.partida.torres.no_ponto(0).nivel, 0)
	assert_eq(tela.partida.economia.ouro, ouro)


func test_em_pausa_tatica_o_toque_no_castelo_nao_abre_o_painel() -> void:
	var tela := await _montar()
	_botao(tela, "BotaoPausaTatica").pressed.emit()
	tela.tocar_no_mapa(tela.vista.na_tela(tela.partida.mapa.portao))
	assert_false(tela.get_node("%PainelDoCastelo").visible)
	ToqueDireto.tocar_no_castelo(tela)
	assert_false(tela.get_node("%PainelDoCastelo").visible, "nem pela base do corpo")


## #225: fora da pausa, o corpo do castelo com tropa selecionada tira a seleção e abre o painel; na pausa
## tática não abre, e a seleção fica (é olhar, não ordem).
func test_em_pausa_tatica_com_tropa_selecionada_o_toque_no_castelo_nao_abre_e_a_selecao_fica() -> void:
	var tela := await _montar()
	var tropa := _selecionar_uma_tropa(tela)
	_botao(tela, "BotaoPausaTatica").pressed.emit()
	var comandos := tela.partida.comandos.size()
	ToqueDireto.tocar_no_castelo(tela)
	assert_false(tela.get_node("%PainelDoCastelo").visible, "o painel não abre")
	assert_eq(tela.tropa_selecionada, tropa.id, "a seleção fica")
	assert_eq(tela.partida.comandos.size(), comandos, "nenhum comando")


func test_em_pausa_tatica_o_toque_no_sinalizador_nao_abre_o_painel_da_onda_nem_chama_a_onda() -> void:
	var tela := await _montar()
	_botao(tela, "BotaoPausaTatica").pressed.emit()
	tela.tocar_sinalizador(0, 1000)
	tela.tocar_sinalizador(0, 1100)
	assert_false(tela.get_node("%PainelDaOnda").visible)
	assert_false(tela.partida.ondas.ja_comecou())


## O chão da área do castelo fora do corpo dele (o corpo, com tropa selecionada, abre o painel desde o
## #225; antes, o toque em (0, 5), no corpo, era ordem para o portão).
const CHAO_DO_CASTELO := Vector2(-2.4, -4.3)


func test_em_pausa_tatica_o_toque_no_chao_com_tropa_selecionada_nao_gera_comando() -> void:
	var tela := await _montar()
	var tropa := _selecionar_uma_tropa(tela)
	_botao(tela, "BotaoPausaTatica").pressed.emit()
	assert_eq(tela.tropa_selecionada, tropa.id, "pausar não solta a seleção")
	tela.tocar_no_mapa(tela.vista.na_tela(CHAO_DO_CASTELO))
	assert_eq(_comandos(tela, &"mover_tropa").size(), 0)
	assert_eq(tela.tropa_selecionada, tropa.id, "a seleção continua")


func test_depois_de_continuar_a_ordem_para_a_tropa_volta_a_valer() -> void:
	var tela := await _montar()
	var tropa := _selecionar_uma_tropa(tela)
	_botao(tela, "BotaoPausaTatica").pressed.emit()
	_botao(tela, "BotaoPausaTatica").pressed.emit()
	tela.tocar_no_mapa(tela.vista.na_tela(CHAO_DO_CASTELO))
	assert_eq(_comandos(tela, &"mover_tropa").size(), 1)
	assert_eq(tela.partida.tropas.por_id(tropa.id).id, tropa.id)


## #199: Pausa e velocidade ficam na segunda linha da barra do topo, à direita, ao lado do texto da
## onda. Mudou em 26/12/2026, pedido do John (barra do topo num quadro só): antes o Menu na linha de cima,
## depois na mesma linha, no fim dela.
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
			assert_eq(rect.position.y, menu.position.y, "%s na linha do Menu em %d" % [nome, altura])
			assert_gt(rect.position.y, tela.get_node("%Comida").get_global_rect().end.y, "abaixo dos recursos")
			assert_gt(rect.position.x, 540.0, "%s à direita em %d" % [nome, altura])
			for outro in ocupados:
				assert_false(rect.intersects(outro), "%s cruza %s em %d" % [nome, outro, altura])
		assert_lt(_botao(tela, "BotaoPausaTatica").get_global_rect().end.x,
				_botao(tela, "BotaoVelocidade").get_global_rect().position.x, "lado a lado, Pausa primeiro")
		assert_lt(_botao(tela, "BotaoVelocidade").get_global_rect().end.x, menu.position.x, "o Menu no fim")
		assert_almost_eq(menu.end.x, 1080.0 - BarraDoTopo.MARGEM_LATERAL - BarraDoTopo.MARGEM_DO_QUADRO, 1.0,
				"encostado na borda do quadro em %d" % altura)


## Tudo o que a caixa da onda mostra, montado pela própria `BarraDoTopo`: o convite antes da primeira onda, a
## onda com a contagem (a do chefe é a mais larga) e a última, sem próxima. Nada é cortado nem muda a barra.
func test_todo_texto_da_caixa_da_onda_cabe_sem_corte_ao_lado_dos_botoes() -> void:
	var praia := Catalogo.fase(&"praia_de_troia")
	var total := praia.ondas.size()
	var espera := ceili(praia.espera_entre_ondas)
	var casos := [[BarraDoTopo.texto_da_onda(false, 0, total), -1, ""],
			[BarraDoTopo.texto_da_onda(true, total - 1, total), espera, "Aquiles"],
			[BarraDoTopo.texto_da_onda(true, total, total), 120, ""],
			[BarraDoTopo.texto_da_onda(true, total, total), -1, ""]]
	for altura in [1440, 1920]:
		var tela := await _montar(altura)
		var onda: Label = tela.get_node("%Onda")
		var antes: Array[Rect2] = []
		for nome in NOMES_DO_TEMPO:
			antes.append(_botao(tela, nome).get_global_rect())
		var barra_antes: Rect2 = tela.get_node("%BarraDoTopo").get_global_rect()
		var barra: BarraDoTopo = tela.get_node("%BarraDoTopo")
		for caso: Array in casos:
			var texto: String = caso[0]
			barra._texto_da_onda = texto
			barra._onda_comecou = 0 if caso == casos[0] else 1
			barra._com_contagem = caso[1] >= 0
			barra._mostrar_o_tempo(caso[1], caso[2])
			barra._mostrar_a_onda()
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
			ToqueDireto.tocar_no_castelo(tela)
			assert_true(tela.get_node("%PainelDoCastelo").visible)
		else:
			tela.tocar_no_mapa(tela.vista.na_tela(PONTO_0))
			assert_true(_card(tela).visible)
		await wait_process_frames(1)
		for nome in NOMES_DO_TEMPO:
			assert_true(_botao(tela, nome).is_visible_in_tree(), "%s visível com o %s aberto" % [nome, qual])
		await _clicar(_botao(tela, "BotaoVelocidade").get_global_rect().get_center())
		assert_eq(tela.partida.relogio.velocidade, 2, "a velocidade muda com o %s aberto" % qual)
		await _clicar(_botao(tela, "BotaoPausaTatica").get_global_rect().get_center())
		assert_eq(tela.partida.relogio.pausa, Relogio.Pausa.TATICA, "a pausa liga com o %s aberto" % qual)
		assert_eq((_botao(tela, "BotaoPausaTatica") as BotaoDeFigura).figura, BotaoDeFigura.Figura.CONTINUAR)


func test_o_toque_em_pausa_ou_na_velocidade_nao_chega_ao_mapa() -> void:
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


## #199: a marca da pausa tática mora na linha da onda, em destaque, no lugar do texto da onda. Cabe em
## 1080 de largura sem terceira linha e sem tirar Pausa e velocidade do lugar.
func test_com_a_pausa_tatica_a_linha_da_onda_mostra_a_marca_em_destaque_sem_terceira_linha() -> void:
	for altura in [1440, 1920]:
		var tela := await _montar(altura)
		var antes: Array[Rect2] = []
		for nome in NOMES_DO_TEMPO:
			antes.append(_botao(tela, nome).get_global_rect())
		var cor_da_onda := _onda(tela).get_theme_color("font_color")
		_botao(tela, "BotaoPausaTatica").pressed.emit()
		await wait_process_frames(2)
		var onda := _onda(tela)
		assert_eq(onda.text, TEXTO_DA_MARCA, "a marca na linha da onda em %d" % altura)
		assert_eq((_botao(tela, "BotaoPausaTatica") as BotaoDeFigura).figura, BotaoDeFigura.Figura.CONTINUAR)
		assert_eq(onda.get_theme_color("font_color"), DesenhoDeTropas.COR_DO_DESTAQUE, "em destaque em %d" % altura)
		assert_ne(onda.get_theme_color("font_color"), cor_da_onda, "com cor diferente da do texto da onda")
		assert_lte(onda.get_line_count(), 2, "sem terceira linha em %d" % altura)
		assert_eq(onda.get_visible_line_count(), onda.get_line_count(), "nenhuma linha escondida em %d" % altura)
		assert_true(_cabe_na_largura(onda), "cabe na largura em %d" % altura)
		for i in NOMES_DO_TEMPO.size():
			var botao := _botao(tela, NOMES_DO_TEMPO[i]).get_global_rect()
			assert_eq(botao, antes[i], "%s no mesmo lugar em %d" % [NOMES_DO_TEMPO[i], altura])
			assert_false(onda.get_global_rect().intersects(botao), "a marca não entra em %s" % NOMES_DO_TEMPO[i])


## Enquanto a pausa dura, o texto da onda não volta, mesmo que a partida mude o que ele diria; ao sair,
## a linha mostra o texto da onda de agora, na cor de sempre.
func test_durante_a_pausa_o_texto_da_onda_nao_volta_e_ao_sair_volta_atualizado() -> void:
	var tela := await _montar()
	var cor_da_onda := _onda(tela).get_theme_color("font_color")
	_botao(tela, "BotaoPausaTatica").pressed.emit()
	var ondas := tela.partida.ondas
	ondas.iniciar_proxima(tela.partida.relogio.passo)
	tela.partida.relogio.passo += 37
	for _i in 5:
		tela._process(1.0 / 60.0)
	await wait_process_frames(1)
	assert_eq(_onda(tela).text, TEXTO_DA_MARCA, "a contagem da onda não sobrescreve a marca")
	_botao(tela, "BotaoPausaTatica").pressed.emit()
	await wait_process_frames(1)
	assert_ne(_onda(tela).text, "Toque no sinalizador para começar", "a onda começou durante a pausa")
	assert_eq(_onda(tela).text, BarraDoTopo.texto_da_onda(true, ondas.iniciadas, ondas.total()),
			"a linha volta à onda, já com a contagem de agora")
	assert_eq(_onda(tela).get_theme_color("font_color"), cor_da_onda, "e na cor de sempre")


func test_nao_existe_mais_faixa_da_marca_por_cima_do_mapa() -> void:
	var tela := await _montar()
	_botao(tela, "BotaoPausaTatica").pressed.emit()
	await wait_process_frames(1)
	assert_null(tela.find_child("MarcaDePausa", true, false), "sem nó da faixa da marca")
	assert_null(tela.find_child("TextoDaMarca", true, false), "sem o rótulo dela")
	assert_false("marca" in tela._pausas, "a ligação não guarda faixa nenhuma")


## Com a pausa tática ligada, nada que aparece ou muda de lugar cobre o mapa da praia: rota (com a
## travessia), portão, caixa do castelo, ponto de torre, sinalizador nem tropa parada no portão.
## Varredura de 1440 a 3000, de 20 em 20.
func test_de_1440_a_3000_ligar_a_pausa_tatica_nao_poe_nada_por_cima_do_mapa() -> void:
	var falhas: Array[String] = []
	for altura in range(1440, 3001, 20):
		_vp = SubViewport.new()
		_vp.size = Vector2i(1080, altura)
		add_child_autofree(_vp)
		var tela: TelaPartida = CENA.instantiate()
		tela.configurar_fase(Catalogo.fase(&"praia_de_troia"))
		_vp.add_child(tela)
		tela.set_process(false)
		await wait_process_frames(2)
		var cavalaria: Array[FichaUnidade] = []
		for _i in 10:
			cavalaria.append(Fabrica.cavalaria())
		var tropas: Array[Tropa] = []
		for _vaga in 3:
			tropas.append(Fabrica.tropa_parada(tela.partida, cavalaria, Posicao.no_castelo(tela.partida.mapa.portao)))
		tela._process(0.0)
		await wait_process_frames(1)
		var antes := _controles_a_vista(tela)
		_botao(tela, "BotaoPausaTatica").pressed.emit()
		tela._process(0.0)
		await wait_process_frames(1)
		var obstaculos := {"castelo": tela.vista.area_do_castelo_na_tela()}
		obstaculos["portão"] = Rect2(tela.vista.na_tela(tela.partida.mapa.portao), Vector2.ZERO).grow(1.0)
		for indice in tela.partida.mapa.pontos_de_torre.size():
			obstaculos["ponto de torre %d" % indice] = tela.vista.area_do_ponto_de_torre_na_tela(indice)
		for sinalizador: Button in tela.get_node("%Sinalizadores").get_children():
			obstaculos[sinalizador.name] = sinalizador.get_global_rect()
		for tropa in tropas:
			obstaculos["tropa %d no portão" % tropa.id] = tela.desenho_de_tropas.area_na_tela(tropa, tela.vista.camera)
		var poligonos: Array[PackedVector2Array] = []
		for rota in tela.partida.mapa.rotas.size():
			poligonos.append_array(tela.vista.faixa_da_rota_na_tela(rota))
		var depois := _controles_a_vista(tela)
		for no in depois:
			if antes.has(no) and antes[no] == depois[no]:
				continue
			var rect: Rect2 = depois[no]
			for nome in obstaculos:
				if (obstaculos[nome] as Rect2).intersects(rect):
					falhas.append("%d: %s cobre %s" % [altura, no.name, nome])
			for poligono in poligonos:
				if _cruza(poligono, rect):
					falhas.append("%d: %s cobre uma rota" % [altura, no.name])
					break
	assert_eq(falhas, [] as Array[String], "alturas em que ligar a pausa põe algo por cima do mapa")


## Os controles à vista na tela, com o retângulo de cada um (os que cobrem a tela inteira sem pegar
## toque, como os sinalizadores, são só caixas e ficam de fora).
func _controles_a_vista(tela: TelaPartida) -> Dictionary:
	var vistos := {}
	for no in tela.find_children("*", "Control", true, false):
		var controle := no as Control
		if not controle.is_visible_in_tree():
			continue
		var rect := controle.get_global_rect()
		if rect.size == Vector2.ZERO or (rect.size.x >= 1080.0 and rect.size.y >= float(_vp.size.y)):
			continue
		vistos[controle] = rect
	return vistos


func _cruza(poligono: PackedVector2Array, rect: Rect2) -> bool:
	var retangulo := PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y), rect.end,
			Vector2(rect.position.x, rect.end.y)])
	return not Geometry2D.intersect_polygons(poligono, retangulo).is_empty()


func test_com_a_figura_de_continuar_pausa_e_velocidade_nao_mudam_de_lugar_nem_de_tamanho() -> void:
	for altura in ALTURAS:
		var tela := await _montar(altura)
		var antes: Array[Rect2] = []
		for nome in NOMES_DO_TEMPO:
			antes.append(_botao(tela, nome).get_global_rect())
		_botao(tela, "BotaoPausaTatica").pressed.emit()
		await wait_process_frames(2)
		var pausa := _botao(tela, "BotaoPausaTatica")
		assert_eq((pausa as BotaoDeFigura).figura, BotaoDeFigura.Figura.CONTINUAR)
		assert_lte(pausa.get_minimum_size().x, pausa.size.x, "o texto cabe sem alargar o botão em %d" % altura)
		for i in NOMES_DO_TEMPO.size():
			assert_eq(_botao(tela, NOMES_DO_TEMPO[i]).get_global_rect(), antes[i], "%s no mesmo lugar em %d" % [NOMES_DO_TEMPO[i], altura])
