class_name BotaoDeFigura
extends Button
## Um botão quadrado da partida com uma figura desenhada (pausa, continuar, menu, fechar) no lugar do texto
## (pedido do John em 26/12/2026). Sem figura, mostra o texto (a velocidade, `1x` ou `2x`).

enum Figura { NENHUMA, PAUSA, CONTINUAR, MENU, FECHAR }

const TAMANHO_DO_TEXTO := 40
const COR_DA_FIGURA := Color(0.98, 0.86, 0.55)
## A figura cabe num quadrado com esta fração do lado do botão.
const FRACAO := 0.36

var figura := Figura.NENHUMA


static func criar(nome: String, qual: Figura, lado: float, pai: Control, dono: Node) -> BotaoDeFigura:
	var botao := BotaoDeFigura.new()
	botao.name = nome
	botao.unique_name_in_owner = true
	botao.figura = qual
	botao.custom_minimum_size = Vector2(lado, lado)
	botao.add_theme_font_size_override("font_size", TAMANHO_DO_TEXTO)
	botao.add_theme_color_override("font_color", COR_DA_FIGURA)
	pai.add_child(botao)
	botao.owner = dono
	return botao


func mostrar(qual: Figura) -> void:
	if qual != figura:
		figura = qual
		queue_redraw()


func _draw() -> void:
	var lado := roundf(minf(size.x, size.y) * FRACAO)
	var canto := ((size - Vector2(lado, lado)) / 2.0).round()
	match figura:
		Figura.PAUSA:
			for x: float in [lado * 0.1, lado * 0.6]:
				draw_rect(Rect2(canto + Vector2(x, 0), Vector2(lado * 0.3, lado)), COR_DA_FIGURA)
		Figura.CONTINUAR:
			draw_colored_polygon(PackedVector2Array([canto + Vector2(lado * 0.12, 0), canto + Vector2(lado, lado / 2.0),
					canto + Vector2(lado * 0.12, lado)]), COR_DA_FIGURA)
		Figura.MENU:
			for y: float in [0.05, 0.4, 0.75]:
				draw_rect(Rect2(canto + Vector2(0, lado * y), Vector2(lado, lado * 0.2)), COR_DA_FIGURA)
		Figura.FECHAR:
			draw_line(canto, canto + Vector2(lado, lado), COR_DA_FIGURA, lado * 0.18, true)
			draw_line(canto + Vector2(lado, 0), canto + Vector2(0, lado), COR_DA_FIGURA, lado * 0.18, true)
