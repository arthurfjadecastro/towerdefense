class_name EntradaDeOnda
extends RefCounted
## Um inimigo marcado para entrar: quem, por onde, de qual onda, quando e em que velocidade marcha.

var passo: int
## Número da onda, a partir de 1.
var onda: int
## Posição do bloco entre os da onda, na ordem de `BlocosDaOnda.calcular` (#207, decisão #240).
var bloco: int
## Lugar no pelotão (a falange, pedido do John em 18/12/2026): a ordem de entrada dentro do bloco,
## a frente corpo a corpo, os arqueiros atrás e o chefe por último. A fileira é `lugar / unidades_por_fileira`.
var lugar: int
## Posição do grupo na ficha da onda.
var grupo: int
## Posição do inimigo dentro do grupo.
var k: int
var ficha: FichaUnidade
var rota: int
## A velocidade do bloco em que ele entra: a do inimigo mais lento do bloco (decisão #240).
var velocidade_de_marcha: float
## Um inimigo sozinho entre os pelotões, além dos da onda (`AvulsosDaOnda`).
var avulso := false
## O abate dele rende Ouro; o avulso só rende na onda em que saiu dos pelotões (`FichaOnda.avulsos_rendem_ouro`).
var rende_ouro := true


## Ordem total (sem empates): passo, onda, bloco, lugar, grupo, k. O sort do Godot não é estável. O bloco
## vem antes do grupo para as entradas de um bloco virem seguidas, mesmo com outro bloco entrando no
## mesmo passo: as identidades dos inimigos de um bloco ficam seguidas.
func vem_antes_de(outra: EntradaDeOnda) -> bool:
	if passo != outra.passo:
		return passo < outra.passo
	if onda != outra.onda:
		return onda < outra.onda
	if bloco != outra.bloco:
		return bloco < outra.bloco
	if lugar != outra.lugar:
		return lugar < outra.lugar
	if grupo != outra.grupo:
		return grupo < outra.grupo
	return k < outra.k
