class_name ChamadorDaOnda
extends Button
## O chamador da próxima onda numa rota (GDD §4.1; desenho confirmado pelo John em 26/12/2026): um medalhão com o
## rosto do inimigo principal daquela rota, um anel que se esvazia até a onda vir, os segundos numa etiqueta e
## uma seta para a rota. Em alerta (a onda do chefe, ou a rota do ataque pesado), tudo vermelho.

const LADO := 130.0
const DIAMETRO := 112.0
const ESPESSURA_DO_ANEL := 9.0
const ALTURA_DA_ETIQUETA := 36.0
const LARGURA_DA_ETIQUETA := 92.0
const TAMANHO_DO_TEXTO := 25
const ALTURA_DA_SETA := 11.0
const COR := Color(0.98, 0.78, 0.25)
const COR_DO_CHEFE := Color(0.95, 0.27, 0.2)
const COR_DO_ANEL_VAZIO := Color(0.3, 0.25, 0.17, 0.95)
const COR_DO_FUNDO := Color(0.09, 0.07, 0.05, 0.95)
## O rosto: 25 pixels da folha, cada um em 4 x 4 na tela (o disco dentro do anel tem uns 100).
const PIXELS_DO_ROSTO := 25.0
const PASSO_DO_ANEL := 0.01
const ESTADOS := [&"normal", &"hover", &"pressed", &"focus", &"disabled"]

var rota := 0
## Quem o medalhão mostra.
var ficha: FichaUnidade
var em_alerta := false
## "Iniciar" ou "12 s".
var legenda := ""
## Quanto falta do tempo de aviso, de 1 a 0.
var fracao := 1.0

var _rosto: RostoDaUnidade


static func criar(da_rota: int, da_ficha: FichaUnidade, folhas: FolhasDasUnidades, alerta: bool) -> ChamadorDaOnda:
	var novo := ChamadorDaOnda.new()
	novo.name = "Sinalizador%d" % da_rota
	novo.rota = da_rota
	novo.ficha = da_ficha
	novo.em_alerta = alerta
	novo.custom_minimum_size = Vector2(LADO, LADO)
	novo.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for estado: StringName in ESTADOS:
		novo.add_theme_stylebox_override(estado, StyleBoxEmpty.new())
	if da_ficha != null:
		novo._rosto = RostoDaUnidade.do_inimigo(folhas, da_ficha, PIXELS_DO_ROSTO)
	return novo


func tem_rosto() -> bool:
	return _rosto != null


func cor() -> Color:
	return COR_DO_CHEFE if em_alerta else COR


func mostrar_a_legenda(nova: String) -> void:
	if nova != legenda:
		legenda = nova
		queue_redraw()


func encher(nova: float) -> void:
	nova = clampf(nova, 0.0, 1.0)
	if absf(nova - fracao) >= PASSO_DO_ANEL or (nova != fracao and (nova == 0.0 or nova == 1.0)):
		fracao = nova
		queue_redraw()


func _draw() -> void:
	var raio := DIAMETRO / 2.0
	var centro := Vector2(size.x / 2.0, raio)
	var meio_do_anel := raio - ESPESSURA_DO_ANEL / 2.0
	draw_circle(centro, raio, COR_DO_FUNDO)
	if _rosto != null:
		_rosto.desenhar_redondo(self, centro, raio - ESPESSURA_DO_ANEL, Color(0.8, 0.8, 0.8) if button_pressed else Color.WHITE)
	draw_arc(centro, meio_do_anel, 0.0, TAU, RostoDaUnidade.SEGMENTOS, COR_DO_ANEL_VAZIO, ESPESSURA_DO_ANEL, true)
	if fracao > 0.0:
		draw_arc(centro, meio_do_anel, -PI / 2.0, -PI / 2.0 + TAU * fracao, RostoDaUnidade.SEGMENTOS, cor(), ESPESSURA_DO_ANEL, true)
	var base := size.y - ALTURA_DA_SETA
	draw_colored_polygon(PackedVector2Array([Vector2(centro.x - ALTURA_DA_SETA, base - 1.0), Vector2(centro.x + ALTURA_DA_SETA, base - 1.0),
			Vector2(centro.x, size.y)]), cor())
	var etiqueta := StyleBoxFlat.new()
	etiqueta.bg_color = COR_DO_FUNDO
	etiqueta.border_color = cor()
	etiqueta.set_border_width_all(3)
	etiqueta.set_corner_radius_all(int(ALTURA_DA_ETIQUETA / 2.0))
	var area := Rect2(centro.x - LARGURA_DA_ETIQUETA / 2.0, base - ALTURA_DA_ETIQUETA, LARGURA_DA_ETIQUETA, ALTURA_DA_ETIQUETA)
	draw_style_box(etiqueta, area)
	var fonte := get_theme_font("font")
	var linha := area.get_center().y + (fonte.get_ascent(TAMANHO_DO_TEXTO) - fonte.get_descent(TAMANHO_DO_TEXTO)) / 2.0
	draw_string(fonte, Vector2(area.position.x, linha), legenda, HORIZONTAL_ALIGNMENT_CENTER, area.size.x, TAMANHO_DO_TEXTO)
