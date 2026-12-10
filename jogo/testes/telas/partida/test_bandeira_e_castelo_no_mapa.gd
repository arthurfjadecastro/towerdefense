extends "res://testes/apoio/base_de_tela.gd"
# #200: o castelo é tocado direto no mapa; saíram os botões Bandeira e Castelo do canto e a faixa do
# modo. #225: a bandeira deixa de ser alvo de toque. Saem o modo bandeira, o aviso dele na linha da onda
# e o botão Bandeira do painel do castelo; tocar no pano ou no disco é tocar no chão. (O gesto de
# arrastar a bandeira a partir do castelo vem na Tarefa 2 do #225.)

const Fabrica := preload("res://testes/apoio/fabrica.gd")
const ToqueDireto := preload("res://testes/apoio/toque_direto.gd")
const CENA := preload("res://telas/partida/tela_partida.tscn")
const Painel := DonoDosPaineis.PainelAberto
const PASSO_DA_VARREDURA := 20
## Na fase de teste: o eixo da rota 0 (vertical, de (0, -25) a (0, -5)) e um ponto de torre.
const NA_ROTA_A := Vector2(0, -15)
const PONTO_DE_TORRE := Vector2(-10, -10)

var _vp: SubViewport


func _fase() -> FichaFase:
	var grupos: Array[FichaGrupoDeOnda] = []
	for rota in 3:
		grupos.append(Fabrica.grupo(Fabrica.inimigo(), 2, rota, 0.0, 1.0))
	var ondas: Array[FichaOnda] = [Fabrica.onda(grupos)]
	return Fabrica.fase_com_ondas(ondas, 10.0)


## `praia`: a praia de Troia de verdade (as rotas, o castelo e as torres que o jogador vê).
func _montar(altura := 1920, praia := false) -> TelaPartida:
	_vp = SubViewport.new()
	_vp.size = Vector2i(1080, altura)
	add_child_autofree(_vp)
	var tela: TelaPartida = CENA.instantiate()
	tela.configurar_fase(Catalogo.fase(&"praia_de_troia") if praia else _fase())
	tela.configurar_cartas(Fabrica.lista([Fabrica.infantaria(), Fabrica.arqueiro(), Fabrica.cavalaria()]))
	_vp.add_child(tela)
	tela.set_process(false)
	await wait_process_frames(2)
	return tela


func _comandos(tela: TelaPartida, nome: StringName) -> int:
	return tela.partida.comandos.filter(func(c: Comando) -> bool: return c.nome == nome).size()


func _tocar(tela: TelaPartida, ponto_do_mapa: Vector2) -> void:
	tela.tocar_no_mapa(tela.vista.na_tela(ponto_do_mapa))


## A bandeira longe do portão, sem passar pela partida (nenhum comando fica gravado).
func _bandeira_na_rota_a(tela: TelaPartida) -> void:
	tela.partida.tropas.mover_bandeira(NA_ROTA_A)


func _unidades(quantas: int, ficha: FichaUnidade) -> Array[FichaUnidade]:
	var lista: Array[FichaUnidade] = []
	for _i in quantas:
		lista.append(ficha)
	return lista


## O toque em `ponto` não cai em tropa, torre, ponto de torre nem no corpo do castelo: se o roteador o
## tratar como chão, é porque a bandeira não pegou o toque.
func _so_chao(tela: TelaPartida, ponto: Vector2, contexto: String) -> void:
	assert_eq(tela._selecao.distancia_ate_a_tropa_tocada(ponto), INF, contexto + ": fora das tropas (o teste só vale assim)")
	assert_eq(tela._torres.distancia_ate_a_torre_tocada(ponto), INF, contexto + ": fora das torres (o teste só vale assim)")
	assert_false(tela.vista.castelo_na_tela(ponto), contexto + ": fora do corpo do castelo (o teste só vale assim)")


# --- O que saiu ---

