extends "res://testes/apoio/base_de_tela.gd"

const Fabrica := preload("res://testes/apoio/fabrica.gd")
const MapaDaPraia := preload("res://testes/apoio/mapa_da_praia.gd")
const CENA := preload("res://telas/partida/tela_partida.tscn")
const Ajuda := preload("res://testes/apoio/ajuda.gd")

const AREA := Rect2(0, 200, 1080, 1600)


func _montar() -> VistaDoMapa:
	var vp := SubViewport.new()
	vp.size = Vector2i(1080, 1920)
	add_child_autofree(vp)
	var vista := VistaDoMapa.new()
	vp.add_child(vista)
	return vista


## A vista monta com o mapa da partida; aqui, um `Mapa` da mesma ficha.
func _montar_na(vista: VistaDoMapa, fase: FichaFase) -> void:
	vista.montar(fase, Mapa.new(fase))


func test_no_mundo_poe_o_ponto_do_mapa_no_chao() -> void:
	var vista := _montar()
	assert_eq(vista.no_mundo(Vector2(3, -4)), Vector3(3, 0, -4))


func test_existe_uma_camera_atual_depois_de_montar() -> void:
	var vista := _montar()
	_montar_na(vista, Fabrica.fase_de_teste())
	assert_not_null(vista.camera)
	assert_same(vista.get_viewport().get_camera_3d(), vista.camera)


func test_cantos_portao_e_inicio_das_rotas_caem_na_area() -> void:
	var vista := _montar()
	var fase := Fabrica.fase_de_teste()
	_montar_na(vista, fase)
	vista.enquadrar(AREA)
	var pontos: Array[Vector2] = [
		fase.limites.position, Vector2(fase.limites.end.x, fase.limites.position.y),
		Vector2(fase.limites.position.x, fase.limites.end.y), fase.limites.end, fase.portao,
	]
	for rota in fase.rotas:
		pontos.append(rota[0])
	for p in pontos:
		assert_true(AREA.has_point(vista.na_tela(p)), "%s cai na área (%s)" % [p, vista.na_tela(p)])


func test_pontos_de_enquadramento_incluem_o_topo_do_castelo() -> void:
	var vista := _montar()
	var fase := Fabrica.fase_de_teste()
	_montar_na(vista, fase)
	var altos := 0
	for p in vista.pontos_de_enquadramento():
		if is_equal_approx(p.y, VistaDoMapa.ALTURA_DO_CASTELO):
			altos += 1
	assert_eq(altos, 4)
	assert_eq(vista.pontos_de_enquadramento().size(), 8)


func test_monta_um_ponto_de_torre_por_ponto_da_ficha() -> void:
	var vista := _montar()
	var fase := Fabrica.fase_de_teste()
	_montar_na(vista, fase)
	assert_eq(vista.get_node("PontosDeTorre").get_child_count(), fase.pontos_de_torre.size())


func test_montar_de_novo_limpa_o_que_a_primeira_chamada_criou() -> void:
	var vista := _montar()
	var fase := Fabrica.fase_de_teste()
	_montar_na(vista, fase)
	_montar_na(vista, fase)
	await wait_process_frames(1)
	var cameras := vista.get_children().filter(func(c: Node) -> bool: return c is Camera3D)
	var ambientes := vista.get_children().filter(func(c: Node) -> bool: return c is WorldEnvironment)
	assert_eq(cameras.size(), 1)
	assert_eq(ambientes.size(), 1)
	assert_eq(vista.get_node("PontosDeTorre").get_child_count(), fase.pontos_de_torre.size())
	assert_same(vista.get_viewport().get_camera_3d(), vista.camera)


func test_rotas_comecam_todas_na_cor_normal() -> void:
	var vista := _montar()
	_montar_na(vista, Fabrica.fase_de_teste())
	for i in 3:
		assert_eq(vista.cor_da_rota(i), VistaDoMapa.COR_DA_ROTA)


## #206: a rota da próxima onda não muda mais de cor. Na tela inteira, com os sinalizadores à vista
## (antes da 1ª onda e na janela dos 15 s), sem eles (fora da janela) e com o painel da onda aberto, as
## rotas e as travessias ficam na cor normal e as travessias na altura de sempre.


