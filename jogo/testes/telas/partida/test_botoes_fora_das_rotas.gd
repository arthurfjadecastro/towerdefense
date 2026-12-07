extends "res://testes/apoio/base_de_tela.gd"
# T15 (#180): os quatro botões de ação ficam em dois grupos, nos cantos de baixo do mapa, onde não há
# rota: o tempo (Pausa, 1x) à esquerda e os comandos (Bandeira, Castelo) à direita. A faixa da rota é
# medida de verdade: o polígono de cada trecho, com a largura da fase, projetado pela câmera.

const Fabrica := preload("res://testes/apoio/fabrica.gd")
const CENA := preload("res://telas/partida/tela_partida.tscn")
const Painel := DonoDosPaineis.PainelAberto
## As alturas do Review Focus: as de celular com as barras do navegador (1700 a 1900, 1876 é a do
## Arthur) e as que a história #168 já cobria.
const ALTURAS := [1440, 1700, 1800, 1876, 1900, 1920, 2160, 2340, 2520, 3000]
const NOMES := ["BotaoPausaTatica", "BotaoVelocidade", "BotaoBandeira", "BotaoCastelo"]
const NIVEL_MAXIMO := 2
const PASSO_DA_VARREDURA := 20
## Quanto falta, em unidades do mapa, para o fim da rota: o último trecho, onde a captura do Arthur mostrou as tropas atrás dos botões.
const FALTAS_PARA_O_FIM: Array[float] = [3.0, 8.0, 13.0]

var _vp: SubViewport
var _agora_ms := 0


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


func _botao(tela: TelaPartida, nome: String) -> Button:
	return tela.get_node("%" + nome)


func _rects(tela: TelaPartida) -> Array[Rect2]:
	var lista: Array[Rect2] = []
	for nome in NOMES:
		lista.append(_botao(tela, nome).get_global_rect())
	return lista


func _cruza(poligono: PackedVector2Array, rect: Rect2) -> bool:
	var retangulo := PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y), rect.end,
			Vector2(rect.position.x, rect.end.y)])
	return not Geometry2D.intersect_polygons(poligono, retangulo).is_empty()


func _um_rect_cruza(poligono: PackedVector2Array, rects: Array[Rect2]) -> bool:
	for rect in rects:
		if _cruza(poligono, rect):
			return true
	return false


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
		# A junta é um disco: o polígono a envolve por fora (o erro nunca joga o botão para dentro da rota).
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


# --- Os botões ficam fora de tudo o que o jogo mostra ---

func test_nenhum_botao_cruza_a_faixa_de_nenhuma_rota_nem_a_travessia_do_castelo() -> void:
	for altura in ALTURAS:
		var tela := await _montar(altura)
		var rects := _rects(tela)
		for rota in tela.partida.mapa.rotas.size():
			for poligono in tela.vista.faixa_da_rota_na_tela(rota):
				assert_false(_um_rect_cruza(poligono, rects), "rota %d cruza um botão em %d (%s)" % [rota, altura, rects])


func test_nenhum_botao_cruza_o_castelo_os_pontos_de_torre_as_torres_os_sinalizadores_o_topo_nem_a_faixa_de_baixo() -> void:
	for altura in ALTURAS:
		var tela := await _montar(altura)
		var rects := _rects(tela)
		var obstaculos: Array[Rect2] = [tela.vista.area_do_castelo_na_tela(), tela.get_node("%BarraDoTopo").get_global_rect()]
		var fase := Catalogo.fase(&"praia_de_troia")
		for indice in fase.pontos_de_torre.size():
			obstaculos.append(tela.vista.area_do_ponto_de_torre_na_tela(indice))
			var torre := Torre.new()
			torre.ponto = indice
			torre.pos = fase.pontos_de_torre[indice]
			torre.nivel = NIVEL_MAXIMO
			obstaculos.append(tela.vista.area_da_torre_na_tela(torre))
		var sinalizadores: Array[Node] = tela.get_node("%Sinalizadores").get_children()
		assert_gt(sinalizadores.size(), 0, "há sinalizador para conferir em %d" % altura)
		for sinalizador: Button in sinalizadores:
			obstaculos.append(sinalizador.get_global_rect())
		var area: Rect2 = tela._area_do_mapa()
		var faixa_de_baixo := Rect2(0, area.end.y - TelaPartida.ALTURA_RESERVADA_PARA_A_FAIXA, 1080, 5000)
		obstaculos.append(faixa_de_baixo)
		for rect in rects:
			for obstaculo in obstaculos:
				assert_false(rect.intersects(obstaculo), "%s cruza %s em %d" % [rect, obstaculo, altura])


