extends "res://testes/apoio/base_de_tela.gd"
# A evolução das tropas na carta (#273, GDD v0.11 §7.7): a seta com o preço quando a era permite (preço
# vermelho sem Ouro), a janela pequena com os ganhos e o Confirmar, a divisa e a borda da carta pelo
# nível, e a carta com os números da ficha atual. O painel não conhece a partida: recebe o estado.

const Fabrica := preload("res://testes/apoio/fabrica.gd")

var _painel: PainelDoCastelo
var _fichas: Array[FichaUnidade]
var _pedidos: Array[int] = []


func before_each() -> void:
	_pedidos = []
	var vp := SubViewport.new()
	vp.size = Vector2i(1080, 1920)
	add_child_autofree(vp)
	_fichas = Fabrica.lista([Fabrica.infantaria(), Fabrica.arqueiro(), Fabrica.cavalaria()])
	_painel = PainelDoCastelo.new()
	vp.add_child(_painel)
	_painel.montar(_fichas)
	_painel.visible = true
	_painel.evoluir_tropa.connect(func(indice: int) -> void: _pedidos.append(indice))
	_painel.atualizar(1000, false, 0)


func _no(nome: String) -> Control:
	return _painel.get_node("%" + nome)


func _seta(indice: int) -> Button:
	return _no("SetaDaCarta%d" % indice) as Button


## A infantaria de teste evoluída uma vez: vida 115, ataque 11,5, 84 de Comida.
func _evoluida(base: FichaUnidade, vida: float, ataque: float, comida: int, bloqueio := 1) -> FichaUnidade:
	var nova := base.duplicate() as FichaUnidade
	nova.vida = vida
	nova.ataque = ataque
	nova.custo_comida = comida
	nova.nivel = base.nivel + 1
	nova.bloqueio = bloqueio
	nova.nome = "Infantaria Pesada de teste"
	return nova


func test_sem_a_era_nao_ha_seta() -> void:
	_painel.mostrar_evolucao_da_carta(0, 0, 130, Recusa.ERA_INSUFICIENTE, null)
	assert_false(_seta(0).visible)
	assert_false(_no("DivisaDaCarta0").visible, "sem evolução, sem divisa")


func test_com_a_era_a_seta_mostra_o_preco() -> void:
	_painel.mostrar_evolucao_da_carta(0, 0, 130, Recusa.NENHUMA, _evoluida(_fichas[0], 115.0, 11.5, 84))
	assert_true(_seta(0).is_visible_in_tree())
	assert_false(_seta(0).disabled)
	assert_eq(_seta(0).text, "▲ 130")


## Mudou em 20/12/2026, pedido do John: com o Ouro, a seta fica dourada, com o texto escuro e maior.
func test_com_ouro_a_seta_e_dourada_e_maior() -> void:
	_painel.mostrar_evolucao_da_carta(0, 0, 130, Recusa.NENHUMA, _evoluida(_fichas[0], 115.0, 11.5, 84))
	var fundo := _seta(0).get_theme_stylebox("normal") as StyleBoxFlat
	assert_eq(fundo.bg_color, EvolucaoDaCarta.COR_DOURADA)
	assert_eq(_seta(0).get_theme_color("font_color"), EvolucaoDaCarta.COR_DO_TEXTO_DOURADO)
	assert_eq(_seta(0).get_theme_font_size("font_size"), 28)


func test_sem_ouro_a_seta_nao_e_dourada() -> void:
	_painel.mostrar_evolucao_da_carta(0, 0, 130, Recusa.SEM_OURO, _evoluida(_fichas[0], 115.0, 11.5, 84))
	var fundo := _seta(0).get_theme_stylebox("disabled") as StyleBoxFlat
	assert_ne(fundo.bg_color, EvolucaoDaCarta.COR_DOURADA)


func test_a_seta_cabe_no_canto_da_carta() -> void:
	_painel.mostrar_evolucao_da_carta(0, 0, 220, Recusa.NENHUMA, _evoluida(_fichas[0], 115.0, 11.5, 84))
	await wait_process_frames(1)
	var carta := _seta(0).get_parent() as Control
	assert_true(carta.get_global_rect().encloses(_seta(0).get_global_rect()))
	assert_lte(_seta(0).get_minimum_size().x, EvolucaoDaCarta.TAMANHO_DA_SETA.x + 0.5, "o texto cabe na largura da seta")
	assert_lte(_seta(0).get_minimum_size().y, EvolucaoDaCarta.TAMANHO_DA_SETA.y + 0.5, "e na altura")


