class_name IconeDaCarta
extends Control
## Os ícones da carta da tropa (#276): o emblema do tipo (escudo, arco, ferradura), num círculo da cor do
## tipo, e os dos status (coração, espada, escudo de defesa e, desde a arrumação do painel de 19/12/2026,
## a bota da velocidade). O castelo do cabeçalho do painel e o "i" da dica também.
## Cada forma tem a sua arte em `res://arte/painel/` (pedido do John, #300), desenhada sempre em múltiplo
## inteiro do tamanho dela, para o pixel não borrar. Quando a arte não cabe no ícone sem reduzir (ou a
## forma não tem arte), fica o desenho de formas simples, nítido em qualquer tamanho.

enum Forma { ESCUDO, ARCO, FERRADURA, CORACAO, ESPADA, DEFESA, VELOCIDADE, CASTELO, INFORMACAO, COMIDA }

const PASTA_DA_ARTE := "res://arte/painel/"
## A arte de cada forma; o "i" da dica não tem.
const ARTES := {
	Forma.ESCUDO: "icone_emblema_infantaria.png",
	Forma.ARCO: "icone_emblema_arqueiro.png",
	Forma.FERRADURA: "icone_emblema_cavalaria.png",
	Forma.CORACAO: "icone_vida.png",
	Forma.ESPADA: "icone_ataque.png",
	Forma.DEFESA: "icone_defesa.png",
	Forma.VELOCIDADE: "icone_velocidade.png",
	Forma.CASTELO: "icone_castelo.png",
	Forma.COMIDA: "icone_comida.png",
}
const COR_DO_SIMBOLO := Color(1, 0.97, 0.9)
const COR_DO_CONTORNO := Color(0.08, 0.05, 0.03)
const CORES_DOS_STATUS := {
	Forma.CORACAO: Color(0.9, 0.22, 0.24),
	Forma.ESPADA: Color(0.82, 0.84, 0.88),
	Forma.DEFESA: Color(0.42, 0.62, 0.9),
	Forma.VELOCIDADE: Color(0.93, 0.78, 0.4),
	Forma.CASTELO: Color(0.86, 0.84, 0.8),
	Forma.INFORMACAO: Color(0.45, 0.7, 0.95),
	Forma.COMIDA: Color(0.88, 0.66, 0.36),
}

## As artes já carregadas, por nome de arquivo, para todos os ícones.
static var _texturas: Dictionary = {}

var forma := Forma.ESCUDO:
	set(valor):
		forma = valor
		queue_redraw()
## O fundo redondo do emblema; transparente nos ícones dos status.
var cor_do_fundo := Color(0, 0, 0, 0):
	set(valor):
		cor_do_fundo = valor
		queue_redraw()


func _init(forma_: Forma = Forma.ESCUDO, tamanho := 32.0, fundo := Color(0, 0, 0, 0)) -> void:
	forma = forma_
	cor_do_fundo = fundo
	custom_minimum_size = Vector2(tamanho, tamanho)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


## O lado do ícone: o do nó, ou o pedido na criação enquanto o nó não foi arrumado.
func _lado() -> float:
	return maxf(minf(size.x, size.y), minf(custom_minimum_size.x, custom_minimum_size.y))


## A arte da forma, se ela cabe no ícone sem reduzir; nula se a forma não tem arte ou não cabe.
func arte() -> Texture2D:
	var nome: String = ARTES.get(forma, "")
	if nome == "" or not ResourceLoader.exists(PASTA_DA_ARTE + nome):
		return null
	# Guardada aqui: o desenho só manda o identificador da textura, e sem ninguém segurando a arte o Godot
	# a solta antes de pintar (o ícone sairia como um quadrado branco).
	if not _texturas.has(nome):
		_texturas[nome] = load(PASTA_DA_ARTE + nome) as Texture2D
	var textura: Texture2D = _texturas[nome]
	if textura == null or _lado() < float(textura.get_width()):
		return null
	return textura


## Quantas vezes a arte entra no ícone, em múltiplo inteiro (1 quando não há arte).
func escala_da_arte() -> int:
	var textura := arte()
	if textura == null:
		return 1
	return maxi(1, int(floor(_lado() / float(textura.get_width()))))


