extends GutTest
# A geometria das tropas no mapa (GDD §5.4).

const Fabrica := preload("res://testes/apoio/fabrica.gd")


func _mapa() -> Mapa:
	return Mapa.new(Fabrica.fase_de_teste())


func _assert_lugares(obtido: PackedVector2Array, esperado: Array) -> void:
	assert_eq(obtido.size(), esperado.size())
	for i in mini(obtido.size(), esperado.size()):
		assert_almost_eq(obtido[i].x, esperado[i].x, 0.001)
		assert_almost_eq(obtido[i].y, esperado[i].y, 0.001)


func test_lugares_de_zero_e_vazio() -> void:
	assert_eq(Formacao.lugares(0).size(), 0)


func test_lugares_de_1() -> void:
	_assert_lugares(Formacao.lugares(1), [Vector2(0, 0)])


func test_lugares_de_2() -> void:
	_assert_lugares(Formacao.lugares(2), [Vector2(-0.5, 0), Vector2(0.5, 0)])


func test_lugares_de_5_numa_fileira() -> void:
	_assert_lugares(Formacao.lugares(5), [Vector2(-2, 0), Vector2(-1, 0), Vector2(0, 0), Vector2(1, 0), Vector2(2, 0)])


func test_lugares_de_6_tem_um_atras_no_meio() -> void:
	_assert_lugares(Formacao.lugares(6), [Vector2(-2, 0), Vector2(-1, 0), Vector2(0, 0), Vector2(1, 0), Vector2(2, 0), Vector2(0, 1)])


func test_lugares_de_7_tem_dois_atras_centrados() -> void:
	_assert_lugares(Formacao.lugares(7), [Vector2(-2, 0), Vector2(-1, 0), Vector2(0, 0), Vector2(1, 0), Vector2(2, 0), Vector2(-0.5, 1), Vector2(0.5, 1)])


func test_lugares_de_10_sao_duas_fileiras_de_cinco() -> void:
	var esperado: Array = []
	for y in 2:
		for x in 5:
			esperado.append(Vector2(x - 2, y))
	_assert_lugares(Formacao.lugares(10), esperado)


func test_deslocamento_das_vagas() -> void:
	assert_eq(Formacao.deslocamento_da_vaga(0), Vector2(0, 0))
	assert_eq(Formacao.deslocamento_da_vaga(1), Vector2(-5.5, 0))
	assert_eq(Formacao.deslocamento_da_vaga(2), Vector2(5.5, 0))
	assert_eq(Formacao.deslocamento_da_vaga(3), Vector2(0, 2.5))
	assert_eq(Formacao.deslocamento_da_vaga(4), Vector2(-5.5, 2.5))
	assert_eq(Formacao.deslocamento_da_vaga(5), Vector2(5.5, 2.5))
	assert_eq(Formacao.deslocamento_da_vaga(6), Vector2(0, 5))


func test_eixos_na_rota_0() -> void:
	for s in [0.0, 10.0, 20.0]:
		var eixos := Formacao.eixos(Posicao.na_rota(0, s), _mapa())
		assert_almost_eq(eixos[0].x, 0.0, 0.001)
		assert_almost_eq(eixos[0].y, 1.0, 0.001)
		assert_almost_eq(eixos[1].x, -1.0, 0.001)
		assert_almost_eq(eixos[1].y, 0.0, 0.001)


func test_eixos_na_rota_1() -> void:
	var eixos := Formacao.eixos(Posicao.na_rota(1, 10.0), _mapa())
	assert_almost_eq(eixos[0].x, 1.0, 0.001)
	assert_almost_eq(eixos[0].y, 0.0, 0.001)
	assert_almost_eq(eixos[1].x, 0.0, 0.001)
	assert_almost_eq(eixos[1].y, 1.0, 0.001)


func test_eixos_no_castelo_sao_fixos() -> void:
	var eixos := Formacao.eixos(Posicao.no_castelo(Vector2(1, 2)), _mapa())
	assert_eq(eixos[0], Vector2(0, 1))
	assert_eq(eixos[1], Vector2(-1, 0))


func test_no_mapa_leva_o_ponto_local_pelos_eixos() -> void:
	var p := Formacao.no_mapa(Vector2(0, -15), Vector2(0, 1), Vector2(-1, 0), Vector2(-0.5, 1))
	assert_almost_eq(p.x, 0.5, 0.001)
	assert_almost_eq(p.y, -14.0, 0.001)


func test_eixos_numa_rota_sem_trecho_sao_os_do_castelo() -> void:
	var ficha := Fabrica.fase_de_teste()
	ficha.rotas = [PackedVector2Array([Vector2(3, 3)])]
	var eixos := Formacao.eixos(Posicao.na_rota(0, 0.0), Mapa.new(ficha))
	assert_eq(eixos[0], Vector2(0, 1))
	assert_eq(eixos[1], Vector2(-1, 0))
