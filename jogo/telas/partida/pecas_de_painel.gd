class_name PecasDePainel
extends RefCounted
## O que os painéis da partida (castelo, onda, card da torre, faixas) repetiam: rótulo, botão,
## margem, fundo translúcido e a âncora de baixo. Só funções estáticas.

## Os painéis de baixo ficam a esta distância das laterais e da base (o mapa passa por baixo deles e
## vai até a borda, #199).
const MARGEM_LATERAL := 40
const MARGEM_DE_BAIXO := 96


## Só mexe no nó quando o texto muda: trocar texto igual refaz o desenho à toa.
static func atribuir(no: Control, texto: String) -> void:
	if no.text != texto:
		no.text = texto


static func rotulo(nome: String, tamanho: int, pai: Control, dono: Node) -> Label:
	var rotulo_novo := Label.new()
	rotulo_novo.name = nome
	rotulo_novo.unique_name_in_owner = true
	rotulo_novo.add_theme_font_size_override("font_size", tamanho)
	pai.add_child(rotulo_novo)
	rotulo_novo.owner = dono
	return rotulo_novo


## `altura` e `tamanho_da_fonte` são do painel que pede; o resto (expandir, quebrar linha) fica
## com quem usa.
static func botao(nome: String, texto: String, altura: int, tamanho_da_fonte: int, pai: Control,
		dono: Node) -> Button:
	var botao_novo := Button.new()
	botao_novo.name = nome
	botao_novo.unique_name_in_owner = true
	botao_novo.text = texto
	botao_novo.custom_minimum_size.y = altura
	botao_novo.add_theme_font_size_override("font_size", tamanho_da_fonte)
	pai.add_child(botao_novo)
	botao_novo.owner = dono
	return botao_novo


## Um `MarginContainer` com a mesma margem nos quatro lados, já filho de `pai`.
static func margem(pixels: int, pai: Node) -> MarginContainer:
	var conteiner := MarginContainer.new()
	for lado in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		conteiner.add_theme_constant_override(lado, pixels)
	pai.add_child(conteiner)
	return conteiner


## O fundo do tema com a transparência pedida; `sem_margem_propria` zera a margem de dentro do
## estilo (quem usa tem o seu `MarginContainer`).
static func fundo_translucido(painel: PanelContainer, alfa: float, sem_margem_propria := false) -> void:
	var fundo: StyleBox = painel.get_theme_stylebox("panel", "PanelContainer").duplicate()
	if fundo is StyleBoxFlat:
		fundo.bg_color.a = alfa
		if sem_margem_propria:
			fundo.content_margin_left = 0
			fundo.content_margin_right = 0
			fundo.content_margin_top = 0
			fundo.content_margin_bottom = 0
	painel.add_theme_stylebox_override("panel", fundo)


## Troca a margem de dentro do botão, dos dois lados do texto, em todos os estados: o tema põe 32 px,
## e um texto como `Continuar` não caberia num botão de 180.
static func estreitar_a_margem_do_texto(botao: Button, pixels: int) -> void:
	for estado in [&"normal", &"hover", &"pressed", &"disabled", &"focus"]:
		var caixa: StyleBox = botao.get_theme_stylebox(estado).duplicate()
		caixa.content_margin_left = pixels
		caixa.content_margin_right = pixels
		botao.add_theme_stylebox_override(estado, caixa)


## Largo, colado na base (acima da margem de baixo), crescendo para cima.
static func ancorar_embaixo(painel: Control) -> void:
	painel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	painel.offset_left = MARGEM_LATERAL
	painel.offset_right = -MARGEM_LATERAL
	painel.offset_bottom = -MARGEM_DE_BAIXO
	painel.offset_top = -MARGEM_DE_BAIXO
	painel.grow_vertical = Control.GROW_DIRECTION_BEGIN