func test_sem_ouro_o_preco_fica_vermelho_e_a_seta_desligada() -> void:
	_painel.mostrar_evolucao_da_carta(0, 0, 130, Recusa.SEM_OURO, _evoluida(_fichas[0], 115.0, 11.5, 84))
	assert_true(_seta(0).visible)
	assert_true(_seta(0).disabled)
	assert_eq(_seta(0).get_theme_color("font_disabled_color"), PainelDoCastelo.COR_DO_PRECO_SEM_OURO)


func test_a_seta_abre_a_janela_com_os_ganhos_e_so_o_confirmar_pede() -> void:
	_painel.mostrar_evolucao_da_carta(0, 0, 130, Recusa.NENHUMA, _evoluida(_fichas[0], 115.0, 11.5, 84))
	assert_false(_no("JanelaDaEvolucao").visible)
	_seta(0).pressed.emit()
	assert_true(_no("JanelaDaEvolucao").is_visible_in_tree())
	# Mudou em 21/12/2026, pedido do John (nomes das evoluções): antes "Evoluir Infantaria de teste", depois o
	# nome da próxima.
	assert_eq((_no("TituloDaEvolucao") as Label).text, "Evoluir para Infantaria Pesada de teste · 130 de Ouro")
	assert_eq((_no("GanhosDaEvolucao") as Label).text,
			"Vida 100 → 115\nAtaque 10 → 11,5\nDefesa 0 → 0\nComida por unidade 70 → 84")
	assert_eq(_pedidos.size(), 0)
	_no("BotaoConfirmarEvolucao").pressed.emit()
	assert_eq(_pedidos, [0] as Array[int])
	assert_false(_no("JanelaDaEvolucao").visible)


func test_a_janela_mostra_o_bloqueio_quando_muda() -> void:
	_painel.mostrar_evolucao_da_carta(0, 1, 220, Recusa.NENHUMA, _evoluida(_fichas[0], 132.25, 13.225, 101, 2))
	_seta(0).pressed.emit()
	assert_true((_no("GanhosDaEvolucao") as Label).text.ends_with("\nBloqueia 1 → 2"))


func test_cancelar_fecha_sem_pedir() -> void:
	_painel.mostrar_evolucao_da_carta(2, 0, 200, Recusa.NENHUMA, _evoluida(_fichas[2], 115.0, 11.5, 132))
	_seta(2).pressed.emit()
	_no("BotaoCancelarEvolucao").pressed.emit()
	assert_false(_no("JanelaDaEvolucao").visible)
	assert_eq(_pedidos.size(), 0)


func test_fechar_o_painel_fecha_a_janela() -> void:
	_painel.mostrar_evolucao_da_carta(0, 0, 130, Recusa.NENHUMA, _evoluida(_fichas[0], 115.0, 11.5, 84))
	_seta(0).pressed.emit()
	_painel.visible = false
	_painel.visible = true
	assert_false(_no("JanelaDaEvolucao").visible)


func test_a_seta_desligada_nao_abre_a_janela() -> void:
	_painel.mostrar_evolucao_da_carta(0, 0, 130, Recusa.SEM_OURO, _evoluida(_fichas[0], 115.0, 11.5, 84))
	_seta(0).pressed.emit()
	assert_false(_no("JanelaDaEvolucao").visible)


func test_a_divisa_e_a_borda_seguem_o_nivel() -> void:
	var borda_sem := _painel.cor_da_borda_da_carta(0)
	_painel.mostrar_evolucao_da_carta(0, 1, 220, Recusa.ERA_INSUFICIENTE, null)
	assert_true(_no("DivisaDaCarta0").visible)
	assert_eq((_no("DivisaDaCarta0") as Label).text, "I")
	var borda_1 := _painel.cor_da_borda_da_carta(0)
	assert_ne(borda_1, borda_sem, "a carta muda de visual")
	_painel.mostrar_evolucao_da_carta(0, 2, -1, Recusa.NIVEL_MAXIMO, null)
	assert_eq((_no("DivisaDaCarta0") as Label).text, "II")
	assert_ne(_painel.cor_da_borda_da_carta(0), borda_1)
	assert_false(_seta(0).visible)


