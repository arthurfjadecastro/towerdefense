extends "res://testes/apoio/base_de_tela.gd"
# Mover a tropa arrastando o dedo (#205) e a ordem de ataque com as espadas cruzadas (#238; desenho
# confirmado pelo John no chat em 12/12/2026). Apertar numa tropa e arrastar mais de 24 px mostra a
# linha da tropa até o dedo; soltar no chão manda a tropa para lá. Com o dedo sobre um inimigo aparecem
# as espadas cruzadas, e soltar é ordem de ataque. Com uma tropa selecionada, tocar num inimigo também.

const Fabrica := preload("res://testes/apoio/fabrica.gd")
const TropaNoPonto := preload("res://testes/apoio/tropa_no_ponto.gd")
const ToqueDireto := preload("res://testes/apoio/toque_direto.gd")
const CENA := preload("res://telas/partida/tela_partida.tscn")
## Onde a tropa fica parada: rota 0, s = 10.
const PONTO := Vector2(0, -15)
## Um ponto de chão vazio, longe da tropa: rota 0, s = 3.
const CHAO := Vector2(0, -22)

var _vp: SubViewport


func _montar() -> TelaPartida:
	_vp = SubViewport.new()
	_vp.size = Vector2i(1080, 1920)
	add_child_autofree(_vp)
	var tela: TelaPartida = CENA.instantiate()
	tela.configurar_fase(Fabrica.fase_de_teste())
	tela.configurar_cartas(Fabrica.lista([Fabrica.infantaria(), Fabrica.arqueiro(), Fabrica.cavalaria()]))
	_vp.add_child(tela)
	tela.set_process(false)
	await wait_process_frames(2)
	return tela


func _tropa(tela: TelaPartida) -> Tropa:
	assert_eq(tela.partida.comprar_preset(0), Recusa.NENHUMA)
	var tropa := TropaNoPonto.parar_no_ponto(tela.partida, tela.partida.tropas.em_campo.back(), PONTO)
	tela._process(0.0)
	return tropa


## Um inimigo parado na rota 1, em s = 5 (ponto (-20, 0)), já desenhado.
func _inimigo(tela: TelaPartida) -> Inimigo:
	var inimigo := tela.partida.criar_inimigo(Fabrica.inimigo(), 1)
	inimigo.s = 5.0
	tela._process(0.0)
	return inimigo


func _centro_da_tropa(tela: TelaPartida, tropa: Tropa) -> Vector2:
	return tela.desenho_de_tropas.area_na_tela(tropa, tela.vista.camera).get_center()


func _centro_do_inimigo(tela: TelaPartida, inimigo: Inimigo) -> Vector2:
	return tela.desenho.area_na_tela(inimigo, tela.vista.camera).get_center()


func _comandos(tela: TelaPartida, nome: StringName) -> Array[Comando]:
	var lista: Array[Comando] = []
	for comando in tela.partida.comandos:
		if comando.nome == nome:
			lista.append(comando)
	return lista


## Ordens de mover e de atacar (a compra também é comando).
func _ordens(tela: TelaPartida) -> int:
	return _comandos(tela, &"mover_tropa").size() + _comandos(tela, &"atacar_inimigo").size()


## Aperta em `de`, arrasta em `passos` movimentos até `ate`, sem soltar.
func _arrastar(tela: TelaPartida, de: Vector2, ate: Vector2, passos := 4) -> void:
	tela.tocar_no_mapa(de)
	for i in passos:
		tela.mover_o_dedo(de.lerp(ate, float(i + 1) / passos))


# O arrasto

