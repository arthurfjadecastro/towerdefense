extends GutTest
# #252: na praia, quem espera no portão forma fileiras para a frente, rumo às rotas, e cabe no chão: toda
# unidade fica na área do castelo ou na faixa de uma rota, e dentro dos limites do mapa.

const Fabrica := preload("res://testes/apoio/fabrica.gd")


## Uma partida na praia com `quantas` tropas de 10 infantarias compradas e esperando no portão.
func _esperando(quantas: int) -> Partida:
	var partida := Partida.new(Catalogo.fase(&"praia_de_troia"))
	partida.economia.comida = 100000
	var dez: Array[FichaUnidade] = []
	for _i in 10:
		dez.append(Catalogo.unidade(&"infantaria"))
	for _i in quantas:
		assert_eq(partida.comprar_tropa(dez), Recusa.NENHUMA)
	return partida


## Se `p` está a até meia largura de rota do caminho de alguma rota: o eixo dela e a travessia até o
## portão, a faixa que a tela desenha (`VistaDoMapa.faixa_da_rota_na_tela`).
func _na_faixa_de_uma_rota(mapa: Mapa, fase: FichaFase, p: Vector2) -> bool:
	var meia := fase.largura_da_rota / 2.0
	for rota in mapa.rotas:
		if p.distance_to(rota.ponto_em(rota.s_mais_proximo(p))) <= meia:
			return true
		if p.distance_to(Geometry2D.get_closest_point_to_segment(p, rota.fim(), mapa.portao)) <= meia:
			return true
	return false


## As falhas de cada unidade de cada tropa esperando: fora dos limites, ou fora da área do castelo e da
## faixa das rotas.
func _falhas(partida: Partida) -> Array[String]:
	var mapa := partida.mapa
	var falhas: Array[String] = []
	for tropa in partida.tropas.em_campo:
		for unidade in tropa.unidades:
			var p := unidade.pos
			var onde := "tropa %d (vaga %d), unidade em %s" % [tropa.id, tropa.vaga, p]
			if not mapa.nos_limites(p):
				falhas.append(onde + ": fora dos limites")
			if not mapa.dentro_do_castelo(p) and not _na_faixa_de_uma_rota(mapa, partida.fase, p):
				falhas.append(onde + ": fora do castelo e da faixa das rotas")
	return falhas


## Até 19 tropas tudo cabe: as 15 primeiras nas cinco fileiras de 3, da 16ª à 19ª na coluna do meio, sobre
## a rota do meio (reta de y 16 a 9). A 20ª (vaga 19, âncora (0; 4,5)) já não cabe: abaixo de y 9 a rota do
## meio vira para a esquerda, e duas unidades dela, em (2; 4,5) e (2; 5,5), saem da faixa (a 3 u do eixo,
## com meia faixa de 2,5). O que fazer daí em diante espera decisão (#252); não há regra inventada aqui.
func test_com_1_3_4_10_15_e_ate_19_tropas_todas_cabem_no_chao() -> void:
	for quantas in [1, 3, 4, 10, 15, 16, 17, 18, 19]:
		var partida := _esperando(quantas)
		assert_eq(partida.tropas.em_campo.size(), quantas)
		assert_eq(_falhas(partida), [] as Array[String], "%d tropas" % quantas)


## Ninguém fica atrás do portão: a âncora de toda tropa (o meio da fileira da frente dela) fica na linha do
## portão ou à frente dela, rumo às rotas.
func test_nenhuma_ancora_fica_atras_do_portao() -> void:
	var partida := _esperando(20)
	for tropa in partida.tropas.em_campo:
		var ancora := partida.tropas.ancora(tropa)
		assert_true(ancora.y <= partida.mapa.portao.y + 0.0001, "tropa %d (vaga %d) em %s" % [tropa.id, tropa.vaga, ancora])


## As cinco fileiras de 3 da praia (y 27; 24,5; 22; 19,5; 17) e, da 16ª tropa em diante, a coluna do meio.
func test_as_vagas_da_praia() -> void:
	var partida := _esperando(17)
	var esperadas := [
		Vector2(0, 27), Vector2(5.5, 27), Vector2(-5.5, 27),
		Vector2(0, 24.5), Vector2(5.5, 24.5), Vector2(-5.5, 24.5),
		Vector2(0, 22), Vector2(5.5, 22), Vector2(-5.5, 22),
		Vector2(0, 19.5), Vector2(5.5, 19.5), Vector2(-5.5, 19.5),
		Vector2(0, 17), Vector2(5.5, 17), Vector2(-5.5, 17),
		Vector2(0, 14.5), Vector2(0, 12),
	]
	for i in esperadas.size():
		var tropa := partida.tropas.em_campo[i]
		assert_eq(tropa.vaga, i)
		var ancora := partida.tropas.ancora(tropa)
		assert_almost_eq(ancora.x, (esperadas[i] as Vector2).x, 0.0001, "vaga %d, x" % i)
		assert_almost_eq(ancora.y, (esperadas[i] as Vector2).y, 0.0001, "vaga %d, y" % i)