## A regra vale em toda altura de 1440 a 3000, não só nas dez de cima (a folga do canto esquerdo é de
## poucos pixels): varredura de `PASSO_DA_VARREDURA` em `PASSO_DA_VARREDURA` px, só com as conferências
## leves.
func test_em_toda_altura_de_1440_a_3000_os_botoes_ficam_fora_das_rotas_do_castelo_das_torres_e_dos_sinalizadores() -> void:
	var falhas: Array[String] = []
	for altura in range(1440, 3001, PASSO_DA_VARREDURA):
		var tela := await _montar(altura)
		var rects := _rects(tela)
		for rect in rects:
			if rect.size.x < 120.0 or rect.size.y < 120.0 or not Rect2(0, 0, 1080, altura).encloses(rect):
				falhas.append("%d: %s fora da tela ou menor que 120" % [altura, rect])
		for rota in tela.partida.mapa.rotas.size():
			for poligono in tela.vista.faixa_da_rota_na_tela(rota):
				if _um_rect_cruza(poligono, rects):
					falhas.append("%d: rota %d" % [altura, rota])
					break
		var obstaculos: Array[Rect2] = [tela.vista.area_do_castelo_na_tela()]
		for indice in tela.partida.mapa.pontos_de_torre.size():
			obstaculos.append(tela.vista.area_do_ponto_de_torre_na_tela(indice))
		for sinalizador: Button in tela.get_node("%Sinalizadores").get_children():
			obstaculos.append(sinalizador.get_global_rect())
		for obstaculo in obstaculos:
			for rect in rects:
				if rect.intersects(obstaculo):
					falhas.append("%d: %s cruza %s" % [altura, rect, obstaculo])
	assert_eq(falhas, [] as Array[String], "alturas com botão onde não pode")


## Depois da primeira onda o sinalizador da seguinte só aparece dentro da janela de antecipar (15 s antes
## dela), e ele se põe sobre o começo da rota da onda: os botões também não o cruzam.
func test_com_uma_onda_em_curso_e_o_sinalizador_da_seguinte_a_vista_os_botoes_nao_o_cruzam() -> void:
	for altura in [1440, 1876, 2520]:
		var tela := await _montar(altura)
		var ondas := tela.partida.ondas
		ondas.iniciar_proxima(0)
		assert_true(ondas.ja_comecou(), "a primeira onda começou")
		tela.partida.relogio.passo = ondas.passos_para_a_proxima(0) - 10
		assert_true(ondas.sinalizador_a_vista(tela.partida.relogio.passo), "dentro da janela de antecipar em %d" % altura)
		tela._process(0.0)
		await wait_process_frames(1)
		var sinalizadores: Array[Node] = tela.get_node("%Sinalizadores").get_children()
		assert_gt(sinalizadores.size(), 0, "o sinalizador da segunda onda em %d" % altura)
		var rects := _rects(tela)
		for sinalizador: Button in sinalizadores:
			assert_true(sinalizador.visible)
			assert_false(sinalizador.text.contains("Iniciar"), "já é o da onda seguinte, com a contagem (%s)" % sinalizador.text)
			for rect in rects:
				assert_false(rect.intersects(sinalizador.get_global_rect()), "%s cruza %s em %d" % [sinalizador.name, rect, altura])


