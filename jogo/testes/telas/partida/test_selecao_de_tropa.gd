extends "res://testes/apoio/base_de_tela.gd"
# Selecionar uma tropa com o dedo, ver o raio e mandá-la para um ponto (GDD §5.3, §5.4 e §11.1).

const Fabrica := preload("res://testes/apoio/fabrica.gd")
const TropaNoPonto := preload("res://testes/apoio/tropa_no_ponto.gd")
const Ajuda := preload("res://testes/apoio/ajuda.gd")
const ToqueDireto := preload("res://testes/apoio/toque_direto.gd")
const MapaDaPraia := preload("res://testes/apoio/mapa_da_praia.gd")
const CENA := preload("res://telas/partida/tela_partida.tscn")
const AMARELO := Color(1, 0.9, 0.2)
## Onde as tropas compradas pelos testes ficam paradas: rota 0, s = 10.
const PONTO := Vector2(0, -15)

var _vp: SubViewport


func _fase() -> FichaFase:
	var grupos: Array[FichaGrupoDeOnda] = []
	for rota in 3:
		grupos.append(Fabrica.grupo(Fabrica.inimigo(), 2, rota))
	var ondas: Array[FichaOnda] = [Fabrica.onda(grupos)]
	return Fabrica.fase_com_ondas(ondas, 10.0)


func _montar(altura := 1920, mapa_da_praia := false) -> TelaPartida:
	_vp = SubViewport.new()
	_vp.size = Vector2i(1080, altura)
	add_child_autofree(_vp)
	var tela: TelaPartida = CENA.instantiate()
	tela.configurar_fase(MapaDaPraia.aplicar(_fase()) if mapa_da_praia else _fase())
	tela.configurar_cartas(Fabrica.lista([Fabrica.infantaria(), Fabrica.arqueiro(), Fabrica.cavalaria()]))
	_vp.add_child(tela)
	tela.set_process(false)
	await wait_process_frames(2)
	return tela


## Compra pelo preset (0: 2 infantarias; 1: 3 infantarias e 2 arqueiros) e põe a tropa parada no ponto.
## Mudou no #252: antes a regra que escolhia antes o ponto das próximas compras (retirada no #252)
## apontava o ponto desde a montagem da tela e a compra ia para lá; depois a tropa comprada é posta parada
## no ponto (`TropaNoPonto.parar_no_ponto`), com as mesmas vagas.
func _tropa_no_ponto(tela: TelaPartida, preset := 0) -> Tropa:
	assert_eq(tela.partida.comprar_preset(preset), Recusa.NENHUMA)
	return _parar(tela, tela.partida.tropas.em_campo.back())


func _parar(tela: TelaPartida, tropa: Tropa) -> Tropa:
	return TropaNoPonto.parar_no_ponto(tela.partida, tropa, PONTO)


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
	assert_eq(tela.get_node("%TextoDaSelecao").text, "Tropa 1 · 2 Infantarias")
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
	assert_eq(tela.get_node("%TextoDaSelecao").text, "Tropa 1 · 3 Infantarias, 2 Arqueiros")
	tropa.unidades.pop_front()
	tela._process(0.05)
	assert_eq(tela.get_node("%TextoDaSelecao").text, "Tropa 1 · 2 Infantarias, 2 Arqueiros", "só as vivas")


func test_duas_tropas_no_mesmo_ponto_o_toque_pega_a_do_centro_mais_perto() -> void:
	var tela := await _montar()
	var primeira := _tropa_no_ponto(tela)
	var segunda := _tropa_no_ponto(tela)
	assert_eq(segunda.vaga, 1)
	# Mudou em 12/12/2026, pedido do John (#264): com uma tropa selecionada, tocar em outra parada é
