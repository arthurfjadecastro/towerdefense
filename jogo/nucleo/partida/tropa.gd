class_name Tropa
extends RefCounted
## Um grupo de 2 a 10 unidades comprado de uma vez (GDD §5).

## Crescente a partir de 1.
var id: int
var unidades: Array[Unidade] = []
## Nasce no portão.
var posicao: Posicao
## Para onde a tropa foi mandada; depois de cada combate ela volta para cá (GDD §5.3).
var ponto_de_defesa: Posicao
## Lugar da tropa entre as que defendem o mesmo ponto (GDD §5.4); 0 até receber outra.
var vaga := 0
## Ids dos inimigos que ela soltou por ordem do jogador (GDD §11.5): ela e eles se ignoram.
## Cresce a cada ordem, sem repetir. Andando, ninguém sai por distância; parada no ponto, sai quem
## sai do alcance dela (`Retirada.podar`). Quem morre ou chega ao castelo sai sempre.
var recuando_de: Array[int] = []
## Fora do ponto de defesa, parou para lutar no caminho (GDD §5.3): decidido a cada passo, na
## decisão de bloqueios (`Retirada.marcar_quem_luta`); enquanto verdadeiro, ela não anda.
var lutando_no_caminho := false


## A composição, na ordem.
func fichas() -> Array[FichaUnidade]:
	var lista: Array[FichaUnidade] = []
	for unidade in unidades:
		lista.append(unidade.ficha)
	return lista


## A tropa anda em bloco único: vale a menor velocidade entre as unidades (GDD §5.2).
func velocidade() -> float:
	if unidades.is_empty():
		return 0.0
	var menor := INF
	for unidade in unidades:
		menor = minf(menor, unidade.ficha.velocidade)
	return menor


func custo() -> int:
	return Composicao.custo_de(fichas())