## Duas ondas nas três rotas, espera de 75 s: depois da 1ª, os sinalizadores somem até a janela.
func _tela_com_sinalizadores() -> TelaPartida:
	var grupos: Array[FichaGrupoDeOnda] = []
	for rota in 3:
		grupos.append(Fabrica.grupo(Fabrica.inimigo(), 1, rota))
	var ondas: Array[FichaOnda] = [Fabrica.onda(grupos), Fabrica.onda(grupos)]
	var vp := SubViewport.new()
	vp.size = Vector2i(1080, 1920)
	add_child_autofree(vp)
	var tela: TelaPartida = CENA.instantiate()
	tela.configurar_fase(Fabrica.fase_com_ondas(ondas, 75.0))
	vp.add_child(tela)
	tela.set_process(false)
	await wait_process_frames(1)
	return tela


func _sinalizadores_a_vista(tela: TelaPartida) -> int:
	return tela.get_node("%Sinalizadores").get_child_count()


func _travessias(vista: VistaDoMapa) -> Array[Node]:
	return vista.get_node("Travessias").get_children().filter(func(c: Node) -> bool: return c.name != &"MarcoDoPortao")


func _conferir_cor_normal(tela: TelaPartida, momento: String) -> void:
	for rota in 3:
		assert_eq(tela.vista.cor_da_rota(rota), VistaDoMapa.COR_DA_ROTA, "rota %d %s" % [rota, momento])
		assert_eq(tela.vista.cor_da_travessia(rota), VistaDoMapa.COR_DA_ROTA, "travessia %d %s" % [rota, momento])


func _conferir_altura_normal(tela: TelaPartida, momento: String) -> void:
	var travessias := _travessias(tela.vista)
	assert_eq(travessias.size(), 3)
	for rota in 3:
		var esperada := VistaDoMapa.Y_DA_TRAVESSIA + rota * VistaDoMapa.DEGRAU_DA_TRAVESSIA
		assert_almost_eq((travessias[rota] as Node3D).position.y, esperada, 0.000001, "travessia %d %s" % [rota, momento])


func test_as_rotas_ficam_sempre_na_cor_normal() -> void:
	var tela := await _tela_com_sinalizadores()
	assert_eq(_sinalizadores_a_vista(tela), 3, "antes da 1ª onda, os três sinalizadores")
	_conferir_cor_normal(tela, "com os sinalizadores à vista")
	tela.tocar_sinalizador(1, 1000)
	assert_true(tela.get_node("%PainelDaOnda").visible)
	_conferir_cor_normal(tela, "com o painel da onda aberto")
	tela.get_node("%BotaoDaOnda").pressed.emit()
	tela._process(0.05)
	assert_eq(_sinalizadores_a_vista(tela), 0, "fora da janela, sem sinalizador")
	_conferir_cor_normal(tela, "sem sinalizador")
	Ajuda.rodar(tela.partida, 1200 - tela.partida.relogio.passo - 1)
	tela._process(0.05)
	assert_eq(_sinalizadores_a_vista(tela), 3, "na janela dos 15 s, de novo à vista")
	_conferir_cor_normal(tela, "na janela")


func test_as_travessias_ficam_sempre_na_altura_normal() -> void:
	var tela := await _tela_com_sinalizadores()
	assert_eq(_sinalizadores_a_vista(tela), 3)
	_conferir_altura_normal(tela, "com os sinalizadores à vista")
	tela.tocar_sinalizador(0, 1000)
	_conferir_altura_normal(tela, "com o painel da onda aberto")
	tela.get_node("%BotaoDaOnda").pressed.emit()
	tela._process(0.05)
	assert_eq(_sinalizadores_a_vista(tela), 0)
	_conferir_altura_normal(tela, "sem sinalizador")


func test_ha_uma_faixa_de_travessia_por_rota_do_fim_dela_ate_o_portao() -> void:
	# N12 (#130): o caminho do inimigo continua dentro do círculo, do fim da rota até o portão.
	var vista := _montar()
	var fase := Fabrica.fase_de_teste()
	_montar_na(vista, fase)
	var faixas := vista.get_node("Travessias").get_children().filter(func(c: Node) -> bool: return c.name != &"MarcoDoPortao")
	assert_eq(faixas.size(), fase.rotas.size())
	for i in fase.rotas.size():
		var fim: Vector2 = fase.rotas[i][fase.rotas[i].size() - 1]
		var faixa: MeshInstance3D = faixas[i]
		var meio := (fim + fase.portao) / 2.0
		assert_almost_eq(faixa.position.x, meio.x, 0.0001)
		assert_almost_eq(faixa.position.z, meio.y, 0.0001)
		assert_gt(faixa.position.y + VistaDoMapa.ESPESSURA / 2.0, VistaDoMapa.Y_DA_BORDA_DO_CASTELO, "o alto da faixa por cima da área e da borda do castelo")
		var tamanho: Vector3 = (faixa.mesh as BoxMesh).size
		assert_almost_eq(tamanho.x, fase.largura_da_rota, 0.0001)
		assert_almost_eq(tamanho.z, fim.distance_to(fase.portao), 0.0001)
		assert_eq(vista.cor_da_travessia(i), VistaDoMapa.COR_DA_ROTA)


