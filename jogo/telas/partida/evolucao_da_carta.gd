class_name EvolucaoDaCarta
extends RefCounted
## A evolução numa carta de tropa (#273, GDD §7.7): a seta com o preço no canto de cima à direita
## (só quando a era permite a próxima evolução; desligada e com o preço vermelho sem Ouro), a divisa no
## canto de cima à esquerda (I, II: uma por evolução) e a borda da carta na cor do nível. Com o Ouro, a seta
## fica dourada, com o texto escuro e maior (pedido do John em 20/12/2026), como a seta do selo no HUD.

## O jogador tocou na seta ligada.
signal tocada

## Pequena, no canto: o nome da carta, centrado, deixa os dois cantos de cima livres.
## Mudou em 20/12/2026, pedido do John: de 92 × 40 com o texto 22 para 104 × 42 com o texto 28, logo abaixo
## da faixa do nome (no canto do retrato), para não cobrir o nome da tropa.
const TAMANHO_DA_SETA := Vector2(136, 42)
const TAMANHO_DO_TEXTO := 28
## A moeda à direita do preço (pedido do John em 21/12/2026).
const LADO_DA_MOEDA := 28
const MARGEM := 6
const TOPO_DA_SETA := PainelDoCastelo.ALTURA_DA_FAIXA_DA_CARTA + MARGEM * 2
## A margem de dentro da seta (a do tema, 32 px, não caberia no canto).
const MARGEM_DE_DENTRO := 4
const DIVISAS := ["", "I", "II", "III"]
## A borda da carta por nível: a do tema sem evolução; bronze, prata e ouro depois.
const CORES_DA_BORDA := [Color(0, 0, 0, 0), Color(0.72, 0.45, 0.2), Color(0.82, 0.84, 0.88), Color(1.0, 0.84, 0.3)]
const LARGURA_DA_BORDA := 5
const COR_DA_DIVISA := Color(1.0, 0.84, 0.3)
const TAMANHO_DA_DIVISA := 36
## A seta ligada (o Ouro paga): o dourado do selo da era, com a borda e o texto escuros.
const COR_DOURADA := Color(0.96, 0.77, 0.26)
const COR_DA_BORDA_DOURADA := Color(0.48, 0.33, 0.08)
const COR_DO_TEXTO_DOURADO := Color(0.16, 0.11, 0.03)

var seta: Button
var divisa: Label
## O nível, o preço e a ficha da próxima evolução mostrados agora.
var nivel := -1
var custo := 0
var proxima: FichaUnidade

var _estilo: StyleBoxFlat
var _borda_do_tema: Color
var _largura_do_tema: int
var _visto: Array = []


