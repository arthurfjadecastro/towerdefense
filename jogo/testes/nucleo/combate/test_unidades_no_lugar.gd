extends GutTest
# Onde cada unidade está no mapa e como ela anda até o seu lugar no bloco (GDD §5.4).
# Infantaria de teste: velocidade 1, velocidade base 1 → 0,05 u por passo.

const Fabrica := preload("res://testes/apoio/fabrica.gd")

var partida: Partida


func before_each() -> void:
	partida = Partida.new(Fabrica.fase_de_teste())


func _infantarias() -> Array[FichaUnidade]:
	var lista: Array[FichaUnidade] = [Fabrica.infantaria(), Fabrica.infantaria()]
	return lista


func _assert_nos_lugares(tropa: Tropa, contexto: String) -> void:
	var lugares := partida.tropas.lugares(tropa, partida.mapa)
	for i in tropa.unidades.size():
		var pos := tropa.unidades[i].pos
		assert_almost_eq(pos.x, lugares[i].x, 0.001, "%s: x da unidade %d" % [contexto, i])
		assert_almost_eq(pos.y, lugares[i].y, 0.001, "%s: y da unidade %d" % [contexto, i])


func test_unidades_recem_compradas_nascem_nos_lugares_do_bloco_no_portao() -> void:
	partida.comprar_tropa(_infantarias())
	var tropa := partida.tropas.em_campo[0]
	# Portão em (0,0), eixos fixos do castelo: lado = (-1,0), então a 1ª unidade fica em x = +0,5.
	assert_eq(tropa.unidades[0].pos, Vector2(0.5, 0))
	assert_eq(tropa.unidades[1].pos, Vector2(-0.5, 0))
	_assert_nos_lugares(tropa, "recém-comprada")


func test_unidade_nasce_sem_alvo_e_sem_espera() -> void:
	partida.comprar_tropa(_infantarias())
	for unidade in partida.tropas.em_campo[0].unidades:
		assert_eq(unidade.alvo, 0)
		assert_eq(unidade.espera, 0)


func test_inimigo_nasce_livre_e_sem_espera() -> void:
	var inimigo := partida.criar_inimigo(Fabrica.inimigo(), 0)
	assert_eq(inimigo.bloqueador, 0)
	assert_eq(inimigo.espera, 0)


func test_andando_as_unidades_acompanham_o_bloco_ate_a_chegada() -> void:
	partida.mover_bandeira(Vector2(0, -15))
	partida.comprar_tropa(_infantarias())
	var tropa := partida.tropas.em_campo[0]
	# Do portão (0,0) até rota 0, s = 10: 5 u no castelo + 10 u de rota = 15 u = 300 passos.
	for n in 300:
		partida.avancar_passo()
		_assert_nos_lugares(tropa, "passo %d" % (n + 1))
	assert_true(partida.tropas.esta_no_ponto(tropa, partida.mapa))
	assert_almost_eq(tropa.unidades[0].pos.x, 0.5, 0.001)
	assert_almost_eq(tropa.unidades[0].pos.y, -15.0, 0.001)
	assert_almost_eq(tropa.unidades[1].pos.x, -0.5, 0.001)
	assert_almost_eq(tropa.unidades[1].pos.y, -15.0, 0.001)


func test_unidade_tirada_do_lugar_volta_005_por_passo_e_para_no_lugar() -> void:
	var tropa := Fabrica.tropa_parada(partida, _infantarias(), Posicao.na_rota(0, 10.0))
	var unidade := tropa.unidades[0]
	assert_eq(unidade.pos, Vector2(0.5, -15))
	unidade.pos = Vector2(3, -15)
	# De x = 3 até x = 0,5: 2,5 u a 0,05 por passo = 50 passos.
	for k in range(1, 50):
		partida.avancar_passo()
		assert_almost_eq(unidade.pos.x, 3.0 - 0.05 * k, 0.0001, "passo %d" % k)
		assert_eq(unidade.pos.y, -15.0)
	partida.avancar_passo()
	assert_eq(unidade.pos, Vector2(0.5, -15))
	for _i in 20:
		partida.avancar_passo()
	assert_eq(unidade.pos, Vector2(0.5, -15))
	assert_eq(tropa.unidades[1].pos, Vector2(-0.5, -15))