func test_arrastar_e_soltar_no_chao_manda_a_tropa_para_la() -> void:
	var tela := await _montar()
	var tropa := _tropa(tela)
	var destino := tela.vista.na_tela(CHAO)
	_arrastar(tela, _centro_da_tropa(tela, tropa), destino)
	assert_true(tela.mira_do_arrasto.linha_visivel(), "a linha da tropa até o dedo")
	assert_false(tela.mira_do_arrasto.espadas_visiveis())
	assert_eq(tela.tropa_selecionada, tropa.id, "a tropa arrastada fica selecionada: o raio aparece")
	tela.soltar_o_dedo(destino)
	var ordens := _comandos(tela, &"mover_tropa")
	assert_eq(ordens.size(), 1)
	assert_eq(ordens[0].dados["tropa"], tropa.id)
	var esperado := tela.partida.mapa.posicao_mais_proxima(tela.vista.no_mapa(destino))
	assert_eq(tropa.ponto_de_defesa.rota, esperado.rota)
	assert_almost_eq(tropa.ponto_de_defesa.s, esperado.s, 0.0001)
	assert_false(tela.mira_do_arrasto.linha_visivel(), "solto, a linha some")
	assert_eq(tela.tropa_selecionada, 0, "como no toque, a ordem solta a seleção")
	# Mudou em 12/12/2026, pedido do John (#264): o caminho só aparece com a tropa selecionada; antes
	# a ordem mostrava o caminho, depois, solta a seleção, ele não aparece.
	tela._process(0.0)
	assert_false(tela.desenho_da_selecao.caminho_visivel(), "sem seleção, sem caminho")


func test_ate_24_px_e_toque_e_nao_arrasto() -> void:
	var tela := await _montar()
	var tropa := _tropa(tela)
	var centro := _centro_da_tropa(tela, tropa)
	_arrastar(tela, centro, centro + Vector2(24, 0))
	assert_false(tela.mira_do_arrasto.linha_visivel())
	tela.soltar_o_dedo(centro + Vector2(24, 0))
	assert_eq(_ordens(tela), 0)
	assert_eq(tela.tropa_selecionada, tropa.id, "o toque curto só seleciona, como antes")


func test_passando_de_24_px_vira_arrasto() -> void:
	var tela := await _montar()
	var tropa := _tropa(tela)
	var centro := _centro_da_tropa(tela, tropa)
	_arrastar(tela, centro, centro + Vector2(25, 0), 1)
	assert_true(tela.mira_do_arrasto.linha_visivel())


func test_arrastar_a_tropa_ja_selecionada_continua_com_ela() -> void:
	var tela := await _montar()
	var tropa := _tropa(tela)
	var centro := _centro_da_tropa(tela, tropa)
	tela.tocar_no_mapa(centro)
	tela.soltar_o_dedo(centro)
	assert_eq(tela.tropa_selecionada, tropa.id)
	var destino := tela.vista.na_tela(CHAO)
	_arrastar(tela, centro, destino)
	assert_eq(tela.tropa_selecionada, tropa.id, "o apertar tirou a seleção, o arrasto a devolve")
	tela.soltar_o_dedo(destino)
	assert_eq(_comandos(tela, &"mover_tropa").size(), 1)


func test_soltar_na_barra_do_topo_cancela() -> void:
	var tela := await _montar()
	var tropa := _tropa(tela)
	var na_barra := Vector2(540, 20)
	_arrastar(tela, _centro_da_tropa(tela, tropa), na_barra)
	tela.soltar_o_dedo(na_barra)
	assert_eq(_ordens(tela), 0)
	assert_false(tela.mira_do_arrasto.linha_visivel())


func test_soltar_no_corpo_do_castelo_manda_ao_portao() -> void:
	var tela := await _montar()
	var tropa := _tropa(tela)
	var castelo := ToqueDireto.ponto_do_castelo(tela)
	_arrastar(tela, _centro_da_tropa(tela, tropa), castelo)
	tela.soltar_o_dedo(castelo)
	assert_eq(_comandos(tela, &"mover_tropa").size(), 1)
	assert_true(tropa.ponto_de_defesa.esta_no_castelo())
	assert_false((tela.get_node("%PainelDoCastelo") as Control).visible, "o painel não abre")


func test_em_pausa_tatica_o_arrasto_nao_mostra_nem_manda() -> void:
	var tela := await _montar()
	var tropa := _tropa(tela)
	tela.partida.relogio.pausar_tatica()
	var destino := tela.vista.na_tela(CHAO)
	_arrastar(tela, _centro_da_tropa(tela, tropa), destino)
	assert_false(tela.mira_do_arrasto.linha_visivel())
	tela.soltar_o_dedo(destino)
	assert_eq(_ordens(tela), 0)


func test_pausa_no_meio_do_arrasto_cancela() -> void:
	var tela := await _montar()
	var tropa := _tropa(tela)
	var destino := tela.vista.na_tela(CHAO)
	_arrastar(tela, _centro_da_tropa(tela, tropa), destino)
	tela.partida.relogio.pausar_tatica()
	tela._process(0.0)
	assert_false(tela.mira_do_arrasto.linha_visivel())
	tela.partida.relogio.retomar()
	tela.soltar_o_dedo(destino)
	assert_eq(_ordens(tela), 0)


