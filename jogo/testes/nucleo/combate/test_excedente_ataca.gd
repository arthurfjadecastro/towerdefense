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
# Alcance da tropa até quem está fora do caminho [C, decisão do controlador depois da 1ª entrega
# da N9a]: em linha reta, do ponto de defesa até a posição real dele (`pos`). No caminho, a pé,
# pelo `s`, como sempre.
#
# Cena dos três inimigos seguidos (tropa de 2 infantarias; A, B e C nascem antes das chamadas 1, 21
# e 41, 1 u um atrás do outro). Na 141 A, em s = 7, (0,-18), é bloqueado pela 1ª (empate de
# distância, menor id) e a 2ª ajuda. As duas andam espelhadas em x rumo a (0,-18): t = k − 141
# passos depois, a 1ª está em (0,5 − 0,00822 t; −15 − 0,04932 t).
# - B, em (0; −19 + 0,05 t), fica a 3 u em linha reta das duas quando t = 11 (chamada 152):
#   dx² + dy² = 0,4096² + 2,9075² = 8,621 ≤ 9 (em t = 10, 0,4178² + 3,0068² = 9,215). Ele está em
#   s = 6,55, a 3,45 u a pé do ponto: a decisão de bloqueios não o alcança, e ele toma a presa
#   (empate, a 1ª) e sai do caminho.
# - B anda rumo à 1ª, que anda rumo a A: na decisão da 161 a posição real dele está a 3,005 u do
#   ponto (0,-15); na da 162, a 2,956 u: ao alcance. A 2ª, ajudante, larga A e o bloqueia (troca).
# - C fica a 3 u da 1ª na 162 (t = 21: 0,3274² + 2,9143² = 8,600 ≤ 9; na 161, 9,194), em s = 6,05,
#   e a toma como presa. Com as duas ocupadas bloqueando, ninguém o bloqueia, mesmo quando, a
#   partir da decisão da 182, a posição real dele (encostado na 1ª, a 2,972 u do ponto) fica ao
#   alcance.
# As posições depois da 152 (B e C perseguindo uma unidade que anda) foram conferidas com uma conta
# passo a passo fora do jogo, que reproduz a regra.
# Mudou em 21/12/2026, pedido do John (a tropa atacada defende): quem tem de presa uma unidade da tropa é
# alcançado a até 8 u do ponto (`FichaFase.alcance_da_ajuda`); a cena nova está no teste dos três seguidos.

const Fabrica := preload("res://testes/apoio/fabrica.gd")
const TropaNoPonto := preload("res://testes/apoio/tropa_no_ponto.gd")
const Ajuda := preload("res://testes/apoio/ajuda.gd")

var partida: Partida


func before_each() -> void:
	partida = Partida.new(Fabrica.fase_de_teste())


func _inimigo(ficha: FichaUnidade = Fabrica.inimigo(), rota: int = 0) -> Inimigo:
	return partida.criar_inimigo(ficha, rota)


## Desde a N9b os arqueiros atiram: nas cenas em que eles são só a presa, o inimigo tem vida 1000
## para aguentar as flechas (no máximo 34 de 10 até a tropa morrer) e as contas do teste ficam as
## mesmas. Arqueiros não saem do lugar para atirar.
func _duro(ficha: FichaUnidade = Fabrica.inimigo()) -> FichaUnidade:
	ficha.vida = 1000.0
	return ficha


func _ate_a_chamada(chamada: int) -> void:
	Ajuda.rodar(partida, chamada - partida.relogio.passo)


func _arqueiros(quantos: int) -> Array[FichaUnidade]:
	var lista: Array[FichaUnidade] = []
	for _i in quantos:
		lista.append(Fabrica.arqueiro())
	return lista


