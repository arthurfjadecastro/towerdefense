class_name RostoRedondo
extends Control
## Um rosto num círculo com aro: o herói ou o chefe no painel de informação.

const ESPESSURA_DO_ARO := 6.0

var rosto: RostoDaUnidade
var cor_do_aro := QuadroDaPartida.COR_DA_BORDA


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func mostrar(novo: RostoDaUnidade, aro: Color) -> void:
	rosto = novo
	cor_do_aro = aro
	queue_redraw()


func tem_rosto() -> bool:
	return rosto != null


func _draw() -> void:
	var raio := minf(size.x, size.y) / 2.0
	var centro := size / 2.0
	draw_circle(centro, raio, QuadroDaPartida.COR_DA_CAIXA)
	if rosto != null:
		rosto.desenhar_redondo(self, centro, raio - ESPESSURA_DO_ARO / 2.0)
	draw_arc(centro, raio - ESPESSURA_DO_ARO / 2.0, 0.0, TAU, RostoDaUnidade.SEGMENTOS, cor_do_aro, ESPESSURA_DO_ARO, true)
