extends GutTest
# Os blocos de uma onda (#207, decisão #240, opção C): em cada rota, os inimigos da rota entram numa
# fila misturada (cada grupo espalhado por igual) e a fila é cortada em blocos de até
# `tamanho_do_bloco`, de tamanhos parecidos; os blocos da rota entram em intervalos iguais ao longo
# da duração da onda e cada bloco anda na velocidade do inimigo mais lento dele.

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


## Os índices de `fila` em que aparece o grupo `grupo`.
func _posicoes_do_grupo(fila: Array[int], grupo: int) -> Array[int]:
	var posicoes: Array[int] = []
	for p in fila.size():
		if fila[p] == grupo:
			posicoes.append(p)
	return posicoes


# --- A fila misturada ---


func test_a_fila_misturada_do_exemplo() -> void:
	# Grupos de 4 e 2: o grupo pequeno nas posições 1 e 4.
	assert_eq(BlocosDaOnda.fila_misturada([4, 2] as Array[int]), [0, 1, 0, 0, 1, 0] as Array[int])
	# Com blocos de 3, a fila vira dois blocos iguais: 2 do grupo 0 e 1 do grupo 1.
	var onda := _onda([Fabrica.grupo(Fabrica.inimigo(), 4, 0), Fabrica.grupo(Fabrica.inimigo(), 2, 0)])
	var blocos := BlocosDaOnda.calcular(onda, 3, DURACAO)
	assert_eq(Blocos.composicoes(blocos), [[[0, 2], [1, 1]], [[0, 2], [1, 1]]])


func test_a_fila_de_12_e_3_poe_o_pequeno_em_2_7_e_12() -> void:
	var fila := BlocosDaOnda.fila_misturada([12, 3] as Array[int])
	assert_eq(fila.size(), 15)
	assert_eq(_posicoes_do_grupo(fila, 1), [2, 7, 12] as Array[int])


func test_a_fila_de_10_e_10_alterna() -> void:
	var fila := BlocosDaOnda.fila_misturada([10, 10] as Array[int])
	var esperada: Array[int] = []
	for p in 20:
		esperada.append(p % 2)
	assert_eq(fila, esperada)


func test_no_empate_vem_o_grupo_de_menor_indice() -> void:
	assert_eq(BlocosDaOnda.fila_misturada([1, 1, 1] as Array[int]), [0, 1, 2] as Array[int])
	# O grupo maior sai primeiro mesmo sendo o segundo da lista.
	assert_eq(BlocosDaOnda.fila_misturada([1, 4] as Array[int])[0], 1)


func test_a_fila_de_um_grupo_so_e_ele_inteiro() -> void:
	assert_eq(BlocosDaOnda.fila_misturada([3] as Array[int]), [0, 0, 0] as Array[int])
	assert_eq(BlocosDaOnda.fila_misturada([] as Array[int]), [] as Array[int])


# --- Os blocos ---


func test_rota_de_um_tipo_so_continua_igual() -> void:
	# O exemplo do John: 30 inimigos em 75 s saem em 6 blocos de 5, um a cada 12,5 s.
	var inimigo := Fabrica.inimigo(1.0)
	var blocos := BlocosDaOnda.calcular(_onda([Fabrica.grupo(inimigo, 30, 1)]), BLOCO, DURACAO)
	assert_eq(Blocos.quantidades(blocos), [5, 5, 5, 5, 5, 5] as Array[int])
	assert_eq(Blocos.instantes(blocos), [0.0, 12.5, 25.0, 37.5, 50.0, 62.5] as Array[float])
	assert_eq(Blocos.composicoes(blocos), [[[0, 5]], [[0, 5]], [[0, 5]], [[0, 5]], [[0, 5]], [[0, 5]]])
	for j in blocos.size():
		assert_eq(blocos[j].rota, 1)
		assert_eq(blocos[j].partes[0].primeiro_k, 5 * j)
		assert_eq(blocos[j].velocidade, 1.0, "a velocidade do próprio tipo")


func test_tamanhos_parecidos() -> void:
	assert_eq(_blocos_de(12), [4, 4, 4] as Array[int])
	assert_eq(_blocos_de(24), [5, 5, 5, 5, 4] as Array[int])
	assert_eq(_blocos_de(3), [3] as Array[int], "menos que um bloco: um bloco só")
	assert_eq(_blocos_de(5), [5] as Array[int])
	assert_eq(_blocos_de(6), [3, 3] as Array[int])


