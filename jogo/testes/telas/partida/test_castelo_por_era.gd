extends "res://testes/apoio/base_de_tela.gd"
# #272 (arte do Marco 2): o desenho da muralha troca quando o castelo muda de era (`Castelo.era`), com a
# arte da era 2 e da era 3 pintadas dentro do molde da era 1 (mesmo tamanho, mesmos pixels opacos), para o
# castelo não crescer nem cobrir as tropas que esperam no portão. A obra em andamento não troca nada.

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


## A regra do molde: a arte de cada era tem o tamanho da era 1 e os mesmos pixels opacos (fechada com
## fechada, aberta com aberta): a era nova não cobre o que a 1 não cobria (nenhum opaco fora do contorno) e
## o castelo não muda de forma de uma era para a outra (nenhum buraco dentro dele).
func test_as_artes_das_eras_cabem_no_molde_da_era_1() -> void:
	var cenario := _cenario_da_praia()
	assert_eq(cenario.artes_do_castelo_das_eras.size(), 2, "eras 2 e 3 (fechadas)")
	assert_eq(cenario.artes_do_castelo_aberto_das_eras.size(), 2, "eras 2 e 3 (abertas)")
	_conferir_o_molde(cenario.arte_do_castelo, cenario.artes_do_castelo_das_eras, "fechada")
	_conferir_o_molde(cenario.arte_do_castelo_aberto, cenario.artes_do_castelo_aberto_das_eras, "aberta")


func _conferir_o_molde(era_1: Texture2D, das_eras: Array, tipo: String) -> void:
	var molde := era_1.get_image()
	for indice in das_eras.size():
		var rotulo := "%s da era %d" % [tipo, indice + 2]
		var textura := das_eras[indice] as Texture2D
		assert_not_null(textura, rotulo)
		if textura == null:
			continue
		var imagem := textura.get_image()
		assert_eq(imagem.get_size(), molde.get_size(), rotulo + ": mesmo tamanho")
		if imagem.get_size() != molde.get_size():
			continue
		var fora := 0
		var buracos := 0
		for y in imagem.get_height():
			for x in imagem.get_width():
				var opaco := imagem.get_pixel(x, y).a > 0.0
				var no_molde := molde.get_pixel(x, y).a > 0.0
				if opaco and not no_molde:
					fora += 1
				elif no_molde and not opaco:
					buracos += 1
		assert_eq(fora, 0, rotulo + ": pixels opacos fora do contorno da era 1")
		assert_eq(buracos, 0, rotulo + ": pixels transparentes dentro do contorno da era 1")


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
