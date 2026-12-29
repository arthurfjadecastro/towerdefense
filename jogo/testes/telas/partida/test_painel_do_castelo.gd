extends "res://testes/apoio/base_de_tela.gd"

const Fabrica := preload("res://testes/apoio/fabrica.gd")
const MontagemPelaTela := preload("res://testes/apoio/montagem_pela_tela.gd")

## Mudou em 19/12/2026, pedido do John (arrumação do painel, #284): o botão de compra se chama "Confirmar
## Tropa" (antes "Treinar tropa"); os textos esperados neste arquivo trocaram só esse nome.
## A segunda linha do Treinar tropa quando dá para comprar: fixa desde o #233 (a tropa comprada espera no portão).
const NO_PORTAO := "A tropa espera no portão"

var _painel: PainelDoCastelo
var _vp: SubViewport
var _fichas: Array[FichaUnidade]
## Cada compra pedida pelo painel: [unidades, origem].
var _compras: Array = []
var _repeticoes := 0
var _fechamentos := 0


## Fichas com nome e números redondos, para os textos das cartas.
func _ficha(base: FichaUnidade, nome: String) -> FichaUnidade:
	base.nome = nome
	base.vida = 200.0
	base.ataque = 20.0
	base.defesa = 20.0
	return base


## `uma_por_toque`: o multiplicador das cartas em 1 (ele começa em 5).
func _montar(largura := 1080, uma_por_toque := true) -> void:
	_compras = []
	_repeticoes = 0
	_fechamentos = 0
	var vp := SubViewport.new()
	vp.size = Vector2i(largura, 1920)
	add_child_autofree(vp)
	_vp = vp
	_fichas = Fabrica.lista([_ficha(Fabrica.infantaria(), "Infantaria"),
			_ficha(Fabrica.arqueiro(), "Arqueiro"), _ficha(Fabrica.cavalaria(), "Cavalaria")])
	_painel = PainelDoCastelo.new()
	_painel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_painel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	vp.add_child(_painel)
	_painel.montar(_fichas)
	_painel.visible = true
	_painel.comprar.connect(func(unidades: Array[FichaUnidade], origem: PainelDoCastelo.Origem) -> void: _compras.append([unidades, origem]))
	_painel.repetir.connect(func() -> void: _repeticoes += 1)
	_painel.fechar.connect(func() -> void: _fechamentos += 1)
	_painel.atualizar(1000, false, 0)
	if uma_por_toque:
		MontagemPelaTela.uma_por_toque(_painel)


func _no(nome: String) -> Control:
	return _painel.get_node("%" + nome)


## Toca `vezes` na carta `indice` e dá o saldo ao painel, como a tela faz a cada quadro.
func _tocar_carta(indice: int, vezes := 1, saldo := 1000) -> void:
	for _i in vezes:
		MontagemPelaTela.montar(_painel, [indice])
	_painel.atualizar(saldo, false, 0)


func _comprar() -> void:
	MontagemPelaTela.comprar(_painel)


func _tirar(indice: int) -> void:
	MontagemPelaTela.tirar(_painel, indice)


func _linha(nome: String) -> Label:
	return MontagemPelaTela.botao_de_comprar(_painel).find_child(nome, true, false)


func _altura_do_painel() -> float:
	await wait_process_frames(2)
	return _painel.size.y


# --- Cartas e montagem ---

func test_ao_montar_tem_tres_cartas_com_o_texto_certo_e_a_montagem_vazia() -> void:
	# Mudou em 16/12/2026, pedido do John (#276): a carta não mostra mais a função ("Linha de frente",
	# "Dano à distância", "Reação rápida"); antes "Infantaria\nLinha de frente\n70 de Comida\n...",
	# depois "Infantaria\n70 de Comida\n...".
	_montar()
	# Mudou em 19/12/2026, pedido do John (arrumação do painel no estilo da referência, #284): a carta mostra também a velocidade
	# (" · Vel 1,0" no fim) e o botão se chama "Confirmar Tropa" (antes "Treinar tropa").
	assert_eq(_no("Carta0").text, "Infantaria\n70 de Comida\nVida 200 · Atq 20 · Def 20 · Vel 1,0")
	assert_eq(_no("Carta1").text, "Arqueiro\n50 de Comida\nVida 200 · Atq 20 · Def 20 · Vel 1,0")
	assert_eq(_no("Carta2").text, "Cavalaria\n110 de Comida\nVida 200 · Atq 20 · Def 20 · Vel 1,0")
	for i in Composicao.MAXIMO_DE_UNIDADES:
		assert_true(_lugar_vazio(i), "lugar %d vazio" % i)
	assert_true(_no("BotaoComprarTropa").disabled)
	assert_eq(_no("BotaoComprarTropa").text, "Confirmar Tropa\nEscolha 2 unidades")
	assert_true(_no("BotaoRepetir").disabled)
	assert_eq(_no("BotaoRepetir").text, "Repetir")


## Com as fichas reais (#209), a carta mostra vida e ataque arredondados: o ataque 12,6 do arqueiro
## aparece como 13 e o 20,8 da cavalaria como 21, sem casa decimal.
## Mudou em 12/12/2026, pedido do John (#264): ataque do arqueiro 8,8 (antes 12,6), aparece como 9
## (antes 13).
func test_com_as_fichas_reais_as_cartas_mostram_os_numeros_arredondados() -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(1080, 1920)
	add_child_autofree(vp)
	var fichas: Array[FichaUnidade] = []
	for id in Catalogo.TROPAS:
		fichas.append(Catalogo.unidade(id))
	_painel = PainelDoCastelo.new()
	vp.add_child(_painel)
	_painel.montar(fichas)
	# Mudou em 16/12/2026, pedido do John (#276): a carta não mostra mais a função ("Linha de frente",
	# "Dano à distância", "Reação rápida"); antes "Infantaria\nLinha de frente\n70 de Comida\n...",
	# depois "Infantaria\n70 de Comida\n...".
	# Mudou em 17/12/2026, pedido de John (ataque das tropas −20%): antes Atq 18, 9 e 21, depois 15, 8 e 17
	# (15,0, 7,9 e 16,6 arredondados; infantaria com −17% e arqueiro com −10%, decisões do John).
	# Mudou em 18/12/2026, pedido de John (defesa das tropas +20%, 2000 de Ouro no começo, dano das torres +20%): Def antes 20, 0 e 25,
	# depois 24, 0 e 30.
	# Mudou em 19/12/2026, pedido do John (arrumação do painel no estilo da referência, #284): mais a velocidade, com uma casa
	# (1,69, 1,69 e 2,73 aparecem como 1,7, 1,7 e 2,7).
	# Mudou em 20/12/2026, pedido do John: o arqueiro ganha defesa; Def antes 0, depois 15.
	# Mudou em 23/12/2026, pedido do John (cada tropa com 20% a mais que o inimigo do mesmo nível em vida, ataque e defesa): antes 180, 15 e 24; 81, 8 e 15; 256, 17 e 30.
	# Mudou em 25/12/2026, pedido do John (ataque do arqueiro -20%: só arqueiros vencia com 20 vidas): Atq antes 13, depois 10.
	# Mudou em 29/12/2026, pedido do John (lutas longas, opção B: vida dos dois lados e ataque das torres x 4, metade dos inimigos): antes Vida 150, 105 e 180.
	# Mudou de novo em 29/12/2026, pedido do John ("a luta em si está demorada"): de 4 para 2 vezes; antes Vida 600, 420 e 720.
	assert_eq(_no("Carta0").text, "Infantaria\n70 de Comida\nVida 300 · Atq 18 · Def 12 · Vel 1,7")
	assert_eq(_no("Carta1").text, "Arqueiro\n50 de Comida\nVida 210 · Atq 10 · Def 0 · Vel 1,7")
	assert_eq(_no("Carta2").text, "Cavalaria\n110 de Comida\nVida 360 · Atq 21 · Def 18 · Vel 2,7")
	for i in 3:
		var numeros := [[300, 18, 12], [210, 10, 0], [360, 21, 18]][i] as Array
		assert_eq(_status(i), PackedStringArray([str(numeros[0]), str(numeros[1]), str(numeros[2])]), "carta %d" % i)


func test_comprar_tropa_mostra_o_custo_da_montagem_e_o_destino() -> void:
	_montar()
	_tocar_carta(0, 2)
	_tocar_carta(1)
	assert_false(_no("BotaoComprarTropa").disabled)
	assert_eq(_no("BotaoComprarTropa").text, "Confirmar Tropa · 190 de Comida\nA tropa espera no portão")


func test_com_uma_unidade_so_comprar_fica_desligado() -> void:
	_montar()
	_tocar_carta(0)
	assert_true(_no("BotaoComprarTropa").disabled)
	_comprar()
	assert_eq(_compras.size(), 0)


func test_carta_sem_saldo_fica_desligada_e_avermelhada_e_nao_acrescenta() -> void:
	_montar()
	_tocar_carta(0)
	_painel.atualizar(139, false, 0)
	assert_true(_no("Carta0").disabled)
	assert_true(_no("Carta2").disabled)
	for i in [0, 2]:
		var fundo := _no("Carta%d" % i).get_theme_stylebox("disabled") as StyleBoxFlat
		assert_not_null(fundo)
		assert_eq(fundo.bg_color, Color(0.42, 0.12, 0.1), "fundo vermelho escuro da carta %d" % i)
		assert_gte(_no("Carta%d" % i).find_child("Detalhe", true, false).get_theme_color("font_color").get_luminance(), 0.7, "texto claro")
	assert_false(_no("Carta1").disabled)
	assert_ne((_no("Carta1").get_theme_stylebox("normal") as StyleBoxFlat).bg_color, Color(0.42, 0.12, 0.1))
	MontagemPelaTela.montar(_painel, [2])
	assert_eq(_painel.composicao().quantidade(), 1)


func test_com_dez_unidades_todas_as_cartas_ficam_desligadas() -> void:
	_montar()
	_tocar_carta(1, 10, 100000)
	assert_eq(_painel.composicao().quantidade(), 10)
	for i in 3:
		assert_true(_no("Carta%d" % i).disabled, "carta %d" % i)
	MontagemPelaTela.montar(_painel, [0])
	assert_eq(_painel.composicao().quantidade(), 10)


