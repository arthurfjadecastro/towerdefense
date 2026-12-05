extends GutTest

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
	assert_eq(ResumoDaOnda.texto(_onda_de_teste()), "Rota A: 4 Inimigo de teste\nRota B: 5 Inimigo de teste")


func test_nomes_das_rotas() -> void:
	assert_eq(ResumoDaOnda.nome_da_rota(0), "A")
	assert_eq(ResumoDaOnda.nome_da_rota(1), "B")
	assert_eq(ResumoDaOnda.nome_da_rota(2), "C")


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
	assert_eq(ResumoDaOnda.texto(Fabrica.onda(grupos)), "Rota A: 4 Inimigo de teste, 2 Outro")