func test_as_travessias_ficam_em_alturas_diferentes_para_nao_brigarem_no_desenho() -> void:
	# Elas se cruzam perto do portão; na mesma altura, a câmera mostraria listras (z-fighting).
	var vista := _montar()
	_montar_na(vista, Fabrica.fase_de_teste())
	var alturas: Array[float] = []
	for faixa in vista.get_node("Travessias").get_children():
		if faixa.name != &"MarcoDoPortao":
			alturas.append(faixa.position.y)
	assert_eq(alturas.size(), 3)
	assert_ne(alturas[0], alturas[1])
	assert_ne(alturas[1], alturas[2])
	assert_ne(alturas[0], alturas[2])
	var marco: MeshInstance3D = vista.get_node("Travessias/MarcoDoPortao")
	for altura in alturas:
		assert_gt(marco.position.y, altura + VistaDoMapa.ESPESSURA, "o marco fica acima de todas")


func test_o_marco_do_portao_fica_no_portao() -> void:
	var vista := _montar()
	var fase := Fabrica.fase_de_teste()
	_montar_na(vista, fase)
	var marco: MeshInstance3D = vista.get_node("Travessias/MarcoDoPortao")
	assert_almost_eq(marco.position.x, fase.portao.x, 0.0001)
	assert_almost_eq(marco.position.z, fase.portao.y, 0.0001)
	assert_eq((marco.mesh.material as StandardMaterial3D).albedo_color, Color(0.85, 0.75, 0.4))
	assert_almost_eq((marco.mesh as CylinderMesh).top_radius, 1.5, 0.0001)


func test_montar_de_novo_nao_duplica_as_travessias() -> void:
	var vista := _montar()
	var fase := Fabrica.fase_de_teste()
	_montar_na(vista, fase)
	_montar_na(vista, fase)
	await wait_process_frames(1)
	assert_eq(vista.get_children().filter(func(c: Node) -> bool: return c.name == "Travessias").size(), 1)
	assert_eq(vista.get_node("Travessias").get_child_count(), fase.rotas.size() + 1)


func _pontos_de_toque(fase: FichaFase) -> Array[Vector2]:
	var pontos: Array[Vector2] = [
		fase.limites.position, Vector2(fase.limites.end.x, fase.limites.position.y),
		Vector2(fase.limites.position.x, fase.limites.end.y), fase.limites.end, fase.portao,
	]
	for rota in fase.rotas:
		pontos.append(rota[0])
	return pontos


func _conferir_ida_e_volta(vista: VistaDoMapa, fase: FichaFase) -> void:
	for p in _pontos_de_toque(fase):
		var de_volta := vista.no_mapa(vista.na_tela(p))
		assert_almost_eq(de_volta.x, p.x, 0.01, "x de %s" % p)
		assert_almost_eq(de_volta.y, p.y, 0.01, "y de %s" % p)
		assert_true(vista.toca_o_chao(vista.na_tela(p)), "%s toca o chão" % p)


func test_no_mapa_desfaz_na_tela() -> void:
	var vista := _montar()
	var fase := Fabrica.fase_de_teste()
	_montar_na(vista, fase)
	vista.enquadrar(AREA)
	_conferir_ida_e_volta(vista, fase)


func test_ida_e_volta_continua_valendo_depois_de_reenquadrar() -> void:
	var vista := _montar()
	var fase := Fabrica.fase_de_teste()
	_montar_na(vista, fase)
	vista.enquadrar(AREA)
	(vista.get_viewport() as SubViewport).size = Vector2i(1080, 2340)
	vista.enquadrar(Rect2(0, 200, 1080, 2020))
	_conferir_ida_e_volta(vista, fase)


