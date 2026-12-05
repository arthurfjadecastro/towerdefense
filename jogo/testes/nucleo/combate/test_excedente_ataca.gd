extends GutTest
# O excedente para e ataca (decisão do John no #64, opção B): o inimigo corpo a corpo sem
# bloqueador para e ataca qualquer unidade do jogador a até o raio dele, em linha reta, e só
# avança quando não há mais ninguém vivo no raio. Fora do caminho, o `s` dele não muda; sem
# presa, ele volta em linha reta ao ponto do caminho em `s` e segue.
#
# Contas usadas abaixo. Rota 0 reta de (0,-25) a (0,-5), depois a travessia até o portão (0,0).
# Inimigo e unidades de teste: raio 3, 0,05 u por passo, contato 1 u, intervalo 20 passos. O
# inimigo nasce em s = 0 antes da chamada N e a decisão da chamada k o vê em s = 0,05 × (k − N).
# Tropa parada em rota 0, s = 10, ponto (0,-15). Com duas unidades, os lugares são (0,5;-15) e
# (-0,5;-15); com três, (1,-15), (0,-15) e (-1,-15).
#
# Cena dos três inimigos (tropa de 2 infantarias): A em s = 8, (0,-17), e B em s = 7,5, (0,-17,5),
# postos à mão, já ao alcance; C nasce em s = 0, também antes da chamada 1. Na chamada 1 A, o mais
# avançado, fica com a 1ª (empate a √4,25: menor id) e B com a 2ª. A 1ª anda √4,25 − 1 = 1,0616 u
# (22 passos) e para em (0,2425;-16,0299); a 2ª anda √6,5 − 1 = 1,5495 u (31 passos) e para em
# (-0,1961;-16,5194). C, em (0; −25 + 0,05 (k − 1)), chega a 3 u da 2ª quando
# 0,0385 + (y + 16,5194)² ≤ 9, y ≥ −19,513: s = 5,5, chamada 111 (na 110, s = 5,45, está a 3,037 u).
# A 1ª, nesse momento, está a 3,48 u. Com s = 5,5 ele está a 4,5 u a pé do ponto: fora do alcance
# da tropa, ninguém o bloqueia.

const Fabrica := preload("res://testes/apoio/fabrica.gd")
const Ajuda := preload("res://testes/apoio/ajuda.gd")

var partida: Partida


func before_each() -> void:
	partida = Partida.new(Fabrica.fase_de_teste())


func _inimigo(ficha: FichaUnidade = Fabrica.inimigo(), rota: int = 0) -> Inimigo:
	return partida.criar_inimigo(ficha, rota)


func _ate_a_chamada(chamada: int) -> void:
	Ajuda.rodar(partida, chamada - partida.relogio.passo)


func _arqueiros(quantos: int) -> Array[FichaUnidade]:
	var lista: Array[FichaUnidade] = []
	for _i in quantos:
		lista.append(Fabrica.arqueiro())
	return lista


## A cena dos três inimigos; devolve [tropa, A, B, C].
func _tres_inimigos_e_duas_infantarias() -> Array:
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0)
	var a := _inimigo()
	a.s = 8.0
	var b := _inimigo()
	b.s = 7.5
	var c := _inimigo()
	return [tropa, a, b, c]


