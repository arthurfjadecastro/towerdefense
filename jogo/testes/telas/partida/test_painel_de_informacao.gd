extends "res://testes/apoio/base_de_tela.gd"
# O painel de informação à esquerda (pedido do John em 26/12/2026): tocar no Heitor, no Aquiles, na sua tropa ou
# numa tropa inimiga mostra o rosto ou a composição com imagem, a vida e os status. No lugar da faixa que
# cobria o castelo e do card do chefe.

const Fabrica := preload("res://testes/apoio/fabrica.gd")
const TropaNoPonto := preload("res://testes/apoio/tropa_no_ponto.gd")
const CENA := preload("res://telas/partida/tela_partida.tscn")
const PONTO := Vector2(0, -15)

var _vp: SubViewport


func _montar(altura := 1920, fase: FichaFase = null) -> TelaPartida:
	_vp = SubViewport.new()
	_vp.size = Vector2i(1080, altura)
	add_child_autofree(_vp)
	var tela: TelaPartida = CENA.instantiate()
	tela.configurar_fase(fase if fase != null else Fabrica.fase_com_heroi())
	_vp.add_child(tela)
	tela.set_process(false)
	await wait_process_frames(2)
	return tela


func _painel(tela: TelaPartida) -> PainelDeInformacao:
	return tela.get_node("%PainelDeInformacao")


func _tropa(tela: TelaPartida, fichas: Array) -> Tropa:
	assert_eq(tela.partida.comprar_tropa(Fabrica.lista(fichas)), Recusa.NENHUMA)
	var tropa := TropaNoPonto.parar_no_ponto(tela.partida, tela.partida.tropas.em_campo.back(), PONTO)
	tela._process(0.0)
	return tropa


func _tocar_na_tropa(tela: TelaPartida, tropa: Tropa) -> void:
	tela.tocar_no_mapa(tela.desenho_de_tropas.area_na_tela(tropa, tela.vista.camera).get_center())
	tela._process(0.0)


func _tocar_no_inimigo(tela: TelaPartida, inimigo: Inimigo) -> void:
	tela.tocar_no_mapa(tela.desenho.area_na_tela(inimigo, tela.vista.camera).get_center())
	tela._process(0.0)


## Um inimigo na rota 1, no bloco dado.
func _inimigo(tela: TelaPartida, ficha: FichaUnidade, s := 12.0, bloco := 0) -> Inimigo:
	var inimigo := tela.partida.criar_inimigo(ficha, 1, 1)
	inimigo.s = s
	inimigo.bloco = bloco
	tela._process(0.0)
	return inimigo


func _arqueiro_inimigo() -> FichaUnidade:
	var ficha := Fabrica.inimigo()
	ficha.linha = FichaUnidade.Linha.ARQUEIRO
	return ficha


func test_sem_nada_tocado_o_painel_fica_escondido() -> void:
	var tela := await _montar()
	assert_false(_painel(tela).visible)


func test_o_heroi_mostra_rosto_vida_ataque_e_defesa() -> void:
	var tela := await _montar()
	(tela.get_node("%BotaoDoRetrato") as Button).pressed.emit()
	tela._process(0.0)
	var painel := _painel(tela)
	assert_true(painel.visible)
	assert_eq(painel.descricao(), "Heitor · Herói de Troia · Vida 600 / 600 · Ataque 45 · Defesa 35")
	assert_true((tela.get_node("%RostoDaInformacao") as RostoRedondo).tem_rosto())
	assert_true((tela.get_node("%RostoDaInformacao") as Control).is_visible_in_tree())
	# Mudou em 26/12/2026, pedido do John (o painel no alto): antes o retrato saía; depois, longe do painel, fica.
	assert_true((tela.get_node("%RetratoDoHeroi") as Control).visible)
	tela.partida.heroi.tropa().unidades[0].vida = 412.3
	tela._process(0.0)
	assert_string_contains(painel.descricao(), "Vida 413 / 600")
	assert_almost_eq((tela.get_node("%BarraDaInformacao") as BarraDeContagem).fracao, 412.3 / 600.0, 0.01)
	tela._selecao.limpar()
	tela._process(0.0)
	assert_false(painel.visible)
	assert_true((tela.get_node("%RetratoDoHeroi") as Control).visible)


