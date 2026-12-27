extends "res://testes/apoio/base_de_tela.gd"
# A tropa e o herói respondem ao toque e à ordem e, mandados atacar, gritam (pedido do John em
# 27/12/2026). Mudou no mesmo dia, pedido dele ("uma voz ao clicar e outro após a execução do comando"): antes escolher a
# tropa era calado.

const Fabrica := preload("res://testes/apoio/fabrica.gd")
const TropaNoPonto := preload("res://testes/apoio/tropa_no_ponto.gd")
const CENA := preload("res://telas/partida/tela_partida.tscn")

var ouvidos: Array[StringName] = []


func _montar() -> TelaPartida:
	var vp := SubViewport.new()
	vp.size = Vector2i(1080, 1920)
	add_child_autofree(vp)
	var tela: TelaPartida = CENA.instantiate()
	tela.configurar_fase(Fabrica.fase_com_heroi())
	tela.configurar_cartas(Fabrica.lista([Fabrica.infantaria(), Fabrica.arqueiro(), Fabrica.cavalaria()]))
	vp.add_child(tela)
	tela.set_process(false)
	await wait_process_frames(2)
	ouvidos = []
	tela._sons.tocou.connect(func(nome: StringName) -> void: ouvidos.append(nome))
	return tela


func _tropa(tela: TelaPartida) -> Tropa:
	assert_eq(tela.partida.comprar_preset(0), Recusa.NENHUMA)
	var tropa := TropaNoPonto.parar_no_ponto(tela.partida, tela.partida.tropas.em_campo.back(), Vector2(0, -15))
	tela._process(0.0)
	return tropa


func _inimigo(tela: TelaPartida) -> Vector2:
	var inimigo := tela.partida.criar_inimigo(Fabrica.inimigo(), 1)
	inimigo.s = 5.0
	tela._process(0.0)
	return tela.desenho.area_na_tela(inimigo, tela.vista.camera).get_center()


func _centro(tela: TelaPartida, tropa: Tropa) -> Vector2:
	return tela.desenho_de_tropas.area_na_tela(tropa, tela.vista.camera).get_center()


func test_a_tropa_responde_ao_toque_e_de_novo_com_outra_voz_a_ordem() -> void:
	var tela := await _montar()
	var tropa := _tropa(tela)
	tela.tocar_no_mapa(_centro(tela, tropa))
	assert_eq(tela._selecao.tropa, tropa.id)
	assert_eq(ouvidos, [&"escolhida"] as Array[StringName])
	var fala: AudioStreamPlayer = tela._sons._vozes[SonsDaPartida.Grupo.FALA][0]
	var ao_toque := fala.stream
	tela._selecao.ordenar(Vector2(0, -22))
	assert_eq(ouvidos, [&"escolhida", &"a_caminho"] as Array[StringName])
	assert_ne(fala.stream, ao_toque, "outra voz")


func test_largar_a_tropa_e_calado() -> void:
	var tela := await _montar()
	var tropa := _tropa(tela)
	tela.tocar_no_mapa(_centro(tela, tropa))
	tela.tocar_no_mapa(_centro(tela, tropa))
	assert_eq(tela._selecao.tropa, 0)
	assert_eq(ouvidos, [&"escolhida"] as Array[StringName])


func test_a_ordem_recusada_e_calada() -> void:
	var tela := await _montar()
	var tropa := _tropa(tela)
	tela._selecao.selecionar(tropa.id)
	tela.partida.relogio.pausar_tatica()
	tela._selecao.ordenar(Vector2(0, -22))
	assert_eq(ouvidos, [] as Array[StringName])


func test_juntar_duas_tropas_responde() -> void:
	var tela := await _montar()
	var tropa := _tropa(tela)
	assert_eq(tela.partida.comprar_preset(0), Recusa.NENHUMA)
	var outra := TropaNoPonto.parar_no_ponto(tela.partida, tela.partida.tropas.em_campo.back(), Vector2(0, -22))
	tela._process(0.0)
	tela._selecao.selecionar(tropa.id)
	tela._selecao.juntar(outra.id)
	assert_eq(ouvidos, [&"a_caminho"] as Array[StringName])


func test_o_arrasto_ate_o_inimigo_responde_ao_toque_e_grita_no_fim() -> void:
	var tela := await _montar()
	var tropa := _tropa(tela)
	var alvo := _inimigo(tela)
	var de := _centro(tela, tropa)
	tela.tocar_no_mapa(de)
	for i in 4:
		tela.mover_o_dedo(de.lerp(alvo, (i + 1) / 4.0))
	assert_eq(ouvidos, [&"escolhida"] as Array[StringName])
	tela.soltar_o_dedo(alvo)
	assert_eq(ouvidos, [&"escolhida", &"grito_de_guerra"] as Array[StringName])


func test_o_grito_cala_a_resposta_e_a_resposta_nao_corta_o_grito() -> void:
	var tela := await _montar()
	var agora := Time.get_ticks_msec() + 1000
	var fala: AudioStreamPlayer = tela._sons._vozes[SonsDaPartida.Grupo.FALA][0]
	var grito: AudioStreamPlayer = tela._sons._vozes[SonsDaPartida.Grupo.GRITO][0]
	tela._sons.tocar(&"a_caminho", agora)
	tela._sons.tocar(&"grito_de_guerra", agora + 100)
	assert_true(grito.playing and not fala.playing)
	tela._sons.tocar(&"a_caminho", agora + 1000)
	assert_true(grito.playing and fala.playing)


