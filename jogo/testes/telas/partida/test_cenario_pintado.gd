extends "res://testes/apoio/base_de_tela.gd"
# O cenário pintado (#255): a fase que tem a pasta `res://arte/cenarios/<id>/` é desenhada com o chão
# pintado; as formas lisas que a pintura já traz ficam escondidas, e o chão liso fica por baixo, na cor
# da reserva. Fase sem cenário (as de fábrica dos testes) é desenhada como antes. O toque não depende
# do desenho.

const Fabrica := preload("res://testes/apoio/fabrica.gd")
const MapaDaPraia := preload("res://testes/apoio/mapa_da_praia.gd")
const FaseDeEnsaio := preload("res://testes/apoio/fase_de_ensaio.gd")
const ToqueDireto := preload("res://testes/apoio/toque_direto.gd")
const CENA := preload("res://telas/partida/tela_partida.tscn")

const AREA := Rect2(0, 200, 1080, 1600)
const CAMINHO_DO_CENARIO_DA_PRAIA := "res://arte/cenarios/praia_de_troia/cenario.tres"
const TEXTURA_DO_CHAO_DA_PRAIA := "res://arte/cenarios/praia_de_troia/chao.png"
## O plano do chão pintado no mundo (do `.json` da textura, lote 6).
const RETANGULO_DO_CHAO_DA_PRAIA := Rect2(-29.9032, -120.6106, 59.8238, 160.5798)
const Y_DO_CHAO_PINTADO := 0.001
## As formas lisas que o cenário substitui (escondidas com cenário) e as que ficam como estão. Os discos
## lisos dos pontos de torre dão lugar ao disco-sprite do cenário.
const ESCONDIDOS_COM_CENARIO := ["Chao", "Mar", "Rotas", "AreaDoCastelo", "BordaDoCastelo", "Travessias", "PontosDeTorre"]
const VISIVEIS_SEMPRE := ["Castelo", "EtiquetaDoCastelo"]
## As artes do castelo e do disco da praia. Mudou em 12/12/2026, pedido do John (#264): o castelo da praia
## voltou a ser a arte de dentro da cidade, com escadas e torres, e abre o portão; antes
## "res://arte/cenarios/praia_de_troia/castelo.png", depois "res://arte/castelo/troia_castelo.png".
const ARTE_DO_CASTELO_DA_PRAIA := "res://arte/castelo/troia_castelo.png"
const ARTE_DO_DISCO_DA_PRAIA := "res://arte/cenarios/praia_de_troia/disco_do_ponto_de_torre.png"
## A altura do castelo desenhado, em u: 18 de largura na proporção da arte. Mudou em 22/12/2026, pedido do
## John (#301, o castelo em arco colado na base da tela, "para não perdermos espaço na tela do jogador"):
## antes 7,62 (a arte de 274 x 116), depois 5,78 (274 x 88).
const ALTURA_DO_CASTELO_DESENHADO := 5.78
## A linha da etiqueta na arte do castelo: no alto do arco do portão. Mudou em 12/12/2026, pedido do John
## (#264), com a troca da arte: antes 32 (de 69, em `castelo.png`), depois 46 (de 116, a de sempre de
## `troia_castelo.png`). Mudou de novo em 22/12/2026, pedido do John (#301, o castelo em arco): antes 46 (de
## 116, na ponta do arco do portão), depois 36 (de 88, na muralha, acima do arco do portão, que agora fica
## colado na base).
const LINHA_DA_ETIQUETA_NO_CASTELO_DA_PRAIA := 36
## O portão do desenho do castelo da praia, em colunas e linhas de `troia_castelo.png` (274 x 116): o arco
## de pedra nas colunas 107 a 168, do alto dele, na linha 44, até a base (a porta acaba na 97; abaixo,
## a muralha até o chão). Mudou em 12/12/2026, pedido do John (#264), com a troca da arte: antes
## Rect2i(64, 26, 36, 43), depois Rect2i(107, 44, 62, 72). Mudou de novo em 22/12/2026, pedido do John
## (#301, o castelo em arco): o portão fica no ponto mais alto do arco, com a moldura de pedra nas colunas
## 119 a 160, do alto dela, na linha 45, até a base da arte de 274 x 88; antes Rect2i(107, 44, 62, 72),
## depois Rect2i(119, 45, 42, 43).
const PORTAO_NO_CASTELO_DA_PRAIA := Rect2i(119, 45, 42, 43)
## A altura da etiqueta na arte de sempre, sem cenário, com 18 u de largura. Mudou em 22/12/2026 com a arte
## (#301): antes 274 x 116 e a linha 46, depois 274 x 88 e a linha 36.
const ALTURA_DA_ETIQUETA_NA_ARTE_DE_ANTES := 18.0 * (88.0 - 36.0) / 274.0
const DIAMETRO_DO_DISCO := 3.0
const Y_DO_DISCO := 0.03
## Tochas e tendas: o pixel da tocha (4,39 u para 40 px), o mesmo das tendas.
const PIXEL_DOS_ENFEITES := 4.39 / 40.0
## Nome, arte, x, z, linha da base (de cima, a partir de 0), espelhado. A tenda A (em (16,5; 19)) saiu na
## revisão: cobria tropas paradas no fim da rota da direita (o teste dos enfeites, em `test_castelo_no_mapa.gd`).
## As duas tochas ao lado do portão (`TochaDaEsquerda` e `TochaDaDireita`, em (-3,4; 37,1) e (3,4; 37,1))
## saíram em 22/12/2026, pedido do John (#301): a faixa à frente do portão, onde elas ficavam, não existe
## mais ("não sendo necessária uma área na base antes do portão").
const ENFEITES_DA_PRAIA := [
	[&"TendaDaEsquerda", "res://arte/cenarios/praia_de_troia/tenda_b.png", -17.5, 20.0, 47, false],
]
## As alturas de tela da cobertura: as dos testes do enquadramento (`test_mapa_nas_telas_altas.gd`) e,
## abaixo de 1876, as de `test_tropas_no_fim_das_rotas.gd`.
const ALTURAS_DA_COBERTURA := [1440, 1700, 1780, 1800, 1876, 1920, 1921, 2000, 2160, 2340, 2400, 2520, 2600, 2800, 2900, 3000]
## O passo da varredura dos limites da fase, em u (o texel tem uns 0,08 u).
const PASSO_DOS_LIMITES := 0.25

