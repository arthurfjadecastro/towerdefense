extends "res://testes/apoio/base_de_tela.gd"
# A praia de Troia inteira jogada pela tela (R1, #118): a `TelaPartida` com a fase do catálogo, sem o
# processamento automático, `_process` com um tempo de quadro fixo e em 2x. Todo comando entra pelos
# nós da tela (botões da barra, painel do castelo, card da torre, sinalizadores, menu) e pelos
# toques no mapa entregues pelo viewport (desde o #200 também o castelo e a bandeira), nunca pela
# partida. Não fixa quem ganha: fixa que a fase
# chega ao resultado sem erro e que a tela fica limpa no fim. A partida roda uma vez só no arquivo.

const CENA := preload("res://telas/partida/tela_partida.tscn")
const Roteiro := preload("res://testes/apoio/roteiro.gd")
const ToqueDireto := preload("res://testes/apoio/toque_direto.gd")
const MontagemPelaTela := preload("res://testes/apoio/montagem_pela_tela.gd")
## Um quadro de 0,2 s em 2x: 8 passos por quadro (o teto do relógio em 2x é 16).
const DELTA := 0.2
const LIMITE_DE_QUADROS := 4000
## O roteiro olha o saldo e gasta a cada tantos quadros (25 quadros = 10 s de partida em 2x).
const GASTAR_A_CADA := 25
## Os arqueiros da travessia vão para mais perto do castelo na rota B, longe das outras tropas.
const ROTA_DA_TRAVESSIA := 1
const DESTINO_DA_TRAVESSIA := 0.8
## Só as rotas A e B recebem tropas; das torres (pontos 0, 2 e 3), só a do ponto 3 alcança o fim da
## rota C: inimigos passam por ela, para o registro ter vidas perdidas por rota e por onda a conferir.
const ROTAS_DEFENDIDAS := [0, 1]
const PONTOS_DE_TORRE := [0, 2, 3]
## No modo bandeira, o toque na bandeira cancela (#200): quem joga não toca no ponto da rota que cai na
## área de toque dela. O roteiro anda pela rota, de tanto em tanto, até achar um ponto livre, com esta
## folga em pixels.
const PASSO_NA_ROTA := 0.02
const FOLGA_DA_BANDEIRA := 40.0
## Os passos entre duas conferências de que toda torre construída tem onde o dedo a toque.
const AMOSTRA_A_CADA := 200
const INFANTARIA := 0
const ARQUEIRO := 1
## O reforço, montado nas cartas ou, alternando, carregado por Repetir: 2 infantarias e 2 arqueiros (o
## que o preset 1 guardava antes de os presets saírem do painel, #203 e pedido #221).
const REFORCO := [INFANTARIA, INFANTARIA, ARQUEIRO, ARQUEIRO]
## As compras por montagem da defesa do começo (3 infantarias e 2 arqueiros em cada rota defendida):
## o reforço alterna montagem e Repetir contando só as que vêm depois delas.
const COMPRAS_DA_DEFESA := 4
## Na pausa tática e no menu o jogo fica parado por estes quadros.
const QUADROS_PARADO := 5

var _vp: SubViewport


## O que a partida jogada pela tela deixou para os testes conferirem.
class Jogo:
	var tela: TelaPartida
	var quadros := 0
	var nos_no_comeco := 0
	var nos_no_fim := 0
	var milissegundos := 0
	## Passo -> estado, no fim do primeiro quadro depois de cada começo de onda (pelo painel, antecipada
	## ou pelo relógio), para comparar com o replay.
	var resumos := {}
	var ondas_resumidas := 0
	## Quantas vezes as torres foram amostradas (a cada 200 passos) e as que, numa amostra, não tinham
	## ponto tocável: "ponto tal no passo tal".
	var amostras := 0
	## Pares torre/amostra conferidos e amostras em que as três torres já estavam construídas.
	var pares := 0
	var amostras_com_tres_torres := 0
	var proxima_amostra := 0
	var torres_sem_toque: PackedStringArray = []