func test_o_terceiro_nao_passa_para_no_raio_sai_da_rota_e_bate() -> void:
	var cena := _tres_inimigos_e_duas_infantarias()
	var tropa: Tropa = cena[0]
	var a: Inimigo = cena[1]
	var b: Inimigo = cena[2]
	var c: Inimigo = cena[3]
	var primeira := tropa.unidades[0]
	var segunda := tropa.unidades[1]
	_ate_a_chamada(1)
	assert_eq(a.bloqueador, primeira.id, "dois são bloqueados")
	assert_eq(b.bloqueador, segunda.id, "dois são bloqueados")
	_ate_a_chamada(110)
	assert_eq(c.presa, 0, "ninguém no raio de C na 110")
	assert_false(c.fora_da_rota)
	assert_almost_eq(c.s, 5.5, 0.0001)
	var s_parado := c.s
	_ate_a_chamada(111)
	assert_eq(c.presa, segunda.id, "a mais próxima dele, não a de menor id")
	assert_true(c.fora_da_rota)
	assert_eq(c.bloqueador, 0)
	assert_eq(c.s, s_parado, "não anda na rota no passo em que toma a presa")
	# Ele está a √8,9223 = 2,987 u dela, parada: 40 passos até 1 u (39 × 0,05 = 1,95 não basta),
	# chamadas 111 a 150. B bate na 2ª na 31, 51, 71, 91, 111 e 131 (40 de vida na 149); C, no
	# contato, na 150.
	_ate_a_chamada(149)
	assert_eq(segunda.vida, 40.0)
	assert_gt(Ajuda.ponto_do(partida, c).distance_to(segunda.pos), partida.fase.contato_corpo_a_corpo)
	_ate_a_chamada(150)
	assert_almost_eq(Ajuda.ponto_do(partida, c).distance_to(segunda.pos), partida.fase.contato_corpo_a_corpo, 0.001, "encostou na 150")
	assert_eq(segunda.vida, 30.0, "e bateu")
	assert_eq(c.s, s_parado)
	assert_eq(c.bloqueador, 0)
	assert_eq(primeira.vida, 100.0 - 7 * 10.0, "a 1ª só apanha de A: 22, 42, …, 142")
	assert_eq(partida.vidas, 20)


func test_a_presa_e_a_mais_proxima_e_arqueiros_nao_bloqueiam() -> void:
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0, _arqueiros(3))
	var meio := tropa.unidades[1]
	var inimigo := _inimigo()
	# O arqueiro do meio, em (0,-15), fica a 3 u do inimigo quando ele chega a s = 7 (0,-18),
	# chamada 141; os das pontas estão a √10 nesse momento. Na 140, s = 6,95: a 3,05 u.
	_ate_a_chamada(140)
	assert_eq(inimigo.presa, 0)
	_ate_a_chamada(141)
	assert_eq(inimigo.presa, meio.id, "o mais próximo, não o de menor id")
	assert_almost_eq(inimigo.s, 7.0, 0.0001)
	# Anda 3 − 1 = 2 u até o contato: 40 passos (141 a 180), e bate na 180.
	_ate_a_chamada(179)
	assert_eq(meio.vida, 100.0)
	_ate_a_chamada(180)
	assert_eq(meio.vida, 90.0)
	assert_eq(inimigo.bloqueador, 0, "arqueiro não bloqueia")
	for unidade in tropa.unidades:
		assert_eq(unidade.alvo, 0)
	assert_almost_eq(inimigo.s, 7.0, 0.0001)


## A e B postos à mão em s = 8, (0,-17): cada um bloqueado por uma das duas na chamada 1 (o de
## menor id pela de menor id). As duas andam √4,25 − 1 = 1,0616 u (22 passos) e param a 1 u dele,
## em (±0,2425;-16,0299). C aparece à mão no mesmo ponto antes da chamada 31: ao alcance da tropa,
## mas sem ninguém livre para bloqueá-lo. As duas estão a 1 u dele: empate, a presa é a 1ª, e ele
## já está em contato. Golpes na 1ª: de A na 22, 42, 62, 82; de C na 31, 51, 71. A 1ª bate só em
## A: 22, 42, 62.
func _c_ao_lado_da_primeira() -> Array:
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0)
	var a := _inimigo()
	a.s = 8.0
	var b := _inimigo()
	b.s = 8.0
	_ate_a_chamada(30)
	var c := _inimigo()
	c.s = 8.0
	return [tropa, a, b, c]


func test_a_presa_que_ja_bloqueia_leva_golpes_dos_dois_e_bate_so_no_seu() -> void:
	var cena := _c_ao_lado_da_primeira()
	var tropa: Tropa = cena[0]
	var a: Inimigo = cena[1]
	var c: Inimigo = cena[3]
	var primeira := tropa.unidades[0]
	assert_eq(a.bloqueador, primeira.id)
	assert_eq(primeira.vida, 90.0)
	_ate_a_chamada(31)
	assert_eq(c.presa, primeira.id)
	assert_eq(c.bloqueador, 0)
	assert_eq(primeira.vida, 80.0, "C bate no contato, na 31")
	# Num segundo (32 a 51) ela leva o golpe de A (42) e o de C (51): 20, o dobro do de A sozinho.
	_ate_a_chamada(51)
	assert_eq(primeira.vida, 60.0)
	_ate_a_chamada(62)
	assert_eq(primeira.alvo, a.id)
	assert_eq(a.vida, 70.0, "a 1ª bate só em A")
	assert_eq(c.vida, 100.0)