func test_nao_ha_barra_de_acoes_nem_botoes_do_canto_nem_faixa_do_modo() -> void:
	var tela := await _montar()
	for nome in ["BarraDeAcoes", "GrupoDosComandos", "BotaoBandeira", "BotaoCastelo", "FaixaDoModo",
			"TextoDoModo", "BotaoCancelarModo", "BotaoBandeiraDoPainel"]:
		assert_null(tela.get_node_or_null("%" + nome), "%" + nome)
		assert_null(tela.find_child(nome, true, false), nome)
	for caminho in ["res://telas/partida/barra_de_acoes.gd", "res://telas/partida/faixa_do_modo.gd"]:
		assert_false(FileAccess.file_exists(caminho), caminho)
		assert_false(FileAccess.file_exists(caminho + ".uid"), caminho + ".uid")


## #225: sem a bandeira como alvo, saem o modo bandeira (na tela, no dono dos painéis e no roteador), o
## aviso dele na linha da onda e o botão Bandeira do painel do castelo, com o sinal dele. O aviso da
## pausa tática fica (test_pausas_na_tela.gd).
func test_nao_ha_modo_bandeira_nem_aviso_dele_nem_botao_bandeira() -> void:
	var tela := await _montar()
	assert_false("modo" in tela, "a tela não tem modo")
	assert_false(tela.get_script().get_script_constant_map().has("Modo"), "nem o enum Modo")
	assert_false(tela.has_method("_ao_pedir_a_bandeira"))
	assert_false(tela.has_method("_ao_mudar_o_modo_bandeira"))
	assert_false("modo_bandeira" in tela._paineis, "o dono dos painéis não guarda modo")
	assert_false(tela._paineis.has_signal("modo_bandeira_mudou"))
	assert_false(Painel.has("BANDEIRA"), "nem painel BANDEIRA")
	assert_eq(DonoDosPaineis.PAINEIS.size(), 3, "castelo, card e onda")
	assert_false(BarraDoTopo.Aviso.has("MODO_BANDEIRA"), "a barra só tem o aviso da pausa")
	var constantes_da_barra: Dictionary = tela.get_node("%BarraDoTopo").get_script().get_script_constant_map()
	assert_false(constantes_da_barra.has("TEXTO_DO_MODO_BANDEIRA"))
	for constante in constantes_da_barra.values():
		assert_false(str(constante).contains("pôr a bandeira"), "texto do modo: %s" % [constante])
	assert_false(tela._castelo.has_signal("bandeira_pedida"))
	assert_false(tela.get_node("%PainelDoCastelo").has_signal("pedir_bandeira"))
	assert_false(tela._roteador.has_method("distancia_ate_a_bandeira_tocada"))
	assert_false(tela._roteador.get_script().get_script_constant_map().has("ID_DA_BANDEIRA"))


# --- A bandeira não é alvo de toque ---

## Sem seleção, tocar no pano ou no disco é tocar no vazio: fecha o card que estava aberto, não muda a
## bandeira e não a realça. A bandeira fica na rota A (no portão, o disco cai na caixa do castelo).
func test_sem_selecao_tocar_no_pano_ou_no_disco_e_tocar_no_vazio() -> void:
	for alvo in ["pano", "disco"]:
		var tela := await _montar()
		_bandeira_na_rota_a(tela)
		_tocar(tela, PONTO_DE_TORRE)
		assert_true(tela.get_node("%CardDaTorre").visible, alvo + ": o card aberto antes")
		var ponto := ToqueDireto.ponto_da_bandeira(tela) if alvo == "pano" else tela.vista.na_tela(NA_ROTA_A)
		_so_chao(tela, ponto, alvo)
		tela.tocar_no_mapa(ponto)
		assert_eq(tela._paineis.aberto(), Painel.NENHUM, alvo + ": o card fecha, como no vazio")
		assert_eq(tela.tropa_selecionada, 0, alvo)
		assert_eq(tela.partida.comandos.size(), 0, alvo + ": nada se move")
		assert_eq(tela.partida.mapa.ponto_de(tela.partida.bandeira), NA_ROTA_A, alvo + ": a bandeira fica")
		assert_false(tela.desenho_da_bandeira.realcada(), alvo + ": nada realça a bandeira")