static var _jogo: Jogo
## O replay, só no núcleo, dos comandos que a tela deu, e o que foi visto passo a passo nele.
static var _replay: Partida
static var _conferencia: Roteiro.Conferencia
static var _resumos_do_replay := {}


## A tela vive entre os testes do arquivo (a partida roda uma vez só) e sai no fim.
func after_all() -> void:
	super.after_all()
	_jogo = null
	_replay = null
	_conferencia = null
	_resumos_do_replay = {}
	if is_instance_valid(_vp):
		_vp.free()


func _montar() -> TelaPartida:
	_vp = SubViewport.new()
	_vp.size = Vector2i(1080, 1920)
	add_child(_vp)
	var tela: TelaPartida = CENA.instantiate()
	_vp.add_child(tela)
	tela.set_process(false)
	await wait_process_frames(2)
	return tela


func _apertar(tela: TelaPartida, nome: String) -> void:
	_tocar_no_botao(tela.get_node("%" + nome) as Button, nome)


## Toca no botão como o dedo tocaria: só se ele está visível na árvore e ligado. (O `pressed.emit()`
## sozinho passaria por cima de um botão escondido ou apagado por engano, e o teste não veria.)
func _tocar_no_botao(botao: Button, nome: String) -> void:
	var pode := botao.is_visible_in_tree() and not botao.disabled
	assert_true(botao.is_visible_in_tree(), "o botão %s está visível" % nome)
	assert_false(botao.disabled, "o botão %s está ligado" % nome)
	if pode:
		botao.pressed.emit()


## Um clique de verdade no mapa, entregue pelo viewport (passa pela escolha de quem recebe o toque).
## O ponto tem de estar dentro da tela e cair no mapa, não num painel ou botão por cima dele. Espera
## um quadro antes, como o dedo: um painel que acabou de aparecer só se arruma no quadro seguinte.
func _clicar(tela: TelaPartida, posicao: Vector2) -> void:
	await wait_process_frames(1)
	assert_true(Rect2(Vector2.ZERO, _vp.size).has_point(posicao), "o toque em %s está dentro da tela" % posicao)
	var movimento := InputEventMouseMotion.new()
	movimento.position = posicao
	movimento.global_position = posicao
	_vp.push_input(movimento)
	assert_eq(_vp.gui_get_hovered_control(), tela, "o toque em %s cai no mapa, não num painel" % posicao)
	for pressionado in [true, false]:
		var evento := InputEventMouseButton.new()
		evento.button_index = MOUSE_BUTTON_LEFT
		evento.pressed = pressionado
		evento.position = posicao
		evento.global_position = posicao
		_vp.push_input(evento)
	await wait_process_frames(1)


## O ponto da rota em `fracao` ou, se a área de toque da bandeira o cobre na tela, o primeiro livre
## andando pela rota no sentido de `sentido` (+1 para o castelo, -1 para a entrada).
func _ponto_livre(tela: TelaPartida, rota: int, fracao: float, sentido := -1) -> Vector2:
	var bandeira := AlvoDoToque.area_de_toque(ToqueDireto.area_do_pano(tela)).grow(FOLGA_DA_BANDEIRA)
	var f := fracao
	while f > 0.0 and f < 1.0 and bandeira.has_point(tela.vista.na_tela(Roteiro.ponto_da_rota(tela.partida, rota, f))):
		f += sentido * PASSO_NA_ROTA
	return Roteiro.ponto_da_rota(tela.partida, rota, f)


func _visivel(tela: TelaPartida, nome: String) -> bool:
	return (tela.get_node("%" + nome) as CanvasItem).visible


