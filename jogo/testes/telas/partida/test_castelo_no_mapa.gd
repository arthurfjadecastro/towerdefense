extends "res://testes/apoio/base_de_tela.gd"
# #200: o castelo é tocado direto no mapa; saíram os dois botões do canto e a faixa do modo. #225, #233
# e #252: saem, nesta ordem, o toque, o desenho e a regra que escolhia antes o ponto das próximas compras
# (ver o desenho do #252). A tropa comprada nasce no portão e espera ali até o jogador mandá-la.

const FaseDeEnsaio := preload("res://testes/apoio/fase_de_ensaio.gd")
const Fabrica := preload("res://testes/apoio/fabrica.gd")
const ToqueDireto := preload("res://testes/apoio/toque_direto.gd")
const MontagemPelaTela := preload("res://testes/apoio/montagem_pela_tela.gd")
const CENA := preload("res://telas/partida/tela_partida.tscn")
const Painel := DonoDosPaineis.PainelAberto
const PASSO_DA_VARREDURA := 20
## Na fase de teste: o eixo da rota 0 (vertical, de (0, -25) a (0, -5)).
const NA_ROTA_A := Vector2(0, -15)

var _vp: SubViewport


func _fase() -> FichaFase:
	var grupos: Array[FichaGrupoDeOnda] = []
	for rota in 3:
		grupos.append(Fabrica.grupo(Fabrica.inimigo(), 2, rota))
	var ondas: Array[FichaOnda] = [Fabrica.onda(grupos)]
	return Fabrica.fase_com_ondas(ondas, 10.0)


## `praia`: a praia de Troia de verdade (as rotas, o castelo e as torres que o jogador vê); sem
## `com_heroi`, sem o Heitor no portão (#277).
func _montar(altura := 1920, praia := false, com_heroi := true) -> TelaPartida:
	_vp = SubViewport.new()
	_vp.size = Vector2i(1080, altura)
	add_child_autofree(_vp)
	var tela: TelaPartida = CENA.instantiate()
	var fase := Catalogo.fase(&"praia_de_troia") if praia else _fase()
	# Mudou em 26/12/2026, pedido do John (teto de 50 tropas na praia): sem o teto, porque estes testes enchem o
	# campo para medir o que cobre o quê.
	fase = FaseDeEnsaio.sem_teto(fase)
	tela.configurar_fase(fase if com_heroi else FaseDeEnsaio.sem_heroi(fase))
	tela.configurar_cartas(Fabrica.lista([Fabrica.infantaria(), Fabrica.arqueiro(), Fabrica.cavalaria()]))
	_vp.add_child(tela)
	tela.set_process(false)
	await wait_process_frames(2)
	return tela


func _comandos(tela: TelaPartida, nome: StringName) -> int:
	return tela.partida.comandos.filter(func(c: Comando) -> bool: return c.nome == nome).size()


func _unidades(quantas: int, ficha: FichaUnidade) -> Array[FichaUnidade]:
	var lista: Array[FichaUnidade] = []
	for _i in quantas:
		lista.append(ficha)
	return lista


## Abre o castelo tocando no corpo dele, compra pelas cartas (sem elas, duas infantarias) e fecha o painel.
func _comprar_pela_tela(tela: TelaPartida, cartas: Array = [0, 0]) -> Tropa:
	var antes := tela.partida.tropas.em_campo.size()
	ToqueDireto.tocar_no_castelo(tela)
	assert_true(tela.get_node("%PainelDoCastelo").visible, "o toque no castelo abriu o painel")
	MontagemPelaTela.montar_e_comprar(tela, cartas)
	assert_eq(tela.partida.tropas.em_campo.size(), antes + 1, "a compra foi aceita")
	tela.get_node("%BotaoFecharCastelo").pressed.emit()
	tela._process(0.0)
	return tela.partida.tropas.em_campo.back()


## A tropa está no portão, parada: a posição e o ponto de defesa no portão, sem caminho a andar.
func _parada_no_portao(tela: TelaPartida, tropa: Tropa, contexto: String) -> bool:
	var mapa := tela.partida.mapa
	var no_portao := (mapa.ponto_de(tropa.posicao).distance_to(mapa.portao) < 0.001
			and mapa.ponto_de(tropa.ponto_de_defesa).distance_to(mapa.portao) < 0.001
			and tela.partida.tropas.esta_no_ponto(tropa))
	assert_true(no_portao, contexto + ": a tropa %d parada no portão" % tropa.id)
	return no_portao


## Os nós da tela com `palavra` no nome, sem distinguir maiúsculas.
func _nos_com_a_palavra(tela: TelaPartida, palavra: String) -> Array[String]:
	var achados: Array[String] = []
	for no in tela.find_children("*", "", true, false):
		if str(no.name).to_lower().contains(palavra):
			achados.append(str(tela.get_path_to(no)))
	return achados


## Os textos de todos os nós da tela com `palavra`, visíveis ou não (rótulos, botões, rótulos 3D, campos
## de texto e o que mais tiver `text`, e as dicas `tooltip_text`).
func _textos_com_a_palavra(tela: TelaPartida, palavra: String) -> Array[String]:
	var achados: Array[String] = []
	for no in tela.find_children("*", "", true, false):
		for propriedade in ["text", "tooltip_text"]:
			var texto = no.get(propriedade) if propriedade in no else null
			if texto is String and (texto as String).to_lower().contains(palavra):
				achados.append("%s (%s): %s" % [tela.get_path_to(no), propriedade, texto])
	return achados


# --- O que saiu ---

func test_nao_ha_barra_de_acoes_nem_botoes_do_canto_nem_faixa_do_modo() -> void:
	var tela := await _montar()
	# Os dois botões antigos com a palavra da guarda no nome ficam com a guarda da tela, abaixo.
	for nome in ["BarraDeAcoes", "GrupoDosComandos", "BotaoCastelo", "FaixaDoModo", "TextoDoModo",
			"BotaoCancelarModo"]:
		assert_null(tela.get_node_or_null("%" + nome), "%" + nome)
		assert_null(tela.find_child(nome, true, false), nome)


# --- A guarda da tela: o Marco 1 sem bandeira (#233, #252) ---

## A guarda da tela (com a do núcleo, `test_partida_sem_bandeira.gd`, os únicos lugares de `jogo/` que
## escrevem a palavra). Nenhum nó da tela tem a palavra no nome, e nenhum texto de nó, visível ou não (a
## tela da partida, o painel do castelo, a tela de resultado e o painel do registro estão todos na árvore
## da tela), a tem: com o painel do castelo fechado e aberto (com uma tropa montada, a segunda linha do
## Treinar tropa mostra o destino; depois da compra, o aviso), com uma tropa mandada para uma rota e, no
## fim da partida, na tela de resultado e no painel do registro.
func test_a_tela_nao_tem_bandeira() -> void:
	var palavra := "bandeira"
	var tela := await _montar()
	tela._process(0.0)
	assert_false(tela.get_node("%BotaoRegistro").is_visible_in_tree(), "o botão do registro ainda escondido")
	var escondidos := _textos_com_a_palavra(tela, "registro da partida")
	assert_true(escondidos.any(func(achado: String) -> bool: return achado.contains("BotaoRegistro")),
			"a busca lê os nós escondidos, como o botão do registro (o teste só vale assim): %s" % [escondidos])
	assert_eq(_nos_com_a_palavra(tela, palavra), [] as Array[String], "nenhum nó")
	assert_eq(_textos_com_a_palavra(tela, palavra), [] as Array[String], "painel fechado")
	ToqueDireto.tocar_no_castelo(tela)
	assert_true(tela.get_node("%PainelDoCastelo").visible, "o painel abriu (o teste só vale assim)")
	tela._process(0.0)
	assert_eq(_textos_com_a_palavra(tela, palavra), [] as Array[String], "painel aberto, montagem vazia")
	MontagemPelaTela.montar(tela, [0, 0])
	tela._process(0.0)
	assert_eq(_textos_com_a_palavra(tela, palavra), [] as Array[String], "painel aberto, com o destino à vista")
	MontagemPelaTela.comprar(tela)
	tela._process(0.0)
	assert_eq(_textos_com_a_palavra(tela, palavra), [] as Array[String], "painel aberto, com o aviso da compra")
	tela.get_node("%BotaoFecharCastelo").pressed.emit()
	assert_eq(tela.partida.mover_tropa(tela.partida.tropas.em_campo[0].id, NA_ROTA_A), Recusa.NENHUMA)
	for _quadro in 20:
		tela._process(0.05)
	assert_eq(_nos_com_a_palavra(tela, palavra), [] as Array[String], "com a tropa mandada")
	assert_eq(_textos_com_a_palavra(tela, palavra), [] as Array[String], "com a tropa mandada")
	assert_eq(tela.partida.desistir(), Recusa.NENHUMA)
	tela._process(0.016)
	assert_eq(_textos_com_a_palavra(tela, palavra), [] as Array[String], "na tela de resultado")
	tela.get_node("%BotaoRegistro").pressed.emit()
	var registro: TextEdit = tela.get_node("%TextoDoRegistro")
	assert_true(registro.is_visible_in_tree(), "o painel do registro abriu (o teste só vale assim)")
	assert_string_contains(registro.text, "ordens de movimento: 1", false)
	assert_eq(_nos_com_a_palavra(tela, palavra), [] as Array[String], "com o painel do registro")
	assert_eq(_textos_com_a_palavra(tela, palavra), [] as Array[String], "no painel do registro")