func test_os_tamanhos_contam_a_rota_inteira() -> void:
	# 12 e 9 na mesma rota: 21 inimigos, 5 blocos (5, 4, 4, 4, 4) a cada 15 s.
	var onda := _onda([Fabrica.grupo(Fabrica.inimigo(), 12, 1), Fabrica.grupo(Fabrica.inimigo(), 9, 1)])
	var blocos := BlocosDaOnda.calcular(onda, BLOCO, DURACAO)
	assert_eq(Blocos.quantidades(blocos), [5, 4, 4, 4, 4] as Array[int])
	assert_eq(Blocos.instantes(blocos), [0.0, 15.0, 30.0, 45.0, 60.0] as Array[float])


func test_dois_grupos_do_mesmo_tamanho_se_misturam_meio_a_meio() -> void:
	var onda := _onda([Fabrica.grupo(Fabrica.inimigo(), 10, 0), Fabrica.grupo(Fabrica.inimigo(), 10, 0)])
	var blocos := BlocosDaOnda.calcular(onda, BLOCO, DURACAO)
	assert_eq(Blocos.quantidades(blocos), [5, 5, 5, 5] as Array[int])
	var do_0 := Blocos.do_grupo_por_bloco(blocos, 0)
	var do_1 := Blocos.do_grupo_por_bloco(blocos, 1)
	for j in blocos.size():
		assert_between(do_0[j], 2, 3, "bloco %d, grupo 0" % j)
		assert_between(do_1[j], 2, 3, "bloco %d, grupo 1" % j)
	assert_eq(do_0.reduce(func(a: int, b: int) -> int: return a + b, 0), 10)
	assert_eq(do_1.reduce(func(a: int, b: int) -> int: return a + b, 0), 10)


func test_o_grupo_pequeno_fica_espalhado() -> void:
	# 12 e 3: 3 blocos de 5, cada um com exatamente 1 do grupo pequeno (nada de todos no último).
	var onda := _onda([Fabrica.grupo(Fabrica.inimigo(), 12, 2), Fabrica.grupo(Fabrica.inimigo(), 3, 2)])
	var blocos := BlocosDaOnda.calcular(onda, BLOCO, DURACAO)
	assert_eq(Blocos.quantidades(blocos), [5, 5, 5] as Array[int])
	assert_eq(Blocos.do_grupo_por_bloco(blocos, 1), [1, 1, 1] as Array[int])
	assert_eq(Blocos.composicoes(blocos), [[[0, 4], [1, 1]], [[0, 4], [1, 1]], [[0, 4], [1, 1]]])


func test_dentro_do_bloco_as_partes_seguem_a_ordem_da_lista() -> void:
	# A fila começa pelo grupo 1 (o maior), mas as partes do bloco vêm na ordem da lista.
	var onda := _onda([Fabrica.grupo(Fabrica.inimigo(), 1, 0), Fabrica.grupo(Fabrica.inimigo(), 4, 0)])
	var blocos := BlocosDaOnda.calcular(onda, BLOCO, DURACAO)
	assert_eq(Blocos.composicoes(blocos), [[[0, 1], [1, 4]]])


func test_a_numeracao_k_continua_de_um_bloco_para_o_outro() -> void:
	# 12 e 3 (4 + 1 por bloco): o grupo 0 começa em 0, 4 e 8; o grupo 1 em 0, 1 e 2.
	var onda := _onda([Fabrica.grupo(Fabrica.inimigo(), 12, 0), Fabrica.grupo(Fabrica.inimigo(), 3, 0)])
	var primeiros: Array = []
	for bloco in BlocosDaOnda.calcular(onda, BLOCO, DURACAO):
		var do_bloco: Array = []
		for parte in bloco.partes:
			do_bloco.append(parte.primeiro_k)
		primeiros.append(do_bloco)
	assert_eq(primeiros, [[0, 0], [4, 1], [8, 2]])


func test_grupos_de_rotas_diferentes_nao_se_misturam() -> void:
	var onda := _onda([Fabrica.grupo(Fabrica.inimigo(), 5, 0), Fabrica.grupo(Fabrica.inimigo(), 5, 2)])
	var blocos := BlocosDaOnda.calcular(onda, BLOCO, DURACAO)
	assert_eq(Blocos.composicoes(Blocos.da_rota(blocos, 0)), [[[0, 5]]])
	assert_eq(Blocos.composicoes(Blocos.da_rota(blocos, 2)), [[[1, 5]]])