## Um toque na bandeira e um toque no chão, no ponto do mapa.
func _por_a_bandeira(tela: TelaPartida, ponto: Vector2) -> void:
	await _clicar(tela, ToqueDireto.ponto_da_bandeira(tela))
	assert_true(tela._paineis.modo_bandeira, "o toque na bandeira liga o modo bandeira")
	await _clicar(tela, tela.vista.na_tela(ponto))
	assert_false(tela._paineis.modo_bandeira, "o toque no chão encerra o modo bandeira")


## Abre o painel do castelo tocando no corpo dele.
func _abrir_o_castelo(tela: TelaPartida) -> void:
	await _clicar(tela, ToqueDireto.ponto_do_castelo(tela))
	assert_true(_visivel(tela, "PainelDoCastelo"), "o toque no castelo abriu o painel")


## Abre o painel do castelo, toca nas cartas e em Comprar tropa.
func _treinar(tela: TelaPartida, cartas: Array) -> void:
	await _abrir_o_castelo(tela)
	MontagemPelaTela.montar_e_comprar(tela, cartas, _tocar_no_botao)
	_apertar(tela, "BotaoFecharCastelo")


## O centro do corpo da torre `indice` na tela, ou o do ponto vazio no chão: pela regra do toque (T9,
## #163), ali o toque é da torre, com as tropas do jeito que estiverem.
func _toque_na_torre(tela: TelaPartida, indice: int) -> Vector2:
	var torre := tela.partida.torres.no_ponto(indice)
	if torre != null:
		return tela.vista.centro_da_torre_na_tela(torre)
	return tela.vista.na_tela(tela.partida.fase.pontos_de_torre[indice])


## Tocar no centro do corpo da torre abriria o card dela: o corpo é dela e nenhuma tropa tem o centro
## mais perto do dedo (as consultas do roteador, sem efeito: nada abre nem seleciona).
func _torre_tocavel(tela: TelaPartida, torre: Torre) -> bool:
	var centro := tela.vista.centro_da_torre_na_tela(torre)
	if tela.vista.torre_na_tela(centro, tela.partida.torres.construidas) != torre.ponto:
		return false
	var da_torre := tela._torres.distancia_ate_a_torre_tocada(centro)
	return da_torre < INF and da_torre < tela._selecao.distancia_ate_a_tropa_tocada(centro)


## A cada 200 passos, toda torre construída tem de ser tocável.
func _amostrar_as_torres(tela: TelaPartida, j: Jogo) -> void:
	var passo := tela.partida.relogio.passo
	if passo < j.proxima_amostra:
		return
	j.proxima_amostra = passo + AMOSTRA_A_CADA
	j.amostras += 1
	if tela.partida.torres.construidas.size() == PONTOS_DE_TORRE.size():
		j.amostras_com_tres_torres += 1
	for torre in tela.partida.torres.construidas:
		j.pares += 1
		if not _torre_tocavel(tela, torre):
			j.torres_sem_toque.append("ponto %d no passo %d" % [torre.ponto, passo])


## Toca no ponto de torre, compra no card (construir ou evoluir) e fecha o card.
func _comprar_no_card(tela: TelaPartida, indice: int) -> void:
	await _clicar(tela, _toque_na_torre(tela, indice))
	assert_true(_visivel(tela, "CardDaTorre"), "o card do ponto %d abriu" % indice)
	_apertar(tela, "BotaoComprarTorre")
	_apertar(tela, "BotaoFecharCard")


## Três torres; nas rotas A e B, 3 infantarias na frente e 2 arqueiros atrás.
func _montar_a_defesa(tela: TelaPartida) -> void:
	_apertar(tela, "BotaoVelocidade")
	for indice: int in PONTOS_DE_TORRE:
		await _comprar_no_card(tela, indice)
	for rota: int in ROTAS_DEFENDIDAS:
		await _por_a_bandeira(tela, _ponto_livre(tela, rota, Roteiro.FRENTE))
		await _treinar(tela, [INFANTARIA, INFANTARIA, INFANTARIA])
		await _por_a_bandeira(tela, _ponto_livre(tela, rota, Roteiro.ATRAS))
		await _treinar(tela, [ARQUEIRO, ARQUEIRO])


