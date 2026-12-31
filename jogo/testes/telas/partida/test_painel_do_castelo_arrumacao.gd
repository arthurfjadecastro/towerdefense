extends "res://testes/apoio/base_de_tela.gd"
## A arrumação do painel do castelo no estilo da referência (pedido do John, 19/12/2026, #284;
## referência em `arte/referencias/painel-do-castelo/`): o cabeçalho com o título e o X, as abas
## Treinar Unidades e Evoluir Castelo, a carta com quatro atributos (sem Selecionar desde 20/12), o contador da
## composição, o resumo da tropa, a dica e o Confirmar Tropa. As regras da montagem não mudam.

const Fabrica := preload("res://testes/apoio/fabrica.gd")
const MontagemPelaTela := preload("res://testes/apoio/montagem_pela_tela.gd")

var _painel: PainelDoCastelo
var _fechamentos := 0


func _ficha(base: FichaUnidade, nome: String, vida: float, ataque: float, defesa: float,
		velocidade: float) -> FichaUnidade:
	base.nome = nome
	base.vida = vida
	base.ataque = ataque
	base.defesa = defesa
	base.velocidade = velocidade
	return base


func _montar() -> void:
	_fechamentos = 0
	var vp := SubViewport.new()
	vp.size = Vector2i(1080, 1920)
	add_child_autofree(vp)
	var fichas := Fabrica.lista([
		_ficha(Fabrica.infantaria(), "Infantaria", 180.0, 15.0, 24.0, 1.69),
		_ficha(Fabrica.arqueiro(), "Arqueiro", 81.0, 8.0, 0.0, 1.69),
		_ficha(Fabrica.cavalaria(), "Cavalaria", 256.0, 17.0, 30.0, 2.73),
	])
	_painel = PainelDoCastelo.new()
	_painel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_painel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	vp.add_child(_painel)
	_painel.montar(fichas)
	_painel.visible = true
	_painel.fechar.connect(func() -> void: _fechamentos += 1)
	_painel.atualizar(2000, false, 0)


func _no(nome: String) -> Control:
	return _painel.get_node("%" + nome)


func _texto(nome: String) -> String:
	return (_no(nome) as Label).text


# --- Cabeçalho ---

func test_o_cabecalho_tem_o_titulo_o_subtitulo_e_o_x_a_direita() -> void:
	_montar()
	await wait_process_frames(2)
	assert_eq(_texto("TituloDoCastelo"), "Castelo")
	assert_eq(_texto("SubtituloDoCastelo"), "Recrute unidades e forme sua tropa.")
	var fechar := _no("BotaoFecharCastelo") as Button
	# Mudou em 19/12/2026, pedido do John (#300): o X é a arte, sem letra; antes o texto "X".
	assert_eq(fechar.text, "")
	assert_true(_no("IconeDoCastelo").is_visible_in_tree(), "o ícone do castelo no cabeçalho")
	var cabecalho := _no("CabecalhoDoCastelo").get_global_rect()
	assert_almost_eq(fechar.get_global_rect().end.x, cabecalho.end.x, 1.0, "o X encosta à direita do cabeçalho")
	assert_lt(cabecalho.end.y, _no("AbaTropas").get_global_rect().position.y + 1.0, "o cabeçalho fica acima das abas")
	assert_gte(fechar.get_global_rect().size.x, 88.0, "o X tem área de toque")
	assert_gte(fechar.get_global_rect().size.y, 88.0, "o X tem área de toque")
	fechar.pressed.emit()
	assert_eq(_fechamentos, 1, "o X fecha o painel")


# --- Abas ---

func test_as_abas_se_chamam_treinar_unidades_e_evoluir_castelo() -> void:
	_montar()
	assert_eq((_no("AbaTropas") as Button).text, "Treinar Unidades")
	assert_eq((_no("AbaEvolucoes") as Button).text, "Evoluir Castelo")
	assert_null(_painel.find_child("AbaMelhorias", true, false), "Melhorias fica fora do MVP")


# --- Cartas ---

func test_a_secao_das_cartas_tem_titulo() -> void:
	_montar()
	assert_eq(_texto("TituloDasUnidades"), "Unidades Disponíveis")


