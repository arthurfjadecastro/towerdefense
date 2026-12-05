class_name Unidade
extends RefCounted
## Um combatente do jogador.

## Crescente a partir de 1, na ordem de criação, entre todas as tropas.
var id: int
var ficha: FichaUnidade
## Começa em `ficha.vida`.
var vida: float
## Id da tropa a que pertence.
var tropa: int
