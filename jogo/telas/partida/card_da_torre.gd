class_name CardDaTorre
extends PanelContainer
## O card da torre (GDD §9 e §13): construir num ponto vazio ou evoluir uma torre, com o que ela
## tem ou ganha e o custo. Não conhece a partida: recebe os textos e o que dá para comprar e avisa
## o que o jogador quer por sinais. Os tamanhos seguem o painel do castelo, e a altura é a mesma
## em todo estado (o texto reserva as três linhas e o motivo divide a linha do título), para o card não
## pular quando o botão liga ou desliga.

## Construir ou evoluir, conforme o que o card está mostrando.
signal comprar
signal fechar
## O jogador tocou no tipo de torre `indice` da escolha do ponto vazio (#275).
signal escolher_tipo(indice: int)

const MARGEM_LATERAL := PecasDePainel.MARGEM_LATERAL
const MARGEM_DE_BAIXO := PecasDePainel.MARGEM_DE_BAIXO
const MARGEM := 24
const SEPARACAO := 8
const TAMANHO_DO_TITULO := 40
const TAMANHO_DO_TEXTO := 30
const TAMANHO_DO_BOTAO := 30
const ALTURA_DO_BOTAO := 120
## A moeda à direita do preço (pedido do John em 21/12/2026).
const LADO_DA_MOEDA := 40
const LARGURA_DO_FECHAR := 220
const LINHAS_RESERVADAS := 3
const FUNDO_ALFA := 0.9
const COR_DO_MOTIVO := Color(1, 0.75, 0.45)
## O tipo de torre escolhido no ponto vazio (#275).
const COR_DO_TIPO_ESCOLHIDO := Color(0.85, 0.66, 0.25)
const COR_DA_LETRA_DO_TIPO_ESCOLHIDO := Color(0.12, 0.08, 0.04)
## A escolha lado a lado (pedido do John em 20/12/2026): cartas altas, com a arte em cima e o nome e o
## preço embaixo, e a faixa do tipo e as barras logo abaixo delas.
const ALTURA_DA_CARTA := 190
const LADO_DA_ARTE := 96
const TAMANHO_DA_CARTA := 28
const TEXTO_DA_EM_BREVE := "Mais torres\nEm breve"
const ARTE_DO_CADEADO := "res://arte/painel/icone_cadeado.png"
const TAMANHO_DOS_DETALHES := 28
const ALTURA_DA_BARRA := 14
const COR_DA_FAIXA := Color(0.32, 0.22, 0.1)
const COR_DA_LETRA_DA_FAIXA := Color(1, 0.86, 0.55)
const COR_DO_FUNDO_DA_BARRA := Color(1, 1, 1, 0.15)
const COR_DA_BARRA := Color(0.96, 0.77, 0.26)


## Uma barra de 0 a 1 (ataque, alcance, ritmo), em relação aos tipos da fase.
class BarraDoTipo extends Control:
	var fracao := 0.0:
		set(valor):
			valor = clampf(valor, 0.0, 1.0)
			if valor != fracao:
				fracao = valor
				queue_redraw()

	func _draw() -> void:
		var raio := size.y / 2.0
		_pilula(Rect2(Vector2.ZERO, size), COR_DO_FUNDO_DA_BARRA, raio)
		if fracao > 0.0:
			_pilula(Rect2(Vector2.ZERO, Vector2(maxf(size.x * fracao, size.y), size.y)), COR_DA_BARRA, raio)

	func _pilula(rect: Rect2, cor: Color, raio: float) -> void:
		var caixa := StyleBoxFlat.new()
		caixa.bg_color = cor
		caixa.set_corner_radius_all(int(raio))
		draw_style_box(caixa, rect)

var _titulo: Label
var _texto: Label
var _motivo: Label
var _comprar: Button
## A escolha do tipo de torre no ponto vazio (#275): um botão por tipo, criado na primeira vez.
var _escolha: HBoxContainer
var _tipos: Array[Button] = []
var _dono_dos_nomes: Node
var _em_breve: Button
## A faixa do tipo e as três barras, embaixo das cartas.
var _detalhes: VBoxContainer
var _etiqueta: Label
var _rotulos_das_barras: Array[Label] = []
var _barras: Array[BarraDoTipo] = []