func test_montagem_acima_do_saldo_nao_compra() -> void:
	_montar()
	_tocar_carta(0, 2)
	_tocar_carta(1)
	_painel.atualizar(189, false, 0)
	assert_true(_no("BotaoComprarTropa").disabled)
	_comprar()
	assert_eq(_compras.size(), 0)


func test_comprar_avisa_com_as_fichas_na_ordem_e_nao_limpa() -> void:
	_montar()
	_tocar_carta(0, 2)
	_tocar_carta(1)
	_comprar()
	assert_eq(_compras.size(), 1)
	assert_eq(_compras[0][0], [_fichas[0], _fichas[0], _fichas[1]] as Array[FichaUnidade])
	assert_eq(_compras[0][1], PainelDoCastelo.Origem.MONTAGEM)
	assert_eq(_painel.composicao().quantidade(), 3)


func test_limpar_e_limpar_montagem_zeram() -> void:
	_montar()
	_tocar_carta(0, 3)
	_no("BotaoLimpar").pressed.emit()
	assert_eq(_painel.composicao().quantidade(), 0)
	_tocar_carta(0, 3)
	_painel.limpar_montagem()
	assert_eq(_painel.composicao().quantidade(), 0)
	for i in Composicao.MAXIMO_DE_UNIDADES:
		assert_true(_lugar_vazio(i), "lugar %d" % i)


func test_limpar_esvazia_os_dez_lugares() -> void:
	_montar()
	_tocar_carta(1, 10)
	for i in Composicao.MAXIMO_DE_UNIDADES:
		assert_false(_lugar_vazio(i), "cheio: lugar %d" % i)
	_no("BotaoLimpar").pressed.emit()
	for i in Composicao.MAXIMO_DE_UNIDADES:
		assert_true(_lugar_vazio(i), "lugar %d" % i)
		assert_eq(_no("Lugar%d" % i).text, str(i + 1))


# --- Repetir: carrega, não compra (#203) ---

func _ultima() -> Array[FichaUnidade]:
	return Fabrica.lista([_fichas[0], _fichas[1], _fichas[1]])


# Mudou em 16/12/2026, decisão do John (#280; GDD v0.11, §7.2): o Repetir carrega sempre.
# Antes: com o saldo em 189 (a última custa 190) o Repetir desligava e o toque não pedia nada; agora fica
# ligado e o toque pede.
func test_repetir_mostra_o_custo_e_avisa() -> void:
	_montar()
	_painel.atualizar(1000, true, 190)
	assert_eq(_no("BotaoRepetir").text, "Repetir (190)")
	assert_false(_no("BotaoRepetir").disabled)
	_no("BotaoRepetir").pressed.emit()
	assert_eq(_repeticoes, 1)
	_painel.atualizar(189, true, 190)
	assert_false(_no("BotaoRepetir").disabled, "sem recurso, o Repetir continua ligado")
	_no("BotaoRepetir").pressed.emit()
	assert_eq(_repeticoes, 2)


# Mudou em 16/12/2026, decisão do John (#280; GDD v0.11, §7.2): o Repetir carrega sempre.
# Antes: o Repetir só ligava quando quem conhece a lista dizia que cabia no saldo (um booleano); agora liga
# sempre que existe última tropa.
func test_repetir_liga_sempre_que_existe_ultima_tropa() -> void:
	_montar()
	_painel.atualizar(10000, false, 0)
	assert_true(_no("BotaoRepetir").disabled, "sem última tropa")
	_painel.atualizar(0, true, 190)
	assert_false(_no("BotaoRepetir").disabled, "com última tropa e sem saldo")
	_painel.atualizar(10000, true, 190)
	assert_false(_no("BotaoRepetir").disabled)


func test_carregar_a_ultima_poe_a_tropa_na_montagem_sem_comprar() -> void:
	_montar()
	_painel.carregar_a_ultima(_ultima())
	assert_eq(_painel.composicao().unidades, _ultima())
	assert_eq(_compras.size(), 0, "carregar não compra")
	assert_false(_no("BotaoComprarTropa").disabled)
	assert_eq(_linha("Acao").text, "Confirmar Tropa · 170 de Comida")


func test_a_ultima_comprada_sem_mudanca_vai_como_ultima_tropa() -> void:
	_montar()
	_painel.carregar_a_ultima(_ultima())
	_comprar()
	assert_eq(_compras[0], [_ultima(), PainelDoCastelo.Origem.ULTIMA_TROPA])


func test_mexer_na_montagem_depois_de_carregar_a_ultima_conta_como_montagem() -> void:
	_montar()
	for acao in ["carta", "lugar", "Limpar e remontar igual"]:
		_compras.clear()
		_painel.carregar_a_ultima(_ultima())
		match acao:
			"carta":
				_tocar_carta(2)
			"lugar":
				_tirar(0)
			"Limpar e remontar igual":
				_no("BotaoLimpar").pressed.emit()
				_tocar_carta(0)
				_tocar_carta(1, 2)
		_comprar()
		assert_eq(_compras[0][1], PainelDoCastelo.Origem.MONTAGEM, acao)
		_painel.limpar_montagem()


# Mudou em 16/12/2026, decisão do John (#280; GDD v0.11, §7.2): o Repetir carrega sempre.
# Antes: com o saldo em 169 (a última custa 170) a montagem não mudava; agora a última entra inteira.
func test_a_ultima_acima_do_saldo_entra_inteira_na_montagem() -> void:
	_montar()
	_tocar_carta(2)
	_painel.atualizar(169, false, 0)
	_painel.carregar_a_ultima(_ultima())
	assert_eq(_painel.composicao().unidades, _ultima(), "a última, inteira, no lugar da montagem")


## Sem recurso para a última tropa: ela carrega, o Treinar tropa fica desligado, vermelho e com o motivo, e
## nada é cobrado (GDD v0.11, §7.2: "O botão carrega sempre, mesmo sem recurso suficiente").
func test_repetir_sem_recurso_carrega_e_o_treinar_fica_vermelho_com_falta_comida() -> void:
	_montar()
	_painel.atualizar(100, true, 170)
	_no("BotaoRepetir").pressed.emit()
	_painel.carregar_a_ultima(_ultima())
	assert_eq(_painel.composicao().unidades, _ultima())
	var treinar := _no("BotaoComprarTropa") as Button
	assert_true(treinar.disabled)
	assert_eq(_linha("Detalhe").text, "Falta Comida")
	assert_eq((treinar.get_theme_stylebox("disabled") as StyleBoxFlat).bg_color, PainelDoCastelo.COR_DA_CARTA_SEM_SALDO)
	_comprar()
	assert_eq(_compras.size(), 0, "nada é pedido nem cobrado")


func test_o_treinar_so_fica_vermelho_quando_falta_recurso() -> void:
	_montar()
	var treinar := _no("BotaoComprarTropa") as Button
	# Desligado por falta de unidades, com saldo: sem vermelho.
	assert_true(treinar.disabled)
	assert_true(treinar.get_theme_stylebox("disabled") != null)
	assert_ne((treinar.get_theme_stylebox("disabled") as StyleBoxFlat).bg_color, PainelDoCastelo.COR_DA_CARTA_SEM_SALDO)
	# Com saldo para a última: ligado, sem vermelho.
	_painel.carregar_a_ultima(_ultima())
	assert_false(treinar.disabled)
	assert_ne((treinar.get_theme_stylebox("disabled") as StyleBoxFlat).bg_color, PainelDoCastelo.COR_DA_CARTA_SEM_SALDO)
	# O saldo cai abaixo do custo: vermelho; volta: some.
	_painel.atualizar(100, false, 0)
	assert_eq((treinar.get_theme_stylebox("disabled") as StyleBoxFlat).bg_color, PainelDoCastelo.COR_DA_CARTA_SEM_SALDO)
	_painel.atualizar(1000, false, 0)
	assert_ne((treinar.get_theme_stylebox("disabled") as StyleBoxFlat).bg_color, PainelDoCastelo.COR_DA_CARTA_SEM_SALDO)


func test_carregar_a_ultima_tira_o_aviso() -> void:
	_montar()
	_painel.mostrar_aviso("aviso")
	_painel.carregar_a_ultima(_ultima())
	assert_ne(_aviso_a_vista(), "aviso")


# --- Medidas ---

func test_fechar_avisa() -> void:
	_montar()
	_no("BotaoFecharCastelo").pressed.emit()
	assert_eq(_fechamentos, 1)


## O topo fica [Tropas] [Evoluções], nessa ordem, e as duas abas ocupam a largura do painel.
## Mudou no #252: o botão que saiu no #225 deixou de ser conferido aqui; a guarda da tela
## (`test_castelo_no_mapa.gd`) confere os nós e os textos do painel.
## Mudou em 19/12/2026, pedido do John (arrumação, #284): o Fechar virou o X do cabeçalho
## (`test_painel_do_castelo_arrumacao.gd`) e as abas têm 80 de altura; antes [Tropas] [Evoluções] [Fechar],
## com 120.
func test_o_topo_tem_tropas_evolucoes_e_fechar() -> void:
	_montar()
	await wait_process_frames(2)
	var topo := _no("AbaTropas").get_parent() as Control
	var nomes: Array[String] = []
	for filho in topo.get_children():
		nomes.append(str(filho.name))
	assert_eq(nomes, ["AbaTropas", "AbaEvolucoes"] as Array[String])
	var faixa := topo.get_global_rect()
	assert_almost_eq(_no("AbaTropas").get_global_rect().position.x, faixa.position.x, 1.0, "a primeira encosta à esquerda")
	assert_almost_eq(_no("AbaEvolucoes").get_global_rect().end.x, faixa.end.x, 1.0, "a segunda encosta à direita")
	var coluna := topo.get_parent() as Control
	assert_almost_eq(faixa.size.x, coluna.get_global_rect().size.x, 1.0, "a faixa ocupa a largura do painel")
	for nome in ["AbaTropas", "AbaEvolucoes"]:
		assert_gte(_no(nome).get_global_rect().size.y, float(PainelDoCastelo.ALTURA_DA_ABA), nome)