## Com tropa selecionada, o toque no pano ou no disco é toque no chão debaixo do dedo (antes, #200, era
## ordem para o pé da bandeira): ordem para o ponto tocado se ele está na área de movimento; senão
## fecha a seleção. A bandeira não sai do lugar. A tropa fica no meio da rota C; a bandeira no portão,
## no fim da rota A (95 %) e no meio da rota B. (No portão, o disco cai na caixa do castelo.)
func test_com_tropa_selecionada_tocar_no_pano_ou_no_disco_e_tocar_no_chao() -> void:
	var ordens := 0
	var fechadas := 0
	for altura in [1920, 3000]:
		for caso in [["portão", -1, 0.0], ["fim da rota A", 0, 0.95], ["meio da rota B", 1, 0.5]]:
			for alvo in ["pano", "disco"]:
				if alvo == "disco" and caso[1] < 0:
					continue
				var tela := await _montar(altura, true)
				var mapa := tela.partida.mapa
				if caso[1] >= 0:
					var rota_da_bandeira := mapa.rotas[caso[1]]
					tela.partida.tropas.mover_bandeira(rota_da_bandeira.ponto_em(rota_da_bandeira.comprimento * caso[2]))
				var bandeira := DesenhoDaBandeira.ponto_da_bandeira(tela.partida)
				var tropa := Fabrica.tropa_parada(tela.partida, _unidades(4, Fabrica.infantaria()),
						Posicao.na_rota(2, mapa.rotas[2].comprimento * 0.5))
				var contexto := "%s com a bandeira no %s em %d" % [alvo, caso[0], altura]
				tela.tocar_no_mapa(tela.desenho_de_tropas.area_na_tela(tropa, tela.vista.camera).get_center())
				assert_eq(tela.tropa_selecionada, tropa.id, "selecionada: " + contexto)
				var ponto := ToqueDireto.ponto_da_bandeira(tela) if alvo == "pano" else tela.vista.na_tela(bandeira)
				_so_chao(tela, ponto, contexto)
				var chao := tela.vista.no_mapa(ponto)
				var na_area := tela.vista.esta_na_area_de_movimento(chao, mapa)
				tela.tocar_no_mapa(ponto)
				if na_area:
					ordens += 1
					assert_eq(_comandos(tela, &"mover_tropa"), 1, "ordem para o chão tocado: " + contexto)
					var dados: Dictionary = tela.partida.comandos.back().dados
					assert_lt(Vector2(dados["x"], dados["y"]).distance_to(chao), 0.001, "o ponto tocado, não o pé: " + contexto)
				else:
					fechadas += 1
					assert_eq(_comandos(tela, &"mover_tropa"), 0, "fora da área, nenhuma ordem: " + contexto)
				assert_eq(tela.tropa_selecionada, 0, "a seleção sai: " + contexto)
				assert_eq(_comandos(tela, &"mover_bandeira"), 0, contexto)
				assert_lt(DesenhoDaBandeira.ponto_da_bandeira(tela.partida).distance_to(bandeira), 0.001,
						"a bandeira não sai do lugar: " + contexto)
	assert_gt(ordens, 0, "algum toque virou ordem (o teste só vale assim)")
	gut.p("toques na bandeira com tropa selecionada: %d ordens, %d fora da área" % [ordens, fechadas])


# --- A bandeira no portão, com a tropa parada em cima e o castelo atrás ---

