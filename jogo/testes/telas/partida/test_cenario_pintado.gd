extends "res://testes/apoio/base_de_tela.gd"
# O cenário pintado (#255): a fase que tem a pasta `res://arte/cenarios/<id>/` é desenhada com o chão
# pintado; as formas lisas que a pintura já traz ficam escondidas, e o chão liso fica por baixo, na cor
# da reserva. Fase sem cenário (as de fábrica dos testes) é desenhada como antes. O toque não depende
# do desenho.

const Fabrica := preload("res://testes/apoio/fabrica.gd")
const MapaDaPraia := preload("res://testes/apoio/mapa_da_praia.gd")
const FaseDeEnsaio := preload("res://testes/apoio/fase_de_ensaio.gd")
const ChaoNaTela := preload("res://testes/apoio/chao_na_tela.gd")
const ToqueDireto := preload("res://testes/apoio/toque_direto.gd")
const CENA := preload("res://telas/partida/tela_partida.tscn")

const AREA := Rect2(0, 200, 1080, 1600)
const CAMINHO_DO_CENARIO_DA_PRAIA := "res://arte/cenarios/praia_de_troia/cenario.tres"
const TEXTURA_DO_CHAO_DA_PRAIA := "res://arte/cenarios/praia_de_troia/chao.png"
## O plano do chão pintado no mundo (do `.json` da textura, lote 6).
const RETANGULO_DO_CHAO_DA_PRAIA := Rect2(-29.9032, -120.6106, 59.8238, 160.5798)
const Y_DO_CHAO_PINTADO := 0.001
## As formas lisas que a pintura substitui (escondidas com cenário) e as que ficam como estão.
const ESCONDIDOS_COM_CENARIO := ["Rotas", "AreaDoCastelo", "BordaDoCastelo", "Travessias"]
const VISIVEIS_SEMPRE := ["Chao", "Mar", "PontosDeTorre", "Castelo", "EtiquetaDoCastelo"]
## As alturas de tela da cobertura: as dos testes do enquadramento (`test_mapa_nas_telas_altas.gd`) e,
## abaixo de 1876, as de `test_tropas_no_fim_das_rotas.gd`.
const ALTURAS_DA_COBERTURA := [1440, 1700, 1780, 1800, 1876, 1920, 1921, 2000, 2160, 2340, 2400, 2520, 2600, 2800, 2900, 3000]
## Da tela de referência para cima, a pintura cobre o meio da área de jogo.
const ALTURA_DE_REFERENCIA := 1920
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


func _cor(vista: VistaDoMapa, nome: String) -> Color:
	return ((vista.get_node(nome) as MeshInstance3D).mesh.material as StandardMaterial3D).albedo_color


# --- Passo 1: sem cenário, o desenho liso de antes ---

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


# --- Passo 2: a praia, com o chão pintado ---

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
## de alfa ele iria para o transparente e mudaria a ordem com os corpos e os véus de alcance).
func test_o_material_do_chao_pintado_e_sem_luz_sem_filtro_e_com_descarte_de_alfa() -> void:
	var vista := _vista()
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


func test_com_cenario_as_formas_lisas_da_pintura_ficam_escondidas_e_o_chao_liso_fica_na_cor_da_reserva() -> void:
	var vista := _vista()
	_montar_na(vista, _praia())
	for nome in ESCONDIDOS_COM_CENARIO:
		var no := vista.get_node_or_null(nome) as Node3D
		assert_not_null(no, "%s continua existindo" % nome)
		if no != null:
			assert_false(no.visible, "%s escondido" % nome)
	for nome in VISIVEIS_SEMPRE:
		assert_true((vista.get_node(nome) as Node3D).visible, "%s visível" % nome)
	assert_eq(_cor(vista, "Chao"), Color8(90, 122, 5), "a areia na cor da reserva")
	assert_eq(_cor(vista, "Mar"), Color8(90, 122, 5), "o mar na cor da reserva")
	assert_eq(vista.get_node("PontosDeTorre").get_child_count(), _praia().pontos_de_torre.size())


## O chão liso (a reserva) fica abaixo do plano pintado, e o plano abaixo de tudo o que era desenhado
## por cima do chão.
func test_o_chao_pintado_fica_entre_a_reserva_e_o_que_se_desenha_por_cima() -> void:
	var vista := _vista()
	_montar_na(vista, _praia())
	assert_lt(_alto_da_reserva(vista), Y_DO_CHAO_PINTADO)
	var ponto := vista.get_node("PontosDeTorre").get_child(0) as MeshInstance3D
	assert_gt(ponto.position.y + VistaDoMapa.ALTURA_DO_PONTO_DE_TORRE / 2.0, Y_DO_CHAO_PINTADO, "o disco do ponto de torre por cima")
	assert_gt(DesenhoDaRotaDaOnda.ALTURA - DesenhoDaRotaDaOnda.ESPESSURA / 2.0, Y_DO_CHAO_PINTADO, "a rota tracejada por cima")


## O y do alto do chão liso (a areia e o mar), como foi montado.
func _alto_da_reserva(vista: VistaDoMapa) -> float:
	var alto := -INF
	for nome in ["Chao", "Mar"]:
		var no := vista.get_node(nome) as MeshInstance3D
		alto = maxf(alto, no.position.y + (no.mesh as BoxMesh).size.y / 2.0)
	return alto