# junção, não troca de seleção; antes os toques seguidos trocavam a seleção, depois cada toque é solto e
# um segundo toque na mesma tropa tira a seleção antes do próximo.
	tela.tocar_no_mapa(_centro(tela, segunda))
	tela.soltar_o_dedo(_centro(tela, segunda))
	assert_eq(tela.tropa_selecionada, 2)
	tela.tocar_no_mapa(_centro(tela, segunda))
	tela.soltar_o_dedo(_centro(tela, segunda))
	tela.tocar_no_mapa(_centro(tela, primeira))
	tela.soltar_o_dedo(_centro(tela, primeira))
	assert_eq(tela.tropa_selecionada, 1, "sem seleção, o toque pega a do centro mais perto")
	assert_eq(_ordens(tela).size(), 0)


func test_tres_tropas_em_fileira_cada_toque_pega_a_sua_nas_quatro_alturas() -> void:
	for altura in [1920, 2340, 2520, 1440]:
		var tela := await _montar(altura)
		var tropas: Array[Tropa] = [_tropa_no_ponto(tela), _tropa_no_ponto(tela), _tropa_no_ponto(tela)]
		# Mudou em 12/12/2026, pedido do John (#264): com uma tropa selecionada, tocar em outra parada é
# junção, não troca de seleção; antes os toques seguidos trocavam a seleção, depois cada toque é solto e
# um segundo toque na mesma tropa tira a seleção antes do próximo.
		for tropa in tropas:
			tela.tocar_no_mapa(_centro(tela, tropa))
			tela.soltar_o_dedo(_centro(tela, tropa))
			assert_eq(tela.tropa_selecionada, tropa.id, "tropa %d em %d" % [tropa.id, altura])
			tela.tocar_no_mapa(_centro(tela, tropa))
			tela.soltar_o_dedo(_centro(tela, tropa))
		assert_eq(_ordens(tela).size(), 0)


## Mudou em 12/12/2026, pedido do John (#264): o caminho da tropa em marcha só aparece com ela
## selecionada (tracejado); antes ele ficava à vista depois da ordem até a tropa chegar, depois some com a
## ordem (que solta a seleção) e volta ao selecionar a tropa em marcha.
func test_com_a_tropa_selecionada_o_toque_no_chao_manda_e_o_caminho_so_aparece_com_ela_selecionada() -> void:
	var tela := await _montar()
	var tropa := _tropa_no_ponto(tela)
	tela.tocar_no_mapa(_centro(tela, tropa))
	tela.tocar_no_mapa(tela.vista.na_tela(Vector2(-15, 0)))
	var ordens := _ordens(tela)
	assert_eq(ordens.size(), 1)
	assert_eq(ordens[0].dados["tropa"], 1)
	assert_eq(tela.tropa_selecionada, 0, "uma ordem por seleção")
	tela._process(0.05)
	assert_false(tela.desenho_da_selecao.raio_visivel())
	assert_false(tela.desenho_da_selecao.caminho_visivel(), "sem seleção, sem caminho")
	assert_eq(tela.get_node("%TextoDaSelecao").text, "")
	Ajuda.rodar(tela.partida, 10)
	tela._process(0.0)
	tela.tocar_no_mapa(_centro(tela, tropa))
	tela.soltar_o_dedo(_centro(tela, tropa))
	tela._process(0.0)
	assert_eq(tela.tropa_selecionada, tropa.id)
	assert_true(tela.desenho_da_selecao.caminho_visivel(), "selecionada em marcha, o caminho aparece")
	var pontos := tela.desenho_da_selecao.pontos_do_caminho()
	assert_lt(pontos[0].distance_to(tela.partida.mapa.ponto_de(tropa.posicao)), 0.01, "começa onde a tropa está")
	assert_lt(pontos[pontos.size() - 1].distance_to(Vector2(-15, 0)), 0.01, "termina no ponto novo")
	assert_true(pontos.has(Vector2(0, -5)) and pontos.has(Vector2(-5, 0)), "desce a rota, cruza o castelo e sobe a outra")
	tela.tocar_no_mapa(_centro(tela, tropa))
	tela.soltar_o_dedo(_centro(tela, tropa))
	tela._process(0.0)
	assert_false(tela.desenho_da_selecao.caminho_visivel(), "sem seleção, some")