## De 1920 a 3000, de 20 em 20, na praia: uma tropa de 10 cavalarias (a mais alta) parada no ponto da
## bandeira, no portão, por cima do castelo. O pano, menor desde o #225, fica à vista acima das cabeças
## e do número da tropa; o centro das unidades seleciona a tropa e a muralha logo abaixo dela abre o
## castelo, também com a tropa selecionada (tira a seleção, #225).
func test_no_portao_a_tropa_e_a_muralha_pegam_o_toque_e_o_pano_fica_acima_da_tropa_de_1920_a_3000() -> void:
	var falhas: Array[String] = []
	# O pano na tela, em px, por altura; e a menor e a maior folga entre ele e o número da tropa.
	var medidas_do_pano := {}
	var folga_ao_numero := Vector2(INF, -INF)
	for altura in range(1920, 3001, PASSO_DA_VARREDURA):
		var tela := await _montar(altura, true)
		var portao := tela.partida.mapa.portao
		assert_true(tela.partida.bandeira.esta_no_castelo(), "a bandeira começa no portão")
		var tropa := Fabrica.tropa_parada(tela.partida, _unidades(10, Fabrica.cavalaria()), Posicao.no_castelo(portao))
		tela._process(0.0)
		var camera := tela.vista.camera
		var unidades := tela.desenho_de_tropas.area_na_tela(tropa, camera)
		var numero: Rect2 = tela.desenho_de_tropas.areas_dos_numeros(camera)[0]
		var pano := ToqueDireto.area_do_pano(tela)
		medidas_do_pano[altura] = pano
		folga_ao_numero = Vector2(minf(folga_ao_numero.x, numero.position.y - pano.end.y),
				maxf(folga_ao_numero.y, numero.position.y - pano.end.y))
		if pano.end.y > numero.position.y or pano.end.y > unidades.position.y:
			falhas.append("%d: o pano (%s) não fica acima do número (%s) e das cabeças (%s)" % [altura, pano, numero, unidades])
		if not Rect2(0, 0, 1080, altura).encloses(pano):
			falhas.append("%d: o pano (%s) sai da tela" % [altura, pano])
		tela.tocar_no_mapa(unidades.get_center())
		if tela.tropa_selecionada != tropa.id:
			falhas.append("%d: o centro das unidades não pegou a tropa" % altura)
		var toque_da_tropa := AlvoDoToque.area_de_toque(unidades)
		var muralha := Vector2(toque_da_tropa.get_center().x, toque_da_tropa.end.y + 6.0)
		if not tela.vista.castelo_na_tela(muralha):
			falhas.append("%d: o ponto da muralha %s não serve ao teste" % [altura, muralha])
		tela.tocar_no_mapa(muralha)
		if not tela.get_node("%PainelDoCastelo").visible or tela.tropa_selecionada != 0:
			falhas.append("%d: com a tropa selecionada, a muralha abaixo dela não abriu o castelo" % altura)
		if _comandos(tela, &"mover_tropa") != 0:
			falhas.append("%d: a muralha deu ordem à tropa" % altura)
		tela._paineis.fechar()
		tela.tocar_no_mapa(muralha)
		if not tela.get_node("%PainelDoCastelo").visible:
			falhas.append("%d: sem seleção, a muralha abaixo da tropa não abriu o castelo" % altura)
	assert_eq(falhas, [] as Array[String])
	for altura in [1920, 3000]:
		var pano: Rect2 = medidas_do_pano[altura]
		gut.p("pano no portão em %d: %.1f x %.1f px, de y %.1f a %.1f" % [altura, pano.size.x, pano.size.y, pano.position.y, pano.end.y])
	gut.p("folga entre o pano e o número da tropa de 10 cavalarias: de %.1f a %.1f px" % [folga_ao_numero.x, folga_ao_numero.y])


