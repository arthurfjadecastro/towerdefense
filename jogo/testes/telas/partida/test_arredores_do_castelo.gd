extends "res://testes/apoio/base_de_tela.gd"
# #301 (pedido do John em 26/12/2026): o castelo vai de ponta a ponta da tela e chega à borda de baixo,
# com torres e telhados em volta, "para dar volume e parecer um castelo, não uma muralha". O corpo (o arco
# com o portão, `troia_castelo*.png`) continua o de sempre; em volta dele entram os arredores
# (`troia_castelo*_arredores.png`): os lados e a faixa abaixo do pé do portão, uma peça por era.

const CENA := preload("res://telas/partida/tela_partida.tscn")
const Fabrica := preload("res://testes/apoio/fabrica.gd")
const PASTA := "res://arte/castelo/"
## A tela de referência tem 1080 px; o pixel da arte do castelo ocupa cerca de 1,79 px dela.
const LARGURA_DA_TELA := 1080.0
const ERAS := ["troia_castelo", "troia_castelo_era_2", "troia_castelo_era_3"]


func _cenario_da_praia() -> CenarioPintado:
	return load("res://arte/cenarios/praia_de_troia/cenario.tres") as CenarioPintado


func _vista_em(altura: int, cenario: CenarioPintado = null) -> VistaDoMapa:
	var vp := SubViewport.new()
	vp.size = Vector2i(1080, altura)
	add_child_autofree(vp)
	var vista := VistaDoMapa.new()
	if cenario != null:
		vista.cenario = cenario
	vp.add_child(vista)
	var fase := Catalogo.fase(&"praia_de_troia")
	vista.montar(fase, Mapa.new(fase))
	vista.enquadrar(Rect2(Vector2.ZERO, Vector2(1080, altura)))
	return vista


## A praia de Troia de verdade, montada pela tela, numa tela de 1080 por `altura`.
func _tela_em(altura: int) -> TelaPartida:
	var vp := SubViewport.new()
	vp.size = Vector2i(1080, altura)
	add_child_autofree(vp)
	var tela: TelaPartida = CENA.instantiate()
	tela.configurar_fase(Catalogo.fase(&"praia_de_troia"))
	tela.configurar_cartas(Fabrica.lista([Fabrica.infantaria(), Fabrica.arqueiro(), Fabrica.cavalaria()]))
	vp.add_child(tela)
	tela.set_process(false)
	await wait_process_frames(2)
	return tela


func _imagem(nome: String) -> Image:
	return (load(PASTA + nome) as Texture2D).get_image()


# --- A arte ---

func test_o_cenario_da_praia_tem_os_arredores_das_tres_eras() -> void:
	var cenario := _cenario_da_praia()
	assert_eq(cenario.artes_dos_arredores_do_castelo.size(), 3, "uma peça por era, a partir da era 1")
	for posicao in 3:
		assert_eq(cenario.artes_dos_arredores_do_castelo[posicao].resource_path, PASTA + ERAS[posicao] + "_arredores.png")
	assert_eq(cenario.base_dos_arredores_do_castelo, 22, "as linhas de castelo abaixo do pé do portão")


## Cada peça dos arredores tem a largura da tela, a altura do corpo da era mais a base, o retângulo do
## corpo vazio (o corpo é desenhado por cima, sem mistura), a última linha cheia de ponta a ponta (sem
## grama embaixo do castelo) e nenhum pixel meio transparente (o desenho corta por descarte).
func test_cada_peca_tem_a_largura_da_tela_o_lugar_do_corpo_vazio_e_a_base_cheia() -> void:
	var cenario := _cenario_da_praia()
	var base := cenario.base_dos_arredores_do_castelo
	var largura_anterior := 0
	for posicao in 3:
		var rotulo := "era %d" % (posicao + 1)
		var corpo := _imagem(ERAS[posicao] + ".png")
		var arredores := cenario.artes_dos_arredores_do_castelo[posicao].get_image()
		assert_eq(arredores.get_height(), corpo.get_height() + base, rotulo + ": a altura do corpo mais a base")
		assert_gte(arredores.get_width(), largura_anterior, rotulo + ": nenhuma era é mais estreita que a anterior")
		largura_anterior = arredores.get_width()
		var x0 := (arredores.get_width() - corpo.get_width()) / 2
		var no_corpo := 0
		var meio_transparentes := 0
		for y in arredores.get_height():
			for x in arredores.get_width():
				var alfa := arredores.get_pixel(x, y).a
				if alfa > 0.0 and alfa < 1.0:
					meio_transparentes += 1
				if alfa > 0.0 and y < corpo.get_height() and x >= x0 and x < x0 + corpo.get_width():
					no_corpo += 1
		assert_eq(no_corpo, 0, rotulo + ": pixels dos arredores no retângulo do corpo")
		assert_eq(meio_transparentes, 0, rotulo + ": pixels meio transparentes")
		var vazios_na_base := 0
		for x in arredores.get_width():
			if arredores.get_pixel(x, arredores.get_height() - 1).a == 0.0:
				vazios_na_base += 1
		assert_eq(vazios_na_base, 0, rotulo + ": colunas vazias na última linha")


