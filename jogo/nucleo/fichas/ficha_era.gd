class_name FichaEra
extends Resource
## Uma era do castelo (#272, GDD §8). A primeira da fase é a de começo (custo e obra sem uso). A era
## não muda números: libera evoluções (as fichas delas dizem a era que exigem).

@export var nome: String
## Ouro pago no toque para chegar a esta era a partir da anterior.
@export var custo_ouro: int
## Quantos inimigos abatidos, somados desde o começo da partida, a era pede além do Ouro (pedido do John em
## 27/12/2026). 0: só o Ouro.
@export var abates_para_evoluir: int = 0
## Duração da obra: a era só vale no fim dela; o jogo segue enquanto isso.
@export var segundos_da_obra: float
## A tecnologia do teto de tropas desta era (pedido do John em 26/12/2026, GDD §6.6): quantas unidades cabem em
## campo depois de comprada, e o Ouro dela. Teto 0: a era não tem essa tecnologia.
@export var teto_de_tropas: int = 0
@export var custo_do_teto: int = 0
## O que a era libera, em texto, para o painel do castelo.
@export var libera: String
