class_name MedidasDoPasso
extends RefCounted
## O que a decisão de bloqueios mede uma vez por passo e repassa a `Presas` e a `Passagens`: as
## tropas paradas, os inimigos livres e a distância a pé de cada par (tropa, inimigo), calculada
## só quando alguém precisa dela e uma vez só.
##
## Alcance da tropa (GDD §11.1; decisão #65: o corpo a corpo mede a pé). No caminho, a pé do ponto
## de defesa até o inimigo, pelo `s`. Fora do caminho (decisão #64), em linha reta do ponto de
## defesa até a posição real dele, e também a pé, pelo `s`, menos o desvio (a linha reta da posição
## real ao ponto do caminho dele) [C]: assim o círculo da tropa vale, mas não alcança quem está
## numa rota vizinha.

## Uma tropa parada no ponto, com o que o passo calcula dela uma vez.
class Parada:
	var tropa: Tropa
	## As unidades que podem bloquear neste passo: corpo a corpo, vivas, sem inimigo bloqueado.
	var aptas: Array[Unidade] = []
	var raio_das_aptas := 0.0
	## O maior raio entre todas as unidades: o alcance da tropa no registro do bloqueio.
	var alcance := 0.0
	## A distância a pé do ponto de defesa até o portão.
	var falta := 0.0
	## O ponto de defesa no mapa.
	var ponto: Vector2
	## O círculo que cobre as unidades, para pular a tropa inteira de longe ao procurar presa.
	var centro := Vector2.ZERO
	var espalhamento := 0.0


var paradas: Array[Parada] = []
## Os inimigos livres no começo da decisão, do mais avançado para o menos.
var livres: Array[Inimigo] = []

var _mapa: Mapa
## Por livre, na ordem de `livres`: o ponto do caminho dele (no `s`) e a `Posicao` a pé.
var _caminho := PackedVector2Array()
var _onde: Array[Posicao] = []
## `_a_pe[j][i]`: a distância a pé do livre `j` à parada `i`; negativa enquanto não calculada.
var _a_pe: Array[PackedFloat64Array] = []


func _init(mapa: Mapa, paradas_do_passo: Array[Parada], livres_do_passo: Array[Inimigo]) -> void:
	_mapa = mapa
	paradas = paradas_do_passo
	livres = livres_do_passo
	for inimigo in livres:
		_caminho.append(_mapa.ponto_no_caminho(inimigo.rota, inimigo.s))
		_onde.append(_mapa.posicao_do(inimigo))
		var linha := PackedFloat64Array()
		linha.resize(paradas.size())
		linha.fill(-1.0)
		_a_pe.append(linha)


## O livre `j` está ao alcance da parada `i` para quem tem este `raio`?
func ao_alcance(j: int, i: int, raio: float) -> bool:
	return _dentro(paradas[i], livres[j], _caminho[j], raio, j, i)


## O mesmo para um inimigo que não está entre os livres (o bloqueado, na ajuda), sem guardar a conta.
func ao_alcance_de(parada: Parada, inimigo: Inimigo, raio: float) -> bool:
	return _dentro(parada, inimigo, _mapa.ponto_no_caminho(inimigo.rota, inimigo.s), raio, -1, -1)


## A distância a pé do livre `j` (pelo `s`) ao ponto de defesa da parada `i`.
func a_pe(j: int, i: int) -> float:
	var guardada := _a_pe[j][i]
	if guardada < 0.0:
		guardada = _mapa.distancia_a_pe(paradas[i].tropa.ponto_de_defesa, _onde[j])
		_a_pe[j][i] = guardada
	return guardada


## O ponto do caminho do livre `j`, no `s` dele.
func caminho(j: int) -> Vector2:
	return _caminho[j]


## A pé nunca é menos que em linha reta: as contas em linha reta vêm antes e poupam a conta a pé.
func _dentro(parada: Parada, inimigo: Inimigo, no_caminho: Vector2, raio: float, j: int, i: int) -> bool:
	var limite := raio + Mapa.FOLGA_DO_ALCANCE
	var desvio := 0.0
	if inimigo.fora_da_rota:
		if parada.ponto.distance_to(inimigo.pos) > limite:
			return false
		desvio = inimigo.pos.distance_to(no_caminho)
	if parada.ponto.distance_to(no_caminho) - desvio > limite:
		return false
	var distancia := a_pe(j, i) if j >= 0 else _mapa.distancia_a_pe(parada.tropa.ponto_de_defesa, _mapa.posicao_do(inimigo))
	return distancia - desvio <= limite
