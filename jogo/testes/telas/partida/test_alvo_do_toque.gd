extends GutTest
# AlvoDoToque: qual área de toque o dedo pegou, com folga e com áreas que se sobrepõem (GDD §5.4).

const A := Rect2(0, 0, 100, 100)
const B := Rect2(110, 0, 100, 100)


func _escolher(ponto: Vector2, areas: Array[Rect2], ids: Array[int]) -> int:
	return AlvoDoToque.escolher(ponto, areas, ids)


func test_a_folga_e_de_16_pixels() -> void:
	assert_eq(AlvoDoToque.FOLGA, 16.0)


func test_ponto_dentro_de_uma_area_so() -> void:
	assert_eq(_escolher(Vector2(50, 50), [A], [7]), 7)


func test_ponto_na_folga_pega_a_area() -> void:
	assert_eq(_escolher(Vector2(115, 50), [A], [7]), 7, "15 px à direita")
	assert_eq(_escolher(Vector2(50, -15), [A], [7]), 7, "15 px acima")
	assert_eq(_escolher(Vector2(116, 50), [A], [7]), 7, "16 px à direita, no limite")


func test_ponto_a_17_pixels_nao_pega() -> void:
	assert_eq(_escolher(Vector2(117, 50), [A], [7]), 0)
	assert_eq(_escolher(Vector2(50, 117), [A], [7]), 0)
	assert_eq(_escolher(Vector2(-17, 50), [A], [7]), 0)


func test_no_vao_entre_duas_areas_vale_a_mais_perto() -> void:
	assert_eq(_escolher(Vector2(103, 50), [A, B], [1, 2]), 1)
	assert_eq(_escolher(Vector2(107, 50), [A, B], [1, 2]), 2)


func test_areas_sobrepostas_valem_pela_distancia_ao_centro() -> void:
	var sobreposta := Rect2(60, 0, 100, 100)
	assert_eq(_escolher(Vector2(70, 50), [A, sobreposta], [1, 2]), 1, "centro de A em 50, de B em 110")
	assert_eq(_escolher(Vector2(90, 50), [A, sobreposta], [1, 2]), 2, "centro de A em 50, de B em 110")


func test_empate_exato_vale_o_menor_id() -> void:
	assert_eq(_escolher(Vector2(105, 50), [A, B], [5, 3]), 3)
	assert_eq(_escolher(Vector2(105, 50), [A, B], [3, 5]), 3)


func test_sem_nenhuma_area_devolve_zero() -> void:
	assert_eq(_escolher(Vector2(50, 50), [], []), 0)
	assert_eq(_escolher(Vector2(500, 500), [A, B], [1, 2]), 0)