func test_a_resposta_nova_cala_a_anterior_e_o_combate_nao_a_impede() -> void:
	var tela := await _montar()
	for i in 20:
		tela._sons.tocar(&"golpe", 100000 + i * 1000)
	ouvidos.clear()
	tela._sons.tocar(&"a_caminho", 200000)
	tela._sons.tocar(&"a_caminho", 201000)
	assert_eq(ouvidos.size(), 2)


func test_o_heroi_responde_mais_grave_e_grita_na_voz_normal() -> void:
	var tela := await _montar()
	tela._process(0.0)
	var heroi := tela.partida.heroi.tropa().id
	tela.tocar_no_mapa(_centro(tela, tela.partida.heroi.tropa()))
	assert_eq(ouvidos, [&"heroi_escolhido"] as Array[StringName])
	var fala: AudioStreamPlayer = tela._sons._vozes[SonsDaPartida.Grupo.FALA][0]
	assert_almost_eq(fala.pitch_scale, SonsDaPartida.ALTURA_DO_HEROI, 0.001)
	tela._selecao.ordenar(Vector2(0, -22))
	assert_eq(fala.stream, SonsDaPartida.ARQUIVOS["sim_senhor"])
	assert_almost_eq(fala.pitch_scale, SonsDaPartida.ALTURA_DO_HEROI_NA_ORDEM, 0.001)
	tela._selecao.selecionar(heroi)
	tela.tocar_no_mapa(_inimigo(tela))
	assert_eq(ouvidos, [&"heroi_escolhido", &"sim_senhor_do_heroi", &"grito_do_heroi"] as Array[StringName])
	assert_almost_eq((tela._sons._vozes[SonsDaPartida.Grupo.GRITO][0] as AudioStreamPlayer).pitch_scale, 1.0, 0.001)


func test_o_heroi_responde_tambem_ao_toque_no_retrato() -> void:
	var tela := await _montar()
	tela._process(0.0)
	var heroi := tela.partida.heroi.tropa().id
	tela._retrato.heroi_tocado.emit(heroi)
	assert_eq(tela._selecao.tropa, heroi)
	assert_eq(ouvidos, [&"heroi_escolhido"] as Array[StringName])


## Numa luta grande, com todas as vozes de combate ocupadas, a catapulta e a pedra dela ainda se ouvem.
func test_o_combate_cheio_nao_cala_a_catapulta_nem_a_pedra() -> void:
	var tela := await _montar()
	for i in 20:
		tela._sons.tocar(&"golpe", 100000 + i * 1000)
	ouvidos.clear()
	tela._sons.tocar(&"catapulta", 200000)
	tela._sons.tocar(&"pedra", 200000)
	assert_eq(ouvidos, [&"catapulta", &"pedra"] as Array[StringName])


func test_o_castelo_e_a_torre_soam_ao_toque_cada_um_com_o_seu_som() -> void:
	var tela := await _montar()
	tela.tocar_no_mapa(tela.vista.centro_do_castelo_na_tela().get_center())
	assert_true(tela.get_node("%PainelDoCastelo").visible)
	assert_eq(ouvidos, [&"castelo"] as Array[StringName])
	tela._paineis.fechar()
	tela.tocar_no_mapa(tela.vista.na_tela(tela.partida.mapa.pontos_de_torre[0]))
	assert_eq(ouvidos, [&"castelo", &"torre"] as Array[StringName])
	# Mudou em 27/12/2026, pedido do John: o sino é só do castelo; as torres ficam com o som de antes.
	assert_ne(SonsDaPartida.EFEITOS[&"torre"]["arquivos"], SonsDaPartida.EFEITOS[&"castelo"]["arquivos"])
	var agora := Time.get_ticks_msec() + 1000
	for i in 5:
		tela._sons.tocar(&"torre", agora + i * 200)
	assert_eq(ouvidos.size(), 7, "toques seguidos soam todos")


func test_com_os_efeitos_desligados_ninguem_responde() -> void:
	var tela := await _montar()
	tela._sons._guarda.efeitos = false
	tela._selecao.selecionar(_tropa(tela).id)
	tela._selecao.ordenar(Vector2(0, -22))
	assert_eq(ouvidos, [] as Array[StringName])


## Pedido do John em 27/12/2026: as tropas têm vozes gregas e persas, duas por momento; o herói fica com a voz dele.
func test_a_tropa_tem_duas_vozes_por_momento_sem_repetir_a_ultima() -> void:
	var tela := await _montar()
	var agora := Time.get_ticks_msec() + 1000
	var todas := {}
	for nome: StringName in [&"escolhida", &"a_caminho", &"grito_de_guerra"]:
		var grupo: SonsDaPartida.Grupo = SonsDaPartida.EFEITOS[nome]["grupo"]
		var ultima: AudioStream = null
		for i in 10:
			tela._sons.tocar(nome, agora + i * 1000)
			var som: AudioStream = tela._sons._vozes[grupo][0].stream
			assert_ne(som, ultima)
			ultima = som
			todas[som] = true
	assert_eq(todas.size(), 6)
	assert_false(todas.has(SonsDaPartida.ARQUIVOS["sim_senhor"]) or todas.has(SonsDaPartida.ARQUIVOS["grito_de_guerra"]))