## A cena dos três inimigos seguidos; devolve [tropa, A, B, C].
func _tres_inimigos_e_duas_infantarias() -> Array:
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0)
	var a := _inimigo()
	_ate_a_chamada(20)
	var b := _inimigo()
	_ate_a_chamada(40)
	var c := _inimigo()
	return [tropa, a, b, c]


func test_tres_seguidos_o_2o_e_bloqueado_pela_ajudante_e_o_3o_para_e_ataca() -> void:
	var cena := _tres_inimigos_e_duas_infantarias()
	var tropa: Tropa = cena[0]
	var a: Inimigo = cena[1]
	var b: Inimigo = cena[2]
	var c: Inimigo = cena[3]
	var primeira := tropa.unidades[0]
	var segunda := tropa.unidades[1]
	_ate_a_chamada(141)
	assert_eq(a.bloqueador, primeira.id)
	assert_eq(segunda.alvo, a.id, "a 2ª ajuda")
	_ate_a_chamada(151)
	assert_eq(b.presa, 0)
	_ate_a_chamada(152)
	# Mudou em 14/12/2026, pedido do John (#264, combate distribuído): a presa é a unidade com menos
	# inimigos em cima; a 1ª bloqueia A e a 2ª só ajuda: B toma a 2ª (antes, a 1ª, pelo menor id).
	assert_eq(b.presa, segunda.id, "B entra no raio antes do alcance da tropa")
	assert_true(b.fora_da_rota)
	assert_almost_eq(b.s, 6.55, 0.0001)
	# Mudou em 21/12/2026, pedido do John (a tropa atacada defende: quem tem de presa uma unidade dela é
	# alcançado a até 8 u do ponto): antes, B era bloqueado na 162, quando a posição real dele entrava nos 3 u,
	# C tomava a 1ª de presa na 162 e A e C batiam nela na 181. Depois, a ajudante larga A e bloqueia B logo na
	# 153; C toma de presa na 162 a 2ª, que bloqueia B, e bate nela desde a 189 (B, desde a 181). Com as duas
	# ocupadas bloqueando, C continua sem bloqueador.
	_ate_a_chamada(153)
	assert_eq(b.bloqueador, segunda.id, "a ajudante larga A e bloqueia B, que a atacava")
	assert_eq(segunda.alvo, b.id)
	assert_eq(b.presa, 0)
	assert_almost_eq(b.s, 6.55, 0.0001)
	_ate_a_chamada(161)
	assert_eq(c.presa, 0)
	_ate_a_chamada(162)
	assert_eq(c.presa, segunda.id, "C toma a 2ª como presa na 162")
	assert_almost_eq(c.s, 6.05, 0.0001)
	var s_de_c := c.s
	for n in range(163, 200):
		_ate_a_chamada(n)
		assert_eq(c.bloqueador, 0, "com as duas ocupadas, C não é bloqueado (chamada %d)" % n)
		assert_eq(c.presa, segunda.id)
		assert_eq(c.s, s_de_c, "e não anda na rota (chamada %d)" % n)
		if n < 181:
			assert_eq(segunda.vida, 100.0, "chamada %d" % n)
		elif n < 189:
			assert_eq(segunda.vida, 90.0, "B bateu na 181 (chamada %d)" % n)
		else:
			assert_eq(segunda.vida, 80.0, "C bateu na 189 (chamada %d)" % n)
	assert_eq(partida.vidas, 20)