func _sinalizador(tela: TelaPartida) -> Button:
	return tela.get_node("%Sinalizadores").get_child(0)


## Evolui pelo card a torre de menor nível enquanto o Ouro dá, tocando no centro dela, com as tropas
## onde estiverem; reforça (montando nas cartas ou por Repetir, alternando) a rota com menos unidades
## vivas, levando a bandeira à frente dela.
func _gastar(tela: TelaPartida) -> void:
	var p := tela.partida
	var torre := Roteiro.torre_a_evoluir(p)
	while torre != null:
		var nivel := torre.nivel
		await _comprar_no_card(tela, torre.ponto)
		assert_eq(torre.nivel, nivel + 1, "a torre do ponto %d evoluiu pelo card" % torre.ponto)
		if torre.nivel == nivel:
			break
		torre = Roteiro.torre_a_evoluir(p)
	if not _cabe_o_reforco(tela):
		return
	var ponto := _ponto_livre(tela, Roteiro.rota_mais_fraca(p, ROTAS_DEFENDIDAS), Roteiro.FRENTE)
	if not p.tropas.no_mesmo_ponto(p.bandeira, p.mapa.posicao_mais_proxima(ponto)):
		await _por_a_bandeira(tela, ponto)
	await _abrir_o_castelo(tela)
	# Repetir só carrega a montagem; a compra é pelo Comprar tropa (#203).
	if _reforco_por_repetir(p):
		_apertar(tela, "BotaoRepetir")
		MontagemPelaTela.comprar(tela, _tocar_no_botao)
	else:
		MontagemPelaTela.montar_e_comprar(tela, REFORCO, _tocar_no_botao)
	_apertar(tela, "BotaoFecharCastelo")


## A Comida paga o reforço (as fichas das cartas da tela).
func _cabe_o_reforco(tela: TelaPartida) -> bool:
	var custo := 0
	for carta: int in REFORCO:
		custo += tela._cartas[carta].custo_comida
	return tela.partida.economia.comida >= custo


## O reforço alterna: montagem, Repetir, montagem...
func _reforco_por_repetir(p: Partida) -> bool:
	return p.registro.compras_por_montagem - COMPRAS_DA_DEFESA > p.registro.compras_por_repetir


## A onda seguinte, se é das antecipadas, começa no primeiro quadro em que o sinalizador dela
## aparece: pelo botão do painel da onda ou pelo toque duplo no sinalizador.
func _antecipar_se_for_a_hora(tela: TelaPartida) -> void:
	var p := tela.partida
	var origem := Roteiro.antecipacao_agora(p)
	if origem == &"" or tela.get_node("%Sinalizadores").get_child_count() == 0:
		return
	var antes := p.ondas.iniciadas
	var seguinte := antes + 1
	_tocar_no_botao(_sinalizador(tela), "sinalizador")
	if origem == &"toque_duplo":
		_tocar_no_botao(_sinalizador(tela), "sinalizador")
	else:
		assert_true(_visivel(tela, "PainelDaOnda"), "um toque no sinalizador abre o painel da onda")
		_apertar(tela, "BotaoDaOnda")
	assert_eq(p.ondas.iniciadas, antes + 1, "a onda %d foi antecipada pela tela" % seguinte)