func test_arrastar_a_partir_do_chao_nao_e_arrasto() -> void:
	var tela := await _montar()
	_tropa(tela)
	var de := tela.vista.na_tela(CHAO)
	_arrastar(tela, de, de + Vector2(200, 0))
	assert_false(tela.mira_do_arrasto.linha_visivel())


# As espadas cruzadas e a ordem de ataque

func test_com_o_dedo_sobre_o_inimigo_aparecem_as_espadas_e_soltar_ataca() -> void:
	var tela := await _montar()
	var tropa := _tropa(tela)
	var inimigo := _inimigo(tela)
	var sobre := _centro_do_inimigo(tela, inimigo)
	_arrastar(tela, _centro_da_tropa(tela, tropa), sobre)
	assert_true(tela.mira_do_arrasto.espadas_visiveis())
	assert_eq(tela.mira_do_arrasto.inimigo_na_mira, inimigo.id)
	tela.soltar_o_dedo(sobre)
	var ataques := _comandos(tela, &"atacar_inimigo")
	assert_eq(ataques.size(), 1)
	assert_eq(ataques[0].dados["inimigo"], inimigo.id)
	assert_eq(ataques[0].dados["tropa"], tropa.id)
	assert_true(_comandos(tela, &"mover_tropa").is_empty(), "ataque, não movimento")
	assert_eq(tropa.alvo_da_ordem, inimigo.id)
	assert_false(tela.mira_do_arrasto.espadas_visiveis())
	# Mudou em 12/12/2026, pedido do John (#264): o caminho só aparece com a tropa selecionada; antes
	# a ordem de ataque mostrava o caminho até o ponto de encontro, depois não.
	tela._process(0.0)
	assert_false(tela.desenho_da_selecao.caminho_visivel(), "sem seleção, sem caminho")


func test_saindo_de_cima_do_inimigo_as_espadas_somem() -> void:
	var tela := await _montar()
	var tropa := _tropa(tela)
	var inimigo := _inimigo(tela)
	_arrastar(tela, _centro_da_tropa(tela, tropa), _centro_do_inimigo(tela, inimigo))
	var destino := tela.vista.na_tela(CHAO)
	tela.mover_o_dedo(destino)
	assert_false(tela.mira_do_arrasto.espadas_visiveis())
	assert_eq(tela.mira_do_arrasto.inimigo_na_mira, 0)
	tela.soltar_o_dedo(destino)
	assert_eq(_comandos(tela, &"mover_tropa").size(), 1, "sem o ícone, é só movimento")
	assert_true(_comandos(tela, &"atacar_inimigo").is_empty())


func test_com_tropa_selecionada_tocar_no_inimigo_ataca() -> void:
	var tela := await _montar()
	var tropa := _tropa(tela)
	var inimigo := _inimigo(tela)
	tela.tocar_no_mapa(_centro_da_tropa(tela, tropa))
	tela.soltar_o_dedo(_centro_da_tropa(tela, tropa))
	tela.tocar_no_mapa(_centro_do_inimigo(tela, inimigo))
	var ataques := _comandos(tela, &"atacar_inimigo")
	assert_eq(ataques.size(), 1)
	assert_eq(ataques[0].dados["inimigo"], inimigo.id)
	assert_eq(tela.tropa_selecionada, 0)


func test_sem_tropa_selecionada_tocar_no_inimigo_nao_faz_nada() -> void:
	var tela := await _montar()
	_tropa(tela)
	var inimigo := _inimigo(tela)
	tela.tocar_no_mapa(_centro_do_inimigo(tela, inimigo))
	assert_eq(_ordens(tela), 0)


# Pelo dedo de verdade: apertar, arrastar e soltar chegam à tela como eventos de mouse.

