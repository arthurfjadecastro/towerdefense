extends GutTest
# O grupo do passo (`MedidasDoPasso.Grupo`): uma tropa parada no ponto com o que o passo mede dela
# uma vez, e quem dela pode ser alvo em linha reta. Sem partida: o mapa da fase de teste e as unidades postas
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


func test_o_grupo_mede_a_tropa_no_ponto_de_defesa() -> void:
	var arqueiro := Fabrica.arqueiro()
	arqueiro.raio = 7.0
	var tropa := tropas.criar(Fabrica.lista([Fabrica.infantaria(), arqueiro]), Posicao.na_rota(0, 10.0))
	tropas.colocar_no_lugar(tropa)
	# Parada no ponto, a um fio dele (a ordem para onde ela já está não a faz andar): o grupo mede
	# do ponto de defesa, a posição e o ponto no mapa.
	tropa.posicao = Posicao.na_rota(0, 10.0 + Mapa.FOLGA_DA_CHEGADA / 2.0)
	assert_true(tropas.esta_no_ponto(tropa))
	var grupo := MedidasDoPasso.Grupo.new(tropa, mapa)
	assert_eq(grupo.tropa, tropa)
	assert_eq(grupo.posicao.s, 10.0)
	assert_eq(grupo.ponto, Vector2(0, -15))
	# Rota 0: 20 u de rota, s = 10, mais os 5 u do fim da rota ao portão.
	assert_almost_eq(grupo.falta(), 15.0, 0.0001)
	assert_eq(grupo.alcance, 7.0)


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


## Revisão da N15: as consultas do Grupo escrevem a conta de `viva_no_raio` (e a do círculo) em vez
## de chamá-la. Uma tropa de uma unidade só, para o círculo coincidir com ela: no limite exato
## (distância == limite), um pouco dentro, um pouco fora e morta dentro do raio, as três consultas
## têm de dizer o mesmo que `viva_no_raio`.
func test_as_consultas_concordam_com_viva_no_raio_no_limite() -> void:
	var casos := [
		# [posição da unidade, vida, limite, pode ser alvo]
		[Vector2(3, 0), 100.0, 3.0, true],
		[Vector2(0, -4), 100.0, 4.0, true],
		[Vector2(2.99, 0), 100.0, 3.0, true],
		[Vector2(3.01, 0), 100.0, 3.0, false],
		[Vector2(2, 0), 0.0, 3.0, false],
	]
	for caso: Array in casos:
		var tropa := _tropa([caso[0]] as Array[Vector2])
		tropa.unidades[0].vida = caso[1]
		var unidade := tropa.unidades[0]
		var grupo := MedidasDoPasso.Grupo.new(tropa, mapa)
		var texto := "unidade em %s, vida %s, limite %s" % [caso[0], caso[1], caso[2]]
		var esperado: bool = caso[3]
		assert_eq(MedidasDoPasso.Grupo.viva_no_raio(unidade, Vector2.ZERO, caso[2]), esperado, texto)
		assert_eq(grupo.tem_viva_no_raio(Vector2.ZERO, caso[2]), esperado, "tem_viva_no_raio, " + texto)
		var vivas: Array[Unidade] = []
		grupo.vivas_no_raio(Vector2.ZERO, caso[2], vivas)
		assert_eq(vivas.has(unidade), esperado, "vivas_no_raio, " + texto)
		assert_eq(grupo.mais_proxima_no_raio(Vector2.ZERO, caso[2]) == unidade, esperado, "mais_proxima_no_raio, " + texto)
