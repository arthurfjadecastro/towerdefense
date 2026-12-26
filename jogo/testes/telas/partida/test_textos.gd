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


func test_o_milhar_leva_ponto() -> void:
	assert_eq(Textos.milhar(0), "0")
	assert_eq(Textos.milhar(950), "950")
	assert_eq(Textos.milhar(1000), "1.000")
	assert_eq(Textos.milhar(13779), "13.779")
	assert_eq(Textos.milhar(1002003), "1.002.003")