## A tropa comprada pela tela nasce no portão e fica parada nele, passo a passo, por 200 passos; só a
## ordem de movimento pela tela (tocar na tropa e numa rota) a tira de lá.
func test_tropa_comprada_fica_parada_no_portao() -> void:
	var tela := await _montar()
	var tropa := _comprar_pela_tela(tela)
	var paradas := 0
	for _passo in 200:
		tela.partida.avancar_passo()
		var mapa := tela.partida.mapa
		if (mapa.ponto_de(tropa.posicao).distance_to(mapa.portao) < 0.001
				and tela.partida.tropas.esta_no_ponto(tropa)):
			paradas += 1
	tela._process(0.0)
	assert_eq(paradas, 200, "parada no portão em todos os passos")
	_parada_no_portao(tela, tropa, "depois de 200 passos")
	assert_eq(_comandos(tela, &"mover_tropa"), 0, "nenhuma ordem de movimento até aqui")
	tela.tocar_no_mapa(tela.desenho_de_tropas.area_na_tela(tropa, tela.vista.camera).get_center())
	assert_eq(tela.tropa_selecionada, tropa.id, "o toque na tropa a seleciona")
	tela.tocar_no_mapa(tela.vista.na_tela(NA_ROTA_A))
	assert_eq(tropa.ponto_de_defesa.rota, 0, "a ordem a manda para a rota A")
	for _passo in 20:
		tela.partida.avancar_passo()
	assert_gt(tela.partida.mapa.ponto_de(tropa.posicao).distance_to(tela.partida.mapa.portao), 0.1, "saiu do portão")


## Duas compras seguidas: as duas ficam paradas no portão, cada uma na sua vaga, e tocar em cada uma
## seleciona a tropa certa.
func test_duas_compras_ficam_no_portao_e_sao_selecionaveis() -> void:
	for altura in [1920, 3000]:
		var tela := await _montar(altura, true)
		var primeira := _comprar_pela_tela(tela)
		var segunda := _comprar_pela_tela(tela)
		assert_ne(primeira.vaga, segunda.vaga, "vagas diferentes em %d" % altura)
		for _passo in 100:
			tela.partida.avancar_passo()
		tela._process(0.0)
		for tropa in [primeira, segunda]:
			_parada_no_portao(tela, tropa, "em %d" % altura)
			tela.tocar_no_mapa(tela.desenho_de_tropas.area_na_tela(tropa, tela.vista.camera).get_center())
			assert_eq(tela.tropa_selecionada, tropa.id, "o toque seleciona a tropa %d em %d" % [tropa.id, altura])
			tela._paineis.fechar_o_que_esta_aberto()
			tela._process(0.0)


## O jogador compra várias tropas seguidas, sem mandá-las, e todas esperam no portão (revisão do #233).
## Na praia, em 1920, 2340 e 3000, compra pela tela 15 tropas (montadas com as `cartas`; sem elas, 2
## infantarias) sem mover nenhuma e, depois de 4, 5, 6, 8, 10 e 15 compras, passa cada tropa a
## `conferir(tela, tropa, contexto)`, que devolve as falhas. Com 15, as cinco fileiras de 3 na frente do
## portão estão cheias (#252).
func _ate_quinze_tropas_no_portao(conferir: Callable, cartas: Array = [0, 0]) -> Array[String]:
	var falhas: Array[String] = []
	for altura in [1920, 2340, 3000]:
		var tela := await _montar(altura, true)
		tela.partida.economia.comida = 100000
		var tropas: Array[Tropa] = []
		for quantas in range(1, 16):
			tropas.append(_comprar_pela_tela(tela, cartas))
			if not (quantas in [4, 5, 6, 8, 10, 15]):
				continue
			for tropa in tropas:
				var contexto := "%d, %d tropas, tropa %d (vaga %d, ponto %s)" % [altura, quantas, tropa.id, tropa.vaga,
						tela.partida.mapa.ponto_de(tropa.posicao)]
				falhas.append_array(conferir.call(tela, tropa, contexto))
	return falhas


## Cada tropa fica nos limites do mapa (o ponto e cada unidade), inteira na tela abaixo da barra do
## topo, e o toque no centro dela a seleciona.
func test_ate_quinze_tropas_esperando_no_portao_ficam_dentro_do_mapa_e_tocaveis() -> void:
	var falhas := await _ate_quinze_tropas_no_portao(func(tela: TelaPartida, tropa: Tropa, contexto: String) -> Array[String]:
		var achadas: Array[String] = []
		var mapa := tela.partida.mapa
		if not mapa.nos_limites(mapa.ponto_de(tropa.posicao)):
			achadas.append("%s: o ponto fora dos limites %s" % [contexto, mapa.limites])
		for unidade in tropa.unidades:
			if not mapa.nos_limites(unidade.pos):
				achadas.append("%s: unidade %d em %s fora dos limites %s" % [contexto, unidade.id, unidade.pos, mapa.limites])
		var altura := tela.get_viewport_rect().size.y
		var topo: float = tela.get_node("%BarraDoTopo").get_global_rect().end.y
		var area := tela.desenho_de_tropas.area_na_tela(tropa, tela.vista.camera)
		if not Rect2(0, topo, 1080, altura - topo).encloses(area):
			achadas.append("%s: a tropa %s sai da tela" % [contexto, area])
		tela.tocar_no_mapa(area.get_center())
		if tela.tropa_selecionada != tropa.id:
			achadas.append("%s: o toque em %s selecionou %d" % [contexto, area.get_center(), tela.tropa_selecionada])
		tela._paineis.fechar_o_que_esta_aberto()
		tela._process(0.0)
		return achadas)
	assert_eq(falhas, [] as Array[String])


## Nenhum pixel opaco do desenho do castelo cobre as unidades das tropas que esperam no portão. Era
## pendente desde a revisão do #233: as fileiras do portão iam para trás (y 27; 29,5; 32; 34,5), por trás da
## muralha, e o castelo cobria de 20 a 792 px por unidade a partir de 5 tropas em 1920 e de 6 em 3000.
## Desde o #252 elas vão para a frente (y 27; 24,5; 22; 19,5; 17), e ninguém fica atrás do portão. Com a
## arte do cenário pintado da praia (#255). O registro do teste mostra, por altura, o maior número de px
## cobertos e a menor folga, na tela, da base das unidades até o alto do desenho.
func test_ate_quinze_tropas_esperando_no_portao_nao_ficam_atras_do_castelo() -> void:
	var maior := {}
	var folga := {}
	var falhas := await _ate_quinze_tropas_no_portao(func(tela: TelaPartida, tropa: Tropa, contexto: String) -> Array[String]:
		var achadas: Array[String] = []
		_com_a_arte_do_cenario(tela)
		var altura := int(tela.get_viewport_rect().size.y)
		var alto_do_desenho := tela.vista.area_da_muralha_na_tela().position.y
		for unidade in tropa.unidades:
			var caixa := _caixa_da_unidade(unidade, tela.vista.camera)
			var cobertos := _pixels_opacos_do_castelo(tela, caixa)
			maior[altura] = maxi(maior.get(altura, 0), cobertos)
			folga[altura] = minf(folga.get(altura, INF), alto_do_desenho - caixa.end.y)
			if cobertos > 0:
				achadas.append("%s: o castelo cobre %d px da unidade %d em %s" % [contexto, cobertos, unidade.id, unidade.pos])
		return achadas)
	for altura in maior:
		gut.p("%d: o castelo cobre no máximo %d px de uma unidade; folga mínima %.1f px" % [altura, maior[altura], folga[altura]])
	assert_eq(falhas, [] as Array[String])


