extends "res://testes/apoio/base_de_tela.gd"
# A catapulta na tela (#275): o card do ponto vazio oferece a torre de flechas e a catapulta, e a
# catapulta construída é desenhada (provisória) com as pedras em arco.

const Fabrica := preload("res://testes/apoio/fabrica.gd")
const CENA := preload("res://telas/partida/tela_partida.tscn")
const PONTO_0 := Vector2(-10, -10)
const PONTO_1 := Vector2(10, -10)

var _vp: SubViewport


## A fase de teste com as eras, a catapulta (`Fabrica.catapulta`) e uma onda; Ouro 1000.
func _montar(com_catapulta := true) -> TelaPartida:
	_vp = SubViewport.new()
	_vp.size = Vector2i(1080, 1920)
	add_child_autofree(_vp)
	var grupos: Array[FichaGrupoDeOnda] = [Fabrica.grupo(Fabrica.inimigo(), 2, 0)]
	var ondas: Array[FichaOnda] = [Fabrica.onda(grupos)]
	var fase := Fabrica.fase_com_ondas(ondas, 10.0)
	fase.eras = Fabrica.eras()
	if com_catapulta:
		fase.outras_torres = [Fabrica.catapulta()]
	var tela: TelaPartida = CENA.instantiate()
	tela.configurar_fase(fase)
	tela.configurar_cartas(Fabrica.lista([Fabrica.infantaria(), Fabrica.arqueiro(), Fabrica.cavalaria()]))
	_vp.add_child(tela)
	tela.set_process(false)
	await wait_process_frames(2)
	return tela


func _no(tela: TelaPartida, nome: String) -> Control:
	return tela.get_node("%" + nome)


func _texto(tela: TelaPartida, nome: String) -> String:
	return (_no(tela, nome) as Variant).text


func _tocar_ponto(tela: TelaPartida, ponto: Vector2) -> void:
	tela.tocar_no_mapa(tela.vista.na_tela(ponto))


func _escolher(tela: TelaPartida, tipo: int) -> void:
	(_no(tela, "BotaoTipoDaTorre%d" % tipo) as Button).pressed.emit()


func _comprar(tela: TelaPartida) -> void:
	(_no(tela, "BotaoComprarTorre") as Button).pressed.emit()


func _construir_catapulta(tela: TelaPartida, ponto := PONTO_1) -> void:
	_tocar_ponto(tela, ponto)
	_escolher(tela, 1)
	_comprar(tela)


# --- O card ---


func test_o_ponto_vazio_oferece_as_duas_torres_com_a_de_flechas_escolhida() -> void:
	var tela := await _montar()
	_tocar_ponto(tela, PONTO_0)
	assert_true(_no(tela, "EscolhaDaTorre").visible)
	assert_eq(_texto(tela, "BotaoTipoDaTorre0"), "Torre de flechas · 300")
	assert_eq(_texto(tela, "BotaoTipoDaTorre1"), "Catapulta · 450")
	assert_true((_no(tela, "BotaoTipoDaTorre0") as Button).button_pressed)
	assert_eq(_texto(tela, "TituloDoCard"), "Construir torre")
	assert_eq(_texto(tela, "BotaoComprarTorre"), "Construir (300 de Ouro)")


func test_escolher_a_catapulta_mostra_os_numeros_dela_e_o_raio_dela() -> void:
	var tela := await _montar()
	_tocar_ponto(tela, PONTO_0)
	_escolher(tela, 1)
	assert_true((_no(tela, "BotaoTipoDaTorre1") as Button).button_pressed)
	assert_false((_no(tela, "BotaoTipoDaTorre0") as Button).button_pressed)
	assert_eq(_texto(tela, "TituloDoCard"), "Construir catapulta")
	assert_eq(_texto(tela, "TextoDoCard"),
			"Dano 10 em área de raio 1,5\n1 pedra a cada 2,5 s\nRaio 10,5 (não alcança a menos de 3,5)")
	assert_eq(_texto(tela, "BotaoComprarTorre"), "Construir (450 de Ouro)")
	assert_almost_eq(tela.desenho_de_torres.raio_mostrado(), 10.5, 0.001)
	assert_eq(tela.partida.torres.construidas.size(), 0, "escolher não constrói")


