class_name Pedras
extends RefCounted
## As pedras da catapulta em voo (#275). A pedra cai no ponto onde o alvo estava no lançamento,
## depois do tempo de voo, e acerta todos os inimigos vivos a no máximo `area` dele, com o dano inteiro
## em cada um; as unidades do jogador não são feridas. O dano entra no acúmulo do passo
## (`DanoDoPasso`), com a fonte da torre, como a flecha.

## Na ordem de lançamento. A mesma instância a partida inteira (a tela pode guardar a referência).
var em_voo: Array[Pedra] = []
## Quantas já saíram desde o começo da partida (os sons contam por aqui).
var lancadas := 0

var _mapa: Mapa
var _dano: DanoDoPasso
var _proximo_id := 1


func _init(mapa: Mapa, dano: DanoDoPasso) -> void:
	_mapa = mapa
	_dano = dano


func lancar(origem: Vector2, destino: Vector2, ataque: float, area: float, passos_do_voo: int) -> Pedra:
	var pedra := Pedra.new()
	pedra.id = _proximo_id
	_proximo_id += 1
	lancadas += 1
	pedra.origem = origem
	pedra.destino = destino
	pedra.ataque = ataque
	pedra.area = area
	pedra.passos_do_voo = maxi(1, passos_do_voo)
	em_voo.append(pedra)
	return pedra


## Cada pedra voa um passo (a do lançamento já voa no passo em que sai); a que completa o voo cai:
## o dano em cada inimigo vivo da área entra no acúmulo do passo e ela sai de `em_voo`.
func avancar(inimigos: Array[Inimigo]) -> void:
	if em_voo.is_empty():
		return
	var seguem: Array[Pedra] = []
	for pedra in em_voo:
		pedra.passos_voados += 1
		if pedra.passos_voados < pedra.passos_do_voo:
			seguem.append(pedra)
			continue
		var alcance := pedra.area + Mapa.FOLGA_DO_ALCANCE
		for inimigo in inimigos:
			if inimigo.vida > 0.0 and pedra.destino.distance_to(_mapa.ponto_do(inimigo)) <= alcance:
				_dano.somar_dano(inimigo, Dano.por_golpe(pedra.ataque, inimigo.defesa), Fonte.Tipo.TORRE)
	em_voo.assign(seguem)
