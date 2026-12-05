extends GutTest
# As medidas do combate que valem em qualquer etapa: o contato do corpo a corpo e o alcance a pé de
# uma tropa até um inimigo. Sem partida: a fase e o mapa de teste, unidades e inimigos à mão.

const Fabrica := preload("res://testes/apoio/fabrica.gd")

var fase: FichaFase


func before_each() -> void:
	fase = Fabrica.fase_de_teste()


func _unidade_em(pos: Vector2) -> Unidade:
	var unidade := Unidade.new()
	unidade.ficha = Fabrica.infantaria()
	unidade.vida = 100.0
	unidade.pos = pos
	return unidade


func test_em_contato_ate_a_distancia_de_contato_da_fase() -> void:
	# Contato 1 u na fase de teste.
	var unidade := _unidade_em(Vector2.ZERO)
	assert_true(MedidasDoPasso.em_contato(fase, unidade, Vector2(1.0, 0.0)))
	assert_false(MedidasDoPasso.em_contato(fase, unidade, Vector2(1.01, 0.0)))
	fase.contato_corpo_a_corpo = 2.0
	assert_true(MedidasDoPasso.em_contato(fase, unidade, Vector2(1.5, 0.0)))


## Inimigo na rota `rota`, em `s`.
func _inimigo(id: int, rota: int, s: float) -> Inimigo:
	var inimigo := Inimigo.new()
	inimigo.id = id
	inimigo.ficha = Fabrica.inimigo()
	inimigo.rota = rota
	inimigo.s = s
	inimigo.vida = 100.0
	return inimigo


## O alcance de uma tropa parada em `posicao` com o `raio`, pela medida sem guardar (`alcanca`) e
## pela guardada do passo (`ao_alcance`, com o inimigo entre os livres): as duas têm de dar o mesmo.
func _alcanca(mapa: Mapa, posicao: Posicao, inimigo: Inimigo, raio: float) -> bool:
	var tropa := Tropa.new()
	tropa.id = 1
	tropa.posicao = posicao
	var grupos: Array[MedidasDoPasso.Grupo] = [MedidasDoPasso.Grupo.new(tropa, mapa)]
	var livres: Array[Inimigo] = [inimigo]
	var medidas := MedidasDoPasso.new(mapa, grupos, livres)
	var sem_guardar := MedidasDoPasso.alcanca(mapa, posicao, mapa.ponto_de(posicao), inimigo, raio)
	assert_eq(medidas.ao_alcance(0, 0, raio), sem_guardar, "a medida guardada e a sem guardar")
	assert_eq(medidas.ao_alcance_de(grupos[0], inimigo, raio), sem_guardar, "e a do inimigo fora dos livres")
	return sem_guardar


func test_alcance_no_caminho_e_a_pe() -> void:
	var mapa := Mapa.new(fase)
	var tropa_em := Posicao.na_rota(0, 10.0)
	assert_true(_alcanca(mapa, tropa_em, _inimigo(1, 0, 7.0), 3.0))
	assert_false(_alcanca(mapa, tropa_em, _inimigo(1, 0, 7.0), 2.9))


func test_rota_vizinha_perto_em_linha_reta_e_longe_a_pe() -> void:
	# Rota 0 em s = 19: (0,-6); rota 1 em s = 19: (-6,0). Em linha reta 8,49; a pé, 1 + 7,07 + 1.
	var mapa := Mapa.new(fase)
	var tropa_em := Posicao.na_rota(0, 19.0)
	assert_false(_alcanca(mapa, tropa_em, _inimigo(1, 1, 19.0), 9.0))
	assert_true(_alcanca(mapa, tropa_em, _inimigo(1, 1, 19.0), 9.1))


func test_fora_do_caminho_vale_a_maior_entre_a_linha_reta_e_a_pe_menos_o_desvio() -> void:
	# Saiu do caminho em s = 7 da rota 0, (0,-18), e está em (2,-18): desvio 2. A tropa em s = 10,
	# (0,-15): a pé 3 − 2 = 1; em linha reta √13 = 3,61.
	var mapa := Mapa.new(fase)
	var inimigo := _inimigo(1, 0, 7.0)
	inimigo.fora_da_rota = true
	inimigo.pos = Vector2(2, -18)
	var tropa_em := Posicao.na_rota(0, 10.0)
	assert_true(_alcanca(mapa, tropa_em, inimigo, 3.61))
	assert_false(_alcanca(mapa, tropa_em, inimigo, 3.6))
