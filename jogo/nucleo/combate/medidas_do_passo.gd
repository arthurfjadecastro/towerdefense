class_name MedidasDoPasso
extends RefCounted
## O que a decisão de bloqueios mede uma vez por passo e repassa a `Presas`, a `Arqueiros`, a
## `Passagens` e à `Retirada`: as tropas em campo, paradas no ponto ou em marcha, os inimigos livres
## e a distância a pé de cada par (tropa, inimigo), calculada só quando alguém precisa dela e uma
## vez só. E, para qualquer etapa do combate, as medidas que não dependem do passo: o contato do
## corpo a corpo (`em_contato`) e o alcance a pé de uma tropa até um inimigo (`alcanca`).
##
## Alcance da tropa (GDD §11.1; decisão #65: o corpo a corpo mede a pé), medido de onde ela está: o
## ponto de defesa, se parada nele; a posição atual, se anda [C] (a luta no caminho, GDD §5.3). No
## caminho, a pé até o inimigo, pelo `s`. Fora do caminho (decisão #64), em linha reta até a posição
## real dele, e também a pé, pelo `s`, menos o desvio (a linha reta da posição real ao ponto do
## caminho dele) [C]: assim o círculo da tropa vale, mas não alcança quem está numa rota vizinha.

## Uma tropa em campo, com o que o passo calcula dela uma vez, e quem dela pode ser alvo em linha
## reta (de uma presa, de um arqueiro inimigo, do raio de um inimigo na retirada).
class Grupo:
	var tropa: Tropa
	## Parada no ponto de defesa; senão, em marcha (anda ou parou para lutar no caminho).
	var no_ponto := false
	## De onde o alcance é medido: onde a tropa está (o ponto de defesa, se parada nele).
	var posicao: Posicao
	## A mesma, no mapa.
	var ponto: Vector2
	## As unidades que podem bloquear neste passo: vivas, com capacidade de bloqueio, sem inimigo
	## bloqueado. Quem decide é o `Combate`.
	var aptas: Array[Unidade] = []
	var raio_das_aptas := 0.0
	## O maior raio entre todas as unidades: o alcance da tropa no registro do bloqueio.
	var alcance := 0.0

	var _mapa: Mapa
	## O que só algumas etapas usam, medido na primeira consulta: o maior raio de quem atira e do
	## corpo a corpo, a falta até o portão e o círculo que cobre as unidades.
	var _raio_de_quem_atira := NAN
	var _raio_do_corpo_a_corpo := NAN
	var _falta := NAN
	var _centro := Vector2.ZERO
	var _espalhamento := 0.0
	var _coberto := false

	func _init(da_tropa: Tropa, mapa: Mapa) -> void:
		tropa = da_tropa
		_mapa = mapa
		posicao = tropa.posicao
		ponto = tropa.centro_do_alcance(mapa)
		for unidade in tropa.unidades:
			alcance = maxf(alcance, unidade.ficha.raio)

	## O maior raio entre as vivas que atiram (`Tropa.maior_raio`; -1 sem nenhuma).
	func raio_de_quem_atira() -> float:
		if is_nan(_raio_de_quem_atira):
			_raio_de_quem_atira = tropa.maior_raio(true)
		return _raio_de_quem_atira

	## O maior raio entre as vivas corpo a corpo (`Tropa.maior_raio`; -1 sem nenhuma).
	func raio_do_corpo_a_corpo() -> float:
		if is_nan(_raio_do_corpo_a_corpo):
			_raio_do_corpo_a_corpo = tropa.maior_raio(false)
		return _raio_do_corpo_a_corpo

	## A distância a pé de onde ela está até o portão.
	func falta() -> float:
		if is_nan(_falta):
			_falta = _mapa.distancia_a_pe(posicao, Posicao.no_castelo(_mapa.portao))
		return _falta

	## Pode ser alvo em linha reta: viva e a até `limite` de `p`. As consultas abaixo escrevem a
	## mesma conta em vez de chamá-la, como escrevem a do círculo das unidades (que fica todo além do
	## limite quando nenhuma unidade pode estar nele): rodam por inimigo, por tropa e por unidade em
	## todo passo, e cada chamada a mais pesa na carga.
	static func viva_no_raio(unidade: Unidade, p: Vector2, limite: float) -> bool:
		return unidade.vida > 0.0 and unidade.pos.distance_to(p) <= limite

	## Põe em `vivas` (esvaziada antes) as que podem ser alvo, na ordem da tropa. Quem chama
	## reaproveita a lista e pergunta antes `tem_viva_no_raio`, que não mexe em lista: a consulta roda
	## por inimigo e por tropa em todo passo, e quase sempre a tropa inteira está longe.
	func vivas_no_raio(p: Vector2, limite: float, vivas: Array[Unidade]) -> void:
		vivas.clear()
		if not _coberto:
			_cobrir()
		if _centro.distance_to(p) - _espalhamento > limite:
			return
		for unidade in tropa.unidades:
			if unidade.vida > 0.0 and unidade.pos.distance_to(p) <= limite:
				vivas.append(unidade)

	func tem_viva_no_raio(p: Vector2, limite: float) -> bool:
		if not _coberto:
			_cobrir()
		if _centro.distance_to(p) - _espalhamento > limite:
			return false
		for unidade in tropa.unidades:
			if unidade.vida > 0.0 and unidade.pos.distance_to(p) <= limite:
				return true
		return false

	## A mais próxima de `p` entre as que podem ser alvo (empate, menor id); nula se nenhuma.
	func mais_proxima_no_raio(p: Vector2, limite: float) -> Unidade:
		if not _coberto:
			_cobrir()
		if _centro.distance_to(p) - _espalhamento > limite:
			return null
		var escolhida: Unidade = null
		var menor := INF
		for unidade in tropa.unidades:
			if unidade.vida <= 0.0:
				continue
			var distancia := unidade.pos.distance_to(p)
			if distancia > limite:
				continue
			if distancia < menor or (distancia == menor and unidade.id < escolhida.id):
				escolhida = unidade
				menor = distancia
		return escolhida

	func _cobrir() -> void:
		_coberto = true
		var unidades := tropa.unidades
		if unidades.is_empty():
			return
		for unidade in unidades:
			_centro += unidade.pos
		_centro /= unidades.size()
		for unidade in unidades:
			_espalhamento = maxf(_espalhamento, _centro.distance_to(unidade.pos))


