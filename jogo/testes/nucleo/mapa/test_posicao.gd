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


func test_copia_tem_os_mesmos_campos_e_e_outra_instancia() -> void:
	var na_rota := Posicao.na_rota(1, 7.5)
	var copia_da_rota := na_rota.copia()
	assert_not_same(copia_da_rota, na_rota)
	assert_eq(copia_da_rota.rota, 1)
	assert_eq(copia_da_rota.s, 7.5)
	var no_castelo := Posicao.no_castelo(Vector2(1, 2))
	var copia_do_castelo := no_castelo.copia()
	assert_not_same(copia_do_castelo, no_castelo)
	assert_true(copia_do_castelo.esta_no_castelo())
	assert_eq(copia_do_castelo.ponto, Vector2(1, 2))


func test_alterar_a_copia_nao_altera_a_original() -> void:
	var original := Posicao.na_rota(1, 7.5)
	var copia := original.copia()
	copia.s = 9.0
	copia.rota = 0
	assert_eq(original.s, 7.5)
	assert_eq(original.rota, 1)
	var castelo := Posicao.no_castelo(Vector2(1, 2))
	var copia_do_castelo := castelo.copia()
	copia_do_castelo.ponto = Vector2(5, 5)
	assert_eq(castelo.ponto, Vector2(1, 2))
