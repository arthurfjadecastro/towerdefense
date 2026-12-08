extends GutTest
## A direção do desenho (#197): de um vetor do mapa para uma das 8 direções da arte. No mapa, `+y`
## desce a tela (vai para o castelo e para a câmera): é `south`, a arte de frente.


func test_as_8_direcoes() -> void:
	var casos := [
		[Vector2(0, 1), "south"],
		[Vector2(1, 1), "south-east"],
		[Vector2(1, 0), "east"],
		[Vector2(1, -1), "north-east"],
		[Vector2(0, -1), "north"],
		[Vector2(-1, -1), "north-west"],
		[Vector2(-1, 0), "west"],
		[Vector2(-1, 1), "south-west"],
	]
	for caso in casos:
		var direcao := DirecaoDaArte.de(caso[0] * 3.0, DirecaoDaArte.NORTE)
		assert_eq(DirecaoDaArte.NOMES[direcao], caso[1], "vetor %s" % caso[0])


func test_angulo_no_meio_do_caminho_vai_para_a_mais_perto() -> void:
	assert_eq(DirecaoDaArte.NOMES[DirecaoDaArte.de(Vector2(1, 0.3), DirecaoDaArte.SUL)], "east")
	assert_eq(DirecaoDaArte.NOMES[DirecaoDaArte.de(Vector2(0.3, 1), DirecaoDaArte.NORTE)], "south")


func test_vetor_quase_nulo_mantem_a_direcao_anterior() -> void:
	assert_eq(DirecaoDaArte.de(Vector2.ZERO, DirecaoDaArte.LESTE), DirecaoDaArte.LESTE)
	assert_eq(DirecaoDaArte.de(Vector2(0.00001, -0.00001), DirecaoDaArte.OESTE), DirecaoDaArte.OESTE)


func test_os_nomes_sao_os_das_pastas_da_arte_na_ordem_do_empacotador() -> void:
	assert_eq(DirecaoDaArte.NOMES, ["south", "south-east", "east", "north-east", "north",
			"north-west", "west", "south-west"])