# --- O portão, com a tropa parada nele e o castelo atrás ---

## De 1920 a 3000, de 20 em 20, na praia: uma tropa de 10 cavalarias (a mais alta) parada no portão, por
## cima do castelo. O centro das unidades seleciona a tropa e o meio da muralha, abaixo dela, abre o castelo,
## também com a tropa selecionada (tira a seleção, #225).
func test_no_portao_a_tropa_e_a_muralha_pegam_o_toque_de_1920_a_3000() -> void:
	var falhas: Array[String] = []
	for altura in range(1920, 3001, PASSO_DA_VARREDURA):
		var tela := await _montar(altura, true)
		var portao := tela.partida.mapa.portao
		var tropa := Fabrica.tropa_parada(tela.partida, _unidades(10, Fabrica.cavalaria()), Posicao.no_castelo(portao))
		tela._process(0.0)
		var unidades := tela.desenho_de_tropas.area_na_tela(tropa, tela.vista.camera)
		if not Rect2(0, 0, 1080, altura).encloses(unidades):
			falhas.append("%d: a tropa (%s) sai da tela" % [altura, unidades])
		tela.tocar_no_mapa(unidades.get_center())
		if tela.tropa_selecionada != tropa.id:
			falhas.append("%d: o centro das unidades não pegou a tropa" % altura)
		# Mudou em 27/12/2026, pedido do John: o toque do castelo é só o meio da muralha; antes subia até a tropa.
		var muralha := tela.vista.centro_do_castelo_na_tela().get_center()
		if AlvoDoToque.area_de_toque(unidades).has_point(muralha):
			falhas.append("%d: a tropa do portão cobre o meio da muralha" % altura)
		tela.tocar_no_mapa(muralha)
		if not tela.get_node("%PainelDoCastelo").visible or tela.tropa_selecionada != 0:
			falhas.append("%d: com a tropa selecionada, a muralha abaixo dela não abriu o castelo" % altura)
		if _comandos(tela, &"mover_tropa") != 0:
			falhas.append("%d: a muralha deu ordem à tropa" % altura)
		tela._paineis.fechar()
		tela.tocar_no_mapa(muralha)
		if not tela.get_node("%PainelDoCastelo").visible:
			falhas.append("%d: sem seleção, a muralha abaixo da tropa não abriu o castelo" % altura)
	assert_eq(falhas, [] as Array[String])


# --- A etiqueta do castelo ---

func test_a_etiqueta_castelo_fica_no_corpo_do_castelo_e_some_com_o_painel_aberto() -> void:
	var tela := await _montar(1920, true)
	var etiqueta := tela.vista.etiqueta_do_castelo
	assert_eq(etiqueta.text, "Castelo")
	assert_true(etiqueta.visible)
	assert_eq(etiqueta.font_size, DesenhoDeTropas.TAMANHO_DA_FONTE, "no estilo do número das tropas")
	assert_eq(etiqueta.outline_size, DesenhoDeTropas.CONTORNO)
	assert_eq(etiqueta.billboard, BaseMaterial3D.BILLBOARD_ENABLED)
	assert_true(etiqueta.is_visible_in_tree(), "à vista na árvore")
	_com_a_arte_do_cenario(tela)
	# A posição: na base da muralha (no portão, recuada para o lado da câmera) e subida pelo offset, até
	# a linha da etiqueta na arte em uso.
	var portao := tela.partida.mapa.portao
	# Mudou em 26/12/2026, pedido do John (sem a faixa de grama embaixo do castelo): antes sempre no recuo mínimo,
	# depois na borda de baixo da tela.
	assert_almost_eq(tela.vista.camera.unproject_position(etiqueta.position).y, 1920.0, 1.0)
	assert_gte(etiqueta.position.z, portao.y + VistaDoMapa.RECUO_DA_MURALHA)
	# Mudou em 26/12/2026, pedido do John (#301, o castelo de ponta a ponta): a etiqueta sobe com o corpo, que
	# fica em cima da faixa de baixo dos arredores; sem arredores a subida é 0, como antes.
	assert_eq(etiqueta.offset, Vector2(0, (tela.vista.altura_da_etiqueta() + tela.vista.subida_do_corpo()) / DesenhoDeTropas.TAMANHO_DO_PIXEL))
	var area := tela.vista.area_da_etiqueta_do_castelo_na_tela()
	var castelo := tela.vista.area_do_castelo_na_tela()
	assert_true(castelo.encloses(area), "dentro da caixa do corpo: tocar nela é tocar no castelo")
	assert_almost_eq(area.get_center().x, tela.vista.na_tela(portao).x, 2.0, "no meio, acima do portão do desenho")
	assert_gt(area.position.y, tela.vista.na_tela(portao).y, "na muralha, abaixo do portão do jogo na tela")
	# Mudou em 22/12/2026, pedido do John (#301, o castelo em arco colado na base da tela): a porta do
	# desenho deixou de caber no quarto de baixo da caixa do corpo (a conta de antes era `area.end.y <
	# castelo.end.y - castelo.size.y / 4.0`). A etiqueta continua acima dela, agora medida na arte: a
	# porta começa na primeira linha em que a arte aberta difere da fechada, no meio do portão.
	var muralha := tela.vista.area_da_muralha_na_tela()
	var cenario := tela.vista.cenario
	var fechada := cenario.arte_do_castelo.get_image()
	var aberta := cenario.arte_do_castelo_aberto.get_image()
	var coluna := cenario.portao_no_castelo.get_center().x
	var linha_da_porta := 0
	while (linha_da_porta < fechada.get_height()
			and fechada.get_pixel(coluna, linha_da_porta) == aberta.get_pixel(coluna, linha_da_porta)):
		linha_da_porta += 1
	assert_lt(linha_da_porta, fechada.get_height(), "a arte aberta abre a porta no meio do portão")
	var alto_da_porta := muralha.position.y + muralha.size.y * linha_da_porta / fechada.get_height()
	assert_lt(area.end.y, alto_da_porta, "e acima da porta do desenho")
	# Não é botão: o toque nela passa para o castelo.
	tela.tocar_no_mapa(area.get_center())
	assert_true(tela.get_node("%PainelDoCastelo").visible, "tocar na etiqueta abre o castelo")
	assert_false(etiqueta.visible, "some com o painel aberto")
	assert_false(etiqueta.is_visible_in_tree())
	tela.get_node("%BotaoFecharCastelo").pressed.emit()
	assert_true(etiqueta.is_visible_in_tree(), "volta ao fechar")
	ToqueDireto.tocar_no_castelo(tela)
	assert_false(etiqueta.is_visible_in_tree(), "some de novo ao abrir pelo toque no corpo")
	tela._paineis.fechar()
	assert_true(etiqueta.is_visible_in_tree(), "volta ao fechar pelo dono")


## De 1920 a 3000: com três tropas de 10 cavalarias paradas no portão, a etiqueta não cobre tropa, rota
## (com a travessia) nem sinalizador.
func test_a_etiqueta_nao_cobre_tropa_rota_nem_sinalizador_de_1920_a_3000() -> void:
	var falhas: Array[String] = []
	for altura in range(1920, 3001, PASSO_DA_VARREDURA):
		var tela := await _montar(altura, true)
		var portao := tela.partida.mapa.portao
		var obstaculos := {}
		for _vaga in 3:
			var tropa := Fabrica.tropa_parada(tela.partida, _unidades(10, Fabrica.cavalaria()), Posicao.no_castelo(portao))
			obstaculos["tropa %d" % tropa.id] = tela.desenho_de_tropas.area_na_tela(tropa, tela.vista.camera)
		for sinalizador: Button in tela.get_node("%Sinalizadores").get_children():
			obstaculos[sinalizador.name] = sinalizador.get_global_rect()
		tela._process(0.0)
		var etiqueta := tela.vista.area_da_etiqueta_do_castelo_na_tela()
		if not tela.vista.etiqueta_do_castelo.visible:
			falhas.append("%d: a etiqueta sumiu" % altura)
		for nome in obstaculos:
			if (obstaculos[nome] as Rect2).intersects(etiqueta):
				falhas.append("%d: a etiqueta %s cobre %s %s" % [altura, etiqueta, nome, obstaculos[nome]])
		for rota in tela.partida.mapa.rotas.size():
			for poligono in tela.vista.faixa_da_rota_na_tela(rota):
				if _cruza(poligono, etiqueta):
					falhas.append("%d: a etiqueta cobre a rota %d" % [altura, rota])
					break
	assert_eq(falhas, [] as Array[String])


