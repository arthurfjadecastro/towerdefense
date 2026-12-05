class_name FaixaDoModo
extends PanelContainer
## A faixa que explica o modo em que a tela está e deixa sair dele, no mesmo lugar do painel
## da onda. Só mostra e avisa: quem muda o modo é a tela.

signal cancelar_pedido

const MARGEM_LATERAL := 40
const MARGEM_DE_BAIXO := 96
const MARGEM_INTERNA := 16
const TAMANHO_DO_TEXTO := 32
const ALTURA_DO_BOTAO := 120
const LARGURA_DO_BOTAO := 240


## Cria os nós; `dono` é a tela, para os nomes únicos (`%FaixaDoModo` etc.) valerem nela.
## Chamar depois de pôr a faixa na árvore, dentro da tela.
func montar(dono: Node, texto: String) -> void:
	name = "FaixaDoModo"
	unique_name_in_owner = true
	owner = dono
	visible = false
	set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	offset_left = MARGEM_LATERAL
	offset_right = -MARGEM_LATERAL
	offset_bottom = -MARGEM_DE_BAIXO
	offset_top = -MARGEM_DE_BAIXO
	grow_vertical = Control.GROW_DIRECTION_BEGIN
	var margem := MarginContainer.new()
	for lado in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		margem.add_theme_constant_override(lado, MARGEM_INTERNA)
	add_child(margem)
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", MARGEM_INTERNA)
	margem.add_child(linha)
	var rotulo := Label.new()
	rotulo.name = "TextoDoModo"
	rotulo.unique_name_in_owner = true
	rotulo.text = texto
	rotulo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rotulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rotulo.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	rotulo.add_theme_font_size_override("font_size", TAMANHO_DO_TEXTO)
	linha.add_child(rotulo)
	rotulo.owner = dono
	var cancelar := Button.new()
	cancelar.name = "BotaoCancelarModo"
	cancelar.unique_name_in_owner = true
	cancelar.text = "Cancelar"
	cancelar.custom_minimum_size = Vector2(LARGURA_DO_BOTAO, ALTURA_DO_BOTAO)
	cancelar.add_theme_font_size_override("font_size", TAMANHO_DO_TEXTO)
	cancelar.pressed.connect(cancelar_pedido.emit)
	linha.add_child(cancelar)
	cancelar.owner = dono
