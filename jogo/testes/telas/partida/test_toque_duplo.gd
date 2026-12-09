extends GutTest


func test_primeiro_toque_nao_e_duplo() -> void:
	var toque := ToqueDuplo.new()
	assert_false(toque.tocar(0, 1000))


func test_segundo_toque_no_mesmo_alvo_dentro_da_janela_e_duplo() -> void:
	var toque := ToqueDuplo.new()
	toque.tocar(0, 1000)
	assert_true(toque.tocar(0, 1300))


func test_segundo_toque_fora_da_janela_vira_o_primeiro_de_uma_nova_contagem() -> void:
	var toque := ToqueDuplo.new()
	toque.tocar(0, 1000)
	assert_false(toque.tocar(0, 1401))
	assert_true(toque.tocar(0, 1501))


func test_segundo_toque_em_outro_alvo_nao_e_duplo() -> void:
	var toque := ToqueDuplo.new()
	toque.tocar(0, 1000)
	assert_false(toque.tocar(1, 1100))


func test_depois_de_um_toque_duplo_o_terceiro_comeca_de_novo() -> void:
	var toque := ToqueDuplo.new()
	toque.tocar(0, 1000)
	assert_true(toque.tocar(0, 1100))
	assert_false(toque.tocar(0, 1150))
	assert_true(toque.tocar(0, 1250))


func test_o_limite_da_janela_e_400_ms() -> void:
	var toque := ToqueDuplo.new()
	toque.tocar(0, 1000)
	assert_true(toque.tocar(0, 1400), "400 ms vale")
	toque.tocar(0, 5000)
	assert_false(toque.tocar(0, 5401), "401 ms não vale")


func test_depois_de_um_duplo_aceito_o_duplo_fica_travado() -> void:
	var toque := ToqueDuplo.new()
	toque.tocar(0, 1000)
	assert_true(toque.tocar(0, 1200))
	toque.registrar_aceito(1200)
	assert_false(toque.tocar(0, 1300))
	assert_false(toque.tocar(0, 1500))
	assert_false(toque.tocar(0, 2100), "ainda travado: o tempo da trava é a partir do aceito")


func test_passada_a_trava_o_duplo_volta_a_valer() -> void:
	var toque := ToqueDuplo.new()
	toque.tocar(0, 1000)
	toque.tocar(0, 1200)
	toque.registrar_aceito(1200)
	assert_eq(ToqueDuplo.TRAVA_DEPOIS_DE_ACEITO_MS, 1000)
	assert_false(toque.tocar(0, 2300))
	assert_true(toque.tocar(0, 2500))


func test_reiniciar_esquece_o_toque_pendente_mas_nao_a_trava() -> void:
	var toque := ToqueDuplo.new()
	toque.tocar(0, 1000)
	toque.reiniciar()
	assert_false(toque.tocar(0, 1100))
	toque.registrar_aceito(1100)
	toque.reiniciar()
	assert_false(toque.tocar(0, 1200))
	assert_false(toque.tocar(0, 1300), "a trava continua depois de reiniciar")
