extends "res://testes/apoio/base_de_tela.gd"
# O que se desenha por cima do mapa pintado continua legível (#255). A regra: a cor que carrega
# a informação, ou o contorno dela, tem razão de contraste de pelo menos 3 para 1 (WCAG 2) contra cada
# fundo de referência da pintura; o texto da barra do topo, 4,5 para 1 contra o contorno dele (que o isola
# de qualquer fundo; a faixa atrás é só apoio). Uma peça translúcida (véu) vale pela mistura dela sobre o
# fundo, ou pelo aro dela. As cores são lidas do código (constantes, nós montados e as cores por vértice
# das malhas), não digitadas aqui.

const Contraste := preload("res://testes/apoio/contraste.gd")
const FaseDeEnsaio := preload("res://testes/apoio/fase_de_ensaio.gd")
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
## Folga, em linhas da arte, entre o alto da muralha e o alto da tinta da etiqueta `Castelo`.
const FOLGA_DA_MURALHA := 1.0
## Quanto o marco do portão fica, no mínimo, acima do alto do que passa por ele (em u): no mesmo plano
## (0,06 + 0,01 dá 0,0699999 em ponto flutuante, "abaixo" de 0,07) as peças brigam no desenho.
const FOLGA_DE_ALTURA := 0.001

var _vp: SubViewport


## O marco do portão fica por cima do alto da travessia vermelha do aviso e do caminho da ordem, que passam
## por ele: com cenário (o aro, plano) e sem cenário (o disco liso). Lido das constantes e do nó montado.
func test_o_marco_do_portao_fica_acima_da_travessia_do_aviso_e_do_caminho() -> void:
	var travessia := DesenhoDosAvisos.Y_DA_TRAVESSIA + DesenhoDosAvisos.ESPESSURA / 2.0
	var caminho := DesenhoDaSelecao.Y_DO_CAMINHO + DesenhoDaSelecao.ESPESSURA / 2.0
	var sem_cenario := FaseDeEnsaio.praia()
	sem_cenario.id = &"praia_sem_cenario"
	for fase: FichaFase in [_fase(), sem_cenario]:
		var vp := SubViewport.new()
		vp.size = Vector2i(1080, 1920)
		add_child_autofree(vp)
		var vista := VistaDoMapa.new()
		vp.add_child(vista)
		vista.montar(fase, Mapa.new(fase))
		var marco := vista.find_child("MarcoDoPortao", true, false) as MeshInstance3D
		var alto := marco.global_position.y + marco.mesh.get_aabb().end.y
		var nome := "com cenário" if vista.cenario != null else "sem cenário"
		gut.p("marco %s: alto %.3f; travessia %.3f; caminho %.3f" % [nome, alto, travessia, caminho])
		assert_gt(alto, travessia + FOLGA_DE_ALTURA, "o marco (%s) acima da travessia do aviso" % nome)
		assert_gt(alto, caminho + FOLGA_DE_ALTURA, "o marco (%s) acima do caminho da ordem" % nome)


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


## As cores de uma peça, como aparecem: a albedo do material vezes cada cor por vértice da malha (o miolo,
## o contorno, o aro: `ContornoEscuro`); sem cor por vértice, só a albedo. Uma malha pronta do Godot
## (`PrimitiveMesh`) pode trazer o material nela.
func _cores_da_peca(peca: MeshInstance3D) -> Array[Color]:
	var material := peca.material_override as StandardMaterial3D
	if material == null and peca.mesh is PrimitiveMesh:
		material = (peca.mesh as PrimitiveMesh).material as StandardMaterial3D
	var albedo := material.albedo_color
	var arrays := peca.mesh.surface_get_arrays(0) if peca.mesh is ArrayMesh else []
	if arrays.is_empty() or arrays[Mesh.ARRAY_COLOR] == null or not material.vertex_color_use_as_albedo:
		return [albedo]
	var cores: Array[Color] = []
	for cor in ContornoEscuro.cores(peca.mesh):
		cores.append(albedo * cor)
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

	assert_gt(BarrasDeVida.LARGURA_DO_CONTORNO, 0.0, "a barra de vida tem contorno")
	lista.append(["barra de vida do jogador", [BarrasDeVida.COR_DO_JOGADOR, BarrasDeVida.COR_DO_CONTORNO], FUNDOS_DO_CHAO])
	lista.append(["barra de vida do inimigo", [BarrasDeVida.COR_DO_INIMIGO, BarrasDeVida.COR_DO_CONTORNO], FUNDOS_DO_CHAO])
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
	tabela.append(_conferir("marco do portão", _cores_da_peca(marco), FUNDOS_DO_MARCO, MINIMO))
	tabela.append(_conferir("etiqueta Castelo", _cores_do_rotulo(vista.etiqueta_do_castelo), FUNDOS_DO_CHAO, MINIMO))
	gut.p("\n".join(tabela))


