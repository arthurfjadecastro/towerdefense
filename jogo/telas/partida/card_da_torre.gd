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

const MARGEM_LATERAL := 40
const MARGEM_DE_BAIXO := 96
const MARGEM := 24
const SEPARACAO := 8
const TAMANHO_DO_TITULO := 40
const TAMANHO_DO_TEXTO := 30
const TAMANHO_DO_BOTAO := 30
const ALTURA_DO_BOTAO := 120
const LARGURA_DO_FECHAR := 220
const LINHAS_RESERVADAS := 3
const FUNDO_ALFA := 0.9
const COR_DO_MOTIVO := Color(1, 0.75, 0.45)

var _titulo: Label
var _texto: Label
var _motivo: Label
var _comprar: Button


## Cria os nós; `dono` é a tela, para os nomes únicos (`%BotaoComprarTorre` etc.) valerem nela;
## sem dono, valem no próprio card. Chamar já dentro da árvore.
func montar(dono: Node = null) -> void:
	var raiz := dono if dono != null else self
	name = "CardDaTorre"
	unique_name_in_owner = true
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	offset_left = MARGEM_LATERAL
	offset_right = -MARGEM_LATERAL
	offset_bottom = -MARGEM_DE_BAIXO
	offset_top = -MARGEM_DE_BAIXO
	grow_vertical = Control.GROW_DIRECTION_BEGIN
	var fundo: StyleBox = get_theme_stylebox("panel", "PanelContainer").duplicate()
	if fundo is StyleBoxFlat:
		fundo.bg_color.a = FUNDO_ALFA
	add_theme_stylebox_override("panel", fundo)
	var margem := MarginContainer.new()
	for lado in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		margem.add_theme_constant_override(lado, MARGEM)
	add_child(margem)
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", SEPARACAO)
	margem.add_child(coluna)

	# O motivo divide a linha do título, à direita: não ocupa uma linha só dele e a altura não muda
	# quando ele aparece. O card baixo deixa o campo à vista (e fora dos sinalizadores em 1440).
	var cabecalho := HBoxContainer.new()
	coluna.add_child(cabecalho)
	_titulo = _rotulo("TituloDoCard", TAMANHO_DO_TITULO, cabecalho, raiz)
	_titulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_motivo = _rotulo("MotivoDoCard", TAMANHO_DO_TEXTO, cabecalho, raiz)
	_motivo.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_motivo.add_theme_color_override("font_color", COR_DO_MOTIVO)
	_texto = _rotulo("TextoDoCard", TAMANHO_DO_TEXTO, coluna, raiz)
	_texto.custom_minimum_size.y = _altura_de_linhas(_texto, LINHAS_RESERVADAS)

	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 16)
	# Sem o botão de comprar, o de fechar fica no canto, onde estava.
	linha.alignment = BoxContainer.ALIGNMENT_END
	coluna.add_child(linha)
	_comprar = _botao("BotaoComprarTorre", linha, raiz)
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
## O verbo do botão é a primeira palavra do título.
func mostrar(titulo: String, linhas: PackedStringArray, custo: int, pode_comprar: bool, motivo: String = "") -> void:
	visible = true
	_atribuir(_titulo, titulo)
	_atribuir(_texto, "\n".join(linhas))
	_atribuir(_motivo, "" if pode_comprar else motivo)
	_comprar.visible = custo >= 0
	if custo >= 0:
		_atribuir(_comprar, "%s (%d de Ouro)" % [titulo.get_slice(" ", 0), custo])
	_comprar.disabled = not pode_comprar


## Só mexe no nó quando o texto muda: trocar texto igual refaz o desenho à toa.
func _atribuir(no: Control, texto: String) -> void:
	if no.text != texto:
		no.text = texto


## A altura exata de `quantas` linhas na fonte do rótulo.
func _altura_de_linhas(rotulo: Label, quantas: int) -> float:
	rotulo.text = "A" + "\nA".repeat(quantas - 1)
	var altura := rotulo.get_minimum_size().y
	rotulo.text = ""
	return altura


func _rotulo(nome: String, tamanho: int, pai: Control, dono: Node) -> Label:
	var rotulo := Label.new()
	rotulo.name = nome
	rotulo.unique_name_in_owner = true
	rotulo.add_theme_font_size_override("font_size", tamanho)
	pai.add_child(rotulo)
	rotulo.owner = dono
	return rotulo


func _botao(nome: String, pai: Control, dono: Node) -> Button:
	var botao := Button.new()
	botao.name = nome
	botao.unique_name_in_owner = true
	botao.custom_minimum_size.y = ALTURA_DO_BOTAO
	botao.add_theme_font_size_override("font_size", TAMANHO_DO_BOTAO)
	pai.add_child(botao)
	botao.owner = dono
	return botao
