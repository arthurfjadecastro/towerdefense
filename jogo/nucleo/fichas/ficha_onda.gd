class_name FichaOnda
extends Resource
## Uma onda de inimigos: os grupos que a formam (GDD §12).

@export var grupos: Array[FichaGrupoDeOnda]


## Soma de quantidade × pontos do inimigo: o orçamento da onda (GDD §12).
func pontos() -> int:
	var total := 0
	for grupo in grupos:
		total += grupo.quantidade * grupo.inimigo.pontos_de_onda
	return total


## O que a onda rende em abates (GDD §4.2), base do extra da antecipação. Com a fase, o que o abate
## rende nela (`FichaFase.multiplicador_de_abate`); sem ela, o da ficha.
func comida_em_abates(fase: FichaFase = null) -> int:
	var total := 0
	for grupo in grupos:
		var cada := fase.comida_do_abate(grupo.inimigo) if fase != null else grupo.inimigo.comida_por_abate
		total += grupo.quantidade * cada
	return total


func ouro_em_abates(fase: FichaFase = null) -> int:
	var total := 0
	for grupo in grupos:
		var cada := fase.ouro_do_abate(grupo.inimigo) if fase != null else grupo.inimigo.ouro_por_abate
		total += grupo.quantidade * cada
	return total


func quantidade_total() -> int:
	var total := 0
	for grupo in grupos:
		total += grupo.quantidade
	return total
