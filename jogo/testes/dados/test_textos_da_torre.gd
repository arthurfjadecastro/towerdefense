extends GutTest
# Os textos do card da torre com os números da ficha de verdade (GDD §9).


func test_a_ficha_real_da_torre_vira_os_textos_do_exemplo() -> void:
	var ficha: FichaTorre = load("res://dados/torres/torre.tres")
	assert_eq(LigacaoDasTorres._linhas_do_nivel(ficha.niveis[0]),
			PackedStringArray(["Ataque 15 por flecha", "2 flechas por disparo", "Raio 9"]))
	assert_eq(LigacaoDasTorres._linhas_da_evolucao(ficha.niveis[0], ficha.niveis[1]),
			PackedStringArray(["Ataque por flecha: 15 para 19", "Raio: 9 para 10,5"]))
	assert_eq(LigacaoDasTorres._linhas_da_evolucao(ficha.niveis[1], ficha.niveis[2]),
			PackedStringArray(["Flechas por disparo: 2 para 3"]))
