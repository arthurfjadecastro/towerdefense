extends "res://testes/apoio/base_de_tela.gd"
# As tropas paradas no fim das rotas e no portão ficam inteiras na tela e tocáveis. Vinha do T15 (#180),
# que punha os botões de ação no canto de baixo do mapa, longe delas; desde o #200 não há mais os dois
# botões do canto, e o que fica é a guarda das tropas (agora também contra a etiqueta do castelo, no
# portão). A faixa da rota é medida de
# verdade: o polígono de cada trecho, com a largura da fase, projetado pela câmera.

const Fabrica := preload("res://testes/apoio/fabrica.gd")
const CENA := preload("res://telas/partida/tela_partida.tscn")
## As alturas de celular com as barras do navegador (1700 a 1900, 1876 é a do Arthur), as de 1780 a
## 1820 (onde a tropa no fim da rota da direita desce mais, #199) e as que a história #168 já cobria.
const ALTURAS_DAS_TROPAS := [1440, 1700, 1780, 1800, 1820, 1876, 1900, 1920, 2160, 2340, 2520, 3000]
## Quanto falta, em unidades do mapa, para o fim da rota: o último trecho.
const FALTAS_PARA_O_FIM: Array[float] = [3.0, 8.0, 13.0]

var _vp: SubViewport


## A praia de Troia de verdade (as rotas, o castelo e as torres que o jogador vê).
func _montar(altura: int) -> TelaPartida:
	_vp = SubViewport.new()
	_vp.size = Vector2i(1080, altura)
	add_child_autofree(_vp)
	var tela: TelaPartida = CENA.instantiate()
	tela.configurar_fase(Catalogo.fase(&"praia_de_troia"))
	_vp.add_child(tela)
	tela.set_process(false)
	await wait_process_frames(2)
	return tela


func _unidades(quantas: int, ficha: FichaUnidade = null) -> Array[FichaUnidade]:
	var lista: Array[FichaUnidade] = []
	for _i in quantas:
		lista.append(ficha if ficha != null else Fabrica.infantaria())
	return lista


# --- A vista mede a faixa da rota, o castelo e os pontos de torre ---

func test_a_faixa_da_rota_na_tela_tem_um_poligono_por_trecho_junta_e_travessia_com_a_largura_da_fase() -> void:
	var tela := await _montar(1920)
	var fase := Catalogo.fase(&"praia_de_troia")
	for rota in fase.rotas.size():
		var pontos := fase.rotas[rota]
		var faixa := tela.vista.faixa_da_rota_na_tela(rota)
		assert_eq(faixa.size(), pontos.size() + pontos.size(), "trechos + travessia + juntas da rota %d" % rota)
		var meio := (pontos[0] + pontos[1]) / 2.0
		var lado := (pontos[1] - pontos[0]).normalized().orthogonal()
		assert_true(Geometry2D.is_point_in_polygon(tela.vista.na_tela(meio), faixa[0]), "o meio do trecho está na faixa")
		assert_true(Geometry2D.is_point_in_polygon(tela.vista.na_tela(meio + lado * (fase.largura_da_rota / 2.0 - 0.1)), faixa[0]),
				"perto da borda ainda dentro")
		assert_false(Geometry2D.is_point_in_polygon(tela.vista.na_tela(meio + lado * (fase.largura_da_rota / 2.0 + 0.3)), faixa[0]),
				"logo depois da borda, fora")
		# A junta é um disco: o polígono a envolve por fora (o erro fica contra quem se afasta da rota).
		var junta := faixa[pontos.size()]
		for passo in 16:
			var angulo := TAU * (passo + 0.5) / 16.0
			var na_borda := pontos[0] + Vector2(cos(angulo), sin(angulo)) * (fase.largura_da_rota / 2.0 - 0.01)
			assert_true(Geometry2D.is_point_in_polygon(tela.vista.na_tela(na_borda), junta), "a borda da junta, direção %d, rota %d" % [passo, rota])
		var travessia := faixa[pontos.size() - 1]
		var da_travessia := (pontos[pontos.size() - 1] + fase.portao) / 2.0
		assert_true(Geometry2D.is_point_in_polygon(tela.vista.na_tela(da_travessia), travessia), "o meio da travessia")


func test_a_area_do_castelo_e_a_do_ponto_de_torre_na_tela() -> void:
	var tela := await _montar(1920)
	var fase := Catalogo.fase(&"praia_de_troia")
	assert_true(tela.vista.area_do_castelo_na_tela().has_point(tela.vista.na_tela(fase.portao + Vector2(0, 3))))
	for ponto in fase.pontos_de_torre.size():
		var area := tela.vista.area_do_ponto_de_torre_na_tela(ponto)
		assert_true(area.has_point(tela.vista.na_tela(fase.pontos_de_torre[ponto])), "o centro do ponto %d" % ponto)
		assert_gt(area.size.x, 10.0)


# --- As tropas paradas no fim das rotas e no portão ---