func test_quem_fica_livre_bloqueia_o_excedente_ao_alcance_pela_posicao_real() -> void:
	var cena := _tres_inimigos_e_duas_infantarias()
	var tropa: Tropa = cena[0]
	var a: Inimigo = cena[1]
	var c: Inimigo = cena[3]
	var primeira := tropa.unidades[0]
	var segunda := tropa.unidades[1]
	# A é zerado à mão e sai na 200; a 1ª fica livre. Na decisão da 201 C está em s = 6,05 (a 3,95 u
	# a pé do ponto) mas, encostado na 1ª, a 2,972 u em linha reta: ela o bloqueia.
	# Mudou em 21/12/2026, pedido do John (a tropa atacada defende): C tem de presa a 2ª (antes, a 1ª); a 1ª,
	# livre, o bloqueia na mesma 201, porque ele ataca a tropa dela.
	_ate_a_chamada(199)
	assert_eq(c.presa, segunda.id)
	a.vida = 0.0
	_ate_a_chamada(200)
	assert_eq(c.bloqueador, 0)
	_ate_a_chamada(201)
	assert_eq(c.bloqueador, primeira.id)
	assert_eq(primeira.alvo, c.id)
	assert_eq(c.presa, 0)
	assert_true(c.fora_da_rota, "bloqueado, ele luta onde está")


func test_a_presa_e_a_mais_proxima_e_so_ela_bloqueia_ao_ser_alcancada() -> void:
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
	assert_eq(inimigo.bloqueador, 0, "arqueiro não bloqueia pelo alcance da tropa")
	_ate_a_chamada(180)
	assert_eq(meio.vida, 90.0)
	# Mudou na N17 (#146, opção B): alcançado, o arqueiro do meio vira o bloqueador dele; os outros
	# não.
	assert_eq(inimigo.bloqueador, meio.id, "o arqueiro alcançado o bloqueia")
	assert_eq(meio.alvo, inimigo.id)
	assert_eq(tropa.unidades[0].alvo, 0)
	assert_eq(tropa.unidades[2].alvo, 0)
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
	var inimigo := _inimigo(_duro())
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
	_inimigo(_duro())
	# A mesma cena do teste anterior: o 1º arqueiro morre na 361.
	_ate_a_chamada(361)
	assert_eq(tropa.unidades.size(), 1)
	assert_eq(partida.registro.unidades_perdidas_por_linha, [0, 1, 0] as Array[int])
	assert_eq(partida.registro.unidades_perdidas_por_linha_do_inimigo, [1, 0, 0] as Array[int])
	# 15% de 50 = 7,5, meio para cima: 8.
	assert_eq(partida.registro.comida_por_retorno, 8)
	assert_eq(partida.economia.comida, 1008)