func test_pelos_eventos_de_mouse() -> void:
	var tela := await _montar()
	var tropa := _tropa(tela)
	var inimigo := _inimigo(tela)
	var de := _centro_da_tropa(tela, tropa)
	var ate := _centro_do_inimigo(tela, inimigo)
	await wait_process_frames(1)
	var apertar := InputEventMouseButton.new()
	apertar.button_index = MOUSE_BUTTON_LEFT
	apertar.pressed = true
	apertar.position = de
	apertar.global_position = de
	_vp.push_input(apertar)
	for i in 4:
		var movimento := InputEventMouseMotion.new()
		movimento.button_mask = MOUSE_BUTTON_MASK_LEFT
		movimento.position = de.lerp(ate, float(i + 1) / 4.0)
		movimento.global_position = movimento.position
		_vp.push_input(movimento)
	assert_true(tela.mira_do_arrasto.espadas_visiveis())
	var soltar := InputEventMouseButton.new()
	soltar.button_index = MOUSE_BUTTON_LEFT
	soltar.pressed = false
	soltar.position = ate
	soltar.global_position = ate
	_vp.push_input(soltar)
	await wait_process_frames(1)
	assert_eq(_comandos(tela, &"atacar_inimigo").size(), 1)


func test_com_inimigo_em_cima_da_tropa_tocar_nela_continua_deselecionando() -> void:
	var tela := await _montar()
	var tropa := _tropa(tela)
	# Um inimigo no mesmo ponto da tropa (rota 0, s = 10), como na luta.
	var inimigo := tela.partida.criar_inimigo(Fabrica.inimigo(), 0)
	inimigo.s = 10.0
	tela._process(0.0)
	var centro := _centro_da_tropa(tela, tropa)
	tela.tocar_no_mapa(centro)
	tela.soltar_o_dedo(centro)
	assert_eq(tela.tropa_selecionada, tropa.id)
	tela.tocar_no_mapa(centro)
	tela.soltar_o_dedo(centro)
	assert_eq(tela.tropa_selecionada, 0, "o toque na tropa é dela, não ataque")
	assert_eq(_ordens(tela), 0)


# A junção (#264, pedido do John em 12/12/2026): arrastar uma tropa sobre outra parada no ponto dela, ou,
# com uma tropa selecionada, apertar em outra parada, mostra os dois anéis unidos; soltar com eles à
# vista junta as duas. Soltar ao lado, fora da outra, não junta.

## A segunda tropa, parada na rota 0 em s = 17.
const OUTRO_PONTO := Vector2(0, -8)


func _duas_tropas(tela: TelaPartida) -> Array[Tropa]:
	var primeira := _tropa(tela)
	assert_eq(tela.partida.comprar_preset(0), Recusa.NENHUMA)
	var segunda := TropaNoPonto.parar_no_ponto(tela.partida, tela.partida.tropas.em_campo.back(), OUTRO_PONTO)
	tela._process(0.0)
	return [primeira, segunda]


func _rodar_ate_sair(tela: TelaPartida, tropa: Tropa) -> void:
	for _passo in 600:
		if tela.partida.tropas.por_id(tropa.id) == null:
			return
		tela.partida.avancar_passo()


func test_arrastar_sobre_outra_tropa_mostra_os_aneis_e_soltar_junta() -> void:
	var tela := await _montar()
	var tropas := _duas_tropas(tela)
	var unidades := tropas[0].unidades.size() + tropas[1].unidades.size()
	var sobre := _centro_da_tropa(tela, tropas[1])
	_arrastar(tela, _centro_da_tropa(tela, tropas[0]), sobre)
	assert_true(tela.mira_do_arrasto.juncao_visivel(), "os anéis unidos aparecem")
	assert_eq(tela.mira_do_arrasto.tropa_na_juncao, tropas[1].id)
	assert_false(tela.mira_do_arrasto.espadas_visiveis())
	assert_lt(tela.mira_do_arrasto.centro_da_juncao().y, sobre.y, "acima do dedo")
	tela.soltar_o_dedo(sobre)
	assert_eq(_comandos(tela, &"juntar_tropas").size(), 1, "soltar com os anéis junta")
	assert_eq(_comandos(tela, &"mover_tropa").size(), 0)
	assert_false(tela.mira_do_arrasto.linha_visivel())
	_rodar_ate_sair(tela, tropas[0])
	assert_null(tela.partida.tropas.por_id(tropas[0].id), "a arrastada se juntou")
	assert_eq(tropas[1].unidades.size(), unidades, "a outra ficou com todas")


