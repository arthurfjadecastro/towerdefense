extends GutTest
## A peça que desenha uma unidade com arte (#197): um `Sprite3D` virado para a câmera, sem luz, pixels
## nítidos, a região do quadro atual da folha e os pés no ponto da unidade no chão.

const E := AnimacaoDaUnidade.Estado

var arte: ArteDaUnidade


## Célula 10 × 10, pés em (5, 9); parado com 4 quadros, andar com 6, em todas as direções.
func before_each() -> void:
	var animacoes := {"parado": {}, "andar": {}}
	for i in DirecaoDaArte.NOMES.size():
		animacoes["parado"][DirecaoDaArte.NOMES[i]] = {"folha": 0, "x": 0, "y": i * 10, "quadros": 4}
		animacoes["andar"][DirecaoDaArte.NOMES[i]] = {"folha": 0, "x": 40, "y": i * 10, "quadros": 6}
	var textura := ImageTexture.create_from_image(Image.create(100, 80, false, Image.FORMAT_RGBA8))
	arte = ArteDaUnidade.new({"celula": [10, 10], "pes": [5, 9], "altura_visivel": 8, "folhas": ["x.png"],
			"animacoes": animacoes}, [textura] as Array[Texture2D])


func test_a_peca_de_quem_vive_e_virada_para_a_camera_sem_luz_e_corta_o_transparente() -> void:
	var peca: Sprite3D = autofree(PecaDeArte.nova(false))
	assert_eq(peca.billboard, BaseMaterial3D.BILLBOARD_ENABLED)
	assert_false(peca.shaded)
	assert_eq(peca.alpha_cut, SpriteBase3D.ALPHA_CUT_DISCARD)
	assert_eq(peca.texture_filter, BaseMaterial3D.TEXTURE_FILTER_NEAREST)
	assert_true(peca.region_enabled)
	assert_false(peca.centered)
	assert_false(peca.visible)


func test_a_peca_do_corpo_mistura_a_transparencia_para_poder_apagar() -> void:
	var peca: Sprite3D = autofree(PecaDeArte.nova(true))
	assert_eq(peca.alpha_cut, SpriteBase3D.ALPHA_CUT_DISABLED)
	assert_true(peca.transparent)


func test_pintar_poe_a_folha_a_regiao_do_quadro_e_os_pes_no_ponto() -> void:
	var peca: Sprite3D = add_child_autofree(PecaDeArte.nova(false))
	var animacao := AnimacaoDaUnidade.new(1, arte, 0.0, Vector2.ZERO, 0, 100.0)
	animacao.observar(0.05, Vector2(0.1, 0), Vector2.ZERO, 0, 100.0)
	PecaDeArte.pintar(peca, arte, animacao, 0.05, 0.1)
	assert_same(peca.texture, arte.texturas[0])
	var quadro := animacao.quadro(0.05)
	assert_eq(peca.region_rect, arte.regiao(E.ANDAR, DirecaoDaArte.LESTE, quadro))
	assert_almost_eq(peca.pixel_size, 0.1, 0.00001)
	# Sem o giro para a câmera (que alarga a caixa para qualquer giro): 1 pixel abaixo dos pés
	# (10 - 9) e 9 acima, 5 para cada lado. A malha do sprite é refeita no fim do quadro.
	peca.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	await wait_process_frames(1)
	var caixa := peca.get_aabb()
	assert_almost_eq(caixa.position.x, -0.5, 0.0001)
	assert_almost_eq(caixa.position.y, -0.1, 0.0001)
	assert_almost_eq(caixa.end.y, 0.9, 0.0001)


func test_pintar_so_grava_a_regiao_quando_o_quadro_muda() -> void:
	var peca: Sprite3D = autofree(PecaDeArte.nova(false))
	# A unidade de id 1, andando, troca de quadro em 0,038 s + 0,1 s × k
	# (`AnimacaoDaUnidade.FRACAO_POR_ID`).
	var animacao := AnimacaoDaUnidade.new(1, arte, 0.0, Vector2.ZERO, 0, 100.0)
	animacao.observar(0.04, Vector2(0.1, 0), Vector2.ZERO, 0, 100.0)
	assert_true(PecaDeArte.pintar(peca, arte, animacao, 0.04, 0.1), "primeira vez")
	assert_false(PecaDeArte.pintar(peca, arte, animacao, 0.09, 0.1), "mesmo quadro")
	animacao.observar(0.14, Vector2(0.2, 0), Vector2.ZERO, 0, 100.0)
	assert_true(PecaDeArte.pintar(peca, arte, animacao, 0.14, 0.1), "quadro seguinte")
