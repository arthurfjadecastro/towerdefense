extends "res://testes/apoio/base_de_tela.gd"
# Os botões de pausa tática e de velocidade e o que a pausa tática deixa fazer (GDD §3.2, D6 e
# a decisão do pedido #69: só olhar o mapa e tocar em tropas e torres para ver as informações).

const Fabrica := preload("res://testes/apoio/fabrica.gd")
const CENA := preload("res://telas/partida/tela_partida.tscn")
const ALTURAS := [1920, 2340, 2520, 1440]
const PONTO_0 := Vector2(-10, -10)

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


func test_os_quatro_botoes_dos_dois_grupos_cabem_na_tela_e_nao_cruzam_a_barra_do_topo() -> void:
	for altura in ALTURAS:
		var tela := await _montar(altura)
		var grupos: Array[Rect2] = tela.get_node("%BarraDeAcoes").retangulos()
		for nome in ["BotaoPausaTatica", "BotaoVelocidade", "BotaoBandeira", "BotaoCastelo"]:
			var rect := _botao(tela, nome).get_global_rect()
			assert_gte(rect.size.y, 120.0, "%s alto o bastante em %d" % [nome, altura])
			assert_gte(rect.size.x, 120.0)
			var no_grupo := false
			for grupo in grupos:
				no_grupo = no_grupo or grupo.encloses(rect)
			assert_true(no_grupo, "%s dentro de um dos dois grupos em %d" % [nome, altura])
		for grupo in grupos:
			assert_true(Rect2(0, 0, 1080, altura).encloses(grupo), "dentro da tela em %d (%s)" % [altura, grupo])
			assert_false(grupo.intersects(tela.get_node("%BarraDoTopo").get_global_rect()), "barra do topo em %d" % altura)
		# Nenhum botão cobre o que o jogador precisa tocar: o portão do castelo e os pontos de torre.
		var alvos: Array[Vector2] = [tela.vista.na_tela(tela.partida.mapa.portao)]
		for ponto in tela.partida.mapa.pontos_de_torre:
			alvos.append(tela.vista.na_tela(ponto))
		for alvo in alvos:
			for nome in ["BotaoPausaTatica", "BotaoVelocidade", "BotaoBandeira", "BotaoCastelo"]:
				assert_false(_botao(tela, nome).get_global_rect().has_point(alvo), "%s cobre %s em %d" % [nome, alvo, altura])


func test_os_textos_da_barra_de_acoes_so_sao_refeitos_quando_mudam() -> void:
	var tela := await _montar()
	tela._process(0.0)
	var acoes: BarraDeAcoes = tela.get_node("%BarraDeAcoes")
	var antes := acoes.refeitos
	for _i in 30:
		tela._process(1.0 / 60.0)
	assert_eq(acoes.refeitos, antes, "sem mudança, nenhum texto refeito")
	_botao(tela, "BotaoVelocidade").pressed.emit()
	assert_eq(acoes.refeitos, antes + 1)
	for _i in 30:
		tela._process(1.0 / 60.0)
	assert_eq(acoes.refeitos, antes + 1)


func test_a_marca_de_pausa_cabe_na_tela_e_nao_cobre_o_mapa_nem_os_paineis() -> void:
	for altura in ALTURAS:
		var tela := await _montar(altura)
		_botao(tela, "BotaoPausaTatica").pressed.emit()
		await wait_process_frames(2)
		var marca: Rect2 = tela.get_node("%MarcaDePausa").get_global_rect()
		assert_true(Rect2(0, 0, 1080, altura).encloses(marca), "dentro da tela em %d (%s)" % [altura, marca])
		var area_do_mapa: Rect2 = tela._area_do_mapa()
		assert_false(marca.intersects(area_do_mapa), "fora da área do mapa em %d" % altura)
		assert_false(marca.intersects(tela.get_node("%BarraDoTopo").get_global_rect()))


func test_com_o_texto_continuar_os_grupos_nao_mudam_de_largura_nem_passam_da_margem() -> void:
	for altura in ALTURAS:
		var tela := await _montar(altura)
		_botao(tela, "BotaoPausaTatica").pressed.emit()
		await wait_process_frames(2)
		var largura := _botao(tela, "BotaoBandeira").get_global_rect().size.x
		for nome in ["BotaoPausaTatica", "BotaoVelocidade", "BotaoBandeira", "BotaoCastelo"]:
			var rect := _botao(tela, nome).get_global_rect()
			assert_eq(rect.size.x, largura, "%s com a mesma largura em %d" % [nome, altura])
			assert_gte(rect.position.x, 40.0 - 1.0, "%s dentro da margem da esquerda em %d" % [nome, altura])
			assert_lte(rect.end.x, 1080.0 - 40.0 + 1.0, "%s dentro da margem da direita em %d" % [nome, altura])
