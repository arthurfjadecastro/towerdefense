extends GutTest
# A ordem das entradas de onda: passo, onda, bloco, grupo, k (sem empates).
# Mudou no #207 (decisão #240, opção C): o bloco entra na ordem, entre a onda e o grupo, para as
# entradas de um bloco misturado virem seguidas; antes passo, onda, grupo, k.


func _entrada(passo: int, onda: int, grupo: int, k: int, bloco: int = 0) -> EntradaDeOnda:
	var entrada := EntradaDeOnda.new()
	entrada.passo = passo
	entrada.onda = onda
	entrada.bloco = bloco
	entrada.grupo = grupo
	entrada.k = k
	return entrada


func test_passo_menor_vem_antes() -> void:
	assert_true(_entrada(1, 5, 5, 5).vem_antes_de(_entrada(2, 1, 1, 1)))
	assert_false(_entrada(2, 1, 1, 1).vem_antes_de(_entrada(1, 5, 5, 5)))


func test_no_mesmo_passo_onda_menor_vem_antes() -> void:
	assert_true(_entrada(3, 1, 5, 5).vem_antes_de(_entrada(3, 2, 1, 1)))
	assert_false(_entrada(3, 2, 1, 1).vem_antes_de(_entrada(3, 1, 5, 5)))


func test_na_mesma_onda_o_bloco_anterior_vem_antes_mesmo_com_grupo_maior() -> void:
	assert_true(_entrada(3, 2, 5, 5, 0).vem_antes_de(_entrada(3, 2, 0, 0, 1)))
	assert_false(_entrada(3, 2, 0, 0, 1).vem_antes_de(_entrada(3, 2, 5, 5, 0)))


func test_no_mesmo_passo_a_onda_vem_antes_do_bloco() -> void:
	assert_true(_entrada(3, 1, 0, 0, 4).vem_antes_de(_entrada(3, 2, 0, 0, 0)))


func test_no_mesmo_bloco_grupo_menor_vem_antes() -> void:
	assert_true(_entrada(3, 2, 0, 5).vem_antes_de(_entrada(3, 2, 1, 1)))
	assert_false(_entrada(3, 2, 1, 1).vem_antes_de(_entrada(3, 2, 0, 5)))


func test_no_mesmo_grupo_k_menor_vem_antes() -> void:
	assert_true(_entrada(3, 2, 1, 0).vem_antes_de(_entrada(3, 2, 1, 1)))
	assert_false(_entrada(3, 2, 1, 1).vem_antes_de(_entrada(3, 2, 1, 0)))


func test_uma_entrada_nao_vem_antes_de_si_mesma() -> void:
	var entrada := _entrada(3, 2, 1, 1)
	assert_false(entrada.vem_antes_de(entrada))
	assert_false(entrada.vem_antes_de(_entrada(3, 2, 1, 1)))
