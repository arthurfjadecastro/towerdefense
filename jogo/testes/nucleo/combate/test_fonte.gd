extends GutTest
# Fonte: quem causou um dano, para o registro contar dano e abates por fonte.

const Fabrica := preload("res://testes/apoio/fabrica.gd")


func test_de_linha_para_as_tres_linhas() -> void:
	assert_eq(Fonte.de_linha(FichaUnidade.Linha.INFANTARIA), Fonte.Tipo.INFANTARIA)
	assert_eq(Fonte.de_linha(FichaUnidade.Linha.ARQUEIRO), Fonte.Tipo.ARQUEIRO)
	assert_eq(Fonte.de_linha(FichaUnidade.Linha.CAVALARIA), Fonte.Tipo.CAVALARIA)


func test_quantidade_e_quatro() -> void:
	assert_eq(Fonte.QUANTIDADE, 4)


func test_nome_de_cada_fonte() -> void:
	assert_eq(Fonte.nome(Fonte.Tipo.INFANTARIA), "infantaria")
	assert_eq(Fonte.nome(Fonte.Tipo.ARQUEIRO), "arqueiro")
	assert_eq(Fonte.nome(Fonte.Tipo.CAVALARIA), "cavalaria")
	assert_eq(Fonte.nome(Fonte.Tipo.TORRE), "torre")
	assert_eq(Fonte.nome(Fonte.Tipo.NENHUMA), "nenhuma")


func test_nenhuma_nao_e_indice_das_listas_do_registro() -> void:
	var r := Registro.new(3)
	assert_eq(r.dano_por_fonte.size(), Fonte.QUANTIDADE)
	assert_eq(r.abates_por_fonte.size(), Fonte.QUANTIDADE)
	assert_false(Fonte.Tipo.NENHUMA < Fonte.QUANTIDADE, "NENHUMA fica fora das posições das listas")


func test_registro_ignora_dano_e_abate_de_fonte_nenhuma() -> void:
	var r := Registro.new(3)
	r.registrar_dano_por_fonte(Fonte.Tipo.NENHUMA, 50.0)
	r.registrar_abate_por_fonte(Fonte.Tipo.NENHUMA)
	assert_eq(r.dano_por_fonte, [0.0, 0.0, 0.0, 0.0] as Array[float])
	assert_eq(r.abates_por_fonte, [0, 0, 0, 0] as Array[int])


func test_registro_conta_dano_e_abate_na_posicao_da_fonte() -> void:
	var r := Registro.new(3)
	r.registrar_dano_por_fonte(Fonte.Tipo.CAVALARIA, 12.5)
	r.registrar_dano_por_fonte(Fonte.Tipo.TORRE, 7.0)
	r.registrar_abate_por_fonte(Fonte.Tipo.ARQUEIRO)
	assert_eq(r.dano_por_fonte, [0.0, 0.0, 12.5, 7.0] as Array[float])
	assert_eq(r.abates_por_fonte, [0, 1, 0, 0] as Array[int])


## #277: o herói tem fonte própria, fora das posições das listas do registro.
func test_de_unidade_da_a_linha_ou_o_heroi() -> void:
	assert_eq(Fonte.de_unidade(Fabrica.arqueiro()), Fonte.Tipo.ARQUEIRO)
	assert_eq(Fonte.de_unidade(Fabrica.heroi()), Fonte.Tipo.HEROI)
	assert_false(Fonte.Tipo.HEROI < Fonte.QUANTIDADE)
	assert_eq(Fonte.nome(Fonte.Tipo.HEROI), "herói")
