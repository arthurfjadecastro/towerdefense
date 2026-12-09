extends "res://testes/apoio/base_de_tela.gd"
# O botão do painel da onda liga e desliga pela recusa do núcleo (`recusa_de_pedir_onda`), não por
# regra da tela (GDD §3.1 e §3.2).

const Fabrica := preload("res://testes/apoio/fabrica.gd")
const CENA := preload("res://telas/partida/tela_partida.tscn")


func _montar() -> TelaPartida:
	var vp := SubViewport.new()
	vp.size = Vector2i(1080, 1920)
	add_child_autofree(vp)
	var grupos: Array[FichaGrupoDeOnda] = []
	for rota in 3:
		grupos.append(Fabrica.grupo(Fabrica.inimigo(), 2, rota, 0.0, 1.0))
	var ondas: Array[FichaOnda] = [Fabrica.onda(grupos), Fabrica.onda(grupos)]
	var tela: TelaPartida = CENA.instantiate()
	tela.configurar_fase(Fabrica.fase_com_ondas(ondas, 10.0))
	vp.add_child(tela)
	tela.set_process(false)
	await wait_process_frames(2)
	return tela


func test_antes_da_primeira_onda_o_botao_comeca_e_esta_ligado() -> void:
	var tela := await _montar()
	tela.tocar_sinalizador(0, 1000)
	var botao: Button = tela.get_node("%BotaoDaOnda")
	assert_eq(botao.text, "Começar")
	assert_false(botao.disabled)
	assert_eq(tela.partida.recusa_de_pedir_onda(), Recusa.NENHUMA)


func test_com_o_jogo_em_pausa_pelo_menu_o_botao_fica_desligado_e_volta_ao_continuar() -> void:
	var tela := await _montar()
	tela.tocar_sinalizador(0, 1000)
	var botao: Button = tela.get_node("%BotaoDaOnda")
	tela._pausas.abrir_o_menu()
	assert_eq(tela.partida.recusa_de_pedir_onda(), Recusa.PAUSA, "o núcleo recusa")
	tela._process(0.05)
	assert_true(botao.disabled, "a tela espelha a recusa")
	tela.get_node("%BotaoContinuar").pressed.emit()
	tela._process(0.05)
	assert_false(botao.disabled)