# --- #201: o castelo maior e a meia-lua ---

## As imagens das artes já lidas, por textura.
var _imagens := {}


## A praia tem o cenário pintado, e o castelo desenhado é a arte dele (#255): os testes do castelo
## medem a arte em uso.
func _com_a_arte_do_cenario(tela: TelaPartida) -> void:
	assert_not_null(tela.vista.cenario, "a praia com o cenário pintado")
	if tela.vista.cenario != null:
		assert_same((tela.vista.get_node("Castelo") as Sprite3D).texture, tela.vista.cenario.arte_do_castelo,
				"o castelo é a arte do cenário")


func _imagem(textura: Texture2D) -> Image:
	if not _imagens.has(textura):
		var imagem := textura.get_image()
		if imagem.is_compressed():
			imagem.decompress()
		_imagens[textura] = imagem
	return _imagens[textura]


## Quantos pixels da tela, dentro de `area`, mostram um pixel opaco da arte do castelo (o desenho é um
## retângulo virado para a câmera, então cada ponto dele cai num pixel da arte por regra de três).
## Conta o corpo e, se houver, os arredores (#301, 26/12/2026: o castelo de ponta a ponta).
func _pixels_opacos_do_castelo(tela: TelaPartida, area: Rect2) -> int:
	var pecas := [[_imagem((tela.vista.get_node("Castelo") as Sprite3D).texture), tela.vista.area_da_muralha_na_tela()]]
	var arredores := tela.vista.get_node_or_null("ArredoresDoCastelo") as Sprite3D
	if arredores != null:
		pecas.append([_imagem(arredores.texture), tela.vista.area_dos_arredores_na_tela()])
	var opacos := 0
	for peca in pecas:
		var arte: Image = peca[0]
		var na_tela: Rect2 = peca[1]
		var corte := area.intersection(na_tela)
		if corte.size.x <= 0.0 or corte.size.y <= 0.0:
			continue
		for y in range(floori(corte.position.y), ceili(corte.end.y)):
			for x in range(floori(corte.position.x), ceili(corte.end.x)):
				if _opaco(arte, na_tela, Vector2(x + 0.5, y + 0.5)):
					opacos += 1
	return opacos


## O pixel da arte (desenhada no retângulo `na_tela`, virado para a câmera) sob o ponto da tela é opaco?
## `espelhada`: desenhada espelhada na horizontal. `ate_a_linha`: as linhas da arte abaixo desta ficam
## sob o chão e não contam (-1: contam todas).
func _opaco(arte: Image, na_tela: Rect2, ponto: Vector2, espelhada := false, ate_a_linha := -1) -> bool:
	var u := floori((ponto.x - na_tela.position.x) / na_tela.size.x * arte.get_width())
	var v := floori((ponto.y - na_tela.position.y) / na_tela.size.y * arte.get_height())
	if u < 0 or u >= arte.get_width() or v < 0 or v >= arte.get_height():
		return false
	if ate_a_linha >= 0 and v > ate_a_linha:
		return false
	if espelhada:
		u = arte.get_width() - 1 - u
	return arte.get_pixel(u, v).a > 0.0


## O retângulo, na tela, da caixa de uma unidade (a mesma caixa de `DesenhoDeTropas.area_na_tela`).
func _caixa_da_unidade(unidade: Unidade, camera: Camera3D) -> Rect2:
	var tamanho: Vector3 = DesenhoDeTropas.TAMANHOS[unidade.ficha.linha]
	var area := Rect2()
	var primeiro := true
	for altura in [0.0, tamanho.y]:
		for lado in [-1.0, 1.0]:
			for fundo in [-1.0, 1.0]:
				var ponto := camera.unproject_position(Vector3(unidade.pos.x + lado * tamanho.x / 2.0, altura,
						unidade.pos.y + fundo * tamanho.z / 2.0))
				area = Rect2(ponto, Vector2.ZERO) if primeiro else area.expand(ponto)
				primeiro = false
	return area


func _caixa_do_poligono(poligono: PackedVector2Array) -> Rect2:
	var caixa := Rect2(poligono[0], Vector2.ZERO)
	for ponto in poligono:
		caixa = caixa.expand(ponto)
	return caixa


## De 1920 a 3000, na praia, com três tropas de 10 cavalarias (a caixa maior) nas vagas do portão, com a
## fileira de trás: nenhum pixel opaco do desenho do castelo cobre unidade, o portão nem o fim de rota
## (os trechos e as juntas; a travessia vai até o portão e passa por trás da muralha). O alto do
## desenho não passa da linha do portão, a base não passa da borda de baixo da tela, a etiqueta fica no
## mesmo ponto do desenho (a linha dela na arte em uso, no meio: a 27 de 69 na arte do cenário da praia,
## a 36 de 88 na de sempre, 46 de 116 até 22/12/2026) e a caixa de toque do corpo não pega rota nenhuma, fora a travessia. (Com 18
## u e a base na borda do mapa, recuo 9, as torres da arte de antes cobriam até 837 px da fileira de
## trás; com 14 u, até 1457.)
func test_de_1920_a_3000_o_desenho_do_castelo_nao_cobre_unidade_portao_nem_fim_de_rota() -> void:
	var falhas: Array[String] = []
	for altura in range(1920, 3001, PASSO_DA_VARREDURA):
		var tela := await _montar(altura, true)
		if altura == 1920:
			_com_a_arte_do_cenario(tela)
		var portao := tela.partida.mapa.portao
		var camera := tela.vista.camera
		var obstaculos := {}
		for _vaga in 3:
			var tropa := Fabrica.tropa_parada(tela.partida, _unidades(10, Fabrica.cavalaria()), Posicao.no_castelo(portao))
			for unidade in tropa.unidades:
				obstaculos["unidade %d em %s" % [unidade.id, unidade.pos]] = _caixa_da_unidade(unidade, camera)
		obstaculos["portão"] = Rect2(tela.vista.na_tela(portao) - Vector2(3, 3), Vector2(6, 6))
		var caixa_de_toque := tela.vista.area_do_castelo_na_tela()
		for rota in tela.partida.mapa.rotas.size():
			var travessia := tela.partida.fase.rotas[rota].size() - 1
			var faixa := tela.vista.faixa_da_rota_na_tela(rota)
			for k in faixa.size():
				if k == travessia:
					continue
				obstaculos["rota %d, peça %d" % [rota, k]] = _caixa_do_poligono(faixa[k])
				if _cruza(faixa[k], caixa_de_toque):
					falhas.append("%d: a caixa de toque pega a rota %d, peça %d" % [altura, rota, k])
		for nome in obstaculos:
			var cobertos := _pixels_opacos_do_castelo(tela, obstaculos[nome])
			if cobertos > 0:
				falhas.append("%d: o castelo cobre %d px de %s" % [altura, cobertos, nome])
		var muralha := tela.vista.area_da_muralha_na_tela()
		if muralha.position.y < tela.vista.na_tela(portao).y - 1.0:
			falhas.append("%d: o alto da muralha (%.1f) passa do portão" % [altura, muralha.position.y])
		if muralha.end.y > altura + 1.0:
			falhas.append("%d: a base da muralha (%.1f) passa da borda de baixo da tela" % [altura, muralha.end.y])
		var etiqueta := tela.vista.area_da_etiqueta_do_castelo_na_tela().get_center()
		var linha := (muralha.end.y - etiqueta.y) / muralha.size.y
		var arte := (tela.vista.get_node("Castelo") as Sprite3D).texture
		var linha_na_arte := tela.vista.altura_da_etiqueta() / (VistaDoMapa.LARGURA_DO_CASTELO * arte.get_height() / arte.get_width())
		if absf(linha - linha_na_arte) > 0.03 or absf(etiqueta.x - muralha.get_center().x) > 2.0:
			falhas.append("%d: a etiqueta saiu do lugar no desenho (%.3f da base, x %.1f)" % [altura, linha, etiqueta.x])
	assert_eq(falhas, [] as Array[String])