func test_cada_rota_tem_o_seu_ritmo() -> void:
	var onda := _onda([Fabrica.grupo(Fabrica.inimigo(), 24, 0), Fabrica.grupo(Fabrica.inimigo(), 15, 2)])
	var blocos := BlocosDaOnda.calcular(onda, BLOCO, DURACAO)
	assert_eq(Blocos.instantes(Blocos.da_rota(blocos, 0)), [0.0, 15.0, 30.0, 45.0, 60.0] as Array[float])
	assert_eq(Blocos.instantes(Blocos.da_rota(blocos, 2)), [0.0, 25.0, 50.0] as Array[float])


# Mudou no #207 (decisão #240, opção C): os dois grupos da rota 2 se misturam, antes um bloco de
# cada grupo (instantes 0 e 37,5, grupos 0 e 2), depois dois blocos mistos (instantes 0 e 37,5).
func test_no_mesmo_instante_a_rota_menor_vem_antes() -> void:
	# A lista tem a rota 2 primeiro; no instante 0 os blocos saem por rota.
	var onda := _onda([Fabrica.grupo(Fabrica.inimigo(), 5, 2), Fabrica.grupo(Fabrica.inimigo(), 5, 0), Fabrica.grupo(Fabrica.inimigo(), 5, 2)])
	var blocos := BlocosDaOnda.calcular(onda, BLOCO, DURACAO)
	var ordem: Array = []
	for bloco in blocos:
		ordem.append([bloco.instante, bloco.rota])
	assert_eq(ordem, [[0.0, 0], [0.0, 2], [37.5, 2]])
	assert_eq(Blocos.composicoes(blocos), [[[1, 5]], [[0, 3], [2, 2]], [[0, 2], [2, 3]]])


func test_com_duracao_zero_os_blocos_da_rota_ficam_na_ordem() -> void:
	# Todos no instante 0: o desempate é a ordem dos blocos na rota (o sort do Godot não é estável).
	var onda := _onda([Fabrica.grupo(Fabrica.inimigo(), 24, 0)])
	var blocos := BlocosDaOnda.calcular(onda, BLOCO, 0.0)
	assert_eq(Blocos.quantidades(blocos), [5, 5, 5, 5, 4] as Array[int])
	var primeiros: Array[int] = []
	for bloco in blocos:
		primeiros.append(bloco.partes[0].primeiro_k)
	assert_eq(primeiros, [0, 5, 10, 15, 20] as Array[int])


func test_grupo_sem_inimigos_nao_vira_parte() -> void:
	var onda := _onda([Fabrica.grupo(Fabrica.inimigo(), 0, 0), Fabrica.grupo(Fabrica.inimigo(), 4, 0)])
	var blocos := BlocosDaOnda.calcular(onda, BLOCO, DURACAO)
	assert_eq(Blocos.composicoes(blocos), [[[1, 4]]])


# --- A velocidade do bloco ---


func test_a_velocidade_do_bloco_e_a_do_mais_lento() -> void:
	var infantaria := Fabrica.inimigo(1.0)
	var cavalaria := Fabrica.inimigo(1.5)
	# Rota 0: infantaria e cavalaria no mesmo bloco. Rota 1: só cavalaria.
	var onda := _onda([Fabrica.grupo(infantaria, 2, 0), Fabrica.grupo(cavalaria, 3, 0), Fabrica.grupo(cavalaria, 4, 1)])
	var blocos := BlocosDaOnda.calcular(onda, BLOCO, DURACAO)
	assert_eq(Blocos.velocidades(Blocos.da_rota(blocos, 0)), [1.0] as Array[float], "o bloco misturado")
	assert_eq(Blocos.velocidades(Blocos.da_rota(blocos, 1)), [1.5] as Array[float], "o bloco só de cavalaria")


func test_bloco_sem_o_lento_anda_mais_rapido() -> void:
	# 8 cavalarias e 2 infantarias: 2 blocos de 5, cada um com 1 infantaria; os dois a 1,0.
	# 9 cavalarias e 1 infantaria: a infantaria cai na posição 5 da fila (no empate da posição 4 vem
	# a cavalaria, de menor índice), no 2º bloco; só ele anda a 1,0, o 1º anda a 1,5.
	var infantaria := Fabrica.inimigo(1.0)
	var cavalaria := Fabrica.inimigo(1.5)
	var com_duas := BlocosDaOnda.calcular(_onda([Fabrica.grupo(cavalaria, 8, 0), Fabrica.grupo(infantaria, 2, 0)]), BLOCO, DURACAO)
	assert_eq(Blocos.do_grupo_por_bloco(com_duas, 1), [1, 1] as Array[int])
	assert_eq(Blocos.velocidades(com_duas), [1.0, 1.0] as Array[float])
	assert_eq(BlocosDaOnda.fila_misturada([9, 1] as Array[int]), [0, 0, 0, 0, 0, 1, 0, 0, 0, 0] as Array[int])
	var com_uma := BlocosDaOnda.calcular(_onda([Fabrica.grupo(cavalaria, 9, 0), Fabrica.grupo(infantaria, 1, 0)]), BLOCO, DURACAO)
	assert_eq(Blocos.do_grupo_por_bloco(com_uma, 1), [0, 1] as Array[int])
	assert_eq(Blocos.velocidades(com_uma), [1.5, 1.0] as Array[float])


