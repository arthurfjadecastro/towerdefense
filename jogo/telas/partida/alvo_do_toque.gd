class_name AlvoDoToque
extends RefCounted
## Escolhe o que foi tocado entre áreas de toque que podem se sobrepor (GDD §5.4: cada tropa
## tem a sua área, mesmo em fileira).

## Folga somada em volta de cada área, em pixels da tela base (1080 de largura).
const FOLGA := 16.0


## `areas`: retângulos na tela; `ids`: o id de cada um, na mesma ordem. Devolve o id da área
## que contém o ponto (já com a folga); em sobreposição, a de centro mais perto do ponto;
## empate, o menor id. Sem nenhuma, devolve 0.
static func escolher(ponto: Vector2, areas: Array[Rect2], ids: Array[int]) -> int:
	var escolhido := 0
	var menor_distancia := INF
	for i in areas.size():
		var com_folga := areas[i].grow(FOLGA)
		var dentro := ponto.x >= com_folga.position.x and ponto.x <= com_folga.end.x \
				and ponto.y >= com_folga.position.y and ponto.y <= com_folga.end.y
		if not dentro:
			continue
		var distancia := ponto.distance_to(areas[i].get_center())
		if distancia < menor_distancia or (is_equal_approx(distancia, menor_distancia) and ids[i] < escolhido):
			menor_distancia = distancia
			escolhido = ids[i]
	return escolhido