## Em 1920, 2340 e 3000 a meia-lua desenhada encosta nas duas laterais da tela, na base.
func test_a_meia_lua_desenhada_toca_as_duas_laterais_da_tela() -> void:
	for altura in [1920, 2340, 3000]:
		var tela := await _montar(altura, true)
		var area := tela.vista.get_node("AreaDoCastelo") as MeshInstance3D
		var xs: Array[float] = []
		for v: Vector3 in area.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			if absf(area.position.z + v.z - tela.partida.fase.limites.end.y) < 0.001:
				xs.append(tela.vista.camera.unproject_position(area.position + v).x)
		assert_almost_eq(xs.min(), 0.0, 4.0, "a lateral esquerda em %d" % altura)
		assert_almost_eq(xs.max(), 1080.0, 4.0, "a lateral direita em %d" % altura)


# --- #255: os enfeites do cenário pintado (tochas e tendas) não cobrem o que importa ---

const ALTURAS_DOS_ENFEITES := [1920, 2340, 3000]
## A maior tropa: 10 cavalarias (a de caixa mais alta), montada pelas cartas (a carta 2 é a cavalaria).
const CARTAS_DA_MAIOR_TROPA := [2, 2, 2, 2, 2, 2, 2, 2, 2, 2]
## Os pontos de cada rota para onde as tropas são mandadas, em frações do comprimento da rota: do começo
## (0) ao fim (1, na entrada da meia-lua, perto das tendas).
const FRACOES_DA_ROTA := [0.0, 1.0 / 6.0, 2.0 / 6.0, 3.0 / 6.0, 4.0 / 6.0, 5.0 / 6.0, 1.0]
## Quantas tropas vão para o mesmo ponto: as três vagas da fileira da frente (o meio e os dois lados).
const TROPAS_POR_PONTO := 3
## O máximo de passos da partida para as tropas chegarem, e os passos a mais depois disso, para as
## unidades se arrumarem nos lugares do bloco.
const PASSOS_PARA_CHEGAR := 8000
const PASSOS_PARA_ARRUMAR := 60
## A amostragem do eixo das rotas e das travessias: um ponto a cada `PASSO_NO_EIXO` u, e o alvo de cada
## ponto é um quadrado de 6 px em volta dele na tela (como o do portão, acima).
const PASSO_NO_EIXO := 0.5
const MEIO_ALVO_DO_EIXO := 3.0


## Os enfeites montados e o que a conta precisa de cada um: o nome, o sprite, a imagem da arte, a linha da
## base e o retângulo dele na tela.
func _enfeites(tela: TelaPartida) -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	for enfeite: EnfeiteDoCenario in tela.vista.cenario.enfeites:
		lista.append(_enfeite_na_conta(tela.vista.get_node("Enfeites/" + String(enfeite.nome)) as Sprite3D,
				enfeite.linha_da_base, tela.vista.camera))
	return lista


func _enfeite_na_conta(sprite: Sprite3D, linha_da_base: int, camera: Camera3D) -> Dictionary:
	return {"nome": String(sprite.name), "sprite": sprite, "arte": _imagem(sprite.texture), "base": linha_da_base,
			"area": _area_do_sprite_na_tela(sprite, camera)}


## O retângulo, na tela, de um sprite virado para a câmera e sem centralizar (o castelo, os enfeites):
## do `offset` ao `offset` mais o tamanho da arte, em pixels da arte, nos eixos da câmera.
func _area_do_sprite_na_tela(sprite: Sprite3D, camera: Camera3D) -> Rect2:
	var tamanho := Vector2(sprite.texture.get_size())
	var eixo_x := camera.global_basis.x * sprite.pixel_size
	var eixo_y := camera.global_basis.y * sprite.pixel_size
	var area := Rect2()
	var primeiro := true
	for canto: Vector2 in [sprite.offset, sprite.offset + Vector2(tamanho.x, 0), sprite.offset + Vector2(0, tamanho.y),
			sprite.offset + tamanho]:
		var ponto := camera.unproject_position(sprite.global_position + eixo_x * canto.x + eixo_y * canto.y)
		area = Rect2(ponto, Vector2.ZERO) if primeiro else area.expand(ponto)
		primeiro = false
	return area


## Quantos pixels da tela, dentro de `area`, mostram um pixel opaco do enfeite (só as linhas da arte até
## a base: as de baixo ficam sob o chão). Com `tambem`, só os pontos em que `tambem.call(ponto)` é verdade.
## Não olha a profundidade.
func _pixels_opacos_do_enfeite(enfeite: Dictionary, area: Rect2, tambem := Callable()) -> int:
	var no_enfeite: Rect2 = enfeite["area"]
	var corte := area.intersection(no_enfeite)
	if corte.size.x <= 0.0 or corte.size.y <= 0.0:
		return 0
	var sprite: Sprite3D = enfeite["sprite"]
	var opacos := 0
	for y in range(floori(corte.position.y), ceili(corte.end.y)):
		for x in range(floori(corte.position.x), ceili(corte.end.x)):
			var ponto := Vector2(x + 0.5, y + 0.5)
			if _opaco(enfeite["arte"], no_enfeite, ponto, sprite.flip_h, enfeite["base"]) \
					and (tambem.is_null() or tambem.call(ponto)):
				opacos += 1
	return opacos


## A distância de um ponto do mundo à câmera, ao longo do eixo dela. Os sprites virados para a câmera
## (unidades, castelo, enfeites) ficam inteiros nessa distância, a do nó: ela decide quem é desenhado
## por cima.
func _profundidade(camera: Camera3D, ponto: Vector3) -> float:
	return -(camera.global_transform.affine_inverse() * ponto).z


## O enfeite está mais perto da câmera que o ponto do mundo (é desenhado por cima do que fica ali)?
func _na_frente_de(enfeite: Dictionary, camera: Camera3D, ponto: Vector3) -> bool:
	return _profundidade(camera, (enfeite["sprite"] as Sprite3D).global_position) < _profundidade(camera, ponto)


## Os px opacos do enfeite sobre a caixa da unidade: `[na tela, cobertos]`. "Na tela" não olha a
## profundidade; "cobertos" só conta se o enfeite está entre a unidade e a câmera (atrás dela, ele é
## desenhado atrás e não a cobre).
func _sobre_a_unidade(enfeite: Dictionary, unidade: Unidade, camera: Camera3D) -> Array:
	var na_tela := _pixels_opacos_do_enfeite(enfeite, _caixa_da_unidade(unidade, camera))
	var na_frente := _na_frente_de(enfeite, camera, Vector3(unidade.pos.x, 0, unidade.pos.y))
	return [na_tela, na_tela if na_frente else 0]


## Os px opacos do enfeite sobre pixels opacos da muralha: `[na tela, cobertos]` ("cobertos" só se o
## enfeite está à frente da muralha; atrás, a muralha o esconde).
func _sobre_a_muralha(enfeite: Dictionary, tela: TelaPartida) -> Array:
	var castelo := tela.vista.get_node("Castelo") as Sprite3D
	var muralha := tela.vista.area_da_muralha_na_tela()
	var arte := _imagem(castelo.texture)
	var na_tela := _pixels_opacos_do_enfeite(enfeite, muralha,
			func(ponto: Vector2) -> bool: return _opaco(arte, muralha, ponto))
	return [na_tela, na_tela if _na_frente_de(enfeite, tela.vista.camera, castelo.global_position) else 0]