## As outras linhas, nas três alturas de referência: o pano fica acima das cabeças e do número.
func test_no_portao_o_pano_fica_acima_da_tropa_de_infantaria_e_de_arqueiros() -> void:
	for altura in [1920, 2340, 3000]:
		for ficha: FichaUnidade in [Fabrica.infantaria(), Fabrica.arqueiro()]:
			var tela := await _montar(altura, true)
			var tropa := Fabrica.tropa_parada(tela.partida, _unidades(10, ficha), Posicao.no_castelo(tela.partida.mapa.portao))
			tela._process(0.0)
			var pano := ToqueDireto.area_do_pano(tela)
			var contexto := "%s em %d" % [FichaUnidade.Linha.find_key(ficha.linha), altura]
			assert_lte(pano.end.y, tela.desenho_de_tropas.area_na_tela(tropa, tela.vista.camera).position.y, contexto + ": acima das cabeças")
			assert_lte(pano.end.y, tela.desenho_de_tropas.areas_dos_numeros(tela.vista.camera)[0].position.y, contexto + ": acima do número")


# --- A etiqueta do castelo ---

func test_a_etiqueta_castelo_fica_no_corpo_do_castelo_e_some_com_o_painel_aberto() -> void:
	var tela := await _montar(1920, true)
	var etiqueta := tela.vista.etiqueta_do_castelo
	assert_eq(etiqueta.text, "Castelo")
	assert_true(etiqueta.visible)
	assert_eq(etiqueta.font_size, DesenhoDeTropas.TAMANHO_DA_FONTE, "no estilo do número das tropas")
	assert_eq(etiqueta.outline_size, DesenhoDeTropas.CONTORNO)
	assert_eq(etiqueta.billboard, BaseMaterial3D.BILLBOARD_ENABLED)
	assert_true(etiqueta.is_visible_in_tree(), "à vista na árvore")
	# A posição: na base da muralha (no portão, recuada para o lado da câmera) e subida pelo offset.
	var portao := tela.partida.mapa.portao
	assert_eq(etiqueta.position, Vector3(portao.x, 0, portao.y + VistaDoMapa.RECUO_DA_MURALHA))
	assert_eq(etiqueta.offset, Vector2(0, VistaDoMapa.ALTURA_DA_ETIQUETA / DesenhoDeTropas.TAMANHO_DO_PIXEL))
	var area := tela.vista.area_da_etiqueta_do_castelo_na_tela()
	var castelo := tela.vista.area_do_castelo_na_tela()
	assert_true(castelo.encloses(area), "dentro da caixa do corpo: tocar nela é tocar no castelo")
	assert_almost_eq(area.get_center().x, tela.vista.na_tela(portao).x, 2.0, "no meio, acima do portão do desenho")
	assert_gt(area.position.y, tela.vista.na_tela(portao).y, "na muralha, abaixo do portão do jogo na tela")
	assert_lt(area.end.y, castelo.end.y - castelo.size.y / 4.0, "e acima da porta do desenho, no quarto de baixo")
	# Não é botão: o toque nela passa para o castelo.
	tela.tocar_no_mapa(area.get_center())
	assert_true(tela.get_node("%PainelDoCastelo").visible, "tocar na etiqueta abre o castelo")
	assert_false(etiqueta.visible, "some com o painel aberto")
	assert_false(etiqueta.is_visible_in_tree())
	tela.get_node("%BotaoFecharCastelo").pressed.emit()
	assert_true(etiqueta.is_visible_in_tree(), "volta ao fechar")
	ToqueDireto.tocar_no_castelo(tela)
	assert_false(etiqueta.is_visible_in_tree(), "some de novo ao abrir pelo toque no corpo")
	tela._paineis.fechar()
	assert_true(etiqueta.is_visible_in_tree(), "volta ao fechar pelo dono")


