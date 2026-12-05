extends GutTest
# A economia: Comida e Ouro, sempre inteiros, nunca negativos (GDD §4).


func test_comeca_com_os_saldos_dados() -> void:
	var e := Economia.new(1000, 500)
	assert_eq(e.comida, 1000)
	assert_eq(e.ouro, 500)


func test_receber_comida_soma() -> void:
	var e := Economia.new(100, 100)
	e.receber_comida(15)
	assert_eq(e.comida, 115)
	assert_eq(e.ouro, 100)


func test_receber_comida_negativa_e_ignorada() -> void:
	var e := Economia.new(100, 100)
	e.receber_comida(-5)
	assert_eq(e.comida, 100)


func test_receber_ouro_soma() -> void:
	var e := Economia.new(100, 100)
	e.receber_ouro(8)
	assert_eq(e.ouro, 108)
	assert_eq(e.comida, 100)


func test_receber_ouro_negativo_e_ignorado() -> void:
	var e := Economia.new(100, 100)
	e.receber_ouro(-5)
	assert_eq(e.ouro, 100)


func test_pagar_comida_com_saldo() -> void:
	var e := Economia.new(100, 100)
	assert_true(e.pagar_comida(70))
	assert_eq(e.comida, 30)
	assert_eq(e.ouro, 100)


func test_pagar_comida_sem_saldo_recusa_e_nada_muda() -> void:
	var e := Economia.new(30, 100)
	assert_false(e.pagar_comida(31))
	assert_eq(e.comida, 30)


func test_pagar_comida_o_saldo_exato() -> void:
	var e := Economia.new(30, 100)
	assert_true(e.pagar_comida(30))
	assert_eq(e.comida, 0)


func test_pagar_comida_negativa_e_recusada() -> void:
	var e := Economia.new(30, 100)
	assert_false(e.pagar_comida(-1))
	assert_eq(e.comida, 30)


func test_pagar_ouro_com_saldo() -> void:
	var e := Economia.new(100, 100)
	assert_true(e.pagar_ouro(70))
	assert_eq(e.ouro, 30)
	assert_eq(e.comida, 100)


func test_pagar_ouro_sem_saldo_recusa_e_nada_muda() -> void:
	var e := Economia.new(100, 30)
	assert_false(e.pagar_ouro(31))
	assert_eq(e.ouro, 30)


func test_pagar_ouro_o_saldo_exato() -> void:
	var e := Economia.new(100, 30)
	assert_true(e.pagar_ouro(30))
	assert_eq(e.ouro, 0)


func test_pagar_ouro_negativo_e_recusado() -> void:
	var e := Economia.new(100, 30)
	assert_false(e.pagar_ouro(-1))
	assert_eq(e.ouro, 30)


func test_parte_de_arredonda_o_meio_para_cima() -> void:
	assert_eq(Economia.parte_de(70, 0.15), 11, "10,5 vira 11")
	assert_eq(Economia.parte_de(50, 0.15), 8, "7,5 vira 8")
	assert_eq(Economia.parte_de(110, 0.15), 17, "16,5 vira 17")
	assert_eq(Economia.parte_de(30, 0.1), 3)
	assert_eq(Economia.parte_de(16, 0.09), 1, "1,44 vira 1")


func test_parte_de_zero() -> void:
	assert_eq(Economia.parte_de(0, 0.15), 0)
	assert_eq(Economia.parte_de(100, 0.0), 0)