func test_a_bloqueadora_que_fica_livre_bloqueia_o_excedente_e_ele_esquece_a_presa() -> void:
	var cena := _c_ao_lado_da_primeira()
	var tropa: Tropa = cena[0]
	var b: Inimigo = cena[2]
	var c: Inimigo = cena[3]
	var primeira := tropa.unidades[0]
	var segunda := tropa.unidades[1]
	_ate_a_chamada(34)
	assert_eq(c.presa, primeira.id)
	assert_eq(b.bloqueador, segunda.id)
	# B é zerado à mão e sai na 35; a 2ª fica livre. Na decisão da 36 C (em s = 8, ao alcance pelo
	# s dele) é bloqueado por ela, a única livre, que já está em contato (a 1 u).
	b.vida = 0.0
	_ate_a_chamada(35)
	assert_eq(c.bloqueador, 0)
	_ate_a_chamada(36)
	assert_eq(c.bloqueador, segunda.id)
	assert_eq(segunda.alvo, c.id)
	assert_eq(c.presa, 0, "esqueceu a presa")
	# C bateu na 1ª na 31; o próximo golpe dele, na 51, vai na 2ª (90, do golpe de B na 22). A 1ª
	# fica só com os golpes de A: 22, 42, 62 (e o de C na 31).
	_ate_a_chamada(50)
	assert_eq(segunda.vida, 90.0)
	_ate_a_chamada(51)
	assert_eq(segunda.vida, 80.0)
	_ate_a_chamada(71)
	assert_eq(primeira.vida, 100.0 - 3 * 10.0 - 10.0)


## Tropa de 2 arqueiros em (±0,5;-15). O inimigo entra no raio deles quando
## 0,25 + (10 − s)² ≤ 9, s ≥ 7,042: s = 7,05, chamada 142, ponto (0,-17,95). Empate: a presa é o
## 1º, a 2,992 u; 40 passos até 1 u dele (39 × 0,05 = 1,95 não basta), contato e golpe na 181, e
## a cada 20: o 10º golpe o mata na 361, quando o inimigo está em (0,3329;-15,9859). Na 362 a presa
## é o 2º; o bloco se refaz com um só e o 2º anda de (-0,5;-15) para o lugar novo, (0;-15), em 10
## passos (362 a 371), com o inimigo atrás dele (o inimigo anda primeiro no passo); ele para em
## (0,2120;-15,8272), encostado. A espera do golpe da 361 acaba na 381, e o 10º golpe mata o 2º na
## 561. Sem ninguém no raio, na 562 ele volta de lá até (0,-17,95), a 2,1333 u: 43 passos
## (42 × 0,05 = 2,10 não basta), chega na 604. Daí faltam 17,95 u até o portão: 359 passos, 605 a
## 963. (As posições do 2º trecho foram conferidas com uma conta passo a passo fora do jogo.)
func test_mortas_as_presas_ele_volta_ao_mesmo_s_segue_e_chega_ao_castelo() -> void:
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0, _arqueiros(2))
	var primeiro := tropa.unidades[0]
	var segundo := tropa.unidades[1]
	var inimigo := _inimigo()
	_ate_a_chamada(141)
	assert_eq(inimigo.presa, 0)
	_ate_a_chamada(142)
	assert_eq(inimigo.presa, primeiro.id)
	var s_parado := inimigo.s
	assert_almost_eq(s_parado, 7.05, 0.0001)
	_ate_a_chamada(180)
	assert_eq(primeiro.vida, 100.0)
	_ate_a_chamada(181)
	assert_eq(primeiro.vida, 90.0)
	_ate_a_chamada(360)
	assert_true(tropa.unidades.has(primeiro))
	_ate_a_chamada(361)
	assert_false(tropa.unidades.has(primeiro), "o 1º morre na 361")
	_ate_a_chamada(362)
	assert_eq(inimigo.presa, segundo.id, "no passo seguinte, o outro no raio")
	_ate_a_chamada(380)
	assert_eq(segundo.vida, 100.0)
	_ate_a_chamada(381)
	assert_eq(segundo.vida, 90.0)
	_ate_a_chamada(560)
	assert_true(partida.tropas.em_campo.has(tropa))
	_ate_a_chamada(561)
	assert_false(partida.tropas.em_campo.has(tropa), "o 2º morre na 561 e a tropa sai")
	_ate_a_chamada(562)
	assert_eq(inimigo.presa, 0)
	assert_true(inimigo.fora_da_rota, "voltando")
	_ate_a_chamada(603)
	assert_true(inimigo.fora_da_rota)
	assert_eq(inimigo.s, s_parado)
	_ate_a_chamada(604)
	assert_false(inimigo.fora_da_rota, "chegou ao ponto de onde saiu")
	assert_eq(inimigo.s, s_parado)
	Ajuda.assert_vetor(self, Ajuda.ponto_do(partida, inimigo), Vector2(0, -17.95))
	_ate_a_chamada(605)
	assert_almost_eq(inimigo.s, 7.1, 0.0001, "segue a rota")
	_ate_a_chamada(962)
	assert_eq(partida.vidas, 20)
	_ate_a_chamada(963)
	assert_eq(partida.vidas, 19)