## De 1920 a 3000: com três tropas de 10 cavalarias paradas no portão e a bandeira lá, realçada (com o
## disco maior, como na prévia do arrasto do #225), a etiqueta não cobre tropa, bandeira, rota (com a
## travessia) nem sinalizador.
func test_a_etiqueta_nao_cobre_tropa_bandeira_rota_nem_sinalizador_de_1920_a_3000() -> void:
	var falhas: Array[String] = []
	for altura in range(1920, 3001, PASSO_DA_VARREDURA):
		var tela := await _montar(altura, true)
		var portao := tela.partida.mapa.portao
		var obstaculos := {}
		for _vaga in 3:
			var tropa := Fabrica.tropa_parada(tela.partida, _unidades(10, Fabrica.cavalaria()), Posicao.no_castelo(portao))
			obstaculos["tropa %d" % tropa.id] = tela.desenho_de_tropas.area_na_tela(tropa, tela.vista.camera)
		tela.desenho_da_bandeira.realcar(true)
		var camera := tela.vista.camera
		obstaculos["pano"] = DesenhoDaBandeira.area_do_pano_na_tela(portao, camera)
		obstaculos["mastro"] = DesenhoDaBandeira.area_do_mastro_na_tela(portao, camera)
		obstaculos["disco realçado"] = DesenhoDaBandeira.area_do_disco_na_tela(portao, camera, true)
		for sinalizador: Button in tela.get_node("%Sinalizadores").get_children():
			obstaculos[sinalizador.name] = sinalizador.get_global_rect()
		tela._process(0.0)
		var etiqueta := tela.vista.area_da_etiqueta_do_castelo_na_tela()
		if not tela.vista.etiqueta_do_castelo.visible:
			falhas.append("%d: a etiqueta sumiu" % altura)
		for nome in obstaculos:
			if (obstaculos[nome] as Rect2).intersects(etiqueta):
				falhas.append("%d: a etiqueta %s cobre %s %s" % [altura, etiqueta, nome, obstaculos[nome]])
		for rota in tela.partida.mapa.rotas.size():
			for poligono in tela.vista.faixa_da_rota_na_tela(rota):
				if _cruza(poligono, etiqueta):
					falhas.append("%d: a etiqueta cobre a rota %d" % [altura, rota])
					break
	assert_eq(falhas, [] as Array[String])


# --- #201: o castelo maior e a meia-lua ---

var _arte_do_castelo: Image


## Quantos pixels da tela, dentro de `area`, mostram um pixel opaco da arte do castelo (o desenho é um
## retângulo virado para a câmera, então cada ponto dele cai num pixel da arte por regra de três).
func _pixels_opacos_do_castelo(tela: TelaPartida, area: Rect2) -> int:
	if _arte_do_castelo == null:
		_arte_do_castelo = (tela.vista.get_node("Castelo") as Sprite3D).texture.get_image()
		if _arte_do_castelo.is_compressed():
			_arte_do_castelo.decompress()
	var muralha := tela.vista.area_da_muralha_na_tela()
	var corte := area.intersection(muralha)
	if corte.size.x <= 0.0 or corte.size.y <= 0.0:
		return 0
	var opacos := 0
	for y in range(floori(corte.position.y), ceili(corte.end.y)):
		for x in range(floori(corte.position.x), ceili(corte.end.x)):
			var u := floori((x + 0.5 - muralha.position.x) / muralha.size.x * _arte_do_castelo.get_width())
			var v := floori((y + 0.5 - muralha.position.y) / muralha.size.y * _arte_do_castelo.get_height())
			if u >= 0 and u < _arte_do_castelo.get_width() and v >= 0 and v < _arte_do_castelo.get_height() \
					and _arte_do_castelo.get_pixel(u, v).a > 0.0:
				opacos += 1
	return opacos


## O retângulo, na tela, da caixa de uma unidade (a mesma caixa de `DesenhoDeTropas.area_na_tela`).
func _caixa_da_unidade(unidade: Unidade, camera: Camera3D) -> Rect2:
	var tamanho: Vector3 = DesenhoDeTropas.TAMANHOS[unidade.ficha.linha]
	var area := Rect2()
	var primeiro := true
	for altura in [0.0, tamanho.y]:
		for lado in [-1.0, 1.0]:
			for fundo in [-1.0, 1.0]:
				var ponto := camera.unproject_position(Vector3(unidade.pos.x + lado * tamanho.x / 2.0, altura,
						unidade.pos.y + fundo * tamanho.z / 2.0))
				area = Rect2(ponto, Vector2.ZERO) if primeiro else area.expand(ponto)
				primeiro = false
	return area


