class_name MiraDoArrasto
extends Control
## O que o arrasto da tropa mostra por cima do mapa (#205 e #238): a linha da tropa até o dedo e, com o
## dedo sobre um inimigo, um anel vermelho em volta dele e as espadas cruzadas acima do dedo (fora de
## baixo dele, para o dedo não cobrir). Sem o ícone, soltar é só ordem de mover. Só desenha: quem
## decide é o `ArrastoDaTropa`. Não pega toque.

const COR_DA_LINHA := Color(1, 1, 1, 0.9)
const COR_DO_ATAQUE := Color(0.9, 0.15, 0.1)
const COR_DO_CONTORNO := Color(0, 0, 0, 0.75)
const LARGURA_DA_LINHA := 6.0
const CONTORNO := 3.0
## As espadas ficam acima do dedo, a esta distância do centro delas.
const ACIMA_DO_DEDO := 130.0
## Meio comprimento de cada espada.
const MEIA_ESPADA := 46.0
const LARGURA_DA_LAMINA := 9.0
const RAIO_DO_FUNDO := 62.0
const FOLGA_DO_ANEL := 14.0

## O inimigo sob o dedo, ou 0: com ele, as espadas.
var inimigo_na_mira := 0

var _visivel := false
var _de := Vector2.ZERO
var _ate := Vector2.ZERO
var _area_do_inimigo := Rect2()


func _init() -> void:
	name = "MiraDoArrasto"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


func mostrar(de: Vector2, ate: Vector2, inimigo: int, area_do_inimigo: Rect2) -> void:
	_visivel = true
	_de = de
	_ate = ate
	inimigo_na_mira = inimigo
	_area_do_inimigo = area_do_inimigo
	queue_redraw()


func esconder() -> void:
	if not _visivel and inimigo_na_mira == 0:
		return
	_visivel = false
	inimigo_na_mira = 0
	queue_redraw()


func linha_visivel() -> bool:
	return _visivel


func espadas_visiveis() -> bool:
	return _visivel and inimigo_na_mira != 0


## Onde o centro das espadas é desenhado (os testes conferem que fica acima do dedo).
func centro_das_espadas() -> Vector2:
	return _ate - Vector2(0, ACIMA_DO_DEDO)


func _draw() -> void:
	if not _visivel:
		return
	var cor := COR_DO_ATAQUE if inimigo_na_mira != 0 else COR_DA_LINHA
	draw_line(_de, _ate, COR_DO_CONTORNO, LARGURA_DA_LINHA + 2.0 * CONTORNO, true)
	draw_line(_de, _ate, cor, LARGURA_DA_LINHA, true)
	draw_circle(_ate, LARGURA_DA_LINHA * 1.5 + CONTORNO, COR_DO_CONTORNO)
	draw_circle(_ate, LARGURA_DA_LINHA * 1.5, cor)
	if inimigo_na_mira == 0:
		return
	var raio_do_anel := maxf(_area_do_inimigo.size.x, _area_do_inimigo.size.y) / 2.0 + FOLGA_DO_ANEL
	draw_arc(_area_do_inimigo.get_center(), raio_do_anel, 0.0, TAU, 48, COR_DO_CONTORNO, LARGURA_DA_LINHA + 2.0 * CONTORNO, true)
	draw_arc(_area_do_inimigo.get_center(), raio_do_anel, 0.0, TAU, 48, COR_DO_ATAQUE, LARGURA_DA_LINHA, true)
	_desenhar_espadas(centro_das_espadas())


## Duas espadas em X sobre um disco escuro: lâmina clara, guarda dourada e cabo marrom.
func _desenhar_espadas(centro: Vector2) -> void:
	draw_circle(centro, RAIO_DO_FUNDO, COR_DO_CONTORNO)
	draw_arc(centro, RAIO_DO_FUNDO, 0.0, TAU, 48, COR_DO_ATAQUE, 5.0, true)
	for lado in [-1.0, 1.0]:
		# A ponta da lâmina em cima, o cabo embaixo, inclinadas para lados opostos.
		var eixo := Vector2(lado, -1.0).normalized()
		var ponta := centro + eixo * MEIA_ESPADA
		var guarda := centro - eixo * (MEIA_ESPADA * 0.45)
		var pomo := centro - eixo * MEIA_ESPADA
		var travessa := Vector2(-eixo.y, eixo.x) * 16.0
		draw_line(guarda, ponta, Color(0.1, 0.1, 0.1), LARGURA_DA_LAMINA + 4.0, true)
		draw_line(guarda, ponta, Color(0.88, 0.9, 0.95), LARGURA_DA_LAMINA, true)
		draw_line(guarda - travessa, guarda + travessa, Color(0.85, 0.65, 0.15), 7.0, true)
		draw_line(guarda, pomo, Color(0.4, 0.24, 0.1), 7.0, true)
		draw_circle(pomo, 6.0, Color(0.85, 0.65, 0.15))