func test_acima_do_horizonte_nao_toca_o_chao() -> void:
	var vista := _montar()
	_montar_na(vista, Fabrica.fase_de_teste())
	vista.enquadrar(AREA)
	var ceu := Vector2(540, -5000)
	assert_false(vista.toca_o_chao(ceu))
	assert_eq(vista.no_mapa(ceu), Vector2.INF)


## O castelo é a arte da muralha de Troia: um sprite virado para a câmera, com a largura da caixa
## (18 u desde o #201; eram 14), centrado no portão e com a base no chão.
func test_o_castelo_e_a_arte_da_muralha_com_a_largura_da_caixa() -> void:
	var vista := _montar()
	var fase := Fabrica.fase_de_teste()
	_montar_na(vista, fase)
	var castelo := vista.get_node("Castelo") as Sprite3D
	assert_not_null(castelo)
	assert_not_null(castelo.texture)
	assert_eq(castelo.billboard, BaseMaterial3D.BILLBOARD_ENABLED)
	assert_false(castelo.shaded)
	assert_eq(castelo.texture_filter, BaseMaterial3D.TEXTURE_FILTER_NEAREST)
	assert_eq(castelo.alpha_cut, SpriteBase3D.ALPHA_CUT_DISCARD)
	assert_almost_eq(castelo.pixel_size * castelo.texture.get_width(), VistaDoMapa.CASTELO.x, 0.001)
	assert_eq(castelo.offset, Vector2(-castelo.texture.get_width() / 2.0, 0))
	assert_false(castelo.centered)
	assert_eq(castelo.position.x, fase.portao.x)
	assert_eq(castelo.position.y, 0.0)


## A muralha fica na frente do corpo do castelo (do lado da câmera), baixa o bastante para o alto
## dela não passar, na tela, da linha do portão: quem luta no portão continua à vista.
func test_o_alto_da_muralha_nao_cobre_quem_luta_no_portao() -> void:
	var vista := _montar()
	var fase := Fabrica.fase_de_teste()
	_montar_na(vista, fase)
	vista.enquadrar(AREA)
	var castelo := vista.get_node("Castelo") as Sprite3D
	var altura := castelo.pixel_size * castelo.texture.get_height()
	var alto := castelo.position + vista.camera.global_transform.basis.y * altura
	var portao := vista.na_tela(fase.portao)
	assert_gte(vista.camera.unproject_position(alto).y, portao.y - 1.0, "o alto da muralha fica abaixo do portão")
	assert_lte(castelo.position.z, fase.portao.y + VistaDoMapa.CASTELO.z, "dentro do corpo do castelo")


func test_sem_a_arte_o_castelo_e_a_caixa_translucida_de_antes() -> void:
	var vista := _montar()
	vista.arte_do_castelo = "res://arte/castelo/nao_existe.png"
	_montar_na(vista, Fabrica.fase_de_teste())
	var material := (vista.get_node("Castelo") as MeshInstance3D).mesh.material as StandardMaterial3D
	assert_eq(material.transparency, BaseMaterial3D.TRANSPARENCY_ALPHA)
	assert_almost_eq(material.albedo_color.a, VistaDoMapa.ALFA_DO_CASTELO, 0.001)


func test_fora_dos_limites_mais_a_margem_nao_e_chao() -> void:
	var vista := _montar()
	var fase := Fabrica.fase_de_teste()
	_montar_na(vista, fase)
	vista.enquadrar(AREA)
	var longe := vista.na_tela(fase.limites.position) + Vector2(-200, 0)
	assert_false(vista.toca_o_chao(longe))
	assert_eq(vista.no_mapa(longe), Vector2.INF)
	var na_margem := vista.na_tela(fase.limites.position - Vector2(1, 1))
	assert_true(vista.toca_o_chao(na_margem), "1 u fora ainda cabe na margem de 2 u")


func test_raio_quase_horizontal_nao_vira_ponto() -> void:
	var vista := _montar()
	_montar_na(vista, Fabrica.fase_de_teste())
	vista.enquadrar(AREA)
	vista.camera.rotation = Vector3(deg_to_rad(-0.001), 0, 0)
	assert_eq(vista.no_mapa(Vector2(540, 960)), Vector2.INF)


