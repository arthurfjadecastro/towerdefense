extends GutTest
# PROTÓTIPO (#20): só o mínimo para o critério "as 3 rotas cabem sem rolar" e para o
# contador de erros não mentir. Sai junto com o protótipo.

const ALTURAS := [1920, 2340, 2520, 1440]  # 9:16, 9:19,5, 9:21 e 3:4
const CENA := preload("res://prototipos/greybox_mapa/greybox_mapa.tscn")


func _montar(altura: int) -> PrototipoGreyboxMapa:
	var vp := SubViewport.new()
	vp.size = Vector2i(1080, altura)
	add_child_autofree(vp)
	var tela: PrototipoGreyboxMapa = CENA.instantiate()
	vp.add_child(tela)
	await wait_process_frames(2)
	return tela


func test_mapa_inteiro_cabe_na_tela_em_pe_em_todas_as_variantes() -> void:
	for altura in ALTURAS:
		var tela := await _montar(altura)
		for v in PrototipoGreyboxMapa.VARIANTES.size():
			tela.mudar_variante(v)
			var area := tela.area_do_mapa()
			assert_gt(area.size.y, altura * 0.5, "o mapa fica com mais da metade da tela em %d" % altura)
			for ponto in tela.pontos_do_mapa_na_tela():
				assert_true(area.has_point(ponto),
						"variante %d em %d: ponto %s fora de %s" % [v, altura, ponto, area])


func test_tres_rotas_em_cada_variante() -> void:
	for v: Dictionary in PrototipoGreyboxMapa.VARIANTES:
		assert_eq(v["rotas"].size(), 3, "variante %s" % v["chave"])


func test_cada_tropa_e_tocavel_no_centro_da_sua_area() -> void:
	var tela := await _montar(1920)
	for v in PrototipoGreyboxMapa.VARIANTES.size():
		tela.mudar_variante(v)
		for t in PrototipoGreyboxMapa.TAMANHOS.size():
			tela.mudar_tamanho(t)
			assert_eq(tela.quantidade_de_tropas(), 6)
			for i in tela.quantidade_de_tropas():
				assert_eq(tela.tropa_em(tela.retangulo_de_toque(i).get_center()), i,
						"variante %d, tamanho %d, tropa %d" % [v, t, i + 1])


func test_tropa_maior_tem_area_de_toque_maior() -> void:
	var tela := await _montar(1920)
	tela.mudar_tamanho(0)
	var pequena := tela.retangulo_de_toque(0).get_area()
	tela.mudar_tamanho(2)
	assert_gt(tela.retangulo_de_toque(0).get_area(), pequena)


func test_dez_selecoes_certas_terminam_sem_erro() -> void:
	var tela := await _montar(1920)
	tela.iniciar_teste()
	for _i in PrototipoGreyboxMapa.SELECOES_POR_TESTE:
		assert_true(tela.em_teste)
		tela.tocar(tela.retangulo_de_toque(tela.alvo_atual).get_center())
	assert_false(tela.em_teste)
	assert_eq(tela.erros(), 0)
	assert_eq(tela.resultados.size(), 1)


func test_toque_errado_e_toque_no_vazio_contam_como_erro() -> void:
	var tela := await _montar(1920)
	tela.iniciar_teste()
	var outra := (tela.alvo_atual + 1) % tela.quantidade_de_tropas()
	tela.tocar(tela.retangulo_de_toque(outra).get_center())
	assert_eq(tela.erros_tropa_errada, 1)
	tela.tocar(tela.area_do_mapa().position + Vector2(4, 4))
	assert_eq(tela.erros_no_vazio, 1)
	assert_eq(tela.rodada, 2)
