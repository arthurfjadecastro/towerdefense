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


func test_parte_de_mais_casos_de_arredondamento() -> void:
	assert_eq(Economia.parte_de(27, 0.1), 3, "2,7 vira 3")
	assert_eq(Economia.parte_de(144, 0.01), 1, "1,44 vira 1")


func test_parte_de_nunca_devolve_negativo() -> void:
	assert_eq(Economia.parte_de(-50, 0.15), 0)
	assert_eq(Economia.parte_de(50, -0.15), 0)


func test_receber_por_fonte_conta_no_registro() -> void:
	var r := Registro.new(1)
	var e := Economia.new(100, 100, r)
	e.receber_renda(2, 3)
	e.receber_abate(15, 8)
	var premio := Premio.new()
	premio.comida = 12
	premio.ouro = 10
	e.receber_antecipacao(premio)
	assert_eq(e.comida, 129)
	assert_eq(e.ouro, 121)
	assert_eq(r.comida_por_tempo, 2)
	assert_eq(r.ouro_por_tempo, 3)
	assert_eq(r.comida_por_abate, 15)
	assert_eq(r.ouro_por_abate, 8)
	assert_eq(r.abates, 1)
	assert_eq(r.comida_por_antecipacao, 12)
	assert_eq(r.ouro_por_antecipacao, 10)


func test_receber_retorno_conta_no_registro() -> void:
	var r := Registro.new(1)
	var e := Economia.new(100, 100, r)
	e.receber_retorno(11)
	e.receber_retorno(-3)
	assert_eq(e.comida, 111)
	assert_eq(e.ouro, 100)
	assert_eq(r.comida_por_retorno, 11)


func test_receber_por_fonte_ignora_negativo_no_saldo_e_no_registro() -> void:
	var r := Registro.new(1)
	var e := Economia.new(100, 100, r)
	e.receber_renda(-2, -3)
	assert_eq(e.comida, 100)
	assert_eq(r.comida_por_tempo, 0)
	assert_eq(r.ouro_por_tempo, 0)


func test_renda_do_passo_so_no_fim_de_cada_segundo() -> void:
	var r := Registro.new(1)
	var e := Economia.new(100, 100, r)
	e.renda_do_passo(0, 1, 1)
	e.renda_do_passo(19, 1, 1)
	assert_eq(e.comida, 100)
	e.renda_do_passo(20, 1, 1)
	assert_eq(e.comida, 101)
	e.renda_do_passo(40, 1, 1)
	assert_eq(e.comida, 102)
	assert_eq(r.comida_por_tempo, 2)


# Quando a renda por tempo entra na partida (GDD §4.2): conta em passos desde o início da
# primeira onda, e o passo que está rodando conta como rodado.

func test_renda_da_partida_antes_da_primeira_onda_nao_entra() -> void:
	var e := Economia.new(100, 100)
	for passo in 100:
		e.renda_da_partida(passo, -1, 2, 1)
	assert_eq(e.comida, 100)
	assert_eq(e.ouro, 100)


func test_renda_da_partida_entra_a_cada_20_passos_desde_a_primeira_onda() -> void:
	var e := Economia.new(100, 100)
	e.renda_da_partida(18, 0, 2, 1)
	assert_eq(e.comida, 100, "passo 18: 19 rodados")
	e.renda_da_partida(19, 0, 2, 1)
	assert_eq(e.comida, 102, "passo 19: 20 rodados")
	assert_eq(e.ouro, 101)
	e.renda_da_partida(39, 0, 2, 1)
	assert_eq(e.comida, 104, "passo 39: 40 rodados")


func test_renda_da_partida_conta_a_partir_do_passo_da_primeira_onda() -> void:
	var e := Economia.new(100, 100)
	e.renda_da_partida(19, 5, 2, 1)
	assert_eq(e.comida, 100, "15 rodados")
	e.renda_da_partida(24, 5, 2, 1)
	assert_eq(e.comida, 102, "20 rodados")
	e.renda_da_partida(4, 5, 2, 1)
	assert_eq(e.comida, 102, "antes da onda")


# N15 (#151): "dá para pagar" num lugar só; quem consulta antes de pagar usa o mesmo que o pagamento.
func test_pode_pagar_ouro_e_o_que_pagar_ouro_aceita() -> void:
	var e := Economia.new(0, 30)
	for quantia in [-1, 0, 29, 30, 31]:
		assert_eq(e.pode_pagar_ouro(quantia), quantia >= 0 and quantia <= 30, "quantia %d" % quantia)
	assert_eq(e.ouro, 30, "consultar não paga")


func test_pode_pagar_comida_e_o_que_pagar_comida_aceita() -> void:
	var e := Economia.new(30, 0)
	for quantia in [-1, 0, 29, 30, 31]:
		assert_eq(e.pode_pagar_comida(quantia), quantia >= 0 and quantia <= 30, "quantia %d" % quantia)
	assert_eq(e.comida, 30, "consultar não paga")


## #277: o Favor paga a volta do herói; como o Ouro, nunca fica negativo.
func test_pagar_favor() -> void:
	var e := Economia.new(0, 0)
	e.favor = 150
	assert_true(e.pode_pagar_favor(150))
	assert_false(e.pode_pagar_favor(151))
	assert_false(e.pagar_favor(151))
	assert_eq(e.favor, 150)
	assert_true(e.pagar_favor(150))
	assert_eq(e.favor, 0)
	assert_false(e.pagar_favor(-1))


func test_a_renda_soma_o_favor_a_cada_segundo() -> void:
	var e := Economia.new(0, 0)
	e.renda_do_passo(Relogio.PASSOS_POR_SEGUNDO, 0, 0, 1)
	e.renda_do_passo(Relogio.PASSOS_POR_SEGUNDO + 1, 0, 0, 1)
	assert_eq(e.favor, 1)
