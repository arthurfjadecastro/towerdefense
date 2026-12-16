class_name FichaEra
extends Resource
## Uma era do castelo (#272, GDD §8). A primeira da fase é a de começo (custo e obra sem uso). A era
## não muda números: libera evoluções (as fichas delas dizem a era que exigem).

@export var nome: String
## Ouro pago no toque para chegar a esta era a partir da anterior.
@export var custo_ouro: int
## Duração da obra: a era só vale no fim dela; o jogo segue enquanto isso.
@export var segundos_da_obra: float
## O que a era libera, em texto, para o painel do castelo.
@export var libera: String
