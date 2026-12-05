extends GutTest
# O que a tropa diz de si mesma, sem partida: tropas e unidades montadas à mão.

const Fabrica := preload("res://testes/apoio/fabrica.gd")


func _tropa(fichas: Array[FichaUnidade]) -> Tropa:
	var tropa := Tropa.new()
	tropa.id = 1
	for i in fichas.size():
		var unidade := Unidade.new()
		unidade.id = i + 1
		unidade.ficha = fichas[i]
		unidade.vida = fichas[i].vida
		unidade.tropa = 1
		tropa.unidades.append(unidade)
	return tropa


func _arqueiro(raio: float) -> FichaUnidade:
	var ficha := Fabrica.arqueiro()
	ficha.raio = raio
	return ficha


func _infantaria(raio: float) -> FichaUnidade:
	var ficha := Fabrica.infantaria()
	ficha.raio = raio
	return ficha


func test_maior_raio_de_quem_atira_e_do_corpo_a_corpo() -> void:
	var tropa := _tropa(Fabrica.lista([_infantaria(3.0), _arqueiro(7.0), _infantaria(4.0), _arqueiro(5.0)]))
	assert_eq(tropa.maior_raio(true), 7.0)
	assert_eq(tropa.maior_raio(false), 4.0)


func test_maior_raio_sem_ninguem_daquela_medida_e_menos_um() -> void:
	# -1, e não 0: a regra separa "ninguém" de uma unidade de raio 0.
	var so_infantaria := _tropa(Fabrica.lista([_infantaria(3.0), _infantaria(3.0)]))
	assert_eq(so_infantaria.maior_raio(true), -1.0)
	var so_arqueiros := _tropa(Fabrica.lista([_arqueiro(0.0), _arqueiro(0.0)]))
	assert_eq(so_arqueiros.maior_raio(true), 0.0)
	assert_eq(so_arqueiros.maior_raio(false), -1.0)


func test_maior_raio_so_conta_as_vivas() -> void:
	var tropa := _tropa(Fabrica.lista([_infantaria(3.0), _arqueiro(7.0), _arqueiro(5.0)]))
	tropa.unidades[1].vida = 0.0
	assert_eq(tropa.maior_raio(true), 5.0)
