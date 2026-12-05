extends GutTest
# Herança e troca do excedente (GDD §11.3): morto o bloqueador, uma ajudante assume o bloqueio no
# mesmo passo; e, na decisão de bloqueios, a ajudante vale como unidade livre para bloquear um
# inimigo livre, porque bloquear todo inimigo livre vem antes de concentrar.
#
# Contas usadas abaixo (as de test_ajuda.gd). Tropa de 3 infantarias parada em rota 0, s = 10,
# lugares (1,-15), (0,-15) e (-1,-15). O inimigo nasce em s = 0 antes da chamada 1 e é bloqueado
# na 141, em s = 7, ponto (0,-18), pela do meio; as das pontas ajudam. A do meio encosta e bate
# na 180 (2 u, 40 passos); as ajudantes encostam e batem na 184 (√10 − 1 ≈ 2,162 u, 44 passos).
# As ajudantes andam espelhadas (x = ±algo): estão sempre à mesma distância do inimigo, e o
# empate vai para a de menor id. Intervalo de 1 s = 20 passos.

const Fabrica := preload("res://testes/apoio/fabrica.gd")
const Ajuda := preload("res://testes/apoio/ajuda.gd")

var partida: Partida


func before_each() -> void:
	partida = Partida.new(Fabrica.fase_de_teste())


func _tres_infantarias(s: float = 10.0) -> Tropa:
	return Fabrica.tropa_parada_na_rota_0(partida, s, [Fabrica.infantaria(), Fabrica.infantaria(), Fabrica.infantaria()])


func _inimigo(vida: float = 100.0, ataque: float = 10.0) -> Inimigo:
	var ficha := Fabrica.inimigo()
	ficha.vida = vida
	ficha.ataque = ataque
	return partida.criar_inimigo(ficha, 0)


func _ate_a_chamada(chamada: int) -> void:
	Ajuda.rodar(partida, chamada - partida.relogio.passo)


func test_heranca_no_mesmo_passo_da_morte_e_o_inimigo_nao_anda() -> void:
	var tropa := _tres_infantarias()
	var esquerda := tropa.unidades[0]
	var meio := tropa.unidades[1]
	var inimigo := _inimigo(1000.0, 100.0)
	_ate_a_chamada(179)
	assert_eq(inimigo.bloqueador, meio.id)
	var s_parado := inimigo.s
	# Na 180 a do meio encosta e o inimigo (ataque 100) a mata no primeiro golpe.
	_ate_a_chamada(180)
	assert_false(tropa.unidades.has(meio), "a bloqueadora morre na 180")
	assert_eq(inimigo.bloqueador, esquerda.id, "no mesmo passo, a ajudante de menor id assume")
	assert_eq(esquerda.alvo, inimigo.id)
	assert_eq(inimigo.s, s_parado, "não andou no passo da morte")
	_ate_a_chamada(181)
	assert_eq(inimigo.s, s_parado, "nem no seguinte")
	assert_eq(inimigo.bloqueador, esquerda.id)


func test_sem_ajudante_e_sem_ninguem_vivo_o_inimigo_fica_livre_e_anda_no_passo_seguinte() -> void:
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0, [Fabrica.infantaria()])
	var inimigo := _inimigo(1000.0, 100.0)
	# Sozinha, a unidade em (0,-15) encosta na 180 (2 u) e morre no golpe do inimigo.
	_ate_a_chamada(180)
	assert_true(tropa.unidades.is_empty())
	assert_eq(inimigo.bloqueador, 0)
	var s_parado := inimigo.s
	_ate_a_chamada(181)
	assert_almost_eq(inimigo.s, s_parado + 0.05, 0.0001, "anda na 181")


func test_troca_a_ajudante_mais_proxima_bloqueia_o_inimigo_livre_e_a_outra_continua_ajudando() -> void:
	var tropa := _tres_infantarias()
	var esquerda := tropa.unidades[0]
	var meio := tropa.unidades[1]
	var direita := tropa.unidades[2]
	var primeiro := _inimigo()
	primeiro.s = 8.0
	# Chamada 1: o primeiro, em (0,-17), é bloqueado pela do meio (a 2 u); as das pontas (a √5)
	# ajudam.
	_ate_a_chamada(1)
	assert_eq(primeiro.bloqueador, meio.id)
	assert_eq(esquerda.alvo, primeiro.id)
	assert_eq(direita.alvo, primeiro.id)
	# O segundo nasce em s = 6,95, a 3,05 u a pé do ponto: fora do alcance na chamada 30 e dentro
	# na 31 (s = 7, ponto (0,-18)). Antes, a ajudante de menor id é afastada para o lado: assim a
	# mais próxima dele é a de id maior, e o desempate por id não decide.
	_ate_a_chamada(29)
	var segundo := _inimigo()
	segundo.s = 6.95
	esquerda.pos += Vector2(0.5, 0.0)
	_ate_a_chamada(30)
	assert_eq(segundo.bloqueador, 0, "fora do alcance na 30")
	_ate_a_chamada(31)
	assert_eq(segundo.bloqueador, direita.id, "a ajudante mais próxima larga o primeiro e bloqueia o segundo")
	assert_eq(direita.alvo, segundo.id)
	assert_eq(esquerda.alvo, primeiro.id, "a outra continua ajudando o primeiro")
	assert_eq(primeiro.bloqueador, meio.id)


