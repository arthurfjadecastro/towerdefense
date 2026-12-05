extends GutTest
# Tropas no mesmo ponto de defesa não se sobrepõem: cada uma ocupa uma vaga (GDD §5.4).

const Fabrica := preload("res://testes/apoio/fabrica.gd")

var tropas: Tropas
var mapa: Mapa


func before_each() -> void:
	tropas = Tropas.new(Fabrica.formacao_de_teste(), Fabrica.registro(), Fabrica.eventos())
	mapa = Mapa.new(Fabrica.fase_de_teste())


## Cria a tropa no portão e manda para o ponto, como a Partida faz.
func _mandar(ponto: Posicao) -> Tropa:
	var tropa := tropas.criar(Fabrica.duas_infantarias(), Posicao.no_castelo(mapa.portao))
	tropas.definir_ponto(tropa, ponto, mapa)
	return tropa


func test_primeira_tropa_no_ponto_fica_com_a_vaga_0() -> void:
	assert_eq(_mandar(Posicao.na_rota(0, 10.0)).vaga, 0)


func test_as_seguintes_recebem_a_proxima_vaga() -> void:
	var vagas: Array[int] = []
	for i in 7:
		vagas.append(_mandar(Posicao.na_rota(0, 10.0)).vaga)
	assert_eq(vagas, [0, 1, 2, 3, 4, 5, 6] as Array[int])


func test_ponto_a_2_u_na_mesma_rota_e_o_mesmo_ponto() -> void:
	_mandar(Posicao.na_rota(0, 10.0))
	assert_eq(_mandar(Posicao.na_rota(0, 12.0)).vaga, 1)


func test_ponto_a_3_u_e_outro_ponto() -> void:
	_mandar(Posicao.na_rota(0, 10.0))
	assert_eq(_mandar(Posicao.na_rota(0, 13.0)).vaga, 0)


func test_rotas_diferentes_sao_pontos_diferentes() -> void:
	var a := _mandar(Posicao.na_rota(0, 20.0))
	var b := _mandar(Posicao.na_rota(1, 20.0))
	assert_eq(a.vaga, 0)
	assert_eq(b.vaga, 0)


func test_no_castelo_pontos_proximos_sao_o_mesmo_ponto() -> void:
	var a := _mandar(Posicao.no_castelo(Vector2(0, 0)))
	var b := _mandar(Posicao.no_castelo(Vector2(1, 0)))
	assert_eq(a.vaga, 0)
	assert_eq(b.vaga, 1)


func test_castelo_e_borda_da_rota_sao_pontos_diferentes() -> void:
	var a := _mandar(Posicao.no_castelo(Vector2(0, 0)))
	var b := _mandar(Posicao.na_rota(0, 20.0))
	assert_eq(a.vaga, 0)
	assert_eq(b.vaga, 0)
	assert_false(tropas.no_mesmo_ponto(a.ponto_de_defesa, b.ponto_de_defesa, mapa))


func test_quem_sai_libera_a_vaga_e_as_outras_nao_trocam() -> void:
	var t0 := _mandar(Posicao.na_rota(0, 10.0))
	var t1 := _mandar(Posicao.na_rota(0, 10.0))
	var t2 := _mandar(Posicao.na_rota(0, 10.0))
	tropas.definir_ponto(t1, Posicao.na_rota(1, 10.0), mapa)
	assert_eq(t0.vaga, 0)
	assert_eq(t2.vaga, 2)
	assert_eq(t1.vaga, 0, "no ponto novo ela é a primeira")
	assert_eq(_mandar(Posicao.na_rota(0, 10.0)).vaga, 1)


func test_receber_o_mesmo_ponto_nao_troca_a_vaga() -> void:
	_mandar(Posicao.na_rota(0, 10.0))
	_mandar(Posicao.na_rota(0, 10.0))
	var t2 := _mandar(Posicao.na_rota(0, 10.0))
	tropas.definir_ponto(t2, Posicao.na_rota(0, 10.0), mapa)
	assert_eq(t2.vaga, 2)
	tropas.definir_ponto(t2, Posicao.na_rota(0, 11.0), mapa)
	assert_eq(t2.vaga, 2)


func test_definir_ponto_guarda_copia() -> void:
	var ponto := Posicao.na_rota(0, 10.0)
	var tropa := _mandar(ponto)
	assert_not_same(tropa.ponto_de_defesa, ponto)
	assert_eq(tropa.ponto_de_defesa.s, 10.0)


func test_manter_a_vaga_com_buraco_no_ponto() -> void:
	var t0 := _mandar(Posicao.na_rota(0, 10.0))
	var t1 := _mandar(Posicao.na_rota(0, 10.0))
	var t2 := _mandar(Posicao.na_rota(0, 10.0))
	tropas.definir_ponto(t1, Posicao.na_rota(1, 10.0), mapa)
	tropas.definir_ponto(t2, Posicao.na_rota(0, 10.0), mapa)
	assert_eq(t0.vaga, 0)
	assert_eq(t2.vaga, 2, "o buraco da vaga 1 não puxa quem já está no ponto")


func test_manter_a_vaga_com_buraco_num_ponto_a_1_u() -> void:
	_mandar(Posicao.na_rota(0, 10.0))
	var t1 := _mandar(Posicao.na_rota(0, 10.0))
	var t2 := _mandar(Posicao.na_rota(0, 10.0))
	tropas.definir_ponto(t1, Posicao.na_rota(1, 10.0), mapa)
	tropas.definir_ponto(t2, Posicao.na_rota(0, 11.0), mapa)
	assert_eq(t2.vaga, 2)


func test_mesmo_ponto_nao_e_transitivo() -> void:
	var a := _mandar(Posicao.na_rota(0, 10.0))
	var b := _mandar(Posicao.na_rota(0, 12.0))
	var c := _mandar(Posicao.na_rota(0, 14.0))
	assert_eq(a.vaga, 0)
	assert_eq(b.vaga, 1)
	assert_eq(c.vaga, 0, "C só é vizinha de B; A está a 4 u")


# A vaga é por vizinhança: ao ser mandada para perto de C, A passa a ter outra vaga. É troca
# por ordem do jogador, não movimento sozinho.
func test_ordem_para_perto_de_outra_tropa_troca_a_vaga() -> void:
	var a := _mandar(Posicao.na_rota(0, 10.0))
	var c := _mandar(Posicao.na_rota(0, 14.0))
	assert_eq(a.vaga, 0)
	assert_eq(c.vaga, 0)
	tropas.definir_ponto(a, Posicao.na_rota(0, 11.9), mapa)
	assert_eq(a.vaga, 1)
	assert_eq(c.vaga, 0)


func test_a_largura_da_vaga_vem_da_fase() -> void:
	var fase := Fabrica.fase_de_teste()
	fase.largura_da_vaga = 8.0
	var mapa_largo := Mapa.new(fase)
	var largas := Tropas.new(Formacao.new(fase), Fabrica.registro(), Fabrica.eventos())
	var ponto := Posicao.na_rota(0, 10.0)
	for _i in 2:
		var tropa := largas.criar(Fabrica.duas_infantarias(), Posicao.no_castelo(mapa_largo.portao))
		largas.definir_ponto(tropa, ponto, mapa_largo)
	largas.em_campo[1].posicao = ponto.copia()
	assert_eq(largas.em_campo[1].vaga, 1)
	assert_almost_eq(largas.ancora(largas.em_campo[1], mapa_largo).distance_to(mapa_largo.ponto_de(ponto)), 8.0, 0.0001, "a 8 u, não a 5,5")