var _vp: SubViewport
var _imagem_do_chao: Image


func _vista() -> VistaDoMapa:
	var vp := SubViewport.new()
	vp.size = Vector2i(1080, 1920)
	add_child_autofree(vp)
	var vista := VistaDoMapa.new()
	vp.add_child(vista)
	return vista


func _montar_na(vista: VistaDoMapa, fase: FichaFase) -> void:
	vista.montar(fase, Mapa.new(fase))


func _praia() -> FichaFase:
	return Catalogo.fase(&"praia_de_troia")


## A praia com outro id: a mesma geometria, sem cenário.
func _praia_sem_cenario() -> FichaFase:
	var fase := FaseDeEnsaio.praia()
	fase.id = &"praia_sem_cenario"
	return fase


func _tela(altura: int, fase: FichaFase) -> TelaPartida:
	_vp = SubViewport.new()
	_vp.size = Vector2i(1080, altura)
	add_child_autofree(_vp)
	var tela: TelaPartida = CENA.instantiate()
	tela.configurar_fase(fase)
	_vp.add_child(tela)
	tela.set_process(false)
	await wait_process_frames(2)
	return tela


func _material_do_chao_pintado(vista: VistaDoMapa) -> StandardMaterial3D:
	var chao := vista.get_node("ChaoPintado") as MeshInstance3D
	return chao.mesh.surface_get_material(0) as StandardMaterial3D


## A cor de fundo do ambiente da vista (com cenário, a reserva).
func _cor_do_fundo(vista: VistaDoMapa) -> Color:
	var ambientes := vista.get_children().filter(func(c: Node) -> bool: return c is WorldEnvironment)
	assert_eq(ambientes.size(), 1, "um ambiente")
	return (ambientes[0] as WorldEnvironment).environment.background_color


func _cor(vista: VistaDoMapa, nome: String) -> Color:
	return ((vista.get_node(nome) as MeshInstance3D).mesh.material as StandardMaterial3D).albedo_color


# --- Sem cenário, o desenho liso de antes ---

func test_fase_de_fabrica_nao_tem_cenario_e_e_desenhada_lisa() -> void:
	for fase in [Fabrica.fase_de_teste(), MapaDaPraia.aplicar(Fabrica.fase_de_teste())]:
		var vista := _vista()
		_montar_na(vista, fase)
		assert_null(vista.cenario, "sem cenário em %s" % fase.id)
		assert_null(vista.get_node_or_null("ChaoPintado"), "sem chão pintado em %s" % fase.id)
		for nome in ESCONDIDOS_COM_CENARIO + VISIVEIS_SEMPRE:
			assert_true((vista.get_node(nome) as Node3D).visible, "%s visível em %s" % [nome, fase.id])
		assert_eq(_cor(vista, "Chao"), VistaDoMapa.COR_DO_CHAO, "a areia de antes")
		assert_eq(_cor(vista, "Mar"), VistaDoMapa.COR_DO_MAR, "o mar de antes")
		assert_eq(_cor_do_fundo(vista), VistaDoMapa.COR_DO_FUNDO, "o fundo de antes")


# --- A praia, com o chão pintado ---

func test_a_praia_acha_o_cenario_pelo_id_da_fase() -> void:
	var vista := _vista()
	_montar_na(vista, _praia())
	assert_not_null(vista.cenario)
	assert_eq(vista.cenario.resource_path, CAMINHO_DO_CENARIO_DA_PRAIA)
	assert_same(vista.cenario.textura_do_chao, load(TEXTURA_DO_CHAO_DA_PRAIA))
	assert_eq(vista.cenario.retangulo_do_chao, RETANGULO_DO_CHAO_DA_PRAIA)
	assert_eq(vista.cenario.cor_da_reserva, Color8(90, 122, 5))


func test_a_copia_da_praia_dos_testes_tambem_tem_o_cenario() -> void:
	var vista := _vista()
	_montar_na(vista, FaseDeEnsaio.praia())
	assert_not_null(vista.cenario)
	assert_not_null(vista.get_node_or_null("ChaoPintado"))


func test_o_chao_pintado_cobre_o_retangulo_do_cenario_um_fio_acima_do_chao() -> void:
	var vista := _vista()
	_montar_na(vista, _praia())
	var chao := vista.get_node_or_null("ChaoPintado") as MeshInstance3D
	assert_not_null(chao)
	if chao == null:
		return
	var caixa := chao.global_transform * chao.mesh.get_aabb()
	assert_almost_eq(caixa.position.x, RETANGULO_DO_CHAO_DA_PRAIA.position.x, 0.0001)
	assert_almost_eq(caixa.position.z, RETANGULO_DO_CHAO_DA_PRAIA.position.y, 0.0001)
	assert_almost_eq(caixa.end.x, RETANGULO_DO_CHAO_DA_PRAIA.end.x, 0.0001)
	assert_almost_eq(caixa.end.z, RETANGULO_DO_CHAO_DA_PRAIA.end.y, 0.0001)
	assert_almost_eq(caixa.position.y, Y_DO_CHAO_PINTADO, 0.00001, "plano, a y 0,001")
	assert_almost_eq(caixa.size.y, 0.0, 0.00001, "plano")
	# A UV (0, 0) no canto de x e z menores e (1, 1) no oposto: a pintura não fica espelhada.
	var arrays := chao.mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	assert_eq(vertices.size(), uvs.size())
	var r := RETANGULO_DO_CHAO_DA_PRAIA
	for i in vertices.size():
		var esperada := Vector2((vertices[i].x - r.position.x) / r.size.x, (vertices[i].z - r.position.y) / r.size.y)
		assert_almost_eq(uvs[i].x, esperada.x, 0.0001, "u do vértice %d" % i)
		assert_almost_eq(uvs[i].y, esperada.y, 0.0001, "v do vértice %d" % i)


