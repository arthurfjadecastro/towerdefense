extends GutTest
# No caminho, para e luta (GDD §5.3): "se a tropa enviada encontra um inimigo no trajeto, ela para e
# luta; se vencer, segue até o destino." A tropa andando bloqueia, ajuda e atira, com o raio medido
# da posição atual dela [C], menos contra quem ela soltou e de quem recua (test_retirada.gd). Em
# combate ela não anda (controle coletivo): enquanto alguma unidade dela tem alvo, algum arqueiro
# dela tem inimigo ao alcance ou uma unidade dela apanha de um inimigo encostado nela [C]. Só
# "chega" no ponto de defesa.
#
# Contas usadas abaixo. Rota 0 reta de (0,-25) a (0,-5): o ponto em s é (0; −25 + s). Infantaria e
# inimigo de teste: vida 100, ataque 10, intervalo 20 passos, raio 3, contato 1 u, 0,05 u por passo.
# Tropa de 2 infantarias parada em s = 19, unidades em (±0,5;-6), mandada antes da chamada 1 para
# s = 5, (0,-20): rota acima, a 0,05 por passo; as unidades andam no lugar delas, em (±0,5; y da
# tropa). Inimigo nascido em s = 0 antes da chamada 1. A decisão da chamada k vê a tropa em
# s = 19 − 0,05 × (k − 1) e o inimigo em s = 0,05 × (k − 1): a distância a pé, medida da posição
# atual da tropa, é 19 − 0,1 × (k − 1), e chega a 3 na chamada 161 (tropa em s = 11, (0,-14);
# inimigo em s = 8, (0,-17)). As duas unidades estão a √9,25 ≈ 3,041 dele: a 1ª (menor id) o
# bloqueia e a 2ª ajuda; as duas andam 2,041 u, 41 passos, e encostam na 201. Golpes de 10 pelos
# dois lados na 201, 221, 241, 261 e 281: ele morre na 281 (a bloqueadora fica com 50). Na 282 a
# tropa volta a andar: de s = 11 a s = 5 são 6 u, 120 passos (282 a 401).

const Fabrica := preload("res://testes/apoio/fabrica.gd")
const Ajuda := preload("res://testes/apoio/ajuda.gd")

const ENCONTRO := 161
const MORTE := 281
const CHEGADA := 401

var partida: Partida


func before_each() -> void:
	partida = Partida.new(Fabrica.fase_de_teste())


func _ate_a_chamada(chamada: int) -> void:
	Ajuda.rodar(partida, chamada - partida.relogio.passo)


## A tropa de 2 infantarias (ou `unidades`) em s = 19 mandada para s = 5.
func _mandada_rota_acima(unidades: Variant = null) -> Tropa:
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 19.0, unidades)
	assert_eq(partida.mover_tropa(tropa.id, Vector2(0, -20)), Recusa.NENHUMA)
	return tropa


func _ids_das_unidades(tropa: Tropa) -> Array[int]:
	var ids: Array[int] = []
	for unidade in tropa.unidades:
		ids.append(unidade.id)
	return ids


func test_mandada_rota_acima_ela_para_no_encontro_luta_e_depois_segue_ate_o_destino() -> void:
	var tropa := _mandada_rota_acima()
	var inimigo := partida.criar_inimigo(Fabrica.inimigo(), 0)
	_ate_a_chamada(ENCONTRO - 1)
	assert_eq(inimigo.bloqueador, 0)
	assert_almost_eq(tropa.posicao.s, 11.0, 0.0001)
	_ate_a_chamada(ENCONTRO)
	assert_eq(inimigo.bloqueador, tropa.unidades[0].id, "bloqueado pela 1ª na 161")
	assert_eq(tropa.unidades[1].alvo, inimigo.id, "a 2ª ajuda")
	assert_almost_eq(inimigo.s, 8.0, 0.0001)
	for n in range(ENCONTRO, MORTE + 1):
		_ate_a_chamada(n)
		assert_almost_eq(tropa.posicao.s, 11.0, 0.0001, "parada enquanto luta (chamada %d)" % n)
		assert_false(partida.tropas.esta_no_ponto(tropa))
		if n < MORTE:
			assert_true(partida.inimigos.has(inimigo), "chamada %d" % n)
	assert_false(partida.inimigos.has(inimigo), "morre na 281")
	assert_eq(tropa.unidades[0].vida, 50.0)
	_ate_a_chamada(MORTE + 1)
	assert_almost_eq(tropa.posicao.s, 10.95, 0.0001, "volta a andar na 282")
	var eventos: Array[Evento] = []
	Ajuda.rodar_recolhendo(partida, CHEGADA - 1 - partida.relogio.passo, eventos)
	assert_false(partida.tropas.esta_no_ponto(tropa))
	assert_eq(Ajuda.eventos_do_tipo(eventos, Evento.Tipo.TROPA_CHEGOU).size(), 0, "só chega no ponto de defesa")
	Ajuda.rodar_recolhendo(partida, 1, eventos)
	assert_true(partida.tropas.esta_no_ponto(tropa), "chega na 401")
	assert_eq(Ajuda.eventos_do_tipo(eventos, Evento.Tipo.TROPA_CHEGOU).size(), 1)


