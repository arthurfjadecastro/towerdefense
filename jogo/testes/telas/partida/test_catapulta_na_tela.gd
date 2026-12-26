extends "res://testes/apoio/base_de_tela.gd"
# A catapulta na tela (#275): o card do ponto vazio oferece a torre de flechas e a catapulta, e a
# catapulta construída é desenhada (sprite da arte, ou caixas sem a arte) com as pedras em arco.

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


## Evoluir pelo balão da torre do `ponto` (pedido do John em 20/12/2026), abrindo-o antes se preciso.
func _evoluir(tela: TelaPartida, ponto := PONTO_1) -> void:
	if not (_no(tela, "BalaoDaTorre") as Control).visible:
		_tocar_ponto(tela, ponto)
	(_no(tela, "BotaoEvoluirTorre") as Button).pressed.emit()


func _construir_catapulta(tela: TelaPartida, ponto := PONTO_1) -> void:
	_tocar_ponto(tela, ponto)
	_escolher(tela, 1)
	_comprar(tela)


# --- O card ---


func test_o_ponto_vazio_oferece_as_duas_torres_com_a_de_flechas_escolhida() -> void:
	var tela := await _montar()
	_tocar_ponto(tela, PONTO_0)
	assert_true(_no(tela, "EscolhaDaTorre").visible)
	assert_eq(_texto(tela, "BotaoTipoDaTorre0"), "Torre de flechas\n300 de Ouro")
	assert_eq(_texto(tela, "BotaoTipoDaTorre1"), "Catapulta\n450 de Ouro")
	assert_true((_no(tela, "BotaoTipoDaTorre0") as Button).button_pressed)
	assert_eq(_texto(tela, "TituloDoCard"), "Construir torre")
	assert_eq(_texto(tela, "BotaoComprarTorre"), "Selecionar · 300 de Ouro")


func test_escolher_a_catapulta_mostra_os_numeros_dela_e_o_raio_dela() -> void:
	var tela := await _montar()
	_tocar_ponto(tela, PONTO_0)
	_escolher(tela, 1)
	assert_true((_no(tela, "BotaoTipoDaTorre1") as Button).button_pressed)
	assert_false((_no(tela, "BotaoTipoDaTorre0") as Button).button_pressed)
	assert_eq(_texto(tela, "TituloDoCard"), "Construir catapulta")
	assert_eq(_texto(tela, "TextoDoCard"),
			"Dano 10 em área de raio 1,5\n1 pedra a cada 2,5 s\nRaio 10,5 (não alcança a menos de 3,5)")
	assert_eq(_texto(tela, "BotaoComprarTorre"), "Selecionar · 450 de Ouro")
	assert_almost_eq(tela.desenho_de_torres.raio_mostrado(), 10.5, 0.001)
	assert_eq(tela.partida.torres.construidas.size(), 0, "escolher não constrói")


func test_comprar_com_a_catapulta_escolhida_constroi_a_catapulta() -> void:
	var tela := await _montar()
	_construir_catapulta(tela, PONTO_0)
	assert_eq(tela.partida.economia.ouro, 550)
	var torre := tela.partida.torres.no_ponto(0)
	assert_eq(torre.ficha, tela.partida.fase.outras_torres[0])
	assert_eq(tela.partida.comandos.back().dados, { "ponto": 0, "tipo": 1 })
	# Mudou em 20/12/2026, pedido do John: construída, o card fecha; a evolução fica no balão.
	assert_false(_no(tela, "CardDaTorre").visible)
	_tocar_ponto(tela, PONTO_0)
	assert_eq(_texto(tela, "TituloDoBalao"), "Catapulta · Nível 1")
	assert_eq(_texto(tela, "TextoDoBalao"),
			"Dano em área: 10 para 12 (área 1,5 para 1,75)\nRaio: 10,5 para 11,25\nIntervalo: 2,5 s para 2,3 s")
	assert_eq(_texto(tela, "BotaoEvoluirTorre"), "Evoluir · 225 de Ouro")


