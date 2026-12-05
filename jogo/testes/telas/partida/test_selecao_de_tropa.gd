extends GutTest
# Selecionar uma tropa com o dedo, ver o raio e mandá-la para um ponto (GDD §5.3, §5.4 e §11.1).

const Fabrica := preload("res://testes/apoio/fabrica.gd")
const CENA := preload("res://telas/partida/tela_partida.tscn")
const AMARELO := Color(1, 0.9, 0.2)

var _vp: SubViewport


func _fase() -> FichaFase:
	var grupos: Array[FichaGrupoDeOnda] = []
	for rota in 3:
		grupos.append(Fabrica.grupo(Fabrica.inimigo(), 2, rota, 0.0, 1.0))
	var ondas: Array[FichaOnda] = [Fabrica.onda(grupos)]
	return Fabrica.fase_com_ondas(ondas, 10.0)


## A bandeira fica na rota 0, s = 10 (ponto (0, -15)).
func _montar(altura := 1920) -> TelaPartida:
	_vp = SubViewport.new()
	_vp.size = Vector2i(1080, altura)
	add_child_autofree(_vp)
	var tela: TelaPartida = CENA.instantiate()
	tela.configurar_fase(_fase())
	tela.configurar_cartas(Fabrica.lista([Fabrica.infantaria(), Fabrica.arqueiro(), Fabrica.cavalaria()]))
	_vp.add_child(tela)
	tela.set_process(false)
	await wait_process_frames(2)
	tela.partida.tropas.mover_bandeira(Vector2(0, -15))
	return tela


## Compra pelo preset (0: 2 infantarias; 1: 3 infantarias e 2 arqueiros) e põe a tropa parada no ponto.
func _tropa_no_ponto(tela: TelaPartida, preset := 0) -> Tropa:
	assert_eq(tela.partida.comprar_preset(preset), Recusa.NENHUMA)
	return _parar(tela, tela.partida.tropas.em_campo.back())


func _parar(tela: TelaPartida, tropa: Tropa) -> Tropa:
	tropa.posicao = tropa.ponto_de_defesa.copia()
	tela.partida.tropas.colocar_no_lugar(tropa)
	return tropa


func _centro(tela: TelaPartida, tropa: Tropa) -> Vector2:
	return tela.desenho_de_tropas.area_na_tela(tropa, tela.vista.camera).get_center()


func _ordens(tela: TelaPartida) -> Array[Comando]:
	var lista: Array[Comando] = []
	for comando in tela.partida.comandos:
		if comando.nome == &"mover_tropa":
			lista.append(comando)
	return lista


## A largura que o texto pede, sem o corte com reticências que o rótulo faz quando falta lugar.
func _largura_do_texto(texto: Label) -> float:
	var fonte := texto.get_theme_font("font")
	var tamanho := texto.get_theme_font_size("font_size")
	return fonte.get_string_size(texto.text, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho).x


func _castelo_aberto(tela: TelaPartida) -> bool:
	return (tela.get_node("%PainelDoCastelo") as Control).visible


func _clicar(posicao: Vector2) -> void:
	await wait_process_frames(1)
	for pressionado in [true, false]:
		var evento := InputEventMouseButton.new()
		evento.button_index = MOUSE_BUTTON_LEFT
		evento.pressed = pressionado
		evento.position = posicao
		evento.global_position = posicao
		_vp.push_input(evento)
	await wait_process_frames(1)


func test_ao_entrar_nao_ha_selecao() -> void:
	var tela := await _montar()
	assert_eq(tela.tropa_selecionada, 0)
	assert_false(tela.desenho_da_selecao.raio_visivel())
	assert_false(tela.desenho_da_selecao.caminho_visivel())
	assert_eq(tela.get_node("%TextoDaSelecao").text, "")


func test_tocar_na_tropa_seleciona_e_mostra_raio_texto_e_destaque() -> void:
	var tela := await _montar()
	var tropa := _tropa_no_ponto(tela)
	tela._process(0.05)
	assert_eq(tela.desenho_de_tropas.cor_do_numero(0), Color.WHITE)
	tela.tocar_no_mapa(_centro(tela, tropa))
	assert_eq(tela.tropa_selecionada, 1)
	tela._process(0.05)
	assert_true(tela.desenho_da_selecao.raio_visivel())
	assert_eq(tela.get_node("%TextoDaSelecao").text, "Tropa 1 · 2 Infantaria")
	assert_eq(tela.desenho_de_tropas.cor_do_numero(0), AMARELO)
	assert_eq(_ordens(tela).size(), 0)


