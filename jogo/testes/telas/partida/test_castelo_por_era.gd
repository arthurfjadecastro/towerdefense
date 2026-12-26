extends "res://testes/apoio/base_de_tela.gd"
# #272 (arte do Marco 2): o desenho da muralha troca quando o castelo muda de era (`Castelo.era`). Desde o
# #301 (21/12/2026) cada era é maior que a anterior, crescendo só pelos lados do miolo (a muralha do
# portão), que fica como na era 1. A obra em andamento não troca nada.

const CENA := preload("res://telas/partida/tela_partida.tscn")
const ToqueDireto := preload("res://testes/apoio/toque_direto.gd")
const MontagemPelaTela := preload("res://testes/apoio/montagem_pela_tela.gd")
const Fabrica := preload("res://testes/apoio/fabrica.gd")
const PASTA := "res://arte/castelo/"


## A praia de Troia de verdade, com o cenário pintado, montada pela tela.
func _montar_a_tela() -> TelaPartida:
	var vp := SubViewport.new()
	vp.size = Vector2i(1080, 1920)
	add_child_autofree(vp)
	var tela: TelaPartida = CENA.instantiate()
	tela.configurar_fase(Catalogo.fase(&"praia_de_troia"))
	tela.configurar_cartas(Fabrica.lista([Fabrica.infantaria(), Fabrica.arqueiro(), Fabrica.cavalaria()]))
	vp.add_child(tela)
	tela.set_process(false)
	await wait_process_frames(2)
	return tela


## Só a vista, com o cenário dado (ou o da praia, se nulo).
func _vista_com(cenario: CenarioPintado) -> VistaDoMapa:
	var vp := _subviewport()
	var vista := VistaDoMapa.new()
	if cenario != null:
		vista.cenario = cenario
	vp.add_child(vista)
	var fase := Catalogo.fase(&"praia_de_troia")
	vista.montar(fase, Mapa.new(fase))
	return vista


func _subviewport() -> SubViewport:
	var vp := SubViewport.new()
	vp.size = Vector2i(1080, 1920)
	add_child_autofree(vp)
	return vp


## Abre o castelo tocando no corpo dele, monta duas infantarias, compra e devolve a tropa.
func _comprar_uma_tropa(tela: TelaPartida) -> Tropa:
	var antes := tela.partida.tropas.em_campo.size()
	ToqueDireto.tocar_no_castelo(tela)
	MontagemPelaTela.montar_e_comprar(tela, [0, 0])
	assert_eq(tela.partida.tropas.em_campo.size(), antes + 1, "a compra foi aceita")
	tela._paineis.fechar_o_que_esta_aberto()
	return tela.partida.tropas.em_campo[antes]


func _arte(nome: String) -> Texture2D:
	return load(PASTA + nome) as Texture2D


func _cenario_da_praia() -> CenarioPintado:
	return load("res://arte/cenarios/praia_de_troia/cenario.tres") as CenarioPintado


func test_na_era_1_a_muralha_usa_a_arte_da_era_1() -> void:
	var tela := await _montar_a_tela()
	var muralha := tela.vista.get_node("Castelo") as Sprite3D
	tela._process(0.0)
	assert_eq(tela.vista.era_desenhada(), 1)
	assert_eq(muralha.texture.resource_path, PASTA + "troia_castelo.png")


func test_quando_a_era_muda_a_muralha_troca_de_desenho() -> void:
	var tela := await _montar_a_tela()
	var muralha := tela.vista.get_node("Castelo") as Sprite3D
	tela.partida.castelo.era = 2
	tela._process(0.0)
	assert_eq(tela.vista.era_desenhada(), 2)
	assert_eq(muralha.texture.resource_path, PASTA + "troia_castelo_era_2.png")
	tela.partida.castelo.era = 3
	tela._process(0.0)
	assert_eq(tela.vista.era_desenhada(), 3)
	assert_eq(muralha.texture.resource_path, PASTA + "troia_castelo_era_3.png")


