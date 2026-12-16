class_name Tropa
extends RefCounted
## Um grupo de 2 a 10 unidades comprado de uma vez (GDD §5).

## Crescente a partir de 1.
var id: int
var unidades: Array[Unidade] = []
## Nasce no portão.
var posicao: Posicao
## Para onde a tropa foi mandada; depois de cada combate ela volta para cá (GDD §5.3). Durante um
## contra-ataque é o ponto de encontro com o atirador, e o de antes fica em `ponto_de_volta`.
var ponto_de_defesa: Posicao
## Lugar da tropa entre as que defendem o mesmo ponto (GDD §5.4); 0 até receber outra.
var vaga := 0
## Id do inimigo da última ordem de ataque (#238); 0 = nenhum. No ponto de encontro, o bloqueio
## começa por ele. Sai com a ordem de mover e com a morte dele.
var alvo_da_ordem := 0
## O `alvo_da_ordem` veio de um contra-ataque (dado pelo jogo), não do jogador: não impede o
## contra-ataque seguinte (#264).
var alvo_do_contra_ataque := false
## O ponto de defesa de antes do contra-ataque (#280; GDD v0.11, §11.4: "Depois do contra-ataque, a tropa
## volta ao ponto de defesa"); nulo = não há volta pendente. Guardado quando o jogo dá o contra-ataque
## (`Tropas.contra_atacar`), e num contra-ataque em cadeia vale o primeiro. Sai com qualquer ordem do
## jogador e com a volta (`Tropas.voltar_dos_contra_ataques`).
var ponto_de_volta: Posicao
## Id da tropa com que esta vai se juntar (#264); 0 = nenhuma. Ao chegar ao ponto dela, as unidades
## desta passam para ela (`Tropas.juntar_as_que_chegaram`). Sai com outra ordem.
var juntar_com := 0


## A tropa do herói (#277): ele sozinho.
func e_heroi() -> bool:
	return unidades.size() == 1 and unidades[0].ficha.heroi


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


## Onde o raio dela é medido (GDD §11.1; decisão #105): o ponto de defesa, onde ela defende. Em
## marcha ela está fora do combate e não tem alcance em uso (#157) [C].
func centro_do_alcance(mapa: Mapa) -> Vector2:
	return mapa.ponto_de(ponto_de_defesa)


## Chegou ao ponto de defesa (e está nele).
func esta_no_ponto(mapa: Mapa) -> bool:
	return mapa.distancia_a_pe(posicao, ponto_de_defesa) <= Mapa.FOLGA_DA_CHEGADA


## `&"parada"` no ponto de defesa; fora dele, `&"andando"`: em marcha, ela anda todo passo e está
## fora do combate (#142 e #145; decidido no #156, opção A).
func situacao(mapa: Mapa) -> StringName:
	if esta_no_ponto(mapa):
		return &"parada"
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


func custo() -> int:
	return Composicao.custo_de(fichas())