## Sem luz, sem filtro, sem repetição e com descarte de alfa: o plano fica no passo opaco (com mistura
## de alfa ele iria para o transparente e mudaria a ordem com os corpos e os véus de alcance). É o
## material simples, o da água desligada (ligada, o chão usa o shader da água: `test_agua_do_cenario.gd`).
func test_o_material_do_chao_pintado_e_sem_luz_sem_filtro_e_com_descarte_de_alfa() -> void:
	var vista := _vista()
	vista.agua_ligada = false
	_montar_na(vista, _praia())
	if vista.get_node_or_null("ChaoPintado") == null:
		fail_test("sem ChaoPintado")
		return
	var material := _material_do_chao_pintado(vista)
	assert_not_null(material)
	assert_eq(material.shading_mode, BaseMaterial3D.SHADING_MODE_UNSHADED)
	assert_eq(material.texture_filter, BaseMaterial3D.TEXTURE_FILTER_NEAREST)
	assert_false(material.texture_repeat, "sem repetição")
	assert_eq(material.transparency, BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR, "descarte, não mistura")
	assert_almost_eq(material.alpha_scissor_threshold, 0.5, 0.0001)
	assert_eq(material.cull_mode, BaseMaterial3D.CULL_DISABLED)
	assert_false(material.no_depth_test)
	assert_eq(material.render_priority, 0)
	assert_eq(material.albedo_color, Color.WHITE, "a cor da pintura, sem tinta por cima")
	assert_same(material.albedo_texture, vista.cenario.textura_do_chao)


## A reserva é a cor de fundo, não um chão por baixo da pintura: um plano logo abaixo dela brigaria no
## desenho longe da câmera (com profundidade de 16 bits, o degrau no alto da tela passa de 0,5 u).
func test_com_cenario_as_formas_lisas_ficam_escondidas_e_a_reserva_e_a_cor_de_fundo() -> void:
	var vista := _vista()
	_montar_na(vista, _praia())
	for nome in ESCONDIDOS_COM_CENARIO:
		var no := vista.get_node_or_null(nome) as Node3D
		assert_not_null(no, "%s continua existindo" % nome)
		if no != null:
			assert_false(no.visible, "%s escondido" % nome)
	for nome in VISIVEIS_SEMPRE:
		assert_true((vista.get_node(nome) as Node3D).visible, "%s visível" % nome)
	assert_eq(_cor_do_fundo(vista), Color8(90, 122, 5), "o fundo na cor da reserva")
	# Escondidos, não mudados: a areia e o mar de antes.
	assert_eq(_cor(vista, "Chao"), VistaDoMapa.COR_DO_CHAO)
	assert_eq(_cor(vista, "Mar"), VistaDoMapa.COR_DO_MAR)
	assert_eq(vista.get_node("PontosDeTorre").get_child_count(), _praia().pontos_de_torre.size())


## O plano pintado fica abaixo de tudo o que se desenha no chão por cima dele.
func test_o_chao_pintado_fica_abaixo_do_que_se_desenha_por_cima() -> void:
	var vista := _vista()
	_montar_na(vista, _praia())
	var ponto := vista.get_node("PontosDeTorre").get_child(0) as MeshInstance3D
	assert_gt(ponto.position.y + VistaDoMapa.ALTURA_DO_PONTO_DE_TORRE / 2.0, Y_DO_CHAO_PINTADO, "o disco do ponto de torre por cima")
	assert_gt(DesenhoDaRotaDaOnda.ALTURA - DesenhoDaRotaDaOnda.ESPESSURA / 2.0, Y_DO_CHAO_PINTADO, "a rota tracejada por cima")


func test_um_teste_pode_anular_o_cenario_antes_de_montar() -> void:
	var vista := _vista()
	vista.cenario = null
	_montar_na(vista, _praia())
	assert_null(vista.cenario)
	assert_null(vista.get_node_or_null("ChaoPintado"))
	for nome in ESCONDIDOS_COM_CENARIO:
		assert_true((vista.get_node(nome) as Node3D).visible, "%s visível sem cenário" % nome)
	assert_eq(_cor(vista, "Chao"), VistaDoMapa.COR_DO_CHAO)
	assert_eq(_cor_do_fundo(vista), VistaDoMapa.COR_DO_FUNDO)


func test_um_teste_pode_trocar_o_cenario_antes_de_montar() -> void:
	var outro := (load(CAMINHO_DO_CENARIO_DA_PRAIA) as CenarioPintado).duplicate() as CenarioPintado
	outro.cor_da_reserva = Color(0.1, 0.2, 0.3)
	var vista := _vista()
	vista.cenario = outro
	_montar_na(vista, Fabrica.fase_de_teste())
	assert_same(vista.cenario, outro)
	assert_not_null(vista.get_node_or_null("ChaoPintado"))
	assert_eq(_cor_do_fundo(vista), Color(0.1, 0.2, 0.3))
	# O cenário dado à mão vale mesmo com a geometria da fábrica, que não é a da pintura: sem aviso.
	assert_push_warning_count(0)


## Na montagem, a vista confere a geometria do cenário achado pelo id contra a da fase: se não bate
## (aqui, a praia com um ponto de rota deslocado e o mesmo id), avisa com a mensagem da trava e desenha
## liso, inclusive o castelo, os pontos de torre e sem enfeites.
func test_cenario_de_outra_geometria_e_recusado_e_a_fase_e_desenhada_lisa() -> void:
	var fase := FaseDeEnsaio.praia()
	var rotas := fase.rotas.duplicate()
	var rota: PackedVector2Array = rotas[1]
	rota[2] += Vector2(0.5, 0)
	rotas[1] = rota
	fase.rotas = rotas
	assert_eq(fase.id, &"praia_de_troia")
	var vista := _vista()
	_montar_na(vista, fase)
	assert_push_warning(CenarioPintado.MENSAGEM_DA_TRAVA.left(40))
	assert_null(vista.cenario, "sem cenário")
	assert_null(vista.get_node_or_null("ChaoPintado"))
	for nome in ESCONDIDOS_COM_CENARIO + VISIVEIS_SEMPRE:
		assert_true((vista.get_node(nome) as Node3D).visible, "%s visível" % nome)
	assert_eq(_cor_do_fundo(vista), VistaDoMapa.COR_DO_FUNDO)
	assert_eq((vista.get_node("Castelo") as Sprite3D).texture.resource_path, VistaDoMapa.ARTE_DO_CASTELO, "o castelo de antes")
	assert_null(vista.get_node_or_null("DiscosDosPontosDeTorre"), "sem disco-sprite")
	assert_null(vista.get_node_or_null("Enfeites"), "sem enfeite")
	assert_not_null(vista.get_node_or_null("Travessias/MarcoDoPortao"), "o marco dentro das travessias")
	# A praia de verdade, na mesma vista, continua com o cenário (e não avisa: o único aviso é o de cima).
	_montar_na(vista, _praia())
	assert_not_null(vista.cenario)
	assert_not_null(vista.get_node_or_null("ChaoPintado"))
	assert_push_warning_count(1)


