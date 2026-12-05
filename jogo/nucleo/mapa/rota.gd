class_name Rota
extends RefCounted
## Caminho em linha quebrada. Quem anda nele guarda só `s`, a distância percorrida desde o início.

var comprimento := 0.0

var _pontos: PackedVector2Array
## Distância percorrida até cada ponto; `_acumulado[i]` é o s do ponto i.
var _acumulado: PackedFloat64Array


func _init(pontos: PackedVector2Array) -> void:
	_pontos = pontos
	_acumulado = PackedFloat64Array()
	var total := 0.0
	for i in pontos.size():
		if i > 0:
			total += pontos[i - 1].distance_to(pontos[i])
		_acumulado.append(total)
	comprimento = total


func numero_de_pontos() -> int:
	return _pontos.size()


func inicio() -> Vector2:
	return _pontos[0] if not _pontos.is_empty() else Vector2.ZERO


func fim() -> Vector2:
	return _pontos[_pontos.size() - 1] if not _pontos.is_empty() else Vector2.ZERO


## Fora da rota (s negativo ou além do comprimento) vale a ponta.
func ponto_em(s: float) -> Vector2:
	if _pontos.is_empty():
		return Vector2.ZERO
	if s <= 0.0:
		return inicio()
	if s >= comprimento:
		return fim()
	var i := _trecho_de(s)
	var tamanho := _acumulado[i + 1] - _acumulado[i]
	return _pontos[i].lerp(_pontos[i + 1], (s - _acumulado[i]) / tamanho)


## Num vértice vale o trecho seguinte; no fim, o último trecho. Rota sem trecho: zero.
func direcao_em(s: float) -> Vector2:
	var i := _trecho_de(s)
	if i < 0:
		return Vector2.ZERO
	return _pontos[i].direction_to(_pontos[i + 1])


## Os vértices da rota com s estritamente entre os dois, na ordem de quem anda de `s_de` até
## `s_ate` (do fim para o início quando `s_de` é maior). Um vértice exatamente em `s_de` ou em
## `s_ate` não entra: `Mapa.caminho` já põe os pontos das pontas e não repete.
func vertices_entre(s_de: float, s_ate: float) -> PackedVector2Array:
	var pontos := PackedVector2Array()
	var menor := minf(s_de, s_ate)
	var maior := maxf(s_de, s_ate)
	for i in _pontos.size():
		if _acumulado[i] > menor and _acumulado[i] < maior:
			pontos.append(_pontos[i])
	if s_de > s_ate:
		pontos.reverse()
	return pontos


## O s do ponto da rota mais perto de `p`. Em empate vale o mais perto do início.
func s_mais_proximo(p: Vector2) -> float:
	var melhor_s := 0.0
	var melhor_distancia := INF
	for i in range(_pontos.size() - 1):
		var a := _pontos[i]
		var b := _pontos[i + 1]
		var tamanho := _acumulado[i + 1] - _acumulado[i]
		if tamanho <= 0.0:
			continue
		var t := clampf((p - a).dot(b - a) / (tamanho * tamanho), 0.0, 1.0)
		var distancia := p.distance_to(a.lerp(b, t))
		if distancia < melhor_distancia:
			melhor_distancia = distancia
			melhor_s = _acumulado[i] + t * tamanho
	return melhor_s


## Índice do trecho (de i a i+1) onde está `s`, pulando trechos de comprimento zero.
## Fora da rota, o primeiro ou o último trecho. -1 se não há trecho.
func _trecho_de(s: float) -> int:
	var ultimo := -1
	for i in range(_pontos.size() - 1):
		if _acumulado[i + 1] - _acumulado[i] <= 0.0:
			continue
		if s < _acumulado[i + 1]:
			return i
		ultimo = i
	return ultimo
