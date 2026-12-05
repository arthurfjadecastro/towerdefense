class_name Composicao
extends RefCounted
## A tropa que o jogador está montando (GDD §5.1). O saldo não muda durante a montagem:
## a tela mostra o custo acumulado, abatido só ao confirmar.

## GDD §5: tropas de 2 a 10 unidades.
const MINIMO_DE_UNIDADES := 2
const MAXIMO_DE_UNIDADES := 10
## Por que mais uma unidade não entra (`motivo_de_nao_caber`); vazio quando entra.
const CHEIA := &"cheia"
const SEM_SALDO := &"sem_saldo"
const FICHA_INVALIDA := &"ficha_invalida"

## Na ordem em que foram escolhidas.
var unidades: Array[FichaUnidade] = []


## Falso, sem mudar nada, se está cheia, se a ficha é nula ou não é do jogador.
func adicionar(ficha: FichaUnidade) -> bool:
	if not _aceita(ficha):
		return false
	unidades.append(ficha)
	return true


func _aceita(ficha: FichaUnidade) -> bool:
	return _motivo_de_nao_aceitar(unidades, ficha) == &""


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


## Falso quando a tropa está cheia, ou o saldo não cobre o acumulado mais esta unidade (GDD §5.1).
func cabe(ficha: FichaUnidade, saldo_de_comida: int) -> bool:
	return motivo_de_nao_caber(unidades, ficha, saldo_de_comida) == &""


## Por que mais uma unidade desta ficha não entra em `unidades_` (GDD §5.1): `&""` (entra),
## `CHEIA` (a carta fica desligada), `SEM_SALDO` (o saldo não cobre o acumulado mais ela: a carta
## fica vermelha) ou `FICHA_INVALIDA` (nula ou do inimigo). Cheia vem antes do saldo.
static func motivo_de_nao_caber(unidades_: Array[FichaUnidade], ficha: FichaUnidade, saldo_de_comida: int) -> StringName:
	var motivo := _motivo_de_nao_aceitar(unidades_, ficha)
	if motivo != &"":
		return motivo
	if custo_de(unidades_) + ficha.custo_comida > saldo_de_comida:
		return SEM_SALDO
	return &""


static func _motivo_de_nao_aceitar(unidades_: Array[FichaUnidade], ficha: FichaUnidade) -> StringName:
	if ficha == null or ficha.lado != FichaUnidade.Lado.JOGADOR:
		return FICHA_INVALIDA
	if unidades_.size() >= MAXIMO_DE_UNIDADES:
		return CHEIA
	return &""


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