func test_a_carta_mostra_a_velocidade_como_quarto_atributo() -> void:
	_montar()
	# 1,69 e 2,73 com uma casa: 1,7 e 2,7.
	var esperadas := ["1,7", "1,7", "2,7"]
	for i in 3:
		var carta := _no("Carta%d" % i)
		assert_eq((carta.find_child("Velocidade", true, false) as Label).text, esperadas[i], "carta %d" % i)
		assert_not_null(carta.find_child("IconeDoStatus3", true, false), "o ícone da velocidade, carta %d" % i)
	assert_eq((_no("Carta0") as Button).text, "Infantaria\n70 de Comida\nVida 180 · Atq 15 · Def 24 · Vel 1,7")


## Mudou em 20/12/2026, pedido do John: a carta não tem mais o botão Selecionar (a escolha é pelo toque na
## carta); antes havia três testes do Selecionar (fazer o mesmo que o toque, desligar junto com a carta e
## ficar dentro dela).
func test_a_carta_nao_tem_selecionar() -> void:
	_montar()
	for i in 3:
		assert_null(_painel.find_child("SelecionarCarta%d" % i, true, false), "carta %d" % i)
	MontagemPelaTela.montar(_painel, [1])
	_painel.atualizar(2000, false, 0)
	assert_eq(_painel.composicao().quantidade(), 1, "o toque na carta escolhe")


## Pedido do John, 20/12/2026: a carta em destaque, com o retrato inteiro e os status embaixo de tudo.
func test_o_retrato_aparece_inteiro_e_os_status_ficam_embaixo_de_tudo() -> void:
	_montar()
	await wait_process_frames(2)
	for i in 3:
		var carta := _no("Carta%d" % i)
		var imagem := carta.find_child("ImagemDaCarta", true, false) as Control
		assert_gte(imagem.get_global_rect().size.y, 128.0, "carta %d: o retrato de 128 px cabe inteiro" % i)
		var vida := (carta.find_child("Vida", true, false) as Control).get_global_rect()
		var custo := carta.find_child("Detalhe", true, false) as Control
		assert_gt(vida.position.y, custo.get_global_rect().position.y, "carta %d: status embaixo do custo" % i)
		assert_gt(vida.position.y, _no("MaisDaCarta%d" % i).get_global_rect().position.y,
				"carta %d: status embaixo do multiplicador" % i)
		assert_true(carta.get_global_rect().encloses(vida), "carta %d: status dentro da carta" % i)


func test_os_lugares_ficam_mais_baixos_que_as_cartas() -> void:
	_montar()
	await wait_process_frames(2)
	var lugar := _no("Lugar0").get_global_rect()
	assert_eq(lugar.size.y, float(LugaresDaMontagem.ALTURA))
	assert_eq(LugaresDaMontagem.ALTURA, 80, "pedido do John: de 120 para 80")
	assert_gt(_no("Carta0").get_global_rect().size.y, 4.0 * lugar.size.y, "a carta tem o destaque")


# --- Composição e resumo ---

func test_o_contador_mostra_quantas_unidades_de_10() -> void:
	_montar()
	assert_eq(_texto("TituloDaComposicao"), "Composição da Tropa")
	assert_eq(_texto("ContadorDaMontagem"), "0 / 10 unidades")
	MontagemPelaTela.montar(_painel, [0, 2])
	_painel.atualizar(2000, false, 0)
	assert_eq(_texto("ContadorDaMontagem"), "2 / 10 unidades")


func test_o_resumo_soma_vida_e_ataque_faz_a_media_da_defesa_e_pega_a_menor_velocidade() -> void:
	_montar()
	assert_eq(_texto("TituloDoResumo"), "Resumo da Tropa")
	for nome in ["ResumoVida", "ResumoAtaque", "ResumoDefesa", "ResumoVelocidade"]:
		assert_eq(_texto(nome), "-", "%s com a montagem vazia" % nome)
	MontagemPelaTela.montar(_painel, [0, 1, 2])
	_painel.atualizar(2000, false, 0)
	assert_eq(_texto("ResumoVida"), "517", "180 + 81 + 256")
	assert_eq(_texto("ResumoAtaque"), "40", "15 + 8 + 17")
	assert_eq(_texto("ResumoDefesa"), "18", "(24 + 0 + 30) / 3 = 18")
	assert_eq(_texto("ResumoVelocidade"), "1,7", "a tropa anda no passo da mais lenta (GDD §5.2)")
	MontagemPelaTela.tirar(_painel, 0)
	MontagemPelaTela.tirar(_painel, 1)
	_painel.atualizar(2000, false, 0)
	assert_eq(_texto("ResumoVelocidade"), "2,7", "só a cavalaria")
	assert_eq(_texto("ResumoDefesa"), "30")


