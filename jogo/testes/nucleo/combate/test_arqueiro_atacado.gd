extends GutTest
# O arqueiro atacado segura e continua atirando (GDD §5.6: "só bloqueia se for alcançado, mantendo
# ataque e intervalo"; §11.4). O inimigo corpo a corpo que toma um arqueiro como presa (decisão
# #64, N9a) e encosta nele passa a ser o alvo dele: o arqueiro atira nesse inimigo em vez de
# escolher o mais avançado, sem sair do lugar, com o mesmo ataque e o mesmo intervalo. Com vários
# encostados, o de menor id [C]. Ele não vira bloqueador: o inimigo continua livre e pode ser
# bloqueado por uma unidade corpo a corpo que fique livre; aí o arqueiro volta ao mais avançado.
#
# Contas usadas abaixo. Rota 0 reta de (0,-25) a (0,-5). Arqueiro da `Fabrica` com raio 7: ataque
# 10, intervalo 1 s (20 passos), flecha de 1 u por passo. Inimigo de teste: raio 3, contato 1 u,
# ataque 10, intervalo 20 passos; nas cenas abaixo, vida 1000 (aguenta as flechas). Tropa de 2
# arqueiros em rota 0, s = 10: ponto (0,-15), arqueiros em (0,5;-15) (o 1º) e (-0,5;-15).
#
# Cena do inimigo que chega (a de test_excedente_ataca.gd): A nasce em s = 0 antes da chamada 1;
# na 142, em s = 7,05, (0,-17,95), toma o 1º como presa (empate de distância, menor id), anda até
# 1 u dele e encosta na 181, em (0,3329;-15,9859), onde bate pela primeira vez. A mira é decidida
# no começo do passo: o arqueiro o vê encostado a partir da decisão da 182. Flecha de arqueiro
# encostado (a 1 u) chega na mesma chamada em que sai (a flecha lançada na chamada T já anda na T,
# como a da torre). B, parado em s = 15, (0,-10), a 5 u do ponto (no raio 7) e a 5,02 u dos
# arqueiros (fora do raio 3 dele), é o mais avançado (falta 10): as flechas a ele, a 5,0249 u,
# chegam 5 chamadas depois de sair.

const Fabrica := preload("res://testes/apoio/fabrica.gd")
const Ajuda := preload("res://testes/apoio/ajuda.gd")

var partida: Partida


func before_each() -> void:
	partida = Partida.new(Fabrica.fase_de_teste())


func _arqueiro() -> FichaUnidade:
	var ficha := Fabrica.arqueiro()
	ficha.raio = 7.0
	return ficha


func _dois_arqueiros() -> Tropa:
	return Fabrica.tropa_parada_na_rota_0(partida, 10.0, [_arqueiro(), _arqueiro()])


func _duro(velocidade: float = 1.0) -> FichaUnidade:
	var ficha := Fabrica.inimigo(velocidade)
	ficha.vida = 1000.0
	return ficha


## Parado na rota 0, em `s`, com vida 1000.
func _parado(s: float) -> Inimigo:
	var inimigo := partida.criar_inimigo(_duro(0.0), 0)
	inimigo.s = s
	return inimigo


func _ate_a_chamada(chamada: int) -> void:
	Ajuda.rodar(partida, chamada - partida.relogio.passo)


## Roda até a chamada `ultima` e devolve, na ordem dos ids, a chamada e o alvo de cada flecha que
## ficou em voo ao fim de uma chamada. A flecha do arqueiro encostado chega na chamada em que sai e
## não aparece aqui: ela é vista pela vida do alvo.
func _lancamentos_ate(ultima: int) -> Array:
	var vistos: Dictionary = {}
	var lancamentos: Array = []
	while partida.relogio.passo < ultima:
		partida.avancar_passo()
		for projetil in partida.projeteis.em_voo:
			if not vistos.has(projetil.id):
				vistos[projetil.id] = true
				lancamentos.append([partida.relogio.passo, projetil.alvo])
	return lancamentos