## Toca na tropa para selecionar e no chão da rota B para mandá-la.
func _mandar_os_arqueiros(tela: TelaPartida) -> void:
	var tropa := tela.partida.tropas.por_id(Roteiro.TROPA_DA_TRAVESSIA)
	assert_not_null(tropa, "a tropa da travessia está viva")
	await _clicar(tela, tela.desenho_de_tropas.area_na_tela(tropa, tela.vista.camera).get_center())
	assert_eq(tela.tropa_selecionada, Roteiro.TROPA_DA_TRAVESSIA)
	await _clicar(tela, tela.vista.na_tela(_ponto_livre(tela, ROTA_DA_TRAVESSIA, DESTINO_DA_TRAVESSIA, 1)))
	assert_eq(tropa.ponto_de_defesa.rota, ROTA_DA_TRAVESSIA, "a ordem pelo toque mandou a tropa para a rota B")
	assert_eq(tela.tropa_selecionada, 0, "a ordem aceita solta a seleção")


func _parar_e_seguir(tela: TelaPartida, parar: String, seguir: String) -> void:
	_apertar(tela, parar)
	for _i in QUADROS_PARADO:
		tela._process(DELTA)
	_apertar(tela, seguir)


static func _contar_nos(no: Node) -> int:
	var total := 1
	for filho in no.get_children():
		total += _contar_nos(filho)
	return total


func _jogar() -> Jogo:
	var inicio := Time.get_ticks_msec()
	var j := Jogo.new()
	var tela := await _montar()
	j.tela = tela
	j.nos_no_comeco = _contar_nos(tela)
	await _montar_a_defesa(tela)
	_tocar_no_botao(_sinalizador(tela), "sinalizador")
	_apertar(tela, "BotaoDaOnda")
	var pausou := false
	var abriu_o_menu := false
	var mandou := false
	var deixou_aberto := false
	while j.quadros < LIMITE_DE_QUADROS and not _visivel(tela, "TelaDeResultado"):
		tela._process(DELTA)
		j.quadros += 1
		if tela.partida.ondas.iniciadas > j.ondas_resumidas:
			j.ondas_resumidas = tela.partida.ondas.iniciadas
			j.resumos[tela.partida.relogio.passo] = Roteiro.resumo_do_estado(tela.partida)
		if not tela.partida.em_curso():
			continue
		_amostrar_as_torres(tela, j)
		_antecipar_se_for_a_hora(tela)
		var iniciadas := tela.partida.ondas.iniciadas
		if not deixou_aberto and j.quadros % GASTAR_A_CADA == 0:
			await _gastar(tela)
		if not pausou and iniciadas == 2:
			pausou = true
			_parar_e_seguir(tela, "BotaoPausaTatica", "BotaoPausaTatica")
		if not abriu_o_menu and iniciadas == 4:
			abriu_o_menu = true
			_parar_e_seguir(tela, "BotaoMenu", "BotaoContinuar")
		if not mandou and iniciadas == Roteiro.ONDA_DA_TRAVESSIA:
			mandou = true
			await _mandar_os_arqueiros(tela)
		if not deixou_aberto and iniciadas == 10:
			# O painel do castelo fica aberto até o fim: o resultado tem de fechá-lo.
			deixou_aberto = true
			await _abrir_o_castelo(tela)
	# Os sinalizadores trocados no último quadro saem da memória no quadro seguinte.
	await wait_process_frames(2)
	j.nos_no_fim = _contar_nos(tela)
	j.milissegundos = Time.get_ticks_msec() - inicio
	gut.p("fase pela tela: %s com %d vidas (perdidas por rota %s), %d quadros, %d ms, nós %d -> %d; torres sem ponto tocável %s" % [tela.partida.registro.valor_de("resultado"), tela.partida.vidas, tela.partida.registro.valor_de("vidas perdidas por rota"), j.quadros, j.milissegundos, j.nos_no_comeco, j.nos_no_fim, j.torres_sem_toque])
	return j


func _jogo_pronto() -> Jogo:
	if _jogo == null:
		_jogo = await _jogar()
	return _jogo


func test_a_fase_vai_ate_a_tela_de_resultado() -> void:
	var j: Jogo = await _jogo_pronto()
	var tela := j.tela
	assert_true(_visivel(tela, "TelaDeResultado"), "o resultado apareceu")
	assert_lt(j.quadros, LIMITE_DE_QUADROS)
	assert_false(tela.partida.em_curso())
	assert_eq(tela.partida.ondas.iniciadas, 10, "as dez ondas começaram")


