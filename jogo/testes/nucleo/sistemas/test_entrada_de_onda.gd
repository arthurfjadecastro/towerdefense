extends GutTest
# A ordem das entradas de onda: passo, onda, grupo, k (sem empates).


func _entrada(passo: int, onda: int, grupo: int, k: int) -> EntradaDeOnda:
	var entrada := EntradaDeOnda.new()
	entrada.passo = passo
	entrada.onda = onda
	entrada.grupo = grupo
	entrada.k = k
	return entrada


func test_passo_menor_vem_antes() -> void:
	assert_true(_entrada(1, 5, 5, 5).vem_antes_de(_entrada(2, 1, 1, 1)))
	assert_false(_entrada(2, 1, 1, 1).vem_antes_de(_entrada(1, 5, 5, 5)))


func test_no_mesmo_passo_onda_menor_vem_antes() -> void:
	assert_true(_entrada(3, 1, 5, 5).vem_antes_de(_entrada(3, 2, 1, 1)))
	assert_false(_entrada(3, 2, 1, 1).vem_antes_de(_entrada(3, 1, 5, 5)))


func test_na_mesma_onda_grupo_menor_vem_antes() -> void:
	assert_true(_entrada(3, 2, 0, 5).vem_antes_de(_entrada(3, 2, 1, 1)))
	assert_false(_entrada(3, 2, 1, 1).vem_antes_de(_entrada(3, 2, 0, 5)))


func test_no_mesmo_grupo_k_menor_vem_antes() -> void:
	assert_true(_entrada(3, 2, 1, 0).vem_antes_de(_entrada(3, 2, 1, 1)))
	assert_false(_entrada(3, 2, 1, 1).vem_antes_de(_entrada(3, 2, 1, 0)))


func test_uma_entrada_nao_vem_antes_de_si_mesma() -> void:
	var entrada := _entrada(3, 2, 1, 1)
	assert_false(entrada.vem_antes_de(entrada))
	assert_false(entrada.vem_antes_de(_entrada(3, 2, 1, 1)))