func test_castelo_na_tela_cobre_o_corpo_do_castelo_visto_de_cima_e_de_lado() -> void:
	var vista := _montar()
	var fase := Fabrica.fase_de_teste()
	_montar_na(vista, fase)
	vista.enquadrar(AREA)
	# O alto do corpo cai na tela acima do chão dele: o raio desse ponto acerta o chão atrás do castelo.
	var alto := vista.camera.unproject_position(Vector3(fase.portao.x + 6.5, VistaDoMapa.ALTURA_DO_CASTELO, fase.portao.y))
	assert_true(vista.castelo_na_tela(alto), "o alto do corpo")
	assert_gt(vista.no_mapa(alto).distance_to(fase.portao), fase.raio_do_castelo, "no chão, esse ponto cai fora do círculo")
	assert_true(vista.castelo_na_tela(vista.na_tela(fase.portao)), "o portão")
	assert_false(vista.castelo_na_tela(vista.na_tela(Vector2(0, -20))), "a rota longe")
	assert_false(vista.castelo_na_tela(Vector2(5, 5)), "o canto da tela")


## #200: com tropa selecionada, só a área de movimento é destino: a área do castelo (na fase de teste,
## o círculo de raio 5 em volta do portão) e a faixa de até meia largura da rota (1 u) mais 1 u do eixo
## de alguma rota. A área e as rotas vêm do mapa da partida (aqui um `Mapa` da mesma ficha).
func test_area_de_movimento_e_a_area_do_castelo_e_a_rota_com_folga_de_1_u() -> void:
	var vista := _montar()
	var fase := Fabrica.fase_de_teste()
	var mapa := Mapa.new(fase)
	vista.montar(fase, mapa)
	var casos := {
		Vector2(-15, 0): true, # eixo da rota 1
		Vector2(0, -15): true, # eixo da rota 0
		Vector2(25, -5): true, # eixo da rota 2, no trecho de cima
		Vector2(-15, 2.0): true, # na beira: meia largura + 1 u
		Vector2(-15, -2.0): true, # na beira, do outro lado
		Vector2(-15, 2.05): false, # logo depois da beira
		Vector2(2.05, -15): false, # logo depois da beira da rota 0
		Vector2(-2, -4): true, # dentro do raio do castelo
		Vector2(0, 5): true, # na borda do raio
		Vector2(4, -4): false, # fora do raio e longe das rotas
		Vector2(-15, -15): false, # areia entre rotas
		Vector2(-15, -28.5): false, # mar
		Vector2.INF: false, # fora do chão
		# Perto da curva da rota 2, em (25, 0): por fora, a distância é até o ponto da curva.
		Vector2(26.3, 1.3): true, # 1,84 u da curva
		Vector2(26.5, 1.5): false, # 2,12 u da curva
		Vector2(23.5, -1.5): true, # por dentro da curva, 1,5 u de cada trecho
		# Na junção da rota 1 com o círculo, em (-5, 0): fora do círculo, a 2 u do fim da rota.
		Vector2(-5, 2.0): true, # 5,39 u do portão, 2 u do fim da rota
		Vector2(-5, 2.05): false, # logo depois
		Vector2(-5.6, 1.9): true, # 1,99 u do fim da rota, fora do círculo
	}
	for ponto: Vector2 in casos:
		assert_eq(vista.esta_na_area_de_movimento(ponto, mapa), casos[ponto], "%s" % ponto)


## #201: a parte do castelo da área de movimento é a do núcleo (`Mapa.dentro_do_castelo`): na praia,
## a meia-lua de raio 20 em volta de (0, 36), cortada pelos limites, e não um círculo em volta do
## portão.
func test_area_de_movimento_no_castelo_e_a_do_nucleo() -> void:
	var vista := _montar()
	var fase := MapaDaPraia.aplicar(Fabrica.fase_de_teste())
	var mapa := Mapa.new(fase)
	vista.montar(fase, mapa)
	var casos := {
		Vector2(0, 27): true, # o portão
		Vector2(19, 35): true, # um canto da meia-lua, a 20,6 u do portão
		Vector2(-19, 35): true, # o outro canto
		Vector2(0, 16): true, # o topo do arco
		Vector2(12, 19.5): false, # logo fora do arco (20,4 u do centro), longe das rotas
		Vector2(0, 37): false, # a 10 u do portão, abaixo dos limites
	}
	for ponto: Vector2 in casos:
		assert_eq(mapa.dentro_do_castelo(ponto), casos[ponto], "%s no núcleo" % ponto)
		assert_eq(vista.esta_na_area_de_movimento(ponto, mapa), casos[ponto], "%s" % ponto)


