class_name BarraDeContagem
extends Control
## Uma barra fina que enche da esquerda para a direita: a contagem até a próxima onda e as vidas do painel de
## informação. Só redesenha quando o que se vê muda.

const COR_DO_FUNDO := Color(0.05, 0.04, 0.03, 0.95)
const PASSO := 0.002

var cor := Color.WHITE:
	set(nova):
		if nova != cor:
			cor = nova
			queue_redraw()
## Quanto da barra está cheio, de 0 a 1.
var fracao := 0.0


func encher(nova: float) -> void:
	nova = clampf(nova, 0.0, 1.0)
	if absf(nova - fracao) < PASSO and nova != 0.0 and nova != 1.0:
		return
	if nova == fracao:
		return
	fracao = nova
	queue_redraw()


func _draw() -> void:
	_faixa(size.x, COR_DO_FUNDO)
	if fracao > 0.0:
		_faixa(maxf(size.y, size.x * fracao), cor)


func _faixa(largura: float, pintura: Color) -> void:
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = pintura
	estilo.set_corner_radius_all(int(size.y / 2.0))
	draw_style_box(estilo, Rect2(Vector2.ZERO, Vector2(largura, size.y)))
