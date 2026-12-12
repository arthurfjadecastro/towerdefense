extends "res://testes/apoio/base_de_tela.gd"
# O que se desenha por cima do mapa pintado continua legível (#255, tarefa 4). A regra: a cor que carrega
# a informação, ou o contorno dela, tem razão de contraste de pelo menos 3 para 1 (WCAG 2) contra cada
# fundo de referência da pintura; o texto da barra do topo, 4,5 para 1 contra a faixa dele sobre cada
# fundo. Uma peça translúcida (véu) vale pela mistura dela sobre o fundo, ou pelo aro dela. As cores são
# lidas do código (constantes e nós montados), não digitadas aqui.

const Contraste := preload("res://testes/apoio/contraste.gd")
const CENA := preload("res://telas/partida/tela_partida.tscn")

## Os fundos de referência da pintura (levantamento, seção C; a cachoeira e a pedra do alto do mapa, para a
## barra do topo).
const GRAMA := Color8(90, 122, 5)
const TERRA := Color8(196, 124, 66)
const AGUA := Color8(60, 133, 191)
const CACHOEIRA := Color8(235, 240, 245)
const PEDRA := Color8(120, 110, 95)
## O calçamento claro logo abaixo do portão, na pintura (`chao.png`, a cor mais comum num raio de 1 u em
## volta de (0; 30)). O marco do portão fica sobre a terra e encosta nele.
const CALCAMENTO := Color8(218, 183, 138)
const FUNDOS_DO_CHAO := {"grama": GRAMA, "terra": TERRA, "água": AGUA}
const FUNDOS_DO_MARCO := {"grama": GRAMA, "terra": TERRA, "água": AGUA, "calçamento": CALCAMENTO}
const FUNDOS_DO_TOPO := {"grama": GRAMA, "terra": TERRA, "água": AGUA, "cachoeira": CACHOEIRA, "pedra": PEDRA}
const MINIMO := 3.0
const MINIMO_DO_TEXTO := 4.5
## O escudo azul no alto do arco do portão, em linhas de `castelo.png` (de cima, a partir de 0): da 18 à 25.
## A tinta da etiqueta `Castelo` não pode subir nele.
const ULTIMA_LINHA_DO_ESCUDO := 25
## Folga, em linhas da arte, entre o escudo e o alto da tinta da etiqueta.
const FOLGA_DO_ESCUDO := 1.0

var _vp: SubViewport


# --- O ajudante do contraste: três pares conhecidos ---

func test_preto_e_branco_dao_21() -> void:
	assert_almost_eq(Contraste.razao(Color.BLACK, Color.WHITE), 21.0, 0.001)
	assert_almost_eq(Contraste.razao(Color.WHITE, Color.BLACK), 21.0, 0.001, "a ordem não importa")


func test_cinza_medio_contra_branco_da_3_95() -> void:
	# #808080 contra #FFFFFF: 3,95 para 1, o valor das calculadoras de contraste.
	assert_almost_eq(Contraste.razao(Color8(128, 128, 128), Color.WHITE), 3.95, 0.005)


func test_a_mesma_cor_da_1() -> void:
	assert_almost_eq(Contraste.razao(TERRA, TERRA), 1.0, 0.0001)


func test_a_mistura_pelo_alfa() -> void:
	var meio := Contraste.sobre(Color(1, 1, 1, 0.5), Color.BLACK)
	assert_almost_eq(meio.r, 0.5, 0.0001)
	assert_eq(meio.a, 1.0, "a mistura é opaca")
	assert_eq(Contraste.sobre(Color(1, 0, 0), TERRA), Color(1, 0, 0), "opaca, cobre o fundo")


# --- Montagem: cada elemento e as cores que ele usa ---

func _fase() -> FichaFase:
	return Catalogo.fase(&"praia_de_troia")


func _tela() -> TelaPartida:
	_vp = SubViewport.new()
	_vp.size = Vector2i(1080, 1920)
	add_child_autofree(_vp)
	var tela: TelaPartida = CENA.instantiate()
	_vp.add_child(tela)
	tela.set_process(false)
	await wait_process_frames(2)
	return tela


## A cor do material de uma peça (o do nó ou o da malha).
func _cor_do_material(no: MeshInstance3D) -> Color:
	var material := no.material_override as StandardMaterial3D
	if material == null and no.mesh is PrimitiveMesh:
		material = (no.mesh as PrimitiveMesh).material as StandardMaterial3D
	if material == null and no.mesh != null and no.mesh.get_surface_count() > 0:
		material = no.mesh.surface_get_material(0) as StandardMaterial3D
	return material.albedo_color