func test_cabe_na_largura_e_os_botoes_tem_120_de_altura() -> void:
	_montar(1080)
	await wait_process_frames(2)
	var rect := _painel.get_global_rect()
	assert_gte(rect.position.x, 0.0)
	assert_lte(rect.end.x, 1080.0)
	# Mudou em 19/12/2026, pedido do John (arrumação do painel no estilo da referência, #284): as abas com 80 e o X com 88 de
	# lado (antes abas e Fechar com 120); os botões de baixo continuam com 120.
	for nome in ["BotaoLimpar", "BotaoRepetir", "BotaoComprarTropa"]:
		assert_gte(_no(nome).get_global_rect().size.y, 120.0, nome)
	for nome in ["AbaTropas", "AbaEvolucoes"]:
		assert_gte(_no(nome).get_global_rect().size.y, 80.0, nome)
	assert_gte(_no("BotaoFecharCastelo").get_global_rect().size.y, 88.0, "o X")
	for i in 3:
		assert_gte(_no("Carta%d" % i).get_global_rect().size.y, 120.0, "carta %d" % i)


func test_cartas_tem_texto_confortavel() -> void:
	_montar()
	# Desde 21/12/2026 a letra do nome se ajusta à largura da faixa (nomes das evoluções): mede depois do layout.
	await wait_process_frames(2)
	for i in 3:
		assert_gte(_no("Carta%d" % i).find_child("Detalhe", true, false).get_theme_font_size("font_size"), 28)
		assert_gte(_no("Carta%d" % i).find_child("Nome", true, false).get_theme_font_size("font_size"), 32)
		assert_gte(_no("Carta%d" % i).custom_minimum_size.y, 120.0)


func test_a_altura_do_painel_nao_muda_com_saldo_ultima_tropa_ou_montagem() -> void:
	_montar()
	var normal := await _altura_do_painel()
	_painel.atualizar(0, false, 0)
	assert_eq(await _altura_do_painel(), normal, "saldo 0")
	_painel.atualizar(1000, true, 190)
	assert_eq(await _altura_do_painel(), normal, "com a última tropa")
	_tocar_carta(0, 3)
	assert_eq(await _altura_do_painel(), normal, "com montagem")


func test_saldo_que_cai_abaixo_da_montagem_desliga_comprar_e_marca_as_cartas() -> void:
	_montar()
	_tocar_carta(0, 3)
	_painel.atualizar(100, false, 0)
	assert_true(_no("BotaoComprarTropa").disabled)
	for i in 3:
		assert_true(_no("Carta%d" % i).disabled, "carta %d" % i)


# --- Cartas cheias e sem saldo (GDD §5.1) ---

func _tropa_cheia() -> void:
	_painel.atualizar(100000, false, 0)
	_tocar_carta(0, Composicao.MAXIMO_DE_UNIDADES, 100000)


## Mais vermelho que verde e azul: o que o olho lê como "sem saldo".
func _e_vermelho(cor: Color) -> bool:
	return cor.r > cor.g + 0.15 and cor.r > cor.b + 0.15


func test_carta_de_tropa_cheia_com_saldo_sobrando_fica_desligada_e_sem_vermelho() -> void:
	_montar()
	_tropa_cheia()
	for i in 3:
		assert_true(_no("Carta%d" % i).disabled, "carta %d desligada" % i)
		assert_eq(_painel.motivo_da_carta(i), Composicao.CHEIA)
		assert_ne(_painel.cor_de_fundo_da_carta(i), PainelDoCastelo.COR_DA_CARTA_SEM_SALDO)
		assert_false(_e_vermelho(_painel.cor_de_fundo_da_carta(i)), "carta %d sem vermelho" % i)
		assert_lt(_no("Carta%d" % i).modulate.a, 1.0, "apagada")


func test_carta_sem_saldo_fica_desligada_e_vermelha() -> void:
	_montar()
	_painel.atualizar(100, false, 0)
	_tocar_carta(1, 1, 100)
	# Saldo 100 e uma Arqueiro (50) montada: sobram 50, e a Infantaria (70) e a Cavalaria (110) não cabem.
	assert_eq(_painel.motivo_da_carta(0), Composicao.SEM_SALDO)
	assert_true(_no("Carta0").disabled)
	assert_eq(_painel.cor_de_fundo_da_carta(0), PainelDoCastelo.COR_DA_CARTA_SEM_SALDO)
	assert_eq(_no("Carta0").modulate, Color.WHITE)
	assert_eq(_painel.motivo_da_carta(1), &"", "mais uma Arqueiro cabe: 50 + 50 = 100")
	assert_false(_no("Carta1").disabled)
	assert_eq(_painel.cor_de_fundo_da_carta(2), PainelDoCastelo.COR_DA_CARTA_SEM_SALDO)


func test_a_carta_volta_ao_normal_quando_a_tropa_deixa_de_estar_cheia() -> void:
	_montar()
	_tropa_cheia()
	_no("BotaoLimpar").pressed.emit()
	for i in 3:
		assert_false(_no("Carta%d" % i).disabled)
		assert_eq(_painel.motivo_da_carta(i), &"")
		assert_eq(_no("Carta%d" % i).modulate, Color.WHITE)


func test_a_carta_mostra_o_custo_e_nao_a_funcao() -> void:
	# Mudou em 16/12/2026, pedido do John (#276): antes a carta mostrava a função da unidade ("Linha de
	# frente" etc.) acima do custo; depois, só o custo.
	_montar()
	var custos := ["70 de Comida", "50 de Comida", "110 de Comida"]
	for i in 3:
		var detalhe: Label = _no("Carta%d" % i).find_child("Detalhe", true, false)
		assert_eq(detalhe.text, custos[i], "carta %d" % i)


## A carta e o painel têm a mesma altura em todo estado, e os atributos cabem numa linha só.
func test_a_funcao_nao_faz_a_carta_nem_o_painel_crescer() -> void:
	_montar()
	await wait_process_frames(2)
	var painel_vazio := _painel.get_global_rect().size.y
	for estado in ["vazio", "cheia", "sem_saldo"]:
		match estado:
			"cheia":
				_tropa_cheia()
			"sem_saldo":
				_no("BotaoLimpar").pressed.emit()
				_painel.atualizar(100, false, 0)
				_tocar_carta(1, 1, 100)
		await wait_process_frames(2)
		assert_eq(_painel.get_global_rect().size.y, painel_vazio, "painel: " + estado)
		for i in 3:
			var carta: Control = _no("Carta%d" % i)
			assert_eq(carta.get_global_rect().size.y, float(PainelDoCastelo.ALTURA_DA_CARTA), "carta %d: %s" % [i, estado])
			# Mudou em 16/12/2026, pedido do John (#276): a carta nova tem a faixa (nome), o meio (imagem e
			# custo) e os três status; antes três rótulos de texto (nome, função e custo, atributos). Cada
			# parte tem de caber dentro da carta, e o custo numa linha só (antes duas, com a função).
			var caixa := carta.get_global_rect()
			for nome in ["Nome", "Detalhe", "Vida", "Ataque", "Defesa", "ImagemDaCarta", "EmblemaDaCarta"]:
				var parte := carta.find_child(nome, true, false) as Control
				assert_true(caixa.encloses(parte.get_global_rect()), "%s dentro da carta %d: %s" % [nome, i, estado])
			assert_eq((carta.find_child("Detalhe", true, false) as Label).get_line_count(), 1, "o custo")


# --- O botão Treinar tropa (T13, #166, #203) ---

func test_comprar_sem_montagem_pede_duas_unidades_e_fica_desligado() -> void:
	_montar()
	assert_eq(_no("BotaoComprarTropa").text, "Confirmar Tropa\nEscolha 2 unidades")
	assert_true(_no("BotaoComprarTropa").disabled)
	assert_eq(_linha("Acao").text, "Confirmar Tropa")
	assert_eq(_linha("Detalhe").text, "Escolha 2 unidades")


func test_comprar_com_uma_unidade_mostra_o_preco_e_pede_mais_uma() -> void:
	_montar()
	_tocar_carta(0)
	assert_true(_no("BotaoComprarTropa").disabled)
	assert_eq(_linha("Acao").text, "Confirmar Tropa · 70 de Comida")
	assert_eq(_linha("Detalhe").text, "Escolha mais 1 unidade")
	assert_eq(_no("BotaoComprarTropa").text, "Confirmar Tropa · 70 de Comida\nEscolha mais 1 unidade")


func test_comprar_com_duas_unidades_e_saldo_liga_e_mostra_preco_e_destino() -> void:
	_montar()
	_tocar_carta(0, 2)
	assert_false(_no("BotaoComprarTropa").disabled)
	assert_eq(_linha("Acao").text, "Confirmar Tropa · 140 de Comida")
	assert_eq(_linha("Detalhe").text, NO_PORTAO)


func test_comprar_sem_saldo_para_a_montagem_desliga_e_diz_falta_comida() -> void:
	_montar()
	_tocar_carta(0, 2)
	_painel.atualizar(139, false, 0)
	assert_true(_no("BotaoComprarTropa").disabled)
	assert_eq(_linha("Acao").text, "Confirmar Tropa · 140 de Comida")
	assert_eq(_linha("Detalhe").text, "Falta Comida")
	_painel.atualizar(140, false, 0)
	assert_false(_no("BotaoComprarTropa").disabled)
	assert_eq(_linha("Detalhe").text, NO_PORTAO)


## Sem Comida para chegar ao mínimo, pedir mais unidades seria pedir o impossível: o motivo é a Comida.
func test_sem_comida_para_nenhuma_carta_o_motivo_e_falta_comida() -> void:
	_montar()
	_painel.atualizar(40, false, 0)
	assert_eq(_linha("Detalhe").text, "Falta Comida", "nenhuma montada, nenhuma carta cabe")
	_painel.atualizar(120, false, 0)
	_tocar_carta(0, 1, 120)
	assert_eq(_linha("Detalhe").text, "Escolha mais 1 unidade", "70 montados, o arqueiro (50) cabe")
	_painel.atualizar(100, false, 0)
	assert_eq(_linha("Detalhe").text, "Falta Comida", "uma montada, nenhuma carta cabe")
	_painel.limpar_montagem()
	_painel.atualizar(60, false, 0)
	assert_eq(_linha("Detalhe").text, "Falta Comida", "cabe um arqueiro, mas não dois")
	_painel.atualizar(100, false, 0)
	assert_eq(_linha("Detalhe").text, "Escolha 2 unidades", "dois arqueiros cabem")


