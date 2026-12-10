extends GutTest
# Os textos do card da torre com os números da ficha de verdade (GDD §9).


## Mudou no #202: raio e ataque da torre pela metade, antes "Ataque 15", "Raio 9", "15 para 19" e
## "9 para 10,5", depois os números com vírgula e sem zeros sobrando.
func test_a_ficha_real_da_torre_vira_os_textos_do_exemplo() -> void:
	var ficha: FichaTorre = load("res://dados/torres/torre.tres")
	assert_eq(LigacaoDasTorres._linhas_do_nivel(ficha.niveis[0]),
			PackedStringArray(["Ataque 7,5 por flecha", "2 flechas por disparo", "Raio 4,5"]))
	assert_eq(LigacaoDasTorres._linhas_da_evolucao(ficha.niveis[0], ficha.niveis[1]),
			PackedStringArray(["Ataque por flecha: 7,5 para 9,5", "Raio: 4,5 para 5,25"]))
	assert_eq(LigacaoDasTorres._linhas_da_evolucao(ficha.niveis[1], ficha.niveis[2]),
			PackedStringArray(["Flechas por disparo: 2 para 3"]))