func _caixa_do_poligono(poligono: PackedVector2Array) -> Rect2:
	var caixa := Rect2(poligono[0], Vector2.ZERO)
	for ponto in poligono:
		caixa = caixa.expand(ponto)
	return caixa


## De 1920 a 3000, na praia, com três tropas de 10 cavalarias (a caixa maior) nas vagas do portão, com a
## fileira de trás, e a bandeira no portão, realçada: nenhum pixel opaco do desenho do castelo cobre
## unidade, bandeira, o portão nem o fim de rota (os trechos e as juntas; a travessia vai até o portão e
## passa por trás da muralha). O alto do desenho não passa da linha do portão, a base não passa da borda
## de baixo da tela, a etiqueta fica no mesmo ponto do desenho (a linha 46 de 116 da arte, no meio) e a
## caixa de toque do corpo não pega rota nenhuma, fora a travessia. (Com 18 u e a base na borda do mapa,
## recuo 9, as torres da arte cobriam até 837 px da fileira de trás; com 14 u, até 1457.)
func test_de_1920_a_3000_o_desenho_do_castelo_nao_cobre_unidade_bandeira_portao_nem_fim_de_rota() -> void:
	var falhas: Array[String] = []
	for altura in range(1920, 3001, PASSO_DA_VARREDURA):
		var tela := await _montar(altura, true)
		var portao := tela.partida.mapa.portao
		var camera := tela.vista.camera
		var obstaculos := {}
		for _vaga in 3:
			var tropa := Fabrica.tropa_parada(tela.partida, _unidades(10, Fabrica.cavalaria()), Posicao.no_castelo(portao))
			for unidade in tropa.unidades:
				obstaculos["unidade %d em %s" % [unidade.id, unidade.pos]] = _caixa_da_unidade(unidade, camera)
		tela.desenho_da_bandeira.realcar(true)
		obstaculos["pano"] = DesenhoDaBandeira.area_do_pano_na_tela(portao, camera)
		obstaculos["mastro"] = DesenhoDaBandeira.area_do_mastro_na_tela(portao, camera)
		obstaculos["disco realçado"] = DesenhoDaBandeira.area_do_disco_na_tela(portao, camera, true)
		obstaculos["portão"] = Rect2(tela.vista.na_tela(portao) - Vector2(3, 3), Vector2(6, 6))
		var caixa_de_toque := tela.vista.area_do_castelo_na_tela()
		for rota in tela.partida.mapa.rotas.size():
			var travessia := tela.partida.fase.rotas[rota].size() - 1
			var faixa := tela.vista.faixa_da_rota_na_tela(rota)
			for k in faixa.size():
				if k == travessia:
					continue
				obstaculos["rota %d, peça %d" % [rota, k]] = _caixa_do_poligono(faixa[k])
				if _cruza(faixa[k], caixa_de_toque):
					falhas.append("%d: a caixa de toque pega a rota %d, peça %d" % [altura, rota, k])
		for nome in obstaculos:
			var cobertos := _pixels_opacos_do_castelo(tela, obstaculos[nome])
			if cobertos > 0:
				falhas.append("%d: o castelo cobre %d px de %s" % [altura, cobertos, nome])
		var muralha := tela.vista.area_da_muralha_na_tela()
		if muralha.position.y < tela.vista.na_tela(portao).y - 1.0:
			falhas.append("%d: o alto da muralha (%.1f) passa do portão" % [altura, muralha.position.y])
		if muralha.end.y > altura:
			falhas.append("%d: a base da muralha (%.1f) passa da borda de baixo da tela" % [altura, muralha.end.y])
		var etiqueta := tela.vista.area_da_etiqueta_do_castelo_na_tela().get_center()
		var linha := (muralha.end.y - etiqueta.y) / muralha.size.y
		if absf(linha - 70.0 / 116.0) > 0.03 or absf(etiqueta.x - muralha.get_center().x) > 2.0:
			falhas.append("%d: a etiqueta saiu do lugar no desenho (%.3f da base, x %.1f)" % [altura, linha, etiqueta.x])
	assert_eq(falhas, [] as Array[String])