func test_montar_limpar_e_montar_de_novo_nunca_mostra_preco_velho() -> void:
	_montar()
	_tocar_carta(2, 2)
	assert_eq(_linha("Acao").text, "Confirmar Tropa · 220 de Comida")
	_no("BotaoLimpar").pressed.emit()
	assert_eq(_linha("Acao").text, "Confirmar Tropa")
	_tocar_carta(1, 2)
	assert_eq(_linha("Acao").text, "Confirmar Tropa · 100 de Comida")


func test_dez_quadros_iguais_nao_refazem_o_texto_do_comprar() -> void:
	_montar()
	_tocar_carta(0, 2)
	_linha("Acao").text = "marca"
	_linha("Detalhe").text = "marca"
	for _i in 10:
		_painel.atualizar(1000, false, 0)
	assert_eq(_linha("Acao").text, "marca")
	assert_eq(_linha("Detalhe").text, "marca")
	_painel.atualizar(999, false, 0)
	assert_eq(_linha("Detalhe").text, NO_PORTAO, "mudou o saldo: refaz")


func test_o_comprar_nao_muda_de_altura_nem_o_painel_entre_os_estados() -> void:
	_montar()
	await wait_process_frames(2)
	var painel := _painel.size.y
	var botao := _no("BotaoComprarTropa").size.y
	assert_gte(botao, 120.0)
	for estado in [0, 1, 2, 3]:
		match estado:
			1:
				_tocar_carta(0)
			2:
				_tocar_carta(0)
				_painel.atualizar(1000, false, 0)
			3:
				_painel.atualizar(50, false, 0)
		await wait_process_frames(2)
		assert_eq(_painel.size.y, painel, "painel no estado %d" % estado)
		assert_eq(_no("BotaoComprarTropa").size.y, botao, "botão no estado %d" % estado)


## Os piores textos: 10 cavalarias (1100) com o destino (um só desde o #233), os motivos e o aviso do
## portão.
func test_os_textos_do_comprar_cabem_no_botao_com_letra_de_26_ou_mais() -> void:
	_montar()
	_painel.atualizar(100000, false, 0)
	_tocar_carta(2, Composicao.MAXIMO_DE_UNIDADES, 100000)
	await wait_process_frames(2)
	var botao := _no("BotaoComprarTropa")
	for estado in ["destino", "falta", "nenhuma", "mais_uma", "aviso"]:
		match estado:
			"falta":
				_painel.atualizar(100, false, 0)
			"nenhuma":
				_no("BotaoLimpar").pressed.emit()
				_painel.atualizar(100000, false, 0)
			"mais_uma":
				_tocar_carta(2, 1, 100000)
			"aviso":
				_painel.limpar_montagem()
				_painel.mostrar_aviso(LigacaoDoCastelo.AVISO_DA_TROPA_NO_PORTAO)
		await wait_process_frames(2)
		var acao := _linha("Acao")
		var detalhe := _linha("Detalhe")
		assert_eq(acao.get_line_count(), 1, "ação em uma linha: " + estado)
		assert_eq(detalhe.get_line_count(), 1, "detalhe em uma linha: " + estado)
		assert_gte(acao.get_theme_font_size("font_size"), 26)
		assert_gte(detalhe.get_theme_font_size("font_size"), 26)
		assert_lt(detalhe.get_theme_font_size("font_size"), acao.get_theme_font_size("font_size") + 1)
		assert_lte((botao.get_child(0) as Control).get_global_rect().size.y, botao.get_global_rect().size.y, "o texto cabe na altura do botão: " + estado)
		for rotulo in [acao, detalhe]:
			assert_lte(rotulo.get_global_rect().end.x, botao.get_global_rect().end.x, "sem passar da borda: " + estado)
			assert_gte(rotulo.get_global_rect().position.x, botao.get_global_rect().position.x)


## O fundo que o botão mostra agora (o estilo desligado, se está desligado).
func _fundo_do_botao(nome: String) -> Color:
	var botao := _no(nome) as Button
	return (botao.get_theme_stylebox("disabled" if botao.disabled else "normal") as StyleBoxFlat).bg_color


const COMPRAR := "BotaoComprarTropa"
## Distância mínima de matiz (graus) entre o azul do botão e as outras cores de fundo do painel.
const MATIZ_MINIMO := 60.0
## Contraste mínimo (WCAG) entre a letra e o fundo do botão aceso.
const CONTRASTE_MINIMO := 4.5
## Quanto os estados hover e pressed podem andar no matiz em relação ao azul base (graus).
const MATIZ_MAXIMO_ENTRE_OS_ESTADOS := 10.0
const ESTADOS_DO_ACESO := [&"normal", &"hover", &"pressed", &"focus"]


func _estilo_do_botao(nome: String, estado: StringName) -> StyleBoxFlat:
	return (_no(nome) as Button).get_theme_stylebox(estado) as StyleBoxFlat


## Luminância relativa (WCAG) e razão de contraste entre duas cores.
func _luminancia(cor: Color) -> float:
	var canais: Array[float] = []
	for v in [cor.r, cor.g, cor.b]:
		canais.append(v / 12.92 if v <= 0.03928 else pow((v + 0.055) / 1.055, 2.4))
	return 0.2126 * canais[0] + 0.7152 * canais[1] + 0.0722 * canais[2]


func _contraste(a: Color, b: Color) -> float:
	var la := _luminancia(a)
	var lb := _luminancia(b)
	return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)


## Menor distância entre dois matizes no círculo, em graus.
func _distancia_de_matiz(a: Color, b: Color) -> float:
	var d := absf(a.h - b.h)
	return minf(d, 1.0 - d) * 360.0


func test_o_comprar_tropa_aceso_tem_cor_propria() -> void:
	_montar()
	var apagado := _fundo_do_botao(COMPRAR)
	_tocar_carta(0, 2)
	assert_false(_no(COMPRAR).disabled)
	var aceso := _fundo_do_botao(COMPRAR)
	var aba := _painel.cor_de_fundo_da_aba(PainelDoCastelo.Aba.TROPAS)
	assert_true(_painel.aba_em_destaque(PainelDoCastelo.Aba.TROPAS), "a aba selecionada continua dourada")
	assert_ne(aceso, aba, "não é a cor da aba")
	assert_ne(aceso, apagado, "não é a cor do apagado")
	assert_ne(aceso, _fundo_do_botao("BotaoLimpar"), "não é a cor dos outros botões")
	assert_gt(_distancia_de_matiz(aceso, aba), MATIZ_MINIMO, "matiz longe da aba")
	for linha in [FichaUnidade.Linha.INFANTARIA, FichaUnidade.Linha.ARQUEIRO, FichaUnidade.Linha.CAVALARIA]:
		assert_gt(_distancia_de_matiz(aceso, CoresDasUnidades.de(linha)), MATIZ_MINIMO, "matiz longe do lugar da linha %d" % linha)
	# E os lugares ocupados de verdade mostram essas cores, não a do botão.
	_tocar_carta(1)
	_tocar_carta(2)
	for i in 4:
		assert_gt(_distancia_de_matiz(aceso, _painel.cor_de_fundo_do_lugar(i)), MATIZ_MINIMO, "lugar %d" % i)


func test_a_letra_do_botao_aceso_tem_contraste() -> void:
	_montar()
	_tocar_carta(0, 2)
	for rotulo in ["Acao", "Detalhe"]:
		var letra := _linha(rotulo).get_theme_color("font_color")
		for estado in ESTADOS_DO_ACESO:
			var fundo := _estilo_do_botao(COMPRAR, estado).bg_color
			assert_gte(_contraste(letra, fundo), CONTRASTE_MINIMO, "%s no estado %s" % [rotulo, estado])


func test_apagado_com_lugares_vazios_com_uma_unidade_sem_comida_e_depois_da_compra() -> void:
	_montar()
	var cor_do_aceso := PainelDoCastelo.COR_DO_COMPRAR_ACESO
	assert_true(_no(COMPRAR).disabled, "lugares vazios")
	_tocar_carta(0)
	assert_true(_no(COMPRAR).disabled, "uma unidade")
	_tocar_carta(0, 1)
	assert_false(_no(COMPRAR).disabled)
	assert_eq(_fundo_do_botao(COMPRAR), cor_do_aceso, "duas unidades e Comida")
	_painel.atualizar(10, false, 0)
	assert_true(_no(COMPRAR).disabled, "sem Comida")
	_painel.atualizar(1000, false, 0)
	assert_eq(_fundo_do_botao(COMPRAR), cor_do_aceso)
	_comprar()
	_painel.limpar_montagem()
	assert_true(_no(COMPRAR).disabled, "depois da compra")


func test_pressionado_e_com_foco_continuam_na_cor_do_aceso() -> void:
	_montar()
	_tocar_carta(0, 2)
	var dourado := PainelDoCastelo.COR_DA_ABA_EM_DESTAQUE
	var aceso := _fundo_do_botao(COMPRAR)
	for estado in ESTADOS_DO_ACESO:
		var fundo := _estilo_do_botao(COMPRAR, estado).bg_color
		assert_ne(fundo, dourado, "%s não é dourado" % estado)
		assert_gt(_distancia_de_matiz(fundo, dourado), MATIZ_MINIMO, "%s longe do dourado" % estado)
		assert_lt(_distancia_de_matiz(fundo, aceso), MATIZ_MAXIMO_ENTRE_OS_ESTADOS, "%s é o mesmo azul" % estado)
		assert_gt(fundo.get_luminance(), 0.1, "%s não é o escuro" % estado)
	assert_gt(_estilo_do_botao(COMPRAR, &"hover").bg_color.get_luminance(), aceso.get_luminance(), "hover clareia")
	assert_lt(_estilo_do_botao(COMPRAR, &"pressed").bg_color.get_luminance(), aceso.get_luminance(), "pressed escurece")
	# Apagado de novo: os estilos do tema voltam.
	_painel.atualizar(10, false, 0)
	for estado in ESTADOS_DO_ACESO:
		assert_ne(_estilo_do_botao(COMPRAR, estado).bg_color, aceso, "%s volta ao tema" % estado)