func test_montar_de_novo_escolhe_o_cenario_da_fase_nova() -> void:
	var vista := _vista()
	_montar_na(vista, _praia())
	_montar_na(vista, Fabrica.fase_de_teste())
	await wait_process_frames(1)
	assert_null(vista.cenario)
	assert_null(vista.get_node_or_null("ChaoPintado"))
	_montar_na(vista, _praia())
	await wait_process_frames(1)
	assert_not_null(vista.cenario)
	assert_eq(vista.get_children().filter(func(c: Node) -> bool: return c.name == "ChaoPintado").size(), 1)


## O toque usa a geometria da ficha, não os nós desenhados: na praia com e sem cenário (a mesma
## geometria, outro id), o toque num ponto de torre, no castelo e numa rota dá o mesmo resultado.
func test_o_toque_da_o_mesmo_resultado_com_e_sem_cenario() -> void:
	for altura in [1440, 1920, 3000]:
		var resultados := []
		for fase: FichaFase in [FaseDeEnsaio.praia(), _praia_sem_cenario()]:
			resultados.append(await _toques(altura, fase))
		assert_true(resultados[0]["com_cenario"], "a praia tem cenário em %d" % altura)
		assert_false(resultados[1]["com_cenario"], "a cópia de outro id não tem em %d" % altura)
		for chave in ["torres", "torre construída", "castelo", "ordem"]:
			assert_eq(resultados[0][chave], resultados[1][chave], "%s em %d" % [chave, altura])
		# Mudou em 13/12/2026, pedido do John (#264): 7 pontos de torre; antes [0, 1, 2, 3].
		assert_eq(resultados[0]["torres"], range(7), "cada ponto de torre abre o card dele em %d" % altura)
		assert_eq(resultados[0]["torre construída"], [1, 1], "o corpo e o chão da torre abrem o card dela em %d" % altura)
		assert_true(resultados[0]["castelo"], "o castelo abre o painel em %d" % altura)
		assert_eq(resultados[0]["ordem"].get("nome"), &"mover_tropa", "a ordem para a rota em %d" % altura)


## Toca cada ponto de torre (o card abre nele), o castelo e, com uma tropa selecionada, um ponto da rota
## do meio; devolve o que aconteceu.
func _toques(altura: int, fase: FichaFase) -> Dictionary:
	var resultado := {}
	var tela := await _tela(altura, fase)
	resultado["com_cenario"] = tela.vista.cenario != null
	var torres := []
	for i in fase.pontos_de_torre.size():
		tela.tocar_no_mapa(tela.vista.na_tela(fase.pontos_de_torre[i]))
		torres.append(tela._torres._ponto if tela.get_node("%CardDaTorre").visible else -1)
		tela._torres.fechar()
	resultado["torres"] = torres
	# Com a torre construída no ponto 1: o toque no corpo dela e no chão do ponto abrem o card dela.
	tela.partida.economia.ouro = 100000
	assert_eq(tela.partida.construir_torre(1), Recusa.NENHUMA, "a torre construída em %d" % altura)
	tela._process(0.0)
	var construida := []
	for ponto_da_tela in [tela.vista.centro_da_torre_na_tela(tela.partida.torres.no_ponto(1)),
			tela.vista.na_tela(fase.pontos_de_torre[1])]:
		tela.tocar_no_mapa(ponto_da_tela)
		construida.append(tela._torres._ponto if tela.get_node("%BalaoDaTorre").visible else -1)
		tela._torres.fechar()
	resultado["torre construída"] = construida
	ToqueDireto.tocar_no_castelo(tela)
	resultado["castelo"] = tela.get_node("%PainelDoCastelo").visible
	var com_tropa := await _tela(altura, fase)
	var tropa := Fabrica.tropa_parada(com_tropa.partida, Fabrica.lista([Fabrica.infantaria(), Fabrica.infantaria()]),
			Posicao.na_rota(0, 10.0))
	com_tropa.tocar_no_mapa(com_tropa.desenho_de_tropas.area_na_tela(tropa, com_tropa.vista.camera).get_center())
	assert_eq(com_tropa.tropa_selecionada, tropa.id, "a tropa selecionada em %d" % altura)
	var antes := com_tropa.partida.comandos.size()
	com_tropa.tocar_no_mapa(com_tropa.vista.na_tela(fase.rotas[1][2]))
	var ordem := {}
	if com_tropa.partida.comandos.size() > antes:
		var comando: Comando = com_tropa.partida.comandos.back()
		ordem = {"nome": comando.nome, "dados": comando.dados}
	resultado["ordem"] = ordem
	return resultado


# --- O castelo do cenário, o disco dos pontos de torre e os enfeites ---