func test_a_segunda_evolucao_da_catapulta_mostra_as_duas_pedras_e_exige_a_fortificacao() -> void:
	var tela := await _montar()
	tela.partida.economia.ouro = 5000
	_construir_catapulta(tela)
	_evoluir(tela)
	assert_eq(_texto(tela, "TituloDoBalao"), "Catapulta · Nível 2")
	assert_eq(_texto(tela, "TextoDoBalao"),
			"Dano em área: 12 para 14 (área 1,75 para 2)\nRaio: 11,25 para 12\nIntervalo: 2,3 s para 2,1 s; pedras: 1 para 2")
	assert_eq(_texto(tela, "MotivoDoBalao"), "Exige Fortificação")
	tela.partida.era = 2
	tela._process(0.0)
	_evoluir(tela)
	assert_eq(_texto(tela, "TituloDoBalao"), "Catapulta · Nível 3")
	assert_eq(_texto(tela, "MotivoDoBalao"), "Nível máximo")
	assert_eq(_texto(tela, "TextoDoBalao"), "Dano 14 em área de raio 2\n2 pedras a cada 2,1 s\nRaio 12 (não alcança a menos de 3,5)")


func test_outro_ponto_vazio_volta_para_a_torre_de_flechas() -> void:
	var tela := await _montar()
	_tocar_ponto(tela, PONTO_0)
	_escolher(tela, 1)
	_tocar_ponto(tela, PONTO_1)
	assert_true((_no(tela, "BotaoTipoDaTorre0") as Button).button_pressed)
	assert_eq(_texto(tela, "TituloDoCard"), "Construir torre")


## Mudou em 20/12/2026 (pedido do John): antes a linha da escolha sumia; agora a carta da torre de
## flechas aparece sozinha, ao lado da "Mais torres · Em breve".
func test_fase_so_com_a_torre_de_flechas_mostra_a_carta_dela_e_a_em_breve() -> void:
	var tela := await _montar(false)
	_tocar_ponto(tela, PONTO_0)
	assert_true(_no(tela, "EscolhaDaTorre").visible)
	assert_true(_no(tela, "BotaoTipoDaTorre0").visible)
	assert_true(_no(tela, "BotaoTipoEmBreve").visible)
	assert_true((_no(tela, "BotaoTipoDaTorre0") as Button).button_pressed)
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
	# Reserva (sem a arte): a catapulta de caixas, com o braço que gira.
	var tela := await _montar()
	tela.desenho_de_catapultas.arte = null
	_construir_catapulta(tela)
	tela._process(0.0)
	var parado := tela.desenho_de_catapultas.angulo_do_braco(0)
	var inimigo := tela.partida.criar_inimigo(Fabrica.inimigo(0.0), 0)
	inimigo.s = 15.0
	tela.partida.avancar_passo()
	tela._process(0.1)
	assert_ne(tela.desenho_de_catapultas.angulo_do_braco(0), parado)


# Mudou em 16/12/2026, decisão do John (#291): a era do castelo não muda o visual da catapulta.
func test_a_catapulta_nao_muda_com_a_era() -> void:
	var tela := await _montar()
	_construir_catapulta(tela)
	tela._process(0.0)
	var sprite := tela.desenho_de_catapultas.sprite_da_catapulta(0)
	var textura := sprite.texture
	var modulacao := sprite.modulate
	assert_not_null(textura)
	tela.partida.era = 2
	tela._process(0.0)
	assert_eq(sprite.texture, textura, "a mesma textura")
	assert_eq(sprite.modulate, modulacao, "a mesma modulação")
	# A reserva de caixas também não muda de cor.
	tela.desenho_de_catapultas.arte = null
	tela.partida.era = 1
	tela._process(0.0)
	var cor := tela.desenho_de_catapultas.cor_da_reserva(0)
	tela.partida.era = 2
	tela._process(0.0)
	assert_eq(tela.desenho_de_catapultas.cor_da_reserva(0), cor)


func test_cada_nivel_usa_a_catapulta_do_seu_nivel() -> void:
	var tela := await _montar()
	tela.partida.economia.ouro = 5000
	_construir_catapulta(tela)
	tela._process(0.0)
	var desenho := tela.desenho_de_catapultas
	assert_eq(desenho.arte.niveis(), 3)
	assert_eq(desenho.sprite_da_catapulta(0).texture, desenho.arte.paradas[0])
	_evoluir(tela)
	tela._process(0.0)
	assert_eq(desenho.sprite_da_catapulta(0).texture, desenho.arte.paradas[1])
	tela.partida.era = 2
	tela._process(0.0)
	_evoluir(tela)
	tela._process(0.0)
	assert_eq(desenho.sprite_da_catapulta(0).texture, desenho.arte.paradas[2])
	assert_ne(desenho.arte.paradas[0], desenho.arte.paradas[2])


