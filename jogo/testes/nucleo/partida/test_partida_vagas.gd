extends GutTest
# A Partida dá a vaga à tropa na compra e em mover_tropa (GDD §5.4).

const Fabrica := preload("res://testes/apoio/fabrica.gd")
const TropaNoPonto := preload("res://testes/apoio/tropa_no_ponto.gd")

var partida: Partida


func before_each() -> void:
	partida = Partida.new(Fabrica.fase_de_teste())


## Mudou no #252: antes as três compradas para o ponto pela regra que escolhia antes o ponto das próximas
## compras (retirada no #252); depois cada uma comprada e mandada para lá no mesmo passo. As vagas são as
## mesmas.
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


## #252: compradas quatro, a quarta (vaga 3) espera uma fileira à frente do portão (0, 0), rumo às rotas,
## e nasce lá: as unidades dela em y −2,5, nenhuma atrás do portão.
func test_a_quarta_comprada_espera_uma_fileira_a_frente_do_portao() -> void:
	for _i in 4:
		assert_eq(partida.comprar_tropa(Fabrica.duas_infantarias()), Recusa.NENHUMA)
	var quarta := partida.tropas.em_campo[3]
	assert_eq(quarta.vaga, 3)
	for unidade in quarta.unidades:
		assert_almost_eq(unidade.pos.y, -2.5, 0.0001, "unidade %d em %s" % [unidade.id, unidade.pos])


## Quem sai do portão libera a vaga, e a próxima comprada pega a menor livre: compradas duas (vagas 0 e
## 1 no portão), a da vaga 0 é mandada para a rota A; a terceira comprada fica com a vaga 0 do portão e
## a da vaga 1 continua nela.
func test_quem_sai_do_portao_libera_a_vaga_e_a_proxima_compra_pega_a_menor_livre() -> void:
	assert_eq(partida.comprar_tropa(Fabrica.duas_infantarias()), Recusa.NENHUMA)
	assert_eq(partida.comprar_tropa(Fabrica.duas_infantarias()), Recusa.NENHUMA)
	var primeira := partida.tropas.em_campo[0]
	var segunda := partida.tropas.em_campo[1]
	assert_eq([primeira.vaga, segunda.vaga], [0, 1])
	assert_eq(partida.mover_tropa(primeira.id, Vector2(0, -15)), Recusa.NENHUMA)
	assert_eq(primeira.ponto_de_defesa.rota, 0, "a primeira foi mandada para a rota A")
	assert_eq(partida.comprar_tropa(Fabrica.duas_infantarias()), Recusa.NENHUMA)
	var terceira := partida.tropas.em_campo[2]
	assert_true(terceira.ponto_de_defesa.esta_no_castelo(), "a terceira espera no portão")
	assert_eq(terceira.vaga, 0, "pega a vaga 0, que a primeira liberou")
	assert_eq(segunda.vaga, 1, "a segunda continua na vaga 1")
	assert_eq(terceira.unidades[0].pos, Vector2(0.5, 0), "e nasce no meio do portão")