## Com cenário, o castelo é a arte do cenário, com as regras de hoje: 18 u de largura, a altura na
## proporção da arte (7,62, a mesma da arte de antes), a base no chão, recuada do portão, virado para a
## câmera e com descarte de alfa. A etiqueta sobe até a ponta do arco do portão da arte nova.
func test_com_cenario_o_castelo_e_a_arte_do_cenario_com_18_de_largura_e_a_altura_de_hoje() -> void:
	var vista := _vista()
	var fase := _praia()
	_montar_na(vista, fase)
	var castelo := vista.get_node("Castelo") as Sprite3D
	assert_not_null(castelo, "o castelo é um sprite")
	if castelo == null:
		return
	assert_same(castelo.texture, load(ARTE_DO_CASTELO_DA_PRAIA), "a arte do cenário")
	assert_same(castelo.texture, vista.cenario.arte_do_castelo)
	assert_almost_eq(castelo.pixel_size * castelo.texture.get_width(), VistaDoMapa.LARGURA_DO_CASTELO, 0.001)
	assert_almost_eq(castelo.pixel_size * castelo.texture.get_height(), ALTURA_DO_CASTELO_DESENHADO, 0.01)
	# Mudou em 26/12/2026, pedido do John (#301, o castelo de ponta a ponta): a base do corpo fica em cima da
	# faixa de baixo dos arredores (22 linhas na praia), e a etiqueta sobe junto; antes, no chão (0).
	var base := vista.cenario.base_dos_arredores_do_castelo
	assert_eq(base, 22)
	assert_eq(castelo.offset, Vector2(-castelo.texture.get_width() / 2.0, base), "a base em cima dos arredores, no meio")
	assert_false(castelo.centered)
	assert_eq(castelo.position, Vector3(fase.portao.x, 0, castelo.position.z))
	assert_gte(castelo.position.z, fase.portao.y + VistaDoMapa.RECUO_DA_MURALHA, "no recuo mínimo ou mais abaixo")
	assert_eq(castelo.billboard, BaseMaterial3D.BILLBOARD_ENABLED)
	assert_eq(castelo.alpha_cut, SpriteBase3D.ALPHA_CUT_DISCARD, "descarte, não mistura")
	var altura := VistaDoMapa.LARGURA_DO_CASTELO / castelo.texture.get_width() \
			* (castelo.texture.get_height() - LINHA_DA_ETIQUETA_NO_CASTELO_DA_PRAIA)
	assert_almost_eq(vista.altura_da_etiqueta(), altura, 0.0001, "a etiqueta na linha %d de 88" % LINHA_DA_ETIQUETA_NO_CASTELO_DA_PRAIA)
	assert_eq(vista.etiqueta_do_castelo.offset, Vector2(0, (altura + castelo.pixel_size * base) / DesenhoDeTropas.TAMANHO_DO_PIXEL))


## Os dados da arte do castelo moram no cenário, em linhas e colunas inteiras da arte: a linha da
## etiqueta (a ponta do arco) e o retângulo do portão do desenho (a porta com a moldura do arco), que o
## teste dos enfeites lê para saber o que não pode ser coberto.
func test_o_cenario_guarda_a_linha_da_etiqueta_e_o_portao_na_arte_do_castelo() -> void:
	var cenario := CenarioPintado.da_fase(&"praia_de_troia")
	assert_typeof(cenario.linha_da_etiqueta_no_castelo, TYPE_INT, "a linha é inteira")
	assert_eq(cenario.linha_da_etiqueta_no_castelo, LINHA_DA_ETIQUETA_NO_CASTELO_DA_PRAIA)
	assert_typeof(cenario.portao_no_castelo, TYPE_RECT2I)
	assert_eq(cenario.portao_no_castelo, PORTAO_NO_CASTELO_DA_PRAIA)
	var tamanho := Vector2i(cenario.arte_do_castelo.get_size())
	assert_true(Rect2i(Vector2i.ZERO, tamanho).encloses(cenario.portao_no_castelo), "dentro da arte")
	assert_eq(cenario.portao_no_castelo.end.y, tamanho.y, "o portão desce até a base")
	for enfeite: EnfeiteDoCenario in cenario.enfeites:
		assert_typeof(enfeite.linha_da_base, TYPE_INT, "a linha da base de %s é inteira" % enfeite.nome)


## Com cenário, cada ponto de torre da fase ganha o disco de arenito: um sprite deitado no chão (sem
## virar para a câmera), centrado no ponto, com 3 u de diâmetro, por cima da pintura; o disco liso some.
func test_com_cenario_cada_ponto_de_torre_tem_o_disco_deitado_e_o_liso_some() -> void:
	var vista := _vista()
	var fase := _praia()
	_montar_na(vista, fase)
	assert_false((vista.get_node("PontosDeTorre") as Node3D).visible, "o disco liso escondido")
	var discos := vista.get_node_or_null("DiscosDosPontosDeTorre")
	assert_not_null(discos)
	if discos == null:
		return
	assert_eq(discos.get_child_count(), fase.pontos_de_torre.size(), "um por ponto de torre")
	for i in mini(discos.get_child_count(), fase.pontos_de_torre.size()):
		var disco := discos.get_child(i) as Sprite3D
		var ponto := fase.pontos_de_torre[i]
		assert_not_null(disco, "o disco %d é um sprite" % i)
		if disco == null:
			continue
		assert_true(disco.is_visible_in_tree(), "disco %d à vista" % i)
		assert_same(disco.texture, load(ARTE_DO_DISCO_DA_PRAIA))
		assert_eq(disco.axis, Vector3.AXIS_Y, "deitado no chão")
		assert_eq(disco.billboard, BaseMaterial3D.BILLBOARD_DISABLED, "não vira para a câmera")
		assert_true(disco.centered, "centrado no ponto")
		assert_almost_eq(disco.pixel_size * disco.texture.get_width(), DIAMETRO_DO_DISCO, 0.0001)
		assert_almost_eq(disco.pixel_size * disco.texture.get_height(), DIAMETRO_DO_DISCO, 0.0001)
		assert_almost_eq(disco.global_position.x, ponto.x, 0.0001)
		assert_almost_eq(disco.global_position.z, ponto.y, 0.0001)
		assert_almost_eq(disco.global_position.y, Y_DO_DISCO, 0.00001)
		assert_false(disco.shaded)
		assert_eq(disco.texture_filter, BaseMaterial3D.TEXTURE_FILTER_NEAREST)
		assert_eq(disco.alpha_cut, SpriteBase3D.ALPHA_CUT_DISCARD, "descarte, não mistura")
	assert_eq(vista.cenario.diametro_do_disco, DIAMETRO_DO_DISCO)