func test_o_arqueiro_alcancado_atira_em_quem_encostou_e_o_outro_no_mais_avancado() -> void:
	# Os dois atiram em B nas chamadas 1, 21, …, 181 (na decisão da 181, A ainda não encostou). Na
	# 201 o 1º atira em A, encostado (a flecha chega na mesma chamada: A perde 10), e o 2º em B.
	var tropa := _dois_arqueiros()
	var a := partida.criar_inimigo(_duro(), 0)
	var b := _parado(15.0)
	var esperado: Array = []
	for chamada in range(1, 182, 20):
		esperado.append([chamada, b.id])
		esperado.append([chamada, b.id])
	esperado.append([201, b.id])
	assert_eq(_lancamentos_ate(200), esperado.slice(0, 20))
	assert_eq(a.presa, tropa.unidades[0].id)
	assert_eq(a.vida, 1000.0, "antes do contato ninguém atira em A")
	assert_eq(tropa.unidades[0].vida, 90.0, "A bateu no 1º na 181")
	assert_eq(_lancamentos_ate(201), esperado.slice(20))
	assert_eq(a.vida, 990.0, "o 1º atirou em A na 201")
	assert_eq(a.bloqueador, 0, "o arqueiro não vira bloqueador")
	for unidade in tropa.unidades:
		assert_eq(unidade.alvo, 0)


func test_os_arqueiros_atacados_nao_saem_do_lugar() -> void:
	var tropa := _dois_arqueiros()
	partida.criar_inimigo(_duro(), 0)
	_parado(15.0)
	for n in range(1, 341):
		_ate_a_chamada(n)
		Ajuda.assert_vetor(self, tropa.unidades[0].pos, Vector2(0.5, -15))
		Ajuda.assert_vetor(self, tropa.unidades[1].pos, Vector2(-0.5, -15))


func test_morto_o_arqueiro_ele_passa_ao_outro_que_atira_nele_e_mortos_os_dois_volta_a_rota() -> void:
	# A bate no 1º na 181, 201, …: o 10º golpe o mata na 361. O 1º atira em A, encostado, na 201,
	# 221, …, 361 (9 flechas, que chegam na hora): A fica com 910. O 2º atira em B até a 361
	# (2 × 10 flechas até a 181 e mais 9 do 2º: B fica com 710 depois da chegada da flecha da 361,
	# na 366). Na 362 A toma o 2º como presa; o bloco se refaz com um só e o 2º anda para (0,-15)
	# até a 371, com A atrás dele, encostado. Na 381 o 2º atira em A, encostado, e não em B. O 10º
	# golpe de A no 2º, na 561, o mata; na 604 A volta ao ponto de onde saiu, em s = 7,05 (contas em
	# test_excedente_ataca.gd).
	var tropa := _dois_arqueiros()
	var primeiro := tropa.unidades[0]
	var segundo := tropa.unidades[1]
	var a := partida.criar_inimigo(_duro(), 0)
	var b := _parado(15.0)
	_ate_a_chamada(361)
	assert_false(tropa.unidades.has(primeiro), "o 1º morre na 361")
	assert_eq(a.vida, 910.0)
	_ate_a_chamada(362)
	assert_eq(a.presa, segundo.id)
	_ate_a_chamada(380)
	assert_eq(b.vida, 710.0)
	assert_eq(a.vida, 910.0)
	assert_eq(_lancamentos_ate(381), [], "a flecha da 381 vai em A e chega na hora")
	assert_eq(a.vida, 900.0, "o 2º atira em A, encostado, e não em B")
	assert_eq(b.vida, 710.0)
	_ate_a_chamada(561)
	assert_false(partida.tropas.em_campo.has(tropa), "o 2º morre na 561")
	_ate_a_chamada(603)
	assert_true(a.fora_da_rota)
	_ate_a_chamada(604)
	assert_false(a.fora_da_rota, "de volta ao ponto de onde saiu")
	assert_almost_eq(a.s, 7.05, 0.0001)
	_ate_a_chamada(605)
	assert_almost_eq(a.s, 7.1, 0.0001, "segue a rota")


