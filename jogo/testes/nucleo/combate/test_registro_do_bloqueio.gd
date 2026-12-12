extends GutTest
# Registro do bloqueio (GDD §11.3, hipótese H-05). Com a decisão #64 o excedente não passa mais
# andando por quem está no raio dele; o registro conta, na onda do inimigo, quantos atacaram sem
# estar bloqueados (uma vez por inimigo, quando ele toma a primeira presa) e quantas vezes um
# inimigo passou por uma tropa sem ser bloqueado por ela (uma vez por par, quando ele sai do
# alcance dela pelo lado do castelo).
#
# Contas usadas abaixo: rota 0 reta de (0,-25) a (0,-5); 0,05 u por passo; raio 3. O inimigo nasce
# em s = 0 antes da chamada 1 e a decisão da chamada k o vê em s = 0,05 × (k − 1). Uma tropa
# parada em rota 0, s = p, alcança (a pé) quem está de s = p − 3 a s = p + 3.

const Fabrica := preload("res://testes/apoio/fabrica.gd")
const TropaNoPonto := preload("res://testes/apoio/tropa_no_ponto.gd")
const Ajuda := preload("res://testes/apoio/ajuda.gd")

const ATACARAM := "atacaram sem bloqueio por onda"
const PASSARAM := "passaram sem bloqueio por onda"

var partida: Partida


func before_each() -> void:
	# Mudou em 12/12/2026, pedido do John (#264; decisão #232): numa rota estreita as vagas de um ponto ficam
	# em fila, na rota. Estas cenas põem tropas "na vaga do lado", fora do caminho de quem passa: a rota de
	# teste passa a ter largura para três vagas lado a lado. Antes 2 u, depois 20 u.
	var fase := Fabrica.fase_de_teste()
	fase.largura_da_rota = 20.0
	partida = Partida.new(fase)


func _ate_a_chamada(chamada: int) -> void:
	Ajuda.rodar(partida, chamada - partida.relogio.passo)


func _arqueiros(quantos: int) -> Array[FichaUnidade]:
	var lista: Array[FichaUnidade] = []
	for _i in quantos:
		lista.append(Fabrica.arqueiro())
	return lista


## Desde a N9b os arqueiros atiram em quem passa a até 3 u do ponto de defesa: nas cenas em que
## eles só olham o inimigo passar, ele tem vida 1000 para aguentar as flechas.
func _duro() -> FichaUnidade:
	var ficha := Fabrica.inimigo()
	ficha.vida = 1000.0
	return ficha


## Tropa de arqueiros (não bloqueiam) em rota 0, s = `s`, posta na vaga do lado: as unidades ficam
## em x = 5 e x = 6, a 5 u ou mais de quem passa por x = 0, fora do raio de qualquer inimigo.
func _arqueiros_de_lado(s: float) -> Tropa:
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, s, _arqueiros(2))
	tropa.vaga = 1
	partida.tropas.colocar_no_lugar(tropa)
	return tropa


func test_o_excedente_conta_uma_vez_na_onda_dele_quando_toma_a_presa() -> void:
	# A, em s = 8, (0,-17), e B, em s = 7,5, postos à mão: na chamada 1 cada um fica com uma das duas
	# infantarias; a 2ª para encostada em B, em (-0,1961;-16,5194), na 31. C, da onda 2, nasce em
	# s = 0 e chega a 3 u em linha reta dela em s = 5,5, (0,-19,5), chamada 111
	# (0,0385 + (y + 16,5194)² ≤ 9 pede y ≥ −19,513). Presa possível: a pé até o ponto, 4,5 u, menos
	# 1,532 da unidade ao ponto, 2,968 ≤ 3.
	Fabrica.tropa_parada_na_rota_0(partida, 10.0)
	var a := partida.criar_inimigo(Fabrica.inimigo(), 0, 1)
	a.s = 8.0
	var b := partida.criar_inimigo(Fabrica.inimigo(), 0, 1)
	b.s = 7.5
	var c := partida.criar_inimigo(Fabrica.inimigo(), 0, 2)
	_ate_a_chamada(110)
	assert_eq(c.presa, 0)
	assert_eq(partida.registro.valor_de(ATACARAM), "")
	_ate_a_chamada(111)
	assert_ne(c.presa, 0)
	assert_eq(partida.registro.valor_de(ATACARAM), "0, 0, 1")
	_ate_a_chamada(160)
	assert_eq(partida.registro.valor_de(ATACARAM), "0, 0, 1")
	assert_eq(partida.registro.valor_de(PASSARAM), "", "ninguém passa enquanto as unidades vivem")