## A barra do topo: cada texto (Vidas, Comida, Ouro, a linha da onda, as vidas em vermelho e o aviso da
## pausa tática) tem contorno, e a cor dele contra a do contorno dá 4,5 para 1 ou mais: o contorno o isola
## de qualquer fundo do alto do mapa. A faixa atrás é só apoio (a tabela mostra, para informação, o texto
## sobre a faixa misturada a cada fundo).
func test_o_texto_da_barra_do_topo_tem_contorno_que_o_separa_do_fundo() -> void:
	var tela := await _tela()
	var barra := tela.get_node("%BarraDoTopo") as BarraDoTopo
	var faixa := barra.cor_da_faixa()
	var onda := tela.get_node("%Onda") as Label
	var rotulos := {}
	for nome in ["Vidas", "Comida", "Ouro", "Tropas"]:
		rotulos[nome] = tela.get_node("%" + nome) as Label
	rotulos["linha da onda"] = onda
	var tabela := PackedStringArray()
	for nome: String in rotulos:
		tabela.append(_conferir_o_texto(nome, rotulos[nome], faixa))
	barra.destacar_vidas(true)
	tabela.append(_conferir_o_texto("vidas que caíram", rotulos["Vidas"], faixa))
	barra.mostrar_o_aviso(BarraDoTopo.Aviso.PAUSA_TATICA, true)
	tabela.append(_conferir_o_texto("aviso da pausa tática", onda, faixa))
	gut.p("Texto da barra do topo (contra o contorno; sobre a faixa em cada fundo, só informação):\n"
			+ "\n".join(tabela))


func _conferir_o_texto(nome: String, rotulo: Label, faixa: Color) -> String:
	var cor := rotulo.get_theme_color("font_color")
	var contorno := rotulo.get_theme_color("font_outline_color")
	var largura := rotulo.get_theme_constant("outline_size")
	assert_gt(largura, 0, "%s tem contorno" % nome)
	var valor := Contraste.razao(cor, contorno)
	assert_true(valor >= MINIMO_DO_TEXTO, "%s contra o contorno: %.2f (mínimo 4,5)" % [nome, valor])
	var linha := "%-26s contorno %2d px %5.2f |" % [nome, largura, valor]
	for chave: String in FUNDOS_DO_TOPO:
		linha += "  %s %5.2f" % [chave, Contraste.razao(cor, Contraste.sobre(faixa, FUNDOS_DO_TOPO[chave]))]
	return linha


## A faixa cobre os textos, fica dentro da barra (não cresce sobre o mapa) e não passa por baixo dos botões.
func test_a_faixa_da_barra_cobre_os_textos_e_nao_os_botoes() -> void:
	var tela := await _tela()
	var barra := tela.get_node("%BarraDoTopo") as BarraDoTopo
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
	for nome in ["Vidas", "Comida", "Ouro", "Tropas", "Onda"]:
		var texto := (tela.get_node("%" + nome) as Control).get_global_rect()
		var coberto := faixas.any(func(faixa: Rect2) -> bool: return faixa.encloses(texto))
		assert_true(coberto, "%s %s dentro de uma faixa %s" % [nome, texto, faixas])


## A tinta da etiqueta `Castelo` (o alto das letras mais altas, com o contorno) fica na muralha: abaixo do
## alto do desenho em todas as colunas que o texto ocupa, com folga. Medido em linhas da arte do castelo,
## pelos glifos da fonte. Mudou em 22/12/2026, pedido do John (#301, o castelo em arco colado na base da
## tela): este teste era `test_a_etiqueta_castelo_nao_encosta_no_escudo_do_arco` e media contra o escudo
## azul do arco do portão de `castelo.png` (linhas 18 a 25, mais 1 de folga), arte que saiu do jogo em
## 12/12/2026. A arte em arco não tem escudo e a etiqueta fica na muralha, acima do portão (linha 36 de
## 88): o limite de cima passou a ser o alto da própria muralha.
func test_a_tinta_da_etiqueta_castelo_fica_na_muralha() -> void:
	var tela := await _tela()
	var vista := tela.vista
	var arte := vista.cenario.arte_do_castelo
	var pixel_da_arte := VistaDoMapa.LARGURA_DO_CASTELO / arte.get_width()
	var linha_do_meio := arte.get_height() - vista.altura_da_etiqueta() / pixel_da_arte
	var etiqueta := vista.etiqueta_do_castelo
	var tinta := _tinta_acima_do_meio(etiqueta) * etiqueta.pixel_size / pixel_da_arte
	var alto_da_tinta := linha_do_meio - tinta
	var largura := ThemeDB.fallback_font.get_string_size(etiqueta.text, HORIZONTAL_ALIGNMENT_LEFT, -1, etiqueta.font_size).x
	var meia_largura := ceili((largura + etiqueta.outline_size) / 2.0 * etiqueta.pixel_size / pixel_da_arte)
	var imagem := arte.get_image()
	var meio := imagem.get_width() / 2
	var alto_da_muralha := 0
	for x in range(meio - meia_largura, meio + meia_largura + 1):
		var y := 0
		while y < imagem.get_height() and imagem.get_pixel(x, y).a == 0.0:
			y += 1
		alto_da_muralha = maxi(alto_da_muralha, y)
	assert_lt(alto_da_muralha, imagem.get_height(), "a arte tem muralha em todas as colunas do texto")
	gut.p("etiqueta: meio na linha %.2f, tinta sobe %.2f linhas, alto na %.2f, meia largura %d; a muralha começa na %d" % [
			linha_do_meio, tinta, alto_da_tinta, meia_largura, alto_da_muralha])
	assert_true(alto_da_tinta >= alto_da_muralha + FOLGA_DA_MURALHA,
			"o alto da tinta (linha %.2f) abaixo do alto da muralha (linha %d) com folga" % [alto_da_tinta, alto_da_muralha])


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