func _vista_com_dois_pontos_proximos() -> VistaDoMapa:
	var vista := _montar()
	var fase := Fabrica.fase_de_teste()
	fase.pontos_de_torre = PackedVector2Array([Vector2(0, 0), Vector2(4, 0)])
	_montar_na(vista, fase)
	return vista


func test_ponto_de_torre_em_acerta_no_ponto_e_ate_2_5_u_dele() -> void:
	var vista := _montar()
	_montar_na(vista, Fabrica.fase_de_teste())
	assert_eq(vista.ponto_de_torre_em(Vector2(-10, -10)), 0)
	assert_eq(vista.ponto_de_torre_em(Vector2(10, -10)), 1)
	assert_eq(vista.ponto_de_torre_em(Vector2(-10, -8)), 0, "a 2 u")
	assert_eq(vista.ponto_de_torre_em(Vector2(-10, -7.5)), 0, "a 2,5 u")
	assert_eq(vista.ponto_de_torre_em(Vector2(-10, -7)), -1, "a 3 u")
	assert_eq(vista.ponto_de_torre_em(Vector2(0, 0)), -1, "longe de todos")


func test_ponto_de_torre_em_entre_dois_pontos_pega_o_mais_proximo() -> void:
	var vista := _vista_com_dois_pontos_proximos()
	assert_eq(vista.ponto_de_torre_em(Vector2(1.5, 0)), 0)
	assert_eq(vista.ponto_de_torre_em(Vector2(2.2, 0)), 1)
	assert_eq(vista.ponto_de_torre_em(Vector2(2.0, 0)), 0, "empate: o primeiro")


func test_ponto_de_torre_em_ignora_o_toque_fora_do_chao() -> void:
	var vista := _montar()
	_montar_na(vista, Fabrica.fase_de_teste())
	assert_eq(vista.ponto_de_torre_em(Vector2.INF), -1)


func _torre(ponto: int, nivel: int, pos: Vector2) -> Torre:
	var torre := Torre.new()
	torre.ponto = ponto
	torre.nivel = nivel
	torre.pos = pos
	return torre


func _vista_enquadrada() -> VistaDoMapa:
	var vista := _montar()
	_montar_na(vista, Fabrica.fase_de_teste())
	vista.enquadrar(AREA)
	return vista


func test_torre_na_tela_acha_a_torre_pelo_topo_projetado() -> void:
	var vista := _vista_enquadrada()
	var torres: Array[Torre] = [_torre(1, 2, Vector2(10, -10))]
	var topo := vista.camera.unproject_position(Vector3(10, DesenhoDeTorres.altura_do_nivel(2) - 0.2, -10))
	assert_eq(vista.ponto_de_torre_em(vista.no_mapa(topo)), -1, "o chão atrás do topo está longe do ponto")
	assert_eq(vista.torre_na_tela(topo, torres), 1)
	assert_eq(vista.torre_na_tela(topo, [] as Array[Torre]), -1, "sem torre construída, nada")


func test_torre_na_tela_ignora_o_toque_fora_do_corpo() -> void:
	var vista := _vista_enquadrada()
	var torres: Array[Torre] = [_torre(1, 2, Vector2(10, -10))]
	assert_eq(vista.torre_na_tela(vista.na_tela(Vector2(-10, -10)), torres), -1)
	assert_eq(vista.torre_na_tela(vista.na_tela(Vector2(10, 5)), torres), -1)


func test_torre_na_tela_com_duas_torres_abre_a_certa() -> void:
	var vista := _vista_enquadrada()
	var torres: Array[Torre] = [_torre(0, 0, Vector2(-10, -10)), _torre(1, 2, Vector2(10, -10))]
	var topo_0 := vista.camera.unproject_position(Vector3(-10, 2.8, -10))
	var topo_1 := vista.camera.unproject_position(Vector3(10, 4.8, -10))
	assert_eq(vista.torre_na_tela(topo_0, torres), 0)
	assert_eq(vista.torre_na_tela(topo_1, torres), 1)


func test_torre_na_tela_corpo_mais_alto_cobre_mais_tela() -> void:
	var vista := _vista_enquadrada()
	var baixa: Array[Torre] = [_torre(1, 0, Vector2(10, -10))]
	var alta: Array[Torre] = [_torre(1, 2, Vector2(10, -10))]
	var acima_da_baixa := vista.camera.unproject_position(Vector3(10, 5.4, -10))
	assert_eq(vista.torre_na_tela(acima_da_baixa, baixa), -1)
	assert_eq(vista.torre_na_tela(acima_da_baixa, alta), 1)