## A cavalaria tem a maior caixa (1,0 x 1,4 contra 0,8 x 0,8 da infantaria): a tropa de 10 dela é a que
## mais se espalha. Cada tropa fica inteira na área do mapa, abaixo da barra do topo, e o toque no centro
## dela a seleciona (no portão, o castelo está logo ali e não rouba o toque). Mudou em 12/12/2026, pedido do John (#264): com uma tropa selecionada, tocar em outra parada é
## junção, não troca de seleção; antes os toques seguidos trocavam a seleção, depois cada toque é solto e
## um segundo toque na mesma tropa tira a seleção antes do próximo.
func test_tropas_paradas_no_fim_das_rotas_e_no_portao_ficam_inteiras_na_tela_e_o_toque_as_seleciona() -> void:
	for ficha: FichaUnidade in [Fabrica.infantaria(), Fabrica.arqueiro(), Fabrica.cavalaria()]:
		for altura in ALTURAS_DAS_TROPAS:
			var tela := await _montar(altura)
			var tropas: Array[Tropa] = []
			for rota in tela.partida.mapa.rotas.size():
				for falta in FALTAS_PARA_O_FIM:
					var s := tela.partida.mapa.rotas[rota].comprimento - falta
					tropas.append(Fabrica.tropa_parada(tela.partida, _unidades(10, ficha), Posicao.na_rota(rota, s)))
			for _vaga in 3:
				tropas.append(Fabrica.tropa_parada(tela.partida, _unidades(10, ficha), Posicao.no_castelo(tela.partida.mapa.portao)))
			var linha: String = FichaUnidade.Linha.find_key(ficha.linha)
			var topo: float = tela.get_node("%BarraDoTopo").get_global_rect().end.y
			var mapa := Rect2(0, topo, 1080, altura - topo)
			for tropa in tropas:
				var area := tela.desenho_de_tropas.area_na_tela(tropa, tela.vista.camera)
				assert_true(mapa.encloses(area), "tropa %d (%s) inteira na área do mapa em %d (%s)" % [tropa.id, linha, altura, area])
			for tropa in tropas:
				var centro := tela.desenho_de_tropas.area_na_tela(tropa, tela.vista.camera).get_center()
				tela.tocar_no_mapa(centro)
				tela.soltar_o_dedo(centro)
				assert_eq(tela.tropa_selecionada, tropa.id, "o toque seleciona a tropa %d (%s) em %d" % [tropa.id, linha, altura])
				tela.tocar_no_mapa(centro)
				tela.soltar_o_dedo(centro)


## #201: a tropa de 10 mandada para um canto da meia-lua, (±19, 35), anda pelo núcleo até lá e para a
## `Mapa.margem_das_laterais` da lateral (meia vaga mais a folga). Nas três linhas, nos dois cantos, de
## 1920 a 3000 de 20 em 20, ela fica inteira na área do mapa com pelo menos 4 px de folga. A marcha é
## feita uma vez por linha; as alturas mudam o tamanho da janela, que refaz o enquadramento (o mesmo
## de uma tela montada com aquela altura, `test_mapa_nas_telas_altas.gd`).
const FOLGA_NA_TELA := 4.0
const PASSO_DA_VARREDURA := 20
const PASSOS_DA_MARCHA := 3000


func test_tropa_mandada_para_o_canto_da_meia_lua_marcha_e_fica_inteira_na_tela() -> void:
	var falhas: Array[String] = []
	for ficha: FichaUnidade in [Fabrica.infantaria(), Fabrica.arqueiro(), Fabrica.cavalaria()]:
		var linha: String = FichaUnidade.Linha.find_key(ficha.linha)
		var tela := await _montar(1920)
		var partida := tela.partida
		var tropas: Array[Tropa] = []
		for canto in [Vector2(19, 35), Vector2(-19, 35)]:
			var tropa := Fabrica.tropa_parada(partida, _unidades(10, ficha), Posicao.no_castelo(partida.mapa.portao))
			assert_eq(partida.mover_tropa(tropa.id, canto), Recusa.NENHUMA)
			tropas.append(tropa)
		# A marcha: até as tropas chegarem e cada unidade estar no seu lugar do bloco.
		var passos := 0
		while passos < PASSOS_DA_MARCHA and not _todas_no_lugar(partida, tropas):
			partida.avancar_passo()
			passos += 1
		assert_lt(passos, PASSOS_DA_MARCHA, "%s: as tropas chegam e se arrumam" % linha)
		for tropa in tropas:
			assert_true(partida.tropas.esta_no_ponto(tropa), "%s: a tropa %d chegou" % [linha, tropa.id])
			var destino := partida.mapa.ponto_de(tropa.ponto_de_defesa)
			assert_almost_eq(absf(destino.x), partida.fase.limites.end.x - partida.mapa.margem_das_laterais, 0.0001, linha)
		for altura in range(1920, 3001, PASSO_DA_VARREDURA):
			_vp.size = Vector2i(1080, altura)
			await wait_process_frames(3)
			var topo: float = tela.get_node("%BarraDoTopo").get_global_rect().end.y
			var mapa := Rect2(0, topo, 1080, altura - topo).grow(-FOLGA_NA_TELA)
			for tropa in tropas:
				var area := tela.desenho_de_tropas.area_na_tela(tropa, tela.vista.camera)
				if not mapa.encloses(area):
					falhas.append("%s, tropa %d, %d: %s (esquerda %.1f, direita %.1f)" % [linha, tropa.id, altura, area,
							area.position.x, 1080.0 - area.end.x])
	assert_eq(falhas, [] as Array[String])


func _todas_no_lugar(partida: Partida, tropas: Array[Tropa]) -> bool:
	for tropa in tropas:
		if not partida.tropas.esta_no_ponto(tropa):
			return false
		var lugares := partida.tropas.lugares(tropa)
		for i in tropa.unidades.size():
			if tropa.unidades[i].pos.distance_to(lugares[i]) > 0.001:
				return false
	return true