func test_a_faixa_da_selecao_e_a_do_modo_nao_cruzam_nenhum_botao() -> void:
	for altura in ALTURAS:
		var tela := await _montar(altura)
		tela.get_node("%BotaoBandeira").pressed.emit()
		await wait_process_frames(1)
		var modo: Rect2 = tela.get_node("%FaixaDoModo").get_global_rect()
		assert_true(tela.get_node("%FaixaDoModo").visible)
		for nome in NOMES:
			assert_true(_botao(tela, nome).is_visible_in_tree(), "%s continua visível no modo bandeira em %d" % [nome, altura])
		for rect in _rects(tela):
			assert_false(rect.intersects(modo), "faixa do modo em %d" % altura)
		tela._paineis.fechar()
		var tropa := Fabrica.tropa_parada(tela.partida, _unidades(10), Posicao.na_rota(2, 20.0))
		tela.tocar_no_mapa(tela.desenho_de_tropas.area_na_tela(tropa, tela.vista.camera).get_center())
		tela._process(0.05)
		await wait_process_frames(1)
		var faixa: Rect2 = tela.get_node("%FaixaDaSelecao").get_global_rect()
		assert_true(tela.get_node("%FaixaDaSelecao").visible, "tropa selecionada em %d" % altura)
		for rect in _rects(tela):
			assert_false(rect.intersects(faixa), "faixa da seleção em %d" % altura)


# --- Tamanho, lado e texto ---

func test_cada_botao_tem_120_por_120_ou_mais_e_esta_inteiro_na_tela() -> void:
	for altura in ALTURAS:
		var tela := await _montar(altura)
		for nome in NOMES:
			var rect := _botao(tela, nome).get_global_rect()
			assert_gte(rect.size.x, 120.0, "%s largo em %d" % [nome, altura])
			assert_gte(rect.size.y, 120.0, "%s alto em %d" % [nome, altura])
			assert_true(Rect2(0, 0, 1080, altura).encloses(rect), "%s dentro da tela em %d (%s)" % [nome, altura, rect])


func test_continuar_cabe_sem_cortar_e_o_grupo_do_tempo_nao_muda_de_largura() -> void:
	for altura in ALTURAS:
		var tela := await _montar(altura)
		var antes := _botao(tela, "BotaoPausaTatica").get_global_rect()
		_botao(tela, "BotaoPausaTatica").pressed.emit()
		tela._process(0.05)
		await wait_process_frames(2)
		var pausa := _botao(tela, "BotaoPausaTatica")
		assert_eq(pausa.text, "Continuar")
		assert_lte(pausa.get_minimum_size().x, BarraDeAcoes.LARGURA, "o texto cabe sem alargar o botão em %d" % altura)
		assert_lte(_botao(tela, "BotaoBandeira").get_minimum_size().x, BarraDeAcoes.LARGURA)
		assert_eq(pausa.get_global_rect(), antes, "o botão não muda de lugar nem de tamanho em %d" % altura)
		assert_eq(_botao(tela, "BotaoVelocidade").get_global_rect().size.x, pausa.size.x)


func test_o_tempo_fica_na_metade_esquerda_e_os_comandos_na_direita_um_grupo_em_cima_do_outro() -> void:
	for altura in ALTURAS:
		var tela := await _montar(altura)
		var pausa := _botao(tela, "BotaoPausaTatica").get_global_rect()
		var velocidade := _botao(tela, "BotaoVelocidade").get_global_rect()
		var bandeira := _botao(tela, "BotaoBandeira").get_global_rect()
		var castelo := _botao(tela, "BotaoCastelo").get_global_rect()
		for rect in [pausa, velocidade]:
			assert_lt(rect.end.x, 540.0, "o tempo na esquerda em %d" % altura)
		for rect in [bandeira, castelo]:
			assert_gt(rect.position.x, 540.0, "os comandos na direita em %d" % altura)
		assert_lt(pausa.end.y, velocidade.position.y, "Pausa em cima de 1x")
		assert_lt(bandeira.end.y, castelo.position.y, "Bandeira em cima de Castelo")
		assert_eq(pausa.position.x, velocidade.position.x)
		assert_eq(bandeira.position.x, castelo.position.x)
		assert_eq(velocidade.end.y, castelo.end.y, "os dois grupos na mesma base")


# --- As tropas paradas no fim das rotas e no portão ---

