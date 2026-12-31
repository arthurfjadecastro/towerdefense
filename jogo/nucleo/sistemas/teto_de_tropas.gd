class_name TetoDeTropas
extends RefCounted
## O teto de tropas (pedido do John em 26/12/2026, GDD §6.6): quantas unidades do jogador podem estar vivas em
## campo. Começa no da fase e sobe com a tecnologia de cada era que a tem, comprada uma vez, em ordem, com
## Ouro; a era só a libera. Quem conta as unidades são as `Tropas`.

## Vagas quando a fase não tem teto.
const SEM_LIMITE := 1 << 30

## Quantas ampliações já foram compradas.
var compradas := 0

var _fase: FichaFase
var _registro: Registro


func _init(fase: FichaFase, registro: Registro) -> void:
	_fase = fase
	_registro = registro


## Quantas unidades cabem em campo agora; 0: sem teto.
func atual() -> int:
	return teto_com(_fase, compradas)


## O teto da fase com `quantas` ampliações compradas.
static func teto_com(fase: FichaFase, quantas: int) -> int:
	var teto := fase.teto_de_tropas
	if teto <= 0:
		return 0
	for n in eras_com_ampliacao(fase).slice(0, quantas):
		teto = fase.eras[n - 1].teto_de_tropas
	return teto


## As eras (a partir de 1) que têm a tecnologia, na ordem em que se compram.
static func eras_com_ampliacao(fase: FichaFase) -> Array[int]:
	var lista: Array[int] = []
	if fase.teto_de_tropas <= 0:
		return lista
	for i in fase.eras.size():
		if fase.eras[i].teto_de_tropas > 0:
			lista.append(i + 1)
	return lista


## A era da próxima ampliação a comprar, ou 0 se não há mais.
func era_da_proxima() -> int:
	var eras := eras_com_ampliacao(_fase)
	return eras[compradas] if compradas < eras.size() else 0


## Por que `ampliar` recusaria agora, nesta ordem: não há mais, falta a era, falta o Ouro.
func recusa_de_ampliar(economia: Economia, era: int) -> StringName:
	var da_proxima := era_da_proxima()
	if da_proxima == 0:
		return Recusa.NIVEL_MAXIMO
	if era < da_proxima:
		return Recusa.ERA_INSUFICIENTE
	if not economia.pode_pagar_ouro(_fase.eras[da_proxima - 1].custo_do_teto):
		return Recusa.SEM_OURO
	return Recusa.NENHUMA


## Paga a próxima ampliação; o teto novo vale na hora. Devolve uma `Recusa`.
func ampliar(economia: Economia, era: int) -> StringName:
	var recusa := recusa_de_ampliar(economia, era)
	if recusa != Recusa.NENHUMA:
		return recusa
	var custo := _fase.eras[era_da_proxima() - 1].custo_do_teto
	var pagou := economia.pagar_ouro(custo)
	assert(pagou, "o Ouro foi conferido antes: cobre o custo")
	compradas += 1
	_registro.registrar_ampliacao_do_teto(custo)
	return Recusa.NENHUMA
