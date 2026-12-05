class_name Castelo
extends RefCounted
## O castelo (GDD §3.4 e §10): as vidas, o inimigo que chega ao portão e as estrelas.

var vidas: int

var _fase: FichaFase
var _mapa: Mapa
var _registro: Registro
var _eventos: Eventos


func _init(fase: FichaFase, mapa: Mapa, registro: Registro, eventos: Eventos) -> void:
	_fase = fase
	_mapa = mapa
	_registro = registro
	_eventos = eventos
	vidas = fase.vidas


## Tira da lista quem chegou ao portão (decisão #83: o fim da rota não tira vida); cada um tira
## as suas vidas, na ordem da lista. Devolve os que chegaram, nessa ordem.
func receber_chegadas(inimigos: Array[Inimigo]) -> Array[Inimigo]:
	var chegaram: Array[Inimigo] = []
	for inimigo in inimigos:
		if _mapa.falta_para_o_portao(inimigo) <= Mapa.FOLGA_DA_CHEGADA:
			chegaram.append(inimigo)
	for inimigo in chegaram:
		inimigos.erase(inimigo)
		# Com as vidas já em zero (duas chegadas no mesmo passo) a chegada ainda conta
		# no registro e no evento, com zero vidas tiradas.
		var tiradas := mini(inimigo.ficha.vidas_que_tira, vidas)
		vidas -= tiradas
		_registro.registrar_chegada(inimigo.rota, inimigo.onda, tiradas)
		_eventos.emitir(Evento.Tipo.INIMIGO_CHEGOU, inimigo.id, inimigo.rota, tiradas)
	return chegaram


func caiu() -> bool:
	return vidas <= 0


## Pelas vidas que sobraram, com os limites da fase. Só valem na vitória: quem sabe dela é a `Partida`.
func estrelas() -> int:
	if vidas >= _fase.estrelas_3_a_partir_de:
		return 3
	if vidas >= _fase.estrelas_2_a_partir_de:
		return 2
	return 1