## Uma porta só em cada era: o corpo tem a porta; os arredores não têm madeira de porta abaixo dela (o
## John viu, numa montagem, a porta repetida embaixo do portão).
func test_abaixo_do_portao_nao_ha_outra_porta() -> void:
	var cenario := _cenario_da_praia()
	var madeira := _imagem("troia_castelo.png").get_pixelv(cenario.portao_no_castelo.get_center())
	for posicao in 3:
		var corpo := _imagem(ERAS[posicao] + ".png")
		var arredores := cenario.artes_dos_arredores_do_castelo[posicao].get_image()
		var meio := arredores.get_width() / 2
		var de_madeira := 0
		for y in range(corpo.get_height(), arredores.get_height()):
			for x in range(meio - cenario.portao_no_castelo.size.x / 2, meio + cenario.portao_no_castelo.size.x / 2):
				var cor := arredores.get_pixel(x, y)
				if absf(cor.r - madeira.r) + absf(cor.g - madeira.g) + absf(cor.b - madeira.b) < 0.12:
					de_madeira += 1
		assert_lt(de_madeira, 12, "era %d: madeira de porta abaixo do portão" % (posicao + 1))


# --- O desenho no mapa ---

## Os arredores são um sprite ao lado do corpo: o mesmo ponto no chão, o mesmo pixel, centrado, com a
## última linha no chão. O corpo sobe a base dos arredores, para o pé do portão ficar em cima dela.
func test_os_arredores_ficam_em_volta_do_corpo_com_o_mesmo_pixel() -> void:
	var vista := _vista_em(1920)
	var corpo := vista.get_node("Castelo") as Sprite3D
	var arredores := vista.get_node_or_null("ArredoresDoCastelo") as Sprite3D
	assert_not_null(arredores, "o sprite dos arredores existe")
	if arredores == null:
		return
	var base := vista.cenario.base_dos_arredores_do_castelo
	assert_eq(arredores.texture, vista.cenario.artes_dos_arredores_do_castelo[0])
	assert_almost_eq(arredores.pixel_size, corpo.pixel_size, 0.000001, "o pixel do corpo")
	assert_eq(arredores.position, corpo.position, "o mesmo ponto no chão")
	assert_eq(arredores.offset, Vector2(-arredores.texture.get_width() / 2.0, 0), "centrado, a última linha no chão")
	assert_eq(corpo.offset, Vector2(-corpo.texture.get_width() / 2.0, base), "o corpo sobe a base dos arredores")
	assert_eq(arredores.billboard, corpo.billboard)
	assert_eq(arredores.alpha_cut, corpo.alpha_cut)
	assert_eq(arredores.texture_filter, corpo.texture_filter)


## De um lado ao outro da tela e até a borda de baixo, na partida de verdade, de 1920 a 3000 de altura.
func test_o_castelo_vai_de_ponta_a_ponta_e_chega_a_borda_de_baixo() -> void:
	for altura in [1920, 2340, 3000]:
		var tela := await _tela_em(altura)
		var vista := tela.vista
		var arredores := vista.get_node_or_null("ArredoresDoCastelo") as Sprite3D
		assert_not_null(arredores, "%d: o sprite dos arredores existe" % altura)
		if arredores == null:
			continue
		var camera := vista.camera
		var meia := camera.global_basis.x * arredores.pixel_size * arredores.texture.get_width() / 2.0
		var esquerda := camera.unproject_position(arredores.position - meia)
		var direita := camera.unproject_position(arredores.position + meia)
		assert_lte(esquerda.x, 0.5, "%d: chega à borda esquerda" % altura)
		assert_gte(direita.x, LARGURA_DA_TELA - 0.5, "%d: chega à borda direita" % altura)
		assert_gte(esquerda.y, altura - 1.0, "%d: a última linha na borda de baixo" % altura)
		assert_eq(arredores.position, (vista.get_node("Castelo") as Sprite3D).position, "%d: junto do corpo" % altura)


## A troca de era troca os arredores junto com o corpo, e o corpo continua subido.
func test_a_troca_de_era_troca_os_arredores() -> void:
	var vista := _vista_em(1920)
	var corpo := vista.get_node("Castelo") as Sprite3D
	var arredores := vista.get_node_or_null("ArredoresDoCastelo") as Sprite3D
	assert_not_null(arredores, "o sprite dos arredores existe")
	if arredores == null:
		return
	var base := vista.cenario.base_dos_arredores_do_castelo
	for era in [2, 3, 1]:
		vista.atualizar_era(era)
		var rotulo := "era %d" % era
		assert_eq(arredores.texture, vista.cenario.artes_dos_arredores_do_castelo[era - 1], rotulo)
		assert_eq(arredores.offset, Vector2(-arredores.texture.get_width() / 2.0, 0), rotulo + ": centrado")
		assert_eq(corpo.offset, Vector2(-corpo.texture.get_width() / 2.0, base), rotulo + ": o corpo subido")


