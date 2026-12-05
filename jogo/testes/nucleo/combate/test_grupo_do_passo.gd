extends GutTest
# O grupo do passo (`MedidasDoPasso.Grupo`): uma tropa em campo com o que o passo mede dela uma vez,
# e quem dela pode ser alvo em linha reta. Sem partida: o mapa da fase de teste e as unidades postas
# à mão.

const Fabrica := preload("res://testes/apoio/fabrica.gd")
const Ajuda := preload("res://testes/apoio/ajuda.gd")

var mapa: Mapa
var tropas: Tropas


func before_each() -> void:
	var fase := Fabrica.fase_de_teste()
	mapa = Mapa.new(fase)
	tropas = Fabrica.tropas_sobre(fase, mapa)


## Uma tropa no castelo com as unidades nos pontos dados, na ordem.
func _tropa(pontos: Array[Vector2], fichas: Array[FichaUnidade] = []) -> Tropa:
	var lista := fichas if not fichas.is_empty() else Fabrica.lista(pontos.map(func(_p: Vector2) -> FichaUnidade: return Fabrica.infantaria()))
	var tropa := tropas.criar(lista, Posicao.no_castelo(Vector2.ZERO))
	for i in pontos.size():
		tropa.unidades[i].pos = pontos[i]
	return tropa


func test_o_grupo_mede_a_tropa_onde_ela_esta() -> void:
	var arqueiro := Fabrica.arqueiro()
	arqueiro.raio = 7.0
	var tropa := tropas.criar(Fabrica.lista([Fabrica.infantaria(), arqueiro]), Posicao.na_rota(0, 10.0))
	tropas.colocar_no_lugar(tropa)
	var grupo := MedidasDoPasso.Grupo.new(tropa, mapa)
	assert_eq(grupo.tropa, tropa)
	Ajuda.assert_vetor(self, grupo.ponto, Vector2(0, -15))
	# Rota 0: 20 u de rota, s = 10, mais os 5 u do fim da rota ao portão.
	assert_almost_eq(grupo.falta(), 15.0, 0.0001)
	assert_eq(grupo.alcance, 7.0)
	assert_eq(grupo.raio_de_quem_atira(), 7.0)
	assert_eq(grupo.raio_do_corpo_a_corpo(), 3.0)


func test_vivas_no_raio_na_ordem_da_tropa() -> void:
	var tropa := _tropa([Vector2(4, 0), Vector2(0, 0), Vector2(2, 0), Vector2(9, 0)] as Array[Vector2])
	tropa.unidades[2].vida = 0.0
	var grupo := MedidasDoPasso.Grupo.new(tropa, mapa)
	var esperadas: Array[Unidade] = [tropa.unidades[0], tropa.unidades[1]]
	var vivas: Array[Unidade] = [tropa.unidades[3]]
	grupo.vivas_no_raio(Vector2(1, 0), 3.0, vivas)
	assert_eq(vivas, esperadas, "a lista é esvaziada antes")
	grupo.vivas_no_raio(Vector2(1, 20), 3.0, vivas)
	assert_eq(vivas, [] as Array[Unidade], "o círculo das unidades fica todo além")
	# O círculo tem centro (3,75; 0) e raio 5,25: (3,75; 6) fica a 0,75 dele, e ninguém a 1 u.
	grupo.vivas_no_raio(Vector2(3.75, 6), 1.0, vivas)
	assert_eq(vivas, [] as Array[Unidade], "dentro do círculo, mas ninguém no raio")
	assert_false(grupo.tem_viva_no_raio(Vector2(3.75, 6), 1.0))


func test_tem_viva_no_raio_so_conta_as_vivas() -> void:
	var tropa := _tropa([Vector2(0, 0), Vector2(5, 0)] as Array[Vector2])
	var grupo := MedidasDoPasso.Grupo.new(tropa, mapa)
	assert_true(grupo.tem_viva_no_raio(Vector2(7, 0), 2.0))
	tropa.unidades[1].vida = 0.0
	assert_false(grupo.tem_viva_no_raio(Vector2(7, 0), 2.0))
	assert_true(grupo.tem_viva_no_raio(Vector2(7, 0), 7.0))


func test_mais_proxima_no_raio_viva_e_no_empate_a_de_menor_id() -> void:
	var tropa := _tropa([Vector2(3, 0), Vector2(-3, 0), Vector2(1, 0)] as Array[Vector2])
	var grupo := MedidasDoPasso.Grupo.new(tropa, mapa)
	assert_eq(grupo.mais_proxima_no_raio(Vector2.ZERO, 5.0), tropa.unidades[2])
	tropa.unidades[2].vida = 0.0
	assert_eq(grupo.mais_proxima_no_raio(Vector2.ZERO, 5.0), tropa.unidades[0], "empate a 3 u: menor id")
	assert_null(grupo.mais_proxima_no_raio(Vector2.ZERO, 2.0))
