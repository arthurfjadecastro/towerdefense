extends GutTest
# A Partida dá a vaga à tropa na compra e em mover_tropa (GDD §5.4).

const Fabrica := preload("res://testes/apoio/fabrica.gd")
const TropaNoPonto := preload("res://testes/apoio/tropa_no_ponto.gd")

var partida: Partida


func before_each() -> void:
	partida = Partida.new(Fabrica.fase_de_teste())


## Mudou no #252: antes as três compradas com o ponto de reunião no ponto; depois cada uma comprada e mandada
## para lá no mesmo passo. As vagas são as mesmas.
func test_tres_compras_mandadas_ao_mesmo_ponto_ficam_nas_vagas_0_1_2() -> void:
	for i in 3:
		assert_eq(TropaNoPonto.comprar_e_mandar(partida, Fabrica.duas_infantarias(), Vector2(0, -15)), Recusa.NENHUMA)
	var vagas: Array[int] = []
	for tropa in partida.tropas.em_campo:
		vagas.append(tropa.vaga)
	assert_eq(vagas, [0, 1, 2] as Array[int])


func test_mover_tropa_para_o_ponto_ocupado_pega_a_proxima_vaga() -> void:
	for i in 3:
		assert_eq(TropaNoPonto.comprar_e_mandar(partida, Fabrica.duas_infantarias(), Vector2(0, -15)), Recusa.NENHUMA)
	assert_eq(TropaNoPonto.comprar_e_mandar(partida, Fabrica.duas_infantarias(), Vector2(-15, 0)), Recusa.NENHUMA)
	var quarta := partida.tropas.em_campo[3]
	assert_eq(quarta.vaga, 0)
	assert_eq(partida.mover_tropa(quarta.id, Vector2(0, -15)), Recusa.NENHUMA)
	assert_eq(quarta.vaga, 3)


func test_compras_no_portao_nao_dividem_vaga() -> void:
	partida.comprar_tropa(Fabrica.duas_infantarias())
	partida.comprar_tropa(Fabrica.duas_infantarias())
	assert_eq(partida.tropas.em_campo[0].vaga, 0)
	assert_eq(partida.tropas.em_campo[1].vaga, 1)