func test_tocar_de_novo_na_tropa_tira_a_selecao() -> void:
	var tela := await _montar()
	var tropa := _tropa_no_ponto(tela)
	tela.tocar_no_mapa(_centro(tela, tropa))
	tela.tocar_no_mapa(_centro(tela, tropa))
	assert_eq(tela.tropa_selecionada, 0)
	tela._process(0.05)
	assert_false(tela.desenho_da_selecao.raio_visivel())
	assert_eq(tela.get_node("%TextoDaSelecao").text, "")
	assert_eq(tela.desenho_de_tropas.cor_do_numero(0), Color.WHITE)


func test_o_texto_conta_as_unidades_na_ordem_infantaria_arqueiro_cavalaria() -> void:
	var tela := await _montar()
	var tropa := _tropa_no_ponto(tela, 1)
	tela.tocar_no_mapa(_centro(tela, tropa))
	tela._process(0.05)
	assert_eq(tela.get_node("%TextoDaSelecao").text, "Tropa 1 · 3 Infantaria, 2 Arqueiro")
	tropa.unidades.pop_front()
	tela._process(0.05)
	assert_eq(tela.get_node("%TextoDaSelecao").text, "Tropa 1 · 2 Infantaria, 2 Arqueiro", "só as vivas")


func test_duas_tropas_no_mesmo_ponto_o_toque_pega_a_do_centro_mais_perto() -> void:
	var tela := await _montar()
	var primeira := _tropa_no_ponto(tela)
	var segunda := _tropa_no_ponto(tela)
	assert_eq(segunda.vaga, 1)
	tela.tocar_no_mapa(_centro(tela, segunda))
	assert_eq(tela.tropa_selecionada, 2)
	tela.tocar_no_mapa(_centro(tela, primeira))
	assert_eq(tela.tropa_selecionada, 1, "tocar em outra tropa troca a seleção")
	assert_eq(_ordens(tela).size(), 0)


func test_tres_tropas_em_fileira_cada_toque_pega_a_sua_nas_quatro_alturas() -> void:
	for altura in [1920, 2340, 2520, 1440]:
		var tela := await _montar(altura)
		var tropas: Array[Tropa] = [_tropa_no_ponto(tela), _tropa_no_ponto(tela), _tropa_no_ponto(tela)]
		for tropa in tropas:
			tela.tocar_no_mapa(_centro(tela, tropa))
			assert_eq(tela.tropa_selecionada, tropa.id, "tropa %d em %d" % [tropa.id, altura])
		assert_eq(_ordens(tela).size(), 0)


func test_com_a_tropa_selecionada_o_toque_no_chao_manda_e_mostra_o_caminho() -> void:
	var tela := await _montar()
	var tropa := _tropa_no_ponto(tela)
	tela.tocar_no_mapa(_centro(tela, tropa))
	tela.tocar_no_mapa(tela.vista.na_tela(Vector2(-15, 0)))
	var ordens := _ordens(tela)
	assert_eq(ordens.size(), 1)
	assert_eq(ordens[0].dados["tropa"], 1)
	assert_eq(tela.tropa_selecionada, 0, "uma ordem por seleção")
	assert_true(tela.desenho_da_selecao.caminho_visivel())
	var pontos := tela.desenho_da_selecao.pontos_do_caminho()
	assert_lt(pontos[0].distance_to(Vector2(0, -15)), 1.0, "começa na tropa")
	assert_lt(pontos[pontos.size() - 1].distance_to(Vector2(-15, 0)), 0.01, "termina no ponto novo")
	assert_true(pontos.has(Vector2(0, -5)) and pontos.has(Vector2(-5, 0)), "desce a rota, cruza o castelo e sobe a outra")
	tela._process(0.05)
	assert_false(tela.desenho_da_selecao.raio_visivel())
	assert_true(tela.desenho_da_selecao.caminho_visivel(), "o caminho fica depois da ordem")
	assert_eq(tela.get_node("%TextoDaSelecao").text, "")


func test_o_caminho_some_quando_a_tropa_chega() -> void:
	var tela := await _montar()
	var tropa := _tropa_no_ponto(tela)
	tela.tocar_no_mapa(_centro(tela, tropa))
	tela.tocar_no_mapa(tela.vista.na_tela(Vector2(-15, 0)))
	tela._process(0.05)
	assert_true(tela.desenho_da_selecao.caminho_visivel())
	var chegou := false
	for passo in 2000:
		tela.partida.avancar_passo()
		for evento in tela.partida.recolher_eventos():
			chegou = chegou or (evento.tipo == Evento.Tipo.TROPA_CHEGOU and evento.valor == 1)
		if chegou:
			break
		if passo == 100:
			tela._process(0.0)
			assert_true(tela.desenho_da_selecao.caminho_visivel(), "no meio do caminho ele continua")
	assert_true(chegou)
	tela._process(0.0)
	assert_false(tela.desenho_da_selecao.caminho_visivel())