func test_trocar_as_cartas_mostra_os_numeros_novos_e_atualiza_a_montagem() -> void:
	preload("res://testes/apoio/montagem_pela_tela.gd").uma_por_toque(_painel)
	MontagemPelaTelaLocal.tocar(_painel, 0, 2)
	var evoluida := _evoluida(_fichas[0], 115.0, 11.5, 84)
	var novas := Fabrica.lista([evoluida, _fichas[1], _fichas[2]])
	_painel.trocar_cartas(novas)
	assert_eq(_painel.composicao().unidades[0], evoluida, "a montagem passa à ficha nova")
	assert_eq(_painel.composicao().custo(), 168)
	var detalhe := _no("Carta0").find_child("Detalhe", true, false) as Label
	assert_true(detalhe.text.ends_with("84 de Comida"), detalhe.text)
	# Pedido do John em 21/12/2026: a faixa da carta mostra o nome da evolução atual.
	var nome := _no("Carta0").find_child("Nome", true, false) as Label
	assert_eq(nome.text, "Infantaria Pesada de teste")


class MontagemPelaTelaLocal:
	static func tocar(painel: PainelDoCastelo, indice: int, vezes: int) -> void:
		for _i in vezes:
			painel.get_node("%%Carta%d" % indice).pressed.emit()


func test_o_nome_longo_da_evolucao_vai_em_duas_linhas_com_a_letra_normal() -> void:
	# Pedido do John em 21/12/2026: "Infantaria Campeã" não cabe numa linha da faixa; vai em duas, com a
	# letra de sempre. As faixas das três cartas crescem juntas, a seta desce junto e a carta não alarga.
	_com_nomes_curtos()
	await wait_process_frames(2)
	var largura := _no("Carta0").size.x
	var nome_curto := _no("Carta1").find_child("Nome", true, false) as Label
	var faixa_curta := nome_curto.get_parent().get_parent() as Control
	var altura_de_uma := faixa_curta.size.y
	var evoluida := _evoluida(_fichas[0], 115.0, 11.5, 84)
	evoluida.nome = "Infantaria Campeã"
	_painel.trocar_cartas(Fabrica.lista([evoluida, _fichas[1], _fichas[2]]))
	_painel.mostrar_evolucao_da_carta(0, 1, 220, Recusa.NENHUMA, _evoluida(_fichas[0], 130.0, 13.0, 100))
	await wait_process_frames(3)
	var nome := _no("Carta0").find_child("Nome", true, false) as Label
	var faixa := nome.get_parent().get_parent() as Control
	assert_eq(nome.get_theme_font_size("font_size"), PainelDoCastelo.TAMANHO_DO_NOME_DA_CARTA, "a letra de sempre")
	assert_eq(nome.get_line_count(), 2, "em duas linhas")
	assert_gt(faixa.size.y, altura_de_uma + 20.0, "a faixa cresce")
	assert_almost_eq(faixa_curta.size.y, faixa.size.y, 0.5, "as faixas das cartas ficam da mesma altura")
	assert_gte(_seta(0).position.y, faixa.position.y + faixa.size.y, "a seta fica abaixo da faixa")
	assert_almost_eq(_no("Carta0").size.x, largura, 0.5, "a carta não alarga")


func test_com_nomes_curtos_a_faixa_tem_uma_linha() -> void:
	_com_nomes_curtos()
	await wait_process_frames(2)
	for i in 3:
		var nome := _no("Carta%d" % i).find_child("Nome", true, false) as Label
		assert_eq(nome.get_line_count(), 1, "carta %d" % i)
		assert_almost_eq((nome.get_parent().get_parent() as Control).size.y, float(PainelDoCastelo.ALTURA_DA_FAIXA_DA_CARTA), 0.5)


## Os nomes de verdade das linhas (os de teste, "Infantaria de teste", não cabem numa linha).
func _com_nomes_curtos() -> void:
	for i in 3:
		_fichas[i].nome = ["Infantaria", "Arqueiro", "Cavalaria"][i]
	_painel.trocar_cartas(Fabrica.lista([_fichas[0], _fichas[1], _fichas[2]]))


func test_o_nome_fica_no_centro_da_faixa() -> void:
	# Pedido do John em 21/12/2026: o nome centralizado na faixa (o emblema continua à esquerda).
	_com_nomes_curtos()
	await wait_process_frames(2)
	for i in 3:
		var nome := _no("Carta%d" % i).find_child("Nome", true, false) as Label
		var faixa := nome.get_parent().get_parent() as Control
		assert_eq(nome.horizontal_alignment, HORIZONTAL_ALIGNMENT_CENTER, "carta %d" % i)
		var centro_do_nome := nome.global_position.x + nome.size.x / 2.0
		var centro_da_faixa := faixa.global_position.x + faixa.size.x / 2.0
		assert_almost_eq(centro_do_nome, centro_da_faixa, 1.0, "carta %d no meio da faixa" % i)
