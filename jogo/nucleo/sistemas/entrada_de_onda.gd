class_name EntradaDeOnda
extends RefCounted
## Um inimigo marcado para entrar: quem, por onde, de qual onda, quando e em que velocidade marcha.

var passo: int
## Número da onda, a partir de 1.
var onda: int
## Posição do bloco entre os da onda, na ordem de `BlocosDaOnda.calcular` (#207, decisão #240).
var bloco: int
## Posição do grupo na ficha da onda.
var grupo: int
## Posição do inimigo dentro do grupo.
var k: int
var ficha: FichaUnidade
var rota: int
## A velocidade do bloco em que ele entra: a do inimigo mais lento do bloco (decisão #240).
var velocidade_de_marcha: float


## Ordem total (sem empates): passo, onda, bloco, grupo, k. O sort do Godot não é estável. O bloco
## vem antes do grupo para as entradas de um bloco virem seguidas, mesmo com outro bloco entrando no
## mesmo passo: as identidades dos inimigos de um bloco ficam seguidas.
func vem_antes_de(outra: EntradaDeOnda) -> bool:
	if passo != outra.passo:
		return passo < outra.passo
	if onda != outra.onda:
		return onda < outra.onda
	if bloco != outra.bloco:
		return bloco < outra.bloco
	if grupo != outra.grupo:
		return grupo < outra.grupo
	return k < outra.k