func test_dois_batem_no_mesmo_arqueiro_e_ele_atira_no_de_menor_id() -> void:
	# C1 (id menor) e C2 já fora do caminho, postos à mão encostados no 1º arqueiro, (0,5;-15): C1
	# em (0,5;-16), com s = 9, e C2 em (1,5;-15), com s = 10, mais avançado. Os dois o tomam como
	# presa na chamada 1 (o 2º arqueiro está mais longe dos dois) e batem nele na hora: 80. O 1º
	# atira em C1 (menor id, mesmo sendo o menos avançado), a 1 u: a flecha chega na hora. O 2º atira
	# em B, o mais avançado ao alcance. Na 21, de novo.
	var tropa := _dois_arqueiros()
	var primeiro := tropa.unidades[0]
	var c1 := partida.criar_inimigo(_duro(), 0)
	c1.s = 9.0
	c1.fora_da_rota = true
	c1.pos = Vector2(0.5, -16)
	var c2 := partida.criar_inimigo(_duro(), 0)
	c2.s = 10.0
	c2.fora_da_rota = true
	c2.pos = Vector2(1.5, -15)
	var b := _parado(15.0)
	assert_eq(_lancamentos_ate(1), [[1, b.id]])
	assert_eq(c1.presa, primeiro.id)
	assert_eq(c2.presa, primeiro.id)
	assert_eq(primeiro.vida, 80.0, "os dois batem nele")
	assert_eq(c1.vida, 990.0, "ele atira no de menor id")
	assert_eq(c2.vida, 1000.0)
	_ate_a_chamada(20)
	assert_eq(c1.vida, 990.0)
	_ate_a_chamada(21)
	assert_eq(primeiro.vida, 60.0)
	assert_eq(c1.vida, 980.0)
	assert_eq(c2.vida, 1000.0)


func test_a_infantaria_que_fica_livre_bloqueia_o_inimigo_encostado_e_o_arqueiro_volta_ao_mais_avancado() -> void:
	# Tropa de 1 infantaria e 1 arqueiro em s = 10: a infantaria em (0,5;-15), o arqueiro em
	# (-0,5;-15). X, parado em s = 11, (0,-14), com ataque 1 (a infantaria aguenta), é bloqueado
	# pela infantaria na chamada 1; ela encosta nele em (0,447;-14,894). A, quando chega a s = 7 (141), não tem quem o bloqueie (a
	# infantaria está ocupada) e, na 142, em (0,-17,95), toma o arqueiro como presa (a 2,992 u; a
	# infantaria está a 3,09). Ele encosta no arqueiro na 181, em (-0,333;-15,986). O arqueiro atira
	# em B na 1, 21, …, 181 e em A, encostado, na 201. X é zerado à mão e sai na 211; na 212 a
	# infantaria, livre, bloqueia A (pela posição real, a 1,04 u do ponto; a pé, 2,95 − 1,99 de
	# desvio). A esquece a presa e, na 221, o arqueiro volta a atirar em B.
	var mista := Fabrica.lista([Fabrica.infantaria(), _arqueiro()])
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0, mista)
	var infantaria := tropa.unidades[0]
	var arqueiro := tropa.unidades[1]
	var a := partida.criar_inimigo(_duro(), 0)
	var x := _parado(11.0)
	x.ficha.ataque = 1.0
	var b := _parado(15.0)
	var esperado: Array = []
	for chamada in range(1, 182, 20):
		esperado.append([chamada, b.id])
	assert_eq(_lancamentos_ate(200), esperado)
	assert_eq(x.bloqueador, infantaria.id)
	assert_eq(a.presa, arqueiro.id)
	assert_eq(a.vida, 1000.0)
	_ate_a_chamada(201)
	assert_eq(a.vida, 990.0, "encostado, A é o alvo do arqueiro")
	_ate_a_chamada(210)
	x.vida = 0.0
	_ate_a_chamada(211)
	assert_false(partida.inimigos.has(x))
	assert_eq(a.bloqueador, 0)
	_ate_a_chamada(212)
	assert_eq(a.bloqueador, infantaria.id, "a infantaria livre bloqueia A")
	assert_eq(a.presa, 0)
	assert_eq(_lancamentos_ate(221), [[221, b.id]], "o arqueiro volta ao mais avançado")
	assert_eq(a.vida, 990.0)