func test_outra_ordem_troca_o_caminho() -> void:
	var tela := await _montar()
	var tropa := _tropa_no_ponto(tela)
	tela.tocar_no_mapa(_centro(tela, tropa))
	tela.tocar_no_mapa(tela.vista.na_tela(Vector2(-15, 0)))
	var primeiro := tela.desenho_da_selecao.pontos_do_caminho()
	tela.tocar_no_mapa(_centro(tela, tropa))
	tela.tocar_no_mapa(tela.vista.na_tela(Vector2(25, -5)))
	var segundo := tela.desenho_da_selecao.pontos_do_caminho()
	assert_ne(segundo, primeiro)
	assert_lt(segundo[segundo.size() - 1].distance_to(Vector2(25, -5)), 0.01)


func test_o_toque_no_castelo_manda_a_tropa_e_nao_abre_o_painel() -> void:
	var tela := await _montar()
	var tropa := _tropa_no_ponto(tela)
	tela.tocar_no_mapa(_centro(tela, tropa))
	tela.tocar_no_mapa(tela.vista.na_tela(Vector2(0, 0)))
	assert_eq(_ordens(tela).size(), 1)
	assert_true(tropa.ponto_de_defesa.esta_no_castelo())
	assert_false(_castelo_aberto(tela))
	assert_eq(tela.tropa_selecionada, 0)


func test_o_toque_no_alto_do_corpo_do_castelo_tambem_manda_a_tropa() -> void:
	var tela := await _montar()
	var tropa := _tropa_no_ponto(tela)
	tela.tocar_no_mapa(_centro(tela, tropa))
	var alto := tela.vista.camera.unproject_position(Vector3(0, VistaDoMapa.ALTURA_DO_CASTELO - 0.5, 3.5))
	assert_true(tela.vista.castelo_na_tela(alto))
	tela.tocar_no_mapa(alto)
	assert_eq(_ordens(tela).size(), 1)
	assert_true(tropa.ponto_de_defesa.esta_no_castelo())
	assert_false(_castelo_aberto(tela))


func test_sem_selecao_o_toque_no_castelo_continua_abrindo_o_painel() -> void:
	var tela := await _montar()
	tela.tocar_no_mapa(tela.vista.na_tela(Vector2(0, 0)))
	assert_true(_castelo_aberto(tela))
	assert_eq(_ordens(tela).size(), 0)


func test_em_pausa_a_ordem_e_recusada_sem_caminho_e_a_selecao_fica() -> void:
	var tela := await _montar()
	var tropa := _tropa_no_ponto(tela)
	tela.tocar_no_mapa(_centro(tela, tropa))
	tela.partida.relogio.pausar_tatica()
	tela.tocar_no_mapa(tela.vista.na_tela(Vector2(-15, 0)))
	assert_eq(_ordens(tela).size(), 0)
	assert_false(tela.desenho_da_selecao.caminho_visivel())
	assert_eq(tela.tropa_selecionada, 1)
	assert_eq(tropa.ponto_de_defesa.rota, 0)


func test_toque_fora_do_chao_com_a_tropa_selecionada_nao_manda() -> void:
	var tela := await _montar()
	var tropa := _tropa_no_ponto(tela)
	tela.tocar_no_mapa(_centro(tela, tropa))
	var longe := tela.vista.na_tela(Vector2(-30, -30)) + Vector2(-200, 0)
	assert_false(tela.vista.toca_o_chao(longe))
	tela.tocar_no_mapa(longe)
	assert_eq(_ordens(tela).size(), 0)
	assert_eq(tela.tropa_selecionada, 1)
	assert_false(tela.desenho_da_selecao.caminho_visivel())


func test_toque_na_barra_do_topo_nao_manda() -> void:
	var tela := await _montar()
	var tropa := _tropa_no_ponto(tela)
	tela.tocar_no_mapa(_centro(tela, tropa))
	tela.tocar_no_mapa(Vector2(540, 20))
	assert_eq(_ordens(tela).size(), 0)
	assert_eq(tela.tropa_selecionada, 1)


