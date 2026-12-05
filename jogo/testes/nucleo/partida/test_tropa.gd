extends GutTest
# O que a tropa diz de si mesma, sem partida: tropas e unidades montadas à mão.

const Fabrica := preload("res://testes/apoio/fabrica.gd")
const Ajuda := preload("res://testes/apoio/ajuda.gd")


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


# N15 (#151): o que a tela mostra da tropa selecionada, sem refazer regra.

func test_alcances_para_a_tela_sao_zero_sem_ninguem() -> void:
	var mista := _tropa(Fabrica.lista([_infantaria(3.0), _arqueiro(7.0)]))
	assert_eq(mista.alcance_de_quem_atira(), 7.0)
	assert_eq(mista.alcance_do_corpo_a_corpo(), 3.0)
	var so_infantaria := _tropa(Fabrica.lista([_infantaria(3.0), _infantaria(4.0)]))
	assert_eq(so_infantaria.alcance_de_quem_atira(), 0.0)
	assert_eq(so_infantaria.alcance_do_corpo_a_corpo(), 4.0)
	var so_arqueiros := _tropa(Fabrica.lista([_arqueiro(7.0), _arqueiro(5.0)]))
	assert_eq(so_arqueiros.alcance_do_corpo_a_corpo(), 0.0)


var mapa: Mapa


## Tropas de verdade, sobre o mapa da fase de teste (em `mapa`).
func _tropas() -> Tropas:
	var fase := Fabrica.fase_de_teste()
	mapa = Mapa.new(fase)
	return Fabrica.tropas_sobre(fase, mapa)


func test_centro_do_alcance_e_onde_ela_esta() -> void:
	var tropas := _tropas()
	var tropa := tropas.criar(Fabrica.duas_infantarias(), Posicao.na_rota(0, 10.0))
	Ajuda.assert_vetor(self, tropa.centro_do_alcance(mapa), Vector2(0, -15))
	# Mandada para outro ponto, mede de onde está, não do ponto de defesa novo.
	tropas.definir_ponto(tropa, Posicao.na_rota(0, 2.0))
	Ajuda.assert_vetor(self, tropa.centro_do_alcance(mapa), Vector2(0, -15))
	tropa.posicao = Posicao.na_rota(0, 8.0)
	Ajuda.assert_vetor(self, tropa.centro_do_alcance(mapa), Vector2(0, -17))


func test_situacao_da_tropa() -> void:
	var tropas := _tropas()
	var tropa := tropas.criar(Fabrica.duas_infantarias(), Posicao.na_rota(0, 10.0))
	assert_eq(tropa.situacao(mapa), &"parada")
	tropa.recuar_de(7)
	assert_eq(tropa.situacao(mapa), &"parada", "no ponto, a lista não a faz recuar")
	tropas.definir_ponto(tropa, Posicao.na_rota(0, 2.0))
	assert_eq(tropa.situacao(mapa), &"recuando")
	tropa.lutando_no_caminho = true
	assert_eq(tropa.situacao(mapa), &"lutando_no_caminho", "parada para lutar não está andando")
	tropa.deixar_de_recuar(7)
	assert_eq(tropa.situacao(mapa), &"lutando_no_caminho")
	tropa.lutando_no_caminho = false
	assert_eq(tropa.situacao(mapa), &"andando")
	assert_false(tropa.esta_no_ponto(mapa))
	assert_eq(tropas.esta_no_ponto(tropa), tropa.esta_no_ponto(mapa))