## Nas três alturas, na praia, com até 15 tropas de 10 cavalarias compradas pela tela esperando no
## portão (como no teste do castelo): nenhuma tocha ou tenda cobre unidade nenhuma. O registro do teste
## mostra o maior número de px por enfeite e altura.
func test_os_enfeites_nao_cobrem_as_tropas_que_esperam_no_portao() -> void:
	var maior := {}
	var falhas := await _ate_quinze_tropas_no_portao(func(tela: TelaPartida, tropa: Tropa, contexto: String) -> Array[String]:
		var achadas: Array[String] = []
		if tropa.unidades.size() != CARTAS_DA_MAIOR_TROPA.size():
			achadas.append("%s: a tropa tem %d unidades" % [contexto, tropa.unidades.size()])
		var altura := int(tela.get_viewport_rect().size.y)
		for enfeite in _enfeites(tela):
			var chave := "%s em %d" % [enfeite["nome"], altura]
			maior[chave] = maior.get(chave, [0, 0])
			for unidade in tropa.unidades:
				var conta := _sobre_a_unidade(enfeite, unidade, tela.vista.camera)
				maior[chave] = [maxi(maior[chave][0], conta[0]), maxi(maior[chave][1], conta[1])]
				if conta[1] > 0:
					achadas.append("%s: %s cobre %d px da unidade %d em %s" % [contexto, enfeite["nome"], conta[1],
							unidade.id, unidade.pos])
		return achadas, CARTAS_DA_MAIOR_TROPA)
	assert_eq(maior.size(), CenarioPintado.da_fase(&"praia_de_troia").enfeites.size() * ALTURAS_DOS_ENFEITES.size(),
			"cada enfeite medido nas três alturas")
	var linhas: Array[String] = []
	for chave in maior:
		linhas.append("%s: no máximo %d px sobre uma unidade na tela, %d cobertos" % [chave, maior[chave][0], maior[chave][1]])
	gut.p("Enfeites sobre as unidades do portão (tropas de 10 cavalarias):\n" + "\n".join(linhas))
	assert_eq(falhas, [] as Array[String])


## Para cada altura: abre a praia, compra pela tela 3 tropas de 10 cavalarias para cada rota e, para cada
## fração de `FRACOES_DA_ROTA`, manda as 3 de cada rota para o MESMO ponto da rota delas (o comando
## `mover_tropa`, o do toque do jogador), avança a partida até todas pararem e passa cada tropa a
## `conferir(tela, tropa, contexto)`, que devolve as falhas.
func _tres_tropas_em_cada_ponto_das_rotas(conferir: Callable) -> Array[String]:
	var falhas: Array[String] = []
	for altura in ALTURAS_DOS_ENFEITES:
		var tela := await _montar(altura, true)
		tela.partida.economia.comida = 100000
		var mapa := tela.partida.mapa
		var por_rota: Array = []
		for rota in mapa.rotas.size():
			var tropas: Array[Tropa] = []
			for _vez in TROPAS_POR_PONTO:
				tropas.append(_comprar_pela_tela(tela, CARTAS_DA_MAIOR_TROPA))
			por_rota.append(tropas)
		for fracao: float in FRACOES_DA_ROTA:
			var pontos: Array[Vector2] = []
			for rota in mapa.rotas.size():
				var caminho: Rota = mapa.rotas[rota]
				pontos.append(caminho.ponto_em(caminho.comprimento * fracao))
				for tropa: Tropa in por_rota[rota]:
					var recusa := tela.partida.mover_tropa(tropa.id, pontos[rota])
					if recusa != Recusa.NENHUMA:
						falhas.append("%d: a ordem para a rota %d foi recusada (%s)" % [altura, rota, recusa])
			var passos := 0
			while passos < PASSOS_PARA_CHEGAR and not _todas_paradas(tela, por_rota):
				tela.partida.avancar_passo()
				passos += 1
			for _passo in PASSOS_PARA_ARRUMAR:
				tela.partida.avancar_passo()
			if not _todas_paradas(tela, por_rota):
				falhas.append("%d, %.2f: as tropas não chegaram em %d passos" % [altura, fracao, PASSOS_PARA_CHEGAR])
			for rota in mapa.rotas.size():
				for tropa: Tropa in por_rota[rota]:
					var contexto := "%d, rota %d a %d/6 %s, tropa %d na vaga %d" % [altura, rota, roundi(fracao * 6.0),
							pontos[rota], tropa.id, tropa.vaga]
					falhas.append_array(conferir.call(tela, tropa, contexto))
	return falhas


func _todas_paradas(tela: TelaPartida, por_rota: Array) -> bool:
	for tropas: Array[Tropa] in por_rota:
		for tropa in tropas:
			if not tela.partida.tropas.esta_no_ponto(tropa):
				return false
	return true


## Nas três alturas, na praia: 3 tropas de 10 cavalarias mandadas para o mesmo ponto (o meio e os dois
## lados da fileira da frente), em 7 pontos de cada rota, do começo à entrada da meia-lua. Nenhuma tocha
## ou tenda cobre unidade nenhuma: só conta o enfeite que fica entre a unidade e a câmera (o de trás é
## desenhado atrás). O registro do teste mostra cada caso com px de enfeite na caixa da unidade na tela
## (com ou sem a profundidade), o maior número por enfeite e rota e o do castelo sobre a rota do meio.
func test_os_enfeites_nao_cobrem_as_tropas_paradas_nas_rotas() -> void:
	var casos: Array[String] = []
	var maior := {}
	var falhas := await _tres_tropas_em_cada_ponto_das_rotas(func(tela: TelaPartida, tropa: Tropa, contexto: String) -> Array[String]:
		var achadas: Array[String] = []
		var rota := tropa.ponto_de_defesa.rota
		for enfeite in _enfeites(tela):
			var chave := "%s, tropas da rota de índice %d (%s)" % [enfeite["nome"], _rota_da_tropa(tela, tropa), contexto.get_slice(",", 0)]
			maior[chave] = maior.get(chave, [0, 0])
			var na_tela := 0
			var cobertos := 0
			for unidade in tropa.unidades:
				var conta := _sobre_a_unidade(enfeite, unidade, tela.vista.camera)
				na_tela = maxi(na_tela, conta[0])
				cobertos = maxi(cobertos, conta[1])
			maior[chave] = [maxi(maior[chave][0], na_tela), maxi(maior[chave][1], cobertos)]
			if na_tela > 0:
				casos.append("%s (ponto da rota %d): %s, %d px na tela, %d cobertos" % [contexto, rota, enfeite["nome"],
						na_tela, cobertos])
			if cobertos > 0:
				achadas.append("%s: %s cobre %d px de uma unidade" % [contexto, enfeite["nome"], cobertos])
		var do_castelo := 0
		for unidade in tropa.unidades:
			do_castelo = maxi(do_castelo, _pixels_opacos_do_castelo(tela, _caixa_da_unidade(unidade, tela.vista.camera)))
		if do_castelo > 0:
			casos.append("%s: o castelo, %d px" % [contexto, do_castelo])
		return achadas)
	var linhas: Array[String] = []
	for chave in maior:
		linhas.append("%s: no máximo %d px na tela, %d cobertos" % [chave, maior[chave][0], maior[chave][1]])
	gut.p("Enfeites sobre as tropas paradas nas rotas, o maior por enfeite:\n" + "\n".join(linhas))
	gut.p("Casos com px de enfeite ou do castelo na caixa de uma unidade:\n" + ("\n".join(casos) if not casos.is_empty() else "nenhum"))
	assert_eq(falhas, [] as Array[String])


## O índice da rota para onde a tropa foi mandada (a do ponto de defesa; no fim da rota, a ordem pode
## parar na área do castelo, e aí vale a rota mais perto do ponto de defesa).
func _rota_da_tropa(tela: TelaPartida, tropa: Tropa) -> int:
	if tropa.ponto_de_defesa.rota >= 0:
		return tropa.ponto_de_defesa.rota
	var ponto := tela.partida.mapa.ponto_de(tropa.ponto_de_defesa)
	var escolhida := 0
	var menor := INF
	for i in tela.partida.mapa.rotas.size():
		var rota: Rota = tela.partida.mapa.rotas[i]
		var distancia := ponto.distance_to(rota.ponto_em(rota.s_mais_proximo(ponto)))
		if distancia < menor:
			menor = distancia
			escolhida = i
	return escolhida


