extends GutTest
# Posicao: onde alguém está, numa rota ou no castelo.


func test_na_rota() -> void:
	var p := Posicao.na_rota(2, 7.5)
	assert_eq(p.rota, 2)
	assert_almost_eq(p.s, 7.5, 0.001)
	assert_false(p.esta_no_castelo())


func test_no_castelo() -> void:
	var p := Posicao.no_castelo(Vector2(1, 2))
	assert_true(p.esta_no_castelo())
	assert_eq(p.rota, Posicao.NO_CASTELO)
	assert_eq(p.ponto, Vector2(1, 2))
