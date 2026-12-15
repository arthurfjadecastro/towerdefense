## Três jeitos de pôr uma tropa do jogador num ponto, nos testes:
## - `comprar_e_mandar`: compra pela partida e dá a ordem de mover, como o jogador faz; a tropa caminha
##   do portão até o ponto, com o comando e a ordem no registro. Para quem depende da caminhada.
## - `mandar_a_comprada`: só a ordem, para a tropa comprada por outro caminho (preset, Repetir, painel do
##   castelo na tela).
## - `parar_no_ponto`: põe uma tropa que já existe parada no ponto, sem caminhada, comando nem ordem. Para
##   os testes da tela que só precisam dela parada fora do portão.
## O teste do ajudante é `nucleo/partida/test_tropa_no_ponto.gd`.


## Compra `unidades` pela partida e manda a tropa comprada para o ponto válido mais próximo de `ponto`.
## Devolve a `Recusa` da compra, se ela foi recusada (e aí ninguém é mandado); senão, a da ordem.
static func comprar_e_mandar(partida: Partida, unidades: Array[FichaUnidade], ponto: Vector2) -> StringName:
	var recusa := partida.comprar_tropa(unidades)
	if recusa != Recusa.NENHUMA:
		return recusa
	return mandar_a_comprada(partida, ponto)


## Manda a tropa comprada por último (a mais nova em campo) para o ponto válido mais próximo de `ponto`:
## para as compras que não passam por `comprar_tropa` (preset, Repetir, painel do castelo na tela).
## Devolve a `Recusa` da ordem; sem tropa em campo, `Recusa.TROPA_INEXISTENTE`.
static func mandar_a_comprada(partida: Partida, ponto: Vector2) -> StringName:
	if partida.tropas.em_campo.is_empty():
		return Recusa.TROPA_INEXISTENTE
	return partida.mover_tropa(partida.tropas.em_campo.back().id, ponto)


## Põe uma tropa que já existe (comprada pela partida ou pela tela) parada no ponto válido mais próximo
## de `ponto`, sem a caminhada e sem ordem: nenhum comando nem ordem de movimento no registro. O ponto
## de defesa, a vaga e o lugar das unidades ficam como em `Fabrica.tropa_parada`, que cria a tropa já
## parada num `Posicao`; aqui a tropa já existe e o ponto é o do toque, levado ao ponto válido. Devolve a
## tropa.
static func parar_no_ponto(partida: Partida, tropa: Tropa, ponto: Vector2) -> Tropa:
	var destino := partida.mapa.posicao_mais_proxima(ponto)
	partida.tropas.definir_ponto(tropa, destino)
	tropa.posicao = destino.copia()
	partida.tropas.colocar_no_lugar(tropa)
	return tropa
