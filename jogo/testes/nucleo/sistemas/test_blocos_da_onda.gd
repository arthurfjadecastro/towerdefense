extends GutTest
# Os blocos de uma onda (#207): em cada rota, cada grupo vira blocos de até `tamanho_do_bloco`
# inimigos iguais, de tamanhos parecidos, e os blocos da rota entram em intervalos iguais ao longo
# da duração da onda, na ordem dos grupos da lista.

const Fabrica := preload("res://testes/apoio/fabrica.gd")
const Blocos := preload("res://testes/apoio/blocos.gd")

const BLOCO := 5
const DURACAO := 75.0


func _onda(grupos: Array[FichaGrupoDeOnda]) -> FichaOnda:
	return Fabrica.onda(grupos)


## As quantidades dos blocos de um grupo sozinho numa rota.
func _blocos_de(quantidade: int) -> Array[int]:
	var onda := _onda([Fabrica.grupo(Fabrica.inimigo(), quantidade, 0)])
	return Blocos.quantidades(BlocosDaOnda.calcular(onda, BLOCO, DURACAO))


func test_o_exemplo_do_john() -> void:
	# 30 inimigos em 75 s saem em 6 blocos de 5, um a cada 12,5 s.
	var blocos := BlocosDaOnda.calcular(_onda([Fabrica.grupo(Fabrica.inimigo(), 30, 1)]), BLOCO, DURACAO)
	assert_eq(Blocos.quantidades(blocos), [5, 5, 5, 5, 5, 5] as Array[int])
	assert_eq(Blocos.instantes(blocos), [0.0, 12.5, 25.0, 37.5, 50.0, 62.5] as Array[float])
	for bloco in blocos:
		assert_eq(bloco.rota, 1)
		assert_eq(bloco.grupo, 0)


func test_tamanhos_parecidos() -> void:
	assert_eq(_blocos_de(12), [4, 4, 4] as Array[int])
	assert_eq(_blocos_de(24), [5, 5, 5, 5, 4] as Array[int])
	assert_eq(_blocos_de(3), [3] as Array[int], "menos que um bloco: um bloco só")
	assert_eq(_blocos_de(5), [5] as Array[int])
	assert_eq(_blocos_de(6), [3, 3] as Array[int])


func test_cada_rota_tem_o_seu_ritmo() -> void:
	var onda := _onda([Fabrica.grupo(Fabrica.inimigo(), 24, 0), Fabrica.grupo(Fabrica.inimigo(), 15, 2)])
	var blocos := BlocosDaOnda.calcular(onda, BLOCO, DURACAO)
	assert_eq(Blocos.instantes(Blocos.da_rota(blocos, 0)), [0.0, 15.0, 30.0, 45.0, 60.0] as Array[float])
	assert_eq(Blocos.instantes(Blocos.da_rota(blocos, 2)), [0.0, 25.0, 50.0] as Array[float])


func test_grupos_da_mesma_rota_saem_na_ordem_da_lista() -> void:
	var primeiro := Fabrica.inimigo()
	var segundo := Fabrica.inimigo()
	var onda := _onda([Fabrica.grupo(primeiro, 12, 1), Fabrica.grupo(segundo, 9, 1)])
	var blocos := BlocosDaOnda.calcular(onda, BLOCO, DURACAO)
	assert_eq(Blocos.quantidades(blocos), [4, 4, 4, 5, 4] as Array[int])
	assert_eq(Blocos.instantes(blocos), [0.0, 15.0, 30.0, 45.0, 60.0] as Array[float])
	assert_eq(Blocos.grupos(blocos), [0, 0, 0, 1, 1] as Array[int])


func test_o_primeiro_k_de_cada_bloco_segue_a_posicao_no_grupo() -> void:
	# Grupo 0 com 12 (4, 4, 4) e grupo 1 com 9 (5, 4) na mesma rota: k recomeça em cada grupo.
	var onda := _onda([Fabrica.grupo(Fabrica.inimigo(), 12, 1), Fabrica.grupo(Fabrica.inimigo(), 9, 1)])
	var blocos := BlocosDaOnda.calcular(onda, BLOCO, DURACAO)
	assert_eq(Blocos.primeiros_k(blocos), [0, 4, 8, 0, 5] as Array[int])


func test_no_mesmo_instante_a_rota_menor_vem_antes() -> void:
	# A lista tem a rota 2 primeiro; no instante 0 os blocos saem por rota e depois por grupo.
	var onda := _onda([Fabrica.grupo(Fabrica.inimigo(), 5, 2), Fabrica.grupo(Fabrica.inimigo(), 5, 0), Fabrica.grupo(Fabrica.inimigo(), 5, 2)])
	var blocos := BlocosDaOnda.calcular(onda, BLOCO, DURACAO)
	var ordem: Array = []
	for bloco in blocos:
		ordem.append([bloco.instante, bloco.rota, bloco.grupo])
	assert_eq(ordem, [[0.0, 0, 1], [0.0, 2, 0], [37.5, 2, 2]])


func test_com_duracao_zero_os_blocos_do_grupo_ficam_na_ordem() -> void:
	# Todos no instante 0: o desempate é a ordem dos blocos na rota (o sort do Godot não é estável).
	var onda := _onda([Fabrica.grupo(Fabrica.inimigo(), 24, 0)])
	var blocos := BlocosDaOnda.calcular(onda, BLOCO, 0.0)
	assert_eq(Blocos.quantidades(blocos), [5, 5, 5, 5, 4] as Array[int])
	assert_eq(Blocos.primeiros_k(blocos), [0, 5, 10, 15, 20] as Array[int])


func test_grupo_sem_inimigos_nao_vira_bloco() -> void:
	var onda := _onda([Fabrica.grupo(Fabrica.inimigo(), 0, 0), Fabrica.grupo(Fabrica.inimigo(), 4, 0)])
	var blocos := BlocosDaOnda.calcular(onda, BLOCO, DURACAO)
	assert_eq(Blocos.quantidades(blocos), [4] as Array[int])
	assert_eq(blocos[0].grupo, 1)


func test_a_soma_dos_blocos_e_a_quantidade_do_grupo() -> void:
	var fase := Catalogo.fase(&"praia_de_troia")
	for n in fase.ondas.size():
		var onda := fase.ondas[n]
		var soma := {}
		for bloco in BlocosDaOnda.calcular(onda, fase.tamanho_do_bloco, fase.espera_entre_ondas):
			soma[bloco.grupo] = soma.get(bloco.grupo, 0) + bloco.quantidade
		for g in onda.grupos.size():
			assert_eq(soma.get(g, 0), onda.grupos[g].quantidade, "onda %d, grupo %d" % [n + 1, g])


func test_nenhum_bloco_passa_do_tamanho() -> void:
	var fase := Catalogo.fase(&"praia_de_troia")
	for n in fase.ondas.size():
		for bloco in BlocosDaOnda.calcular(fase.ondas[n], fase.tamanho_do_bloco, fase.espera_entre_ondas):
			assert_between(bloco.quantidade, 1, fase.tamanho_do_bloco, "onda %d" % (n + 1))
			assert_between(bloco.instante, 0.0, fase.espera_entre_ondas - 0.001, "onda %d" % (n + 1))