func test_a_tropa_de_arqueiros_mandada_embora_deixa_de_ser_presa_e_ele_volta_a_rota() -> void:
	# A toma o 1º como presa na 142 e anda 0,05 por chamada até ele. Depois da 149 (8 passos, a 0,4 u
	# do ponto do caminho), a tropa é mandada para o castelo. Mudou na N9c o motivo, não os números:
	# antes, tropa andando não era presa; agora A, que tinha presa nela, entra em `recuando_de` e a
	# ignora até ela chegar (#129). Na 150 ele fica sem presa e volta: 0,4 u, 8 passos (150 a 157).
	var tropa := _dois_arqueiros()
	var a := partida.criar_inimigo(_duro(), 0)
	_ate_a_chamada(142)
	assert_eq(a.presa, tropa.unidades[0].id)
	_ate_a_chamada(149)
	assert_eq(partida.mover_tropa(tropa.id, Vector2(0, -2)), Recusa.NENHUMA)
	_ate_a_chamada(150)
	assert_eq(a.presa, 0, "desiste")
	_ate_a_chamada(156)
	assert_true(a.fora_da_rota)
	_ate_a_chamada(157)
	assert_false(a.fora_da_rota, "de volta ao caminho")
	assert_almost_eq(a.s, 7.05, 0.0001)
	_ate_a_chamada(158)
	assert_almost_eq(a.s, 7.1, 0.0001)


func test_a_flecha_do_outro_arqueiro_acerta_o_inimigo_fora_da_rota_na_posicao_real() -> void:
	# Sem B, os dois arqueiros atiram em A desde que ele entra no raio 7 (s = 3, chamada 61): 7
	# disparos até a 181, 14 flechas, todas chegadas até a 182: 860. Na 201 o 1º atira nele
	# encostado (chega na hora) e o 2º, que não é presa, também, por ser o mais avançado: do
	# (-0,5;-15) até a posição real, (0,333;-15,986), são 1,29 u, e a flecha chega na 202. (Até o
	# ponto do caminho, (0,-17,95), seriam 2,99 u: chegaria na 203.)
	_dois_arqueiros()
	var a := partida.criar_inimigo(_duro(), 0)
	_ate_a_chamada(200)
	assert_eq(a.vida, 860.0)
	_ate_a_chamada(201)
	assert_eq(a.vida, 850.0)
	_ate_a_chamada(202)
	assert_eq(a.vida, 840.0, "a do 2º chega na 202, na posição real")


func test_a_flecha_da_torre_acerta_o_inimigo_fora_da_rota_na_posicao_real() -> void:
	# Torre no ponto 1, (10,-10), raio 12. No caminho, A para em s = 7,05, (0,-17,95), a 12,78 u
	# dela: fora do raio. Encostado no 1º arqueiro, em (0,333;-15,986), está a 11,37 u: dentro.
	assert_eq(partida.construir_torre(1), Recusa.NENHUMA)
	_dois_arqueiros()
	var a := partida.criar_inimigo(_duro(), 0)
	_ate_a_chamada(300)
	assert_true(a.fora_da_rota)
	assert_gt(partida.mapa.ponto_no_caminho(0, a.s).distance_to(Vector2(10, -10)), 12.0)
	assert_eq(partida.torres.no_ponto(1).alvo, a.id)
	assert_gt(partida.registro.dano_por_fonte[Fonte.Tipo.TORRE], 0.0, "as flechas da torre chegam nele")