## Pedido do John em 26/12/2026: a junção vai até 30 unidades; acima disso o ícone não aparece e soltar não junta.
func test_acima_do_limite_da_juncao_os_aneis_nao_aparecem_e_soltar_nao_junta() -> void:
	var tela := await _montar()
	var tropas := _duas_tropas(tela)
	tela.partida.fase.limite_da_juncao = tropas[0].unidades.size() + tropas[1].unidades.size() - 1
	var sobre := _centro_da_tropa(tela, tropas[1])
	_arrastar(tela, _centro_da_tropa(tela, tropas[0]), sobre)
	assert_false(tela.mira_do_arrasto.juncao_visivel(), "sem anéis")
	assert_true(tela.mira_do_arrasto.linha_visivel(), "a linha do arrasto continua")
	tela.soltar_o_dedo(sobre)
	assert_eq(_comandos(tela, &"juntar_tropas").size(), 0)
	assert_eq(_comandos(tela, &"mover_tropa").size(), 1, "solta como quem só move")


func test_saindo_de_cima_da_outra_tropa_os_aneis_somem_e_soltar_ao_lado_so_move() -> void:
	var tela := await _montar()
	var tropas := _duas_tropas(tela)
	_arrastar(tela, _centro_da_tropa(tela, tropas[0]), _centro_da_tropa(tela, tropas[1]))
	assert_true(tela.mira_do_arrasto.juncao_visivel())
	var ao_lado := tela.vista.na_tela(CHAO)
	tela.mover_o_dedo(ao_lado)
	assert_false(tela.mira_do_arrasto.juncao_visivel(), "fora da outra, sem anéis")
	assert_true(tela.mira_do_arrasto.linha_visivel(), "a linha continua")
	tela.soltar_o_dedo(ao_lado)
	assert_eq(_comandos(tela, &"juntar_tropas").size(), 0)
	assert_eq(_comandos(tela, &"mover_tropa").size(), 1, "só a ordem de mover")


## Mudou em 13/12/2026, pedido do John (#264: "só arrastar junta"): antes, com uma tropa selecionada,
## tocar em outra parada mostrava os anéis e soltar nela juntava; depois o toque troca a seleção, como
## antes da junção, e juntar é só arrastando uma sobre a outra.
func test_com_tropa_selecionada_tocar_em_outra_parada_troca_a_selecao_e_nao_junta() -> void:
	var tela := await _montar()
	var tropas := _duas_tropas(tela)
	var primeira := _centro_da_tropa(tela, tropas[0])
	tela.tocar_no_mapa(primeira)
	tela.soltar_o_dedo(primeira)
	assert_eq(tela.tropa_selecionada, tropas[0].id)
	var segunda := _centro_da_tropa(tela, tropas[1])
	tela.tocar_no_mapa(segunda)
	assert_false(tela.mira_do_arrasto.juncao_visivel(), "o toque não mostra os anéis")
	tela.soltar_o_dedo(segunda)
	assert_eq(_comandos(tela, &"juntar_tropas").size(), 0, "o toque não junta")
	assert_eq(tela.tropa_selecionada, tropas[1].id, "a seleção troca para a tocada")


func test_sobre_tropa_em_marcha_nao_aparecem_os_aneis() -> void:
	var tela := await _montar()
	var tropas := _duas_tropas(tela)
	assert_eq(tela.partida.mover_tropa(tropas[1].id, Vector2(0, -24)), Recusa.NENHUMA)
	tela.partida.avancar_passo()
	tela._process(0.0)
	_arrastar(tela, _centro_da_tropa(tela, tropas[0]), _centro_da_tropa(tela, tropas[1]))
	assert_false(tela.mira_do_arrasto.juncao_visivel(), "só junta com tropa parada no ponto dela")


func test_em_pausa_tatica_apertar_em_outra_tropa_seleciona_sem_aneis() -> void:
	var tela := await _montar()
	var tropas := _duas_tropas(tela)
	var primeira := _centro_da_tropa(tela, tropas[0])
	tela.tocar_no_mapa(primeira)
	tela.soltar_o_dedo(primeira)
	tela.partida.relogio.pausar_tatica()
	var segunda := _centro_da_tropa(tela, tropas[1])
	tela.tocar_no_mapa(segunda)
	assert_false(tela.mira_do_arrasto.juncao_visivel())
	tela.soltar_o_dedo(segunda)
	assert_eq(_comandos(tela, &"juntar_tropas").size(), 0)
	assert_eq(tela.tropa_selecionada, tropas[1].id, "em pausa, o toque só troca a seleção")
