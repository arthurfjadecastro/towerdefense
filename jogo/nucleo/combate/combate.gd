class_name Combate
extends RefCounted
## Combate mínimo (GDD §11, etapa mínima do §2.6): um bloqueador por inimigo. Só muda o que é
## de combate: alvo, bloqueador, espera, vida e a posição das unidades. A `Partida` chama as
## etapas na ordem do passo.

## Folga das contas com `Vector2`, que é de precisão simples: sem ela, um erro de arredondamento
## custaria um passo a mais na chegada ao lugar. É 1/10 000 de u, invisível no jogo.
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


## Um passo de movimento das unidades: cada uma anda em linha reta para o seu lugar no bloco.
## O lugar anda junto com a tropa, e a unidade é pelo menos tão rápida quanto a tropa.
func mover_unidades(tropas: Tropas, _inimigos: Array[Inimigo]) -> void:
	for tropa in tropas.em_campo:
		var lugares := tropas.lugares(tropa, _mapa)
		for i in tropa.unidades.size():
			var unidade := tropa.unidades[i]
			unidade.pos = _aproximar(unidade.pos, lugares[i], _passo_de(unidade.ficha))


## Distância que quem tem esta ficha anda num passo.
func _passo_de(ficha: FichaUnidade) -> float:
	return ficha.velocidade * _fase.velocidade_base * Relogio.DURACAO_DO_PASSO


## Anda `passo` de `de` rumo a `para`, em linha reta, sem passar dele.
static func _aproximar(de: Vector2, para: Vector2, passo: float) -> Vector2:
	var distancia := de.distance_to(para)
	if distancia <= passo + FOLGA:
		return para
	return de + (para - de) / distancia * passo