## Cria a seta e a divisa dentro de `carta` (`%SetaDaCarta<i>`, `%DivisaDaCarta<i>` no `dono`).
## `estilo` é o estilo normal da carta, só dela: a borda muda nele.
func _init(carta: Button, indice: int, estilo: StyleBox, dono: Node, cor_sem_ouro: Color) -> void:
	_estilo = estilo as StyleBoxFlat
	if _estilo != null:
		_borda_do_tema = _estilo.border_color
		_largura_do_tema = _estilo.border_width_top
	seta = Button.new()
	seta.name = "SetaDaCarta%d" % indice
	seta.unique_name_in_owner = true
	seta.add_theme_font_size_override("font_size", TAMANHO_DO_TEXTO)
	seta.add_theme_color_override("font_disabled_color", cor_sem_ouro)
	for cor in [&"font_color", &"font_hover_color", &"font_pressed_color", &"font_focus_color"]:
		seta.add_theme_color_override(cor, COR_DO_TEXTO_DOURADO)
	for estado in [&"normal", &"hover", &"pressed", &"disabled", &"focus"]:
		var estilo_da_seta: StyleBox = seta.get_theme_stylebox(estado, "Button").duplicate()
		estilo_da_seta.set_content_margin_all(MARGEM_DE_DENTRO)
		# Em pé, quase sem margem: o texto 28 ocupa a altura da seta.
		estilo_da_seta.content_margin_top = 1
		estilo_da_seta.content_margin_bottom = 1
		if estado != &"disabled" and estilo_da_seta is StyleBoxFlat:
			var dourado := estilo_da_seta as StyleBoxFlat
			dourado.bg_color = COR_DOURADA.lightened(0.12) if estado == &"hover" else COR_DOURADA
			dourado.border_color = COR_DA_BORDA_DOURADA
			dourado.set_border_width_all(3)
		seta.add_theme_stylebox_override(estado, estilo_da_seta)
	seta.visible = false
	seta.pressed.connect(_ao_tocar)
	IconeDaMoeda.no_botao(seta, IconeDaMoeda.Moeda.OURO, LADO_DA_MOEDA)
	carta.add_child(seta)
	seta.owner = dono
	seta.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	seta.offset_left = -TAMANHO_DA_SETA.x - MARGEM
	seta.offset_right = -MARGEM
	seta.offset_top = TOPO_DA_SETA
	seta.offset_bottom = TOPO_DA_SETA + TAMANHO_DA_SETA.y
	divisa = Label.new()
	divisa.name = "DivisaDaCarta%d" % indice
	divisa.unique_name_in_owner = true
	divisa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	divisa.add_theme_font_size_override("font_size", TAMANHO_DA_DIVISA)
	divisa.add_theme_color_override("font_color", COR_DA_DIVISA)
	divisa.add_theme_color_override("font_outline_color", Color.BLACK)
	divisa.add_theme_constant_override("outline_size", 6)
	divisa.visible = false
	carta.add_child(divisa)
	divisa.owner = dono
	# Embaixo da seta, à direita do custo (#276: o canto de cima à esquerda é do emblema).
	divisa.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	divisa.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	divisa.offset_left = -TAMANHO_DA_SETA.x - MARGEM
	divisa.offset_right = -MARGEM * 2
	divisa.offset_top = TOPO_DA_SETA + TAMANHO_DA_SETA.y + 4
	divisa.offset_bottom = divisa.offset_top + TAMANHO_DA_SETA.y + 8


## `custo` < 0: não há próxima evolução. `recusa` é a do núcleo para evoluir agora.
func mostrar(nivel_: int, custo_: int, recusa: StringName, proxima_: FichaUnidade) -> void:
	var visto := [nivel_, custo_, recusa, proxima_]
	if visto == _visto:
		return
	_visto = visto
	nivel = nivel_
	custo = custo_
	proxima = proxima_
	seta.visible = custo_ > 0 and proxima_ != null and recusa not in [Recusa.ERA_INSUFICIENTE, Recusa.NIVEL_MAXIMO]
	seta.disabled = recusa != Recusa.NENHUMA
	PecasDePainel.atribuir(seta, "▲ %d" % custo_)
	divisa.visible = nivel_ > 0
	divisa.text = DIVISAS[mini(nivel_, DIVISAS.size() - 1)]
	if _estilo != null:
		var com_cor := nivel_ > 0
		_estilo.border_color = CORES_DA_BORDA[mini(nivel_, CORES_DA_BORDA.size() - 1)] if com_cor else _borda_do_tema
		_estilo.set_border_width_all(LARGURA_DA_BORDA if com_cor else _largura_do_tema)


func cor_da_borda() -> Color:
	return _estilo.border_color if _estilo != null else Color()


func _ao_tocar() -> void:
	# `pressed.emit()` passa por cima de botão desligado: a regra é conferida aqui também.
	if seta.visible and not seta.disabled:
		tocada.emit()


## A seta e a divisa logo abaixo da faixa do nome, que tem `altura_da_faixa` (com o nome em duas linhas,
## pedido do John em 21/12/2026, ela cresce).
func por_abaixo_da_faixa(altura_da_faixa: float) -> void:
	var topo := altura_da_faixa + MARGEM * 2
	if seta.offset_top == topo:
		return
	seta.offset_top = topo
	seta.offset_bottom = topo + TAMANHO_DA_SETA.y
	divisa.offset_top = topo + TAMANHO_DA_SETA.y + 4
	divisa.offset_bottom = divisa.offset_top + TAMANHO_DA_SETA.y + 8