## Revide: só vale para a presa fora do alcance da tropa, e o alcance de quem está fora do caminho
## é o círculo de 3 u em volta do ponto de defesa. Para a presa estar longe dele, duas infantarias
## de velocidade 0 (não voltam ao lugar) são postas à mão em (0;-21) e (0,8;-21), a 6 u do ponto
## (0,-15): a 1ª com vida 100 e a 2ª com 1000. O inimigo, forte (ataque 100, vida 1000), chega a
## 3 u da 1ª em s = 1, (0,-24), chamada 21 (a 2ª está a √9,64 = 3,105 u): presa. Anda 2 u até 1 u
## dela, em (0,-22): 40 passos, contato na 60, a 7 u do ponto (fora do alcance): ela revida e
## passa a bloqueá-lo, e os dois batem; o golpe de 100 a mata na mesma 60. Sem herdeira (ninguém
## ajuda um inimigo fora do alcance), na 61 ele está livre e a regra da presa vale de novo: a 2ª,
## a √1,64 = 1,281 u, vira presa; 6 passos até 1 u (5 × 0,05 = 0,25 não basta), contato e revide
## na 66.
func test_revide_bloqueio_fora_do_caminho_e_a_presa_de_novo_quando_o_bloqueador_morre() -> void:
	# Mudou em 21/12/2026, pedido do John (a tropa atacada defende: quem tem de presa uma unidade dela é
	# alcançado a até 8 u do ponto): para só o revide valer, o ponto de defesa vai para s = 18, (0,-7), a 14 u
	# da unidade (antes s = 10, a 6 u). O resto da cena não muda.
	var parada := Fabrica.infantaria()
	parada.velocidade = 0.0
	var dura := Fabrica.infantaria()
	dura.velocidade = 0.0
	dura.vida = 1000.0
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 18.0, [parada, dura])
	var primeira := tropa.unidades[0]
	var segunda := tropa.unidades[1]
	primeira.pos = Vector2(0, -21)
	segunda.pos = Vector2(0.8, -21)
	var forte := Fabrica.inimigo()
	forte.ataque = 100.0
	forte.vida = 1000.0
	var inimigo := _inimigo(forte)
	_ate_a_chamada(20)
	assert_eq(inimigo.presa, 0)
	_ate_a_chamada(21)
	assert_eq(inimigo.presa, primeira.id)
	assert_almost_eq(inimigo.s, 1.0, 0.0001)
	_ate_a_chamada(59)
	assert_eq(inimigo.bloqueador, 0, "fora do alcance da tropa: ninguém o bloqueia antes do contato")
	assert_eq(primeira.alvo, 0)
	_ate_a_chamada(60)
	assert_false(tropa.unidades.has(primeira), "revidou, bateu e morreu na 60")
	assert_eq(inimigo.vida, 990.0, "ela respondeu no passo do contato")
	assert_eq(inimigo.bloqueador, 0, "sem herdeira")
	Ajuda.assert_vetor(self, Ajuda.ponto_do(partida, inimigo), Vector2(0, -22))
	_ate_a_chamada(61)
	assert_eq(inimigo.presa, segunda.id, "livre de novo, toma a outra como presa")
	assert_true(inimigo.fora_da_rota)
	_ate_a_chamada(65)
	assert_eq(inimigo.bloqueador, 0)
	_ate_a_chamada(66)
	assert_eq(inimigo.bloqueador, segunda.id, "a 2ª revida no contato")
	assert_eq(segunda.alvo, inimigo.id)
	assert_almost_eq(inimigo.s, 1.0, 0.0001, "o s nunca mudou")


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


func test_unidade_de_tropa_andando_nao_serve_de_presa() -> void:
	# Mudou no #157 (tropa em marcha fora do combate, decidido no #156, opção A): antes, desde a N9c,
	# ele tomava a de menor id como presa na 202, com a tropa ainda andando. Inimigo de raio 5. A
	# tropa comprada anda do portão até rota 0, s = 10, (0,-15): depois de m passos as unidades estão
	# em (±0,5; −0,05m), e ele, em (0; −25 + 0,05m); a 5 u ou menos delas de m = 201 a 299. Ela
	# chega na 300, com ele em s = 15, (0,-10), a 5,02 u das unidades: fora do raio dele, que segue
	# para o portão.
	var ficha := Fabrica.inimigo()
	ficha.raio = 5.0
	assert_eq(TropaNoPonto.comprar_e_mandar(partida, Fabrica.duas_infantarias(), Vector2(0, -15)), Recusa.NENHUMA)
	var tropa := partida.tropas.em_campo[0]
	var inimigo := _inimigo(ficha)
	var no_raio := 0
	for n in range(1, 321):
		_ate_a_chamada(n)
		if tropa.unidades[0].pos.distance_to(partida.mapa.ponto_do(inimigo)) <= 5.0:
			no_raio += 1
		assert_eq(inimigo.presa, 0, "chamada %d" % n)
		assert_false(inimigo.fora_da_rota, "chamada %d" % n)
	assert_gt(no_raio, 90, "as unidades andaram pelo raio dele")
	assert_true(partida.tropas.esta_no_ponto(tropa))
	assert_eq(partida.registro.valor_de("atacaram sem bloqueio por onda"), "")