func test_os_comandos_entraram_pela_tela() -> void:
	var j: Jogo = await _jogo_pronto()
	var r := j.tela.partida.registro
	assert_eq(r.torres_construidas, PONTOS_DE_TORRE.size())
	assert_gt(r.evolucoes_de_torre, 0)
	assert_gt(r.compras_por_montagem, COMPRAS_DA_DEFESA, "a defesa e reforços montados nas cartas")
	assert_gt(r.compras_por_repetir, 0)
	assert_gt(r.movimentos_da_bandeira, 0)
	assert_eq(r.ordens_de_movimento, 1)
	assert_eq(r.antecipacoes, Roteiro.ANTECIPADAS.size())
	assert_eq(r.antecipacoes_por_toque_duplo, 1)
	var medidas := j.tela._leituras.medidas
	assert_eq(medidas.pausas_taticas, 1)
	assert_eq(medidas.pausas_de_menu, 1)
	assert_gt(medidas.segundos_em_2x, 0.0)


func test_nada_fica_aberto_atras_do_resultado() -> void:
	var j: Jogo = await _jogo_pronto()
	var tela := j.tela
	for nome in ["PainelDoCastelo", "CardDaTorre", "PainelDaOnda", "MenuDePausa", "FaixaDaSelecao",
			"PainelDoRegistro", "GrupoDoTempo"]:
		assert_false(_visivel(tela, nome), "%s fechado atrás do resultado" % nome)
	assert_eq(tela.get_node("%Sinalizadores").get_child_count(), 0, "nenhum sinalizador")
	assert_false(tela._paineis.modo_bandeira)


func test_os_desenhos_so_mostram_quem_existe() -> void:
	var j: Jogo = await _jogo_pronto()
	var tela := j.tela
	var p := tela.partida
	var por_linha := { FichaUnidade.Linha.INFANTARIA: 0, FichaUnidade.Linha.ARQUEIRO: 0, FichaUnidade.Linha.CAVALARIA: 0 }
	var feridos := 0
	for inimigo in p.inimigos:
		por_linha[inimigo.ficha.linha] += 1
		if inimigo.vida < inimigo.ficha.vida:
			feridos += 1
	for linha: FichaUnidade.Linha in por_linha:
		assert_eq(tela.desenho.pecas_visiveis(linha), por_linha[linha], "inimigos da linha %d" % linha)
	var unidades := 0
	var tropas := 0
	for tropa in p.tropas.em_campo:
		unidades += tropa.unidades.size()
		tropas += 1
		for unidade in tropa.unidades:
			if unidade.vida < unidade.ficha.vida:
				feridos += 1
	assert_eq(tela.desenho_de_tropas.pecas_visiveis(), unidades, "unidades")
	assert_eq(tela.desenho_de_tropas.numeros_visiveis().size(), tropas, "números das tropas")
	assert_eq(tela.desenho_de_flechas.pecas_visiveis(), p.projeteis.em_voo.size(), "flechas")
	assert_eq(tela._leituras.barras.barras().size(), feridos, "barras de vida")