func test_comprar_ligado_fica_em_destaque_e_desligado_nao() -> void:
	_montar()
	var aceso := PainelDoCastelo.COR_DO_COMPRAR_ACESO
	assert_true(_no(COMPRAR).disabled)
	assert_ne(_fundo_do_botao(COMPRAR), aceso, "desligado")
	_tocar_carta(0, 2)
	assert_false(_no(COMPRAR).disabled)
	assert_eq(_fundo_do_botao(COMPRAR), aceso, "ligado")
	assert_eq(_linha("Acao").get_theme_color("font_color"), PainelDoCastelo.COR_DO_TEXTO_DO_COMPRAR_ACESO, "letra clara")
	assert_false(_no("BotaoLimpar").disabled)
	assert_ne(_fundo_do_botao("BotaoLimpar"), aceso, "Limpar")
	_painel.atualizar(100, false, 0)
	assert_true(_no(COMPRAR).disabled)
	assert_ne(_fundo_do_botao(COMPRAR), aceso, "desligado de novo")
	assert_ne(_linha("Acao").get_theme_color("font_color"), PainelDoCastelo.COR_DO_TEXTO_DO_COMPRAR_ACESO)


## O `text` do Treinar tropa só guarda as duas linhas: quem desenha são os rótulos de dentro. Em
## destaque ou não, a letra do próprio botão continua transparente (senão o texto sai duas vezes).
func test_o_texto_guardado_no_comprar_nunca_aparece() -> void:
	_montar()
	var botao := _no("BotaoComprarTropa") as Button
	for estado in ["desligado", "ligado", "desligado de novo"]:
		match estado:
			"ligado":
				_tocar_carta(0, 2)
			"desligado de novo":
				_painel.atualizar(100, false, 0)
		for cor in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color",
				"font_hover_pressed_color", "font_disabled_color"]:
			assert_eq(botao.get_theme_color(cor).a, 0.0, "%s: %s" % [estado, cor])


## A brecha que havia (`carregar` sem conferir as fichas) fechou: a montagem não recebe ficha do
## inimigo, e o botão segue pelo que ela tem.
func test_a_montagem_nao_aceita_ficha_do_inimigo_e_o_botao_segue_o_que_ela_tem() -> void:
	_montar()
	_tocar_carta(0, 2)
	assert_false(_painel.composicao().carregar(Fabrica.lista([_fichas[0], Fabrica.inimigo()])))
	_painel.atualizar(5000, false, 0)
	assert_eq(_painel.composicao().unidades, Fabrica.lista([_fichas[0], _fichas[0]]))
	assert_false(_no("BotaoComprarTropa").disabled)
	assert_eq(_linha("Detalhe").text, NO_PORTAO)


# --- O aviso da tropa que espera no portão (T13, #203) ---

const AVISO := "Tropa no portão: feche e toque nela"


## A segunda linha do botão Treinar tropa, onde o aviso aparece.
func _aviso_a_vista() -> String:
	return _linha("Detalhe").text


func test_o_aviso_do_portao_vai_na_segunda_linha_do_comprar_e_some_na_proxima_acao() -> void:
	_montar()
	assert_eq(_aviso_a_vista(), "Escolha 2 unidades")
	_painel.mostrar_aviso(AVISO)
	assert_eq(_aviso_a_vista(), AVISO, "no lugar de Escolha 2 unidades")
	assert_eq(_no("BotaoComprarTropa").text, "Confirmar Tropa\n" + AVISO)
	assert_null(_painel.find_child("AvisoDoPainel", true, false), "não há mais o rótulo à parte")
	for i in Composicao.MAXIMO_DE_UNIDADES:
		assert_true(_lugar(i).is_visible_in_tree(), "os lugares não somem: lugar %d" % i)
		assert_eq(_lugar(i).text, str(i + 1))
	_painel.atualizar(1000, false, 0)
	assert_eq(_aviso_a_vista(), AVISO, "um quadro parado não tira o aviso")
	_tocar_carta(0)
	assert_eq(_aviso_a_vista(), "Escolha mais 1 unidade")
	assert_false(_lugar_vazio(0))


func test_o_aviso_some_ao_limpar_ao_repetir_ao_tirar_e_ao_fechar_o_painel() -> void:
	_montar()
	for acao in ["Limpar", "Repetir", "fechar"]:
		_painel.limpar_montagem()
		_painel.mostrar_aviso("aviso")
		assert_eq(_aviso_a_vista(), "aviso")
		match acao:
			"Limpar":
				_no("BotaoLimpar").pressed.emit()
			"Repetir":
				_painel.carregar_a_ultima(_ultima())
				_painel.limpar_montagem()
			"fechar":
				_painel.visible = false
				_painel.visible = true
		assert_ne(_aviso_a_vista(), "aviso", "ação: " + acao)


## O aviso só aparece com a montagem vazia; tirar unidades não o traz de volta (tirar é uma ação).
func test_tirar_tira_o_aviso() -> void:
	_montar()
	_tocar_carta(0, 2)
	_painel.mostrar_aviso("aviso")
	_tirar(0)
	_tirar(1)
	assert_eq(_painel.composicao().quantidade(), 0)
	assert_eq(_aviso_a_vista(), "Escolha 2 unidades")


# --- #203: abas Tropas e Evoluções ---

func _aba(nome: String) -> Button:
	return _no(nome) as Button


func test_ao_abrir_ha_as_abas_tropas_e_evolucoes_com_tropas_selecionada() -> void:
	_montar()
	# Mudou em 16/12/2026, pedido do John (#272): antes "Evoluções", depois "Eras e Tecnologias" (GDD §8).
	# Mudou em 19/12/2026, pedido do John (arrumação do painel no estilo da referência, #284): antes "Tropas" e "Eras e
	# Tecnologias", depois "Treinar Unidades" e "Evoluir Castelo".
	assert_eq(_aba("AbaTropas").text, "Treinar Unidades")
	assert_eq(_aba("AbaEvolucoes").text, "Evoluir Castelo")
	assert_eq(_painel.aba(), PainelDoCastelo.Aba.TROPAS)
	assert_true(_painel.aba_em_destaque(PainelDoCastelo.Aba.TROPAS))
	assert_false(_painel.aba_em_destaque(PainelDoCastelo.Aba.EVOLUCOES))
	assert_true(_no("BotaoFecharCastelo").is_visible_in_tree())


func test_a_aba_em_destaque_tem_outro_fundo() -> void:
	_montar()
	var tropas := _painel.cor_de_fundo_da_aba(PainelDoCastelo.Aba.TROPAS)
	var evolucoes := _painel.cor_de_fundo_da_aba(PainelDoCastelo.Aba.EVOLUCOES)
	assert_ne(tropas, evolucoes)
	_aba("AbaEvolucoes").pressed.emit()
	assert_eq(_painel.cor_de_fundo_da_aba(PainelDoCastelo.Aba.EVOLUCOES), tropas, "o destaque trocou de aba")
	assert_eq(_painel.cor_de_fundo_da_aba(PainelDoCastelo.Aba.TROPAS), evolucoes)


## O texto que saiu: a linha "Tropa N de 10 · X de Comida".
## Mudou em 19/12/2026, pedido do John (arrumação, #284): o título "Castelo" voltou, no cabeçalho
## (`test_painel_do_castelo_arrumacao.gd`), e a contagem é o "N / 10 unidades" da Composição da Tropa.
## Antes o teste conferia também que nenhum texto era "Castelo".
func test_nao_ha_titulo_castelo_nem_o_texto_da_montagem() -> void:
	_montar()
	_tocar_carta(0, 2)
	assert_null(_painel.find_child("TextoDaMontagem", true, false))
	for no in _painel.find_children("*", "Control", true, false):
		var texto := str(no.get("text")) if no.get("text") != null else ""
		assert_false(texto.begins_with("Tropa ") and texto.contains(" de 10"), "contagem: %s" % no.name)


## Os presets saíram do painel no Marco 1 (#203, pedido #221).
func test_o_painel_nao_tem_preset_nem_salvar_preset() -> void:
	_montar()
	for nome in ["Preset0", "Preset1", "Preset2", "BotaoSalvarPreset"]:
		assert_null(_painel.find_child(nome, true, false), nome)
	for no in _painel.find_children("*", "Control", true, false):
		var texto := str(no.get("text")) if no.get("text") != null else ""
		assert_false(texto.to_lower().contains("preset"), "texto com preset: %s" % no.name)
	assert_false(_painel.has_signal("salvar_preset"))
	assert_false(_painel.has_method("definir_presets"))


## Mudou em 16/12/2026, pedido do John (#272): antes a aba só avisava "Evoluções das tropas: em breve."
## (`TextoDasEvolucoes`); depois ela mostra as eras do castelo e o botão de evoluir a era.
func test_a_aba_eras_mostra_as_eras_e_nao_tem_o_que_comprar_de_tropa() -> void:
	_montar()
	_tocar_carta(0, 2)
	_aba("AbaEvolucoes").pressed.emit()
	assert_eq(_painel.aba(), PainelDoCastelo.Aba.EVOLUCOES)
	assert_true(_painel.aba_em_destaque(PainelDoCastelo.Aba.EVOLUCOES))
	assert_false(_painel.aba_em_destaque(PainelDoCastelo.Aba.TROPAS))
	assert_null(_painel.find_child("TextoDasEvolucoes", true, false), "o aviso de em breve saiu")
	assert_true(_no("BotaoEvoluirEra").is_visible_in_tree())
	var tocaveis := ["BotaoComprarTropa", "BotaoLimpar", "BotaoRepetir"]
	for i in 3:
		tocaveis.append("Carta%d" % i)
	for i in Composicao.MAXIMO_DE_UNIDADES:
		tocaveis.append("Lugar%d" % i)
	for nome: String in tocaveis:
		assert_false(_no(nome).is_visible_in_tree(), nome)
	for nome in ["AbaTropas", "AbaEvolucoes", "BotaoFecharCastelo"]:
		assert_true(_no(nome).is_visible_in_tree(), nome)