## As cores de uma peça: a dela e as do contorno e do aro, se ela tem.
func _cores_da_peca(peca: MeshInstance3D) -> Array[Color]:
	var cores: Array[Color] = [_cor_do_material(peca)]
	for nome in ["Contorno", "Aro"]:
		var filho := peca.get_node_or_null(nome) as MeshInstance3D
		if filho != null:
			cores.append(_cor_do_material(filho))
	return cores


## As cores de todas as superfícies da malha (o marco do portão em aro tem mais de uma).
func _cores_das_superficies(peca: MeshInstance3D) -> Array[Color]:
	if peca.mesh is PrimitiveMesh:
		return [_cor_do_material(peca)]
	var cores: Array[Color] = []
	for i in peca.mesh.get_surface_count():
		cores.append((peca.mesh.surface_get_material(i) as StandardMaterial3D).albedo_color)
	return cores


## A cor e o contorno de um texto 3D (o contorno só conta se tem largura).
func _cores_do_rotulo(rotulo: Label3D) -> Array[Color]:
	var cores: Array[Color] = [rotulo.modulate]
	if rotulo.outline_size > 0:
		cores.append(rotulo.outline_modulate)
	return cores


## Os elementos que se desenham no chão (ou sobre o mapa), cada um com as cores que carregam a
## informação: [nome, cores, fundos].
func _elementos_do_mapa() -> Array:
	var fase := _fase()
	var lista := []

	var rota := add_child_autofree(DesenhoDaRotaDaOnda.new()) as DesenhoDaRotaDaOnda
	rota.montar(Mapa.new(fase))
	rota.mostrar(0)
	var traco: MeshInstance3D = null
	for filho in rota.get_children():
		if filho is MeshInstance3D and filho.visible:
			traco = filho
			break
	lista.append(["rota tracejada", _cores_da_peca(traco), FUNDOS_DO_CHAO])

	var selecao := add_child_autofree(DesenhoDaSelecao.new()) as DesenhoDaSelecao
	selecao.mostrar_raio(Vector2.ZERO, 4.0)
	selecao.mostrar_caminho(PackedVector2Array([Vector2(0, 0), Vector2(0, 5)]))
	lista.append(["véu da tropa selecionada", _cores_da_peca(selecao.get_node("Raio")), FUNDOS_DO_CHAO])
	lista.append(["caminho da ordem", _cores_da_peca(selecao.get_node("Caminho/Faixa0")), FUNDOS_DO_CHAO])

	var torres := add_child_autofree(DesenhoDeTorres.new()) as DesenhoDeTorres
	torres.mostrar_raio(Vector2.ZERO, 4.5, 6.0)
	lista.append(["véu da torre", _cores_da_peca(torres.get_node("Raio")), FUNDOS_DO_CHAO])
	lista.append(["véu do próximo nível", _cores_da_peca(torres.get_node("RaioDoProximo")), FUNDOS_DO_CHAO])

	for estado in ["número da tropa", "número da tropa selecionada", "número sob flechas"]:
		var tropas := add_child_autofree(DesenhoDeTropas.new()) as DesenhoDeTropas
		if estado == "número da tropa selecionada":
			tropas.destacar(1)
		elif estado == "número sob flechas":
			tropas.marcar_sob_flechas([1] as Array[int])
		tropas._desenhar_numero(1, Vector3.ZERO)
		var numero: Label3D = tropas.get_children().filter(func(c: Node) -> bool: return c is Label3D)[0]
		lista.append([estado, _cores_do_rotulo(numero), FUNDOS_DO_CHAO])

	var avisos := add_child_autofree(DesenhoDosAvisos.new()) as DesenhoDosAvisos
	avisos.montar(fase)
	lista.append(["marcador de vida no portão", _cores_da_peca(avisos.get_node("MarcadorDeVida")), FUNDOS_DO_CHAO])
	lista.append(["texto do marcador", _cores_do_rotulo(avisos.get_node("TextoDoMarcador")), FUNDOS_DO_CHAO])
	lista.append(["travessia que pisca", _cores_da_peca(avisos.get_node("TravessiaVermelha0")), FUNDOS_DO_CHAO])
	lista.append(["linha até o atirador", _cores_da_peca(avisos._linha(0)), FUNDOS_DO_CHAO])

	var constantes := BarrasDeVida.new()
	var mapa_de_constantes: Dictionary = constantes.get_script().get_script_constant_map()
	constantes.free()
	var contorno_da_barra: Array[Color] = []
	if mapa_de_constantes.has("COR_DO_CONTORNO"):
		contorno_da_barra.append(mapa_de_constantes["COR_DO_CONTORNO"])
	lista.append(["barra de vida do jogador", [BarrasDeVida.COR_DO_JOGADOR] + contorno_da_barra, FUNDOS_DO_CHAO])
	lista.append(["barra de vida do inimigo", [BarrasDeVida.COR_DO_INIMIGO] + contorno_da_barra, FUNDOS_DO_CHAO])
	return lista