func test_a_catapulta_fica_no_alto_atras_do_parapeito_e_no_pixel_da_torre() -> void:
	var tela := await _montar()
	_construir_catapulta(tela)
	tela._process(0.0)
	var camera := tela.get_viewport().get_camera_3d()
	assert_not_null(camera)
	var para_a_camera := camera.global_basis.z
	var sprite := tela.desenho_de_catapultas.sprite_da_catapulta(0)
	var torres := tela.desenho_de_torres
	assert_true(sprite.visible)
	assert_gt(sprite.global_position.y, 1.0, "acima do chão")
	assert_almost_eq(sprite.global_position.x, PONTO_1.x, 0.001)
	assert_lt(sprite.global_position.dot(para_a_camera), torres.frente_da_peca(0).global_position.dot(para_a_camera),
			"atrás do parapeito da frente")
	assert_gt(sprite.global_position.dot(para_a_camera), torres.corpo_da_peca(0).global_position.dot(para_a_camera),
			"na frente do corpo")
	assert_almost_eq(sprite.pixel_size, torres.corpo_da_peca(0).pixel_size, 0.00001, "o pixel do corpo da torre")
	assert_false(tela.desenho_de_catapultas.caixas_visiveis(0), "sem as caixas")
	# A âncora: o meio dos pés da máquina (`base_x`, última linha da arte) fica no ponto do sprite.
	var arte := tela.desenho_de_catapultas.arte
	assert_eq(sprite.offset, Vector2(-arte.base_x[0], 0.0), "ancorada pelo meio dos pés")
	# O assento: os pés da máquina ficam `assento` px abaixo dos pés do arqueiro, no "para cima" da câmera,
	# e um pouco para a câmera, como os arqueiros. (No nível 1 o assento é 0: o teste põe 6 para ver a conta.)
	arte.assentos[0] = 6.0
	tela._process(0.0)
	var esperado := torres.topo_da_torre(PONTO_1) - torres.para_cima() * (6.0 * sprite.pixel_size) \
			+ torres.para_a_camera() * DesenhoDeTorres.AVANCO_DO_ARQUEIRO
	assert_almost_eq(sprite.position.distance_to(esperado), 0.0, 0.0001, "6 px abaixo dos pés do arqueiro")


func test_a_catapulta_espelha_com_o_alvo_a_direita_e_nao_com_o_alvo_a_esquerda() -> void:
	# A arte arremessa para a esquerda da tela; o inimigo desce pelo x = 0.
	var tela := await _montar()
	_construir_catapulta(tela, PONTO_1)
	var inimigo := tela.partida.criar_inimigo(Fabrica.inimigo(0.0), 0)
	inimigo.s = 15.0
	tela.partida.avancar_passo()
	tela._process(0.0)
	assert_false(tela.desenho_de_catapultas.esta_espelhada(0), "alvo à esquerda da torre")
	var arte := tela.desenho_de_catapultas.arte
	var sprite := tela.desenho_de_catapultas.sprite_da_catapulta(0)
	assert_false(sprite.flip_h, "sem espelho no sprite")
	assert_eq(sprite.offset, Vector2(-arte.base_x[0], 0.0))
	var tela_da_esquerda := await _montar()
	_construir_catapulta(tela_da_esquerda, PONTO_0)
	var outro := tela_da_esquerda.partida.criar_inimigo(Fabrica.inimigo(0.0), 0)
	outro.s = 15.0
	tela_da_esquerda.partida.avancar_passo()
	tela_da_esquerda._process(0.0)
	assert_true(tela_da_esquerda.desenho_de_catapultas.esta_espelhada(0), "alvo à direita da torre")
	var espelhado := tela_da_esquerda.desenho_de_catapultas.sprite_da_catapulta(0)
	assert_true(espelhado.flip_h, "o sprite é que vira")
	# Virada, o meio dos pés passa a ser a largura menos o `base_x`: a máquina não sai do lugar.
	assert_eq(espelhado.offset, Vector2(-(arte.larguras[0] - arte.base_x[0]), 0.0))


