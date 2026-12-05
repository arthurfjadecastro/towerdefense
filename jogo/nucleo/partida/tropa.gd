class_name Tropa
extends RefCounted
## Um grupo de 2 a 10 unidades comprado de uma vez (GDD §5).

## Crescente a partir de 1.
var id: int
var unidades: Array[Unidade] = []
## Nesta história, sempre o portão.
var posicao: Posicao


## A composição, na ordem.
func fichas() -> Array[FichaUnidade]:
	var lista: Array[FichaUnidade] = []
	for unidade in unidades:
		lista.append(unidade.ficha)
	return lista


func custo() -> int:
	return Composicao.custo_de(fichas())