func test_tropa_selecionada_eliminada_some_sem_erro() -> void:
	var tela := await _montar()
	var tropa := _tropa_no_ponto(tela)
	tela.tocar_no_mapa(_centro(tela, tropa))
	tela._process(0.05)
	assert_true(tela.desenho_da_selecao.raio_visivel())
	tela.partida.tropas.em_campo.erase(tropa)
	tela._process(0.05)
	assert_eq(tela.tropa_selecionada, 0)
	assert_false(tela.desenho_da_selecao.raio_visivel())
	assert_eq(tela.get_node("%TextoDaSelecao").text, "")


func test_partida_encerrada_tira_selecao_e_caminho() -> void:
	var tela := await _montar()
	var tropa := _tropa_no_ponto(tela)
	tela.tocar_no_mapa(_centro(tela, tropa))
	tela.tocar_no_mapa(tela.vista.na_tela(Vector2(-15, 0)))
	tela.tocar_no_mapa(_centro(tela, tropa))
	tela._process(0.05)
	assert_true(tela.desenho_da_selecao.caminho_visivel())
	tela.partida.desistir()
	tela._process(0.05)
	assert_eq(tela.tropa_selecionada, 0)
	assert_false(tela.desenho_da_selecao.raio_visivel())
	assert_false(tela.desenho_da_selecao.caminho_visivel())


func test_clique_pelo_viewport_na_tropa_seleciona() -> void:
	var tela := await _montar()
	var tropa := _tropa_no_ponto(tela)
	await _clicar(_centro(tela, tropa))
	assert_eq(tela.tropa_selecionada, 1)


func test_clique_pelo_viewport_num_botao_da_barra_nao_manda_ordem() -> void:
	for nome in ["%BotaoBandeira", "%BotaoCastelo"]:
		var tela := await _montar()
		var tropa := _tropa_no_ponto(tela)
		tela.tocar_no_mapa(_centro(tela, tropa))
		await _clicar(tela.get_node(nome).get_global_rect().get_center())
		assert_eq(_ordens(tela).size(), 0, nome)


func test_clique_pelo_viewport_no_chao_manda_a_ordem() -> void:
	var tela := await _montar()
	var tropa := _tropa_no_ponto(tela)
	await _clicar(_centro(tela, tropa))
	await _clicar(tela.vista.na_tela(Vector2(-15, 0)))
	assert_eq(_ordens(tela).size(), 1)


func test_abrir_o_painel_do_castelo_tira_a_selecao() -> void:
	var tela := await _montar()
	var tropa := _tropa_no_ponto(tela)
	tela.tocar_no_mapa(_centro(tela, tropa))
	tela.get_node("%BotaoCastelo").pressed.emit()
	assert_eq(tela.tropa_selecionada, 0)
	tela._process(0.05)
	assert_false(tela.desenho_da_selecao.raio_visivel())


func test_entrar_no_modo_bandeira_tira_a_selecao() -> void:
	var tela := await _montar()
	var tropa := _tropa_no_ponto(tela)
	tela.tocar_no_mapa(_centro(tela, tropa))
	tela.get_node("%BotaoBandeira").pressed.emit()
	assert_eq(tela.tropa_selecionada, 0)


func test_no_modo_bandeira_o_toque_na_tropa_nao_seleciona() -> void:
	var tela := await _montar()
	var tropa := _tropa_no_ponto(tela)
	tela.get_node("%BotaoBandeira").pressed.emit()
	tela.tocar_no_mapa(_centro(tela, tropa))
	assert_eq(tela.tropa_selecionada, 0)
	assert_eq(tela.modo, TelaPartida.Modo.NORMAL, "o toque moveu a bandeira, como antes")


func test_com_o_painel_aberto_o_toque_na_tropa_acima_dele_seleciona() -> void:
	var tela := await _montar()
	var tropa := _tropa_no_ponto(tela)
	tela.get_node("%BotaoCastelo").pressed.emit()
	assert_true(_castelo_aberto(tela))
	tela.tocar_no_mapa(_centro(tela, tropa))
	assert_eq(tela.tropa_selecionada, 1)


func test_o_raio_e_o_da_ficha_e_fica_no_ponto_de_defesa_nao_na_vaga() -> void:
	var tela := await _montar()
	_tropa_no_ponto(tela)
	var segunda := _tropa_no_ponto(tela)
	tela.tocar_no_mapa(_centro(tela, segunda))
	tela._process(0.05)
	assert_eq(tela.desenho_da_selecao.raio_mostrado(), 3.0)
	assert_eq(tela.desenho_da_selecao.centro_do_raio(), Vector2(0, -15))
	assert_ne(segunda.unidades[0].pos, Vector2(0, -15), "a unidade fica no lugar da vaga")