func test_arqueiro_inimigo_nao_toma_presa_nem_sai_do_caminho() -> void:
	# Mudou na N9b: antes ele seguia a rota e chegava ao portão; agora para no caminho para atirar
	# nos arqueiros quando o do meio, em (0,-15), fica a 3 u (o raio dele): na decisão da 141, em
	# s = 7 (a regra dele está em test_arqueiro_inimigo.gd). Morto o do meio, os outros dois se
	# juntam a 3,04 u e ele avança um pouco. A presa e a saída do caminho continuam só do corpo a
	# corpo.
	var ficha := _duro()
	ficha.a_distancia = true
	ficha.velocidade_do_projetil = 20.0
	Fabrica.tropa_parada_na_rota_0(partida, 10.0, _arqueiros(3))
	var inimigo := _inimigo(ficha)
	for n in range(1, 500):
		_ate_a_chamada(n)
		assert_eq(inimigo.presa, 0, "chamada %d" % n)
		assert_false(inimigo.fora_da_rota, "chamada %d" % n)
		if n >= 141 and n <= 300:
			assert_almost_eq(inimigo.s, 7.0, 0.0001, "parou para atirar (chamada %d)" % n)
	assert_lt(inimigo.s, 10.0, "não passou da tropa")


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


func test_a_torre_mira_o_inimigo_fora_da_rota_na_posicao_real() -> void:
	assert_eq(partida.construir_torre(1), Recusa.NENHUMA)
	# Torre em (10,-10), raio 12. O ponto do caminho dele, (-25,0), está a 36 u; a posição real,
	# (5,-10), a 5 u.
	var inimigo := _inimigo(Fabrica.inimigo(), 1)
	inimigo.fora_da_rota = true
	inimigo.pos = Vector2(5, -10)
	_ate_a_chamada(1)
	assert_eq(partida.torres.no_ponto(1).alvo, inimigo.id)


# Corpo a corpo não luta entre rotas (decisão #65: só o corpo a corpo mede a pé) [C, revisão da
# N9a]. Fase própria: a rota 0 da `Fabrica`, de (0,-25) a (0,-5), e uma rota 1 paralela a 2 u, de
# (-2,-25) a (-2;-4,5826) (o fim na borda do círculo de raio 5; 20,4174 u). Entre as duas, a pé,
# só pelo castelo: do fim de uma ao fim da outra são |(0,-5) − (-2;-4,5826)| = 2,0431 u.
# - Presa: além da linha reta até a unidade ≤ raio, a pé do inimigo (pelo s) até o ponto de
#   defesa, menos a linha reta da unidade a esse ponto, ≤ raio.
# - Bloqueio de quem saiu do caminho: além da linha reta do ponto de defesa à posição real ≤ raio,
#   a pé (pelo s) menos o desvio (linha reta da posição real ao ponto do caminho) ≤ raio.

func _fase_de_rotas_vizinhas() -> FichaFase:
	var fase := Fabrica.fase_de_teste()
	fase.rotas = [
		PackedVector2Array([Vector2(0, -25), Vector2(0, -5)]),
		PackedVector2Array([Vector2(-2, -25), Vector2(-2, -sqrt(21.0))]),
	]
	return fase


func test_unidade_da_rota_vizinha_nao_e_presa_e_a_tropa_nao_o_bloqueia() -> void:
	partida = Partida.new(_fase_de_rotas_vizinhas())
	# Tropa de 2 infantarias na rota 1, s = 10, ponto (-2,-15): unidades em (-1,5;-15) e (-2,5;-15).
	# O inimigo da rota 0 passa por x = 0 e fica a 3 u em linha reta da de (-1,5;-15) a partir de
	# s = 7,45 (|y + 15| ≤ 2,598). A pé, de (rota 0, s) até o ponto: (20 − s) + 2,0431 + 10,4174,
	# 25,41 u em s = 7,45 e nunca menos que 12,46 na rota; menos 0,5 (a unidade ao ponto), muito
	# mais que 3: não é presa. Ele segue e chega ao portão na chamada 500 (25 u).
	var tropa := Fabrica.tropa_parada(partida, Fabrica.duas_infantarias(), Posicao.na_rota(1, 10.0))
	Ajuda.assert_vetor(self, tropa.unidades[0].pos, Vector2(-1.5, -15))
	var inimigo := _inimigo()
	for n in range(1, 500):
		_ate_a_chamada(n)
		assert_eq(inimigo.presa, 0, "chamada %d" % n)
		assert_eq(inimigo.bloqueador, 0, "chamada %d" % n)
		assert_false(inimigo.fora_da_rota)
	_ate_a_chamada(500)
	assert_eq(partida.vidas, 19)


