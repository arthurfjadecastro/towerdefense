extends "res://testes/apoio/base_de_tela.gd"
# A tropa escolhida responde "Sim, senhor!" e grita ao receber ordem de ataque, na voz do John (pedido dele em
# 27/12/2026).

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


func test_a_tropa_responde_ao_toque_e_cala_ao_perder_a_selecao_ou_andar() -> void:
	var tela := await _montar()
	var tropa := _tropa(tela)
	tela.tocar_no_mapa(_centro(tela, tropa))
	assert_eq(ouvidos, [&"sim_senhor"] as Array[StringName])
	tela.tocar_no_mapa(_centro(tela, tropa))
	assert_eq(tela._selecao.tropa, 0)
	assert_eq(ouvidos.size(), 1, "tirar a seleção é calado")
	tela._selecao.selecionar(tropa.id)
	ouvidos.clear()
	tela._selecao.ordenar(Vector2(0, -22))
	assert_eq(ouvidos, [] as Array[StringName])


func test_o_arrasto_ate_o_inimigo_responde_uma_vez_e_grita() -> void:
	var tela := await _montar()
	var tropa := _tropa(tela)
	var alvo := _inimigo(tela)
	var de := _centro(tela, tropa)
	tela.tocar_no_mapa(de)
	for i in 4:
		tela.mover_o_dedo(de.lerp(alvo, (i + 1) / 4.0))
	assert_eq(ouvidos, [&"sim_senhor"] as Array[StringName])
	tela.soltar_o_dedo(alvo)
	assert_eq(ouvidos, [&"sim_senhor", &"grito_de_guerra"] as Array[StringName])


func test_o_grito_cala_a_resposta_e_a_resposta_nao_corta_o_grito() -> void:
	var tela := await _montar()
	var tropa := _tropa(tela)
	var alvo := _inimigo(tela)
	tela.tocar_no_mapa(_centro(tela, tropa))
	tela.tocar_no_mapa(alvo)
	assert_eq(ouvidos, [&"sim_senhor", &"grito_de_guerra"] as Array[StringName])
	var fala: AudioStreamPlayer = tela._sons._vozes[SonsDaPartida.Grupo.FALA][0]
	var grito: AudioStreamPlayer = tela._sons._vozes[SonsDaPartida.Grupo.GRITO][0]
	assert_true(grito.playing and not fala.playing)
	tela._sons.tocar(&"sim_senhor", Time.get_ticks_msec() + 1000)
	assert_true(grito.playing and fala.playing)


func test_a_resposta_nova_cala_a_anterior_e_o_combate_nao_a_impede() -> void:
	var tela := await _montar()
	for i in 20:
		tela._sons.tocar(&"golpe", 100000 + i * 1000)
	ouvidos.clear()
	tela._sons.tocar(&"sim_senhor", 200000)
	tela._sons.tocar(&"sim_senhor", 201000)
	assert_eq(ouvidos.size(), 2)


func test_o_heroi_usa_as_mesmas_gravacoes_mais_graves() -> void:
	var tela := await _montar()
	tela._process(0.0)
	(tela.get_node("%RetratoDoHeroi") as RetratoDoHeroi).heroi_tocado.emit(tela.partida.heroi.tropa().id)
	var fala: AudioStreamPlayer = tela._sons._vozes[SonsDaPartida.Grupo.FALA][0]
	assert_eq(fala.stream, SonsDaPartida.ARQUIVOS["sim_senhor"])
	assert_almost_eq(fala.pitch_scale, SonsDaPartida.ALTURA_DO_HEROI, 0.001)
	tela.tocar_no_mapa(_inimigo(tela))
	assert_eq(ouvidos, [&"sim_senhor_do_heroi", &"grito_do_heroi"] as Array[StringName])


func test_o_castelo_e_a_torre_fazem_o_mesmo_som_ao_toque() -> void:
	var tela := await _montar()
	tela.tocar_no_mapa(tela.vista.area_do_castelo_na_tela().get_center())
	assert_true(tela.get_node("%PainelDoCastelo").visible)
	assert_eq(ouvidos, [&"castelo"] as Array[StringName])
	tela._paineis.fechar()
	tela.tocar_no_mapa(tela.vista.na_tela(tela.partida.mapa.pontos_de_torre[0]))
	assert_eq(ouvidos, [&"castelo", &"torre"] as Array[StringName])
	assert_eq(SonsDaPartida.EFEITOS[&"torre"]["arquivos"], SonsDaPartida.EFEITOS[&"castelo"]["arquivos"])
	var agora := Time.get_ticks_msec() + 1000
	for i in 5:
		tela._sons.tocar(&"torre", agora + i * 200)
	assert_eq(ouvidos.size(), 7, "toques seguidos soam todos")


func test_com_os_efeitos_desligados_ninguem_responde() -> void:
	var tela := await _montar()
	tela._sons._guarda.efeitos = false
	tela.tocar_no_mapa(_centro(tela, _tropa(tela)))
	assert_eq(ouvidos, [] as Array[StringName])
