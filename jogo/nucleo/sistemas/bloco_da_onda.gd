class_name BlocoDaOnda
extends RefCounted
## Inimigos iguais de um grupo que entram juntos, no mesmo passo, por uma rota (#207; `BlocosDaOnda`).

var rota: int
## Posição do grupo na lista da onda.
var grupo: int
var quantidade: int
## Segundos desde o começo da onda.
var instante: float
## Posição, dentro do grupo, do primeiro inimigo do bloco: os do bloco são `primeiro_k` em diante.
var primeiro_k: int
## Posição do bloco entre os da rota (a partir de 0): desempata dois blocos no mesmo instante.
var ordem_na_rota: int


## Ordem total: instante, rota, grupo, ordem na rota. O sort do Godot não é estável.
func vem_antes_de(outro: BlocoDaOnda) -> bool:
	if instante != outro.instante:
		return instante < outro.instante
	if rota != outro.rota:
		return rota < outro.rota
	if grupo != outro.grupo:
		return grupo < outro.grupo
	return ordem_na_rota < outro.ordem_na_rota
