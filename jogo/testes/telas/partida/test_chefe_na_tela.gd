extends "res://testes/apoio/base_de_tela.gd"
# O chefe na tela (#278; desenho confirmado pelo John em 16/12/2026): o Aquiles leva o nome em cima; sem
# tropa selecionada, tocar nele abre embaixo um card simples com a imagem, "Aquiles · Chefe", a vida atual,
# o ataque, a defesa e o aviso da derrota; com tropa selecionada, o toque é ordem de ataque. A onda dele é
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


func test_tocar_no_chefe_abre_o_card_com_os_status() -> void:
	var tela := await _montar()
	var chefe := _em_campo(tela, Fabrica.chefe())
	var card := _no(tela, "CardDoChefe") as CardDoChefe
	assert_false(card.visible)
	_tocar(tela, chefe)
	assert_true(card.visible)
	assert_eq(card.inimigo, chefe.id)
	assert_eq((_no(tela, "TituloDoChefe") as Label).text, "Aquiles · Chefe")
	assert_eq((_no(tela, "StatusDoChefe") as Label).text, "Vida 2400/2400 · Ataque 60 · Defesa 50")
	assert_eq((_no(tela, "AvisoDoChefe") as Label).text, "Se chegar ao castelo, a fase acaba em derrota")
	assert_not_null((_no(tela, "ImagemDoChefe") as TextureRect).texture, "a imagem do Aquiles")
	assert_eq(tela._paineis.aberto(), DonoDosPaineis.PainelAberto.CHEFE)
	assert_eq(tela.partida.comandos.size(), 0, "abrir o card não é comando")


func test_a_vida_no_card_acompanha_a_luta() -> void:
	var tela := await _montar()
	var chefe := _em_campo(tela, Fabrica.chefe())
	_tocar(tela, chefe)
	chefe.vida = 1234.5
	_quadro(tela)
	assert_eq((_no(tela, "StatusDoChefe") as Label).text, "Vida 1235/2400 · Ataque 60 · Defesa 50")


func test_o_card_fecha_pelo_botao_e_quando_o_chefe_sai() -> void:
	var tela := await _montar()
	var chefe := _em_campo(tela, Fabrica.chefe())
	var card := _no(tela, "CardDoChefe") as CardDoChefe
	_tocar(tela, chefe)
	(_no(tela, "BotaoFecharChefe") as Button).pressed.emit()
	assert_false(card.visible)
	_tocar(tela, chefe)
	assert_true(card.visible)
	chefe.vida = 0.0
	tela.partida.avancar_passo()
	_quadro(tela)
	assert_false(card.visible, "o chefe morto fecha o card")


func test_abrir_o_castelo_fecha_o_card() -> void:
	var tela := await _montar()
	var chefe := _em_campo(tela, Fabrica.chefe())
	_tocar(tela, chefe)
	tela._paineis.abrir(DonoDosPaineis.PainelAberto.CASTELO)
	assert_false((_no(tela, "CardDoChefe") as CardDoChefe).visible)


func test_o_inimigo_comum_nao_tem_card() -> void:
	var tela := await _montar()
	var comum := _em_campo(tela, Fabrica.inimigo())
	_tocar(tela, comum)
	assert_false((_no(tela, "CardDoChefe") as CardDoChefe).visible)


func test_com_tropa_selecionada_o_toque_no_chefe_e_ordem_de_ataque() -> void:
	var tela := await _montar()
	assert_eq(tela.partida.comprar_tropa(Fabrica.duas_infantarias()), Recusa.NENHUMA)
	var chefe := _em_campo(tela, Fabrica.chefe())
	tela._selecao.selecionar(tela.partida.tropas.em_campo[0].id)
	_tocar(tela, chefe)
	assert_false((_no(tela, "CardDoChefe") as CardDoChefe).visible)
	assert_eq(tela.partida.comandos[tela.partida.comandos.size() - 1].nome, &"atacar_inimigo")


func test_a_onda_do_chefe_e_avisada_antes() -> void:
	var grupos: Array[FichaGrupoDeOnda] = [Fabrica.grupo(Fabrica.inimigo(), 3, 0), Fabrica.grupo(Fabrica.chefe(), 1, 1)]
	# Mudou em 16/12/2026, pedido de John (#279): o aviso saiu do texto das rotas para uma linha vermelha à
	# parte no painel. Antes o texto começava por "Onda do chefe: Aquiles"; depois o aviso vem de
	# `ResumoDaOnda.aviso` e o texto tem só as rotas.
	var onda := Fabrica.onda(grupos)
	assert_eq(ResumoDaOnda.aviso(onda), "Onda do chefe: Aquiles")
	assert_true(ResumoDaOnda.texto(onda).begins_with("Rota "), ResumoDaOnda.texto(onda))
	assert_eq(BarraDoTopo.texto_da_onda(true, 9, 10, 30, "Aquiles"), "Onda 9 de 10 · Aquiles em 30 s")
	assert_eq(BarraDoTopo.texto_da_onda(true, 8, 10, 30), "Onda 8 de 10 · próxima em 30 s")
