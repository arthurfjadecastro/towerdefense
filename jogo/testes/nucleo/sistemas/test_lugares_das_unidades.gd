extends GutTest
# Onde está cada unidade da tropa no mapa (GDD §5.4).

const Fabrica := preload("res://testes/apoio/fabrica.gd")

var tropas: Tropas
var mapa: Mapa


func before_each() -> void:
	tropas = Tropas.new()
	mapa = Mapa.new(Fabrica.fase_de_teste())


func _tropa_de(quantidade: int, posicao: Posicao, ponto: Posicao = null) -> Tropa:
	var fichas: Array[FichaUnidade] = []
	for i in quantidade:
		fichas.append(Fabrica.infantaria())
	var tropa := tropas.criar(fichas, posicao)
	tropas.definir_ponto(tropa, posicao if ponto == null else ponto, mapa)
	return tropa


func _assert_pontos(obtido: PackedVector2Array, esperado: Array) -> void:
	assert_eq(obtido.size(), esperado.size())
	for i in mini(obtido.size(), esperado.size()):
		assert_almost_eq(obtido[i].x, esperado[i].x, 0.001, "x da unidade %d" % i)
		assert_almost_eq(obtido[i].y, esperado[i].y, 0.001, "y da unidade %d" % i)


func test_tropa_de_2_parada_na_vaga_0() -> void:
	var tropa := _tropa_de(2, Posicao.na_rota(0, 10.0))
	assert_eq(tropas.ancora(tropa, mapa), Vector2(0, -15))
	_assert_pontos(tropas.lugares(tropa, mapa), [Vector2(0.5, -15), Vector2(-0.5, -15)])


func test_vaga_1_fica_para_o_lado() -> void:
	var tropa := _tropa_de(2, Posicao.na_rota(0, 10.0))
	tropa.vaga = 1
	var ancora := tropas.ancora(tropa, mapa)
	assert_almost_eq(ancora.x, 5.5, 0.001)
	assert_almost_eq(ancora.y, -15.0, 0.001)
	_assert_pontos(tropas.lugares(tropa, mapa), [Vector2(6, -15), Vector2(5, -15)])


func test_vaga_3_fica_atras() -> void:
	var tropa := _tropa_de(2, Posicao.na_rota(0, 10.0))
	tropa.vaga = 3
	var ancora := tropas.ancora(tropa, mapa)
	assert_almost_eq(ancora.x, 0.0, 0.001)
	assert_almost_eq(ancora.y, -12.5, 0.001)


func test_tropa_de_7_tem_duas_fileiras() -> void:
	var tropa := _tropa_de(7, Posicao.na_rota(0, 10.0))
	_assert_pontos(tropas.lugares(tropa, mapa), [
		Vector2(2, -15), Vector2(1, -15), Vector2(0, -15), Vector2(-1, -15), Vector2(-2, -15),
		Vector2(0.5, -14), Vector2(-0.5, -14),
	])


func test_na_rota_1_os_eixos_giram() -> void:
	var tropa := _tropa_de(2, Posicao.na_rota(1, 10.0))
	_assert_pontos(tropas.lugares(tropa, mapa), [Vector2(-15, -0.5), Vector2(-15, 0.5)])


func test_no_castelo_os_eixos_sao_fixos() -> void:
	var tropa := _tropa_de(2, Posicao.no_castelo(Vector2(1, 2)))
	_assert_pontos(tropas.lugares(tropa, mapa), [Vector2(1.5, 2), Vector2(0.5, 2)])


func test_andando_o_bloco_acompanha_a_posicao_atual() -> void:
	var tropa := _tropa_de(2, Posicao.na_rota(0, 5.0), Posicao.na_rota(0, 15.0))
	_assert_pontos(tropas.lugares(tropa, mapa), [Vector2(0.5, -20), Vector2(-0.5, -20)])


func test_unidade_perdida_recentra_a_fileira_de_tras() -> void:
	var tropa := _tropa_de(7, Posicao.na_rota(0, 10.0))
	tropa.unidades.pop_back()
	var lugares := tropas.lugares(tropa, mapa)
	assert_eq(lugares.size(), 6)
	assert_almost_eq(lugares[5].x, 0.0, 0.001)
	assert_almost_eq(lugares[5].y, -14.0, 0.001)


func test_duas_tropas_de_10_no_mesmo_ponto_nao_se_sobrepoem() -> void:
	var a := _tropa_de(10, Posicao.na_rota(0, 10.0))
	var b := _tropa_de(10, Posicao.na_rota(0, 10.0))
	assert_eq(a.vaga, 0)
	assert_eq(b.vaga, 1)
	var lugares_a := tropas.lugares(a, mapa)
	var lugares_b := tropas.lugares(b, mapa)
	var menor := INF
	for pa in lugares_a:
		for pb in lugares_b:
			menor = minf(menor, pa.distance_to(pb))
	assert_gt(menor, 0.4)


func test_vaga_1_na_rota_1_fica_para_o_lado_do_eixo() -> void:
	var tropa := _tropa_de(2, Posicao.na_rota(1, 10.0))
	tropa.vaga = 1
	var ancora := tropas.ancora(tropa, mapa)
	assert_almost_eq(ancora.x, -15.0, 0.001)
	assert_almost_eq(ancora.y, -5.5, 0.001)
	_assert_pontos(tropas.lugares(tropa, mapa), [Vector2(-15, -6), Vector2(-15, -5)])


func test_blocos_de_10_nas_vagas_0_e_3_nao_se_sobrepoem() -> void:
	var a := _tropa_de(10, Posicao.na_rota(0, 10.0))
	var b := _tropa_de(10, Posicao.na_rota(0, 10.0))
	b.vaga = 3
	var menor := INF
	for pa in tropas.lugares(a, mapa):
		for pb in tropas.lugares(b, mapa):
			menor = minf(menor, pa.distance_to(pb))
	assert_gt(menor, 0.4)