## Cria os nós; `dono` é a tela, para os nomes únicos (`%BotaoComprarTorre` etc.) valerem nela;
## sem dono, valem no próprio card. Chamar já dentro da árvore.
func montar(dono: Node = null) -> void:
	var raiz := dono if dono != null else self
	name = "CardDaTorre"
	unique_name_in_owner = true
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	PecasDePainel.ancorar_embaixo(self)
	PecasDePainel.fundo_translucido(self, FUNDO_ALFA)
	var margem := PecasDePainel.margem(MARGEM, self)
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", SEPARACAO)
	margem.add_child(coluna)

	# O motivo divide a linha do título, à direita: não ocupa uma linha só dele e a altura não muda
	# quando ele aparece. O card baixo deixa o campo à vista (e fora dos sinalizadores em 1440).
	# A escolha do tipo (#275) fica no alto; só aparece nas fases com mais de um tipo de torre.
	_dono_dos_nomes = raiz
	_escolha = HBoxContainer.new()
	_escolha.name = "EscolhaDaTorre"
	_escolha.unique_name_in_owner = true
	_escolha.add_theme_constant_override("separation", 16)
	_escolha.visible = false
	coluna.add_child(_escolha)
	_escolha.owner = raiz
	_em_breve = _carta("BotaoTipoEmBreve", raiz)
	_em_breve.text = TEXTO_DA_EM_BREVE
	_em_breve.icon = load(ARTE_DO_CADEADO)
	_em_breve.disabled = true
	var cabecalho := HBoxContainer.new()
	coluna.add_child(cabecalho)
	_titulo = _rotulo("TituloDoCard", TAMANHO_DO_TITULO, cabecalho, raiz)
	_titulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_motivo = _rotulo("MotivoDoCard", TAMANHO_DO_TEXTO, cabecalho, raiz)
	_motivo.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_motivo.add_theme_color_override("font_color", COR_DO_MOTIVO)
	_montar_detalhes(coluna, raiz)
	_texto = _rotulo("TextoDoCard", TAMANHO_DO_TEXTO, coluna, raiz)
	_texto.custom_minimum_size.y = _altura_de_linhas(_texto, LINHAS_RESERVADAS)
	# O propósito da torre (#284) é uma frase longa: quebra a linha em vez de alargar o card.
	_texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 16)
	# Sem o botão de comprar, o de fechar fica no canto, onde estava.
	linha.alignment = BoxContainer.ALIGNMENT_END
	coluna.add_child(linha)
	_comprar = _botao("BotaoComprarTorre", linha, raiz)
	IconeDaMoeda.no_botao(_comprar, IconeDaMoeda.Moeda.OURO, LADO_DA_MOEDA)
	_comprar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_comprar.pressed.connect(comprar.emit)
	var botao_fechar := _botao("BotaoFecharCard", linha, raiz)
	botao_fechar.text = "Fechar"
	botao_fechar.custom_minimum_size.x = LARGURA_DO_FECHAR
	botao_fechar.pressed.connect(fechar.emit)
	if dono != null:
		owner = dono


## `titulo`: "Construir torre", "Evoluir torre" ou "Torre no nível máximo". `linhas`: o que a torre
## tem ou ganha, uma por linha. `custo`: Ouro, ou -1 se não há o que comprar (o botão some).
## `pode_comprar`: se o saldo cobre (e a era permite); `motivo` diz por que não, quando não.
## O verbo do botão é a primeira palavra do título; no construir, "Selecionar" (pedido do John em 20/12/2026).
func mostrar(titulo: String, linhas: PackedStringArray, custo: int, pode_comprar: bool, motivo: String = "") -> void:
	visible = true
	PecasDePainel.atribuir(_titulo, titulo)
	PecasDePainel.atribuir(_texto, "\n".join(linhas))
	PecasDePainel.atribuir(_motivo, "" if pode_comprar else motivo)
	_comprar.visible = custo >= 0
	if custo >= 0:
		var verbo := titulo.get_slice(" ", 0)
		if verbo == "Construir":
			verbo = "Selecionar"
		PecasDePainel.atribuir(_comprar, "%s · %d de Ouro" % [verbo, custo])
	_comprar.disabled = not pode_comprar


## A escolha do tipo de torre (#275): uma carta por nome em `nomes` ("Catapulta\n450 de Ouro"), com
## a arte de `artes` no mesmo índice (se houver) e a de índice `escolhido` acesa, e no fim a carta
## "Mais torres · Em breve", trancada. `escolhido` -1 (a torre já construída) deixa a linha invisível
## e sem resposta ao toque, mas guardando o lugar, para o card não mudar de altura. Sem nomes, a linha
## some.
func mostrar_tipos(nomes: PackedStringArray, escolhido: int, artes: Array = []) -> void:
	_escolha.visible = not nomes.is_empty()
	if nomes.is_empty():
		return
	while _tipos.size() < nomes.size():
		var indice := _tipos.size()
		var carta := _carta("BotaoTipoDaTorre%d" % indice, _dono_dos_nomes)
		carta.toggle_mode = true
		_acender_quando_escolhido(carta)
		carta.pressed.connect(func() -> void: escolher_tipo.emit(indice))
		_tipos.append(carta)
	_escolha.move_child(_em_breve, -1)
	for i in _tipos.size():
		var carta := _tipos[i]
		carta.visible = i < nomes.size()
		if i < nomes.size():
			PecasDePainel.atribuir(carta, nomes[i])
			var arte: Texture2D = artes[i] if i < artes.size() else null
			if carta.icon != arte:
				carta.icon = arte
		carta.set_pressed_no_signal(i == escolhido)
		carta.disabled = escolhido < 0
	var alfa := 0.0 if escolhido < 0 else 1.0
	if _escolha.modulate.a != alfa:
		_escolha.modulate.a = alfa
	_escolha.mouse_filter = Control.MOUSE_FILTER_IGNORE if escolhido < 0 else Control.MOUSE_FILTER_PASS