## A cavalaria tem a maior caixa (1,0 x 1,4 contra 0,8 x 0,8 da infantaria): a tropa de 10 dela é a que
## mais se espalha e a que mais perto chega dos botões.
func test_tropas_paradas_no_fim_das_rotas_e_no_portao_ficam_fora_dos_botoes_e_o_toque_as_seleciona() -> void:
	for ficha: FichaUnidade in [Fabrica.infantaria(), Fabrica.arqueiro(), Fabrica.cavalaria()]:
		for altura in ALTURAS:
			var tela := await _montar(altura)
			var tropas: Array[Tropa] = []
			for rota in tela.partida.mapa.rotas.size():
				for falta in FALTAS_PARA_O_FIM:
					var s := tela.partida.mapa.rotas[rota].comprimento - falta
					tropas.append(Fabrica.tropa_parada(tela.partida, _unidades(10, ficha), Posicao.na_rota(rota, s)))
			for _vaga in 3:
				tropas.append(Fabrica.tropa_parada(tela.partida, _unidades(10, ficha), Posicao.no_castelo(tela.partida.mapa.portao)))
			var rects := _rects(tela)
			var linha: String = FichaUnidade.Linha.find_key(ficha.linha)
			for tropa in tropas:
				var area := tela.desenho_de_tropas.area_na_tela(tropa, tela.vista.camera)
				for rect in rects:
					assert_false(area.intersects(rect), "tropa %d (%s) cruza um botão em %d (%s e %s)" % [tropa.id, linha, altura, area, rect])
			for tropa in tropas:
				tela.tocar_no_mapa(tela.desenho_de_tropas.area_na_tela(tropa, tela.vista.camera).get_center())
				assert_eq(tela.tropa_selecionada, tropa.id, "o toque seleciona a tropa %d (%s) em %d" % [tropa.id, linha, altura])


# --- Com painel aberto os dois grupos somem ---

func test_com_o_castelo_o_card_ou_a_onda_abertos_os_quatro_botoes_somem_e_voltam_ao_fechar() -> void:
	for altura in [1440, 1876, 2520]:
		var tela := await _montar(altura)
		for qual in [Painel.CASTELO, Painel.CARD_DA_TORRE, Painel.ONDA]:
			match qual:
				Painel.CASTELO:
					tela.get_node("%BotaoCastelo").pressed.emit()
				Painel.CARD_DA_TORRE:
					tela._torres.tocar(tela.vista.na_tela(Catalogo.fase(&"praia_de_troia").pontos_de_torre[0]))
				Painel.ONDA:
					_agora_ms += 5000
					tela.tocar_sinalizador(0, _agora_ms)
			await wait_process_frames(1)
			for nome in NOMES:
				assert_false(_botao(tela, nome).is_visible_in_tree(), "%s some com %s aberto em %d" % [nome, Painel.find_key(qual), altura])
			tela._paineis.fechar()
			await wait_process_frames(1)
			for nome in NOMES:
				assert_true(_botao(tela, nome).is_visible_in_tree(), "%s volta ao fechar %s em %d" % [nome, Painel.find_key(qual), altura])


# --- Nada refeito por quadro ---

func test_dez_quadros_parados_nao_mudam_a_posicao_nem_enquadram_de_novo() -> void:
	var tela := await _montar(1876)
	var antes := _rects(tela)
	var enquadramentos := tela.enquadramentos
	for _i in 10:
		tela._process(1.0 / 60.0)
		await wait_process_frames(1)
	assert_eq(_rects(tela), antes)
	assert_eq(tela.enquadramentos, enquadramentos, "nenhum enquadramento (e nenhuma conta de posição) à toa")


## Cada mudança de altura refaz os dois grupos: nenhuma das três rotas é cruzada, os quatro botões
## cabem na tela e ficam onde uma tela montada já com essa altura os poria.
func test_ao_mudar_o_tamanho_da_tela_os_dois_grupos_vao_para_os_cantos_novos_na_ida_na_volta_e_na_subida() -> void:
	var tela := await _montar(1920)
	var janela := _vp
	for altura in [1700, 1900, 2340]:
		janela.size = Vector2i(1080, altura)
		await wait_process_frames(3)
		var rects := _rects(tela)
		for rota in tela.partida.mapa.rotas.size():
			for poligono in tela.vista.faixa_da_rota_na_tela(rota):
				assert_false(_um_rect_cruza(poligono, rects), "rota %d depois de mudar para %d" % [rota, altura])
		for rect in rects:
			assert_true(Rect2(0, 0, 1080, altura).encloses(rect), "%s dentro da tela em %d" % [rect, altura])
		var nova := await _montar(altura)
		assert_eq(rects, _rects(nova), "mesmo lugar que uma tela montada com %d" % altura)