func test_a_pose_solta_vale_so_logo_depois_do_lancamento() -> void:
	var tela := await _montar()
	_construir_catapulta(tela)
	tela._process(0.0)
	var desenho := tela.desenho_de_catapultas
	assert_false(desenho.esta_solta(0), "parada, com a pedra no copo")
	assert_eq(desenho.sprite_da_catapulta(0).texture, desenho.arte.paradas[0])
	var inimigo := tela.partida.criar_inimigo(Fabrica.inimigo(0.0), 0)
	inimigo.s = 15.0
	tela.partida.avancar_passo()
	tela._process(0.1)
	assert_true(desenho.esta_solta(0), "solta no lançamento")
	assert_eq(desenho.sprite_da_catapulta(0).texture, desenho.arte.soltas[0])
	# A janela da pose solta, em passos de jogo (o tempo da animação é o do relógio da partida).
	for _i in ceili((DesenhoDeCatapultas.SUBIDA_DO_BRACO + DesenhoDeCatapultas.VOLTA_DO_BRACO) / Relogio.DURACAO_DO_PASSO) + 1:
		tela.partida.avancar_passo()
	tela._process(0.0)
	assert_false(desenho.esta_solta(0), "volta à parada")
	assert_eq(desenho.sprite_da_catapulta(0).texture, desenho.arte.paradas[0])


func test_sem_os_arquivos_de_arte_a_catapulta_de_caixas_continua() -> void:
	assert_null(ArteDasCatapultas.carregar("res://arte/nao_existe/"), "pasta sem os arquivos")
	var tela := await _montar()
	tela.desenho_de_catapultas.arte = null
	_construir_catapulta(tela)
	tela._process(0.0)
	var desenho := tela.desenho_de_catapultas
	assert_eq(desenho.catapultas_visiveis(), 1)
	assert_true(desenho.caixas_visiveis(0), "as caixas")
	assert_false(desenho.sprite_da_catapulta(0).visible, "sem o sprite")
	assert_eq(desenho.cor_da_reserva(0), DesenhoDeCatapultas.COR_DO_REFORCO)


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
	# Mudou em 17/12/2026, pedido de John (poeira em área quando a pedra cai): a poeira dura mais para ser
	# vista; antes sumia em 0,5 s (12 passos depois), depois em 0,8 s (17 passos depois).
	for _i in 13:
		tela.partida.avancar_passo()
	tela._process(0.0)
	assert_eq(desenho.impactos_visiveis(), 0, "sumiu depois de 0,8 s")


## Pedido do John (17/12/2026): uma rocha sendo jogada, não uma bola.
func _lancar(tela: TelaPartida) -> void:
	_construir_catapulta(tela)
	var inimigo := tela.partida.criar_inimigo(Fabrica.inimigo(0.0), 0)
	inimigo.s = 15.0
	tela.partida.avancar_passo()
	tela._process(0.0)


func test_a_pedra_e_uma_rocha_irregular_com_faces_de_tons_diferentes() -> void:
	var tela := await _montar()
	await _lancar(tela)
	var malha := tela.desenho_de_catapultas.malha_da_pedra(0)
	assert_true(malha is ArrayMesh, "malha própria, não esfera")
	var vertices: PackedVector3Array = malha.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var cores: PackedColorArray = malha.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
	var menor := INF
	var maior := 0.0
	for v in vertices:
		menor = minf(menor, v.length())
		maior = maxf(maior, v.length())
	assert_gt(maior / menor, 1.25, "irregular: uns cantos saltam mais que outros")
	var tons := {}
	for cor in cores:
		tons[cor.to_html()] = true
	assert_gte(tons.size(), 3, "faces claras em cima e escuras embaixo")


func test_a_rocha_gira_no_voo() -> void:
	var tela := await _montar()
	await _lancar(tela)
	var desenho := tela.desenho_de_catapultas
	var no_comeco := desenho.rotacao_da_pedra(0)
	for _i in 9:
		tela.partida.avancar_passo()
	tela._process(0.0)
	assert_gt(desenho.rotacao_da_pedra(0).distance_to(no_comeco), 1.0, "rola no ar")


func test_a_queda_levanta_nuvens_de_poeira_que_se_espalham_sobem_e_somem() -> void:
	var tela := await _montar()
	await _lancar(tela)
	for _i in 19:
		tela.partida.avancar_passo()
	tela._process(0.0)
	var desenho := tela.desenho_de_catapultas
	assert_eq(desenho.nuvens_visiveis(), DesenhoDeCatapultas.NUVENS_DA_QUEDA)
	var longe := desenho.afastamento_da_nuvem(0, 0)
	var alto := desenho.altura_da_nuvem(0, 0)
	for _i in 4:
		tela.partida.avancar_passo()
	tela._process(0.0)
	assert_gt(desenho.afastamento_da_nuvem(0, 0), longe, "se espalha para os lados")
	assert_gt(desenho.altura_da_nuvem(0, 0), alto, "sobe")
	for _i in 13:
		tela.partida.avancar_passo()
	tela._process(0.0)
	assert_eq(desenho.nuvens_visiveis(), 0, "some com a marca no chão")
