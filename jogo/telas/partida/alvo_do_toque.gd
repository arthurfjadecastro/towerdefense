class_name AlvoDoToque
extends RefCounted
## Escolhe o que foi tocado entre áreas de toque que podem se sobrepor (GDD §5.4: cada tropa
## tem a sua área, mesmo em fileira). Vale para as tropas e para a bandeira (#200).

## Folga somada em volta de cada área, em pixels da tela base (1080 de largura).
const FOLGA := 16.0
## Depois da folga, a área com um lado menor que isto cresce, centrada, até ele: a tropa de 2
## é pequena demais para o dedo (hipótese H-04). Mesma unidade da `FOLGA`.
const LADO_MINIMO := 120.0


## `areas`: retângulos na tela; `ids`: o id de cada um, na mesma ordem. Devolve o id da área
## que contém o ponto (já com a folga e o lado mínimo); em sobreposição, a de centro mais perto do ponto;
## empate, o menor id. Sem nenhuma, devolve 0.
static func escolher(ponto: Vector2, areas: Array[Rect2], ids: Array[int]) -> int:
	var escolhido := 0
	var menor_distancia := INF
	for i in areas.size():
		var com_folga := area_de_toque(areas[i])
		var dentro := ponto.x >= com_folga.position.x and ponto.x <= com_folga.end.x \
				and ponto.y >= com_folga.position.y and ponto.y <= com_folga.end.y
		if not dentro:
			continue
		var distancia := ponto.distance_to(areas[i].get_center())
		if distancia < menor_distancia or (is_equal_approx(distancia, menor_distancia) and ids[i] < escolhido):
			menor_distancia = distancia
			escolhido = ids[i]
	return escolhido


## A área que pega o toque: `area` com a `FOLGA` em volta e, se um lado ficou menor que `LADO_MINIMO`,
## crescida até ele, centrada.
static func area_de_toque(area: Rect2) -> Rect2:
	var com_folga := area.grow(FOLGA)
	var falta := Vector2(maxf(LADO_MINIMO - com_folga.size.x, 0.0), maxf(LADO_MINIMO - com_folga.size.y, 0.0))
	return com_folga.grow_individual(falta.x / 2.0, falta.y / 2.0, falta.x / 2.0, falta.y / 2.0)