func _draw() -> void:
	var lado := minf(size.x, size.y)
	var centro := size / 2.0
	if cor_do_fundo.a > 0.0:
		draw_circle(centro, lado / 2.0, COR_DO_CONTORNO)
		draw_circle(centro, lado / 2.0 - 2.0, cor_do_fundo)
		lado *= 0.62
	var textura := arte()
	if textura != null:
		var tamanho := Vector2(textura.get_size()) * float(escala_da_arte())
		draw_texture_rect(textura, Rect2(((size - tamanho) / 2.0).floor(), tamanho), false)
		return
	var cor: Color = CORES_DOS_STATUS.get(forma, COR_DO_SIMBOLO)
	# Em unidades de -1 a 1 em volta do centro.
	var u := lado / 2.0
	match forma:
		Forma.ESCUDO, Forma.DEFESA:
			_poligono(centro, u, [Vector2(-0.8, -0.9), Vector2(0.8, -0.9), Vector2(0.8, 0.1), Vector2(0, 0.95),
					Vector2(-0.8, 0.1)], cor)
			if forma == Forma.ESCUDO:
				draw_line(centro + Vector2(0, -0.7) * u, centro + Vector2(0, 0.65) * u, cor_do_fundo, u * 0.22)
				draw_line(centro + Vector2(-0.6, -0.2) * u, centro + Vector2(0.6, -0.2) * u, cor_do_fundo, u * 0.22)
		Forma.ARCO:
			draw_arc(centro + Vector2(0.35, 0) * u, u * 0.95, PI * 0.62, PI * 1.38, 16, cor, u * 0.22)
			var ponta_de_cima := centro + Vector2(0.35, 0) * u + Vector2.from_angle(PI * 1.38) * u * 0.95
			var ponta_de_baixo := centro + Vector2(0.35, 0) * u + Vector2.from_angle(PI * 0.62) * u * 0.95
			draw_line(ponta_de_cima, ponta_de_baixo, cor, maxf(1.0, u * 0.07))
			draw_line(centro + Vector2(-0.6, 0) * u, centro + Vector2(0.9, 0) * u, cor, u * 0.12)
			_poligono(centro, u, [Vector2(0.95, 0), Vector2(0.6, -0.22), Vector2(0.6, 0.22)], cor)
		Forma.FERRADURA:
			draw_arc(centro + Vector2(0, 0.1) * u, u * 0.62, PI * 0.95, PI * 2.05, 18, cor, u * 0.34)
			draw_line(centro + Vector2(-0.62, 0.05) * u, centro + Vector2(-0.62, 0.85) * u, cor, u * 0.34)
			draw_line(centro + Vector2(0.62, 0.05) * u, centro + Vector2(0.62, 0.85) * u, cor, u * 0.34)
		Forma.CORACAO:
			draw_circle(centro + Vector2(-0.42, -0.3) * u, u * 0.5, cor)
			draw_circle(centro + Vector2(0.42, -0.3) * u, u * 0.5, cor)
			_poligono(centro, u, [Vector2(-0.88, -0.12), Vector2(0.88, -0.12), Vector2(0, 0.92)], cor)
		Forma.ESPADA:
			var ponta := centro + Vector2(0.85, -0.85) * u
			var cabo := centro + Vector2(-0.55, 0.55) * u
			draw_line(cabo, ponta, cor, u * 0.24)
			draw_line(centro + Vector2(-0.75, 0.15) * u, centro + Vector2(-0.15, 0.75) * u, Color(0.75, 0.55, 0.2), u * 0.22)
			draw_line(cabo, centro + Vector2(-0.9, 0.9) * u, Color(0.45, 0.3, 0.15), u * 0.22)
		Forma.VELOCIDADE:
			# A bota (cano largo, bico arredondado e sola escura), com dois traços de movimento atrás.
			_poligono(centro, u, [Vector2(-0.35, -0.95), Vector2(0.3, -0.95), Vector2(0.3, 0.05), Vector2(0.7, 0.2),
					Vector2(0.95, 0.45), Vector2(0.95, 0.7), Vector2(-0.35, 0.7)], cor)
			_poligono(centro, u, [Vector2(-0.35, 0.7), Vector2(0.95, 0.7), Vector2(0.95, 0.92), Vector2(-0.35, 0.92)],
					cor.darkened(0.55))
			draw_line(centro + Vector2(-0.45, -0.7) * u, centro + Vector2(0.4, -0.7) * u, cor.darkened(0.35), u * 0.16)
			draw_line(centro + Vector2(-1.0, -0.25) * u, centro + Vector2(-0.6, -0.25) * u, cor, u * 0.14)
			draw_line(centro + Vector2(-1.0, 0.25) * u, centro + Vector2(-0.6, 0.25) * u, cor, u * 0.14)
		Forma.CASTELO:
			# Duas torres com ameias e o muro com o portão escuro no meio.
			_poligono(centro, u, [Vector2(-0.9, 0.9), Vector2(-0.9, -0.6), Vector2(-0.4, -0.6), Vector2(-0.4, -0.1),
					Vector2(0.4, -0.1), Vector2(0.4, -0.6), Vector2(0.9, -0.6), Vector2(0.9, 0.9)], cor)
			for x in [-0.9, -0.55, 0.4, 0.75]:
				_poligono(centro, u, [Vector2(x, -0.6), Vector2(x, -0.85), Vector2(x + 0.15, -0.85),
						Vector2(x + 0.15, -0.6)], cor)
			_poligono(centro, u, [Vector2(-0.25, 0.9), Vector2(-0.25, 0.35), Vector2(0.25, 0.35), Vector2(0.25, 0.9)],
					COR_DO_CONTORNO)
		Forma.INFORMACAO:
			draw_arc(centro, u * 0.9, 0.0, TAU, 24, cor, maxf(1.5, u * 0.14))
			draw_circle(centro + Vector2(0, -0.45) * u, u * 0.13, cor)
			draw_line(centro + Vector2(0, -0.15) * u, centro + Vector2(0, 0.55) * u, cor, u * 0.2)
		Forma.COMIDA:
			# Um pão redondo, com dois cortes (só sem a arte).
			draw_circle(centro + Vector2(0, 0.1) * u, u * 0.8, cor)
			draw_line(centro + Vector2(-0.4, -0.2) * u, centro + Vector2(-0.1, 0.3) * u, cor.darkened(0.4), u * 0.12)
			draw_line(centro + Vector2(0.1, -0.2) * u, centro + Vector2(0.4, 0.3) * u, cor.darkened(0.4), u * 0.12)


func _poligono(centro: Vector2, u: float, pontos: Array, cor: Color) -> void:
	var lista := PackedVector2Array()
	for p in pontos:
		lista.append(centro + (p as Vector2) * u)
	draw_colored_polygon(lista, cor)