## Mudou em 12/12/2026, pedido do John (#264): o caminho da tropa em marcha só aparece com ela
## selecionada (tracejado); antes ele ficava à vista depois da ordem até a tropa chegar, depois some com a
## ordem (que solta a seleção) e volta ao selecionar a tropa em marcha.
func test_o_caminho_acompanha_a_tropa_selecionada_e_some_quando_ela_chega() -> void:
	var tela := await _montar()
	var tropa := _tropa_no_ponto(tela)
	tela.partida.mover_tropa(tropa.id, Vector2(-15, 0))
	tela.partida.avancar_passo()
	tela._process(0.0)
	tela.tocar_no_mapa(_centro(tela, tropa))
	tela.soltar_o_dedo(_centro(tela, tropa))
	tela._process(0.0)
	assert_true(tela.desenho_da_selecao.caminho_visivel())
	var primeiro := tela.desenho_da_selecao.pontos_do_caminho()[0]
	Ajuda.rodar(tela.partida, 100)
	tela._process(0.0)
	assert_true(tela.desenho_da_selecao.caminho_visivel(), "no meio do caminho ele continua")
	assert_gt(tela.desenho_da_selecao.pontos_do_caminho()[0].distance_to(primeiro), 1.0, "e começa onde a tropa está agora")
	var chegou := false
	for passo in 2000:
		if tela.partida.tropas.esta_no_ponto(tropa):
			chegou = true
			break
		tela.partida.avancar_passo()
	assert_true(chegou)
	tela._process(0.0)
	assert_eq(tela.tropa_selecionada, tropa.id, "continua selecionada")
	assert_false(tela.desenho_da_selecao.caminho_visivel(), "parada, sem caminho")


## #225 (decisão #216): com a tropa selecionada, tocar no corpo do castelo tira a seleção e abre o
## painel; a tropa não recebe ordem (antes ia para o portão).
func test_com_a_tropa_selecionada_o_toque_no_castelo_tira_a_selecao_e_abre_o_painel() -> void:
	var tela := await _montar()
	var tropa := _tropa_no_ponto(tela)
	tela.tocar_no_mapa(_centro(tela, tropa))
	tela.tocar_no_mapa(tela.vista.na_tela(Vector2(0, 0)))
	assert_eq(_ordens(tela).size(), 0)
	assert_eq(tropa.ponto_de_defesa.rota, 0, "a tropa fica onde estava")
	assert_true(_castelo_aberto(tela))
	assert_eq(tela.tropa_selecionada, 0)
	tela._process(0.05)
	assert_false(tela.desenho_da_selecao.raio_visivel(), "o raio sai com a seleção")


func test_o_toque_no_alto_do_corpo_do_castelo_tambem_tira_a_selecao_e_abre_o_painel() -> void:
	var tela := await _montar()
	var tropa := _tropa_no_ponto(tela)
	tela.tocar_no_mapa(_centro(tela, tropa))
	var alto := tela.vista.camera.unproject_position(Vector3(0, VistaDoMapa.ALTURA_DO_CASTELO - 0.5, 3.5))
	assert_true(tela.vista.castelo_na_tela(alto))
	tela.tocar_no_mapa(alto)
	assert_eq(_ordens(tela).size(), 0)
	assert_true(_castelo_aberto(tela))
	assert_eq(tela.tropa_selecionada, 0)


## Com a tropa selecionada, o chão da meia-lua (a área do castelo fora do corpo) continua mandando a
## tropa para o ponto tocado: é o jeito de levá-la ao castelo desde que o corpo abre o painel (#225).
func test_com_a_tropa_selecionada_o_chao_da_area_do_castelo_manda_a_tropa() -> void:
	var tela := await _montar()
	var tropa := _tropa_no_ponto(tela)
	tela.tocar_no_mapa(_centro(tela, tropa))
	var chao := Vector2(-2.4, -4.3)
	assert_false(tela.vista.castelo_na_tela(tela.vista.na_tela(chao)), "fora do corpo (o teste só vale assim)")
	tela.tocar_no_mapa(tela.vista.na_tela(chao))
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