func test_trocar_de_presa_nao_conta_de_novo_e_tropa_eliminada_nao_conta_passagem() -> void:
	# A cena dos dois arqueiros de test_excedente_ataca.gd: presa no 1º na chamada 142, no 2º na
	# 362; os dois morrem e a tropa sai na 561; ele volta à rota na 604 e chega ao portão na 963.
	# Ele esteve ao alcance da tropa (s = 7,05, a 2,95 u a pé do ponto), mas ela saiu de campo
	# antes de ele sair do alcance.
	Fabrica.tropa_parada_na_rota_0(partida, 10.0, _arqueiros(2))
	partida.criar_inimigo(_duro(), 0, 1)
	_ate_a_chamada(142)
	assert_eq(partida.registro.valor_de(ATACARAM), "0, 1")
	_ate_a_chamada(362)
	assert_eq(partida.registro.valor_de(ATACARAM), "0, 1", "a 2ª presa não conta")
	_ate_a_chamada(962)
	assert_eq(partida.registro.valor_de(ATACARAM), "0, 1")
	assert_eq(partida.registro.valor_de(PASSARAM), "")


func test_bloqueado_desde_o_comeco_nao_conta_em_nenhum() -> void:
	Fabrica.tropa_parada_na_rota_0(partida, 10.0)
	var inimigo := partida.criar_inimigo(Fabrica.inimigo(), 0, 1)
	# Bloqueado na 141 e morto pelas duas (bloqueadora e ajudante) antes da 400.
	_ate_a_chamada(400)
	assert_false(partida.inimigos.has(inimigo))
	assert_eq(partida.registro.valor_de(ATACARAM), "")
	assert_eq(partida.registro.valor_de(PASSARAM), "")


func test_passou_por_uma_tropa_conta_no_passo_em_que_sai_do_alcance() -> void:
	# Arqueiros de lado em s = 10: o alcance vai de s = 7 a s = 13. A chamada 261 o vê em s = 13,
	# ainda no alcance; a 262, em s = 13,05: saiu pelo lado do castelo.
	_arqueiros_de_lado(10.0)
	var inimigo := partida.criar_inimigo(_duro(), 0, 1)
	_ate_a_chamada(261)
	assert_eq(inimigo.presa, 0, "ninguém no raio dele")
	assert_eq(partida.registro.valor_de(PASSARAM), "")
	_ate_a_chamada(262)
	assert_eq(partida.registro.valor_de(PASSARAM), "0, 1")
	_ate_a_chamada(499)
	assert_eq(partida.registro.valor_de(PASSARAM), "0, 1", "uma vez só")
	assert_eq(partida.registro.valor_de(ATACARAM), "")


func test_passou_por_duas_tropas_conta_duas_vezes() -> void:
	# Alcances de s = 7 a 13 e de s = 13 a 19: sai do primeiro na 262 (s = 13,05) e do segundo na
	# 382 (s = 19,05).
	_arqueiros_de_lado(10.0)
	_arqueiros_de_lado(16.0)
	partida.criar_inimigo(_duro(), 0, 1)
	_ate_a_chamada(262)
	assert_eq(partida.registro.valor_de(PASSARAM), "0, 1")
	_ate_a_chamada(381)
	assert_eq(partida.registro.valor_de(PASSARAM), "0, 1")
	_ate_a_chamada(382)
	assert_eq(partida.registro.valor_de(PASSARAM), "0, 2")
	_ate_a_chamada(499)
	assert_eq(partida.registro.valor_de(PASSARAM), "0, 2")


