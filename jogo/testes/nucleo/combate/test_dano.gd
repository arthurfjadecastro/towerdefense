extends GutTest
# GDD §11.6: dano = ataque × 100 ÷ (100 + defesa), dano mínimo 1, sem arredondar.


func test_defesa_zero_nao_corta_o_dano() -> void:
	assert_almost_eq(Dano.por_golpe(20.0, 0.0), 20.0, 0.0001)


func test_defesa_100_corta_o_dano_pela_metade() -> void:
	assert_almost_eq(Dano.por_golpe(20.0, 100.0), 10.0, 0.0001)


func test_caso_base_da_tabela_de_status() -> void:
	# Infantaria (ataque 20) no fraco de infantaria de nível 1 (defesa 10).
	assert_almost_eq(Dano.por_golpe(20.0, 10.0), 18.1818, 0.0001)


func test_dano_nunca_fica_abaixo_de_1() -> void:
	assert_almost_eq(Dano.por_golpe(1.0, 200.0), 1.0, 0.0001)
	assert_almost_eq(Dano.por_golpe(0.0, 0.0), 1.0, 0.0001)


## #209: ataques com decimal (12,6 do arqueiro) entram na conta sem arredondar, e o mínimo de 1 vale
## também para eles.
func test_ataque_com_decimal_sem_arredondar_e_com_minimo_1() -> void:
	assert_almost_eq(Dano.por_golpe(12.6, 10.0), 11.4545, 0.0001)
	assert_almost_eq(Dano.por_golpe(0.6, 100.0), 1.0, 0.0001)


func test_defesa_nunca_zera_o_dano() -> void:
	assert_gt(Dano.por_golpe(100.0, 200.0), 1.0)


func test_golpes_para_matar_arredonda_para_cima() -> void:
	assert_eq(Dano.golpes_para_matar(100.0, 18.1818), 6)
	assert_eq(Dano.golpes_para_matar(100.0, 30.0), 4)


func test_golpes_para_matar_com_divisao_exata() -> void:
	assert_eq(Dano.golpes_para_matar(100.0, 20.0), 5)
	assert_eq(Dano.golpes_para_matar(200.0, 10.0), 20)


func test_um_golpe_basta_quando_o_dano_cobre_a_vida() -> void:
	assert_eq(Dano.golpes_para_matar(5.0, 18.0), 1)