# --- Com as ondas da praia ---


func test_a_soma_por_grupo_e_preservada() -> void:
	var fase := Catalogo.fase(&"praia_de_troia")
	for n in fase.ondas.size():
		var onda := fase.ondas[n]
		var soma := {}
		for bloco in BlocosDaOnda.calcular(onda, fase.tamanho_do_bloco, fase.espera_entre_ondas):
			for parte in bloco.partes:
				assert_eq(onda.grupos[parte.grupo].rota, bloco.rota, "onda %d: a parte é da rota do bloco" % (n + 1))
				soma[parte.grupo] = soma.get(parte.grupo, 0) + parte.quantidade
		for g in onda.grupos.size():
			assert_eq(soma.get(g, 0), onda.grupos[g].quantidade, "onda %d, grupo %d" % [n + 1, g])


func test_nenhum_bloco_passa_do_tamanho() -> void:
	var fase := Catalogo.fase(&"praia_de_troia")
	for n in fase.ondas.size():
		for bloco in BlocosDaOnda.calcular(fase.ondas[n], fase.tamanho_do_bloco, fase.espera_entre_ondas):
			assert_between(bloco.quantidade(), 1, fase.tamanho_do_bloco, "onda %d" % (n + 1))
			assert_between(bloco.instante, 0.0, fase.espera_entre_ondas - 0.001, "onda %d" % (n + 1))
			for parte in bloco.partes:
				assert_gt(parte.quantidade, 0, "onda %d: parte vazia" % (n + 1))


func test_a_numeracao_k_de_cada_grupo_nao_tem_buraco_nem_repeticao() -> void:
	var fase := Catalogo.fase(&"praia_de_troia")
	for n in fase.ondas.size():
		var onda := fase.ondas[n]
		# Para cada grupo, os k dos blocos na ordem em que entram: 0, 1, 2, … até quantidade − 1.
		var ks := {}
		for bloco in BlocosDaOnda.calcular(onda, fase.tamanho_do_bloco, fase.espera_entre_ondas):
			for parte in bloco.partes:
				if not ks.has(parte.grupo):
					ks[parte.grupo] = [] as Array[int]
				for k in range(parte.primeiro_k, parte.primeiro_k + parte.quantidade):
					ks[parte.grupo].append(k)
		for g in onda.grupos.size():
			var esperados: Array[int] = []
			for k in onda.grupos[g].quantidade:
				esperados.append(k)
			assert_eq(ks.get(g, [] as Array[int]), esperados, "onda %d, grupo %d" % [n + 1, g])


func test_os_blocos_da_praia_levam_cada_grupo_na_proporcao_da_rota() -> void:
	# Em cada bloco, cada grupo da rota vem com a parte dele arredondada para baixo ou para cima:
	# `quantidade × tamanho_do_bloco / total_da_rota`. Conta inteira: |vem × total − quantidade ×
	# tamanho| < total.
	var fase := Catalogo.fase(&"praia_de_troia")
	for n in fase.ondas.size():
		var onda := fase.ondas[n]
		var blocos := BlocosDaOnda.calcular(onda, fase.tamanho_do_bloco, fase.espera_entre_ondas)
		for g in onda.grupos.size():
			var da_rota := Blocos.da_rota(blocos, onda.grupos[g].rota)
			var total := 0
			for bloco in da_rota:
				total += bloco.quantidade()
			var por_bloco := Blocos.do_grupo_por_bloco(da_rota, g)
			for j in da_rota.size():
				var desvio := absi(por_bloco[j] * total - onda.grupos[g].quantidade * da_rota[j].quantidade())
				assert_lt(desvio, total, "onda %d, grupo %d, bloco %d: %s" % [n + 1, g, j, por_bloco])
