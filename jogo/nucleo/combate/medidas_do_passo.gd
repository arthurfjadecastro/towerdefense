class_name MedidasDoPasso
extends RefCounted
## O que a decisão de bloqueios mede uma vez por passo e repassa a `Presas`, a `Arqueiros` e a
## `Passagens`: as tropas paradas e as em marcha, os inimigos livres e a distância a pé de cada par
## (tropa parada, inimigo), calculada só quando alguém precisa dela e uma vez só.
##
## Alcance da tropa (GDD §11.1; decisão #65: o corpo a corpo mede a pé). No caminho, a pé do ponto
## de defesa até o inimigo, pelo `s`. Fora do caminho (decisão #64), em linha reta do ponto de
## defesa até a posição real dele, e também a pé, pelo `s`, menos o desvio (a linha reta da posição
## real ao ponto do caminho dele) [C]: assim o círculo da tropa vale, mas não alcança quem está
## numa rota vizinha.

## Uma tropa em campo, com o que o passo calcula dela uma vez: da parada no ponto, tudo; da em
## marcha, só a tropa e o círculo das unidades.
class Grupo:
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


## As tropas paradas no ponto.
var paradas: Array[Grupo] = []
## As tropas em campo fora do ponto (andando), só com a tropa e o círculo das unidades: o arqueiro
## inimigo atira nelas também.
var em_marcha: Array[Grupo] = []
## Os inimigos livres no começo da decisão, do mais avançado para o menos.
var livres: Array[Inimigo] = []
## `minimos[j * paradas.size() + i]`: um limite por baixo, só com linhas retas, da distância de
## alcance do livre `j` à parada `i` (a pé nunca é menos que em linha reta). Quem passa do raio por
## ele está fora, sem a conta a pé. As tabelas por par são planas: um elemento de um `Array` de
## `PackedFloat64Array` não aceita escrita no lugar.
var minimos := PackedFloat64Array()

var _mapa: Mapa
## Por livre, na ordem de `livres`: o ponto do caminho dele (no `s`), a `Posicao` a pé e o desvio
## (de quem saiu do caminho, a linha reta da posição real ao ponto do caminho; 0 no caminho).
var _caminho := PackedVector2Array()
var _onde: Array[Posicao] = []
var _desvio := PackedFloat64Array()
## Por par, no mesmo índice de `minimos`, calculadas sob demanda (negativas enquanto não): a pé e
## a distância de alcance.
var _a_pe := PackedFloat64Array()
var _distancia := PackedFloat64Array()
## Id da tropa -> índice da parada; montado na primeira consulta.
var _indice_da_tropa: Dictionary = {}
var _grupos_prontos := false


func _init(mapa: Mapa, paradas_do_passo: Array[Grupo], livres_do_passo: Array[Inimigo], em_marcha_do_passo: Array[Grupo] = []) -> void:
	_mapa = mapa
	paradas = paradas_do_passo
	em_marcha = em_marcha_do_passo
	livres = livres_do_passo
	for inimigo in livres:
		var no_caminho := _mapa.ponto_no_caminho(inimigo.rota, inimigo.s)
		var desvio := inimigo.pos.distance_to(no_caminho) if inimigo.fora_da_rota else 0.0
		_caminho.append(no_caminho)
		_onde.append(_mapa.posicao_do(inimigo))
		_desvio.append(desvio)
		for parada in paradas:
			var minimo := parada.ponto.distance_to(no_caminho) - desvio
			if inimigo.fora_da_rota:
				minimo = maxf(minimo, parada.ponto.distance_to(inimigo.pos))
			minimos.append(minimo)
	_a_pe.resize(minimos.size())
	_a_pe.fill(-1.0)
	_distancia.resize(minimos.size())
	_distancia.fill(-1.0)


## O livre `j` está ao alcance da parada `i` para quem tem este `raio`?
func ao_alcance(j: int, i: int, raio: float) -> bool:
	var limite := raio + Mapa.FOLGA_DO_ALCANCE
	return minimos[j * paradas.size() + i] <= limite and distancia(j, i) <= limite


## A distância de alcance do livre `j` à parada `i`: no caminho, a pé; fora dele, a maior entre a
## linha reta até a posição real e a pé menos o desvio.
func distancia(j: int, i: int) -> float:
	var k := j * paradas.size() + i
	var guardada := _distancia[k]
	if guardada < 0.0:
		guardada = a_pe(j, i) - _desvio[j]
		if livres[j].fora_da_rota:
			guardada = maxf(guardada, paradas[i].ponto.distance_to(livres[j].pos))
		_distancia[k] = guardada
	return guardada


## O mesmo que `ao_alcance` para um inimigo que não está entre os livres (o bloqueado, na ajuda),
## sem guardar a conta.
func ao_alcance_de(parada: Grupo, inimigo: Inimigo, raio: float) -> bool:
	var limite := raio + Mapa.FOLGA_DO_ALCANCE
	var no_caminho := _mapa.ponto_no_caminho(inimigo.rota, inimigo.s)
	var desvio := 0.0
	if inimigo.fora_da_rota:
		if parada.ponto.distance_to(inimigo.pos) > limite:
			return false
		desvio = inimigo.pos.distance_to(no_caminho)
	if parada.ponto.distance_to(no_caminho) - desvio > limite:
		return false
	return _mapa.distancia_a_pe(parada.tropa.ponto_de_defesa, _mapa.posicao_do(inimigo)) - desvio <= limite


## A distância a pé do livre `j` (pelo `s`) ao ponto de defesa da parada `i`.
func a_pe(j: int, i: int) -> float:
	var k := j * paradas.size() + i
	var guardada := _a_pe[k]
	if guardada < 0.0:
		guardada = _mapa.distancia_a_pe(paradas[i].tropa.ponto_de_defesa, _onde[j])
		_a_pe[k] = guardada
	return guardada


## O ponto do caminho do livre `j`, no `s` dele.
func caminho(j: int) -> Vector2:
	return _caminho[j]


## O índice da parada da tropa de id `id`; -1 se ela não está parada (saiu de campo ou anda).
func indice_da_tropa(id: int) -> int:
	if _indice_da_tropa.is_empty():
		for i in paradas.size():
			_indice_da_tropa[paradas[i].tropa.id] = i
	return _indice_da_tropa.get(id, -1)


## Calcula o círculo que cobre as unidades de cada tropa, parada ou em marcha (para a presa e
## para o arqueiro inimigo), uma vez.
func preparar_grupos() -> void:
	if _grupos_prontos:
		return
	_grupos_prontos = true
	for parada in paradas:
		_cobrir(parada)
	for andando in em_marcha:
		_cobrir(andando)


static func _cobrir(grupo: Grupo) -> void:
	var unidades := grupo.tropa.unidades
	for unidade in unidades:
		grupo.centro += unidade.pos
	grupo.centro /= unidades.size()
	for unidade in unidades:
		grupo.espalhamento = maxf(grupo.espalhamento, grupo.centro.distance_to(unidade.pos))