func test_com_a_livre_e_a_ajudante_a_mesma_distancia_bloqueia_a_livre() -> void:
	var perto := Fabrica.tropa_parada_na_rota_0(partida, 10.0)
	# Uma infantaria só em s = 16, ponto (0,-9): o primeiro inimigo (s = 8) está a 8 u a pé dela,
	# fora do alcance, então ela fica livre.
	var longe := Fabrica.tropa_parada_na_rota_0(partida, 16.0, [Fabrica.infantaria()])
	var livre := longe.unidades[0]
	var primeiro := _inimigo()
	primeiro.s = 8.0
	# Chamada 1: as duas de perto empatam a √4,25 de (0,-17); bloqueia a de menor id, a outra ajuda.
	_ate_a_chamada(1)
	var ajudante := perto.unidades[1]
	assert_eq(primeiro.bloqueador, perto.unidades[0].id)
	assert_eq(ajudante.alvo, primeiro.id)
	# O segundo aparece em s = 13, (0,-12): ao alcance das duas tropas (3 u a pé de cada ponto). A
	# ajudante é posta em (0,-15) e a livre está no lugar, (0,-9): as duas a 3 u dele. A ajudante
	# tem id menor, mas a livre vem antes.
	var segundo := _inimigo()
	segundo.s = 13.0
	ajudante.pos = Vector2(0, -15)
	_ate_a_chamada(2)
	assert_eq(segundo.bloqueador, livre.id)
	assert_eq(ajudante.alvo, primeiro.id, "a ajudante continua no primeiro")


func test_tres_inimigos_e_tres_infantarias_tres_bloqueios_e_nenhuma_ajudante() -> void:
	var tropa := _tres_infantarias()
	var inimigos: Array[Inimigo] = [_inimigo(), _inimigo(), _inimigo()]
	inimigos[0].s = 8.0
	inimigos[1].s = 8.5
	inimigos[2].s = 9.0
	_ate_a_chamada(1)
	for inimigo in inimigos:
		assert_ne(inimigo.bloqueador, 0, "o inimigo %d está bloqueado" % inimigo.id)
	for unidade in tropa.unidades:
		var alvo: Inimigo = null
		for inimigo in inimigos:
			if inimigo.id == unidade.alvo:
				alvo = inimigo
		assert_not_null(alvo, "a unidade %d tem alvo" % unidade.id)
		if alvo != null:
			assert_eq(alvo.bloqueador, unidade.id, "a unidade %d é a bloqueadora do alvo dela" % unidade.id)


## A do meio é zerada à mão antes da chamada 189 e sai na etapa de mortes dela. As ajudantes
## bateram na 184 (espera 20): na 189 a espera já caiu 5 e vale 15. Quem herda bate de novo só na
## 204, não na hora. O inimigo bateu na do meio na 180 e bate de novo na 200, agora na herdeira.
func test_quem_herda_nao_ganha_golpe_gratis_e_passa_a_apanhar_sozinha() -> void:
	var tropa := _tres_infantarias()
	var esquerda := tropa.unidades[0]
	var meio := tropa.unidades[1]
	var direita := tropa.unidades[2]
	var inimigo := _inimigo()
	_ate_a_chamada(188)
	# 90 (golpe da do meio na 180) e 70 (as duas ajudantes na 184).
	assert_eq(inimigo.vida, 70.0)
	meio.vida = 0.0
	_ate_a_chamada(189)
	assert_eq(inimigo.bloqueador, esquerda.id, "herdou na 189")
	assert_eq(esquerda.espera, 15)
	assert_eq(inimigo.vida, 70.0, "a herdeira não bate na hora")
	_ate_a_chamada(203)
	assert_eq(inimigo.vida, 70.0)
	assert_eq(esquerda.vida, 90.0, "o inimigo bate na herdeira na 200")
	assert_eq(direita.vida, 100.0, "e em mais ninguém")
	_ate_a_chamada(204)
	assert_eq(inimigo.vida, 50.0, "as duas batem na 204, 15 passos depois da herança")