func test_dois_inimigos_seguidos_ela_para_duas_vezes() -> void:
	# O 2º nasce em s = 0 depois da 281, quando o 1º morre. A decisão da chamada k ≥ 282 vê a tropa
	# em s = 11 − 0,05 × (k − 282) e ele em s = 0,05 × (k − 282): a 3 u na 362 (tropa em s = 7,
	# ele em s = 4). As unidades já se reagruparam (o lugar vem ao encontro delas): a mesma conta
	# do 1º, encostam na 402 e ele morre na 482. Na 483 ela volta a andar: de s = 7 a s = 5, 40
	# passos, chega na 522.
	var tropa := _mandada_rota_acima()
	partida.criar_inimigo(Fabrica.inimigo(), 0)
	_ate_a_chamada(MORTE)
	var segundo := partida.criar_inimigo(Fabrica.inimigo(), 0)
	_ate_a_chamada(361)
	assert_eq(segundo.bloqueador, 0)
	_ate_a_chamada(362)
	assert_eq(segundo.bloqueador, tropa.unidades[0].id, "o 2º encontro, na 362")
	assert_almost_eq(tropa.posicao.s, 7.0, 0.0001)
	_ate_a_chamada(481)
	assert_true(partida.inimigos.has(segundo))
	assert_almost_eq(tropa.posicao.s, 7.0, 0.0001, "parada de novo")
	_ate_a_chamada(482)
	assert_false(partida.inimigos.has(segundo))
	_ate_a_chamada(521)
	assert_false(partida.tropas.esta_no_ponto(tropa))
	_ate_a_chamada(522)
	assert_true(partida.tropas.esta_no_ponto(tropa))


func test_tropa_de_arqueiros_andando_para_e_atira_e_depois_segue() -> void:
	# Arqueiros de raio 7 e um inimigo parado em s = 3, (0,-22), com vida 30. A decisão da chamada k
	# vê a tropa em s = 19 − 0,05 × (k − 1), a 16 − 0,05 × (k − 1) dele em linha reta: 7 na 181
	# (tropa em s = 10). Os dois atiram na 181, de (±0,5;-15), a 7,018 u: as flechas chegam na
	# 181 + 7 = 188 (vida 10). As da 201 chegam na 208: ele morre. Parada de 181 a 208; na 209 ela
	# volta a andar: de s = 10 a s = 5, 100 passos (209 a 308).
	var arqueiro := Fabrica.arqueiro()
	arqueiro.raio = 7.0
	var tropa := _mandada_rota_acima([arqueiro, arqueiro])
	var ficha := Fabrica.inimigo(0.0)
	ficha.vida = 30.0
	var inimigo := partida.criar_inimigo(ficha, 0)
	inimigo.s = 3.0
	_ate_a_chamada(180)
	assert_eq(partida.projeteis.em_voo.size(), 0)
	_ate_a_chamada(181)
	assert_eq(partida.projeteis.em_voo.size(), 2, "atiram na 181")
	for n in range(181, 209):
		_ate_a_chamada(n)
		assert_almost_eq(tropa.posicao.s, 10.0, 0.0001, "parada enquanto ele está ao alcance (chamada %d)" % n)
	assert_false(partida.inimigos.has(inimigo), "morre na 208")
	_ate_a_chamada(209)
	assert_almost_eq(tropa.posicao.s, 9.95, 0.0001, "segue na 209")
	_ate_a_chamada(307)
	assert_false(partida.tropas.esta_no_ponto(tropa))
	_ate_a_chamada(308)
	assert_true(partida.tropas.esta_no_ponto(tropa))


