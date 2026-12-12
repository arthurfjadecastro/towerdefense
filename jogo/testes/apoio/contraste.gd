## A razão de contraste entre duas cores, a da regra de acessibilidade para a web (WCAG 2): a luminância
## relativa de cada cor (os canais do sRGB levados ao linear e pesados 0,2126, 0,7152 e 0,0722) e a razão
## (a mais clara + 0,05) / (a mais escura + 0,05). Vai de 1 (a mesma cor) a 21 (preto e branco). O alfa
## das cores é ignorado: para uma cor translúcida, misture antes com `sobre`.
extends RefCounted


static func luminancia(cor: Color) -> float:
	return 0.2126 * _linear(cor.r) + 0.7152 * _linear(cor.g) + 0.0722 * _linear(cor.b)


static func razao(a: Color, b: Color) -> float:
	var clara := maxf(luminancia(a), luminancia(b))
	var escura := minf(luminancia(a), luminancia(b))
	return (clara + 0.05) / (escura + 0.05)


## A cor que se vê com `cor` (e o alfa dela) desenhada por cima de `fundo` (opaco): a mistura do alfa.
static func sobre(cor: Color, fundo: Color) -> Color:
	var mistura := fundo.lerp(cor, cor.a)
	mistura.a = 1.0
	return mistura


static func _linear(canal: float) -> float:
	return canal / 12.92 if canal <= 0.04045 else pow((canal + 0.055) / 1.055, 2.4)