## Em 1920, 2340 e 3000 a meia-lua desenhada encosta nas duas laterais da tela, na base.
func test_a_meia_lua_desenhada_toca_as_duas_laterais_da_tela() -> void:
	for altura in [1920, 2340, 3000]:
		var tela := await _montar(altura, true)
		var area := tela.vista.get_node("AreaDoCastelo") as MeshInstance3D
		var xs: Array[float] = []
		for v: Vector3 in area.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			if absf(area.position.z + v.z - tela.partida.fase.limites.end.y) < 0.001:
				xs.append(tela.vista.camera.unproject_position(area.position + v).x)
		assert_almost_eq(xs.min(), 0.0, 4.0, "a lateral esquerda em %d" % altura)
		assert_almost_eq(xs.max(), 1080.0, 4.0, "a lateral direita em %d" % altura)


# --- O desenho da bandeira ---

## O disco fica na base, no ponto da bandeira. Nenhum toque a realça (#225: sem o modo bandeira); o
## realce fica para a prévia do arrasto, que o liga e desliga pelo desenho.
func test_a_bandeira_tem_o_disco_na_base_e_nenhum_toque_a_realca() -> void:
	var tela := await _montar()
	var bandeira := tela.desenho_da_bandeira
	var ponto := DesenhoDaBandeira.ponto_da_bandeira(tela.partida)
	assert_not_null(bandeira.disco, "o disco existe")
	assert_true(bandeira.disco.is_visible_in_tree(), "e está à vista")
	assert_eq(bandeira.disco.get_parent(), bandeira)
	assert_eq(bandeira.disco.position, Vector3(0, DesenhoDaBandeira.Y_DO_DISCO, 0), "no pé do mastro, por cima do marco do portão")
	assert_almost_eq(bandeira.disco.global_position.x, ponto.x, 0.001, "na base da bandeira, no mapa")
	assert_almost_eq(bandeira.disco.global_position.z, ponto.y, 0.001)
	assert_almost_eq(bandeira.raio_do_disco(), DesenhoDaBandeira.RAIO_DO_DISCO, 0.0001, "com o raio esperado")
	assert_true(DesenhoDaBandeira.area_do_disco_na_tela(ponto, tela.vista.camera).has_point(tela.vista.na_tela(ponto)),
			"na tela, o disco envolve o pé")
	for toque in [ToqueDireto.ponto_da_bandeira(tela), tela.vista.na_tela(ponto), ToqueDireto.ponto_do_castelo(tela)]:
		tela.tocar_no_mapa(toque)
		tela._process(0.0)
		assert_false(bandeira.realcada(), "o toque em %s não realça a bandeira" % toque)
		tela._paineis.fechar_o_que_esta_aberto()
	var raio := bandeira.raio_do_disco()
	bandeira.realcar(true)
	assert_gt(bandeira.raio_do_disco(), raio, "o realce cresce o disco")
	bandeira.realcar(false)
	assert_almost_eq(bandeira.raio_do_disco(), raio, 0.0001)


func _cruza(poligono: PackedVector2Array, rect: Rect2) -> bool:
	var retangulo := PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y), rect.end,
			Vector2(rect.position.x, rect.end.y)])
	return not Geometry2D.intersect_polygons(poligono, retangulo).is_empty()