func test_a_que_recua_de_um_inimigo_nao_para_por_ele_mas_para_por_outro_adiante() -> void:
	# Tropa em s = 10 bloqueia o 1º, posto em s = 7, na chamada 1, e é mandada rota acima, para
	# s = 1, (0,-24): anda a partir da 2. O 2º nasce em s = 0 antes da 1. A decisão da chamada k ≥ 2
	# vê a tropa em s = 10 − 0,05 × (k − 2), o 1º (solto) em 7 + 0,05 × (k − 2) e o 2º em
	# 0,05 × (k − 1). Ela cruza o 1º na 32 e o tem a até 3 u a pé de 2 a 62, sem parar; o 2º fica
	# a 10,15 − 0,1k: a 3,05 na 71 e a 2,95 na 72, quando ela o bloqueia e para, em s = 6,5.
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0)
	var solto := partida.criar_inimigo(Fabrica.inimigo(), 0)
	solto.s = 7.0
	var outro := partida.criar_inimigo(Fabrica.inimigo(), 0)
	_ate_a_chamada(1)
	assert_eq(solto.bloqueador, tropa.unidades[0].id)
	partida.mover_tropa(tropa.id, Vector2(0, -24))
	for n in range(2, 72):
		_ate_a_chamada(n)
		assert_eq(solto.bloqueador, 0, "chamada %d" % n)
		assert_eq(solto.presa, 0, "chamada %d" % n)
		assert_eq(outro.bloqueador, 0, "chamada %d" % n)
		assert_almost_eq(tropa.posicao.s, 10.0 - 0.05 * (n - 1), 0.0001, "não para pelo solto (chamada %d)" % n)
	_ate_a_chamada(72)
	assert_true(_ids_das_unidades(tropa).has(outro.bloqueador), "o outro é bloqueado na 72")
	assert_almost_eq(tropa.posicao.s, 6.5, 0.0001, "e ela para")
	assert_eq(solto.bloqueador, 0)


func test_inimigo_fora_do_alcance_nao_a_faz_parar() -> void:
	# Mandada de s = 19 para s = 7, (0,-18): 12 u, 240 passos. Um inimigo parado em s = 3,5 fica, no
	# mínimo, a 3,5 u a pé dela (raio 3) e a √(0,25 + 12,25) ≈ 3,54 u das unidades (raio dele 3).
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 19.0)
	partida.mover_tropa(tropa.id, Vector2(0, -18))
	var inimigo := partida.criar_inimigo(Fabrica.inimigo(0.0), 0)
	inimigo.s = 3.5
	_ate_a_chamada(239)
	assert_false(partida.tropas.esta_no_ponto(tropa))
	_ate_a_chamada(240)
	assert_true(partida.tropas.esta_no_ponto(tropa), "sem parar: chega na 240")
	assert_eq(inimigo.bloqueador, 0)
	assert_eq(inimigo.presa, 0)


func test_ordem_nova_durante_a_luta_no_caminho_solta_e_segue_para_o_destino_novo() -> void:
	# Depois da 210 (em luta desde a 161, golpes na 201), ordem para s = 17, (0,-8): de s = 11 são
	# 6 u, 120 passos (211 a 330). O inimigo, solto em s = 8, anda atrás dela, 3 u a pé, e passa
	# perto da bloqueadora, que ficou para trás (fator de reagrupamento 1): ninguém prende, ninguém
	# bate. Ela chega na 330 com ele em s = 14, a 3 u. Mudou na revisão (decisão do controlador
	# [C]): antes ele era bloqueado de novo na 331; agora continua ignorado enquanto ao alcance,
	# passa por ela e chega ao portão (s = 25) na 210 + 340 = 550.
	var tropa := _mandada_rota_acima()
	var inimigo := partida.criar_inimigo(Fabrica.inimigo(), 0)
	_ate_a_chamada(210)
	assert_eq(inimigo.vida, 80.0)
	partida.mover_tropa(tropa.id, Vector2(0, -8))
	assert_eq(tropa.recuando_de, [inimigo.id] as Array[int])
	for n in range(211, 331):
		_ate_a_chamada(n)
		assert_eq(inimigo.bloqueador, 0, "chamada %d" % n)
		assert_eq(inimigo.presa, 0, "chamada %d" % n)
		assert_almost_eq(inimigo.s, 8.0 + 0.05 * (n - 210), 0.0001, "chamada %d" % n)
		if n < 330:
			assert_almost_eq(tropa.posicao.s, 11.0 + 0.05 * (n - 210), 0.0001, "chamada %d" % n)
	assert_true(partida.tropas.esta_no_ponto(tropa), "chega na 330")
	assert_eq(tropa.recuando_de, [inimigo.id] as Array[int])
	assert_eq(inimigo.vida, 80.0)
	for n in range(331, 550):
		_ate_a_chamada(n)
		assert_eq(inimigo.bloqueador, 0, "chamada %d" % n)
	assert_eq(partida.vidas, 20)
	_ate_a_chamada(550)
	assert_eq(partida.vidas, 19, "passa e chega ao portão")