func test_durante_a_obra_o_desenho_continua_o_da_era_que_vale() -> void:
	var tela := await _montar_a_tela()
	var muralha := tela.vista.get_node("Castelo") as Sprite3D
	var castelo := tela.partida.castelo
	castelo.era_em_obra = 2
	castelo.passos_da_obra = 50
	tela._process(0.0)
	assert_eq(castelo.era, 1, "a era ainda é a 1")
	assert_eq(tela.vista.era_desenhada(), 1)
	assert_eq(muralha.texture.resource_path, PASTA + "troia_castelo.png")


func test_o_portao_abre_com_a_arte_aberta_da_era_em_uso_e_fecha_na_mesma_era() -> void:
	var tela := await _montar_a_tela()
	var vista := tela.vista
	var muralha := vista.get_node("Castelo") as Sprite3D
	tela.partida.castelo.era = 2
	tela._process(0.0)
	var tropa := _comprar_uma_tropa(tela)
	for _passo in 20:
		tela.partida.avancar_passo()
	tela._process(0.0)
	assert_false(vista.portao_aberto)
	assert_eq(muralha.texture.resource_path, PASTA + "troia_castelo_era_2.png")
	assert_eq(tela.partida.mover_tropa(tropa.id, Vector2(0, 0)), Recusa.NENHUMA)
	var abriu := false
	for _passo in 10:
		tela.partida.avancar_passo()
		tela._process(0.0)
		abriu = abriu or vista.portao_aberto
	assert_true(abriu, "a tropa saindo abre o portão")
	assert_eq(muralha.texture.resource_path, PASTA + "troia_castelo_era_2_aberto.png", "aberto, o da era 2")
	# A era muda com o portão aberto: troca para a aberta da era nova.
	tela.partida.castelo.era = 3
	vista.atualizar_era(3)
	assert_true(vista.portao_aberto)
	assert_eq(muralha.texture.resource_path, PASTA + "troia_castelo_era_3_aberto.png")
	# Ao se afastar, fecha na mesma era (a 3).
	var mapa := tela.partida.mapa
	for _passo in 400:
		if mapa.ponto_de(tropa.posicao).distance_to(mapa.portao) > VistaDoMapa.DISTANCIA_DO_PORTAO_ABERTO + 1.0:
			break
		tela.partida.avancar_passo()
	tela._process(0.0)
	assert_false(vista.portao_aberto)
	assert_eq(muralha.texture.resource_path, PASTA + "troia_castelo_era_3.png", "fechou na era 3")


