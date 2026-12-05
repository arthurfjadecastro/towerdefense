class_name MenuDePausa
extends Control
## O menu de pausa (GDD §3.2: "um menu cobre o mapa, sem comandos"): fundo opaco em tela cheia,
## `Continuar` e `Desistir`. Desistir pede confirmação, porque conta como derrota. Só mostra e
## avisa: quem pausa, retoma e desiste é a ligação das pausas.

signal continuar
## Só depois de confirmado.
signal desistir

const FUNDO := Color(0.08, 0.08, 0.09)
const TAMANHO_DO_TITULO := 72
const TAMANHO_DO_TEXTO := 40
const TAMANHO_DO_BOTAO := 40
const ALTURA_DO_BOTAO := 140
const LARGURA_DO_BOTAO := 560
const SEPARACAO := 32
const MARGEM := 48

var _opcoes: VBoxContainer
var _confirmacao: VBoxContainer


## Cria os nós; `dono` é a tela, para os nomes únicos (`%MenuDePausa` etc.) valerem nela.
## Chamar depois de pôr o menu na árvore, dentro da tela.
func montar(dono: Node) -> void:
	name = "MenuDePausa"
	unique_name_in_owner = true
	owner = dono
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# Engole todo toque: nada chega ao mapa nem aos botões que ficam por trás.
	mouse_filter = Control.MOUSE_FILTER_STOP
	var fundo := ColorRect.new()
	fundo.name = "FundoDoMenu"
	fundo.unique_name_in_owner = true
	fundo.color = FUNDO
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fundo)
	fundo.owner = dono
	var centro := CenterContainer.new()
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(centro)
	var margem := MarginContainer.new()
	for lado in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		margem.add_theme_constant_override(lado, MARGEM)
	margem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	centro.add_child(margem)
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", SEPARACAO)
	coluna.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margem.add_child(coluna)
	var titulo := _rotulo("TituloDoMenu", "Pausa", TAMANHO_DO_TITULO, coluna, dono)
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	_opcoes = _bloco(coluna)
	_botao("BotaoContinuar", "Continuar", _opcoes, dono).pressed.connect(continuar.emit)
	_botao("BotaoDesistir", "Desistir", _opcoes, dono).pressed.connect(_pedir_a_confirmacao)

	_confirmacao = _bloco(coluna)
	var pergunta := _rotulo("TextoDaConfirmacao", "Desistir conta como derrota. Sair da fase?",
			TAMANHO_DO_TEXTO, _confirmacao, dono)
	pergunta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pergunta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pergunta.custom_minimum_size.x = LARGURA_DO_BOTAO
	_botao("BotaoConfirmarDesistir", "Sim, desistir", _confirmacao, dono).pressed.connect(desistir.emit)
	_botao("BotaoCancelarDesistir", "Não, voltar", _confirmacao, dono).pressed.connect(_mostrar_as_opcoes)
	_mostrar_as_opcoes()


## Abre sempre nas opções, nunca na confirmação.
func abrir() -> void:
	_mostrar_as_opcoes()
	visible = true


func fechar() -> void:
	visible = false


func _pedir_a_confirmacao() -> void:
	_opcoes.visible = false
	_confirmacao.visible = true


func _mostrar_as_opcoes() -> void:
	_opcoes.visible = true
	_confirmacao.visible = false


func _bloco(pai: Control) -> VBoxContainer:
	var bloco := VBoxContainer.new()
	bloco.add_theme_constant_override("separation", SEPARACAO)
	bloco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pai.add_child(bloco)
	return bloco


func _rotulo(nome: String, texto: String, tamanho: int, pai: Control, dono: Node) -> Label:
	var rotulo := Label.new()
	rotulo.name = nome
	rotulo.unique_name_in_owner = true
	rotulo.text = texto
	rotulo.add_theme_font_size_override("font_size", tamanho)
	pai.add_child(rotulo)
	rotulo.owner = dono
	return rotulo


func _botao(nome: String, texto: String, pai: Control, dono: Node) -> Button:
	var botao := Button.new()
	botao.name = nome
	botao.unique_name_in_owner = true
	botao.text = texto
	botao.custom_minimum_size = Vector2(LARGURA_DO_BOTAO, ALTURA_DO_BOTAO)
	botao.add_theme_font_size_override("font_size", TAMANHO_DO_BOTAO)
	pai.add_child(botao)
	botao.owner = dono
	return botao
