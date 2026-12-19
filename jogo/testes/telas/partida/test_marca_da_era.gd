extends GutTest
# O visual provisório das eras sobre o castelo (#272, pedido do John em 16/12/2026: a arte por era vem
# depois): acima da etiqueta `Castelo`, a marca da era atual (I, II, III); durante a obra, o quanto ela
# andou, pulsando de leve. Numa fase sem eras, nada aparece.

const Fabrica := preload("res://testes/apoio/fabrica.gd")

var _marca: MarcaDaEra
var _castelo: Castelo
var _economia: Economia


func before_each() -> void:
	var fase := Fabrica.fase_com_eras()
	var mapa := Mapa.new(fase)
	_castelo = Castelo.new(fase, mapa, Fabrica.registro(), Fabrica.eventos())
	_economia = Economia.new(0, 2000)
	_marca = MarcaDaEra.new()
	add_child_autofree(_marca)


func test_sem_obra_mostra_o_numero_da_era() -> void:
	_marca.mostrar(_castelo, 3, 0.0)
	assert_true(_marca.visible)
	assert_eq(_marca.text, "Era I")
	_castelo.era = 2
	_marca.mostrar(_castelo, 3, 0.0)
	assert_eq(_marca.text, "Era II")
	_castelo.era = 3
	_marca.mostrar(_castelo, 3, 0.0)
	assert_eq(_marca.text, "Era III")
	assert_almost_eq(_marca.modulate.a, 1.0, 0.0001, "sem obra não pulsa")


func test_durante_a_obra_mostra_quanto_andou_e_pulsa() -> void:
	_castelo.evoluir_era(_economia)
	for _i in 40:
		_castelo.avancar_obra()
	_marca.mostrar(_castelo, 3, 0.0)
	assert_eq(_marca.text, "Obra 40%")
	var alfas := []
	for t in [0.0, 0.25, 0.5, 0.75]:
		_marca.mostrar(_castelo, 3, t)
		alfas.append(_marca.modulate.a)
	assert_lt(alfas.min(), 1.0, "pulsa")
	assert_gte(alfas.min(), MarcaDaEra.ALFA_MINIMO_DO_PULSO - 0.0001)


func test_numa_fase_sem_eras_nao_aparece() -> void:
	_marca.mostrar(_castelo, 0, 0.0)
	assert_false(_marca.visible)