## A regra do miolo (#301). Mudou em 22/12/2026, pedido do John: o castelo virou uma muralha em arco
## voltada para o combate, colada na base da tela e sem área antes do portão ("o castelo não deve ficar
## muito avançado para não perdermos espaço na tela do jogador"), com o mesmo arco nas três eras e cada
## era visivelmente maior e mais robusta. Antes, de 21/12/2026 até aí, o miolo tinha em toda era o
## contorno da era 1, pixel a pixel, e as torres dos lados subiam até 224 px; e, até 21/12/2026, valia a
## regra do molde (as eras do tamanho da era 1). Agora: cada era é mais larga e mais alta que a anterior,
## centrada na largura e colada embaixo; no miolo (o arco do portão, `CenarioPintado.miolo_do_castelo`)
## nenhuma era passa da altura da arte da era 1 (o meio nunca cobre mais campo que na era 1), e não há
## coluna vazia nem buraco; e o portão fica no mesmo lugar em toda era, colado na base: a arte aberta só
## difere da fechada dentro de `CenarioPintado.portao_no_castelo`, e lá difere.
func test_as_artes_das_eras_crescem_so_pelos_lados_do_miolo() -> void:
	var cenario := _cenario_da_praia()
	assert_eq(cenario.artes_do_castelo_das_eras.size(), 2, "eras 2 e 3 (fechadas)")
	assert_eq(cenario.artes_do_castelo_aberto_das_eras.size(), 2, "eras 2 e 3 (abertas)")
	assert_gt(cenario.miolo_do_castelo.y, cenario.miolo_do_castelo.x, "o cenário diz onde fica o miolo")
	assert_true(cenario.miolo_do_castelo.x <= cenario.portao_no_castelo.position.x
			and cenario.miolo_do_castelo.y >= cenario.portao_no_castelo.end.x, "o portão fica dentro do miolo")
	var era_1 := cenario.arte_do_castelo.get_image().get_size()
	assert_eq(cenario.portao_no_castelo.end.y, era_1.y, "o portão fica colado na base: sem área antes dele")
	var fechadas: Array = [cenario.arte_do_castelo] + cenario.artes_do_castelo_das_eras
	var abertas: Array = [cenario.arte_do_castelo_aberto] + cenario.artes_do_castelo_aberto_das_eras
	var anterior := Vector2i.ZERO
	for indice in fechadas.size():
		var rotulo := "era %d" % (indice + 1)
		assert_not_null(fechadas[indice], rotulo + ": a arte fechada")
		assert_not_null(abertas[indice], rotulo + ": a arte aberta")
		if fechadas[indice] == null or abertas[indice] == null:
			continue
		var fechada := (fechadas[indice] as Texture2D).get_image()
		var aberta := (abertas[indice] as Texture2D).get_image()
		var tamanho := fechada.get_size()
		assert_eq(aberta.get_size(), tamanho, rotulo + ": a aberta tem o tamanho da fechada")
		assert_gt(tamanho.x, anterior.x, rotulo + ": mais larga que a era anterior")
		assert_gt(tamanho.y, anterior.y, rotulo + ": mais alta que a era anterior")
		assert_eq((tamanho.x - era_1.x) % 2, 0, rotulo + ": a sobra de largura é par (centrada)")
		anterior = tamanho
		var x0 := (tamanho.x - era_1.x) / 2
		var y0 := tamanho.y - era_1.y
		var por_cima := 0
		var vazias := 0
		var buracos := 0
		for x in range(cenario.miolo_do_castelo.x, cenario.miolo_do_castelo.y):
			var topo := -1
			for y in tamanho.y:
				var opaco := fechada.get_pixel(x0 + x, y).a > 0.0
				if opaco and topo < 0:
					topo = y
				elif not opaco and topo >= 0:
					buracos += 1
			if topo < 0:
				vazias += 1
			elif topo < y0:
				por_cima += 1
		assert_eq(por_cima, 0, rotulo + ": colunas do miolo que passam da altura da era 1")
		assert_eq(vazias, 0, rotulo + ": colunas vazias no miolo")
		assert_eq(buracos, 0, rotulo + ": pixels transparentes abaixo do alto do arco, no miolo")
		var portao := Rect2i(cenario.portao_no_castelo.position + Vector2i(x0, y0), cenario.portao_no_castelo.size)
		var fora := 0
		var dentro := 0
		for y in tamanho.y:
			for x in tamanho.x:
				if fechada.get_pixel(x, y) == aberta.get_pixel(x, y):
					continue
				if portao.has_point(Vector2i(x, y)):
					dentro += 1
				else:
					fora += 1
		assert_eq(fora, 0, rotulo + ": a arte aberta difere da fechada fora do portão")
		assert_gt(dentro, 0, rotulo + ": a arte aberta abre o portão no lugar dele")


