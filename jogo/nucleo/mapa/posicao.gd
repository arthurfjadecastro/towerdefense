class_name Posicao
extends RefCounted
## Onde alguém está: numa rota (distância percorrida s) ou dentro do castelo (ponto livre).
## No castelo as rotas não valem: a travessia é em linha reta (GDD §11.1).

const NO_CASTELO := -1

## Índice da rota, ou NO_CASTELO.
var rota := NO_CASTELO
## Distância percorrida na rota. Só vale na rota.
var s := 0.0
## Ponto no mapa. Só vale no castelo.
var ponto := Vector2.ZERO


static func na_rota(indice_da_rota: int, distancia_percorrida: float) -> Posicao:
	var p := Posicao.new()
	p.rota = indice_da_rota
	p.s = distancia_percorrida
	return p


static func no_castelo(ponto_no_mapa: Vector2) -> Posicao:
	var p := Posicao.new()
	p.rota = NO_CASTELO
	p.ponto = ponto_no_mapa
	return p


func esta_no_castelo() -> bool:
	return rota == NO_CASTELO


func copia() -> Posicao:
	if esta_no_castelo():
		return Posicao.no_castelo(ponto)
	return Posicao.na_rota(rota, s)