func test_bloqueado_pela_tropa_que_mata_o_bloqueador_e_segue_nao_conta() -> void:
	# Infantaria e arqueiro na vaga do lado, em s = 10: a infantaria, em (6,-15), bloqueia o
	# inimigo forte (ataque 100) na 141, em s = 7, anda até ele e morre no primeiro golpe. Ele
	# segue, longe do arqueiro (x ≥ 5), e sai do alcance da tropa sem contar: foi bloqueado por ela.
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0, [Fabrica.infantaria(), Fabrica.arqueiro()])
	tropa.vaga = 1
	partida.tropas.colocar_no_lugar(tropa)
	var forte := Fabrica.inimigo()
	forte.ataque = 100.0
	forte.vida = 1000.0
	var inimigo := partida.criar_inimigo(forte, 0, 1)
	_ate_a_chamada(141)
	assert_eq(inimigo.bloqueador, tropa.unidades[0].id)
	_ate_a_chamada(499)
	assert_eq(tropa.unidades.size(), 1, "a infantaria morreu")
	assert_gt(inimigo.s, 13.0, "saiu do alcance")
	assert_eq(partida.registro.valor_de(PASSARAM), "")
	assert_eq(partida.registro.valor_de(ATACARAM), "")


func test_tropa_andando_nao_conta_passagem() -> void:
	# A tropa anda do portão até rota 0, s = 10, de 1 a 300; o inimigo cruza o alcance do ponto
	# (s = 7 a 13) nas chamadas 141 a 261, com ela andando, e já está fora quando ela para.
	assert_eq(TropaNoPonto.comprar_e_mandar(partida, Fabrica.duas_infantarias(), Vector2(0, -15)), Recusa.NENHUMA)
	partida.criar_inimigo(Fabrica.inimigo(), 0, 1)
	_ate_a_chamada(499)
	assert_eq(partida.registro.valor_de(PASSARAM), "")


func test_quem_nunca_entra_no_alcance_nao_conta() -> void:
	# Tropa na rota 0 e inimigo na rota 1: a pé, as rotas só se ligam pelo castelo.
	_arqueiros_de_lado(10.0)
	partida.criar_inimigo(_duro(), 1, 1)
	_ate_a_chamada(499)
	assert_eq(partida.registro.valor_de(PASSARAM), "")
	assert_eq(partida.registro.valor_de(ATACARAM), "")


func test_quem_chega_ao_portao_ao_alcance_de_uma_tropa_que_nunca_o_bloqueou_passou_por_ela() -> void:
	# Arqueiros no portão, postos na vaga do lado: a tropa defende (0,0) e as unidades ficam em (5;0)
	# e (6;0), a mais de 5 u de quem cruza o círculo por x = 0 (nunca no raio dele). Pela rota 0 ele
	# entra no alcance (3 u do portão) em s = 22 e não sai mais: chega ao portão na chamada 500 e
	# tira a vida. A passagem conta no passo da chegada [C].
	var tropa := Fabrica.tropa_parada(partida, _arqueiros(2), Posicao.no_castelo(Vector2.ZERO))
	tropa.vaga = 1
	partida.tropas.colocar_no_lugar(tropa)
	partida.criar_inimigo(_duro(), 0, 1)
	_ate_a_chamada(499)
	assert_eq(partida.registro.valor_de(PASSARAM), "")
	_ate_a_chamada(500)
	assert_eq(partida.vidas, 19)
	assert_eq(partida.registro.valor_de(PASSARAM), "0, 1")
	assert_eq(partida.registro.valor_de(ATACARAM), "")