## Nas três alturas, na praia: nenhum pixel opaco de tocha ou tenda cobre um ponto do eixo de rota ou de
## travessia (o caminho inteiro, a cada 0,5 u, até o portão), um ponto de torre com a torre mais alta de
## pé nele, o portão do desenho do castelo (a porta e o arco, `portao_no_castelo` do cenário) nem a
## etiqueta `Castelo`. O registro do teste mostra os números por enfeite e altura, e também quantos px de
## cada um ficam por cima da muralha: as tochas ficam ao lado do portão, à frente da base da muralha (z
## 37,1 contra 36,75), e são desenhadas por cima dela (estão mais perto da câmera). Isso é a arte
## aprovada, e não conta como cobrir o castelo; o que não pode é cobrir o portão do desenho ou a etiqueta.
func test_os_enfeites_nao_cobrem_rota_ponto_de_torre_nem_o_portao_e_a_etiqueta_do_castelo() -> void:
	var falhas: Array[String] = []
	var linhas: Array[String] = []
	for altura in ALTURAS_DOS_ENFEITES:
		var tela := await _montar(altura, true)
		_com_a_arte_do_cenario(tela)
		var vista := tela.vista
		var camera := vista.camera
		var castelo := vista.get_node("Castelo") as Sprite3D
		var muralha := vista.area_da_muralha_na_tela()
		# A conta do retângulo dos sprites é a mesma da vista, no castelo.
		var conferida := _area_do_sprite_na_tela(castelo, camera)
		assert_almost_eq(conferida.position, muralha.position, Vector2(0.5, 0.5), "a conta do sprite em %d" % altura)
		assert_almost_eq(conferida.size, muralha.size, Vector2(0.5, 0.5), "a conta do sprite em %d" % altura)
		var alvos := _alvos_dos_enfeites(tela)
		for enfeite in _enfeites(tela):
			var contas: Array[String] = []
			var cobertos_por_alvo := _cobertos_por_alvo(enfeite, alvos)
			for alvo: String in cobertos_por_alvo:
				var cobertos: int = cobertos_por_alvo[alvo]
				contas.append("%s %d" % [alvo, cobertos])
				if cobertos > 0:
					falhas.append("%d: %s cobre %d px de %s" % [altura, enfeite["nome"], cobertos, alvo])
			var sobre_a_muralha := _sobre_a_muralha(enfeite, tela)
			if sobre_a_muralha[0] > 0 and sobre_a_muralha[1] == 0:
				falhas.append("%d: %s fica atrás da muralha (escondido por ela)" % [altura, enfeite["nome"]])
			linhas.append("%d, %s: %s; sobre a muralha %d px na tela, %d à frente dela" % [altura, enfeite["nome"],
					", ".join(contas), sobre_a_muralha[0], sobre_a_muralha[1]])
	gut.p("Enfeites, px cobertos por alvo:\n" + "\n".join(linhas))
	assert_eq(falhas, [] as Array[String])


## A conta acusa. Com enfeites de teste (as artes da tocha e da tenda, postos à mão na vista): uma tenda
## sobre o eixo da rota 0, uma tocha à frente do ponto de torre 3, uma tocha no meio do portão do
## desenho, uma tenda sobre a etiqueta, uma tenda à frente das tropas paradas no portão (cobre) e a
## mesma atrás delas (não cobre), uma tocha sobre a muralha à frente dela (cobre) e a mesma atrás dela
## (escondida pela muralha: não cobre). Sem isso, os zeros dos testes acima não provariam nada.
## Mudou em 16/12/2026, pedido do John (#277): sem o Heitor, que ocupa a vaga 0 do portão; com ele, a
## tropa de teste ia para a vaga ao lado e a tenda de trás saía da caixa dela (antes 1920 e a praia,
## depois o mesmo sem o herói).
func test_a_conta_dos_enfeites_acusa_o_enfeite_posto_em_cima_de_cada_alvo() -> void:
	var tela := await _montar(1920, true, false)
	var fase := tela.partida.fase
	var ponto_3 := fase.pontos_de_torre[3]
	var alvos := _alvos_dos_enfeites(tela)
	var tenda_na_rota := _enfeite_de_teste(tela, "tenda_b.png", 47, fase.rotas[0][3] + Vector2(0, 1.0))
	assert_gt(_cobertos_por_alvo(tenda_na_rota, alvos)["rota"], 0, "a tenda sobre a rota")
	var tocha_na_torre := _enfeite_de_teste(tela, "tocha.png", 37, ponto_3 + Vector2(0, 1.0))
	assert_gt(_cobertos_por_alvo(tocha_na_torre, alvos)["torre"], 0, "a tocha à frente do ponto de torre")
	var tocha_no_portao := _enfeite_de_teste(tela, "tocha.png", 37, Vector2(0, 37.1))
	assert_gt(_cobertos_por_alvo(tocha_no_portao, alvos)["portão do castelo"], 0, "a tocha no portão do desenho")
	var tenda_na_etiqueta := _enfeite_de_teste(tela, "tenda_b.png", 47, Vector2(0, 37.2))
	assert_gt(_cobertos_por_alvo(tenda_na_etiqueta, alvos)["etiqueta"], 0, "a tenda sobre a etiqueta")
	# As tropas paradas no portão: a tenda à frente delas cobre; atrás, na tela também, mas não cobre.
	var tropa := Fabrica.tropa_parada(tela.partida, _unidades(10, Fabrica.cavalaria()), Posicao.no_castelo(fase.portao))
	var na_frente := _enfeite_de_teste(tela, "tenda_b.png", 47, fase.portao + Vector2(0, 2.0))
	var atras := _enfeite_de_teste(tela, "tenda_b.png", 47, fase.portao + Vector2(0, -1.0))
	var contas := {"na frente": [0, 0], "atrás": [0, 0]}
	for unidade in tropa.unidades:
		for caso: String in contas:
			var conta := _sobre_a_unidade(na_frente if caso == "na frente" else atras, unidade, tela.vista.camera)
			contas[caso] = [contas[caso][0] + conta[0], contas[caso][1] + conta[1]]
	assert_gt(contas["na frente"][1], 0, "a tenda à frente das tropas as cobre")
	assert_gt(contas["atrás"][0], 0, "a tenda atrás das tropas aparece na caixa delas na tela (o teste só vale assim)")
	assert_eq(contas["atrás"][1], 0, "mas não as cobre: é desenhada atrás")
	# A muralha: a tocha à frente dela cobre; a mesma atrás dela fica escondida e não cobre.
	var base := (tela.vista.get_node("Castelo") as Sprite3D).position.z
	var tocha_na_frente := _sobre_a_muralha(_enfeite_de_teste(tela, "tocha.png", 37, Vector2(-6.0, base + 0.35)), tela)
	var tocha_atras := _sobre_a_muralha(_enfeite_de_teste(tela, "tocha.png", 37, Vector2(-6.0, base - 0.75)), tela)
	assert_gt(tocha_na_frente[1], 0, "a tocha à frente da muralha a cobre")
	assert_gt(tocha_atras[0], 0, "a tocha atrás da muralha cai sobre ela na tela (o teste só vale assim)")
	assert_eq(tocha_atras[1], 0, "mas não a cobre: a muralha a esconde")
	gut.p("A conta acusa: tropas %s; muralha: à frente %s, atrás %s" % [contas, tocha_na_frente, tocha_atras])


## Um enfeite de teste com uma arte do cenário da praia, posto na vista (como a vista põe os do cenário).
func _enfeite_de_teste(tela: TelaPartida, arte: String, linha_da_base: int, posicao: Vector2) -> Dictionary:
	var enfeite := EnfeiteDoCenario.new()
	enfeite.nome = &"EnfeiteDeTeste"
	enfeite.textura = load("res://arte/cenarios/praia_de_troia/" + arte)
	enfeite.posicao = posicao
	enfeite.linha_da_base = linha_da_base
	enfeite.tamanho_do_pixel = 4.39 / 40.0
	var sprite := VistaDoMapa.sprite_do_enfeite(enfeite)
	tela.vista.add_child(sprite)
	return _enfeite_na_conta(sprite, linha_da_base, tela.vista.camera)