## Os discos saem dos pontos de torre da fase (das regras), não do cenário: mudou um ponto, o disco vai
## junto, sem mexer na pintura.
func test_os_discos_seguem_os_pontos_de_torre_da_fase() -> void:
	var fase := FaseDeEnsaio.praia()
	var pontos := PackedVector2Array(fase.pontos_de_torre)
	pontos[0] += Vector2(1.5, -2.0)
	pontos.append(Vector2(0, 0))
	fase.pontos_de_torre = pontos
	var vista := _vista()
	_montar_na(vista, fase)
	var discos := vista.get_node_or_null("DiscosDosPontosDeTorre")
	assert_not_null(discos)
	if discos == null:
		return
	assert_eq(discos.get_child_count(), pontos.size())
	for i in mini(discos.get_child_count(), pontos.size()):
		var disco := discos.get_child(i) as Node3D
		assert_almost_eq(Vector2(disco.global_position.x, disco.global_position.z), pontos[i], Vector2(0.0001, 0.0001))


## Os enfeites (a tenda da esquerda; as tochas saíram em 22/12/2026) ficam nos lugares da
## tabela: sprites virados para a câmera, a base no chão, com descarte de alfa.
func test_com_cenario_os_enfeites_ficam_nos_lugares_da_tabela() -> void:
	var vista := _vista()
	_montar_na(vista, _praia())
	assert_eq(vista.cenario.enfeites.size(), ENFEITES_DA_PRAIA.size(), "os enfeites do cenário")
	var enfeites := vista.get_node_or_null("Enfeites")
	assert_not_null(enfeites)
	if enfeites == null:
		return
	assert_eq(enfeites.get_child_count(), ENFEITES_DA_PRAIA.size())
	for linha: Array in ENFEITES_DA_PRAIA:
		var sprite := enfeites.get_node_or_null(String(linha[0])) as Sprite3D
		assert_not_null(sprite, "o enfeite %s" % linha[0])
		if sprite == null:
			continue
		var textura := sprite.texture
		assert_same(textura, load(linha[1]), "a arte de %s" % linha[0])
		assert_eq(sprite.position, Vector3(linha[2], 0, linha[3]), "o lugar de %s" % linha[0])
		assert_almost_eq(sprite.pixel_size, PIXEL_DOS_ENFEITES, 0.0001, "o pixel de %s" % linha[0])
		var base: int = linha[4]
		assert_eq(sprite.offset, Vector2(-textura.get_width() / 2.0, -(textura.get_height() - 1 - base)),
				"a linha %d da arte no chão, no meio (%s)" % [base, linha[0]])
		assert_eq(sprite.flip_h, linha[5], "espelhado (%s)" % linha[0])
		assert_false(sprite.centered)
		assert_eq(sprite.billboard, BaseMaterial3D.BILLBOARD_ENABLED)
		assert_false(sprite.shaded)
		assert_eq(sprite.texture_filter, BaseMaterial3D.TEXTURE_FILTER_NEAREST)
		assert_eq(sprite.alpha_cut, SpriteBase3D.ALPHA_CUT_DISCARD, "descarte, não mistura")
		assert_true(sprite.is_visible_in_tree())
	# As tochas medem 4,39 u de altura.
	var tocha := enfeites.get_node_or_null("TochaDaEsquerda") as Sprite3D
	if tocha != null:
		assert_almost_eq(tocha.pixel_size * tocha.texture.get_height(), 4.39, 0.001)


## Sem cenário (a fábrica, a praia dos testes com o id da fábrica e a praia com o cenário anulado), o
## castelo e os pontos de torre são os de antes: a arte de antes, a etiqueta na linha 36 de 88, o disco
## liso à vista, sem disco-sprite e sem enfeite.
func test_sem_cenario_o_castelo_e_os_pontos_de_torre_sao_os_de_antes() -> void:
	var casos := {"fábrica": Fabrica.fase_de_teste(), "MapaDaPraia": MapaDaPraia.aplicar(Fabrica.fase_de_teste()),
			"praia anulada": _praia()}
	for nome: String in casos:
		var vista := _vista()
		if nome == "praia anulada":
			vista.cenario = null
		_montar_na(vista, casos[nome])
		var castelo := vista.get_node("Castelo") as Sprite3D
		assert_eq(castelo.texture.resource_path, VistaDoMapa.ARTE_DO_CASTELO, "a arte de antes (%s)" % nome)
		assert_almost_eq(castelo.pixel_size, VistaDoMapa.LARGURA_DO_CASTELO / castelo.texture.get_width(), 0.000001)
		assert_almost_eq(vista.altura_da_etiqueta(), ALTURA_DA_ETIQUETA_NA_ARTE_DE_ANTES, 0.0001, nome)
		assert_eq(vista.etiqueta_do_castelo.offset,
				Vector2(0, vista.altura_da_etiqueta() / DesenhoDeTropas.TAMANHO_DO_PIXEL), nome)
		assert_true((vista.get_node("PontosDeTorre") as Node3D).is_visible_in_tree(), "o disco liso (%s)" % nome)
		assert_null(vista.get_node_or_null("DiscosDosPontosDeTorre"), "sem disco-sprite (%s)" % nome)
		assert_null(vista.get_node_or_null("Enfeites"), "sem enfeite (%s)" % nome)
		assert_not_null(vista.get_node_or_null("Travessias/MarcoDoPortao"), "o marco dentro das travessias (%s)" % nome)


