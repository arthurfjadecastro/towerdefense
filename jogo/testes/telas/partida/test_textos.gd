extends GutTest
# O plural das contagens que a tela escreve (T10, #168).


func test_contagem_com_zero_um_dois_e_dez() -> void:
	assert_eq(Textos.contagem(0, "Arqueiro"), "0 Arqueiros")
	assert_eq(Textos.contagem(1, "Arqueiro"), "1 Arqueiro")
	assert_eq(Textos.contagem(2, "Arqueiro"), "2 Arqueiros")
	assert_eq(Textos.contagem(10, "Infantaria"), "10 Infantarias")
	assert_eq(Textos.contagem(3, "Cavalaria"), "3 Cavalarias")


func test_nome_que_ja_termina_em_s_nao_ganha_outro() -> void:
	assert_eq(Textos.contagem(2, "Lanceiros de Atenas"), "2 Lanceiros de Atenas")
	assert_eq(Textos.contagem(1, "Lanceiros de Atenas"), "1 Lanceiros de Atenas")


func test_plural_pronto_vale_com_mais_de_um_e_com_zero_mas_nao_com_um() -> void:
	assert_eq(Textos.contagem(1, "Fraco arqueiro", "Fracos arqueiros"), "1 Fraco arqueiro")
	assert_eq(Textos.contagem(2, "Fraco arqueiro", "Fracos arqueiros"), "2 Fracos arqueiros")
	assert_eq(Textos.contagem(0, "Fraco arqueiro", "Fracos arqueiros"), "0 Fracos arqueiros")


func test_inimigo_usa_o_plural_da_tabela_e_cai_na_regra_do_s_se_nao_achar() -> void:
	assert_eq(Textos.contagem_de_inimigo(1, "Fraco de infantaria, nível 2"), "1 Fraco de infantaria, nível 2")
	assert_eq(Textos.contagem_de_inimigo(5, "Fraco de infantaria, nível 2"), "5 Fracos de infantaria, nível 2")
	assert_eq(Textos.contagem_de_inimigo(2, "Inimigo de teste"), "2 Inimigo de testes")


func test_todo_inimigo_da_pasta_de_dados_tem_plural_na_tabela() -> void:
	# Lista a pasta, não o `Catalogo`: um inimigo novo fora da lista do catálogo também tem de entrar.
	# No export os arquivos aparecem como `.tres.remap`.
	var achados := 0
	for arquivo in DirAccess.get_files_at("res://dados/inimigos"):
		var nome_do_arquivo := arquivo.trim_suffix(".remap")
		if not nome_do_arquivo.ends_with(".tres"):
			continue
		var ficha := load("res://dados/inimigos/" + nome_do_arquivo) as FichaUnidade
		assert_not_null(ficha, nome_do_arquivo)
		if ficha == null:
			continue
		achados += 1
		# Mudou em 16/12/2026, pedido de John (#278): o chefe é nome próprio e só vem um por fase, sem
		# plural. Antes todo inimigo da pasta tinha plural na tabela; depois o chefe fica de fora.
		if ficha.chefe:
			continue
		assert_true(Textos.PLURAIS_DOS_INIMIGOS.has(ficha.nome), "plural de %s (%s)" % [ficha.nome, nome_do_arquivo])
		assert_ne(Textos.PLURAIS_DOS_INIMIGOS.get(ficha.nome, ficha.nome), ficha.nome, "o plural de %s difere do singular" % ficha.nome)
	assert_gte(achados, Catalogo.INIMIGOS.size(), "a pasta tem pelo menos os inimigos do catálogo")