func test_a_dica_diz_o_minimo_e_o_maximo() -> void:
	_montar()
	assert_eq(_texto("DicaDaMontagem"), "Selecione de 2 a 10 unidades para formar a tropa.")


func test_a_ordem_de_cima_para_baixo() -> void:
	_montar()
	await wait_process_frames(2)
	var ordem := ["CabecalhoDoCastelo", "AbaTropas", "TituloDasUnidades", "Carta0", "TituloDaComposicao",
			"Lugar0", "TituloDoResumo", "BotaoComprarTropa"]
	for k in range(1, ordem.size()):
		assert_lt(_no(ordem[k - 1]).get_global_rect().position.y, _no(ordem[k]).get_global_rect().position.y,
				"%s acima de %s" % [ordem[k - 1], ordem[k]])
	# A dica fica na faixa do título da composição, e o contador na do resumo, à direita.
	assert_almost_eq(_no("DicaDaMontagem").get_global_rect().get_center().y,
			_no("TituloDaComposicao").get_global_rect().get_center().y, 4.0, "a dica ao lado do título da composição")
	assert_almost_eq(_no("ContadorDaMontagem").get_global_rect().get_center().y,
			_no("TituloDoResumo").get_global_rect().get_center().y, 4.0, "o contador na faixa do resumo")
	assert_gt(_no("DicaDaMontagem").get_global_rect().position.x, _no("TituloDaComposicao").get_global_rect().position.x)


# --- Botões de baixo ---

func test_o_botao_de_compra_se_chama_confirmar_tropa() -> void:
	_montar()
	assert_eq((_no("BotaoComprarTropa") as Button).text, "Confirmar Tropa\nEscolha 2 unidades")


func test_limpar_aceso_fica_vermelho_escuro() -> void:
	_montar()
	MontagemPelaTela.montar(_painel, [0])
	_painel.atualizar(2000, false, 0)
	var limpar := _no("BotaoLimpar") as Button
	assert_false(limpar.disabled)
	var fundo := (limpar.get_theme_stylebox("normal") as StyleBoxFlat).bg_color
	assert_eq(fundo, PainelDoCastelo.COR_DO_LIMPAR)


func test_o_painel_cabe_na_tela_com_o_mapa_a_vista() -> void:
	_montar()
	await wait_process_frames(2)
	# Na tela de 1440 (a menor), o painel fica embaixo da barra do topo (316) com a margem de baixo (96).
	assert_lte(_painel.size.y, 1440.0 - 316.0 - 96.0, "altura do painel")


## Com o lugar mais baixo (80, pedido do John de 20/12/2026), o "×" do canto encostava no nome: o lugar
## ocupado reserva à direita a largura da marca, e o nome se centra no resto.
func test_no_lugar_ocupado_o_nome_nao_encosta_no_x() -> void:
	_montar()
	MontagemPelaTela.montar(_painel, [0])
	_painel.atualizar(2000, false, 0)
	await wait_process_frames(2)
	var lugar := _no("Lugar0") as Button
	var estilo := lugar.get_theme_stylebox("normal") as StyleBoxFlat
	assert_gte(estilo.content_margin_right, float(LugaresDaMontagem.LARGURA_DA_MARCA + LugaresDaMontagem.MARGEM))
	var fonte := lugar.get_theme_font("font")
	var tamanho := lugar.get_theme_font_size("font_size")
	var largura_do_nome := fonte.get_string_size(lugar.text, HORIZONTAL_ALIGNMENT_CENTER, -1, tamanho).x
	var meio := estilo.content_margin_left + (lugar.size.x - estilo.content_margin_left - estilo.content_margin_right) / 2.0
	var fim_do_nome := meio + largura_do_nome / 2.0
	var marca := lugar.find_child("Marca", true, false) as Control
	assert_lte(fim_do_nome, marca.position.x + 1.0, "o nome termina antes do ×")
