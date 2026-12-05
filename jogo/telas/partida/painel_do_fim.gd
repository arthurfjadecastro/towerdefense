class_name PainelDoFim
extends CenterContainer
## O painel do fim da partida (GDD §13): "Vitória" ou "Derrota" e o botão de voltar, no centro da
## tela. Só mostra e avisa: quem decide que a partida acabou é a tela.

signal voltar

const MARGEM := 48
const TAMANHO_DO_TEXTO := 96
const ALTURA_DO_BOTAO := 140
const LARGURA_DO_BOTAO := 480

var _painel: PanelContainer
var _texto: Label


## Cria os nós; `dono` é a tela, para os nomes únicos (`%PainelFim` etc.) valerem nela.
## Chamar depois de pôr o painel na árvore, dentro da tela.
func montar(dono: Node) -> void:
	name = "CentroDoFim"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_painel = PanelContainer.new()
	_painel.name = "PainelFim"
	_painel.unique_name_in_owner = true
	_painel.visible = false
	add_child(_painel)
	_painel.owner = dono
	var margem := MarginContainer.new()
	for lado in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		margem.add_theme_constant_override(lado, MARGEM)
	_painel.add_child(margem)
	var conteudo := VBoxContainer.new()
	conteudo.add_theme_constant_override("separation", MARGEM)
	margem.add_child(conteudo)
	_texto = Label.new()
	_texto.name = "TextoFim"
	_texto.unique_name_in_owner = true
	_texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_texto.add_theme_font_size_override("font_size", TAMANHO_DO_TEXTO)
	conteudo.add_child(_texto)
	_texto.owner = dono
	var botao := Button.new()
	botao.name = "BotaoVoltarFim"
	botao.unique_name_in_owner = true
	botao.text = "Voltar"
	botao.custom_minimum_size = Vector2(LARGURA_DO_BOTAO, ALTURA_DO_BOTAO)
	botao.pressed.connect(voltar.emit)
	conteudo.add_child(botao)
	botao.owner = dono


func mostrar(texto: String) -> void:
	_texto.text = texto
	_painel.visible = true
