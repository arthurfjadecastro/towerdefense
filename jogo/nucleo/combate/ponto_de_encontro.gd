class_name PontoDeEncontro
extends RefCounted
## Para onde a ordem de ataque manda a tropa (#238; opção A do John, 12/12/2026: calculado uma vez, na
## hora da ordem, sem perseguir). O inimigo anda no caminho dele (rota e travessia até o portão); a tropa
## vai pelo caminho a pé de sempre (`Mapa.andar`), sem cortar o mapa.
## - Corpo a corpo (a tropa tem alguma unidade viva corpo a corpo): o primeiro ponto do caminho do
##   inimigo, a partir de onde ele está, a que a tropa chega antes dele, ou junto.
## - Só quem atira: com o inimigo já a um raio dela, a pé (o maior raio de quem atira), onde ela está;
##   senão, o primeiro ponto do caminho em que ela já está parada quando o inimigo chega a um raio.
## - Inimigo parado (bloqueado, ou fora do caminho lutando): onde ele está; quem só atira, a um raio
##   dele, do lado mais perto da tropa.
## - Sem encontro antes do portão: o portão.
## A procura anda de `PASSO_DA_PROCURA` em `PASSO_DA_PROCURA` u.

## Um passo do inimigo de velocidade 1 (0,05 u): mais fino que isso o jogo não enxerga.
const PASSO_DA_PROCURA := 0.05


static func calcular(mapa: Mapa, tropa: Tropa, inimigo: Inimigo, velocidade_base: float) -> Posicao:
	var raio := _raio(tropa)
	var s0 := inimigo.s
	var fim := mapa.comprimento_ate_o_portao(inimigo.rota)
	if inimigo.bloqueador != 0 or inimigo.fora_da_rota:
		return _junto_do_parado(mapa, tropa, inimigo.rota, s0, raio, fim)
	# Quem só atira e já tem o inimigo no raio fica onde está.
	if raio > 0.0 and mapa.distancia_a_pe(tropa.posicao, mapa.posicao_do(inimigo)) <= raio + Mapa.FOLGA_DO_ALCANCE:
		return tropa.posicao.copia()
	var da_tropa := tropa.velocidade() * velocidade_base
	var do_inimigo := inimigo.velocidade_de_marcha() * velocidade_base
	if da_tropa <= 0.0 or do_inimigo <= 0.0:
		return _junto_do_parado(mapa, tropa, inimigo.rota, s0, raio, fim)
	var s := s0
	while s <= fim + Mapa.FOLGA_DO_ALCANCE:
		var onde := _no_caminho(mapa, inimigo.rota, minf(s, fim))
		var tempo_da_tropa := mapa.distancia_a_pe(tropa.posicao, onde) / da_tropa
		var tempo_do_inimigo := maxf(0.0, s - raio - s0) / do_inimigo
		if tempo_da_tropa <= tempo_do_inimigo + Mapa.FOLGA_DO_ALCANCE:
			return onde
		s += PASSO_DA_PROCURA
	return Posicao.no_castelo(mapa.portao)


## 0 para quem luta corpo a corpo; o maior raio de quem atira para a tropa que só atira.
static func _raio(tropa: Tropa) -> float:
	if tropa.maior_raio(false) >= 0.0:
		return 0.0
	return tropa.alcance_de_quem_atira()


static func _junto_do_parado(mapa: Mapa, tropa: Tropa, rota: int, s0: float, raio: float, fim: float) -> Posicao:
	if raio <= 0.0:
		return _no_caminho(mapa, rota, minf(s0, fim))
	var adiante := _no_caminho(mapa, rota, minf(s0 + raio, fim))
	var atras := _no_caminho(mapa, rota, maxf(s0 - raio, 0.0))
	if mapa.distancia_a_pe(tropa.posicao, atras) < mapa.distancia_a_pe(tropa.posicao, adiante):
		return atras
	return adiante


## O ponto do caminho do inimigo em `s`, como lugar da tropa: na rota enquanto cabe nela; na
## travessia, o ponto do castelo (com a margem das laterais, como o toque).
static func _no_caminho(mapa: Mapa, rota: int, s: float) -> Posicao:
	if s <= mapa.rotas[rota].comprimento:
		return Posicao.na_rota(rota, s)
	return mapa.posicao_mais_proxima(mapa.ponto_no_caminho(rota, s))