func test_comprar_com_a_catapulta_escolhida_constroi_a_catapulta() -> void:
	var tela := await _montar()
	_construir_catapulta(tela, PONTO_0)
	assert_eq(tela.partida.economia.ouro, 550)
	var torre := tela.partida.torres.no_ponto(0)
	assert_eq(torre.ficha, tela.partida.fase.outras_torres[0])
	assert_eq(tela.partida.comandos.back().dados, { "ponto": 0, "tipo": 1 })
	assert_eq(_texto(tela, "TituloDoCard"), "Evoluir catapulta")
	assert_eq(_texto(tela, "TextoDoCard"),
			"Dano em área: 10 para 12 (área 1,5 para 1,75)\nRaio: 10,5 para 11,25\nIntervalo: 2,5 s para 2,3 s")
	assert_eq(_texto(tela, "BotaoComprarTorre"), "Evoluir (225 de Ouro)")
	assert_eq(_no(tela, "EscolhaDaTorre").modulate.a, 0.0, "a escolha some na torre construída")


func test_a_segunda_evolucao_da_catapulta_mostra_as_duas_pedras_e_exige_a_fortificacao() -> void:
	var tela := await _montar()
	tela.partida.economia.ouro = 5000
	_construir_catapulta(tela)
	_comprar(tela)
	assert_eq(_texto(tela, "TituloDoCard"), "Evoluir catapulta")
	assert_eq(_texto(tela, "TextoDoCard"),
			"Dano em área: 12 para 14 (área 1,75 para 2)\nRaio: 11,25 para 12\nIntervalo: 2,3 s para 2,1 s; pedras: 1 para 2")
	assert_eq(_texto(tela, "MotivoDoCard"), "Exige Fortificação")
	tela.partida.era = 2
	tela._process(0.0)
	_comprar(tela)
	assert_eq(_texto(tela, "TituloDoCard"), "Catapulta no nível máximo")
	assert_eq(_texto(tela, "TextoDoCard"), "Dano 14 em área de raio 2\n2 pedras a cada 2,1 s\nRaio 12 (não alcança a menos de 3,5)")


func test_outro_ponto_vazio_volta_para_a_torre_de_flechas() -> void:
	var tela := await _montar()
	_tocar_ponto(tela, PONTO_0)
	_escolher(tela, 1)
	_tocar_ponto(tela, PONTO_1)
	assert_true((_no(tela, "BotaoTipoDaTorre0") as Button).button_pressed)
	assert_eq(_texto(tela, "TituloDoCard"), "Construir torre")


func test_fase_so_com_a_torre_de_flechas_nao_mostra_a_escolha() -> void:
	var tela := await _montar(false)
	_tocar_ponto(tela, PONTO_0)
	assert_false(_no(tela, "EscolhaDaTorre").visible)
	assert_eq(_texto(tela, "TituloDoCard"), "Construir torre")


# --- O desenho ---


func test_a_catapulta_fica_no_alto_de_uma_torre_sem_arqueiros() -> void:
	# Pedido do John: a torre da catapulta é como a de flechas, com a catapulta no lugar dos arqueiros.
	var tela := await _montar()
	_construir_catapulta(tela)
	tela._process(0.05)
	assert_eq(tela.desenho_de_catapultas.catapultas_visiveis(), 1)
	assert_eq(tela.desenho_de_catapultas.posicao_da_catapulta(0), PONTO_1)
	assert_eq(tela.desenho_de_torres.pecas_visiveis(), 1, "o corpo da torre")
	assert_eq(tela.desenho_de_torres.arqueiros_da_peca(0), 0, "sem arqueiros no topo")
	var topo := tela.desenho_de_torres.topo_da_torre(PONTO_1)
	assert_ne(topo, Vector3.INF)
	assert_gt(topo.y, 1.0, "acima do chão")
	assert_eq(tela.desenho_de_catapultas.raiz_da_catapulta(0).position, topo)


func test_torre_de_flechas_e_catapulta_lado_a_lado() -> void:
	var tela := await _montar()
	_tocar_ponto(tela, PONTO_0)
	_comprar(tela)
	_construir_catapulta(tela)
	tela._process(0.05)
	assert_eq(tela.desenho_de_torres.pecas_visiveis(), 2, "os dois corpos de torre")
	assert_eq(tela.desenho_de_torres.arqueiros_da_peca(0), 2, "a de flechas com os arqueiros")
	assert_eq(tela.desenho_de_catapultas.catapultas_visiveis(), 1)


