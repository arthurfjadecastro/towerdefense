class_name DirecaoDaArte
extends RefCounted
## As 8 direções da arte das unidades (#197), na ordem do empacotador (`tools/arte/empacotar.py`).
## No mapa, `+y` desce a tela, para o castelo e para a câmera: é `south`, a arte vista de frente;
## `+x` é `east`.

const SUL := 0
const SUDESTE := 1
const LESTE := 2
const NORDESTE := 3
const NORTE := 4
const NOROESTE := 5
const OESTE := 6
const SUDOESTE := 7
## Os nomes das pastas da arte, na ordem dos índices acima.
const NOMES := ["south", "south-east", "east", "north-east", "north", "north-west", "west",
		"south-west"]
## Vetor mais curto que isto não tem direção: fica a anterior.
const COMPRIMENTO_MINIMO := 0.0001


## O vetor de comprimento 1, no mapa, da direção `direcao`.
static func vetor(direcao: int) -> Vector2:
	return Vector2.from_angle(PI / 2.0 - direcao * PI / 4.0)


## A direção mais perto do vetor `vetor` do mapa; quase nulo, devolve `anterior`.
static func de(vetor: Vector2, anterior: int) -> int:
	if vetor.length_squared() < COMPRIMENTO_MINIMO * COMPRIMENTO_MINIMO:
		return anterior
	# O ângulo cresce de leste (0) para sul (90°); a ordem da arte começa no sul e gira para leste.
	var oitavos := roundi((PI / 2.0 - vetor.angle()) / (PI / 4.0))
	return posmod(oitavos, NOMES.size())