## A faixa do tipo ("ALVO ÚNICO · LONGE") e as três barras, cada uma `[rótulo, fração de 0 a 1]`.
## Faixa vazia (a torre já construída) deixa tudo invisível, mas guardando o lugar.
func mostrar_detalhes(etiqueta: String, barras: Array) -> void:
	var alfa := 0.0 if etiqueta.is_empty() else 1.0
	if _detalhes.modulate.a != alfa:
		_detalhes.modulate.a = alfa
	PecasDePainel.atribuir(_etiqueta, etiqueta)
	for i in _barras.size():
		var barra: Array = barras[i] if i < barras.size() else ["", 0.0]
		PecasDePainel.atribuir(_rotulos_das_barras[i], barra[0])
		_barras[i].fracao = barra[1]


## Uma carta da escolha: alta, a arte em cima e o texto em duas linhas embaixo, todas da mesma largura.
func _carta(nome: String, dono: Node) -> Button:
	var carta := PecasDePainel.botao(nome, "", ALTURA_DA_CARTA, TAMANHO_DA_CARTA, _escolha, dono)
	carta.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	carta.size_flags_stretch_ratio = 1.0
	carta.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	carta.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	carta.expand_icon = true
	carta.add_theme_constant_override("icon_max_width", LADO_DA_ARTE)
	carta.clip_text = true
	return carta


func _montar_detalhes(coluna: VBoxContainer, raiz: Node) -> void:
	_detalhes = VBoxContainer.new()
	_detalhes.name = "DetalhesDoTipo"
	_detalhes.unique_name_in_owner = true
	_detalhes.add_theme_constant_override("separation", SEPARACAO)
	_detalhes.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coluna.add_child(_detalhes)
	_detalhes.owner = raiz
	var linha_da_faixa := HBoxContainer.new()
	_detalhes.add_child(linha_da_faixa)
	_etiqueta = _rotulo("EtiquetaDoTipo", TAMANHO_DOS_DETALHES, linha_da_faixa, raiz)
	var faixa := StyleBoxFlat.new()
	faixa.bg_color = COR_DA_FAIXA
	faixa.set_corner_radius_all(10)
	faixa.content_margin_left = 16
	faixa.content_margin_right = 16
	faixa.content_margin_top = 2
	faixa.content_margin_bottom = 2
	_etiqueta.add_theme_stylebox_override("normal", faixa)
	_etiqueta.add_theme_color_override("font_color", COR_DA_LETRA_DA_FAIXA)
	var linha_das_barras := HBoxContainer.new()
	linha_das_barras.add_theme_constant_override("separation", 24)
	_detalhes.add_child(linha_das_barras)
	for i in 3:
		var coluna_da_barra := VBoxContainer.new()
		coluna_da_barra.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		coluna_da_barra.add_theme_constant_override("separation", 4)
		linha_das_barras.add_child(coluna_da_barra)
		var rotulo := _rotulo("RotuloDaBarra%d" % i, TAMANHO_DOS_DETALHES, coluna_da_barra, raiz)
		rotulo.clip_text = true
		_rotulos_das_barras.append(rotulo)
		var barra := BarraDoTipo.new()
		barra.name = "BarraDoTipo%d" % i
		barra.unique_name_in_owner = true
		barra.custom_minimum_size.y = ALTURA_DA_BARRA
		coluna_da_barra.add_child(barra)
		barra.owner = raiz
		_barras.append(barra)
	_detalhes.modulate.a = 0.0


## O tipo escolhido fica com o fundo dourado e a letra escura, para não se confundir com o outro.
func _acender_quando_escolhido(botao: Button) -> void:
	var aceso: StyleBox = botao.get_theme_stylebox(&"pressed").duplicate()
	if aceso is StyleBoxFlat:
		(aceso as StyleBoxFlat).bg_color = COR_DO_TIPO_ESCOLHIDO
	for estado in [&"pressed", &"hover_pressed"]:
		botao.add_theme_stylebox_override(estado, aceso)
	for cor in [&"font_pressed_color", &"font_hover_pressed_color"]:
		botao.add_theme_color_override(cor, COR_DA_LETRA_DO_TIPO_ESCOLHIDO)


## A altura exata de `quantas` linhas na fonte do rótulo.
func _altura_de_linhas(rotulo: Label, quantas: int) -> float:
	rotulo.text = "A" + "\nA".repeat(quantas - 1)
	var altura := rotulo.get_minimum_size().y
	rotulo.text = ""
	return altura


func _rotulo(nome: String, tamanho: int, pai: Control, dono: Node) -> Label:
	return PecasDePainel.rotulo(nome, tamanho, pai, dono)


func _botao(nome: String, pai: Control, dono: Node) -> Button:
	return PecasDePainel.botao(nome, "", ALTURA_DO_BOTAO, TAMANHO_DO_BOTAO, pai, dono)