func test_a_pedra_voa_em_arco_e_some_ao_cair() -> void:
	var tela := await _montar()
	_construir_catapulta(tela)
	var inimigo := tela.partida.criar_inimigo(Fabrica.inimigo(0.0), 0)
	inimigo.s = 15.0
	tela.partida.avancar_passo()
	tela._process(0.0)
	assert_eq(tela.desenho_de_catapultas.pedras_visiveis(), 1)
	var no_comeco := tela.desenho_de_catapultas.posicao_da_pedra(0)
	assert_gt(no_comeco.y, tela.desenho_de_torres.topo_da_torre(PONTO_1).y, "sai do alto da torre")
	for _i in 9:
		tela.partida.avancar_passo()
	tela._process(0.0)
	var no_meio := tela.desenho_de_catapultas.posicao_da_pedra(0)
	assert_lt(no_meio.x, no_comeco.x, "rumo ao alvo, em x = 0")
	for _i in 10:
		tela.partida.avancar_passo()
	tela._process(0.0)
	assert_eq(tela.desenho_de_catapultas.pedras_visiveis(), 0)
	assert_eq(tela.desenho_de_catapultas.impactos_visiveis(), 1, "a marca da queda")


func test_o_braco_gira_no_lancamento() -> void:
	var tela := await _montar()
	_construir_catapulta(tela)
	tela._process(0.0)
	var parado := tela.desenho_de_catapultas.angulo_do_braco(0)
	var inimigo := tela.partida.criar_inimigo(Fabrica.inimigo(0.0), 0)
	inimigo.s = 15.0
	tela.partida.avancar_passo()
	tela._process(0.1)
	assert_ne(tela.desenho_de_catapultas.angulo_do_braco(0), parado)


func test_a_cor_muda_com_a_era() -> void:
	var tela := await _montar()
	_construir_catapulta(tela)
	tela._process(0.0)
	var na_fundacao := tela.desenho_de_catapultas.cor_da_catapulta(0)
	tela.partida.era = 2
	tela._process(0.0)
	assert_ne(tela.desenho_de_catapultas.cor_da_catapulta(0), na_fundacao)


func test_a_sombra_da_pedra_anda_no_chao_e_cresce_na_descida() -> void:
	# Pedido do John: ver a pedra indo e caindo.
	var tela := await _montar()
	_construir_catapulta(tela)
	var inimigo := tela.partida.criar_inimigo(Fabrica.inimigo(0.0), 0)
	inimigo.s = 15.0
	tela.partida.avancar_passo()
	tela._process(0.0)
	var desenho := tela.desenho_de_catapultas
	assert_eq(desenho.sombras_visiveis(), 1)
	var sombra_no_comeco := desenho.posicao_da_sombra(0)
	for _i in 9:
		tela.partida.avancar_passo()
	tela._process(0.0)
	var no_meio := desenho.escala_da_sombra(0)
	assert_lt(desenho.posicao_da_sombra(0).x, sombra_no_comeco.x, "a sombra vai rumo ao alvo")
	for _i in 8:
		tela.partida.avancar_passo()
	tela._process(0.0)
	assert_gt(desenho.escala_da_sombra(0), no_meio, "maior com a pedra perto do chão")
	for _i in 2:
		tela.partida.avancar_passo()
	tela._process(0.0)
	assert_eq(desenho.sombras_visiveis(), 0, "some com a pedra")


func test_a_poeira_da_queda_cresce_e_some() -> void:
	var tela := await _montar()
	_construir_catapulta(tela)
	var inimigo := tela.partida.criar_inimigo(Fabrica.inimigo(0.0), 0)
	inimigo.s = 15.0
	tela.partida.avancar_passo()
	tela._process(0.0)
	for _i in 19:
		tela.partida.avancar_passo()
	tela._process(0.0)
	var desenho := tela.desenho_de_catapultas
	assert_eq(desenho.impactos_visiveis(), 1)
	var escala := desenho.escala_do_impacto(0)
	var alfa := desenho.alfa_do_impacto(0)
	for _i in 4:
		tela.partida.avancar_passo()
	tela._process(0.0)
	assert_gt(desenho.escala_do_impacto(0), escala, "cresce")
	assert_lt(desenho.alfa_do_impacto(0), alfa, "esmaece")
	for _i in 8:
		tela.partida.avancar_passo()
	tela._process(0.0)
	assert_eq(desenho.impactos_visiveis(), 0, "sumiu depois de 0,5 s")