func test_a_minha_tropa_mostra_a_composicao_com_imagem_os_vivos_e_a_vida() -> void:
	var tela := await _montar()
	var tropa := _tropa(tela, [Fabrica.infantaria(), Fabrica.infantaria(), Fabrica.arqueiro()])
	_tocar_na_tropa(tela, tropa)
	var painel := _painel(tela)
	var vida := roundi(2 * Fabrica.infantaria().vida + Fabrica.arqueiro().vida)
	assert_eq(painel.descricao(), "Sua tropa · 3 de 3 vivos · 2 Infantaria · 1 Arqueiro · Vida %d / %d" % [vida, vida])
	for linha: LinhaDeUnidade in painel.linhas():
		assert_not_null(linha.imagem.texture, "cada tipo com a imagem dele")
	tropa.unidades.pop_front()
	tela._process(0.0)
	assert_string_contains(painel.descricao(), "2 de 3 vivos · 1 Infantaria · 1 Arqueiro")


func test_a_tropa_andando_avisa_que_nao_luta() -> void:
	var tela := await _montar()
	var tropa := _tropa(tela, [Fabrica.infantaria(), Fabrica.infantaria()])
	assert_eq(tela.partida.mover_tropa(tropa.id, Vector2(-15, 0)), Recusa.NENHUMA)
	tela._selecao.selecionar(tropa.id)
	tela._process(0.0)
	assert_string_ends_with(_painel(tela).descricao(), PainelDeInformacao.TEXTO_ANDANDO)


func test_a_tropa_inimiga_mostra_o_bloco_inteiro_e_so_ele() -> void:
	var tela := await _montar()
	var tocado := _inimigo(tela, Fabrica.inimigo())
	_inimigo(tela, Fabrica.inimigo(), 14.0)
	_inimigo(tela, _arqueiro_inimigo(), 16.0)
	_inimigo(tela, Fabrica.inimigo(), 3.0, 1)
	_tocar_no_inimigo(tela, tocado)
	var painel := _painel(tela)
	assert_true(painel.visible)
	assert_string_starts_with(painel.descricao(), "Tropa grega · 3 inimigos · 2 Infantaria · 1 Arqueiro · Vida ")
	assert_eq(tela.partida.comandos.size(), 0, "olhar não é ordem")
	assert_eq(tela.tropa_selecionada, 0)
	for linha: LinhaDeUnidade in painel.linhas():
		assert_not_null(linha.imagem.texture)


func test_o_painel_do_inimigo_segue_o_bloco_e_fecha_quando_ele_acaba() -> void:
	var tela := await _montar()
	var tocado := _inimigo(tela, Fabrica.inimigo())
	var outro := _inimigo(tela, Fabrica.inimigo(), 14.0)
	_tocar_no_inimigo(tela, tocado)
	tocado.vida = 0.0
	tela.partida.avancar_passo()
	tela._process(0.0)
	assert_string_contains(_painel(tela).descricao(), "1 inimigo ·", "o tocado caiu, o bloco segue")
	outro.vida = 0.0
	tela.partida.avancar_passo()
	tela._process(0.0)
	assert_false(_painel(tela).visible)


func test_o_aquiles_mostra_rosto_vida_e_o_aviso_da_derrota() -> void:
	var tela := await _montar()
	var chefe := _inimigo(tela, Fabrica.chefe())
	_tocar_no_inimigo(tela, chefe)
	assert_eq(_painel(tela).descricao(),
			"Aquiles · Chefe grego · Vida 2.400 / 2.400 · Ataque 60 · Defesa 50 · No castelo, é derrota")
	assert_true((tela.get_node("%RostoDaInformacao") as RostoRedondo).tem_rosto())
	assert_true((tela.get_node("%RetratoDoHeroi") as Control).visible, "o retrato do Heitor fica")
	chefe.vida = 1234.5
	tela._process(0.0)
	assert_string_contains(_painel(tela).descricao(), "Vida 1.235 / 2.400")
	chefe.vida = 0.0
	tela.partida.avancar_passo()
	tela._process(0.0)
	assert_false(_painel(tela).visible, "o chefe caiu: fecha")


