extends GutTest
# A geometria das tropas no mapa (GDD §5.4).

const Fabrica := preload("res://testes/apoio/fabrica.gd")
const Ajuda := preload("res://testes/apoio/ajuda.gd")

var formacao: Formacao


func before_each() -> void:
	formacao = Fabrica.formacao_de_teste()


func _mapa() -> Mapa:
	return Mapa.new(Fabrica.fase_de_teste())


## #201: o bloco de uma fileira cheia ocupa um espaço por unidade (5 × 1 u na fase de teste, como diz a
## largura da vaga: "cabe um bloco de 5 mais folga"); a meia largura vai do centro dele à beira.
func test_meia_largura_do_bloco_e_meia_fileira_cheia() -> void:
	assert_almost_eq(formacao.meia_largura_do_bloco(), 2.5, 0.0001)
	var fase := Fabrica.fase_de_teste()
	fase.unidades_por_fileira = 4
	fase.espaco_entre_unidades = 1.5
	assert_almost_eq(Formacao.new(fase).meia_largura_do_bloco(), 3.0, 0.0001)


func test_lugares_de_zero_e_vazio() -> void:
	assert_eq(formacao.lugares(0).size(), 0)


func test_lugares_de_1() -> void:
	Ajuda.assert_pontos(self, formacao.lugares(1), [Vector2(0, 0)])


func test_lugares_de_2() -> void:
	Ajuda.assert_pontos(self, formacao.lugares(2), [Vector2(-0.5, 0), Vector2(0.5, 0)])


func test_lugares_de_5_numa_fileira() -> void:
	Ajuda.assert_pontos(self, formacao.lugares(5), [Vector2(-2, 0), Vector2(-1, 0), Vector2(0, 0), Vector2(1, 0), Vector2(2, 0)])


func test_lugares_de_6_tem_um_atras_no_meio() -> void:
	Ajuda.assert_pontos(self, formacao.lugares(6), [Vector2(-2, 0), Vector2(-1, 0), Vector2(0, 0), Vector2(1, 0), Vector2(2, 0), Vector2(0, 1)])


func test_lugares_de_7_tem_dois_atras_centrados() -> void:
	Ajuda.assert_pontos(self, formacao.lugares(7), [Vector2(-2, 0), Vector2(-1, 0), Vector2(0, 0), Vector2(1, 0), Vector2(2, 0), Vector2(-0.5, 1), Vector2(0.5, 1)])


func test_lugares_de_10_sao_duas_fileiras_de_cinco() -> void:
	var esperado: Array = []
	for y in 2:
		for x in 5:
			esperado.append(Vector2(x - 2, y))
	Ajuda.assert_pontos(self, formacao.lugares(10), esperado)


func test_deslocamento_das_vagas() -> void:
	assert_eq(formacao.deslocamento_da_vaga(0), Vector2(0, 0))
	assert_eq(formacao.deslocamento_da_vaga(1), Vector2(-5.5, 0))
	assert_eq(formacao.deslocamento_da_vaga(2), Vector2(5.5, 0))
	assert_eq(formacao.deslocamento_da_vaga(3), Vector2(0, 2.5))
	assert_eq(formacao.deslocamento_da_vaga(4), Vector2(-5.5, 2.5))
	assert_eq(formacao.deslocamento_da_vaga(5), Vector2(5.5, 2.5))
	assert_eq(formacao.deslocamento_da_vaga(6), Vector2(0, 5))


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