func test_o_registro_mostrado_tem_as_linhas_da_partida_e_as_da_tela() -> void:
	var j: Jogo = await _jogo_pronto()
	var tela := j.tela
	_apertar(tela, "BotaoRegistro")
	assert_true(_visivel(tela, "PainelDoRegistro"))
	var texto: String = (tela.get_node("%TextoDoRegistro") as TextEdit).text
	assert_true(texto.begins_with(tela.partida.registro.como_texto() + "\n\n"), "começa pelo registro da partida")
	var medidas := tela._leituras.medidas
	for linha in ["versão: %s" % Versao.atual(), "pausas táticas: 1", "pausas de menu: 1",
			"tempo em 2x em segundos: %d" % roundi(medidas.segundos_em_2x)]:
		assert_true(texto.contains("\n" + linha + "\n") or texto.ends_with("\n" + linha), linha)
	assert_true(texto.contains("\ndata: "))
	for inicio in ["quadros por segundo em 1x: ", "quadros por segundo em 2x: ", "travadas de mais de 1 segundo: "]:
		assert_true(texto.contains("\n" + inicio), inicio)
	assert_true(texto.contains("quadros por segundo em 1x: " + medidas.texto_dos_quadros(1) + "\n"), "a linha de 1x é a das medidas")
	_apertar(tela, "BotaoFecharRegistro")


## Em nenhum momento da partida uma torre construída ficou sem ponto onde o dedo a toque (T9, #163):
## as tropas em fileira ao lado dela não a cobrem.
func test_nenhuma_torre_construida_fica_sem_ponto_tocavel_durante_a_partida() -> void:
	var j: Jogo = await _jogo_pronto()
	assert_gt(j.amostras, 40, "a partida foi amostrada a cada %d passos" % AMOSTRA_A_CADA)
	assert_gt(j.amostras_com_tres_torres, 40, "quase toda amostra tem as três torres construídas")
	assert_gt(j.pares, 120, "pares torre/amostra conferidos")
	assert_eq(j.torres_sem_toque, PackedStringArray(), "torres sem ponto tocável")


func test_a_tela_nao_vaza_no() -> void:
	var j: Jogo = await _jogo_pronto()
	assert_lte(j.nos_no_fim, 2 * j.nos_no_comeco, "nós no fim (%d) até o dobro do começo (%d)" % [j.nos_no_fim, j.nos_no_comeco])



func _replay_pronto() -> Partida:
	var j: Jogo = await _jogo_pronto()
	if _replay == null:
		var inicio := Time.get_ticks_msec()
		_replay = Partida.new(Catalogo.fase(&"praia_de_troia"))
		_conferencia = Roteiro.Conferencia.new()
		_resumos_do_replay = {}
		var depois := func(q: Partida) -> void:
			_conferencia.depois_do_passo(q)
			if j.resumos.has(q.relogio.passo):
				_resumos_do_replay[q.relogio.passo] = Roteiro.resumo_do_estado(q)
		Roteiro.repetir_comandos(self, _replay, j.tela.partida.comandos, LIMITE_DE_QUADROS * 8,
				func(id: String) -> FichaUnidade: return Catalogo.unidade(StringName(id)), depois)
		gut.p("replay no núcleo: %d ms" % (Time.get_ticks_msec() - inicio))
	return _replay


## A tela não muda a partida por fora dos comandos (desenho, seção 1): o replay, só no núcleo, da
## lista de comandos que a tela deu dá o mesmo registro.
func test_o_replay_no_nucleo_dos_comandos_da_tela_da_o_mesmo_registro() -> void:
	var j: Jogo = await _jogo_pronto()
	var b: Partida = await _replay_pronto()
	assert_false(b.em_curso())
	assert_eq(b.registro.como_texto(), j.tela.partida.registro.como_texto())
	assert_eq(j.resumos.size(), 10, "um resumo por começo de onda")
	for passo: int in j.resumos:
		assert_eq(_resumos_do_replay.get(passo, "nada"), j.resumos[passo], "estado no passo %d" % passo)


## O registro da fase jogada pela tela, conferido passo a passo no replay (que é a mesma partida, pelo
## teste acima); a rota C sem tropa deixa passar inimigos, então há vidas perdidas a conferir.
func test_o_registro_da_fase_pela_tela_e_coerente_e_tem_vidas_perdidas() -> void:
	var b: Partida = await _replay_pronto()
	assert_gt(b.fase.vidas - b.registro.vidas_no_fim, 0, "perdeu vidas")
	_conferencia.conferir(self, b)