## #200: fora do chão não é área de movimento; o toque fecha a seleção.
func test_toque_fora_do_chao_com_a_tropa_selecionada_nao_manda_e_fecha_a_selecao() -> void:
	var tela := await _montar()
	var tropa := _tropa_no_ponto(tela)
	tela.tocar_no_mapa(_centro(tela, tropa))
	var longe := tela.vista.na_tela(Vector2(-30, -30)) + Vector2(-200, 0)
	assert_false(tela.vista.toca_o_chao(longe))
	tela.tocar_no_mapa(longe)
	assert_eq(_ordens(tela).size(), 0)
	assert_eq(tela.tropa_selecionada, 0)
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
	tela.partida.avancar_passo()
	tela._process(0.0)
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


func test_clique_pelo_viewport_no_chao_manda_a_ordem() -> void:
	var tela := await _montar()
	var tropa := _tropa_no_ponto(tela)
	await _clicar(_centro(tela, tropa))
	await _clicar(tela.vista.na_tela(Vector2(-15, 0)))
	assert_eq(_ordens(tela).size(), 1)


## Abrir o painel por qualquer caminho (aqui, o dono dos painéis) tira a seleção.
func test_abrir_o_painel_do_castelo_tira_a_selecao() -> void:
	var tela := await _montar()
	var tropa := _tropa_no_ponto(tela)
	tela.tocar_no_mapa(_centro(tela, tropa))
	assert_true(tela._paineis.abrir(DonoDosPaineis.PainelAberto.CASTELO))
	assert_eq(tela.tropa_selecionada, 0)
	tela._process(0.05)
	assert_false(tela.desenho_da_selecao.raio_visivel())


func test_com_o_painel_aberto_o_toque_na_tropa_acima_dele_seleciona() -> void:
	var tela := await _montar()
	var tropa := _tropa_no_ponto(tela)
	ToqueDireto.tocar_no_castelo(tela)
	assert_true(_castelo_aberto(tela))
	tela.tocar_no_mapa(_centro(tela, tropa))
	assert_eq(tela.tropa_selecionada, 1)
	assert_false(_castelo_aberto(tela), "#200: selecionar a tropa fecha o painel")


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


func test_a_selecao_tem_faixa_propria_e_o_texto_da_onda_continua_visivel_e_igual() -> void:
	var tela := await _montar()
	var tropa := _tropa_no_ponto(tela)
	var barra: Control = tela.get_node("%BarraDoTopo")
	var altura := barra.get_combined_minimum_size().y
	var area := tela._area_do_mapa()
	var onda: Label = tela.get_node("%Onda")
	var faixa: Control = tela.get_node("%FaixaDaSelecao")
	var texto_da_onda := onda.text
	assert_true(onda.visible)
	assert_false(faixa.visible)
	tela.tocar_no_mapa(_centro(tela, tropa))
	tela._process(0.05)
	assert_true(onda.visible, "a linha da onda nunca é escondida")
	assert_eq(onda.text, texto_da_onda, "e segue com o mesmo texto")
	assert_true(faixa.visible)
	assert_true(tela.get_node("%TextoDaSelecao").is_visible_in_tree())
	assert_eq(tela.get_node("%TextoDaSelecao").text, "Tropa 1 · 2 Infantarias", "a faixa mostra a composição")
	assert_false(barra.is_ancestor_of(tela.get_node("%TextoDaSelecao")), "o texto não está na barra")
	assert_eq(barra.get_combined_minimum_size().y, altura)
	assert_eq(tela._area_do_mapa(), area)
	tela.tocar_no_mapa(_centro(tela, tropa))
	tela._process(0.05)
	assert_true(onda.visible)
	assert_false(faixa.visible)
	assert_eq(barra.get_combined_minimum_size().y, altura)


