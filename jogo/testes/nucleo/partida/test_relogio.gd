extends GutTest
# Relógio da partida: passos fixos de 0,05 s, pausa de menu, pausa tática e 2x (GDD §3.2, §17).

var r: Relogio


func before_each() -> void:
	r = Relogio.new()


func _rodar_quadros(quadros: int, delta: float) -> int:
	var total := 0
	for _i in quadros:
		total += r.consumir(delta)
	return total


func test_comeca_parado_no_passo_zero_em_1x_e_sem_pausa() -> void:
	assert_eq(r.passo, 0)
	assert_eq(r.velocidade, 1)
	assert_eq(r.pausa, Relogio.Pausa.NENHUMA)
	assert_true(r.aceita_comandos())


func test_vinte_passos_por_segundo() -> void:
	assert_eq(Relogio.PASSOS_POR_SEGUNDO, 20)
	assert_almost_eq(Relogio.DURACAO_DO_PASSO, 0.05, 0.000001)
	assert_eq(_rodar_quadros(20, 0.05), 20)


func test_quadro_menor_que_um_passo_acumula() -> void:
	assert_eq(r.consumir(0.04), 0)
	assert_eq(r.consumir(0.04), 1)
	assert_eq(r.consumir(0.04), 1)


func test_um_segundo_a_60_quadros_da_20_passos() -> void:
	assert_eq(_rodar_quadros(60, 1.0 / 60.0), 20)


func test_em_2x_o_tempo_de_partida_corre_o_dobro() -> void:
	assert_true(r.definir_velocidade(2))
	assert_eq(_rodar_quadros(60, 1.0 / 60.0), 40)


func test_velocidade_fora_de_1_e_2_e_recusada() -> void:
	assert_false(r.definir_velocidade(3))
	assert_false(r.definir_velocidade(0))
	assert_eq(r.velocidade, 1)
	r.definir_velocidade(2)
	assert_false(r.definir_velocidade(-1))
	assert_eq(r.velocidade, 2)


func test_quadro_enorme_tem_teto() -> void:
	# A aba voltou do fundo depois de 30 s: a partida não dispara para recuperar.
	assert_eq(r.consumir(30.0), Relogio.MAXIMO_DE_PASSOS_POR_QUADRO)
	assert_eq(r.consumir(0.05), 1, "o tempo que passou do teto é descartado")


func test_teto_em_2x_e_o_dobro() -> void:
	r.definir_velocidade(2)
	assert_eq(r.consumir(30.0), 2 * Relogio.MAXIMO_DE_PASSOS_POR_QUADRO)
	assert_eq(r.consumir(0.05), 2, "a sobra do teto é descartada; 0,05 s em 2x são 2 passos")


func test_limite_exato_do_teto_em_2x() -> void:
	r.definir_velocidade(2)
	assert_eq(r.consumir(0.4), 16)
	assert_eq(r.consumir(0.05), 2)
	var outro := Relogio.new()
	outro.definir_velocidade(2)
	assert_eq(outro.consumir(0.45), 16)
	assert_eq(outro.consumir(0.05), 2, "a sobra foi descartada")


func test_quadro_lento_em_2x_roda_o_dobro_do_1x() -> void:
	assert_eq(r.consumir(0.3), 6)
	var rapido := Relogio.new()
	rapido.definir_velocidade(2)
	assert_eq(rapido.consumir(0.3), 12)


func test_tempo_negativo_ou_zero_nao_anda() -> void:
	assert_eq(r.consumir(0.0), 0)
	assert_eq(r.consumir(-1.0), 0)
	assert_eq(r.consumir(0.05), 1)


func test_pausa_tatica_congela_e_recusa_comandos() -> void:
	r.pausar_tatica()
	assert_eq(r.pausa, Relogio.Pausa.TATICA)
	assert_false(r.aceita_comandos())
	assert_eq(_rodar_quadros(60, 1.0 / 60.0), 0)


func test_pausa_de_menu_congela_e_recusa_comandos() -> void:
	r.pausar_menu()
	assert_eq(r.pausa, Relogio.Pausa.MENU)
	assert_false(r.aceita_comandos())
	assert_eq(_rodar_quadros(60, 1.0 / 60.0), 0)


