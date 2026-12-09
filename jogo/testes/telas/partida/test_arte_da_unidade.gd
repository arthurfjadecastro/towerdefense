extends GutTest
## As medidas de uma folha de sprites (#197), lidas do que o empacotador grava: onde está cada quadro
## e o que fazer quando falta uma animação ou uma direção.

const E := AnimacaoDaUnidade.Estado


## Célula 10 × 20; parado nas 8 direções (4 quadros), andar só em south (6), atacar em south e east
## (3), rotação em south e north (1). Nada de defender nem de morrer.
func _medidas() -> Dictionary:
	var parado := {}
	for i in DirecaoDaArte.NOMES.size():
		parado[DirecaoDaArte.NOMES[i]] = {"folha": 0, "x": 0, "y": i * 20, "quadros": 4}
	return {
		"celula": [10, 20],
		"pes": [5, 18],
		"altura_visivel": 15,
		"folhas": ["x.png", "x_2.png"],
		"animacoes": {
			"rotacao": {"south": {"folha": 1, "x": 0, "y": 0, "quadros": 1},
					"north": {"folha": 1, "x": 10, "y": 0, "quadros": 1}},
			"parado": parado,
			"andar": {"south": {"folha": 0, "x": 40, "y": 0, "quadros": 6}},
			"atacar": {"south": {"folha": 1, "x": 0, "y": 20, "quadros": 3},
					"east": {"folha": 1, "x": 30, "y": 20, "quadros": 3}},
		},
	}


func test_medidas_gerais() -> void:
	var arte := ArteDaUnidade.new(_medidas())
	assert_eq(arte.celula, Vector2i(10, 20))
	assert_eq(arte.pes, Vector2(5, 18))
	assert_eq(arte.altura_visivel, 15)


func test_regiao_de_cada_quadro_anda_uma_celula_para_a_direita() -> void:
	var arte := ArteDaUnidade.new(_medidas())
	assert_eq(arte.quadros(E.ATACAR, DirecaoDaArte.LESTE), 3)
	assert_eq(arte.regiao(E.ATACAR, DirecaoDaArte.LESTE, 0), Rect2(30, 20, 10, 20))
	assert_eq(arte.regiao(E.ATACAR, DirecaoDaArte.LESTE, 2), Rect2(50, 20, 10, 20))
	assert_eq(arte.folha(E.ATACAR, DirecaoDaArte.LESTE), 1)
	assert_eq(arte.folha(E.ANDAR, DirecaoDaArte.SUL), 0)


func test_quadro_fora_da_linha_e_trazido_para_dentro() -> void:
	var arte := ArteDaUnidade.new(_medidas())
	assert_eq(arte.regiao(E.ATACAR, DirecaoDaArte.LESTE, 7), Rect2(50, 20, 10, 20))
	assert_eq(arte.regiao(E.ATACAR, DirecaoDaArte.LESTE, -1), Rect2(30, 20, 10, 20))


func test_animacao_que_falta_usa_parado_na_mesma_direcao() -> void:
	var arte := ArteDaUnidade.new(_medidas())
	assert_eq(arte.quadros(E.DEFENDER, DirecaoDaArte.OESTE), 4)
	assert_eq(arte.regiao(E.MORRER, DirecaoDaArte.OESTE, 1), Rect2(10, 6 * 20, 10, 20))


func test_direcao_que_falta_numa_animacao_usa_parado_na_mesma_direcao() -> void:
	var arte := ArteDaUnidade.new(_medidas())
	assert_eq(arte.quadros(E.ANDAR, DirecaoDaArte.NORTE), 4)
	assert_eq(arte.regiao(E.ANDAR, DirecaoDaArte.NORTE, 0), Rect2(0, 4 * 20, 10, 20))


func test_sem_parado_na_direcao_usa_a_rotacao_dela_e_depois_a_do_sul() -> void:
	var medidas := _medidas()
	(medidas["animacoes"] as Dictionary).erase("parado")
	var arte := ArteDaUnidade.new(medidas)
	assert_eq(arte.regiao(E.ANDAR, DirecaoDaArte.NORTE, 3), Rect2(10, 0, 10, 20), "rotação north")
	assert_eq(arte.regiao(E.ANDAR, DirecaoDaArte.LESTE, 0), Rect2(0, 0, 10, 20), "rotação south")
	assert_eq(arte.folha(E.ANDAR, DirecaoDaArte.LESTE), 1)


func test_medidas_vazias_ou_quebradas_nao_valem() -> void:
	assert_false(ArteDaUnidade.new({}).valida())
	assert_false(ArteDaUnidade.new({"celula": [10, 20], "animacoes": {}}).valida())
	assert_true(ArteDaUnidade.new(_medidas()).valida())
