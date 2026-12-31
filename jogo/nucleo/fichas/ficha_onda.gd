class_name FichaOnda
extends Resource
## Uma onda de inimigos: os grupos que a formam (GDD §12).

@export var grupos: Array[FichaGrupoDeOnda]
## Quantos segundos a onda dura até a seguinte começar; os blocos dela entram dentro desse tempo. 0: a
## `FichaFase.espera_entre_ondas` (pedido do John, 27/12/2026: as ondas finais vêm mais juntas).
@export var duracao: float = 0.0
## A rota do ataque pesado (pedido do John, 27/12/2026: "pressão maior em uma rota"), que a tela avisa antes; -1: a
## onda não tem. Quantos inimigos vêm por ela quem diz são os grupos.
@export var rota_pesada: int = -1
## Máximo de inimigos num pelotão desta onda. 0: o `FichaFase.tamanho_do_bloco`.
@export var tamanho_do_bloco: int = 0
## Os avulsos (`AvulsosDaOnda`) desta onda saíram dos pelotões dela, em vez de somar (pedido do John, 30/12/2026): rendem o
## Ouro que renderiam lá.
@export var avulsos_rendem_ouro: bool = false


## Soma de quantidade × pontos do inimigo: o orçamento da onda (GDD §12).
func pontos() -> int:
	var total := 0
	for grupo in grupos:
		total += grupo.quantidade * grupo.inimigo.pontos_de_onda
	return total


## O que a onda rende em abates (GDD §4.2), base do extra da antecipação.
func comida_em_abates() -> int:
	var total := 0
	for grupo in grupos:
		total += grupo.quantidade * grupo.inimigo.comida_por_abate
	return total


func ouro_em_abates() -> int:
	var total := 0
	for grupo in grupos:
		total += grupo.quantidade * grupo.inimigo.ouro_por_abate
	return total


## O chefe da onda (#278), ou nulo: a onda dele é avisada antes.
func chefe() -> FichaUnidade:
	for grupo in grupos:
		if grupo.quantidade > 0 and grupo.inimigo != null and grupo.inimigo.chefe:
			return grupo.inimigo
	return null


## A rota por onde vem o chefe da onda (#279), ou -1 sem chefe.
func rota_do_chefe() -> int:
	for grupo in grupos:
		if grupo.quantidade > 0 and grupo.inimigo != null and grupo.inimigo.chefe:
			return grupo.rota
	return -1


func quantidade_total() -> int:
	var total := 0
	for grupo in grupos:
		total += grupo.quantidade
	return total
