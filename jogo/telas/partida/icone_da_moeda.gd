class_name IconeDaMoeda
extends RefCounted
## Os ícones das moedas (pedido do John em 21/12/2026): ao lado de todo preço de compra ou de evolução, e dos
## contadores do topo, a moeda para o Ouro e a comida para a Comida, para se ver de relance com o que se
## paga. As artes são as do painel (`icone_ouro.png` e `icone_comida.png`, 32 por 32); a carne da #303
## entra no lugar do trigo trocando só o arquivo.

enum Moeda { OURO, COMIDA }

const ARTES := {
	Moeda.OURO: "res://arte/painel/icone_ouro.png",
	Moeda.COMIDA: "res://arte/painel/icone_comida.png",
}
## Entre o ícone e o texto, dentro de um rótulo com fundo.
const FOLGA := 4.0


static func textura(moeda: Moeda) -> Texture2D:
	return load(ARTES[moeda])


## O ícone no próprio botão, com `lado` pixels: à direita (onde fica o preço) ou, no texto que enche a
## largura, à esquerda, onde não o cobre.
static func no_botao(botao: Button, moeda: Moeda, lado: int,
		lado_do_icone := HORIZONTAL_ALIGNMENT_RIGHT) -> void:
	botao.icon = textura(moeda)
	botao.icon_alignment = lado_do_icone
	botao.expand_icon = true
	botao.add_theme_constant_override("icon_max_width", lado)
	botao.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


## Liga ou desliga o ícone do botão, conforme o texto tem preço agora.
static func mostrar_no_botao(botao: Button, moeda: Moeda, com_preco: bool) -> void:
	var desejado := textura(moeda) if com_preco else null
	if botao.icon != desejado:
		botao.icon = desejado


## Um ícone solto, de `lado` por `lado`, para pôr numa linha ao lado de um texto.
static func novo(moeda: Moeda, lado: float, nome: String) -> TextureRect:
	var icone := TextureRect.new()
	icone.name = nome
	icone.texture = textura(moeda)
	icone.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icone.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icone.custom_minimum_size = Vector2(lado, lado)
	icone.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icone.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return icone


## O ícone dentro de um rótulo com fundo (o preço dos selos), à esquerda do número: o fundo ganha a margem
## do ícone, para o número começar depois dele. Chamar depois de pôr o fundo `normal` no rótulo.
static func no_rotulo(rotulo: Label, moeda: Moeda, lado: float) -> TextureRect:
	var icone := novo(moeda, lado, "IconeDoOuro" if moeda == Moeda.OURO else "IconeDaComida")
	rotulo.add_child(icone)
	icone.size = Vector2(lado, lado)
	icone.position = Vector2(FOLGA + 2.0, (rotulo.size.y - lado) / 2.0)
	var fundo := rotulo.get_theme_stylebox("normal")
	if fundo != null:
		fundo.content_margin_left = FOLGA + 2.0 + lado + FOLGA
	return icone