## O que se desenha no ponto de torre continua no lugar e por cima do disco-sprite, que fica embaixo em
## todos os estados (vazio; card de construir aberto; torre construída; torre evoluída): o véu do alcance
## (e o do próximo nível) e a torre, de raio menor que o do disco (sobra o anel do disco à vista). O
## disco está no passo opaco (descarte) e mais baixo que os véus; a torre fica de pé sobre ele. Também
## ficam acima dele o véu da tropa, o caminho da ordem, a rota tracejada e os avisos.
func test_com_cenario_o_que_se_desenha_no_ponto_de_torre_fica_por_cima_do_disco() -> void:
	var tela := await _tela(1920, FaseDeEnsaio.praia())
	var vista := tela.vista
	var i := 2
	var ponto := tela.partida.fase.pontos_de_torre[i]
	var discos := vista.get_node_or_null("DiscosDosPontosDeTorre")
	assert_not_null(discos)
	if discos == null:
		return
	var disco := discos.get_child(i) as Sprite3D
	var y_do_disco := disco.global_position.y
	var desenho := tela.desenho_de_torres
	var card := tela.get_node("%CardDaTorre") as Control
	# Vazio: só o disco.
	assert_true(disco.is_visible_in_tree(), "vazio: o disco à vista")
	assert_eq(desenho.pecas_visiveis(), 0, "vazio: nenhuma torre")
	assert_false(desenho.raio_visivel(), "vazio: sem véu")
	# O card de construir aberto: o véu do alcance da torre base, centrado no ponto, acima do disco.
	tela.tocar_no_mapa(vista.na_tela(ponto))
	assert_true(card.visible, "o card de construir abriu")
	assert_true(desenho.raio_visivel(), "o véu do alcance")
	assert_almost_eq(desenho.centro_do_raio(), ponto, Vector2(0.0001, 0.0001), "o véu no ponto")
	assert_gt(DesenhoDeTorres.Y_DO_RAIO - DesenhoDeTorres.ESPESSURA / 2.0, y_do_disco, "o véu acima do disco")
	assert_true(disco.is_visible_in_tree(), "com o card: o disco embaixo")
	# A torre construída (com o card aberto): a peça no ponto, de pé no chão, mais alta que o disco e
	# mais estreita que ele.
	tela.partida.economia.ouro = 100000
	assert_eq(tela.partida.construir_torre(i), Recusa.NENHUMA)
	tela._process(0.0)
	assert_eq(desenho.pecas_visiveis(), 1, "a torre à vista")
	assert_almost_eq(desenho.posicao_da_peca(0), ponto, Vector2(0.0001, 0.0001), "a torre no ponto")
	assert_gt(desenho.altura_da_peca(0), y_do_disco, "a torre acima do disco")
	assert_lt(desenho.raio_da_peca(0), vista.cenario.diametro_do_disco / 2.0, "sobra o anel do disco")
	assert_true(desenho.raio_visivel(), "o véu da torre construída")
	assert_true(disco.is_visible_in_tree(), "com a torre: o disco embaixo, como base")
	# A torre evoluída: mais alta, no mesmo ponto; o véu do próximo nível, se houver, também acima do disco.
	tela.partida.era = 99
	var altura_antes := desenho.altura_da_peca(0)
	assert_eq(tela.partida.evoluir_torre(i), Recusa.NENHUMA)
	tela._process(0.0)
	assert_gt(desenho.altura_da_peca(0), altura_antes, "a torre evoluída mais alta")
	assert_almost_eq(desenho.posicao_da_peca(0), ponto, Vector2(0.0001, 0.0001))
	assert_gt(DesenhoDeTorres.Y_DO_RAIO_DO_PROXIMO - DesenhoDeTorres.ESPESSURA / 2.0, y_do_disco, "o véu do próximo acima do disco")
	assert_true(disco.is_visible_in_tree(), "com a torre evoluída: o disco embaixo")
	# O resto do que se desenha no chão, também acima do disco.
	for nome_e_y in [["véu da tropa", DesenhoDaSelecao.Y_DO_RAIO - DesenhoDaSelecao.ESPESSURA / 2.0],
			["caminho da ordem", DesenhoDaSelecao.Y_DO_CAMINHO - DesenhoDaSelecao.ESPESSURA / 2.0],
			["rota tracejada", DesenhoDaRotaDaOnda.ALTURA - DesenhoDaRotaDaOnda.ESPESSURA / 2.0],
			["travessia que pisca", DesenhoDosAvisos.Y_DA_TRAVESSIA - DesenhoDosAvisos.ESPESSURA / 2.0]]:
		assert_gt(nome_e_y[1], y_do_disco, "%s acima do disco" % nome_e_y[0])
	assert_gt(y_do_disco, Y_DO_CHAO_PINTADO, "o disco acima da pintura")


## Com cenário, as travessias ficam escondidas (a pintura traz o caminho), mas o marco do portão, que
## mostra o alvo do inimigo (decisão #83), continua à vista, no portão. Com cenário ele é um aro (o disco
## liso destoaria sobre o calçamento pintado): o mesmo raio de fora, a cor do portão entre duas
## faixas escuras.
func test_com_cenario_as_travessias_somem_e_o_marco_do_portao_fica() -> void:
	var vista := _vista()
	var fase := _praia()
	_montar_na(vista, fase)
	var travessias := vista.get_node("Travessias") as Node3D
	assert_false(travessias.visible)
	for faixa: Node3D in travessias.get_children():
		assert_false(faixa.is_visible_in_tree(), "%s escondida" % faixa.name)
	var marco := vista.find_child("MarcoDoPortao", true, false) as MeshInstance3D
	assert_not_null(marco)
	if marco == null:
		return
	assert_true(marco.is_visible_in_tree(), "o marco do portão à vista")
	assert_almost_eq(marco.global_position.x, fase.portao.x, 0.0001)
	assert_almost_eq(marco.global_position.z, fase.portao.y, 0.0001)
	assert_almost_eq(marco.global_position.y, VistaDoMapa.Y_DO_ARO_DO_MARCO_DO_PORTAO, 0.00001)
	assert_eq(marco.mesh.get_surface_count(), 1, "uma superfície, a cor por vértice")
	# As faixas de fora para dentro: a cor muda duas vezes.
	var faixas: Array[Color] = []
	var raio_de_fora := 0.0
	var arrays := marco.mesh.surface_get_arrays(0)
	for cor: Color in arrays[Mesh.ARRAY_COLOR]:
		if faixas.is_empty() or faixas.back() != cor:
			faixas.append(cor)
	for vertice: Vector3 in arrays[Mesh.ARRAY_VERTEX]:
		raio_de_fora = maxf(raio_de_fora, Vector2(vertice.x, vertice.z).length())
	var esperadas: Array[Color] = []
	for cor in [ContornoEscuro.COR, VistaDoMapa.COR_DO_PORTAO, ContornoEscuro.COR]:
		esperadas.append(ContornoEscuro.em_8_bits(cor))
	assert_eq(faixas.size(), 3, "a cor do portão entre duas escuras")
	for i in mini(faixas.size(), 3):
		assert_true(faixas[i].is_equal_approx(esperadas[i]), "faixa %d: %s" % [i, faixas[i]])
	assert_almost_eq(raio_de_fora, VistaDoMapa.RAIO_DO_MARCO_DO_PORTAO, 0.0001, "o raio de fora é o do marco")


