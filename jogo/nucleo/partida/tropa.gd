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
## sai do alcance dela ou é pego por outra tropa (`Retirada.podar`). Quem morre ou chega ao castelo
## sai sempre. Só leitura: muda por `recuar_de` e `deixar_de_recuar`, que mantêm o conjunto de
## consulta junto. A ordem da lista é a das ordens.
var recuando_de: Array[int] = []
## Fora do ponto de defesa, parou para lutar no caminho (GDD §5.3): decidido a cada passo, na
## decisão de bloqueios (`Retirada.marcar_quem_luta`); enquanto verdadeiro, ela não anda.
var lutando_no_caminho := false

## Os ids de `recuando_de`, só para consulta (id -> true; nunca percorrido).
var _recuando: Dictionary = {}


## A composição, na ordem.
func fichas() -> Array[FichaUnidade]:
	var lista: Array[FichaUnidade] = []
	for unidade in unidades:
		lista.append(unidade.ficha)
	return lista


## O alcance de quem atira nela, em linha reta (GDD §11.4): o maior raio entre as vivas; 0 se não
## tem quem atire. É o que a tela mostra.
func alcance_de_quem_atira() -> float:
	return maxf(maior_raio(true), 0.0)


## O alcance do corpo a corpo dela, a pé (GDD §11.1): o maior raio entre as vivas; 0 se não tem.
func alcance_do_corpo_a_corpo() -> float:
	return maxf(maior_raio(false), 0.0)


## Onde o raio dela é medido agora (GDD §11.1 e §5.3): onde ela está. Parada, é o ponto de defesa;
## andando ou lutando no caminho, a posição atual.
func centro_do_alcance(mapa: Mapa) -> Vector2:
	return mapa.ponto_de(posicao)


## Chegou ao ponto de defesa (e está nele).
func esta_no_ponto(mapa: Mapa) -> bool:
	return mapa.distancia_a_pe(posicao, ponto_de_defesa) <= Mapa.FOLGA_DA_CHEGADA


## `&"parada"` no ponto de defesa; fora dele, `&"lutando_no_caminho"` se parou para lutar (GDD
## §5.3), `&"recuando"` se anda ignorando quem soltou (GDD §11.5) e `&"andando"` se só anda.
## Parada para lutar não está andando, tenha ou não quem ignorar.
func situacao(mapa: Mapa) -> StringName:
	if esta_no_ponto(mapa):
		return &"parada"
	if lutando_no_caminho:
		return &"lutando_no_caminho"
	if not recuando_de.is_empty():
		return &"recuando"
	return &"andando"


## O maior raio entre as unidades vivas dela que atiram (`atiram`) ou que lutam corpo a corpo; -1
## se não tem nenhuma viva dessa medida (a regra separa "ninguém" de uma unidade de raio 0).
func maior_raio(atiram: bool) -> float:
	var maior := -1.0
	for unidade in unidades:
		if unidade.vida > 0.0 and unidade.ficha.e_corpo_a_corpo() != atiram:
			maior = maxf(maior, unidade.ficha.raio)
	return maior


## A tropa anda em bloco único: vale a menor velocidade entre as unidades (GDD §5.2).
func velocidade() -> float:
	if unidades.is_empty():
		return 0.0
	var menor := INF
	for unidade in unidades:
		menor = minf(menor, unidade.ficha.velocidade)
	return menor


## Ela recua do inimigo de id `id`?
func recua_de(id: int) -> bool:
	return _recuando.has(id)


func recuar_de(id: int) -> void:
	if not _recuando.has(id):
		_recuando[id] = true
		recuando_de.append(id)


func deixar_de_recuar(id: int) -> void:
	if _recuando.erase(id):
		recuando_de.erase(id)


func custo() -> int:
	return Composicao.custo_de(fichas())