## As tropas em campo com unidades, na ordem de criação.
var grupos: Array[Grupo] = []
## Os inimigos livres no começo da decisão, do mais avançado para o menos. Sem grupos, na ordem de
## criação e sem nada medido: sem tropa, ninguém escolhe entre eles.
var livres: Array[Inimigo] = []
## `minimos[j * grupos.size() + i]`: um limite por baixo, só com linhas retas, da distância de
## alcance do livre `j` ao grupo `i` (a pé nunca é menos que em linha reta). Quem passa do raio por
## ele está fora, sem a conta a pé. As tabelas por par são planas: um elemento de um `Array` de
## `PackedFloat64Array` não aceita escrita no lugar.
var minimos := PackedFloat64Array()

var _mapa: Mapa
## Por livre, na ordem de `livres`: o ponto do caminho dele (no `s`), a `Posicao` a pé (medida na
## primeira conta a pé dele; nula até lá) e o desvio (de quem saiu do caminho, a linha reta da
## posição real ao ponto do caminho; 0 no caminho).
var _caminho := PackedVector2Array()
var _onde: Array[Posicao] = []
var _desvio := PackedFloat64Array()
## Por par, no mesmo índice de `minimos`, calculadas sob demanda (negativas enquanto não): a pé e
## a distância de alcance.
var _a_pe := PackedFloat64Array()
var _distancia := PackedFloat64Array()
## Id da tropa -> índice do grupo; montado na primeira consulta.
var _indice_da_tropa: Dictionary = {}


func _init(mapa: Mapa, grupos_do_passo: Array[Grupo], livres_do_passo: Array[Inimigo]) -> void:
	_mapa = mapa
	grupos = grupos_do_passo
	livres = livres_do_passo
	if grupos.is_empty():
		return
	for inimigo in livres:
		var no_caminho := _mapa.ponto_no_caminho_do(inimigo)
		var desvio := _desvio_de(inimigo, no_caminho)
		_caminho.append(no_caminho)
		_desvio.append(desvio)
		# A conta de `_minimo` escrita aqui, sem a chamada: roda por par (livre, tropa) em todo passo,
		# e a chamada pesa na carga.
		for grupo in grupos:
			var minimo := grupo.ponto.distance_to(no_caminho) - desvio
			if inimigo.fora_da_rota:
				minimo = maxf(minimo, grupo.ponto.distance_to(inimigo.pos))
			minimos.append(minimo)
	_onde.resize(livres.size())
	_a_pe.resize(minimos.size())
	_a_pe.fill(-1.0)
	_distancia.resize(minimos.size())
	_distancia.fill(-1.0)


