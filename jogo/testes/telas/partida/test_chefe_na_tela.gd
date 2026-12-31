extends "res://testes/apoio/base_de_tela.gd"
# O chefe na tela (#278; desenho confirmado pelo John em 16/12/2026): o Aquiles leva o nome em cima; com tropa
# selecionada, o toque é ordem de ataque. Mudou em 26/12/2026, pedido do John: o card dele, antes embaixo, virou o
# painel de informação à esquerda (test_painel_de_informacao.gd). A onda dele é
# avisada antes, no painel da onda e na barra do topo.

const Fabrica := preload("res://testes/apoio/fabrica.gd")
const CENA := preload("res://telas/partida/tela_partida.tscn")

var _vp: SubViewport


func _montar() -> TelaPartida:
	_vp = SubViewport.new()
	_vp.size = Vector2i(1080, 1920)
	add_child_autofree(_vp)
	var grupos: Array[FichaGrupoDeOnda] = [Fabrica.grupo(Fabrica.inimigo(), 2, 0)]
	var tela: TelaPartida = CENA.instantiate()
	tela.configurar_fase(Fabrica.fase_com_ondas([Fabrica.onda(grupos)], 10.0))
	tela.configurar_cartas(Fabrica.lista([Fabrica.infantaria(), Fabrica.arqueiro(), Fabrica.cavalaria()]))
	_vp.add_child(tela)
	tela.set_process(false)
	await wait_process_frames(2)
	return tela


func _no(tela: TelaPartida, nome: String) -> Control:
	return tela.get_node("%" + nome)


func _quadro(tela: TelaPartida) -> void:
	tela._process(0.0)


## Um inimigo parado no meio da rota 1, já desenhado.
func _em_campo(tela: TelaPartida, ficha: FichaUnidade) -> Inimigo:
	var inimigo := tela.partida.criar_inimigo(ficha, 1)
	inimigo.s = 12.0
	_quadro(tela)
	return inimigo


func _tocar(tela: TelaPartida, inimigo: Inimigo) -> void:
	tela.tocar_no_mapa(tela.desenho.area_na_tela(inimigo, tela.vista.camera).get_center())


func test_o_chefe_leva_o_nome_em_cima() -> void:
	var tela := await _montar()
	assert_eq(tela.desenho.nome_do_chefe_visivel(), "")
	var chefe := _em_campo(tela, Fabrica.chefe())
	assert_eq(tela.desenho.nome_do_chefe_visivel(), "Aquiles")
	chefe.vida = 0.0
	tela.partida.avancar_passo()
	_quadro(tela)
	assert_eq(tela.desenho.nome_do_chefe_visivel(), "")


func test_com_tropa_selecionada_o_toque_no_chefe_e_ordem_de_ataque() -> void:
	var tela := await _montar()
	assert_eq(tela.partida.comprar_tropa(Fabrica.duas_infantarias()), Recusa.NENHUMA)
	var chefe := _em_campo(tela, Fabrica.chefe())
	tela._selecao.selecionar(tela.partida.tropas.em_campo[0].id)
	_tocar(tela, chefe)
	assert_eq(tela.partida.comandos[tela.partida.comandos.size() - 1].nome, &"atacar_inimigo")


func test_a_onda_do_chefe_e_avisada_antes() -> void:
	var grupos: Array[FichaGrupoDeOnda] = [Fabrica.grupo(Fabrica.inimigo(), 3, 0), Fabrica.grupo(Fabrica.chefe(), 1, 1)]
	# Mudou em 16/12/2026, pedido de John (#279): o aviso saiu do texto das rotas para uma linha vermelha à
	# parte no painel. Antes o texto começava por "Onda do chefe: Aquiles"; depois o aviso vem de
	# `ResumoDaOnda.aviso`.
	var onda := Fabrica.onda(grupos)
	assert_eq(ResumoDaOnda.aviso(onda), "Onda do chefe: Aquiles")
	# Mudou em 26/12/2026, pedido do John (barra do topo nova): antes "Onda 9 de 10 · Aquiles em 30 s", depois
	# a onda e o tempo em separado.
	assert_eq(BarraDoTopo.texto_da_onda(true, 9, 10), "Onda 9/10")
	assert_eq(BarraDoTopo.texto_do_tempo(30, "Aquiles"), "Aquiles 30 s")
	assert_eq(BarraDoTopo.texto_do_tempo(30), "30 s")


func test_em_furia_o_nome_o_corpo_e_o_painel_dizem() -> void:
	var tela := await _montar()
	var chefe := _em_campo(tela, Fabrica.chefe())
	chefe.em_furia = true
	_quadro(tela)
	assert_eq(tela.desenho.nome_do_chefe_visivel(), "Aquiles em fúria")
	_tocar(tela, chefe)
	_quadro(tela)
	assert_string_contains((tela.get_node("%PainelDeInformacao") as PainelDeInformacao).descricao(), PainelDeInformacao.TEXTO_DA_FURIA)