func test_a_tropa_da_rota_vizinha_nao_bloqueia_quem_saiu_do_caminho_perto_dela() -> void:
	partida = Partida.new(_fase_de_rotas_vizinhas())
	# Arqueiros na rota 0, s = 10, em (±0,5;-15): o inimigo toma o de (0,5;-15) como presa em s = 7,05
	# (chamada 142; 0,25 + 2,95² ≤ 9) e encosta nele em (0,3329;-15,9859), a √(2,3329² + 0,9859²) =
	# 2,53 u do ponto (-2,-15) da tropa de infantarias da rota 1. Em linha reta está ao alcance; a pé,
	# do s 7,05 até o ponto, são 12,95 + 2,0431 + 10,4174 = 25,41 u, menos o desvio (1,99 u da
	# posição real ao ponto do caminho, (0,-17,95)): mais que 3. Ela não o bloqueia.
	# Mudou na N17 (#146, opção B): no contato, na 181, o arqueiro alcançado passa a bloqueá-lo. Daí
	# ele está bloqueado perto da vizinha, que também não ajuda contra ele (a ajuda mede a pé).
	var arqueiros := Fabrica.tropa_parada_na_rota_0(partida, 10.0, _arqueiros(2))
	var vizinha := Fabrica.tropa_parada(partida, Fabrica.duas_infantarias(), Posicao.na_rota(1, 10.0))
	var inimigo := _inimigo()
	_ate_a_chamada(142)
	assert_ne(inimigo.presa, 0)
	for n in range(143, 400):
		_ate_a_chamada(n)
		assert_eq(inimigo.bloqueador, 0 if n < 181 else arqueiros.unidades[0].id, "chamada %d" % n)
		for unidade in vizinha.unidades:
			assert_eq(unidade.alvo, 0, "chamada %d" % n)
	assert_lt(Ajuda.ponto_do(partida, inimigo).distance_to(Vector2(-2, -15)), 3.0, "em linha reta, perto da vizinha")


## A ajuda a quem está bloqueado fora do caminho também mede a pé (decisão #65) [pendência da
## revisão da N9a]. Uma infantaria só na rota 0, s = 10, em (0,-15), bloqueia à mão um inimigo da
## rota 0 que saiu do caminho em s = 10 e está em (-1;-15,5). A tropa de 2 infantarias livres da
## rota 1, ponto (-2,-15), o vê a √(1 + 0,25) = 1,118 u em linha reta, dentro do raio 3; a pé, do
## ponto dela ao s dele são (20,4174 − 10) + 2,0431 + (20 − 10) = 22,46 u, menos o desvio (1,118 u
## da posição real ao ponto do caminho, (0,-15)): 21,34, mais que 3. Ela não ajuda.
func test_a_tropa_da_rota_vizinha_nao_ajuda_contra_quem_esta_bloqueado_fora_do_caminho_perto_dela() -> void:
	partida = Partida.new(_fase_de_rotas_vizinhas())
	var sozinha := Fabrica.tropa_parada_na_rota_0(partida, 10.0, [Fabrica.infantaria()])
	var bloqueadora := sozinha.unidades[0]
	var vizinha := Fabrica.tropa_parada(partida, Fabrica.duas_infantarias(), Posicao.na_rota(1, 10.0))
	var inimigo := _inimigo()
	inimigo.s = 10.0
	inimigo.fora_da_rota = true
	inimigo.pos = Vector2(-1, -15.5)
	inimigo.bloqueador = bloqueadora.id
	bloqueadora.alvo = inimigo.id
	for n in range(1, 21):
		_ate_a_chamada(n)
		assert_eq(inimigo.bloqueador, bloqueadora.id, "chamada %d" % n)
		for unidade in vizinha.unidades:
			assert_eq(unidade.alvo, 0, "chamada %d" % n)


