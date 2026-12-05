class_name Composicao
extends RefCounted
## A tropa que o jogador está montando (GDD §5.1). O saldo não muda durante a montagem:
## a tela mostra o custo acumulado, abatido só ao confirmar.

## GDD §5: tropas de 2 a 10 unidades.
const MINIMO_DE_UNIDADES := 2
const MAXIMO_DE_UNIDADES := 10

## Na ordem em que foram escolhidas.
var unidades: Array[FichaUnidade] = []


## Falso, sem mudar nada, se está cheia, se a ficha é nula ou não é do jogador.
func adicionar(ficha: FichaUnidade) -> bool:
	if not _aceita(ficha):
		return false
	unidades.append(ficha)
	return true


func _aceita(ficha: FichaUnidade) -> bool:
	return ficha != null and ficha.lado == FichaUnidade.Lado.JOGADOR and unidades.size() < MAXIMO_DE_UNIDADES


func remover_ultima() -> void:
	if not unidades.is_empty():
		unidades.pop_back()


func limpar() -> void:
	unidades.clear()


func quantidade() -> int:
	return unidades.size()


func custo() -> int:
	return custo_de(unidades)


func pode_confirmar() -> bool:
	return e_valida(unidades)


## A carta fica vermelha quando isto é falso: a tropa está cheia, ou o saldo não cobre
## o acumulado mais esta unidade (GDD §5.1).
func cabe(ficha: FichaUnidade, saldo_de_comida: int) -> bool:
	if not _aceita(ficha):
		return false
	return custo() + ficha.custo_comida <= saldo_de_comida


## Vale a mesma regra para uma lista pronta (Repetir e presets usam).
static func e_valida(unidades_: Array[FichaUnidade]) -> bool:
	if unidades_.size() < MINIMO_DE_UNIDADES or unidades_.size() > MAXIMO_DE_UNIDADES:
		return false
	for ficha in unidades_:
		if ficha == null or ficha.lado != FichaUnidade.Lado.JOGADOR:
			return false
	return true


## Lista válida cujo custo cabe no saldo: o que Confirmar, Repetir e os presets exigem.
static func cabe_no_saldo(unidades_: Array[FichaUnidade], saldo_de_comida: int) -> bool:
	return e_valida(unidades_) and custo_de(unidades_) <= saldo_de_comida


static func custo_de(unidades_: Array[FichaUnidade]) -> int:
	var total := 0
	for ficha in unidades_:
		if ficha != null:
			total += ficha.custo_comida
	return total