func test_tempo_em_pausa_nao_e_cobrado_depois() -> void:
	r.consumir(0.04)
	r.pausar_tatica()
	_rodar_quadros(600, 1.0 / 60.0)
	r.retomar()
	assert_eq(r.consumir(0.04), 1, "só a sobra de antes da pausa conta")
	assert_eq(r.consumir(0.01), 0)


func test_retomar_volta_a_andar_e_aceitar_comandos() -> void:
	r.pausar_tatica()
	r.retomar()
	assert_eq(r.pausa, Relogio.Pausa.NENHUMA)
	assert_true(r.aceita_comandos())
	assert_eq(_rodar_quadros(20, 0.05), 20)


func test_fechar_o_menu_aberto_sobre_a_pausa_tatica_volta_para_ela() -> void:
	r.pausar_tatica()
	r.pausar_menu()
	assert_eq(r.pausa, Relogio.Pausa.MENU)
	r.retomar()
	assert_eq(r.pausa, Relogio.Pausa.TATICA)
	r.retomar()
	assert_eq(r.pausa, Relogio.Pausa.NENHUMA)


func test_abrir_o_menu_duas_vezes_nao_perde_a_pausa_tatica() -> void:
	r.pausar_tatica()
	r.pausar_menu()
	r.pausar_menu()
	r.retomar()
	assert_eq(r.pausa, Relogio.Pausa.TATICA)


func test_pausa_tatica_pedida_com_o_menu_aberto_nao_fecha_o_menu() -> void:
	r.pausar_menu()
	r.pausar_tatica()
	assert_eq(r.pausa, Relogio.Pausa.MENU)
	r.retomar()
	assert_eq(r.pausa, Relogio.Pausa.NENHUMA)


func test_retomar_sem_pausa_nao_muda_nada() -> void:
	r.retomar()
	assert_eq(r.pausa, Relogio.Pausa.NENHUMA)


func test_velocidade_pode_mudar_em_pausa_e_vale_ao_retomar() -> void:
	r.pausar_tatica()
	assert_true(r.definir_velocidade(2))
	r.retomar()
	assert_eq(_rodar_quadros(60, 1.0 / 60.0), 40)


func test_contar_passo_avanca_o_tempo_de_partida() -> void:
	for _i in 40:
		r.contar_passo()
	assert_eq(r.passo, 40)
	assert_almost_eq(r.segundos(), 2.0, 0.000001)


func test_segundos_em_passos_arredonda_para_o_passo_mais_proximo() -> void:
	assert_eq(Relogio.passos_de(75.0), 1500)
	assert_eq(Relogio.passos_de(1.0), 20)
	assert_eq(Relogio.passos_de(1.2), 24)
	assert_eq(Relogio.passos_de(0.15), 3)
	assert_eq(Relogio.passos_de(0.0), 0)


func test_mesma_sequencia_de_quadros_da_o_mesmo_numero_de_passos() -> void:
	var quadros: Array[float] = [0.016, 0.017, 0.033, 0.05, 0.008, 0.1, 0.016, 0.2, 0.049, 0.051]
	var a := Relogio.new()
	var b := Relogio.new()
	var passos_a: Array[int] = []
	var passos_b: Array[int] = []
	for _volta in 30:
		for q in quadros:
			passos_a.append(a.consumir(q))
			passos_b.append(b.consumir(q))
	assert_eq(passos_a, passos_b)


func test_fracao_do_passo_e_a_sobra_dividida_pela_duracao() -> void:
	assert_almost_eq(r.fracao_do_passo(), 0.0, 0.000001)
	r.consumir(0.04)
	assert_almost_eq(r.fracao_do_passo(), 0.8, 0.0001)


func test_fracao_do_passo_zera_quando_o_quadro_fecha_um_passo_exato() -> void:
	r.consumir(0.05)
	assert_almost_eq(r.fracao_do_passo(), 0.0, 0.0001)


func test_fracao_do_passo_guarda_o_que_sobrou_depois_de_rodar_passos() -> void:
	r.consumir(0.075)
	assert_almost_eq(r.fracao_do_passo(), 0.5, 0.0001)


func test_fracao_do_passo_nao_muda_em_pausa() -> void:
	r.consumir(0.04)
	r.pausar_tatica()
	r.consumir(0.1)
	assert_almost_eq(r.fracao_do_passo(), 0.8, 0.0001)