## Mudou em 26/12/2026, pedido do John ("a opção de arrastar para atacar ao final seleciona a tropa inimiga
## apresentando no card, isso não deve acontecer... a tropa apenas avança para atacar"): antes, a ordem de ataque
## abria o painel do inimigo; depois, a ordem só manda a tropa, pelo toque ou pelo arrasto.
func test_a_ordem_de_ataque_nao_abre_o_painel_do_inimigo() -> void:
	var tela := await _montar()
	var tropa := _tropa(tela, [Fabrica.infantaria(), Fabrica.infantaria()])
	var chefe := _inimigo(tela, Fabrica.chefe())
	tela._selecao.selecionar(tropa.id)
	tela._process(0.0)
	_tocar_no_inimigo(tela, chefe)
	assert_eq(tela.partida.comandos.back().nome, &"atacar_inimigo")
	assert_false(_painel(tela).visible)


func test_arrastar_ate_o_inimigo_ataca_e_nao_abre_o_painel_dele() -> void:
	var tela := await _montar()
	var tropa := _tropa(tela, [Fabrica.infantaria(), Fabrica.infantaria()])
	var chefe := _inimigo(tela, Fabrica.chefe())
	# O painel do inimigo já aberto também sai.
	_tocar_no_inimigo(tela, chefe)
	assert_true(_painel(tela).visible)
	var no_chefe := tela.desenho.area_na_tela(chefe, tela.vista.camera).get_center()
	tela.tocar_no_mapa(tela.desenho_de_tropas.area_na_tela(tropa, tela.vista.camera).get_center())
	tela.mover_o_dedo(no_chefe)
	tela._process(0.0)
	assert_string_starts_with(_painel(tela).descricao(), "Sua tropa", "no arrasto, o painel é o da tropa arrastada")
	tela.soltar_o_dedo(no_chefe)
	tela._process(0.0)
	assert_eq(tela.partida.comandos.back().nome, &"atacar_inimigo")
	assert_false(_painel(tela).visible)


func test_na_pausa_com_tropa_selecionada_o_toque_no_inimigo_so_mostra() -> void:
	var tela := await _montar()
	var tropa := _tropa(tela, [Fabrica.infantaria(), Fabrica.infantaria()])
	var chefe := _inimigo(tela, Fabrica.chefe())
	tela._selecao.selecionar(tropa.id)
	tela._process(0.0)
	tela.partida.relogio.pausar_tatica()
	var antes := tela.partida.comandos.size()
	_tocar_no_inimigo(tela, chefe)
	assert_eq(tela.partida.comandos.size(), antes)
	assert_string_starts_with(_painel(tela).descricao(), "Aquiles")


## Na luta as áreas de toque se misturam: sem nada selecionado, ganha quem está mais perto do dedo.
func test_na_luta_o_toque_pega_quem_esta_mais_perto_do_dedo() -> void:
	var tela := await _montar()
	var tropa := _tropa(tela, [Fabrica.infantaria(), Fabrica.infantaria()])
	var chefe := tela.partida.criar_inimigo(Fabrica.chefe(), 0, 1)
	chefe.s = 9.0
	tela._process(0.0)
	var no_chefe := tela.desenho.area_na_tela(chefe, tela.vista.camera).get_center()
	assert_lt(tela._selecao.distancia_ate_a_tropa_tocada(no_chefe), INF, "o teste só vale com as áreas misturadas")
	_tocar_no_inimigo(tela, chefe)
	assert_string_starts_with(_painel(tela).descricao(), "Aquiles")
	_tocar_na_tropa(tela, tropa)
	assert_eq(tela.tropa_selecionada, tropa.id)
	assert_string_starts_with(_painel(tela).descricao(), "Sua tropa", "a seleção troca o painel")