## Sem arredores no cenário, nada muda: não há o sprite e o corpo fica com a base no chão.
func test_cenario_sem_arredores_fica_como_antes() -> void:
	var cenario := _cenario_da_praia().duplicate() as CenarioPintado
	cenario.artes_dos_arredores_do_castelo = []
	var vista := _vista_em(1920, cenario)
	var corpo := vista.get_node("Castelo") as Sprite3D
	assert_null(vista.get_node_or_null("ArredoresDoCastelo"))
	assert_eq(corpo.offset, Vector2(-corpo.texture.get_width() / 2.0, 0))
	vista.atualizar_era(2)
	assert_eq(corpo.offset, Vector2(-corpo.texture.get_width() / 2.0, 0), "era 2")


## A etiqueta `Castelo` sobe junto com o corpo: continua na mesma linha da arte dele.
func test_a_etiqueta_sobe_junto_com_o_corpo() -> void:
	var com := _vista_em(1920)
	var cenario := _cenario_da_praia().duplicate() as CenarioPintado
	cenario.artes_dos_arredores_do_castelo = []
	var sem := _vista_em(1920, cenario)
	var corpo := com.get_node("Castelo") as Sprite3D
	var subida := corpo.pixel_size * com.cenario.base_dos_arredores_do_castelo
	assert_almost_eq(com.subida_do_corpo(), subida, 0.0001)
	assert_almost_eq(sem.subida_do_corpo(), 0.0, 0.0001, "sem arredores, o corpo não sobe")
	assert_almost_eq(com.altura_da_etiqueta(), sem.altura_da_etiqueta(), 0.0001, "a linha da etiqueta no corpo é a mesma")
	assert_almost_eq((com.etiqueta_do_castelo.offset.y - sem.etiqueta_do_castelo.offset.y) * DesenhoDeTropas.TAMANHO_DO_PIXEL,
			subida, 0.0001, "a etiqueta sobe o que o corpo sobe")


## A peça dos arredores só troca junto com o corpo: num cenário sem as artes das eras, o corpo fica na era 1
## e os arredores também (a peça da era 2 tem o vão do corpo da era 2, e deixaria um buraco em volta do da 1).
func test_sem_artes_de_era_os_arredores_ficam_na_era_1() -> void:
	var cenario := _cenario_da_praia().duplicate() as CenarioPintado
	cenario.artes_do_castelo_das_eras = []
	cenario.artes_do_castelo_aberto_das_eras = []
	var vista := _vista_em(1920, cenario)
	var arredores := vista.get_node("ArredoresDoCastelo") as Sprite3D
	vista.atualizar_era(2)
	assert_eq(arredores.texture, cenario.artes_dos_arredores_do_castelo[0])
	assert_eq((vista.get_node("Castelo") as Sprite3D).texture, cenario.arte_do_castelo)


## Os arredores são do corpo do cenário: com a arte de reserva no lugar dele, não entram e o corpo não sobe.
func test_sem_o_corpo_do_cenario_nao_ha_arredores() -> void:
	var cenario := _cenario_da_praia().duplicate() as CenarioPintado
	cenario.arte_do_castelo = null
	var vista := _vista_em(1920, cenario)
	assert_null(vista.get_node_or_null("ArredoresDoCastelo"))
	assert_almost_eq(vista.subida_do_corpo(), 0.0, 0.0001)


## Na tela, o pé do corpo encosta no alto da faixa de baixo dos arredores: sem vão nem sobreposição.
func test_o_pe_do_corpo_encosta_na_faixa_de_baixo_dos_arredores() -> void:
	var tela := await _tela_em(1920)
	var vista := tela.vista
	var corpo := vista.area_da_muralha_na_tela()
	var arredores := vista.area_dos_arredores_na_tela()
	var peca := (vista.get_node("ArredoresDoCastelo") as Sprite3D).texture
	var faixa := arredores.size.y * vista.cenario.base_dos_arredores_do_castelo / peca.get_height()
	assert_almost_eq(corpo.end.y, arredores.end.y - faixa, 0.5)
	assert_almost_eq(corpo.get_center().x, arredores.get_center().x, 0.5, "centrados no mesmo eixo")


## O portão aberto troca só o corpo: os arredores e a subida ficam.
func test_o_portao_aberto_nao_mexe_nos_arredores() -> void:
	var vista := _vista_em(1920)
	var corpo := vista.get_node("Castelo") as Sprite3D
	var arredores := vista.get_node("ArredoresDoCastelo") as Sprite3D
	var base := vista.cenario.base_dos_arredores_do_castelo
	vista.atualizar_era(3)
	vista.portao_aberto = true
	vista.atualizar_era(2)
	assert_eq(corpo.texture, vista.cenario.artes_do_castelo_aberto_das_eras[0], "o corpo aberto da era 2")
	assert_eq(corpo.offset, Vector2(-corpo.texture.get_width() / 2.0, base))
	assert_eq(arredores.texture, vista.cenario.artes_dos_arredores_do_castelo[1])
