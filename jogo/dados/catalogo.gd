class_name Catalogo
extends RefCounted
## Porta de entrada das fichas de dados. As regras recebem fichas prontas;
## só quem monta a partida (ou um teste) chama o catálogo.

const TROPAS: Array[StringName] = [&"infantaria", &"arqueiro", &"cavalaria"]
const INIMIGOS: Array[StringName] = [
	&"fraco_infantaria_1", &"fraco_infantaria_2", &"fraco_infantaria_3",
	&"fraco_arqueiro_1", &"fraco_arqueiro_2", &"fraco_arqueiro_3",
	&"fraco_cavalaria_1", &"fraco_cavalaria_2", &"fraco_cavalaria_3",
]

const FASES: Array[StringName] = [&"praia_de_troia"]

const _PASTA_TROPAS := "res://dados/unidades/%s.tres"
const _PASTA_INIMIGOS := "res://dados/inimigos/%s.tres"
const _TORRE := "res://dados/torres/torre.tres"
const _PASTA_FASES := "res://dados/fases/%s.tres"


## Ficha de uma tropa do jogador ou de um inimigo, ou nulo se o id não existe.
static func unidade(id: StringName) -> FichaUnidade:
	if TROPAS.has(id):
		return load(_PASTA_TROPAS % id) as FichaUnidade
	if INIMIGOS.has(id):
		return load(_PASTA_INIMIGOS % id) as FichaUnidade
	return null


static func torre() -> FichaTorre:
	return load(_TORRE) as FichaTorre


## Ficha de uma fase, ou nulo se o id não existe.
static func fase(id: StringName) -> FichaFase:
	if FASES.has(id):
		return load(_PASTA_FASES % id) as FichaFase
	return null