func test_o_toque_no_vazio_e_os_outros_paineis_fecham() -> void:
	var tela := await _montar()
	var tocado := _inimigo(tela, Fabrica.inimigo())
	_tocar_no_inimigo(tela, tocado)
	assert_true(_painel(tela).visible)
	tela.tocar_no_mapa(tela.vista.na_tela(Vector2(-15, -15)))
	tela._process(0.0)
	assert_false(_painel(tela).visible, "toque no vazio")
	_tocar_no_inimigo(tela, tocado)
	tela._paineis.abrir(DonoDosPaineis.PainelAberto.CASTELO)
	tela._process(0.0)
	assert_false(_painel(tela).visible, "castelo aberto")
	tela._paineis.fechar()
	tela._process(0.0)
	assert_false(_painel(tela).visible, "não volta sozinho")


## Mudou em 26/12/2026, pedido do John ("a informação deve ser apresentada na parte superior, canto esquerdo, abaixo
## dos indicadores do jogo"): antes, embaixo à esquerda, acima do retrato e com até 30% da largura; depois, no alto à
## esquerda, logo abaixo da barra, baixo e mais largo. Não pega toque; os chamadores da onda ficam por cima.
func test_o_painel_fica_no_alto_a_esquerda_logo_abaixo_da_barra() -> void:
	for altura in [1440, 1920, 2340]:
		var tela := await _montar(altura, Catalogo.fase(&"praia_de_troia"))
		tela.partida.castelo.era = 3
		_inimigo(tela, _arqueiro_inimigo())
		_inimigo(tela, Fabrica.cavalaria_rapida())
		var tocado := _inimigo(tela, Fabrica.inimigo())
		tela._informacao.mostrar_o_inimigo(tocado.id)
		tela._process(0.0)
		await wait_process_frames(2)
		var painel := _painel(tela)
		assert_eq(painel.linhas().size(), 3)
		var area := painel.get_global_rect()
		assert_eq(painel.mouse_filter, Control.MOUSE_FILTER_IGNORE)
		var barra := tela._barra.area_do_quadro()
		assert_almost_eq(area.position.x, barra.position.x, 1.0, "alinhado com a barra em %d" % altura)
		assert_between(area.position.y - barra.end.y, 0.0, 20.0, "logo abaixo da barra em %d" % altura)
		assert_lt(area.size.y, 240.0, "baixo em %d" % altura)
		assert_lt(area.end.x, 1080.0 * 0.7, "à esquerda em %d" % altura)
		assert_gt(tela._sinalizadores.get_index(), painel.get_index(), "os chamadores por cima")
		assert_true(Rect2(0, 0, 1080, altura).encloses(area))
		assert_false(area.intersects((tela.get_node("%BarraDoTopo") as Control).get_global_rect()), "barra em %d" % altura)
		assert_false(area.intersects((tela.get_node("%RetratoDoHeroi") as Control).get_global_rect()), "retrato em %d" % altura)


func test_o_painel_so_e_refeito_quando_o_que_mostra_muda() -> void:
	var tela := await _montar()
	var tropa := _tropa(tela, [Fabrica.infantaria(), Fabrica.infantaria()])
	_tocar_na_tropa(tela, tropa)
	var antes := _painel(tela).refeitos
	for _i in 10:
		tela._process(0.0)
	assert_eq(_painel(tela).refeitos, antes)
	tropa.unidades.pop_back()
	tela._process(0.0)
	assert_eq(_painel(tela).refeitos, antes + 1)