## O pior texto possível: tropa de 10 com as três linhas e um id de dois dígitos.
func test_o_pior_texto_da_selecao_cabe_na_largura_da_faixa() -> void:
	var tela := await _montar()
	var texto: Label = tela.get_node("%TextoDaSelecao")
	texto.text = "Tropa 10 · 4 Infantaria, 4 Arqueiro, 2 Cavalaria"
	tela.get_node("%FaixaDaSelecao").visible = true
	texto.visible = true
	await wait_process_frames(2)
	assert_lte(_largura_do_texto(texto), texto.get_global_rect().size.x)
	assert_lte(_largura_do_texto(texto), 1080.0 - 2.0 * TelaPartida.MARGEM_LATERAL)


## A faixa fica embaixo: não cruza a barra do topo nem os sinalizadores, e a linha da onda e os
## sinalizadores não saem do lugar com ela.
## No mapa do jogo, com as rotas começando no mar (#199: o mapa fica preso embaixo).
func test_a_faixa_da_selecao_nao_cruza_a_barra_do_topo_nem_os_sinalizadores_e_nada_se_mexe() -> void:
	for altura in [1920, 2340, 2520, 1440]:
		var tela := await _montar(altura, true)
		var barra: Control = tela.get_node("%BarraDoTopo")
		var faixa: Control = tela.get_node("%FaixaDaSelecao")
		var texto: Label = tela.get_node("%TextoDaSelecao")
		var onda: Label = tela.get_node("%Onda")
		var antes_da_onda := onda.get_global_rect()
		var antes_dos_sinalizadores: Array[Rect2] = []
		for sinalizador: Button in tela.get_node("%Sinalizadores").get_children():
			antes_dos_sinalizadores.append(sinalizador.get_global_rect())
		var tropa := _tropa_no_ponto(tela, 1)
		tela.tocar_no_mapa(_centro(tela, tropa))
		tela._process(0.05)
		await wait_process_frames(1)
		assert_true(faixa.visible, "faixa visível em %d" % altura)
		var rect := faixa.get_global_rect()
		assert_true(Rect2(0, 0, 1080, altura).encloses(rect), "dentro da tela em %d" % altura)
		assert_lte(_largura_do_texto(texto), texto.get_global_rect().size.x, "o texto cabe em %d" % altura)
		assert_false(rect.intersects(barra.get_global_rect()), "fora da barra do topo em %d" % altura)
		assert_eq(onda.get_global_rect(), antes_da_onda, "a linha da onda não mexe em %d" % altura)
		var i := 0
		for sinalizador: Button in tela.get_node("%Sinalizadores").get_children():
			assert_false(rect.intersects(sinalizador.get_global_rect()), "%s fora da faixa em %d" % [sinalizador.name, altura])
			assert_eq(sinalizador.get_global_rect(), antes_dos_sinalizadores[i], "%s não mexe em %d" % [sinalizador.name, altura])
			i += 1


## #200, uma seleção por vez: abrir o painel do castelo, o card da torre ou o painel da onda tira a
## seleção, e a faixa some com ela; fechar o painel não a traz de volta.
func test_abrir_um_painel_de_baixo_tira_a_selecao_e_a_faixa_some() -> void:
	var tela := await _montar()
	var tropa := _tropa_no_ponto(tela)
	var faixa: Control = tela.get_node("%FaixaDaSelecao")
	var abrir := {
		"card": func() -> void: tela.tocar_no_mapa(tela.vista.na_tela(Vector2(-10, -10))),
		"onda": func() -> void: tela.tocar_sinalizador(0, 1000),
		# Com a tropa selecionada o toque no castelo é ordem (#200): o painel abre pelo dono.
		"castelo": func() -> void: tela._paineis.abrir(DonoDosPaineis.PainelAberto.CASTELO),
	}
	for qual: String in abrir:
		tela.tocar_no_mapa(_centro(tela, tropa))
		tela._process(0.05)
		assert_eq(tela.tropa_selecionada, tropa.id, "selecionada antes do %s" % qual)
		assert_true(faixa.visible, "faixa à vista antes do %s" % qual)
		abrir[qual].call()
		tela._process(0.05)
		assert_ne(tela._paineis.aberto(), DonoDosPaineis.PainelAberto.NENHUM, "%s aberto" % qual)
		assert_eq(tela.tropa_selecionada, 0, "o %s tira a seleção" % qual)
		assert_false(faixa.visible, "%s aberto: sem faixa" % qual)
		tela._paineis.fechar()
		tela._process(0.05)
		assert_false(faixa.visible, "%s fechado: a faixa não volta sem seleção" % qual)