## A reserva não briga com a pintura no desenho, nem longe: na captura de 1920, com a reserva logo
## abaixo (o alto a 0, a pintura a 0,001), o alto da tela, onde o chão fica a uns 190 u da câmera, saía
## listrado (a água da pintura e a reserva se alternando). Em cada altura, no ponto do chão mais longe
## que a área de jogo mostra (o meio da borda de cima), a distância entre os dois ao longo do raio da
## câmera é pelo menos dez degraus do buffer de profundidade de 24 bits ali (d² / (near · 2²⁴), com o
## far bem maior que o near).
func test_a_reserva_fica_longe_o_bastante_da_pintura_para_nao_brigar_no_desenho() -> void:
	for altura in [1440, 1920, 3000]:
		var tela := await _tela(altura, _praia())
		var vista := tela.vista
		var topo: float = tela.get_node("%BarraDoTopo").get_global_rect().end.y
		for ponto_da_tela in [Vector2(540, topo), Vector2(540, 0)]:
			var origem := vista.camera.project_ray_origin(ponto_da_tela)
			var direcao := vista.camera.project_ray_normal(ponto_da_tela)
			var distancia := -origem.y / direcao.y
			var degrau := distancia * distancia / (vista.camera.near * pow(2.0, 24))
			var vao_no_raio := (Y_DO_CHAO_PINTADO - _alto_da_reserva(vista)) / absf(direcao.y)
			assert_gt(vao_no_raio, 10.0 * degrau, "em %d, %s: a %.0f u da câmera" % [altura, ponto_da_tela, distancia])


func test_um_teste_pode_anular_o_cenario_antes_de_montar() -> void:
	var vista := _vista()
	vista.cenario = null
	_montar_na(vista, _praia())
	assert_null(vista.cenario)
	assert_null(vista.get_node_or_null("ChaoPintado"))
	for nome in ESCONDIDOS_COM_CENARIO:
		assert_true((vista.get_node(nome) as Node3D).visible, "%s visível sem cenário" % nome)
	assert_eq(_cor(vista, "Chao"), VistaDoMapa.COR_DO_CHAO)


func test_um_teste_pode_trocar_o_cenario_antes_de_montar() -> void:
	var outro := (load(CAMINHO_DO_CENARIO_DA_PRAIA) as CenarioPintado).duplicate() as CenarioPintado
	outro.cor_da_reserva = Color(0.1, 0.2, 0.3)
	var vista := _vista()
	vista.cenario = outro
	_montar_na(vista, Fabrica.fase_de_teste())
	assert_same(vista.cenario, outro)
	assert_not_null(vista.get_node_or_null("ChaoPintado"))
	assert_eq(_cor(vista, "Chao"), Color(0.1, 0.2, 0.3))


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
		for chave in ["torres", "castelo", "ordem"]:
			assert_eq(resultados[0][chave], resultados[1][chave], "%s em %d" % [chave, altura])
		assert_eq(resultados[0]["torres"], [0, 1, 2, 3], "cada ponto de torre abre o card dele em %d" % altura)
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


# --- Passo 3: de 1440 a 3000, nenhum canto da área de jogo mostra o fundo vazio ---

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


## Em cada altura, cada um dos oito pontos mostra a pintura opaca ou, onde ela não chega, a reserva (o
## chão liso desenhado por baixo, visível); nunca o fundo vazio. Da altura de referência para cima, o
## meio da área de jogo é pintura. A contagem por altura sai no registro do teste.
func test_de_1440_a_3000_cada_canto_e_meio_de_borda_mostra_a_pintura_ou_a_reserva() -> void:
	var linhas: Array[String] = []
	for altura: int in ALTURAS_DA_COBERTURA:
		var tela := await _tela(altura, _praia())
		var vista := tela.vista
		assert_not_null(vista.cenario, "a praia tem cenário em %d" % altura)
		if vista.cenario == null:
			return
		assert_true((vista.get_node("Chao") as Node3D).visible and (vista.get_node("Mar") as Node3D).visible,
				"a reserva é desenhada em %d" % altura)
		var na_pintura: Array[String] = []
		var na_reserva: Array[String] = []
		var pontos := _pontos_da_area_de_jogo(tela, altura)
		for nome: String in pontos:
			var ponto_da_tela: Vector2 = pontos[nome]
			if _na_pintura(vista.cenario, _no_chao(vista, ponto_da_tela)):
				na_pintura.append(nome)
			elif ChaoNaTela.tem_chao_em(vista, ponto_da_tela):
				na_reserva.append(nome)
			else:
				fail_test("%d: o %s (%s) não mostra nem a pintura nem a reserva" % [altura, nome, ponto_da_tela])
		var topo: float = tela.get_node("%BarraDoTopo").get_global_rect().end.y
		var meio_da_tela := Vector2(540, (topo + altura) / 2.0)
		var meio_pintado := _na_pintura(vista.cenario, _no_chao(vista, meio_da_tela))
		if altura >= ALTURA_DE_REFERENCIA:
			assert_true(meio_pintado, "o meio da área de jogo é pintura em %d" % altura)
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
