extends GutTest

const Fabrica := preload("res://testes/apoio/fabrica.gd")


func test_numero_sem_casa_decimal_quando_inteiro_e_com_virgula_quando_nao() -> void:
	assert_eq(LigacaoDasTorres.numero(15.0), "15")
	assert_eq(LigacaoDasTorres.numero(0.0), "0")
	assert_eq(LigacaoDasTorres.numero(10.5), "10,5")
	assert_eq(LigacaoDasTorres.numero(12.25), "12,25")
	assert_eq(LigacaoDasTorres.numero(9.999999), "10", "ruído de ponto flutuante não vira casa decimal")


func test_uma_flecha_por_disparo_fica_no_singular() -> void:
	var nivel := Fabrica.nivel_de_torre(0, 10.0, 1, 12.0)
	assert_eq(LigacaoDasTorres._linhas_do_nivel(nivel)[1], "1 flecha por disparo")