func test_a_faixa_da_selecao_nao_engole_o_toque() -> void:
	var tela := await _montar()
	var tropa := _tropa_no_ponto(tela)
	tela.tocar_no_mapa(_centro(tela, tropa))
	tela._process(0.05)
	var faixa: Control = tela.get_node("%FaixaDaSelecao")
	assert_eq(faixa.mouse_filter, Control.MOUSE_FILTER_IGNORE)
	assert_eq(tela.get_node("%TextoDaSelecao").mouse_filter, Control.MOUSE_FILTER_IGNORE)


func test_tropa_de_2_sozinha_e_selecionada_a_50_px_do_centro() -> void:
	var tela := await _montar()
	var tropa := _tropa_no_ponto(tela)
	# Sozinha.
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


# T7 (#117): a tropa em marcha mostra o raio onde ela vai defender e o texto diz que ela anda.

const TEXTO_ANDANDO := "andando (não luta até chegar)"


## A altura da faixa com duas linhas de texto, medida das peças reais: duas linhas do rótulo (com o
## espaço entre elas), as margens de dentro da faixa e as do fundo dela. O texto nunca pede mais que
## duas linhas, então a faixa não passa disso.
func _altura_de_duas_linhas(faixa: Control, texto: Label) -> float:
	var linhas := 2.0 * texto.get_line_height() + texto.get_theme_constant("line_spacing")
	var margens := 2.0 * FaixaDaSelecao.MARGEM_INTERNA + faixa.get_theme_stylebox("panel").get_minimum_size().y
	return linhas + margens + texto.get_theme_stylebox("normal").get_minimum_size().y


## Seleciona a tropa, manda para o canto da rota 1 e a seleciona de novo, já em marcha.
func _mandar_para_longe_e_selecionar(tela: TelaPartida, tropa: Tropa) -> void:
	tela.tocar_no_mapa(_centro(tela, tropa))
	tela.tocar_no_mapa(tela.vista.na_tela(Vector2(-15, 0)))
	tela._process(0.0)
	assert_eq(tropa.situacao(tela.partida.mapa), &"andando")
	tela.tocar_no_mapa(_centro(tela, tropa))
	tela._process(0.0)
	assert_eq(tela.tropa_selecionada, tropa.id)


func test_parada_no_ponto_o_raio_fica_no_ponto_de_defesa_e_o_texto_nao_diz_estado() -> void:
	var tela := await _montar()
	var tropa := _tropa_no_ponto(tela)
	tela.tocar_no_mapa(_centro(tela, tropa))
	tela._process(0.05)
	assert_eq(tela.desenho_da_selecao.centro_do_raio(), Vector2(0, -15))
	assert_eq(tela.get_node("%TextoDaSelecao").text, "Tropa 1 · 2 Infantarias")


func test_em_marcha_o_raio_ja_esta_no_destino_no_primeiro_quadro_e_nao_se_mexe_enquanto_ela_anda() -> void:
	var tela := await _montar()
	var tropa := _tropa_no_ponto(tela)
	await _mandar_para_longe_e_selecionar(tela, tropa)
	var destino := tela.partida.mapa.ponto_de(tropa.ponto_de_defesa)
	assert_eq(tela.desenho_da_selecao.centro_do_raio(), destino, "desde o primeiro quadro")
	var movidos := tela.desenho_da_selecao.reposicionamentos_do_raio()
	var regerados := tela.desenho_da_selecao.regeracoes_do_raio()
	var descricoes := tela._selecao.descricoes_refeitas
	for _i in 40:
		tela._process(0.05)
	assert_eq(tropa.situacao(tela.partida.mapa), &"andando", "ainda a caminho")
	assert_ne(tropa.unidades[0].pos, Vector2(0, -15), "ela andou")
	assert_eq(tela.desenho_da_selecao.centro_do_raio(), destino)
	assert_eq(tela.desenho_da_selecao.reposicionamentos_do_raio(), movidos, "o disco não se mexeu")
	assert_eq(tela.desenho_da_selecao.regeracoes_do_raio(), regerados, "a malha não foi regerada")
	assert_eq(tela._selecao.descricoes_refeitas, descricoes, "o texto não foi refeito")


