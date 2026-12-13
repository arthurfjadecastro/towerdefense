class_name MiraDoArrasto
extends Control
## O que o arrasto da tropa mostra por cima do mapa (#205 e #238): a linha da tropa até o dedo e, com o
## dedo sobre um inimigo, um anel vermelho em volta dele e as espadas cruzadas acima do dedo (fora de
## baixo dele, para o dedo não cobrir). Com o dedo sobre outra tropa que pode receber a arrastada (#264),
## a linha fica dourada, a tropa ganha um anel dourado e acima do dedo aparecem dois anéis unidos: o
## sinal da junção. Sem ícone, soltar é só ordem de mover. Só desenha: quem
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
## A junção (#264): dourado, e os dois anéis do ícone (raio e distância entre os centros).
const COR_DA_JUNCAO := Color(1.0, 0.8, 0.2)
const RAIO_DO_ELO := 26.0
const ENTRE_OS_ELOS := 30.0
const LARGURA_DO_ELO := 8.0

## O inimigo sob o dedo, ou 0: com ele, as espadas.
var inimigo_na_mira := 0
## A tropa sob o dedo que recebe a arrastada (#264), ou 0: com ela, os anéis unidos.
var tropa_na_juncao := 0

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
	tropa_na_juncao = 0
	_area_do_inimigo = area_do_inimigo
	queue_redraw()


## O sinal da junção (#264): a linha da tropa arrastada até o dedo, o anel na tropa `tropa` (a área dela
## na tela) e os anéis unidos acima do dedo.
func mostrar_juncao(de: Vector2, ate: Vector2, tropa: int, area_da_tropa: Rect2) -> void:
	_visivel = true
	_de = de
	_ate = ate
	inimigo_na_mira = 0
	tropa_na_juncao = tropa
	_area_do_inimigo = area_da_tropa
	queue_redraw()


func esconder() -> void:
	if not _visivel and inimigo_na_mira == 0 and tropa_na_juncao == 0:
		return
	_visivel = false
	inimigo_na_mira = 0
	tropa_na_juncao = 0
	queue_redraw()


func juncao_visivel() -> bool:
	return _visivel and tropa_na_juncao != 0


## Onde o centro dos anéis unidos é desenhado: no mesmo lugar das espadas, acima do dedo.
func centro_da_juncao() -> Vector2:
	return centro_das_espadas()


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
	if tropa_na_juncao != 0:
		cor = COR_DA_JUNCAO
	draw_line(_de, _ate, COR_DO_CONTORNO, LARGURA_DA_LINHA + 2.0 * CONTORNO, true)
	draw_line(_de, _ate, cor, LARGURA_DA_LINHA, true)
	draw_circle(_ate, LARGURA_DA_LINHA * 1.5 + CONTORNO, COR_DO_CONTORNO)
	draw_circle(_ate, LARGURA_DA_LINHA * 1.5, cor)
	if tropa_na_juncao != 0:
		var raio_da_tropa := maxf(_area_do_inimigo.size.x, _area_do_inimigo.size.y) / 2.0 + FOLGA_DO_ANEL
		draw_arc(_area_do_inimigo.get_center(), raio_da_tropa, 0.0, TAU, 48, COR_DO_CONTORNO, LARGURA_DA_LINHA + 2.0 * CONTORNO, true)
		draw_arc(_area_do_inimigo.get_center(), raio_da_tropa, 0.0, TAU, 48, COR_DA_JUNCAO, LARGURA_DA_LINHA, true)
		_desenhar_elos(centro_da_juncao())
		return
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


## Dois anéis entrelaçados sobre um disco escuro: o da esquerda passa por cima do da direita em cima e
## por baixo embaixo, como elos de corrente.
func _desenhar_elos(centro: Vector2) -> void:
	draw_circle(centro, RAIO_DO_FUNDO, COR_DO_CONTORNO)
	draw_arc(centro, RAIO_DO_FUNDO, 0.0, TAU, 48, COR_DA_JUNCAO, 5.0, true)
	var esquerdo := centro - Vector2(ENTRE_OS_ELOS / 2.0, 0)
	var direito := centro + Vector2(ENTRE_OS_ELOS / 2.0, 0)
	var escuro := Color(0.1, 0.07, 0.02)
	var claro := Color(1.0, 0.92, 0.55)
	draw_arc(direito, RAIO_DO_ELO, 0.0, TAU, 40, escuro, LARGURA_DO_ELO + 4.0, true)
	draw_arc(direito, RAIO_DO_ELO, 0.0, TAU, 40, claro, LARGURA_DO_ELO, true)
	draw_arc(esquerdo, RAIO_DO_ELO, 0.0, TAU, 40, escuro, LARGURA_DO_ELO + 4.0, true)
	draw_arc(esquerdo, RAIO_DO_ELO, 0.0, TAU, 40, COR_DA_JUNCAO, LARGURA_DO_ELO, true)
	# Embaixo, o direito passa por cima do esquerdo: entrelaçados.
	draw_arc(direito, RAIO_DO_ELO, PI * 0.55, PI * 0.95, 12, escuro, LARGURA_DO_ELO + 4.0, true)
	draw_arc(direito, RAIO_DO_ELO, PI * 0.55, PI * 0.95, 12, claro, LARGURA_DO_ELO, true)