## Os alvos que os enfeites não podem cobrir, como retângulos da tela, por nome: os pontos do eixo das
## rotas e das travessias, os pontos de torre (com a torre mais alta), o portão do desenho do castelo (o
## `portao_no_castelo` do cenário) e a etiqueta `Castelo`.
func _alvos_dos_enfeites(tela: TelaPartida) -> Dictionary:
	var vista := tela.vista
	var fase := tela.partida.fase
	var alvos := {"rota": [], "torre": [], "portão do castelo": [], "etiqueta": []}
	for rota in fase.rotas.size():
		var pontos := fase.rotas[rota].duplicate()
		pontos.append(fase.portao)
		for k in range(pontos.size() - 1):
			var passos := ceili(pontos[k].distance_to(pontos[k + 1]) / PASSO_NO_EIXO)
			for passo in passos + 1:
				var ponto := vista.na_tela(pontos[k].lerp(pontos[k + 1], float(passo) / passos))
				alvos["rota"].append(Rect2(ponto - Vector2.ONE * MEIO_ALVO_DO_EIXO, Vector2.ONE * 2.0 * MEIO_ALVO_DO_EIXO))
	for i in fase.pontos_de_torre.size():
		alvos["torre"].append(vista.area_do_ponto_de_torre_na_tela(i).merge(
				_caixa_da_torre_mais_alta(fase.pontos_de_torre[i], vista.camera)))
	var muralha := vista.area_da_muralha_na_tela()
	var escala := muralha.size / Vector2((vista.get_node("Castelo") as Sprite3D).texture.get_size())
	var portao := vista.cenario.portao_no_castelo
	alvos["portão do castelo"].append(Rect2(muralha.position + Vector2(portao.position) * escala,
			Vector2(portao.size) * escala))
	alvos["etiqueta"].append(vista.area_da_etiqueta_do_castelo_na_tela())
	return alvos


## Os px opacos do enfeite sobre cada alvo (somados nos retângulos dele).
func _cobertos_por_alvo(enfeite: Dictionary, alvos: Dictionary) -> Dictionary:
	var contas := {}
	for alvo: String in alvos:
		var cobertos := 0
		for area: Rect2 in alvos[alvo]:
			cobertos += _pixels_opacos_do_enfeite(enfeite, area)
		contas[alvo] = cobertos
	return contas


## O retângulo, na tela, do corpo da torre mais alta (a do último nível) de pé no ponto de torre.
func _caixa_da_torre_mais_alta(ponto: Vector2, camera: Camera3D) -> Rect2:
	var area := Rect2()
	var primeiro := true
	for altura in [0.0, DesenhoDeTorres.ALTURAS.max()]:
		for lado in [-1.0, 1.0]:
			for fundo in [-1.0, 1.0]:
				var canto := camera.unproject_position(Vector3(ponto.x + lado * DesenhoDeTorres.RAIO_DA_TORRE, altura,
						ponto.y + fundo * DesenhoDeTorres.RAIO_DA_TORRE))
				area = Rect2(canto, Vector2.ZERO) if primeiro else area.expand(canto)
				primeiro = false
	return area


func _cruza(poligono: PackedVector2Array, rect: Rect2) -> bool:
	var retangulo := PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y), rect.end,
			Vector2(rect.position.x, rect.end.y)])
	return not Geometry2D.intersect_polygons(poligono, retangulo).is_empty()


## O castelo da praia é a arte de dentro da cidade, com escadas e torres (#264, pedido do John): o portão
## fica fechado com a tropa esperando nele, abre quando ela sai em marcha e fecha quando ela se afasta.
func test_o_portao_do_castelo_abre_quando_a_tropa_sai_e_fecha_quando_ela_se_afasta() -> void:
	var tela := await _montar(1920, true)
	var vista := tela.vista
	var castelo := vista.get_node("Castelo") as Sprite3D
	assert_eq(vista.cenario.arte_do_castelo.resource_path, "res://arte/castelo/troia_castelo.png")
	assert_not_null(vista.cenario.arte_do_castelo_aberto, "a praia tem a arte do portão aberto")
	assert_eq(vista.cenario.arte_do_castelo_aberto.get_size(), vista.cenario.arte_do_castelo.get_size(),
			"as duas artes têm o mesmo tamanho")
	var tropa := _comprar_pela_tela(tela)
	for _passo in 20:
		tela.partida.avancar_passo()
	tela._process(0.0)
	assert_false(vista.portao_aberto, "com a tropa esperando no portão, ele fica fechado")
	assert_eq(castelo.texture, vista.cenario.arte_do_castelo)
	assert_eq(tela.partida.mover_tropa(tropa.id, Vector2(0, 0)), Recusa.NENHUMA, "a ordem a manda para a rota do meio")
	var abriu := false
	for _passo in 10:
		tela.partida.avancar_passo()
		tela._process(0.0)
		abriu = abriu or vista.portao_aberto
	assert_true(abriu, "a tropa saindo abre o portão")
	assert_eq(castelo.texture, vista.cenario.arte_do_castelo_aberto, "aberto, a arte é a do portão aberto")
	var mapa := tela.partida.mapa
	for _passo in 400:
		if mapa.ponto_de(tropa.posicao).distance_to(mapa.portao) > VistaDoMapa.DISTANCIA_DO_PORTAO_ABERTO + 1.0:
			break
		tela.partida.avancar_passo()
	tela._process(0.0)
	assert_false(vista.portao_aberto, "longe do portão, ele fecha")
	assert_eq(castelo.texture, vista.cenario.arte_do_castelo)


## Pedido do John em 26/12/2026: nenhuma faixa de chão embaixo do castelo, em nenhuma tela.
## Mudou em 26/12/2026, pedido do John (#301, o castelo de ponta a ponta): o desenho que encosta na borda é
## o do castelo inteiro, o corpo ou os arredores dele; antes, só o corpo (a muralha), que agora fica em cima
## da faixa de baixo dos arredores.
func test_a_base_do_castelo_encosta_na_borda_de_baixo_da_tela() -> void:
	for altura in [1440, 1920, 2160, 2340, 2520, 3000]:
		var tela := await _montar(altura, true)
		var base_do_desenho := maxf(tela.vista.area_da_muralha_na_tela().end.y, tela.vista.area_dos_arredores_na_tela().end.y)
		assert_gte(base_do_desenho, altura - 1.0, "o desenho em %d" % altura)
		assert_gte(tela.vista.area_do_castelo_na_tela().end.y, altura - 1.0, "o toque em %d" % altura)


## O inimigo some na porta (e tira a vida) já atrás das ameias desenhadas, não no chão antes delas: os pés dele na
## porta ficam na linha das ameias do meio do arco (a 20 de 88 da arte da era 1) ou abaixo.
func test_a_porta_do_castelo_fica_atras_das_ameias_do_desenho() -> void:
	for altura in [1440, 1920, 2340, 3000]:
		var tela := await _montar(altura, true)
		_com_a_arte_do_cenario(tela)
		var muralha := tela.vista.area_da_muralha_na_tela()
		assert_gte(tela.vista.na_tela(tela.partida.mapa.porta).y, muralha.position.y + muralha.size.y * 20.0 / 88.0 - 1.0,
				"em %d" % altura)


## Pedido do John em 27/12/2026: em toda era, o telhado das torres dos lados é castelo (a ordem vai ao portão) e a tropa
## mandada para junto da muralha não cobre o toque do meio dela.
func test_a_tropa_mandada_para_junto_da_muralha_nao_cobre_o_castelo() -> void:
	var tela := await _montar(1920, true)
	var portao := tela.partida.mapa.portao
	var tropa := Fabrica.tropa_parada(tela.partida, _unidades(30, Fabrica.infantaria()), Posicao.no_castelo(portao))
	var meio := tela.vista.centro_do_castelo_na_tela()
	tela._selecao.selecionar(tropa.id)
	tela.tocar_no_mapa(Vector2(meio.get_center().x, meio.position.y - 4.0))
	assert_eq(_comandos(tela, &"mover_tropa"), 1, "o gramado manda a tropa")
	for _i in 200:
		tela.partida.avancar_passo()
	tela._process(0.0)
	for selecionada in [0, tropa.id]:
		tela._selecao.tropa = selecionada
		tela.tocar_no_mapa(tela.vista.area_da_etiqueta_do_castelo_na_tela().get_center())
		assert_true(tela.get_node("%PainelDoCastelo").visible, "a etiqueta abre o castelo")
		tela._paineis.fechar()
	for era in [2, 3]:
		tela.vista.atualizar_era(era)
		var corpo := tela.vista.area_do_castelo_na_tela()
		assert_true(tela.vista.castelo_na_tela(corpo.position + Vector2(40, -60)), "o telhado na era %d" % era)
		assert_false(tela.vista.castelo_na_tela(Vector2(meio.get_center().x, meio.position.y - 60)), "o gramado na era %d" % era)