func test_o_raio_vale_o_maior_entre_as_unidades_vivas() -> void:
	var tela := await _montar()
	var arqueiro := Fabrica.arqueiro()
	arqueiro.raio = 7.0
	tela.partida.comprar_tropa(Fabrica.lista([Fabrica.infantaria(), arqueiro]))
	var tropa := _parar(tela, tela.partida.tropas.em_campo.back())
	tela.tocar_no_mapa(_centro(tela, tropa))
	tela._process(0.05)
	assert_eq(tela.desenho_da_selecao.raio_mostrado(), 7.0)
	tropa.unidades.pop_back()
	tela._process(0.05)
	assert_eq(tela.desenho_da_selecao.raio_mostrado(), 3.0)


func test_o_texto_da_selecao_toma_o_lugar_do_texto_da_onda_sem_mudar_a_barra() -> void:
	var tela := await _montar()
	var tropa := _tropa_no_ponto(tela)
	var barra: Control = tela.get_node("%BarraDoTopo")
	var altura := barra.get_combined_minimum_size().y
	var area := tela._area_do_mapa()
	assert_true(tela.get_node("%Onda").visible)
	assert_false(tela.get_node("%TextoDaSelecao").visible)
	tela.tocar_no_mapa(_centro(tela, tropa))
	tela._process(0.05)
	assert_false(tela.get_node("%Onda").visible)
	assert_true(tela.get_node("%TextoDaSelecao").visible)
	assert_eq(barra.get_combined_minimum_size().y, altura)
	assert_eq(tela._area_do_mapa(), area)
	tela.tocar_no_mapa(_centro(tela, tropa))
	tela._process(0.05)
	assert_true(tela.get_node("%Onda").visible)
	assert_false(tela.get_node("%TextoDaSelecao").visible)
	assert_eq(barra.get_combined_minimum_size().y, altura)


## O pior texto possível: tropa de 10 com as três linhas e um id de dois dígitos.
func test_o_pior_texto_da_selecao_cabe_na_largura_da_barra() -> void:
	var tela := await _montar()
	var texto: Label = tela.get_node("%TextoDaSelecao")
	texto.text = "Tropa 10 · 4 Infantaria, 4 Arqueiro, 2 Cavalaria"
	assert_lte(_largura_do_texto(texto), 1080.0 - 2.0 * TelaPartida.MARGEM_LATERAL)


func test_o_texto_da_selecao_cabe_e_a_barra_nao_cruza_os_sinalizadores() -> void:
	for altura in [1920, 2340, 2520, 1440]:
		var tela := await _montar(altura)
		var barra: Control = tela.get_node("%BarraDoTopo")
		var texto: Label = tela.get_node("%TextoDaSelecao")
		var tropa := _tropa_no_ponto(tela, 1)
		tela.tocar_no_mapa(_centro(tela, tropa))
		tela._process(0.05)
		await wait_process_frames(1)
		assert_true(barra.get_global_rect().encloses(texto.get_global_rect()), "o texto está na barra em %d" % altura)
		assert_lte(_largura_do_texto(texto), 1080.0 - 2.0 * TelaPartida.MARGEM_LATERAL, "cabe na largura em %d" % altura)
		for sinalizador: Button in tela.get_node("%Sinalizadores").get_children():
			assert_false(barra.get_global_rect().intersects(sinalizador.get_global_rect()),
					"%s fora da barra em %d" % [sinalizador.name, altura])


func test_tropa_de_2_sozinha_e_selecionada_a_50_px_do_centro() -> void:
	var tela := await _montar()
	var tropa := _tropa_no_ponto(tela)
	var centro := _centro(tela, tropa)
	for desvio in [Vector2(50, 0), Vector2(-50, 0), Vector2(0, 50), Vector2(0, -50)]:
		tela.tocar_no_mapa(centro + desvio)
		assert_eq(tela.tropa_selecionada, 1, "a %s do centro" % desvio)
		tela.tocar_no_mapa(centro)


func test_com_a_partida_encerrada_o_toque_na_tropa_nao_seleciona() -> void:
	var tela := await _montar()
	var tropa := _tropa_no_ponto(tela)
	tela.partida.desistir()
	tela.tocar_no_mapa(_centro(tela, tropa))
	assert_eq(tela.tropa_selecionada, 0)