## O melhor contraste, sobre `fundo`, entre as cores do elemento (cada uma misturada pelo alfa dela).
static func _contraste_sobre(cores: Array, fundo: Color) -> float:
	var melhor := 0.0
	for cor: Color in cores:
		melhor = maxf(melhor, Contraste.razao(Contraste.sobre(cor, fundo), fundo))
	return melhor


func _conferir(nome: String, cores: Array, fundos: Dictionary, minimo: float) -> String:
	var linha := "%-30s" % nome
	for chave: String in fundos:
		var valor := _contraste_sobre(cores, fundos[chave])
		linha += "  %s %5.2f" % [chave, valor]
		assert_true(valor >= minimo, "%s sobre %s: %.2f (mínimo %.1f)" % [nome, chave, valor, minimo])
	return linha


# --- A regra ---

func test_o_que_se_desenha_no_chao_aparece_sobre_grama_terra_e_agua() -> void:
	var tabela := PackedStringArray()
	for elemento in _elementos_do_mapa():
		tabela.append(_conferir(elemento[0], elemento[1], elemento[2], MINIMO))
	gut.p("Contraste (melhor entre a cor e o contorno):\n" + "\n".join(tabela))


func test_o_marco_do_portao_e_a_etiqueta_castelo_aparecem_sobre_a_pintura() -> void:
	var tela := await _tela()
	var vista := tela.vista
	assert_not_null(vista.cenario, "a praia tem cenário")
	var marco := vista.find_child("MarcoDoPortao", true, false) as MeshInstance3D
	var tabela := PackedStringArray()
	tabela.append(_conferir("marco do portão", _cores_das_superficies(marco), FUNDOS_DO_MARCO, MINIMO))
	tabela.append(_conferir("etiqueta Castelo", _cores_do_rotulo(vista.etiqueta_do_castelo), FUNDOS_DO_CHAO, MINIMO))
	gut.p("\n".join(tabela))


## A barra do topo: o texto (normal, as vidas em vermelho e o aviso da pausa tática) sobre a faixa dela, e
## a faixa sobre cada fundo do alto do mapa. Sem faixa, o texto fica direto sobre o fundo.
func test_o_texto_da_barra_do_topo_aparece_sobre_a_faixa_dela() -> void:
	var tela := await _tela()
	var barra := tela.get_node("%BarraDoTopo") as BarraDoTopo
	var faixa := Color(0, 0, 0, 0)
	if barra.has_method("cor_da_faixa"):
		faixa = barra.cor_da_faixa()
	assert_gt(faixa.a, 0.0, "a barra tem faixa")
	var onda := tela.get_node("%Onda") as Label
	var textos := {
		"Vidas, Comida e Ouro": (tela.get_node("%Vidas") as Label).get_theme_color("font_color"),
		"linha da onda": onda.get_theme_color("font_color"),
	}
	barra.destacar_vidas(true)
	textos["vidas que caíram"] = barra.cor_das_vidas()
	barra.mostrar_o_aviso(BarraDoTopo.Aviso.PAUSA_TATICA, true)
	textos["aviso da pausa tática"] = onda.get_theme_color("font_color")
	var tabela := PackedStringArray()
	for nome: String in textos:
		var linha := "%-30s" % nome
		for chave: String in FUNDOS_DO_TOPO:
			var por_tras := Contraste.sobre(faixa, FUNDOS_DO_TOPO[chave])
			var valor := Contraste.razao(textos[nome], por_tras)
			linha += "  %s %5.2f" % [chave, valor]
			assert_true(valor >= MINIMO_DO_TEXTO, "%s sobre %s: %.2f (mínimo 4,5)" % [nome, chave, valor])
		tabela.append(linha)
	gut.p("Texto da barra do topo sobre a faixa:\n" + "\n".join(tabela))


