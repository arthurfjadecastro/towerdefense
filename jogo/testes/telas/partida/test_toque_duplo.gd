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