func test_unidade_morta_pela_presa_conta_na_linha_do_inimigo_e_paga_o_retorno() -> void:
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0, _arqueiros(2))
	_inimigo()
	# A mesma cena do teste anterior: o 1º arqueiro morre na 361.
	_ate_a_chamada(361)
	assert_eq(tropa.unidades.size(), 1)
	assert_eq(partida.registro.unidades_perdidas_por_linha, [0, 1, 0] as Array[int])
	assert_eq(partida.registro.unidades_perdidas_por_linha_do_inimigo, [1, 0, 0] as Array[int])
	# 15% de 50 = 7,5, meio para cima: 8.
	assert_eq(partida.registro.comida_por_retorno, 8)
	assert_eq(partida.economia.comida, 1008)


## Tropa no castelo, ponto (-4,5;-2): as unidades ficam em (-4;-2) e (-5;-2). O inimigo vem pela
## rota 1, (−25 + s; 0). A pé, o ponto está a |(-4,5;-2) − (-5;0)| = 2,062 u do fim da rota, mais
## 20 − s: fora do alcance da tropa enquanto s < 19,06. Em linha reta, a unidade de (-5;-2) fica a
## ≤ 3 u dele quando (20 − s)² + 4 ≤ 9, s ≥ 17,764: s = 17,8, chamada 357 (a pé, 4,26 u). Ela está
## a √8,84 = 2,973 u; 40 passos até 1 u (39 × 0,05 = 1,95 não basta): contato na 396.
func test_revide_a_unidade_livre_que_e_presa_bloqueia_no_contato() -> void:
	var tropa := Fabrica.tropa_parada(partida, Fabrica.duas_infantarias(), Posicao.no_castelo(Vector2(-4.5, -2)))
	var presa := tropa.unidades[1]
	assert_eq(presa.pos, Vector2(-5, -2))
	var inimigo := _inimigo(Fabrica.inimigo(), 1)
	_ate_a_chamada(356)
	assert_eq(inimigo.presa, 0)
	_ate_a_chamada(357)
	assert_eq(inimigo.presa, presa.id)
	assert_almost_eq(inimigo.s, 17.8, 0.0001)
	_ate_a_chamada(395)
	assert_eq(inimigo.bloqueador, 0)
	assert_eq(presa.alvo, 0)
	assert_eq(presa.vida, 100.0)
	_ate_a_chamada(396)
	assert_eq(inimigo.bloqueador, presa.id, "no passo do contato ela passa a bloqueá-lo")
	assert_eq(presa.alvo, inimigo.id)
	assert_eq(inimigo.presa, 0)
	assert_eq(presa.vida, 90.0)
	assert_eq(inimigo.vida, 90.0, "e responde no mesmo passo")
	assert_eq(tropa.unidades[0].alvo, 0, "a outra está fora do alcance dele")