func test_voltar_para_tropas_mantem_a_montagem_e_nada_e_comprado() -> void:
	_montar()
	_tocar_carta(0)
	_tocar_carta(2)
	_tirar(0)
	_tocar_carta(1)
	var vagas := _painel.composicao().vagas()
	_aba("AbaEvolucoes").pressed.emit()
	_aba("AbaTropas").pressed.emit()
	assert_eq(_painel.aba(), PainelDoCastelo.Aba.TROPAS)
	assert_eq(_painel.composicao().vagas(), vagas)
	assert_true(_no("Lugar0").is_visible_in_tree())
	assert_eq(_compras.size(), 0)


func test_as_duas_abas_tem_a_mesma_altura() -> void:
	_montar()
	var tropas := await _altura_do_painel()
	_aba("AbaEvolucoes").pressed.emit()
	assert_eq(await _altura_do_painel(), tropas)
	_aba("AbaTropas").pressed.emit()
	assert_eq(await _altura_do_painel(), tropas)


func test_fechar_e_reabrir_volta_para_a_aba_tropas() -> void:
	_montar()
	_aba("AbaEvolucoes").pressed.emit()
	_painel.visible = false
	_painel.visible = true
	assert_eq(_painel.aba(), PainelDoCastelo.Aba.TROPAS)
	assert_true(_no("Carta0").is_visible_in_tree())


## Só o botão compra: Repetir, trocar de aba e fechar não pedem compra.
func test_so_o_botao_comprar_tropa_pede_a_compra() -> void:
	_montar()
	_painel.atualizar(1000, true, 190)
	_no("BotaoRepetir").pressed.emit()
	_painel.carregar_a_ultima(_ultima())
	_aba("AbaEvolucoes").pressed.emit()
	_aba("AbaTropas").pressed.emit()
	_no("BotaoFecharCastelo").pressed.emit()
	_painel.visible = false
	_painel.visible = true
	assert_eq(_compras.size(), 0)
	_comprar()
	assert_eq(_compras.size(), 1)


# --- #203: os 10 lugares ---

func _lugar(indice: int) -> Button:
	return _no("Lugar%d" % indice) as Button


func _lugar_vazio(indice: int) -> bool:
	return _painel.composicao().vagas()[indice] == null and _lugar(indice).text == str(indice + 1)


func test_dez_lugares_em_duas_linhas_de_cinco_com_120_de_toque_dentro_do_painel() -> void:
	_montar(1080)
	await wait_process_frames(2)
	var painel := _painel.get_global_rect()
	for i in Composicao.MAXIMO_DE_UNIDADES:
		var rect := _lugar(i).get_global_rect()
		assert_gte(rect.size.x, 120.0, "largura do lugar %d" % i)
		# Mudou em 20/12/2026, pedido do John: os lugares mais baixos, para sobrar espaço para as cartas;
		# altura antes 120, depois 80 (a largura continua com pelo menos 120).
		assert_gte(rect.size.y, 80.0, "altura do lugar %d" % i)
		assert_true(painel.encloses(rect), "lugar %d dentro do painel" % i)
		var linha := i / 5
		var coluna := i % 5
		assert_eq(rect.position.y, _lugar(linha * 5).get_global_rect().position.y, "lugar %d na linha %d" % [i, linha])
		if coluna > 0:
			assert_gt(rect.position.x, _lugar(i - 1).get_global_rect().end.x - 0.5, "lugar %d à direita do anterior" % i)
	assert_gt(_lugar(5).get_global_rect().position.y, _lugar(0).get_global_rect().end.y - 0.5,
			"a linha de cima (lugares 1 a 5) é a fileira da frente")


func test_lugar_vazio_mostra_o_numero_e_nao_faz_nada_ao_toque() -> void:
	_montar()
	for i in Composicao.MAXIMO_DE_UNIDADES:
		assert_eq(_lugar(i).text, str(i + 1))
		assert_false(_lugar(i).find_child("Marca", true, false).visible, "sem × no lugar vazio %d" % i)
	_tirar(3)
	assert_eq(_painel.composicao().quantidade(), 0)


func test_tocar_numa_carta_preenche_o_primeiro_lugar_vazio_com_o_nome_e_a_cor_do_tipo() -> void:
	_montar()
	_tocar_carta(0)
	_tocar_carta(2)
	_tocar_carta(1)
	var linhas := [FichaUnidade.Linha.INFANTARIA, FichaUnidade.Linha.CAVALARIA, FichaUnidade.Linha.ARQUEIRO]
	var nomes := ["Infantaria", "Cavalaria", "Arqueiro"]
	for i in 3:
		assert_eq(_lugar(i).text, nomes[i], "nome no lugar %d" % i)
		assert_eq(_painel.cor_de_fundo_do_lugar(i), CoresDasUnidades.de(linhas[i]), "cor no lugar %d" % i)
		var marca := _lugar(i).find_child("Marca", true, false) as Label
		assert_true(marca.visible, "× no lugar %d" % i)
		assert_eq(marca.text, "×")
		assert_false(_lugar(i).disabled)
	assert_true(_lugar_vazio(3))
	assert_ne(_painel.cor_de_fundo_do_lugar(3), CoresDasUnidades.INFANTARIA)


func test_o_x_do_lugar_ocupado_tem_32_e_fica_no_canto() -> void:
	_montar()
	_tocar_carta(0)
	await wait_process_frames(2)
	var marca := _lugar(0).find_child("Marca", true, false) as Label
	assert_gte(marca.get_theme_font_size("font_size"), 32)
	var lugar := _lugar(0).get_global_rect()
	var canto := marca.get_global_rect()
	assert_true(lugar.encloses(canto), "dentro do lugar")
	assert_gt(canto.get_center().x, lugar.get_center().x, "à direita")
	assert_lt(canto.get_center().y, lugar.get_center().y, "em cima")


func test_tocar_num_lugar_ocupado_o_esvazia_e_a_proxima_unidade_entra_nele() -> void:
	_montar()
	_tocar_carta(0)
	_tocar_carta(1)
	_tocar_carta(2)
	_tirar(1)
	assert_true(_lugar_vazio(1))
	assert_eq(_lugar(0).text, "Infantaria")
	assert_eq(_lugar(2).text, "Cavalaria")
	assert_eq(_painel.composicao().custo(), 180)
	assert_eq(_linha("Acao").text, "Confirmar Tropa · 180 de Comida")
	_tocar_carta(0)
	assert_eq(_lugar(1).text, "Infantaria", "a próxima entra no buraco")


func test_comprar_com_buraco_avisa_as_unidades_na_ordem_dos_lugares() -> void:
	_montar()
	_tocar_carta(0)
	_tocar_carta(1)
	_tocar_carta(2)
	_tirar(1)
	_comprar()
	assert_eq(_compras[0][0], Fabrica.lista([_fichas[0], _fichas[2]]))
	assert_eq(_compras[0][1], PainelDoCastelo.Origem.MONTAGEM)


func test_tirar_uma_unidade_da_ultima_tropa_conta_como_montagem() -> void:
	_montar()
	_painel.carregar_a_ultima(_ultima())
	_tirar(0)
	_comprar()
	assert_eq(_compras[0], [Fabrica.lista([_fichas[1], _fichas[1]]), PainelDoCastelo.Origem.MONTAGEM])


func test_lugares_nao_mudam_a_altura_do_painel() -> void:
	_montar()
	var vazio := await _altura_do_painel()
	_tocar_carta(2, Composicao.MAXIMO_DE_UNIDADES, 100000)
	assert_eq(await _altura_do_painel(), vazio, "cheio")
	_tirar(4)
	assert_eq(await _altura_do_painel(), vazio, "com buraco")


## O nome do tipo cabe no lugar, numa linha, sem passar da borda.
func test_o_nome_cabe_no_lugar() -> void:
	_montar()
	_tocar_carta(0)
	_tocar_carta(1)
	_tocar_carta(2)
	await wait_process_frames(2)
	for i in 3:
		var lugar := _lugar(i)
		var estilo := lugar.get_theme_stylebox("normal")
		var largura := lugar.size.x - estilo.get_minimum_size().x
		var fonte := lugar.get_theme_font("font")
		var tamanho := lugar.get_theme_font_size("font_size")
		assert_gte(tamanho, 26)
		assert_lte(fonte.get_string_size(lugar.text, HORIZONTAL_ALIGNMENT_CENTER, -1, tamanho).x, largura, lugar.text)



# --- A carta da tropa (#276, GDD §7.2 e §14.1) ---


func _status(indice: int) -> PackedStringArray:
	var carta := _no("Carta%d" % indice)
	var textos := PackedStringArray()
	for nome in ["Vida", "Ataque", "Defesa"]:
		textos.append((carta.find_child(nome, true, false) as Label).text)
	return textos


func test_a_carta_tem_a_cor_e_o_emblema_do_tipo() -> void:
	# GDD §7.4: infantaria laranja, arqueiros verde, cavalaria vermelho; o emblema não depende da cor.
	_montar()
	var linhas := [FichaUnidade.Linha.INFANTARIA, FichaUnidade.Linha.ARQUEIRO, FichaUnidade.Linha.CAVALARIA]
	var formas := [IconeDaCarta.Forma.ESCUDO, IconeDaCarta.Forma.ARCO, IconeDaCarta.Forma.FERRADURA]
	for i in 3:
		assert_eq(_painel.cor_do_tipo_da_carta(i), PainelDoCastelo.CORES_DOS_TIPOS[linhas[i]], "cor da carta %d" % i)
		var emblema := _no("Carta%d" % i).find_child("EmblemaDaCarta", true, false) as IconeDaCarta
		assert_eq(emblema.forma, formas[i], "emblema da carta %d" % i)
	assert_ne(PainelDoCastelo.CORES_DOS_TIPOS[linhas[0]], PainelDoCastelo.CORES_DOS_TIPOS[linhas[1]])
	assert_ne(PainelDoCastelo.CORES_DOS_TIPOS[linhas[1]], PainelDoCastelo.CORES_DOS_TIPOS[linhas[2]])


