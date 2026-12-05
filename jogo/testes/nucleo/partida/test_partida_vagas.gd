extends GutTest
# A Partida dá a vaga à tropa na compra e em mover_tropa (GDD §5.4).

const Fabrica := preload("res://testes/apoio/fabrica.gd")

var partida: Partida


func before_each() -> void:
	partida = Partida.new(Fabrica.fase_de_teste())


func _dois() -> Array[FichaUnidade]:
	var lista: Array[FichaUnidade] = [Fabrica.infantaria(), Fabrica.infantaria()]
	return lista


func test_tres_compras_com_a_bandeira_no_mesmo_ponto_ficam_nas_vagas_0_1_2() -> void:
	partida.mover_bandeira(Vector2(0, -15))
	for i in 3:
		partida.comprar_tropa(_dois())
	var vagas: Array[int] = []
	for tropa in partida.tropas.em_campo:
		vagas.append(tropa.vaga)
	assert_eq(vagas, [0, 1, 2] as Array[int])


func test_mover_tropa_para_o_ponto_ocupado_pega_a_proxima_vaga() -> void:
	partida.mover_bandeira(Vector2(0, -15))
	for i in 3:
		partida.comprar_tropa(_dois())
	partida.mover_bandeira(Vector2(-15, 0))
	partida.comprar_tropa(_dois())
	var quarta := partida.tropas.em_campo[3]
	assert_eq(quarta.vaga, 0)
	assert_eq(partida.mover_tropa(quarta.id, Vector2(0, -15)), Recusa.NENHUMA)
	assert_eq(quarta.vaga, 3)


func test_compras_no_portao_nao_dividem_vaga() -> void:
	partida.comprar_tropa(_dois())
	partida.comprar_tropa(_dois())
	assert_eq(partida.tropas.em_campo[0].vaga, 0)
	assert_eq(partida.tropas.em_campo[1].vaga, 1)
