extends GutTest
# A unidade sem alvo e fora do lugar volta ao bloco mais rápido (velocidade × fator de
# reagrupamento da fase), para a tropa andar como bloco único (GDD §5.3).
#
# Fase de teste com fator 1,5: a unidade (0,05 u por passo) anda 0,075 u por passo para o lugar;
# a tropa anda 0,05 u por passo, então quem volta ganha 0,025 u por passo sobre ela.

const Fabrica := preload("res://testes/apoio/fabrica.gd")

var partida: Partida


func before_each() -> void:
	var fase := Fabrica.fase_de_teste()
	fase.fator_de_reagrupamento = 1.5
	partida = Partida.new(fase)


func _tropa_em(s: float) -> Tropa:
	var unidades: Array[FichaUnidade] = [Fabrica.infantaria(), Fabrica.infantaria()]
	return Fabrica.tropa_parada(partida, unidades, Posicao.na_rota(0, s))


func _rodar(passos: int) -> void:
	for _i in passos:
		partida.avancar_passo()


func _folga_do_lugar(tropa: Tropa, indice: int) -> float:
	return tropa.unidades[indice].pos.distance_to(partida.tropas.lugares(tropa, partida.mapa)[indice])


func test_unidade_tirada_do_lugar_volta_a_0_075_por_passo() -> void:
	var tropa := _tropa_em(10.0)
	tropa.unidades[0].pos += Vector2(3, 0)
	# 3 u a 0,075 u por passo: 40 passos. Depois de 39 faltam 0,075 u; no 40º ela chega.
	_rodar(1)
	assert_almost_eq(_folga_do_lugar(tropa, 0), 3.0 - 0.075, 0.0001)
	_rodar(38)
	assert_almost_eq(_folga_do_lugar(tropa, 0), 0.075, 0.0001, "depois de 39 passos")
	_rodar(1)
	assert_almost_eq(_folga_do_lugar(tropa, 0), 0.0, 0.0001, "no 40º passo")
	assert_almost_eq(_folga_do_lugar(tropa, 1), 0.0, 0.0001)


func test_unidade_com_alvo_continua_na_velocidade_normal() -> void:
	var tropa := _tropa_em(10.0)
	var inimigo := partida.criar_inimigo(Fabrica.inimigo(), 0)
	_rodar(141)
	# Bloqueado na chamada 141: a unidade deu um passo de 0,05 u (não de 0,075) rumo ao inimigo,
	# que está a √9,25 ≈ 3,0414 u do lugar dela.
	assert_ne(inimigo.bloqueador, 0)
	assert_almost_eq(_folga_do_lugar(tropa, 0), 0.05, 0.0001)


func test_ordem_no_contato_a_unidade_alcanca_o_bloco_em_movimento_e_fica_nele() -> void:
	var tropa := _tropa_em(10.0)
	partida.criar_inimigo(Fabrica.inimigo(), 0)
	_rodar(181)
	# No contato a unidade está a √9,25 − 1 ≈ 2,0414 u do lugar. Ordem para o portão: a tropa
	# anda 0,05 u por passo e a unidade 0,075, então a distância cai pelo menos 0,025 por passo
	# (e, como o lugar anda quase na direção dela, quase só isso): 2,0414 / 0,025 ≈ 81,7, ou
	# seja, no 82º passo ela está no lugar. Antes disso, em 40 passos, ainda falta mais de 0,9 u.
	assert_almost_eq(_folga_do_lugar(tropa, 0), sqrt(9.25) - 1.0, 0.001)
	partida.mover_tropa(tropa.id, Vector2(0, 0))
	_rodar(40)
	assert_gt(_folga_do_lugar(tropa, 0), 0.9, "40 passos depois ainda atrás do bloco")
	_rodar(42)
	assert_almost_eq(_folga_do_lugar(tropa, 0), 0.0, 0.0001, "82 passos depois no lugar")
	# A tropa ainda anda (300 passos até o portão) e a unidade fica no lugar dela.
	for n in 50:
		_rodar(1)
		assert_almost_eq(_folga_do_lugar(tropa, 0), 0.0, 0.0001, "passo %d depois" % (83 + n))
	assert_false(partida.tropas.esta_no_ponto(tropa, partida.mapa))