func test_os_tres_status_ficam_embaixo_com_o_icone_de_cada_um() -> void:
	_montar()
	await wait_process_frames(2)
	assert_eq(_status(0), PackedStringArray(["200", "20", "20"]))
	var carta := _no("Carta0")
	var vida := carta.find_child("Vida", true, false) as Label
	var detalhe := carta.find_child("Detalhe", true, false) as Label
	var imagem := carta.find_child("ImagemDaCarta", true, false) as Control
	# Mudou em 19/12/2026, pedido do John (arrumação do painel no estilo da referência, #284): os status ficam embaixo da
	# imagem e o custo embaixo deles, como na referência; antes os status ficavam embaixo do custo. A
	# velocidade é o quarto, com a bota.
	# Mudou em 20/12/2026, pedido do John: os status foram para a parte de baixo da carta, embaixo do custo;
	# antes ficavam entre a imagem e o custo.
	assert_gt(vida.get_global_rect().position.y, imagem.get_global_rect().position.y, "embaixo da imagem")
	assert_gt(vida.get_global_rect().position.y, detalhe.get_global_rect().position.y, "embaixo do custo")
	var formas := [IconeDaCarta.Forma.CORACAO, IconeDaCarta.Forma.ESPADA, IconeDaCarta.Forma.DEFESA,
			IconeDaCarta.Forma.VELOCIDADE]
	for k in 4:
		var icone := carta.find_child("IconeDoStatus%d" % k, true, false) as IconeDaCarta
		assert_eq(icone.forma, formas[k])


func test_os_status_mudam_quando_a_tropa_evolui() -> void:
	_montar()
	var evoluida := _fichas[0].duplicate() as FichaUnidade
	evoluida.vida = 230.0
	evoluida.ataque = 23.0
	evoluida.defesa = 23.0
	_painel.trocar_cartas(Fabrica.lista([evoluida, _fichas[1], _fichas[2]]))
	assert_eq(_status(0), PackedStringArray(["230", "23", "23"]))


func test_legivel_no_celular() -> void:
	_montar()
	await wait_process_frames(2)
	var carta := _no("Carta0")
	# Mudou em 16/12/2026, revisão do #280: a carta passou de 200 para 224 px (botões − e + de 64 x 56).
	# Mudou em 19/12/2026, pedido do John (arrumação do painel no estilo da referência, #284): a carta em pé passou de 224 para
	# 336 px.
	# Mudou em 20/12/2026, pedido do John (sem Selecionar, retrato inteiro, lugares mais baixos): de 336 para
	# 380 px.
	assert_eq(carta.get_global_rect().size.y, float(PainelDoCastelo.ALTURA_DA_CARTA), "a carta com a altura da constante")
	assert_eq(PainelDoCastelo.ALTURA_DA_CARTA, 380)
	assert_gte((carta.find_child("Nome", true, false) as Label).get_theme_font_size("font_size"), 32)
	for nome in ["Detalhe", "Vida", "Ataque", "Defesa", "Velocidade"]:
		assert_gte((carta.find_child(nome, true, false) as Label).get_theme_font_size("font_size"), 28, nome)
	for nome in ["ImagemDaCarta"]:
		assert_gte((carta.find_child(nome, true, false) as Control).get_global_rect().size.y, 80.0, nome)
	assert_gte((carta.find_child("EmblemaDaCarta", true, false) as Control).get_global_rect().size.y, 36.0)


func test_a_seta_de_evoluir_nao_cobre_o_nome() -> void:
	_montar()
	_painel.mostrar_evolucao_da_carta(2, 0, 200, Recusa.NENHUMA, _fichas[2])
	await wait_process_frames(2)
	var carta := _no("Carta2")
	var nome := carta.find_child("Nome", true, false) as Label
	var seta := _no("SetaDaCarta2")
	var texto := Rect2(nome.get_global_rect().position, Vector2(nome.get_minimum_size().x, nome.size.y))
	assert_false(texto.intersects(seta.get_global_rect()), "nome %s, seta %s" % [texto, seta.get_global_rect()])


func test_a_divisa_nao_cobre_o_emblema() -> void:
	_montar()
	_painel.mostrar_evolucao_da_carta(0, 1, 200, Recusa.NENHUMA, _fichas[0])
	await wait_process_frames(2)
	var carta := _no("Carta0")
	var emblema := carta.find_child("EmblemaDaCarta", true, false) as Control
	var divisa := _no("DivisaDaCarta0")
	assert_true(divisa.visible)
	assert_false(divisa.get_global_rect().intersects(emblema.get_global_rect()))
	assert_true(carta.get_global_rect().encloses(divisa.get_global_rect()))


## Mudou em 18/12/2026, pedido do John (arte do painel, #300): a imagem da carta passou a ser o retrato da linha,
## que não depende da folha das unidades; antes, sem a folha, a carta ficava sem imagem
## (`test_sem_a_arte_a_carta_fica_sem_imagem_e_nao_quebra`). Sem a folha, o que continua nulo é o quadro
## parado da arte do mapa, que só entra quando a linha não tem retrato.
func test_sem_a_folha_das_unidades_a_carta_mostra_o_retrato_e_nao_quebra() -> void:
	_montar()
	assert_eq(_painel.imagem_da_carta(0), PainelDoCastelo.retrato_da_linha(FichaUnidade.Linha.INFANTARIA))
	assert_null(_painel.quadro_parado_da_linha(FichaUnidade.Linha.INFANTARIA))


# --- O multiplicador da carta (#280; GDD v0.11, §7.2) ---

func _mais(indice: int) -> Button:
	return _no("MaisDaCarta%d" % indice) as Button


func _menos(indice: int) -> Button:
	return _no("MenosDaCarta%d" % indice) as Button


## Um toque de verdade (apertar e soltar) no centro de `controle`, pelo viewport do painel.
func _clicar_em(controle: Control) -> void:
	var ponto := controle.get_global_rect().get_center()
	for pressionado in [true, false]:
		var evento := InputEventMouseButton.new()
		evento.button_index = MOUSE_BUTTON_LEFT
		evento.pressed = pressionado
		evento.position = ponto
		evento.global_position = ponto
		_vp.push_input(evento)
	await wait_process_frames(1)


## Mudou em 26/12/2026, pedido do John: antes começava em 1, depois começa em 5, nas três cartas.
func test_o_multiplicador_de_cada_carta_comeca_em_5() -> void:
	_montar(1080, false)
	for i in 3:
		assert_eq(_painel.multiplicador_da_carta(i), 5, "carta %d" % i)
		assert_eq((_no("MultiplicadorDaCarta%d" % i) as Label).text, "×5")
		assert_false(_menos(i).disabled)
		assert_false(_mais(i).disabled)


func test_mais_sobe_e_menos_desce_so_na_carta_dele() -> void:
	_montar()
	_mais(1).pressed.emit()
	_mais(1).pressed.emit()
	assert_eq(_painel.multiplicador_da_carta(1), 3)
	assert_eq((_no("MultiplicadorDaCarta1") as Label).text, "×3")
	assert_eq(_painel.multiplicador_da_carta(0), 1)
	assert_eq(_painel.multiplicador_da_carta(2), 1)
	assert_false(_menos(1).disabled)
	_menos(1).pressed.emit()
	assert_eq(_painel.multiplicador_da_carta(1), 2)
	_menos(1).pressed.emit()
	_menos(1).pressed.emit()
	assert_eq(_painel.multiplicador_da_carta(1), 1, "o menos para no 1")
	assert_true(_menos(1).disabled)


func test_o_multiplicador_vai_de_1_a_10() -> void:
	_montar()
	for _i in 20:
		_mais(0).pressed.emit()
	assert_eq(_painel.multiplicador_da_carta(0), Composicao.MAXIMO_DE_UNIDADES)
	assert_true(_mais(0).disabled, "no 10 o mais fica desligado")
	assert_false(_menos(0).disabled)
	assert_eq((_no("MultiplicadorDaCarta0") as Label).text, "×10")


## O tema precisa ter os dois sinais, senão o jogador vê um quadrado no lugar do − ou do ×.
func test_a_fonte_tem_os_sinais_do_multiplicador() -> void:
	_montar()
	var fonte := _menos(0).get_theme_font("font")
	assert_true(fonte.has_char(0x2212), "−")
	assert_true(fonte.has_char(0x00D7), "×")
	assert_true(fonte.has_char(ord("+")), "+")


func test_mexer_no_multiplicador_nao_poe_unidade_no_slot() -> void:
	_montar()
	_mais(0).pressed.emit()
	_menos(0).pressed.emit()
	assert_eq(_painel.composicao().quantidade(), 0)


func test_o_toque_de_verdade_no_mais_e_no_menos_nao_chega_na_carta() -> void:
	_montar()
	await wait_process_frames(2)
	await _clicar_em(_mais(0))
	await _clicar_em(_mais(0))
	assert_eq(_painel.multiplicador_da_carta(0), 3, "o toque no mais subiu o multiplicador")
	assert_eq(_painel.composicao().quantidade(), 0, "e não pôs unidade")
	await _clicar_em(_menos(0))
	assert_eq(_painel.multiplicador_da_carta(0), 2)
	assert_eq(_painel.composicao().quantidade(), 0)
	# O toque na carta, fora dos botões, põe: o multiplicador está em 2.
	var carta := _no("Carta0") as Control
	var ponto := Vector2(carta.get_global_rect().position.x + 150.0, carta.get_global_rect().end.y - 20.0)
	for pressionado in [true, false]:
		var evento := InputEventMouseButton.new()
		evento.button_index = MOUSE_BUTTON_LEFT
		evento.pressed = pressionado
		evento.position = ponto
		evento.global_position = ponto
		_vp.push_input(evento)
	await wait_process_frames(1)
	assert_eq(_painel.composicao().quantidade(), 2, "a carta pôs as duas")