func test_em_marcha_o_texto_diz_que_anda_e_ao_chegar_volta_ao_normal() -> void:
	var tela := await _montar()
	var tropa := _tropa_no_ponto(tela)
	await _mandar_para_longe_e_selecionar(tela, tropa)
	assert_eq(tela.get_node("%TextoDaSelecao").text, "Tropa 1 · 2 Infantarias · " + TEXTO_ANDANDO)
	var chegou := false
	for _i in 2000:
		tela.partida.avancar_passo()
		for evento in tela.partida.recolher_eventos():
			chegou = chegou or evento.tipo == Evento.Tipo.TROPA_CHEGOU
		if chegou:
			break
	assert_true(chegou)
	tela._process(0.0)
	assert_eq(tela.get_node("%TextoDaSelecao").text, "Tropa 1 · 2 Infantarias")


func test_tropa_mista_mostra_um_circulo_so_com_o_raio_dos_arqueiros() -> void:
	var tela := await _montar()
	var arqueiro := Fabrica.arqueiro()
	arqueiro.raio = 7.0
	tela.partida.comprar_tropa(Fabrica.lista([Fabrica.infantaria(), arqueiro]))
	var tropa := _parar(tela, tela.partida.tropas.em_campo.back())
	tela.tocar_no_mapa(_centro(tela, tropa))
	tela._process(0.05)
	assert_eq(tela.desenho_da_selecao.raio_mostrado(), 7.0)
	var discos := 0
	for filho in tela.desenho_da_selecao.get_children():
		if filho is MeshInstance3D and filho.visible and filho.name == "Raio":
			discos += 1
	assert_eq(discos, 1)


func test_tropa_so_de_infantaria_mostra_o_raio_do_corpo_a_corpo() -> void:
	var tela := await _montar()
	var tropa := _tropa_no_ponto(tela)
	tela.tocar_no_mapa(_centro(tela, tropa))
	tela._process(0.05)
	assert_eq(tela.desenho_da_selecao.raio_mostrado(), tropa.alcance_do_corpo_a_corpo())


func test_dez_quadros_sem_mudanca_nao_regeram_malha_nem_refazem_texto() -> void:
	var tela := await _montar()
	var tropa := _tropa_no_ponto(tela)
	tela.tocar_no_mapa(_centro(tela, tropa))
	tela._process(0.0)
	var regerados := tela.desenho_da_selecao.regeracoes_do_raio()
	var movidos := tela.desenho_da_selecao.reposicionamentos_do_raio()
	var descricoes := tela._selecao.descricoes_refeitas
	for _i in 10:
		tela._process(0.0)
	assert_eq(tela.desenho_da_selecao.regeracoes_do_raio(), regerados)
	assert_eq(tela.desenho_da_selecao.reposicionamentos_do_raio(), movidos)
	assert_eq(tela._selecao.descricoes_refeitas, descricoes)


## O pior texto da seleção agora tem o estado: tem de caber inteiro na faixa, sem reticências.
func test_o_pior_texto_com_andando_cabe_na_faixa_sem_corte() -> void:
	var tela := await _montar()
	var texto: Label = tela.get_node("%TextoDaSelecao")
	texto.text = "Tropa 10 · 4 Infantaria, 4 Arqueiro, 2 Cavalaria · " + TEXTO_ANDANDO
	tela.get_node("%FaixaDaSelecao").visible = true
	texto.visible = true
	await wait_process_frames(3)
	var faixa: Control = tela.get_node("%FaixaDaSelecao")
	var cabe_em_uma_linha := _largura_do_texto(texto) <= texto.get_global_rect().size.x
	assert_true(cabe_em_uma_linha or texto.get_line_count() >= 2, "o que não cabe numa linha quebra, não é cortado")
	assert_eq(texto.get_visible_line_count(), texto.get_line_count(), "nenhuma linha cortada")
	assert_lte(texto.get_global_rect().size.x, 1080.0 - 2.0 * TelaPartida.MARGEM_LATERAL)
	assert_lte(faixa.get_global_rect().size.y, _altura_de_duas_linhas(faixa, texto) + 0.5, "não cresce além de duas linhas")
	assert_lte(faixa.get_global_rect().end.y, 1920.0)


