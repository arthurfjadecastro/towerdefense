extends GutTest

# Mudou em 26/12/2026, pedido do John: antes as rotas eram A, B e C; depois, esquerda, meio e direita. E o painel
# da onda mostra a imagem de cada inimigo: antes o resumo era um texto por rota; depois, a ficha e a quantidade.

const Fabrica := preload("res://testes/apoio/fabrica.gd")


func _onda_de_teste() -> FichaOnda:
	var grupos: Array[FichaGrupoDeOnda] = [
		Fabrica.grupo(Fabrica.inimigo(), 3, 1),
		Fabrica.grupo(Fabrica.inimigo(), 2, 1),
		Fabrica.grupo(Fabrica.inimigo(), 4, 0),
	]
	return Fabrica.onda(grupos)


func test_rotas_usadas_em_ordem_crescente_sem_repetir() -> void:
	assert_eq(ResumoDaOnda.rotas(_onda_de_teste()), [0, 1] as Array[int])


func test_por_rota_soma_grupos_do_mesmo_inimigo() -> void:
	var onda := _onda_de_teste()
	var linhas := ResumoDaOnda.por_rota(onda)
	assert_eq(linhas.size(), 2)
	assert_eq(linhas[0]["rota"], 0)
	assert_eq(linhas[0]["itens"], [{ "ficha": onda.grupos[2].inimigo, "quantidade": 4 }])
	assert_eq(linhas[1]["rota"], 1)
	assert_eq(linhas[1]["itens"], [{ "ficha": onda.grupos[0].inimigo, "quantidade": 5 }])


func test_nomes_das_rotas() -> void:
	assert_eq(ResumoDaOnda.nome_da_rota(0), "esquerda")
	assert_eq(ResumoDaOnda.nome_da_rota(1), "meio")
	assert_eq(ResumoDaOnda.nome_da_rota(2), "direita")
	assert_eq(ResumoDaOnda.nome_da_rota(3), "4")


func test_onda_sem_grupos_fica_vazia() -> void:
	var onda := Fabrica.onda([] as Array[FichaGrupoDeOnda])
	assert_eq(ResumoDaOnda.rotas(onda).size(), 0)
	assert_eq(ResumoDaOnda.por_rota(onda).size(), 0)
	assert_eq(ResumoDaOnda.total_de_inimigos(onda), 0)


func test_onda_nula_fica_vazia_sem_erro() -> void:
	assert_eq(ResumoDaOnda.rotas(null).size(), 0)
	assert_eq(ResumoDaOnda.por_rota(null).size(), 0)
	assert_eq(ResumoDaOnda.total_de_inimigos(null), 0)


func _de(linha: FichaUnidade.Linha, nivel: int) -> FichaUnidade:
	var ficha := Fabrica.inimigo()
	ficha.linha = linha
	ficha.nivel = nivel
	return ficha


func test_os_itens_vao_do_chefe_a_cavalaria_e_do_nivel_menor_ao_maior() -> void:
	var grupos: Array[FichaGrupoDeOnda] = [
		Fabrica.grupo(_de(FichaUnidade.Linha.CAVALARIA, 1), 1, 0),
		Fabrica.grupo(_de(FichaUnidade.Linha.INFANTARIA, 2), 2, 0),
		Fabrica.grupo(_de(FichaUnidade.Linha.INFANTARIA, 1), 3, 0),
		Fabrica.grupo(Fabrica.chefe(), 1, 0),
		Fabrica.grupo(_de(FichaUnidade.Linha.INFANTARIA, 2), 4, 0),
	]
	var onda := Fabrica.onda(grupos)
	var vistos := []
	for item: Dictionary in ResumoDaOnda.por_rota(onda)[0]["itens"]:
		vistos.append([item["ficha"].chefe, item["ficha"].linha, item["ficha"].nivel, item["quantidade"]])
	assert_eq(vistos, [[true, Fabrica.chefe().linha, Fabrica.chefe().nivel, 1], [false, 0, 1, 3], [false, 0, 2, 6], [false, 2, 1, 1]])
	assert_eq(ResumoDaOnda.total_de_inimigos(onda), 11)


func test_o_principal_da_rota_e_o_chefe_ou_o_mais_numeroso() -> void:
	var arqueiro := _de(FichaUnidade.Linha.ARQUEIRO, 1)
	var chefe := Fabrica.chefe()
	var grupos: Array[FichaGrupoDeOnda] = [Fabrica.grupo(Fabrica.inimigo(), 3, 0), Fabrica.grupo(arqueiro, 5, 0),
			Fabrica.grupo(arqueiro, 9, 1), Fabrica.grupo(chefe, 1, 1)]
	var rotas := ResumoDaOnda.por_rota(Fabrica.onda(grupos))
	assert_eq(ResumoDaOnda.principal(rotas[0]["itens"]), arqueiro)
	assert_eq(ResumoDaOnda.principal(rotas[1]["itens"]), chefe)
	assert_null(ResumoDaOnda.principal([] as Array[Dictionary]))


func test_o_aviso_diz_a_rota_do_ataque_pesado() -> void:
	var grupos: Array[FichaGrupoDeOnda] = [Fabrica.grupo(Fabrica.inimigo(), 2, 0), Fabrica.grupo(Fabrica.chefe(), 1, 1)]
	var onda := Fabrica.onda(grupos)
	assert_eq(ResumoDaOnda.aviso(onda), "Onda do chefe: Aquiles")
	onda.rota_pesada = 1
	assert_eq(ResumoDaOnda.aviso(onda), "Onda do chefe: Aquiles · Ataque pesado pelo meio")
	onda.grupos = [grupos[0]] as Array[FichaGrupoDeOnda]
	onda.rota_pesada = 2
	assert_eq(ResumoDaOnda.aviso(onda), "Ataque pesado pela direita")