func test_no_castelo_o_caminho_a_pe_cabe_e_ele_toma_a_presa() -> void:
	partida = Partida.new(_fase_de_rotas_vizinhas())
	# Tropa de 2 infantarias no castelo, ponto (-2,5;-2): unidades em (-2;-2) e (-3;-2). O inimigo da
	# rota 0 entra no círculo em s = 20 e cruza por (0; −25 + s). Fica a 3 u em linha reta da de
	# (-2;-2) em s = 20,8, (0;-4,2), chamada 417 (√(4 + 4,84) = 2,973; em s = 20,75, 3,010). No
	# castelo a pé é linha reta: do ponto (0;-4,2) ao ponto de defesa, √(6,25 + 4,84) = 3,330, menos
	# 0,5 (a unidade ao ponto) = 2,830 ≤ 3: é presa. (Ao alcance da tropa ele só chegaria em
	# s = 21,35, 3 u em linha reta do ponto de defesa.)
	var tropa := Fabrica.tropa_parada(partida, Fabrica.duas_infantarias(), Posicao.no_castelo(Vector2(-2.5, -2)))
	Ajuda.assert_vetor(self, tropa.unidades[0].pos, Vector2(-2, -2))
	var inimigo := _inimigo()
	_ate_a_chamada(416)
	assert_eq(inimigo.presa, 0)
	_ate_a_chamada(417)
	assert_eq(inimigo.presa, tropa.unidades[0].id)
	assert_almost_eq(inimigo.s, 20.8, 0.0001)


func test_dois_encostam_na_mesma_presa_livre_revida_contra_o_mais_avancado() -> void:
	# Mudou em 21/12/2026, pedido do John (a tropa atacada defende: quem tem de presa uma unidade dela é
	# alcançado a até 8 u do ponto): para só o revide valer, o ponto de defesa vai para s = 18, (0,-7), a 14 u
	# da unidade (antes s = 10, a 6 u). O resto da cena não muda.
	# Uma infantaria de velocidade 0 posta à mão em (0,-21), a 6 u do ponto de defesa (0,-15): fora
	# do alcance da tropa, só o revide a faz bloquear. Dois inimigos já fora do caminho, à mão: o 1º
	# (id menor) em s = 2, em (-2,-21); o 2º em s = 3, em (2,-21), mais avançado (menos caminho até
	# o portão). Os dois a 2 u dela: presa possível (a pé até o ponto, 8 e 7, menos 6 da unidade ao
	# ponto: 2 e 1). Cada um anda 1 u até o contato, 20 passos: encostam os dois na chamada 20. O
	# revide é contra o mais avançado (regra do #105), não o de menor id.
	var parada := Fabrica.infantaria()
	parada.velocidade = 0.0
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 18.0, [parada])
	var unidade := tropa.unidades[0]
	unidade.pos = Vector2(0, -21)
	var atras := _inimigo()
	atras.s = 2.0
	atras.fora_da_rota = true
	atras.pos = Vector2(-2, -21)
	var na_frente := _inimigo()
	na_frente.s = 3.0
	na_frente.fora_da_rota = true
	na_frente.pos = Vector2(2, -21)
	_ate_a_chamada(19)
	assert_eq(atras.presa, unidade.id)
	assert_eq(na_frente.presa, unidade.id)
	assert_eq(unidade.alvo, 0)
	_ate_a_chamada(20)
	assert_eq(na_frente.bloqueador, unidade.id, "o mais avançado é bloqueado")
	assert_eq(unidade.alvo, na_frente.id)
	assert_eq(atras.bloqueador, 0, "o outro continua livre, com a presa")
	assert_eq(atras.presa, unidade.id)


