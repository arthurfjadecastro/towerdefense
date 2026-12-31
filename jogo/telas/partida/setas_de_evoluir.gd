class_name SetasDeEvoluir
extends Control
## A seta dourada sobre a torre que o Ouro de agora já evolui (pedido do John em 20/12/2026): o
## jogador vê de longe que tem o que comprar, sem abrir nada. Só desenha: quem conhece a partida diz
## onde (o alto de cada torre, na tela). A seta sobe e desce devagar, para chamar a atenção.

const LARGURA := 34.0
const ALTURA := 40.0
const AFASTAMENTO := 10.0
const BALANCO := 6.0
const PERIODO := 1.2
const COR := Color(0.96, 0.77, 0.26)
const COR_DA_BORDA := Color(0.29, 0.19, 0.04)

## Onde ficam as pontas de baixo das setas: o meio do alto de cada torre, na tela.
var _pontos := PackedVector2Array()


func _init() -> void:
	name = "SetasDeEvoluir"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


## Troca as setas pelas dos `pontos`; vazio apaga todas.
func mostrar(pontos: PackedVector2Array) -> void:
	if pontos == _pontos:
		return
	_pontos = pontos
	queue_redraw()


func quantas() -> int:
	return _pontos.size()


func pontos() -> PackedVector2Array:
	return _pontos


func _process(_delta: float) -> void:
	if not _pontos.is_empty():
		queue_redraw()


func _draw() -> void:
	var fase := float(Time.get_ticks_msec() % int(PERIODO * 1000.0)) / (PERIODO * 1000.0)
	var sobe := -absf(sin(fase * TAU / 2.0)) * BALANCO
	for ponto in _pontos:
		var base := ponto + Vector2(0, -AFASTAMENTO + sobe)
		var seta := PackedVector2Array([
			base + Vector2(-LARGURA * 0.22, 0),
			base + Vector2(-LARGURA * 0.22, -ALTURA * 0.5),
			base + Vector2(-LARGURA * 0.5, -ALTURA * 0.5),
			base + Vector2(0, -ALTURA),
			base + Vector2(LARGURA * 0.5, -ALTURA * 0.5),
			base + Vector2(LARGURA * 0.22, -ALTURA * 0.5),
			base + Vector2(LARGURA * 0.22, 0),
		])
		draw_colored_polygon(seta, COR)
		var contorno := seta.duplicate()
		contorno.append(seta[0])
		draw_polyline(contorno, COR_DA_BORDA, 3.0, true)
