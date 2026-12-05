extends GutTest
# Rota: caminho em linha quebrada, percorrido por distância s (GDD §10).

const Fabrica := preload("res://testes/apoio/fabrica.gd")
const Ajuda := preload("res://testes/apoio/ajuda.gd")

var r: Rota


func before_each() -> void:
	r = Rota.new(Fabrica.fase_de_teste().rotas[2])


func test_comprimento_inicio_e_fim() -> void:
	assert_almost_eq(r.comprimento, 30.0, 0.001)
	Ajuda.assert_vetor(self, r.inicio(), Vector2(25, -10))
	Ajuda.assert_vetor(self, r.fim(), Vector2(5, 0))


func test_ponto_em() -> void:
	Ajuda.assert_vetor(self, r.ponto_em(0.0), Vector2(25, -10))
	Ajuda.assert_vetor(self, r.ponto_em(5.0), Vector2(25, -5))
	Ajuda.assert_vetor(self, r.ponto_em(10.0), Vector2(25, 0))
	Ajuda.assert_vetor(self, r.ponto_em(20.0), Vector2(15, 0))
	Ajuda.assert_vetor(self, r.ponto_em(30.0), Vector2(5, 0))


func test_ponto_em_fora_da_rota_vale_a_ponta() -> void:
	Ajuda.assert_vetor(self, r.ponto_em(-3.0), Vector2(25, -10))
	Ajuda.assert_vetor(self, r.ponto_em(99.0), Vector2(5, 0))


func test_direcao_em() -> void:
	Ajuda.assert_vetor(self, r.direcao_em(5.0), Vector2(0, 1))
	Ajuda.assert_vetor(self, r.direcao_em(20.0), Vector2(-1, 0))
	Ajuda.assert_vetor(self, r.direcao_em(-3.0), Vector2(0, 1))


func test_direcao_num_vertice_e_a_do_trecho_seguinte() -> void:
	Ajuda.assert_vetor(self, r.direcao_em(10.0), Vector2(-1, 0))


func test_direcao_no_fim_e_a_do_ultimo_trecho() -> void:
	Ajuda.assert_vetor(self, r.direcao_em(30.0), Vector2(-1, 0))


func test_s_mais_proximo() -> void:
	assert_almost_eq(r.s_mais_proximo(Vector2(27, -5)), 5.0, 0.001)
	assert_almost_eq(r.s_mais_proximo(Vector2(15, 3)), 20.0, 0.001)
	assert_almost_eq(r.s_mais_proximo(Vector2(40, -20)), 0.0, 0.001)
	assert_almost_eq(r.s_mais_proximo(Vector2(0, 0)), 30.0, 0.001)
	assert_almost_eq(r.s_mais_proximo(Vector2(26, 1)), 10.0, 0.001)


func test_pontos_repetidos_nao_dao_nan() -> void:
	var rr := Rota.new(PackedVector2Array([Vector2(0, 0), Vector2(0, 0), Vector2(10, 0)]))
	assert_almost_eq(rr.comprimento, 10.0, 0.001)
	Ajuda.assert_vetor(self, rr.ponto_em(5.0), Vector2(5, 0))
	var d := rr.direcao_em(0.0)
	Ajuda.assert_vetor(self, d, Vector2(1, 0))
	assert_false(is_nan(d.x) or is_nan(d.y))
	assert_false(is_nan(rr.s_mais_proximo(Vector2(4, 3))))


func test_rota_de_um_ponto_so() -> void:
	var rr := Rota.new(PackedVector2Array([Vector2(3, 4)]))
	assert_almost_eq(rr.comprimento, 0.0, 0.001)
	Ajuda.assert_vetor(self, rr.ponto_em(7.0), Vector2(3, 4))
	assert_almost_eq(rr.s_mais_proximo(Vector2(9, 9)), 0.0, 0.001)


func test_rota_vazia() -> void:
	var rr := Rota.new(PackedVector2Array())
	assert_almost_eq(rr.comprimento, 0.0, 0.001)
	Ajuda.assert_vetor(self, rr.ponto_em(1.0), Vector2(0, 0))


func test_numero_de_pontos() -> void:
	assert_eq(r.numero_de_pontos(), 3)
	assert_eq(Rota.new(PackedVector2Array()).numero_de_pontos(), 0)


## Rota 2: (25,-10) a (25,0) a (5,0); o vértice do meio está em s = 10.
func test_vertices_entre_sem_distancia_e_vazio() -> void:
	assert_eq(r.vertices_entre(5.0, 5.0).size(), 0)
	assert_eq(r.vertices_entre(10.0, 10.0).size(), 0)


func test_vertices_entre_devolve_os_do_meio_na_ordem_de_quem_anda() -> void:
	assert_eq(r.vertices_entre(5.0, 20.0), PackedVector2Array([Vector2(25, 0)]))
	assert_eq(r.vertices_entre(20.0, 5.0), PackedVector2Array([Vector2(25, 0)]))
	assert_eq(r.vertices_entre(-1.0, 40.0), PackedVector2Array([Vector2(25, -10), Vector2(25, 0), Vector2(5, 0)]))
	assert_eq(r.vertices_entre(40.0, -1.0), PackedVector2Array([Vector2(5, 0), Vector2(25, 0), Vector2(25, -10)]))


## Vértice exatamente em s_de ou s_ate não entra: o `caminho` já acrescenta os dois pontos
## das pontas e não pode repetir.
func test_vertices_entre_nao_inclui_o_vertice_que_cai_nas_pontas() -> void:
	assert_eq(r.vertices_entre(10.0, 20.0).size(), 0)
	assert_eq(r.vertices_entre(5.0, 10.0).size(), 0)
	assert_eq(r.vertices_entre(20.0, 10.0).size(), 0)
