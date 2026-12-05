extends GutTest
# Fichas de onda: o orçamento em pontos (GDD §12) e a contagem de inimigos.

const Fabrica := preload("res://testes/apoio/fabrica.gd")


func _inimigo_de(pontos: int) -> FichaUnidade:
	var u := Fabrica.inimigo()
	u.pontos_de_onda = pontos
	return u


func test_inimigo_da_fabrica_vale_um_ponto() -> void:
	assert_eq(Fabrica.inimigo().pontos_de_onda, 1)


func test_dois_grupos_de_um_ponto() -> void:
	var onda := Fabrica.onda([
		Fabrica.grupo(_inimigo_de(1), 3, 0),
		Fabrica.grupo(_inimigo_de(1), 2, 1),
	])
	assert_eq(onda.pontos(), 5)
	assert_eq(onda.quantidade_total(), 5)


func test_inimigo_de_tres_pontos() -> void:
	var onda := Fabrica.onda([Fabrica.grupo(_inimigo_de(3), 2, 0)])
	assert_eq(onda.pontos(), 6)
	assert_eq(onda.quantidade_total(), 2)


func test_onda_sem_grupos() -> void:
	var onda := Fabrica.onda([])
	assert_eq(onda.pontos(), 0)
	assert_eq(onda.quantidade_total(), 0)


func test_grupo_da_fabrica_tem_os_padroes() -> void:
	var g := Fabrica.grupo(_inimigo_de(1), 4, 2)
	assert_eq(g.atraso, 0.0)
	assert_eq(g.espacamento, 1.0)
	assert_eq(g.rota, 2)


func test_fase_com_ondas() -> void:
	var onda := Fabrica.onda([Fabrica.grupo(_inimigo_de(1), 1, 0)])
	var fase := Fabrica.fase_com_ondas([onda], 12.0)
	assert_eq(fase.ondas.size(), 1)
	assert_eq(fase.espera_entre_ondas, 12.0)
	assert_eq(Fabrica.fase_com_ondas([onda]).espera_entre_ondas, 10.0)
	assert_eq(fase.rotas.size(), 3)


func test_abates_da_onda_somam_quantidade_vezes_recompensa() -> void:
	var onda := Fabrica.onda([Fabrica.grupo(Fabrica.inimigo(), 2, 1)])
	assert_eq(onda.comida_em_abates(), 30)
	assert_eq(onda.ouro_em_abates(), 16)


func test_abates_de_dois_grupos() -> void:
	var outro := Fabrica.inimigo()
	outro.comida_por_abate = 20
	outro.ouro_por_abate = 5
	var onda := Fabrica.onda([
		Fabrica.grupo(Fabrica.inimigo(), 3, 0),
		Fabrica.grupo(outro, 2, 1),
	])
	assert_eq(onda.comida_em_abates(), 85)
	assert_eq(onda.ouro_em_abates(), 34)


func test_onda_sem_grupos_nao_rende_abates() -> void:
	var onda := Fabrica.onda([])
	assert_eq(onda.comida_em_abates(), 0)
	assert_eq(onda.ouro_em_abates(), 0)
