extends "res://testes/apoio/base_de_tela.gd"
# O ajudante dos testes de dados `apoio/faixa_da_rota_com_travessia.gd` (#252) dá, para amostras da praia,
# o mesmo dentro/fora que a faixa desenhada pela tela (`VistaDoMapa.faixa_da_rota_na_tela`).

const Fabrica := preload("res://testes/apoio/fabrica.gd")
const Faixa := preload("res://testes/apoio/faixa_da_rota_com_travessia.gd")
const CENA := preload("res://telas/partida/tela_partida.tscn")

## Pontos do mapa da praia longe das bordas das faixas: no meio da rota B, ao lado dela, onde ela vira, nas
## travessias A e C, atrás do portão e em campo aberto.
const AMOSTRAS := [
	Vector2(0, 12), Vector2(2, 12), Vector2(3.2, 12), Vector2(1, 4.5), Vector2(2, 4.5), Vector2(2, 5.5),
	Vector2(-6.5, 17), Vector2(-7.5, 17), Vector2(6.5, 17), Vector2(-4.4, 22.5), Vector2(-8, 22.5),
	Vector2(0, 28.5), Vector2(10, 0), Vector2(-11, -2), Vector2(-14, -2), Vector2(5, 5), Vector2(-12.4, 11),
]


func test_o_ajudante_e_a_tela_concordam_nas_amostras_da_praia() -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(1080, 1920)
	add_child_autofree(vp)
	var tela: TelaPartida = CENA.instantiate()
	var fase := Catalogo.fase(&"praia_de_troia")
	tela.configurar_fase(fase)
	tela.configurar_cartas(Fabrica.lista([Fabrica.infantaria(), Fabrica.arqueiro(), Fabrica.cavalaria()]))
	vp.add_child(tela)
	tela.set_process(false)
	await wait_process_frames(2)
	var dentro := 0
	var fora := 0
	for rota in fase.rotas.size():
		var poligonos := tela.vista.faixa_da_rota_na_tela(rota)
		for p: Vector2 in AMOSTRAS:
			var na_tela := tela.vista.na_tela(p)
			var desenhada := poligonos.any(func(poligono: PackedVector2Array) -> bool:
				return Geometry2D.is_point_in_polygon(na_tela, poligono))
			var do_ajudante := Faixa.contem_na_rota(fase, rota, p)
			assert_eq(do_ajudante, desenhada, "rota %d, %s" % [rota, p])
			if do_ajudante:
				dentro += 1
			else:
				fora += 1
	assert_gt(dentro, 5, "amostras dentro de alguma faixa")
	assert_gt(fora, 5, "e fora")