## A faixa cobre os textos, fica dentro da barra (não cresce sobre o mapa) e não passa por baixo dos botões.
func test_a_faixa_da_barra_cobre_os_textos_e_nao_os_botoes() -> void:
	var tela := await _tela()
	var barra := tela.get_node("%BarraDoTopo") as BarraDoTopo
	assert_true(barra.has_method("faixas"), "a barra tem faixa")
	if not barra.has_method("faixas"):
		return
	var faixas: Array[Rect2] = []
	for faixa: Rect2 in barra.faixas():
		faixas.append(Rect2(faixa.position + barra.global_position, faixa.size))
	assert_gt(faixas.size(), 0)
	var area_da_barra := barra.get_global_rect()
	for faixa in faixas:
		assert_true(faixa.position.y >= area_da_barra.position.y - 0.5, "a faixa não sobe além da barra: %s" % faixa)
		assert_true(faixa.end.y <= area_da_barra.end.y + 0.5, "a faixa não desce sobre o mapa: %s em %s" % [faixa, area_da_barra])
		for nome in ["BotaoMenu", "BotaoPausaTatica", "BotaoVelocidade"]:
			var botao := (tela.get_node("%" + nome) as Control).get_global_rect()
			assert_false(faixa.intersects(botao), "a faixa %s não passa por baixo de %s %s" % [faixa, nome, botao])
	for nome in ["Vidas", "Comida", "Ouro", "Onda"]:
		var texto := (tela.get_node("%" + nome) as Control).get_global_rect()
		var coberto := faixas.any(func(faixa: Rect2) -> bool: return faixa.encloses(texto))
		assert_true(coberto, "%s %s dentro de uma faixa %s" % [nome, texto, faixas])


## A tinta da etiqueta `Castelo` (o alto das letras mais altas, com o contorno) fica abaixo do escudo azul
## do arco, com folga: medido em linhas da arte do castelo, pelos glifos da fonte.
func test_a_etiqueta_castelo_nao_encosta_no_escudo_do_arco() -> void:
	var tela := await _tela()
	var vista := tela.vista
	var arte := vista.cenario.arte_do_castelo
	var pixel_da_arte := VistaDoMapa.LARGURA_DO_CASTELO / arte.get_width()
	var linha_do_meio := arte.get_height() - vista.altura_da_etiqueta() / pixel_da_arte
	var etiqueta := vista.etiqueta_do_castelo
	var tinta := _tinta_acima_do_meio(etiqueta) * etiqueta.pixel_size / pixel_da_arte
	var alto_da_tinta := linha_do_meio - tinta
	gut.p("etiqueta: meio na linha %.2f, tinta sobe %.2f linhas, alto na %.2f; o escudo termina na %d" % [
			linha_do_meio, tinta, alto_da_tinta, ULTIMA_LINHA_DO_ESCUDO])
	assert_true(alto_da_tinta >= ULTIMA_LINHA_DO_ESCUDO + 1 + FOLGA_DO_ESCUDO,
			"o alto da tinta (linha %.2f) abaixo do escudo (fim na %d) com folga" % [alto_da_tinta, ULTIMA_LINHA_DO_ESCUDO])


## Quanto a tinta do texto sobe acima do meio do rótulo, em px da fonte: o `Label3D` centra no `offset` a
## caixa do texto (da subida à descida da fonte), então a linha de base fica (subida - descida) / 2 abaixo
## do meio; a tinta vai da linha de base até o alto do glifo mais alto, mais metade do contorno.
func _tinta_acima_do_meio(rotulo: Label3D) -> float:
	var fonte := ThemeDB.fallback_font
	var servidor := TextServerManager.get_primary_interface()
	var forma := servidor.create_shaped_text()
	servidor.shaped_text_add_string(forma, rotulo.text, fonte.get_rids(), rotulo.font_size)
	servidor.shaped_text_shape(forma)
	var tamanho := Vector2i(rotulo.font_size, 0)
	var acima_da_base := 0.0
	for glifo: Dictionary in servidor.shaped_text_get_glyphs(forma):
		servidor.font_render_glyph(glifo.font_rid, tamanho, glifo.index)
		acima_da_base = maxf(acima_da_base, -servidor.font_get_glyph_offset(glifo.font_rid, tamanho, glifo.index).y)
	servidor.free_rid(forma)
	var base_abaixo_do_meio := (fonte.get_ascent(rotulo.font_size) - fonte.get_descent(rotulo.font_size)) / 2.0
	return acima_da_base - base_abaixo_do_meio + rotulo.outline_size / 2.0