func test_unidade_a_3_5_u_ele_segue_sem_parar() -> void:
	# Arqueiros no castelo em (-3,5;-3) e (-4,5;-3); o inimigo passa por x = 0 e fica, no mínimo,
	# a 3,5 u do mais próximo. Chega ao portão na chamada 500 (25 u).
	Fabrica.tropa_parada(partida, _arqueiros(2), Posicao.no_castelo(Vector2(-4, -3)))
	var inimigo := _inimigo()
	for n in range(1, 500):
		_ate_a_chamada(n)
		assert_eq(inimigo.presa, 0, "chamada %d" % n)
		assert_false(inimigo.fora_da_rota)
	_ate_a_chamada(500)
	assert_eq(partida.vidas, 19)


func test_tropa_andando_nao_serve_de_presa() -> void:
	partida.mover_bandeira(Vector2(0, -15))
	partida.comprar_tropa(Fabrica.duas_infantarias())
	var tropa := partida.tropas.em_campo[0]
	var inimigo := _inimigo()
	# A tropa anda do portão até rota 0, s = 10, em 300 passos e cruza o inimigo na chamada 250
	# (s = 12,5): passa a menos de 1 u dele. Quando ela para, ele está em s = 14,95, a mais de 4 u.
	for n in range(1, 300):
		_ate_a_chamada(n)
		assert_eq(inimigo.presa, 0, "chamada %d" % n)
		assert_false(inimigo.fora_da_rota)
	_ate_a_chamada(300)
	assert_true(partida.tropas.esta_no_ponto(tropa))
	_ate_a_chamada(500)
	assert_eq(partida.vidas, 19)


func test_arqueiro_inimigo_segue_a_rota_com_unidade_no_raio() -> void:
	var ficha := Fabrica.inimigo()
	ficha.a_distancia = true
	Fabrica.tropa_parada_na_rota_0(partida, 10.0, _arqueiros(3))
	var inimigo := _inimigo(ficha)
	for n in range(1, 500):
		_ate_a_chamada(n)
		assert_eq(inimigo.presa, 0, "chamada %d" % n)
	_ate_a_chamada(500)
	assert_eq(partida.vidas, 19)


func test_ponto_do_inimigo_fora_da_rota_e_a_posicao_real_e_a_posicao_a_pe_e_a_do_s() -> void:
	var inimigo := _inimigo()
	inimigo.s = 10.0
	inimigo.fora_da_rota = true
	inimigo.pos = Vector2(3, -14)
	Ajuda.assert_vetor(self, partida.mapa.ponto_do(inimigo), Vector2(3, -14))
	var onde := partida.mapa.posicao_do(inimigo)
	assert_eq(onde.rota, 0)
	assert_almost_eq(onde.s, 10.0, 0.0001)
	# Na travessia do castelo (s = 22), a posição a pé é o ponto do caminho, não a posição real.
	inimigo.s = 22.0
	var no_castelo := partida.mapa.posicao_do(inimigo)
	assert_true(no_castelo.esta_no_castelo())
	Ajuda.assert_vetor(self, no_castelo.ponto, Vector2(0, -3))
	Ajuda.assert_vetor(self, partida.mapa.posicao_em(inimigo, partida.mapa.ponto_do(inimigo)).ponto, Vector2(0, -3))


func test_a_torre_mira_o_inimigo_fora_da_rota_na_posicao_real() -> void:
	assert_eq(partida.construir_torre(1), Recusa.NENHUMA)
	# Torre em (10,-10), raio 12. O ponto do caminho dele, (-25,0), está a 36 u; a posição real,
	# (5,-10), a 5 u.
	var inimigo := _inimigo(Fabrica.inimigo(), 1)
	inimigo.fora_da_rota = true
	inimigo.pos = Vector2(5, -10)
	_ate_a_chamada(1)
	assert_eq(partida.torres.no_ponto(1).alvo, inimigo.id)
