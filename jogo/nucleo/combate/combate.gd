class_name Combate
extends RefCounted
## Combate mínimo (GDD §11, etapa mínima do §2.6): um bloqueador por inimigo. Só muda o que é
## de combate: alvo, bloqueador, espera, vida e a posição das unidades. A `Partida` chama as
## etapas na ordem do passo.

## Corpo a corpo bate a até 1 u do alvo [C].
const CONTATO := 1.0
## Folga das comparações de distância: `Vector2` é de precisão simples e o `s` do inimigo soma
## 0,05 a cada passo; sem ela, um erro de arredondamento atrasaria em um passo a chegada ao
## lugar, o contato ou a entrada no raio. É 1/10 000 de u, invisível no jogo.
const FOLGA := 0.0001

var _mapa: Mapa
var _fase: FichaFase


func _init(mapa: Mapa, fase: FichaFase) -> void:
	_mapa = mapa
	_fase = fase


## Põe as unidades da tropa nos seus lugares do bloco, sem caminhar: é onde elas nascem.
func colocar_no_lugar(tropas: Tropas, tropa: Tropa) -> void:
	var lugares := tropas.lugares(tropa, _mapa)
	for i in tropa.unidades.size():
		tropa.unidades[i].pos = lugares[i]


## Decide quem bloqueia quem (GDD §11.3): os inimigos livres, do mais avançado para o menos,
## ficam cada um com a unidade mais próxima entre as que podem bloqueá-lo. O excedente segue
## a rota (GDD §5.6). O bloqueado para de andar já neste passo, mesmo com o bloqueador longe.
func decidir_bloqueios(tropas: Tropas, inimigos: Array[Inimigo]) -> void:
	for inimigo in _livres_do_mais_avancado(inimigos):
		var ponto := _ponto_do(inimigo)
		var escolhida: Unidade = null
		var menor := INF
		for tropa in tropas.em_campo:
			if not tropas.esta_no_ponto(tropa, _mapa):
				continue
			for unidade in tropa.unidades:
				if not _pode_bloquear(unidade) or not ao_alcance(tropa, unidade, inimigo):
					continue
				var distancia := unidade.pos.distance_to(ponto)
				if distancia < menor or (distancia == menor and unidade.id < escolhida.id):
					escolhida = unidade
					menor = distancia
		if escolhida != null:
			escolhida.alvo = inimigo.id
			inimigo.bloqueador = escolhida.id


## O raio da unidade parte do ponto de defesa da tropa, não de onde ela está [C], e o corpo a
## corpo mede a pé (GDD §11.1): a tropa na vaga do lado alcança igual à do meio.
func ao_alcance(tropa: Tropa, unidade: Unidade, inimigo: Inimigo) -> bool:
	var onde := Posicao.na_rota(inimigo.rota, inimigo.s)
	return _mapa.distancia_a_pe(tropa.ponto_de_defesa, onde) <= unidade.ficha.raio + FOLGA


## Um passo de movimento das unidades. Com alvo, a unidade anda em linha reta até o contato com
## ele; sem alvo, para o seu lugar no bloco. O lugar anda junto com a tropa, e a unidade é pelo
## menos tão rápida quanto a tropa.
func mover_unidades(tropas: Tropas, inimigos: Array[Inimigo]) -> void:
	var por_id := _inimigos_por_id(inimigos)
	for tropa in tropas.em_campo:
		var lugares := tropas.lugares(tropa, _mapa)
		for i in tropa.unidades.size():
			var unidade := tropa.unidades[i]
			var passo := _passo_de(unidade.ficha)
			if por_id.has(unidade.alvo):
				unidade.pos = _aproximar(unidade.pos, _ponto_do(por_id[unidade.alvo]), passo, CONTATO)
			else:
				unidade.pos = _aproximar(unidade.pos, lugares[i], passo)


## Só bloqueia quem está vivo, tem capacidade de bloqueio e ainda não bloqueia ninguém: uma
## unidade segura um inimigo por vez nesta etapa (todas as fichas do Marco 1 têm bloqueio 0 ou 1).
func _pode_bloquear(unidade: Unidade) -> bool:
	return unidade.vida > 0.0 and unidade.ficha.bloqueio >= 1 and unidade.alvo == 0


## Os inimigos sem bloqueador, do mais avançado (menor distância até o fim da própria rota)
## para o menos; empate, menor id.
func _livres_do_mais_avancado(inimigos: Array[Inimigo]) -> Array[Inimigo]:
	var livres: Array[Inimigo] = []
	for inimigo in inimigos:
		if inimigo.bloqueador == 0:
			livres.append(inimigo)
	livres.sort_custom(func(a: Inimigo, b: Inimigo) -> bool:
		var falta_a := _mapa.rotas[a.rota].comprimento - a.s
		var falta_b := _mapa.rotas[b.rota].comprimento - b.s
		if falta_a != falta_b:
			return falta_a < falta_b
		return a.id < b.id)
	return livres


## Só para consulta por id; nunca percorrido.
func _inimigos_por_id(inimigos: Array[Inimigo]) -> Dictionary:
	var por_id: Dictionary = {}
	for inimigo in inimigos:
		por_id[inimigo.id] = inimigo
	return por_id


func _ponto_do(inimigo: Inimigo) -> Vector2:
	return _mapa.rotas[inimigo.rota].ponto_em(inimigo.s)


## Distância que quem tem esta ficha anda num passo.
func _passo_de(ficha: FichaUnidade) -> float:
	return ficha.velocidade * _fase.velocidade_base * Relogio.DURACAO_DO_PASSO


## Anda `passo` de `de` rumo a `para`, em linha reta, e para a `parar_a` de distância dele.
## Quem já está a essa distância, ou menos, não se mexe.
static func _aproximar(de: Vector2, para: Vector2, passo: float, parar_a: float = 0.0) -> Vector2:
	var distancia := de.distance_to(para)
	var falta := distancia - parar_a
	if falta <= 0.0:
		return de
	if falta <= passo + FOLGA:
		return para + (de - para) / distancia * parar_a
	return de + (para - de) / distancia * passo