# --- #201: a meia-lua desenhada e o castelo maior ---

## Os vértices da malha de uma peça, no chão (x e z do mundo).
func _vertices_no_chao(no: MeshInstance3D) -> PackedVector2Array:
	var pontos := PackedVector2Array()
	for v: Vector3 in no.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		pontos.append(Vector2(no.position.x + v.x, no.position.z + v.z))
	return pontos


## Na praia, a área desenhada é a meia-lua da regra: na base (y = 36) vai de x = -20 a +20, o topo fica
## em y = 16 e nenhum ponto da malha sai dos limites do mapa nem do raio.
func test_na_praia_a_area_desenhada_e_a_meia_lua_dentro_dos_limites() -> void:
	var vista := _montar()
	var fase := MapaDaPraia.aplicar(Fabrica.fase_de_teste())
	var mapa := Mapa.new(fase)
	vista.montar(fase, mapa)
	assert_null(vista.get_node_or_null("CirculoDoCastelo"), "o disco em volta do portão saiu")
	var area := vista.get_node("AreaDoCastelo") as MeshInstance3D
	assert_not_null(area)
	var pontos := _vertices_no_chao(area)
	assert_gt(pontos.size(), 30)
	var menor_y := INF
	var na_base: Array[float] = []
	for p in pontos:
		assert_true(mapa.nos_limites(p), "%s nos limites" % p)
		assert_lte(p.distance_to(mapa.centro_do_castelo), mapa.raio_do_castelo + 0.001, "%s no raio" % p)
		menor_y = minf(menor_y, p.y)
		if absf(p.y - 36.0) < 0.001:
			na_base.append(p.x)
	assert_almost_eq(menor_y, 16.0, 0.001, "o topo")
	assert_almost_eq(na_base.min(), -20.0, 0.001, "a base começa na lateral esquerda")
	assert_almost_eq(na_base.max(), 20.0, 0.001, "e vai até a direita")
	var altura := area.global_position.y + (area.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array)[0].y
	assert_gt(altura, VistaDoMapa.Y_DA_ROTA + VistaDoMapa.ESPESSURA / 2.0, "por cima das rotas")


## O desenho bate com a regra: longe do arco, um ponto está no polígono desenhado se e só se
## `Mapa.dentro_do_castelo`. O desenho é um polígono de `LADOS_DA_AREA_DO_CASTELO` lados inscrito no
## círculo: entre dois vértices ele fica para dentro do arco até raio × (1 − cos(π / lados)) (0,006 u
## com 128 lados e raio 20). Os pontos mais perto do arco que isso (mais o arredondamento do recorte,
## 0,001 u) não são conferidos; com menos lados, a faixa não conferida cresce junto.
func test_a_area_desenhada_bate_com_a_regra_do_nucleo() -> void:
	var vista := _montar()
	var fase := MapaDaPraia.aplicar(Fabrica.fase_de_teste())
	var mapa := Mapa.new(fase)
	vista.montar(fase, mapa)
	var poligono := vista.poligono_da_area_do_castelo()
	var tolerancia := mapa.raio_do_castelo * (1.0 - cos(PI / VistaDoMapa.LADOS_DA_AREA_DO_CASTELO)) + 0.001
	var conferidos := 0
	var x := fase.limites.position.x + 0.25
	while x < fase.limites.end.x:
		var y := 0.25
		while y < fase.limites.end.y:
			var ponto := Vector2(x, y)
			if absf(ponto.distance_to(mapa.centro_do_castelo) - mapa.raio_do_castelo) > tolerancia:
				assert_eq(Geometry2D.is_point_in_polygon(ponto, poligono), mapa.dentro_do_castelo(ponto), "%s" % ponto)
				conferidos += 1
			y += 0.5
		x += 0.5
	assert_gt(conferidos, 2000)