func test_o_inimigo_da_onda_sabe_o_bloco_dele() -> void:
	var grupos: Array[FichaGrupoDeOnda] = [Fabrica.grupo(Fabrica.inimigo(), 12, 0)]
	var fase := Fabrica.fase_com_ondas([Fabrica.onda(grupos)] as Array[FichaOnda], 10.0)
	fase.tamanho_do_bloco = 6
	var partida := Partida.new(fase)
	partida.chamar_primeira_onda()
	for _i in 9 * Relogio.PASSOS_POR_SEGUNDO:
		partida.avancar_passo()
	var blocos := {}
	for inimigo in partida.inimigos:
		blocos[inimigo.bloco] = blocos.get(inimigo.bloco, 0) + 1
	assert_eq(blocos, {0: 6, 1: 6})


func test_apertar_num_inimigo_colado_na_tropa_ainda_pode_virar_arrasto_dela() -> void:
	var tela := await _montar()
	var tropa := _tropa(tela, [Fabrica.infantaria(), Fabrica.infantaria()])
	var chefe := tela.partida.criar_inimigo(Fabrica.chefe(), 0, 1)
	chefe.s = 9.0
	tela._process(0.0)
	var no_chefe := tela.desenho.area_na_tela(chefe, tela.vista.camera).get_center()
	var ate := tela.vista.na_tela(Vector2(-15, 0))
	tela.tocar_no_mapa(no_chefe)
	assert_eq(tela.partida.comandos.back().nome, &"comprar_tropa", "o aperto só mostra (o teste só vale assim)")
	tela.mover_o_dedo(ate)
	tela.soltar_o_dedo(ate)
	assert_eq(tela.partida.comandos.back().nome, &"mover_tropa")
	assert_eq(tela.partida.comandos.back().dados["tropa"], tropa.id)


func test_sobre_o_corpo_do_castelo_o_toque_e_do_castelo() -> void:
	var tela := await _montar()
	var inimigo := tela.partida.criar_inimigo(Fabrica.inimigo(), 1, 1)
	inimigo.s = tela.partida.mapa.rotas[1].comprimento - 0.5
	tela._process(0.0)
	var ponto := tela.desenho.area_na_tela(inimigo, tela.vista.camera).get_center()
	assert_true(tela.vista.castelo_na_tela(ponto), "o teste só vale com o castelo atrás")
	assert_lt(tela._selecao.distancia_ate_o_inimigo_tocado(ponto), INF, "o teste só vale com o inimigo sob o dedo")
	tela.tocar_no_mapa(ponto)
	assert_eq(tela._paineis.aberto(), DonoDosPaineis.PainelAberto.CASTELO)


func test_tocar_no_retrato_do_heroi_ja_selecionado_traz_o_painel_dele_de_volta() -> void:
	var tela := await _montar()
	var chefe := _inimigo(tela, Fabrica.chefe())
	(tela.get_node("%BotaoDoRetrato") as Button).pressed.emit()
	tela.partida.relogio.pausar_tatica()
	_tocar_no_inimigo(tela, chefe)
	assert_string_starts_with(_painel(tela).descricao(), "Aquiles")
	(tela.get_node("%BotaoDoRetrato") as Button).pressed.emit()
	tela._process(0.0)
	assert_string_starts_with(_painel(tela).descricao(), "Heitor")


func test_o_ataque_depois_da_pausa_tambem_fecha_o_painel_do_inimigo_apontado() -> void:
	var tela := await _montar()
	var tropa := _tropa(tela, [Fabrica.infantaria(), Fabrica.infantaria()])
	var chefe := _inimigo(tela, Fabrica.chefe())
	tela._selecao.selecionar(tropa.id)
	tela.partida.relogio.pausar_tatica()
	_tocar_no_inimigo(tela, chefe)
	assert_string_starts_with(_painel(tela).descricao(), "Aquiles", "o teste só vale com ele apontado na pausa")
	tela.partida.relogio.retomar()
	_tocar_no_inimigo(tela, chefe)
	assert_eq(tela.partida.comandos.back().nome, &"atacar_inimigo")
	assert_false(_painel(tela).visible)