## O desempate do revide: com a mesma falta até o portão, o de menor id. A cena do teste anterior,
## com os dois em s = 3: os dois a 2 u da unidade, encostam juntos na chamada 20.
func test_dois_encostam_com_a_mesma_falta_revida_contra_o_de_menor_id() -> void:
	# Mudou em 21/12/2026, pedido do John (a tropa atacada defende: quem tem de presa uma unidade dela é
	# alcançado a até 8 u do ponto): para só o revide valer, o ponto de defesa vai para s = 18, (0,-7), a 14 u
	# da unidade (antes s = 10, a 6 u). O resto da cena não muda.
	var parada := Fabrica.infantaria()
	parada.velocidade = 0.0
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 18.0, [parada])
	var unidade := tropa.unidades[0]
	unidade.pos = Vector2(0, -21)
	var primeiro := _inimigo()
	primeiro.s = 3.0
	primeiro.fora_da_rota = true
	primeiro.pos = Vector2(-2, -21)
	var segundo := _inimigo()
	segundo.s = 3.0
	segundo.fora_da_rota = true
	segundo.pos = Vector2(2, -21)
	_ate_a_chamada(19)
	assert_eq(unidade.alvo, 0)
	_ate_a_chamada(20)
	assert_eq(primeiro.bloqueador, unidade.id, "mesma falta: o de menor id")
	assert_eq(unidade.alvo, primeiro.id)
	assert_eq(segundo.bloqueador, 0)
	assert_eq(segundo.presa, unidade.id)


## Não chega ao portão por fora: um arqueiro (não bloqueia) sozinho numa tropa no castelo, em
## (0,1), atrás do portão. O inimigo da rota 0 cruza o círculo por (0; −25 + s) e fica a 3 u dele
## em s = 23, (0,-2), chamada 461 (no castelo a pé é linha reta: 3 − 0 ≤ 3, presa possível). Anda
## 2 u até 1 u dele: para em (0,0), em cima do portão, na chamada 500, com s = 23 (faltam 2 u). A
## vida só é tirada pelo s: ele bate no arqueiro na 500, 520, …, e o 10º golpe o mata na 680. Na
## 681, sem presa, volta 2 u até (0,-2): chega na 720 (40 passos). Daí anda os 2 u que faltam e
## chega ao portão na 760.
func test_encostado_em_cima_do_portao_nao_tira_vida_antes_de_voltar_ao_caminho() -> void:
	var tropa := Fabrica.tropa_parada(partida, Fabrica.lista([Fabrica.arqueiro()]), Posicao.no_castelo(Vector2(0, 1)))
	var arqueiro := tropa.unidades[0]
	var inimigo := _inimigo(_duro())
	_ate_a_chamada(460)
	assert_eq(inimigo.presa, 0)
	_ate_a_chamada(461)
	assert_eq(inimigo.presa, arqueiro.id)
	_ate_a_chamada(500)
	Ajuda.assert_vetor(self, Ajuda.ponto_do(partida, inimigo), partida.mapa.portao)
	assert_eq(arqueiro.vida, 90.0)
	for n in range(501, 720):
		_ate_a_chamada(n)
		assert_eq(partida.vidas, 20, "chamada %d" % n)
		assert_true(inimigo.fora_da_rota, "chamada %d" % n)
	assert_false(partida.tropas.em_campo.has(tropa), "o arqueiro morreu na 680")
	_ate_a_chamada(720)
	assert_false(inimigo.fora_da_rota, "de volta ao caminho na 720")
	assert_almost_eq(inimigo.s, 23.0, 0.0001)
	_ate_a_chamada(759)
	assert_eq(partida.vidas, 20)
	_ate_a_chamada(760)
	assert_eq(partida.vidas, 19)