## O livre `j` está ao alcance do grupo `i` para quem tem este `raio`?
func ao_alcance(j: int, i: int, raio: float) -> bool:
	var limite := raio + Mapa.FOLGA_DO_ALCANCE
	return minimos[j * grupos.size() + i] <= limite and distancia(j, i) <= limite


## A distância de alcance do livre `j` ao grupo `i` (`_distancia_de_alcance`), guardada.
func distancia(j: int, i: int) -> float:
	var k := j * grupos.size() + i
	var guardada := _distancia[k]
	if guardada < 0.0:
		guardada = _distancia_de_alcance(grupos[i].ponto, livres[j], a_pe(j, i), _desvio[j])
		_distancia[k] = guardada
	return guardada


## Contato [C]: o corpo a corpo bate a até `contato_corpo_a_corpo` da fase. Vale para o golpe, o
## revide, o arqueiro alcançado e a tropa que não abandona quem apanha.
static func em_contato(fase: FichaFase, unidade: Unidade, ponto_do_inimigo: Vector2) -> bool:
	return unidade.pos.distance_to(ponto_do_inimigo) <= fase.contato_corpo_a_corpo + Mapa.FOLGA_DO_ALCANCE


## O mesmo que `ao_alcance` para um inimigo que não está entre os livres (o bloqueado, na ajuda),
## sem guardar a conta.
func ao_alcance_de(grupo: Grupo, inimigo: Inimigo, raio: float) -> bool:
	return alcanca(_mapa, grupo.posicao, grupo.ponto, inimigo, raio)


## A mesma medida para uma tropa em `posicao` (`ponto` no mapa), sem guardar: para quem não está
## entre os livres e fora da decisão de bloqueios (a ordem do jogador).
static func alcanca(mapa: Mapa, posicao: Posicao, ponto: Vector2, inimigo: Inimigo, raio: float) -> bool:
	var limite := raio + Mapa.FOLGA_DO_ALCANCE
	var no_caminho := mapa.ponto_no_caminho_do(inimigo)
	var desvio := _desvio_de(inimigo, no_caminho)
	if _minimo(ponto, inimigo, no_caminho, desvio) > limite:
		return false
	return _distancia_de_alcance(ponto, inimigo, mapa.distancia_a_pe(posicao, mapa.posicao_do(inimigo)), desvio) <= limite


# As três partes da medida, as mesmas guardada (por livre e por par, no passo) e sem guardar.

## Fora do caminho, a linha reta da posição real ao ponto do caminho em `s` (`no_caminho`); no
## caminho, 0.
static func _desvio_de(inimigo: Inimigo, no_caminho: Vector2) -> float:
	return inimigo.pos.distance_to(no_caminho) if inimigo.fora_da_rota else 0.0


## Um limite por baixo da distância de alcance de quem está em `ponto`, só com linhas retas (a pé
## nunca é menos que em linha reta): quem passa do raio por ele está fora, sem a conta a pé.
static func _minimo(ponto: Vector2, inimigo: Inimigo, no_caminho: Vector2, desvio: float) -> float:
	var minimo := ponto.distance_to(no_caminho) - desvio
	if inimigo.fora_da_rota:
		minimo = maxf(minimo, ponto.distance_to(inimigo.pos))
	return minimo


## A distância de alcance de quem está em `ponto`, com a distância a pé (pelo `s`) já medida: no
## caminho, a pé; fora dele, a maior entre a linha reta até a posição real e a pé menos o desvio.
static func _distancia_de_alcance(ponto: Vector2, inimigo: Inimigo, a_pe_: float, desvio: float) -> float:
	var distancia_ := a_pe_ - desvio
	if inimigo.fora_da_rota:
		distancia_ = maxf(distancia_, ponto.distance_to(inimigo.pos))
	return distancia_


## A distância a pé do livre `j` (pelo `s`) até onde o grupo `i` está.
func a_pe(j: int, i: int) -> float:
	var k := j * grupos.size() + i
	var guardada := _a_pe[k]
	if guardada < 0.0:
		var onde := _onde[j]
		if onde == null:
			onde = _mapa.posicao_do(livres[j])
			_onde[j] = onde
		guardada = _mapa.distancia_a_pe(grupos[i].posicao, onde)
		_a_pe[k] = guardada
	return guardada


## O ponto do caminho do livre `j`, no `s` dele.
func caminho(j: int) -> Vector2:
	return _caminho[j]


## O índice do grupo da tropa de id `id`; -1 se ela saiu de campo.
func indice_da_tropa(id: int) -> int:
	if _indice_da_tropa.is_empty():
		for i in grupos.size():
			_indice_da_tropa[grupos[i].tropa.id] = i
	return _indice_da_tropa.get(id, -1)