func test_tocar_na_carta_poe_tantas_unidades_quanto_o_multiplicador() -> void:
	_montar()
	for _i in 2:
		_mais(1).pressed.emit()
	_tocar_carta(1)
	assert_eq(_painel.composicao().unidades, Fabrica.lista([_fichas[1], _fichas[1], _fichas[1]]))
	_tocar_carta(0)
	assert_eq(_painel.composicao().quantidade(), 4, "a carta 0 segue em ×1")


func test_com_poucos_lugares_livres_entram_so_os_que_cabem() -> void:
	_montar()
	_tocar_carta(1, 8, 100000)
	for _i in 2:
		_mais(1).pressed.emit()
	_tocar_carta(1, 1, 100000)
	assert_eq(_painel.composicao().quantidade(), 10, "×3 com 2 lugares livres põe 2")


func test_com_saldo_para_uma_so_entra_uma() -> void:
	_montar()
	for _i in 2:
		_mais(1).pressed.emit()
	# O arqueiro custa 50: com 60 de saldo, cabe um.
	_painel.atualizar(60, false, 0)
	assert_false(_no("Carta1").disabled)
	MontagemPelaTela.montar(_painel, [1])
	assert_eq(_painel.composicao().quantidade(), 1, "×3 com saldo para 1 põe 1")
	assert_true(_no("Carta1").disabled, "e agora nem uma cabe")
	assert_eq(_painel.motivo_da_carta(1), Composicao.SEM_SALDO)


func test_o_multiplicador_funciona_com_a_carta_desligada() -> void:
	_montar()
	_tocar_carta(1, 10, 100000)
	assert_true(_no("Carta1").disabled)
	_mais(1).pressed.emit()
	assert_eq(_painel.multiplicador_da_carta(1), 2)
	assert_false(_mais(1).disabled)


func test_o_multiplicador_fica_salvo_ao_fechar_trocar_de_aba_treinar_limpar_e_evoluir() -> void:
	_montar()
	_mais(0).pressed.emit()
	_mais(0).pressed.emit()
	_mais(2).pressed.emit()
	_painel.visible = false
	_painel.visible = true
	assert_eq(_painel.multiplicador_da_carta(0), 3, "fechar e abrir")
	_aba("AbaEvolucoes").pressed.emit()
	_aba("AbaTropas").pressed.emit()
	assert_eq(_painel.multiplicador_da_carta(0), 3, "mudar de aba")
	_tocar_carta(0)
	assert_eq(_painel.composicao().quantidade(), 3)
	_comprar()
	assert_eq(_compras.size(), 1)
	assert_eq(_painel.multiplicador_da_carta(0), 3, "treinar")
	_painel.limpar_montagem()
	assert_eq(_painel.multiplicador_da_carta(0), 3, "limpar (a tela limpa depois da compra)")
	_tocar_carta(2)
	_no("BotaoLimpar").pressed.emit()
	assert_eq(_painel.multiplicador_da_carta(2), 2, "o botão Limpar")
	var evoluida := _fichas[0].duplicate() as FichaUnidade
	evoluida.custo_comida = 84
	_painel.trocar_cartas(Fabrica.lista([evoluida, _fichas[1], _fichas[2]]))
	assert_eq(_painel.multiplicador_da_carta(0), 3, "evoluir a carta")
	assert_eq((_no("MultiplicadorDaCarta0") as Label).text, "×3")
	assert_eq(_painel.multiplicador_da_carta(1), 1)


func test_tirar_uma_unidade_do_slot_tira_so_ela_e_nao_mexe_no_multiplicador() -> void:
	_montar()
	for _i in 2:
		_mais(1).pressed.emit()
	_tocar_carta(1)
	_tirar(1)
	assert_eq(_painel.composicao().quantidade(), 2, "saiu só aquela unidade")
	assert_null(_painel.composicao().vagas()[1])
	assert_not_null(_painel.composicao().vagas()[0])
	assert_not_null(_painel.composicao().vagas()[2])
	assert_eq(_painel.multiplicador_da_carta(1), 3)


func test_uma_tela_nova_comeca_com_o_multiplicador_em_5() -> void:
	_montar()
	_mais(0).pressed.emit()
	_montar(1080, false)
	assert_eq(_painel.multiplicador_da_carta(0), 5)


## Os botões do multiplicador têm a área de toque da seta de evoluir e cabem na carta sem cobrir o resto.
## O centro da carta, onde o jogador toca, não cai em botão nenhum (o toque ali tem de pôr a unidade).
func test_o_centro_da_carta_nao_cai_em_botao_do_multiplicador_nem_da_seta() -> void:
	_montar()
	_painel.mostrar_evolucao_da_carta(0, 2, 200, Recusa.NENHUMA, _fichas[0])
	await wait_process_frames(2)
	for i in 3:
		var centro := (_no("Carta%d" % i) as Control).get_global_rect().get_center()
		for botao in [_menos(i), _mais(i), _no("SetaDaCarta%d" % i)]:
			assert_false((botao as Control).get_global_rect().has_point(centro), "%s no centro da carta %d" % [botao.name, i])


## Para o dedo (revisão do #280): cada botão do multiplicador tem pelo menos 64 x 56 px de área de toque.
func test_os_botoes_do_multiplicador_tem_64_por_56_de_area_de_toque() -> void:
	_montar()
	await wait_process_frames(2)
	for i in 3:
		for botao in [_menos(i), _mais(i)]:
			var caixa := (botao as Control).get_global_rect()
			assert_gte(caixa.size.x, 64.0, "largura de %s" % botao.name)
			assert_gte(caixa.size.y, 56.0, "altura de %s" % botao.name)


func test_o_multiplicador_cabe_na_carta_com_area_de_toque_e_nao_cobre_nada() -> void:
	_montar()
	_painel.mostrar_evolucao_da_carta(0, 2, 200, Recusa.NENHUMA, _fichas[0])
	await wait_process_frames(2)
	for i in 3:
		var carta := _no("Carta%d" % i) as Control
		var caixa := carta.get_global_rect()
		var partes: Array[Control] = [_menos(i), _no("MultiplicadorDaCarta%d" % i), _mais(i)]
		for parte in partes:
			assert_true(caixa.encloses(parte.get_global_rect()), "%s %s dentro da carta %d %s" % [parte.name, parte.get_global_rect(), i, caixa])
			assert_gte(parte.get_global_rect().size.y, EvolucaoDaCarta.TAMANHO_DA_SETA.y, "altura de %s" % parte.name)
		for botao in [_menos(i), _mais(i)]:
			assert_gte(botao.get_global_rect().size.x, 48.0, "largura de %s" % botao.name)
		# Em ordem, da esquerda para a direita, sem se cobrir.
		assert_lt(_menos(i).get_global_rect().end.x, partes[1].get_global_rect().position.x + 1.0)
		assert_lt(partes[1].get_global_rect().end.x, _mais(i).get_global_rect().position.x + 1.0)
		# Sem cobrir o resto da carta.
		var outros: Array[Control] = [_no("SetaDaCarta%d" % i), _no("DivisaDaCarta%d" % i)]
		for nome in ["EmblemaDaCarta", "ImagemDaCarta", "Nome", "Detalhe", "Vida", "Ataque", "Defesa"]:
			outros.append(carta.find_child(nome, true, false) as Control)
		for botao in partes:
			for outro in outros:
				if outro.name == "Nome" or outro.name == "Detalhe":
					# O texto ocupa só o que escreve, não a largura toda do rótulo.
					var texto := Rect2(outro.get_global_rect().position, Vector2((outro as Label).get_minimum_size().x, outro.size.y))
					assert_false(texto.intersects(botao.get_global_rect()), "%s cobre %s da carta %d" % [botao.name, outro.name, i])
				elif outro.visible:
					assert_false(outro.get_global_rect().intersects(botao.get_global_rect()), "%s %s cobre %s %s da carta %d" % [botao.name, botao.get_global_rect(), outro.name, outro.get_global_rect(), i])


func test_o_painel_nao_muda_de_altura_com_o_multiplicador() -> void:
	_montar()
	await wait_process_frames(2)
	var antes := _painel.get_global_rect().size.y
	for _i in 9:
		_mais(0).pressed.emit()
	await wait_process_frames(2)
	assert_eq(_painel.get_global_rect().size.y, antes)
	assert_eq(_no("Carta0").get_global_rect().size.y, float(PainelDoCastelo.ALTURA_DA_CARTA))


## A vantagem entre tropas na carta (pedido do John em 26/12/2026; GDD §7.5): quem ela vence e de quem perde, ao lado do
## retrato, sem cobri-lo e sem pegar o toque.
func test_a_carta_diz_quem_a_tropa_vence_e_de_quem_perde() -> void:
	var painel := PainelDoCastelo.new()
	add_child_autofree(painel)
	var fichas: Array[FichaUnidade] = [Fabrica.infantaria(), Fabrica.arqueiro(), Fabrica.cavalaria()]
	painel.montar(fichas)
	painel.size.x = 990.0
	await wait_process_frames(2)
	for i in fichas.size():
		var coluna: Control = painel._imagens_das_cartas[i].get_node("VantagemDaCarta")
		var linha := fichas[i].linha
		var nomes := coluna.get_children().map(func(no: Node) -> String: return no.text if no is Label else str(no.name))
		assert_eq(nomes, ["Vence", "Vence%d" % Vantagem.vence(linha), "Perde", "Perde%d" % Vantagem.perde_de(linha)])
		assert_eq((coluna.get_child(1) as IconeDaCarta).forma, PainelDoCastelo.EMBLEMAS[Vantagem.vence(linha)])
		assert_eq((coluna.get_child(3) as IconeDaCarta).forma, PainelDoCastelo.EMBLEMAS[Vantagem.perde_de(linha)])
		var imagem := painel._imagens_das_cartas[i].get_global_rect()
		var retrato := Rect2(imagem.get_center() - Vector2(64, 64), Vector2(128, 128))
		assert_false(coluna.get_global_rect().intersects(retrato), "não cobre o retrato")
		assert_eq(coluna.mouse_filter, Control.MOUSE_FILTER_IGNORE)
