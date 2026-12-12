extends GutTest
# A geometria das tropas no mapa (GDD §5.4).

const Fabrica := preload("res://testes/apoio/fabrica.gd")
const Ajuda := preload("res://testes/apoio/ajuda.gd")

var formacao: Formacao


func before_each() -> void:
	formacao = Fabrica.formacao_de_teste()


func _mapa() -> Mapa:
	return Mapa.new(Fabrica.fase_de_teste())


## #201: a vaga é o lugar de uma tropa (5,5 u na fase de teste: um bloco de 5 mais folga); a meia
## largura vai do centro dela à beira.
func test_meia_largura_da_vaga() -> void:
	assert_almost_eq(formacao.meia_largura_da_vaga(), 2.75, 0.0001)
	var fase := Fabrica.fase_de_teste()
	fase.largura_da_vaga = 6.0
	assert_almost_eq(Formacao.new(fase).meia_largura_da_vaga(), 3.0, 0.0001)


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


## O deslocamento da vaga no portão (0, 0) da fase de teste com o castelo de raio `raio`: cabem
## raio / 2,5 + 1 fileiras na frente do portão (10 → 5, 5 → 3, 2 → 1).
func _no_portao(vaga: int, raio: float) -> Vector2:
	var fase := Fabrica.fase_de_teste()
	fase.raio_do_castelo = raio
	return Formacao.new(fase).deslocamento_da_vaga_no_portao(vaga, Mapa.new(fase))


## #252: no portão as fileiras crescem para a frente (y local negativo, rumo às rotas): vagas 0, 1 e 2
## na fileira do ponto, 3 a 5 uma fileira à frente, e assim até as fileiras que cabem (5, com raio 10);
## depois delas, coluna do meio, uma vaga por fileira, seguindo para a frente.
func test_deslocamento_das_vagas_no_portao_vai_para_a_frente() -> void:
	assert_eq(_no_portao(0, 10.0), Vector2(0, 0))
	assert_eq(_no_portao(1, 10.0), Vector2(-5.5, 0))
	assert_eq(_no_portao(2, 10.0), Vector2(5.5, 0))
	assert_eq(_no_portao(3, 10.0), Vector2(0, -2.5))
	assert_eq(_no_portao(4, 10.0), Vector2(-5.5, -2.5))
	assert_eq(_no_portao(5, 10.0), Vector2(5.5, -2.5))
	assert_eq(_no_portao(14, 10.0), Vector2(5.5, -10))
	assert_eq(_no_portao(15, 10.0), Vector2(0, -12.5), "a primeira depois das fileiras de 3")
	assert_eq(_no_portao(16, 10.0), Vector2(0, -15))
	assert_eq(_no_portao(19, 10.0), Vector2(0, -22.5))


## Com raio 5 cabem 3 fileiras; com raio 2, só a do portão.
func test_no_portao_a_coluna_do_meio_comeca_depois_das_fileiras_que_cabem() -> void:
	assert_eq(_no_portao(8, 5.0), Vector2(5.5, -5))
	assert_eq(_no_portao(9, 5.0), Vector2(0, -7.5))
	assert_eq(_no_portao(10, 5.0), Vector2(0, -10))
	assert_eq(_no_portao(2, 2.0), Vector2(5.5, 0), "só a fileira do ponto cabe")
	assert_eq(_no_portao(3, 2.0), Vector2(0, -2.5))


func test_no_portao_nenhuma_vaga_fica_atras_do_ponto() -> void:
	for vaga in 30:
		assert_true(_no_portao(vaga, 10.0).y <= 0.0, "vaga %d" % vaga)


## #252: as fileiras que cabem na frente do portão vêm do mapa: do portão para a frente, a cada
## `profundidade_da_vaga`, enquanto o meio da fileira fica na área do castelo. Na fase de teste (portão
## (0, 0), raio 5): 0; −2,5; −5 (na borda, que é castelo). Na praia (portão (0, 27), centro (0, 36), raio
## 20): 27; 24,5; 22; 19,5; 17 (o arco passa em 16).
func test_as_fileiras_na_frente_do_portao_vem_do_mapa() -> void:
	assert_eq(formacao.fileiras_na_frente_do_portao(_mapa()), 3)
	var praia := Catalogo.fase(&"praia_de_troia")
	assert_eq(Formacao.new(praia).fileiras_na_frente_do_portao(Mapa.new(praia)), 5)
	var maior := Fabrica.fase_de_teste()
	maior.raio_do_castelo = 10.0
	assert_eq(Formacao.new(maior).fileiras_na_frente_do_portao(Mapa.new(maior)), 5, "raio 10: até −10")
	var funda := Fabrica.fase_de_teste()
	funda.profundidade_da_vaga = 6.0
	assert_eq(Formacao.new(funda).fileiras_na_frente_do_portao(Mapa.new(funda)), 1, "a 6 u já sai do raio 5")
	var pequena := Fabrica.fase_de_teste()
	pequena.raio_do_castelo = 2.0
	assert_eq(Formacao.new(pequena).fileiras_na_frente_do_portao(Mapa.new(pequena)), 1, "raio 2: a −2,5 já sai")


func test_sem_profundidade_so_a_fileira_do_portao() -> void:
	var rasa := Fabrica.fase_de_teste()
	rasa.profundidade_da_vaga = 0.0
	assert_eq(Formacao.new(rasa).fileiras_na_frente_do_portao(Mapa.new(rasa)), 1)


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
