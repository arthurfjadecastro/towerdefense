extends GutTest
# Os textos do card da torre com os números da ficha de verdade (GDD §9).


## Mudou no #202: raio e ataque da torre pela metade, antes "Ataque 15", "Raio 9", "15 para 19" e
## "9 para 10,5", depois os números com vírgula e sem zeros sobrando.
## Mudou em 12/12/2026, pedido do John (#264): ataque e raio da torre 50% maiores; antes "7,5", "4,5",
## "7,5 para 9,5" e "4,5 para 5,25"; depois 7,5 × 1,5 = 11,25, 4,5 × 1,5 = 6,75, 9,5 × 1,5 = 14,25 e
## 5,25 × 1,5 = 7,875 (o texto mostra duas casas: 7,88).
func test_a_ficha_real_da_torre_vira_os_textos_do_exemplo() -> void:
	var ficha: FichaTorre = load("res://dados/torres/torre.tres")
	assert_eq(LigacaoDasTorres._linhas_do_nivel(ficha.niveis[0]),
			PackedStringArray(["Ataque 11,25 por flecha", "2 flechas por disparo", "Raio 6,75"]))
	assert_eq(LigacaoDasTorres._linhas_da_evolucao(ficha.niveis[0], ficha.niveis[1]),
			PackedStringArray(["Ataque por flecha: 11,25 para 14,25", "Raio: 6,75 para 7,88"]))
	assert_eq(LigacaoDasTorres._linhas_da_evolucao(ficha.niveis[1], ficha.niveis[2]),
			PackedStringArray(["Flechas por disparo: 2 para 3"]))