# --- De 1440 a 3000, nenhum canto da área de jogo mostra o fundo vazio ---

## O ponto do chão (x, z) que a câmera enxerga no ponto da tela; `Vector2.INF` se o raio não chega
## ao chão.
func _no_chao(vista: VistaDoMapa, ponto_da_tela: Vector2) -> Vector2:
	var origem := vista.camera.project_ray_origin(ponto_da_tela)
	var direcao := vista.camera.project_ray_normal(ponto_da_tela)
	if direcao.y > -VistaDoMapa.LIMIAR_DO_RAIO_PARALELO:
		return Vector2.INF
	var distancia := -origem.y / direcao.y
	if distancia < 0.0:
		return Vector2.INF
	var ponto := origem + direcao * distancia
	return Vector2(ponto.x, ponto.z)


## O texel da pintura sob o ponto do chão é opaco (o descarte de alfa não o some)? Fora do plano, não.
func _na_pintura(cenario: CenarioPintado, ponto: Vector2) -> bool:
	if _imagem_do_chao == null:
		_imagem_do_chao = cenario.textura_do_chao.get_image()
		if _imagem_do_chao.is_compressed():
			_imagem_do_chao.decompress()
	var r := cenario.retangulo_do_chao
	if ponto == Vector2.INF or not r.has_point(ponto):
		return false
	var u := clampi(floori((ponto.x - r.position.x) / r.size.x * _imagem_do_chao.get_width()), 0, _imagem_do_chao.get_width() - 1)
	var v := clampi(floori((ponto.y - r.position.y) / r.size.y * _imagem_do_chao.get_height()), 0, _imagem_do_chao.get_height() - 1)
	return _imagem_do_chao.get_pixel(u, v).a >= 0.5


## Os quatro cantos e os meios das quatro bordas da área de jogo (abaixo da barra do topo).
func _pontos_da_area_de_jogo(tela: TelaPartida, altura: int) -> Dictionary:
	var topo: float = tela.get_node("%BarraDoTopo").get_global_rect().end.y
	var meio := (topo + altura) / 2.0
	return {
		"canto de cima à esquerda": Vector2(0, topo), "canto de cima à direita": Vector2(1080, topo),
		"canto de baixo à esquerda": Vector2(0, altura), "canto de baixo à direita": Vector2(1080, altura),
		"meio de cima": Vector2(540, topo), "meio de baixo": Vector2(540, altura),
		"meio da esquerda": Vector2(0, meio), "meio da direita": Vector2(1080, meio),
	}


## Em cada altura, cada um dos oito pontos mostra a pintura opaca ou, onde ela não chega, a reserva (a
## cor de fundo, na cor da reserva, com o chão liso escondido); nunca o fundo escuro de antes. Em toda
## altura o meio da área de jogo e os quatro cantos dos limites da fase são pintura. A contagem por altura
## sai no registro do teste.
func test_de_1440_a_3000_cada_canto_e_meio_de_borda_mostra_a_pintura_ou_a_reserva() -> void:
	var linhas: Array[String] = []
	for altura: int in ALTURAS_DA_COBERTURA:
		var tela := await _tela(altura, _praia())
		var vista := tela.vista
		assert_not_null(vista.cenario, "a praia tem cenário em %d" % altura)
		if vista.cenario == null:
			return
		assert_eq(_cor_do_fundo(vista), vista.cenario.cor_da_reserva, "o fundo é a reserva em %d" % altura)
		assert_false((vista.get_node("Chao") as Node3D).visible or (vista.get_node("Mar") as Node3D).visible,
				"o chão liso escondido em %d" % altura)
		var na_pintura: Array[String] = []
		var na_reserva: Array[String] = []
		var pontos := _pontos_da_area_de_jogo(tela, altura)
		for nome: String in pontos:
			var ponto_da_tela: Vector2 = pontos[nome]
			if _na_pintura(vista.cenario, _no_chao(vista, ponto_da_tela)):
				na_pintura.append(nome)
			else:
				na_reserva.append(nome)
		var topo: float = tela.get_node("%BarraDoTopo").get_global_rect().end.y
		var meio_da_tela := Vector2(540, (topo + altura) / 2.0)
		var meio_pintado := _na_pintura(vista.cenario, _no_chao(vista, meio_da_tela))
		assert_true(meio_pintado, "o meio da área de jogo é pintura em %d" % altura)
		var limites := tela.partida.fase.limites
		for canto in [limites.position, Vector2(limites.end.x, limites.position.y), limites.end,
				Vector2(limites.position.x, limites.end.y)]:
			var na_tela := vista.na_tela(canto)
			assert_true(Rect2(0, topo, 1080, altura - topo).grow(0.5).has_point(na_tela), "o canto %s na área em %d" % [canto, altura])
			assert_true(_na_pintura(vista.cenario, _no_chao(vista, na_tela)), "o canto %s dos limites é pintura em %d" % [canto, altura])
		linhas.append("%d: pintura %d, reserva %d%s; meio %s" % [altura, na_pintura.size(), na_reserva.size(),
				(" (" + ", ".join(na_reserva) + ")") if not na_reserva.is_empty() else "",
				"pintura" if meio_pintado else "reserva"])
	gut.p("Cobertura dos 8 pontos da área de jogo, por altura:\n" + "\n".join(linhas))


## A área do mapa (os limites da fase) é toda pintura opaca: em nenhuma altura a reserva aparece dentro
## dela.
func test_a_pintura_cobre_os_limites_da_fase_inteiros() -> void:
	var cenario := CenarioPintado.da_fase(&"praia_de_troia")
	assert_not_null(cenario)
	if cenario == null:
		return
	var limites := _praia().limites
	var furos := 0
	var primeiro := Vector2.INF
	var x := limites.position.x
	while x <= limites.end.x + 0.0001:
		var z := limites.position.y
		while z <= limites.end.y + 0.0001:
			if not _na_pintura(cenario, Vector2(x, z)):
				furos += 1
				if primeiro == Vector2.INF:
					primeiro = Vector2(x, z)
			z += PASSO_DOS_LIMITES
		x += PASSO_DOS_LIMITES
	assert_eq(furos, 0, "pontos dos limites sem pintura (o primeiro: %s)" % primeiro)
