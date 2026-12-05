class_name PainelDaOnda
extends PanelContainer
## O painel da próxima onda (GDD §3.1): título, o que vem por rota, o botão de começar ou
## antecipar e o de fechar. Só mostra e avisa; quem manda comando é a tela.

signal acao_pedida
signal fechar_pedido

const TAMANHO_DO_TITULO := 44
const TAMANHO_DO_TEXTO := 32
const TAMANHO_DO_BOTAO := 32
const ALTURA_DO_BOTAO := 120
const LARGURA_DO_FECHAR := 220
const MARGEM := 24
const FUNDO_ALFA := 0.82

var _titulo: Label
var _texto: Label
var _botao: Button


## Cria os nós; `dono` é a tela, para os nomes únicos (`%PainelDaOnda` etc.) valerem nela.
func montar(dono: Node) -> void:
	name = "PainelDaOnda"
	unique_name_in_owner = true
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	# Um pouco translúcido, para o castelo não sumir por trás do painel.
	var fundo: StyleBox = get_theme_stylebox("panel", "PanelContainer").duplicate()
	if fundo is StyleBoxFlat:
		fundo.bg_color.a = FUNDO_ALFA
	add_theme_stylebox_override("panel", fundo)
	var margem := MarginContainer.new()
	for lado in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		margem.add_theme_constant_override(lado, MARGEM)
	add_child(margem)
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 8)
	margem.add_child(coluna)

	_titulo = _rotulo("TituloDaOnda", TAMANHO_DO_TITULO, coluna, dono)
	_texto = _rotulo("TextoDaOnda", TAMANHO_DO_TEXTO, coluna, dono)
	_texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 16)
	coluna.add_child(linha)
	_botao = _botao_de("BotaoDaOnda", linha, dono)
	_botao.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_botao.pressed.connect(acao_pedida.emit)
	var fechar := _botao_de("BotaoFecharOnda", linha, dono)
	fechar.text = "Fechar"
	fechar.custom_minimum_size.x = LARGURA_DO_FECHAR
	fechar.pressed.connect(fechar_pedido.emit)
	owner = dono


func mostrar_onda(titulo: String, texto: String, rotulo_do_botao: String) -> void:
	_atribuir(_titulo, titulo)
	_atribuir(_texto, texto)
	_atribuir(_botao, rotulo_do_botao)


## Só mexe no nó quando o texto muda: trocar texto igual refaz o desenho à toa.
func _atribuir(no: Control, texto: String) -> void:
	if no.text != texto:
		no.text = texto


func _rotulo(nome: String, tamanho: int, pai: Control, dono: Node) -> Label:
	var rotulo := Label.new()
	rotulo.name = nome
	rotulo.unique_name_in_owner = true
	rotulo.add_theme_font_size_override("font_size", tamanho)
	pai.add_child(rotulo)
	rotulo.owner = dono
	return rotulo


func _botao_de(nome: String, pai: Control, dono: Node) -> Button:
	var botao := Button.new()
	botao.name = nome
	botao.unique_name_in_owner = true
	botao.custom_minimum_size.y = ALTURA_DO_BOTAO
	botao.add_theme_font_size_override("font_size", TAMANHO_DO_BOTAO)
	pai.add_child(botao)
	botao.owner = dono
	return botao