## Com a fábrica (centro no portão, raio 5, longe dos limites) a área desenhada é o disco inteiro.
func test_com_a_fabrica_a_area_desenhada_e_o_disco_em_volta_do_portao() -> void:
	var vista := _montar()
	_montar_na(vista, Fabrica.fase_de_teste())
	var pontos := _vertices_no_chao(vista.get_node("AreaDoCastelo"))
	var caixa := Rect2(pontos[0], Vector2.ZERO)
	for p in pontos:
		assert_lte(p.length(), 5.001)
		caixa = caixa.expand(p)
	assert_almost_eq(caixa.position.x, -5.0, 0.01)
	assert_almost_eq(caixa.end.x, 5.0, 0.01)
	assert_almost_eq(caixa.position.y, -5.0, 0.01)
	assert_almost_eq(caixa.end.y, 5.0, 0.01)


## A borda de cima do arco é uma faixa clara de uma lateral à outra, só no arco (não segue os limites),
## acima da área, com cor que se destaca da areia, da rota e da própria área: mais clara que cada uma
## por pelo menos a diferença de luminância que já separa a rota da areia no jogo (0,19), a que o
## jogador usa para ver o caminho.
func test_a_borda_do_arco_vai_de_uma_lateral_a_outra_e_se_destaca() -> void:
	var vista := _montar()
	var fase := MapaDaPraia.aplicar(Fabrica.fase_de_teste())
	var mapa := Mapa.new(fase)
	vista.montar(fase, mapa)
	var borda := vista.get_node("BordaDoCastelo") as MeshInstance3D
	assert_not_null(borda)
	var xs: Array[float] = []
	for p in _vertices_no_chao(borda):
		assert_true(mapa.nos_limites(p), "%s nos limites" % p)
		var d := p.distance_to(mapa.centro_do_castelo)
		assert_between(d, mapa.raio_do_castelo - VistaDoMapa.LARGURA_DA_BORDA_DO_CASTELO - 0.001, mapa.raio_do_castelo + 0.001, "%s na faixa do arco" % p)
		xs.append(p.x)
	assert_almost_eq(xs.min(), -20.0, 0.01)
	assert_almost_eq(xs.max(), 20.0, 0.01)
	assert_gt(borda.position.y, vista.get_node("AreaDoCastelo").position.y, "por cima da área")
	var cor := (borda.mesh.surface_get_material(0) as StandardMaterial3D).albedo_color
	var rota_sobre_a_areia := VistaDoMapa.COR_DO_CHAO.get_luminance() - VistaDoMapa.COR_DA_ROTA.get_luminance()
	for fundo in [VistaDoMapa.COR_DO_CHAO, VistaDoMapa.COR_DA_ROTA, VistaDoMapa.COR_DA_AREA_DO_CASTELO]:
		assert_gte(cor.get_luminance() - (fundo as Color).get_luminance(), rota_sobre_a_areia, "a borda clareia %s" % fundo)


func test_o_castelo_tem_18_u_na_proporcao_da_arte_e_a_base_logo_abaixo_da_borda_do_mapa() -> void:
	var vista := _montar()
	var fase := MapaDaPraia.aplicar(Fabrica.fase_de_teste())
	_montar_na(vista, fase)
	var castelo := vista.get_node("Castelo") as Sprite3D
	assert_eq(VistaDoMapa.LARGURA_DO_CASTELO, 18.0)
	assert_gt(VistaDoMapa.LARGURA_DO_CASTELO, 14.0, "maior que o de antes do #201")
	assert_eq(Vector2(castelo.texture.get_size()), VistaDoMapa.TAMANHO_DA_ARTE)
	assert_almost_eq(castelo.pixel_size * castelo.texture.get_width(), 18.0, 0.001)
	assert_almost_eq(castelo.pixel_size * castelo.texture.get_height(), 18.0 * 116.0 / 274.0, 0.001, "proporção da arte")
	# A base fica no chão estendido, logo abaixo da borda de baixo do mapa: mais acima, as torres da
	# arte cobririam a fileira de trás das tropas do portão (ver o teste da varredura).
	assert_almost_eq(castelo.position.z, fase.portao.y + VistaDoMapa.RECUO_DA_MURALHA, 0.0001)
	assert_between(castelo.position.z, fase.limites.end.y, fase.limites.end.y + 1.0)
	# A caixa (toque e enquadramento) e a etiqueta saem da mesma largura.
	assert_eq(VistaDoMapa.CASTELO, Vector3(18.0, 18.0 * 5.0 / 14.0, VistaDoMapa.RECUO_DA_MURALHA))
	assert_almost_eq(VistaDoMapa.ALTURA_DA_ETIQUETA, 18.0 * (116.0 - 46.0) / 274.0, 0.0001)
