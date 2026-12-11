extends GutTest
# A escolha da tropa que recebe a ordem de movimento no roteiro dos testes de ponta a ponta (#202): a
# viva mais antiga; sem nenhuma viva, uma comprada na hora; sem como comprar, a ordem não é dada e o
# motivo fica registrado. Com a partida de fábrica (castelo em volta de (0, 0), rotas pelos eixos).

const Fabrica := preload("res://testes/apoio/fabrica.gd")
const Roteiro := preload("res://testes/apoio/roteiro.gd")
const TropaNoPonto := preload("res://testes/apoio/tropa_no_ponto.gd")


## Compra o preset 1 da fase de teste (duas infantarias) se a Comida der; devolve se comprou.
func _comprar_o_preset(p: Partida) -> Callable:
	return func() -> bool: return p.comprar_preset(0) == Recusa.NENHUMA


func test_com_tropas_vivas_vai_a_mais_antiga_e_nada_e_comprado() -> void:
	var p := Partida.new(Fabrica.fase_de_teste())
	assert_eq(p.comprar_tropa(Fabrica.duas_infantarias()), Recusa.NENHUMA)
	assert_eq(p.comprar_tropa(Fabrica.duas_infantarias()), Recusa.NENHUMA)
	var mais_antiga := p.tropas.em_campo[0].id
	var ordem := Roteiro.escolher_a_ordem(p, 1, _comprar_o_preset(p))
	assert_eq(ordem.tropa, mais_antiga)
	assert_false(ordem.comprada)
	assert_eq(ordem.nao_dada, "")
	assert_eq(p.tropas.em_campo.size(), 2, "nada foi comprado")


func test_sem_tropa_viva_e_com_comida_compra_uma_e_manda_a_comprada() -> void:
	var p := Partida.new(Fabrica.fase_de_teste())
	assert_eq(p.tropas.em_campo.size(), 0)
	var ordem := Roteiro.escolher_a_ordem(p, 1, _comprar_o_preset(p))
	assert_true(ordem.comprada, "uma tropa foi comprada para a ordem")
	assert_eq(ordem.nao_dada, "")
	assert_eq(p.tropas.em_campo.size(), 1)
	assert_eq(ordem.tropa, p.tropas.em_campo[0].id, "a ordem vai para a comprada")
	assert_eq(ordem.rota, 1)
	assert_eq(p.mover_tropa(ordem.tropa, Roteiro.ponto_da_rota(p, ordem.rota, Roteiro.ATRAS)), Recusa.NENHUMA)
	assert_eq(p.tropas.por_id(ordem.tropa).ponto_de_defesa.rota, ordem.rota)


func test_sem_tropa_viva_e_sem_comida_a_ordem_nao_e_dada_e_fica_registrado() -> void:
	var fase := Fabrica.fase_de_teste()
	fase.comida_inicial = 0
	var p := Partida.new(fase)
	var ordem := Roteiro.escolher_a_ordem(p, 1, _comprar_o_preset(p))
	assert_eq(ordem.tropa, -1)
	assert_false(ordem.comprada)
	assert_string_contains(ordem.nao_dada, "nenhuma tropa viva")
	assert_eq(p.tropas.em_campo.size(), 0)


func test_a_tropa_que_ja_defende_a_rota_preferida_vai_para_a_seguinte() -> void:
	var p := Partida.new(Fabrica.fase_de_teste())
	assert_eq(TropaNoPonto.comprar_e_mandar(p, Fabrica.duas_infantarias(), Roteiro.ponto_da_rota(p, 1, Roteiro.FRENTE)), Recusa.NENHUMA)
	var ordem := Roteiro.escolher_a_ordem(p, 1, _comprar_o_preset(p))
	assert_eq(ordem.rota, 2, "o destino é sempre outra rota")
