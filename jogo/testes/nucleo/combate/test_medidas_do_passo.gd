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
