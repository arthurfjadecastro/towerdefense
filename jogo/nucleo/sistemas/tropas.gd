class_name Tropas
extends RefCounted
## As tropas do jogador em campo e a última composição comprada (GDD §5.1).

## Na ordem de criação.
var em_campo: Array[Tropa] = []
## Vazia até a primeira compra.
var ultima_composicao: Array[FichaUnidade] = []

var _proximo_id_de_tropa := 1
var _proximo_id_de_unidade := 1


## Cria a tropa e as suas unidades e guarda cópia da lista como última composição.
func criar(unidades: Array[FichaUnidade], posicao: Posicao) -> Tropa:
	var tropa := Tropa.new()
	tropa.id = _proximo_id_de_tropa
	_proximo_id_de_tropa += 1
	tropa.posicao = posicao
	for ficha in unidades:
		var unidade := Unidade.new()
		unidade.id = _proximo_id_de_unidade
		_proximo_id_de_unidade += 1
		unidade.ficha = ficha
		unidade.vida = ficha.vida
		unidade.tropa = tropa.id
		tropa.unidades.append(unidade)
	em_campo.append(tropa)
	ultima_composicao = unidades.duplicate()
	return tropa


func tem_ultima() -> bool:
	return not ultima_composicao.is_empty()


## Nulo se não existe.
func por_id(id: int) -> Tropa:
	for tropa in em_campo:
		if tropa.id == id:
			return tropa
	return null