func test_tropa_eliminada_no_caminho_some_e_o_inimigo_segue() -> void:
	# Unidades com vida 10 contra um inimigo de ataque 100 e vida 1000. Encontro na 161, contato na
	# 201: ele mata a bloqueadora e a ajudante herda o bloqueio; na 221 ele a mata também. A tropa
	# sai de campo na 221; na 222 ele volta a andar, de s = 8.
	var fraca := Fabrica.infantaria()
	fraca.vida = 10.0
	var tropa := _mandada_rota_acima([fraca, fraca])
	var forte := Fabrica.inimigo()
	forte.ataque = 100.0
	forte.vida = 1000.0
	var inimigo := partida.criar_inimigo(forte, 0)
	var eventos: Array[Evento] = []
	Ajuda.rodar_recolhendo(partida, 201, eventos)
	assert_eq(tropa.unidades.size(), 1)
	assert_eq(inimigo.bloqueador, tropa.unidades[0].id, "a ajudante herdou")
	Ajuda.rodar_recolhendo(partida, 20, eventos)
	assert_false(partida.tropas.em_campo.has(tropa), "eliminada na 221")
	assert_eq(Ajuda.eventos_do_tipo(eventos, Evento.Tipo.TROPA_ELIMINADA).size(), 1)
	assert_almost_eq(inimigo.s, 8.0, 0.0001)
	_ate_a_chamada(222)
	assert_eq(inimigo.bloqueador, 0)
	assert_almost_eq(inimigo.s, 8.05, 0.0001, "segue a rota")


func test_a_tropa_nao_abandona_a_unidade_que_apanha_de_um_inimigo_encostado() -> void:
	# [C] Arqueiros de raio 0,5: nenhum inimigo fica ao alcance deles, e eles não bloqueiam. O
	# inimigo (vida 1000) a 3 u em linha reta de um arqueiro toma-o como presa: 0,25 + (19 −
	# 0,1 × (k − 1))² ≤ 9 na 162 (dy = 2,9). Ele anda até o arqueiro, que anda ao encontro dele com
	# a tropa: a distância cai cerca de 0,1 por passo, de 2,94 ao contato de 1 u em 20 passos,
	# encostando na 181 (conta passo a passo fora do jogo, com a mesma regra). Da decisão da 182
	# em diante a tropa não anda: a unidade apanha encostada.
	var arqueiro := Fabrica.arqueiro()
	arqueiro.raio = 0.5
	var tropa := _mandada_rota_acima([arqueiro, arqueiro])
	var ficha := Fabrica.inimigo()
	ficha.vida = 1000.0
	var inimigo := partida.criar_inimigo(ficha, 0)
	_ate_a_chamada(161)
	assert_eq(inimigo.presa, 0)
	_ate_a_chamada(162)
	assert_eq(inimigo.presa, tropa.unidades[0].id)
	_ate_a_chamada(181)
	var presa := tropa.unidades[0]
	assert_lt(presa.pos.distance_to(partida.mapa.ponto_do(inimigo)), 1.0001, "encostou na 181")
	var parada_em := tropa.posicao.s
	for n in range(182, 240):
		_ate_a_chamada(n)
		assert_almost_eq(tropa.posicao.s, parada_em, 0.0001, "não anda enquanto ela apanha (chamada %d)" % n)
	assert_lt(presa.vida, 100.0)