## O texto mais longo possível (tropa 10, 10 unidades das três linhas, andando) quebra em duas linhas e a
## faixa fica no lugar certo já no primeiro quadro, sem cruzar a barra do topo nem os sinalizadores.
## No mapa do jogo, com as rotas começando no mar (#199: o mapa fica preso embaixo).
func test_o_pior_texto_em_duas_linhas_nao_cruza_nada_nas_quatro_alturas_e_nao_muda_do_1o_ao_2o_quadro() -> void:
	for altura in [1920, 2340, 2520, 1440]:
		var tela := await _montar(altura, true)
		var fichas: Array = []
		for i in 4:
			fichas.append(Fabrica.infantaria())
			fichas.append(Fabrica.arqueiro())
		fichas.append(Fabrica.cavalaria())
		fichas.append(Fabrica.cavalaria())
		tela.partida.economia.comida = 100000
		for i in 9:
			_tropa_no_ponto(tela)
		var tropa := Fabrica.tropa_parada(tela.partida, Fabrica.lista(fichas), Posicao.na_rota(0, 10.0))
		assert_eq(tropa.id, 10, "ajuste o número de tropas de enchimento")
		assert_eq(tela.partida.mover_tropa(tropa.id, Vector2(-15, 0)), Recusa.NENHUMA)
		tela._selecao.tropa = tropa.id
		tela._process(0.0)
		await wait_process_frames(1)
		var faixa: Control = tela.get_node("%FaixaDaSelecao")
		var texto: Label = tela.get_node("%TextoDaSelecao")
		assert_true(texto.text.ends_with("andando (não luta até chegar)"), texto.text)
		assert_eq(texto.get_line_count(), 2, "duas linhas em %d" % altura)
		var primeiro := faixa.get_global_rect()
		var rect := primeiro
		assert_true(Rect2(0, 0, 1080, altura).encloses(rect), "dentro da tela em %d" % altura)
		assert_false(rect.intersects(tela.get_node("%BarraDoTopo").get_global_rect()), "fora da barra do topo em %d" % altura)
		var sinalizadores: Array[Node] = tela.get_node("%Sinalizadores").get_children()
		assert_gt(sinalizadores.size(), 0, "há sinalizador para conferir em %d (antes da 1ª onda há o de começar)" % altura)
		assert_true((sinalizadores[0] as Control).visible, "e ele está visível em %d" % altura)
		for sinalizador: Button in tela.get_node("%Sinalizadores").get_children():
			assert_false(rect.intersects(sinalizador.get_global_rect()), "%s fora da faixa em %d" % [sinalizador.name, altura])
		await wait_process_frames(1)
		tela._process(0.0)
		await wait_process_frames(1)
		assert_eq(faixa.get_global_rect(), primeiro, "a altura não muda do 1º para o 2º quadro em %d" % altura)


func test_o_texto_usa_o_singular_so_com_uma_unidade_da_linha() -> void:
	var tela := await _montar()
	var tropa := _tropa_no_ponto(tela, 1)
	tela.tocar_no_mapa(_centro(tela, tropa))
	tropa.unidades.pop_front()
	for i in tropa.unidades.size():
		if tropa.unidades[i].ficha.linha == FichaUnidade.Linha.ARQUEIRO:
			tropa.unidades.remove_at(i)
			break
	tela._process(0.05)
	assert_eq(tela.get_node("%TextoDaSelecao").text, "Tropa 1 · 2 Infantarias, 1 Arqueiro")
