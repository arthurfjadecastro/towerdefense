class_name EntradaDeOnda
extends RefCounted
## Um inimigo marcado para entrar: quem, por onde, de qual onda e quando.

var passo: int
## Número da onda, a partir de 1.
var onda: int
## Posição do grupo na ficha da onda.
var grupo: int
## Posição do inimigo dentro do grupo.
var k: int
var ficha: FichaUnidade
var rota: int


## Ordem total (sem empates): passo, onda, grupo, k. O sort do Godot não é estável.
func vem_antes_de(outra: EntradaDeOnda) -> bool:
	if passo != outra.passo:
		return passo < outra.passo
	if onda != outra.onda:
		return onda < outra.onda
	if grupo != outra.grupo:
		return grupo < outra.grupo
	return k < outra.k
