class_name QuadroDaPartida
extends RefCounted
## O estilo comum da barra do topo, do painel de informação e do painel da onda (pedidos do John em 26/12/2026):
## o quadro escuro de borda dourada (ou vermelha, para o inimigo) e as caixas dentro dele. Só funções estáticas.

const COR_DO_FUNDO := Color(0.09, 0.07, 0.05, 0.92)
const COR_DA_BORDA := Color(0.73, 0.55, 0.2)
const COR_DO_INIMIGO := Color(0.78, 0.27, 0.23)
const COR_DA_CAIXA := Color(0.17, 0.14, 0.1, 0.95)
const COR_DA_BORDA_DA_CAIXA := Color(0.42, 0.33, 0.2)
const COR_DA_CAIXA_EM_ALERTA := Color(0.36, 0.09, 0.07, 0.97)
const COR_DA_BORDA_EM_ALERTA := Color(0.95, 0.27, 0.2)
## O botão de ação: dourado, com a letra escura, como o Evoluir da aba das eras.
const COR_DO_BOTAO := AbaDasEras.COR_DO_EVOLUIR
const COR_DO_TEXTO_DO_BOTAO := AbaDasEras.COR_DO_TEXTO_DO_EVOLUIR
const BORDA := 4
const BORDA_DA_CAIXA := 2
const CANTO := 16
const CANTO_DA_CAIXA := 12


## O quadro, com `margem` entre a borda de fora e o conteúdo.
static func fundo(margem: int, do_inimigo := false) -> StyleBoxFlat:
	return _estilo(COR_DO_FUNDO, COR_DO_INIMIGO if do_inimigo else COR_DA_BORDA, BORDA, CANTO, margem)


## Uma caixa dentro do quadro; em alerta, toda vermelha.
static func caixa(em_alerta := false, margem := 10) -> StyleBoxFlat:
	return _estilo(COR_DA_CAIXA_EM_ALERTA if em_alerta else COR_DA_CAIXA,
			COR_DA_BORDA_EM_ALERTA if em_alerta else COR_DA_BORDA_DA_CAIXA, BORDA_DA_CAIXA, CANTO_DA_CAIXA, margem)


static func dourar(botao: Button) -> void:
	for estado: StringName in [&"normal", &"hover", &"pressed", &"focus"]:
		var cor := COR_DO_BOTAO.darkened(0.12) if estado == &"pressed" else COR_DO_BOTAO
		botao.add_theme_stylebox_override(estado, _estilo(cor, AbaDasEras.COR_DA_BORDA_DO_EVOLUIR, BORDA_DA_CAIXA, CANTO_DA_CAIXA, 10))
	for cor_da_letra: StringName in [&"font_color", &"font_hover_color", &"font_pressed_color", &"font_focus_color"]:
		botao.add_theme_color_override(cor_da_letra, COR_DO_TEXTO_DO_BOTAO)


## Uma arte de pixel de `lado` por `lado`, nítida, que não pega toque.
static func icone(arte: Texture2D, lado: float) -> TextureRect:
	var novo := TextureRect.new()
	novo.texture = arte
	novo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	novo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	novo.custom_minimum_size = Vector2(lado, lado)
	novo.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	novo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	novo.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return novo


static func _estilo(cor: Color, da_borda: Color, borda: int, canto: int, margem: int) -> StyleBoxFlat:
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = cor
	estilo.border_color = da_borda
	estilo.set_border_width_all(borda)
	estilo.set_corner_radius_all(canto)
	estilo.set_content_margin_all(margem)
	return estilo