## A arte maior não muda o tamanho do pixel nem tira o portão do lugar: o sprite continua com o pixel da
## era 1 e fica centrado na largura da arte em uso, com a base no chão. A etiqueta fica na mesma linha.
## Mudou em 26/12/2026, pedido do John (#301, o castelo de ponta a ponta): a base do corpo fica em cima da
## faixa de baixo dos arredores (`CenarioPintado.base_dos_arredores_do_castelo`, 22 linhas na praia), em
## toda era; antes, no chão (0).
func test_a_arte_maior_da_era_fica_centrada_com_o_pixel_da_era_1() -> void:
	var vista := _vista_com(null)
	var muralha := vista.get_node("Castelo") as Sprite3D
	var base := vista.cenario.base_dos_arredores_do_castelo
	assert_eq(base, 22)
	var pixel := muralha.pixel_size
	var etiqueta := vista.altura_da_etiqueta()
	assert_eq(muralha.offset, Vector2(-muralha.texture.get_width() / 2.0, base), "era 1")
	for era in [2, 3, 1]:
		vista.atualizar_era(era)
		var rotulo := "era %d" % era
		assert_almost_eq(muralha.pixel_size, pixel, 0.000001, rotulo + ": o pixel é o da era 1")
		assert_eq(muralha.offset, Vector2(-muralha.texture.get_width() / 2.0, base), rotulo + ": centrada, base em cima dos arredores")
		assert_almost_eq(vista.altura_da_etiqueta(), etiqueta, 0.000001, rotulo + ": a etiqueta não sai do lugar")
	vista.atualizar_era(3)
	vista.portao_aberto = true
	vista.atualizar_era(2)
	assert_eq(muralha.offset, Vector2(-muralha.texture.get_width() / 2.0, base), "aberta, na era 2")


func test_cenario_sem_artes_de_era_nao_troca_nada_e_nao_da_erro() -> void:
	var cenario := _cenario_da_praia().duplicate() as CenarioPintado
	cenario.artes_do_castelo_das_eras = [] as Array[Texture2D]
	cenario.artes_do_castelo_aberto_das_eras = [] as Array[Texture2D]
	var vista := _vista_com(cenario)
	var muralha := vista.get_node("Castelo") as Sprite3D
	var antes := muralha.texture
	vista.atualizar_era(2)
	assert_eq(muralha.texture, antes)
	assert_eq(vista.era_desenhada(), 1, "sem artes de era, a era desenhada não anda")
	vista.atualizar_era(3)
	assert_eq(muralha.texture, antes)
	assert_eq(vista.era_desenhada(), 1)


func test_com_so_a_arte_da_era_2_a_era_3_usa_a_da_era_2() -> void:
	var cenario := _cenario_da_praia().duplicate() as CenarioPintado
	cenario.artes_do_castelo_das_eras = [_arte("troia_castelo_era_2.png")] as Array[Texture2D]
	cenario.artes_do_castelo_aberto_das_eras = [_arte("troia_castelo_era_2_aberto.png")] as Array[Texture2D]
	var vista := _vista_com(cenario)
	var muralha := vista.get_node("Castelo") as Sprite3D
	assert_eq(muralha.texture, cenario.arte_do_castelo, "começa na da era 1")
	vista.atualizar_era(3)
	assert_eq(vista.era_desenhada(), 3)
	assert_eq(muralha.texture, cenario.artes_do_castelo_das_eras[0], "a era 3 não tem arte: usa a da era 2")
	# Com o portão aberto, a reserva vale também para a arte aberta.
	vista.portao_aberto = true
	vista.atualizar_era(1)
	vista.atualizar_era(3)
	assert_eq(muralha.texture, cenario.artes_do_castelo_aberto_das_eras[0], "aberta, a da era 2")


func test_posicao_nula_na_lista_usa_a_arte_da_era_anterior() -> void:
	var cenario := _cenario_da_praia().duplicate() as CenarioPintado
	cenario.artes_do_castelo_das_eras = [null, _arte("troia_castelo_era_3.png")] as Array[Texture2D]
	var vista := _vista_com(cenario)
	var muralha := vista.get_node("Castelo") as Sprite3D
	vista.atualizar_era(2)
	assert_eq(muralha.texture, cenario.arte_do_castelo, "a era 2 é nula: cai na da era 1")
	vista.atualizar_era(3)
	assert_eq(muralha.texture, cenario.artes_do_castelo_das_eras[1])
