extends GutTest

# Mudou em 26/12/2026, pedido do John: antes as rotas eram A, B e C; depois, esquerda, meio e direita.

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
	var linhas := ResumoDaOnda.por_rota(_onda_de_teste())
	assert_eq(linhas.size(), 2)
	assert_eq(linhas[0]["rota"], 0)
	assert_eq(linhas[0]["itens"], [{ "nome": "Inimigo de teste", "quantidade": 4 }])
	assert_eq(linhas[1]["rota"], 1)
	assert_eq(linhas[1]["itens"], [{ "nome": "Inimigo de teste", "quantidade": 5 }])


func test_texto_tem_uma_linha_por_rota() -> void:
	assert_eq(ResumoDaOnda.texto(_onda_de_teste()), "Rota da esquerda: 4 Inimigo de testes\nRota do meio: 5 Inimigo de testes")


func test_nomes_das_rotas() -> void:
	assert_eq(ResumoDaOnda.nome_da_rota(0), "esquerda")
	assert_eq(ResumoDaOnda.nome_da_rota(1), "meio")
	assert_eq(ResumoDaOnda.nome_da_rota(2), "direita")
	assert_eq(ResumoDaOnda.nome_da_rota(3), "4")


func test_onda_sem_grupos_fica_vazia() -> void:
	var onda := Fabrica.onda([] as Array[FichaGrupoDeOnda])
	assert_eq(ResumoDaOnda.rotas(onda).size(), 0)
	assert_eq(ResumoDaOnda.por_rota(onda).size(), 0)
	assert_eq(ResumoDaOnda.texto(onda), "")


func test_onda_nula_fica_vazia_sem_erro() -> void:
	assert_eq(ResumoDaOnda.rotas(null).size(), 0)
	assert_eq(ResumoDaOnda.por_rota(null).size(), 0)
	assert_eq(ResumoDaOnda.texto(null), "")


func test_inimigos_diferentes_na_mesma_rota_seguem_a_ordem_da_ficha() -> void:
	var outro := Fabrica.inimigo()
	outro.nome = "Outro"
	var grupos: Array[FichaGrupoDeOnda] = [
		Fabrica.grupo(Fabrica.inimigo(), 1, 0),
		Fabrica.grupo(outro, 2, 0),
		Fabrica.grupo(Fabrica.inimigo(), 3, 0),
	]
	assert_eq(ResumoDaOnda.texto(Fabrica.onda(grupos)), "Rota da esquerda: 4 Inimigo de testes, 2 Outros")


func test_inimigo_dos_dados_vai_ao_plural_pronto_so_com_mais_de_um() -> void:
	var ficha := Catalogo.unidade(&"fraco_infantaria_2")
	var varios: Array[FichaGrupoDeOnda] = [Fabrica.grupo(ficha, 3, 0), Fabrica.grupo(ficha, 5, 0)]
	assert_eq(ResumoDaOnda.texto(Fabrica.onda(varios)), "Rota da esquerda: 8 Fracos de infantaria, nível 2")
	var um: Array[FichaGrupoDeOnda] = [Fabrica.grupo(ficha, 1, 0)]
	assert_eq(ResumoDaOnda.texto(Fabrica.onda(um)), "Rota da esquerda: 1 Fraco de infantaria, nível 2")
