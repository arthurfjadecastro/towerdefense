class_name BlocoDaOnda
extends RefCounted
## Inimigos que entram juntos, no mesmo passo, por uma rota, e andam juntos na velocidade do mais
## lento deles (#207, decisão #240, opção C; `BlocosDaOnda`). Pode juntar inimigos de vários grupos
## da onda: uma parte por grupo, na ordem da lista da onda.


## Os inimigos de um grupo da onda dentro de um bloco.
class Parte:
	extends RefCounted
	## Posição do grupo na lista da onda.
	var grupo: int
	var quantidade: int
	## Posição, dentro do grupo, do primeiro inimigo da parte: os dela são `primeiro_k` em diante.
	var primeiro_k: int


var rota: int
## Segundos desde o começo da onda.
var instante: float
## A velocidade de marcha de todos os inimigos do bloco: a menor `velocidade` das fichas dele.
var velocidade: float
## Uma por grupo presente no bloco, na ordem da lista da onda.
var partes: Array[Parte] = []
## Posição do bloco entre os da rota (a partir de 0): desempata dois blocos no mesmo instante.
var ordem_na_rota: int


## Quantos inimigos o bloco tem: a soma das partes.
func quantidade() -> int:
	var soma := 0
	for parte in partes:
		soma += parte.quantidade
	return soma


## Ordem total: instante, rota, ordem na rota. O sort do Godot não é estável.
func vem_antes_de(outro: BlocoDaOnda) -> bool:
	if instante != outro.instante:
		return instante < outro.instante
	if rota != outro.rota:
		return rota < outro.rota
	return ordem_na_rota < outro.ordem_na_rota
