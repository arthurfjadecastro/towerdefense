extends GutTest
# #252: na praia, quem espera no portão forma fileiras para a frente, rumo às rotas, e cabe no chão: toda
# unidade fica na área do castelo ou na faixa de uma rota, e dentro dos limites do mapa.
# Sem o herói (#277, em 16/12/2026): o cenário destes testes é de antes dele (`FaseDeEnsaio.sem_heroi`).
# Mudou em 26/12/2026, pedido do John (teto de 50 tropas na praia): a praia sem o teto (`FaseDeEnsaio.sem_teto`);
# estes testes medem o lugar de até 200 unidades no portão.

const FaseDeEnsaio := preload("res://testes/apoio/fase_de_ensaio.gd")
const Faixa := preload("res://testes/apoio/faixa_da_rota_com_travessia.gd")


## Uma partida na praia com `quantas` tropas de 10 infantarias compradas e esperando no portão.
func _esperando(quantas: int) -> Partida:
	var partida := Partida.new(FaseDeEnsaio.sem_teto(FaseDeEnsaio.sem_heroi(Catalogo.fase(&"praia_de_troia"))))
	partida.economia.comida = 100000
	var dez: Array[FichaUnidade] = []
	for _i in 10:
		dez.append(Catalogo.unidade(&"infantaria"))
	for _i in quantas:
		assert_eq(partida.comprar_tropa(dez), Recusa.NENHUMA)
	return partida


## Onde estão as unidades fora do chão, de y menor para y maior: fora dos limites, ou fora da área do
## castelo e da faixa das rotas (com a travessia até o portão, a figura que a tela desenha).
func _unidades_fora_do_chao(partida: Partida) -> Array[Vector2]:
	var fora: Array[Vector2] = []
	for tropa in partida.tropas.em_campo:
		for unidade in tropa.unidades:
			var p := unidade.pos
			if not partida.mapa.nos_limites(p) \
					or (not partida.mapa.dentro_do_castelo(p) and not Faixa.contem(partida.fase, p)):
				fora.append(p)
	fora.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.y < b.y)
	return fora


## Até 19 tropas tudo cabe: as 15 primeiras nas cinco fileiras de 3, da 16ª à 19ª na coluna do meio, sobre
## a rota do meio (reta de y 16 a 9).
func test_com_1_3_4_10_15_e_ate_19_tropas_todas_cabem_no_chao() -> void:
	for quantas in [1, 3, 4, 10, 15, 16, 17, 18, 19]:
		var partida := _esperando(quantas)
		assert_eq(partida.tropas.em_campo.size(), quantas)
		assert_eq(_unidades_fora_do_chao(partida), [] as Array[Vector2], "%d tropas" % quantas)


## A 20ª (vaga 19, âncora (0; 4,5)) já não cabe: abaixo de y 9 a rota do meio vira para a esquerda, e duas
## unidades dela, em (2; 4,5) e (2; 5,5), saem da faixa (a cerca de 3 u do eixo, com meia faixa de 2,5); só
## elas. Caso raro, aceito como está no #252; a fila dentro da rota é de outra história.
func test_com_20_tropas_so_duas_unidades_da_vigesima_saem_da_faixa() -> void:
	var fora := _unidades_fora_do_chao(_esperando(20))
	assert_eq(fora.size(), 2, "%s" % [fora])
	if fora.size() != 2:
		return
	for i in 2:
		var esperada := [Vector2(2, 4.5), Vector2(2, 5.5)][i] as Vector2
		assert_almost_eq(fora[i].x, esperada.x, 0.0001, "%s" % fora[i])
		assert_almost_eq(fora[i].y, esperada.y, 0.0001, "%s" % fora[i])


## Revisão do #252: num ponto do castelo longe do portão (a mais da distância de mesmo ponto), quatro tropas
## de 10 ficam como antes do #252, com as fileiras para trás, e nenhuma unidade sai do chão do castelo. Em
## (0; 17,5), junto ao arco: vagas em (0; 17,5), (±5,5; 17,5) e (0; 20). Em (−8; 30): (−8; 30), (−2,5; 30),
## (−13,5; 30) e (−8; 32,5).
func test_num_ponto_do_castelo_longe_do_portao_as_fileiras_vao_para_tras_e_cabem_no_castelo() -> void:
	var casos := [
		[Vector2(0, 17.5), [Vector2(0, 17.5), Vector2(5.5, 17.5), Vector2(-5.5, 17.5), Vector2(0, 20)]],
		[Vector2(-8, 30), [Vector2(-8, 30), Vector2(-2.5, 30), Vector2(-13.5, 30), Vector2(-8, 32.5)]],
	]
	for caso in casos:
		var ponto: Vector2 = caso[0]
		var partida := _esperando(4)
		for tropa in partida.tropas.em_campo:
			assert_eq(partida.mover_tropa(tropa.id, ponto), Recusa.NENHUMA)
		for i in 4:
			var tropa := partida.tropas.em_campo[i]
			tropa.posicao = tropa.ponto_de_defesa.copia()
			partida.tropas.colocar_no_lugar(tropa)
			assert_eq(tropa.vaga, i, "%s" % ponto)
			var ancora := partida.tropas.ancora(tropa)
			var esperada: Vector2 = caso[1][i]
			assert_almost_eq(ancora.x, esperada.x, 0.0001, "%s, vaga %d, x" % [ponto, i])
			assert_almost_eq(ancora.y, esperada.y, 0.0001, "%s, vaga %d, y" % [ponto, i])
			for unidade in tropa.unidades:
				assert_true(partida.mapa.dentro_do_castelo(unidade.pos), "%s, vaga %d: unidade em %s" % [ponto, i, unidade.pos])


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


## Comportamento de hoje, registrado no #252; a regra é do dono das regras. Com 6 tropas de 10 infantarias
## esperando no portão, sem ordem, e 5 infantarias inimigas descendo pela rota do meio (de 12 a 18 u antes
## do fim dela), os inimigos param a cerca de 3 u da tropa da frente do meio (vaga 3, em (0; 24,5)), longe
## do alcance de 3 u medido do portão: nenhum é bloqueado pela regra do alcance. Eles a tomam como presa, ela
## revida e os mata, perdendo 7 das 10 unidades; as outras cinco tropas não dão golpe nem apanham. Nenhuma
## vida perdida. (Antes do #252, com as fileiras para trás, os inimigos paravam perto de y 24 e as tropas do
## portão os bloqueavam juntas: vagas 0 a 3 batiam, nenhuma unidade morria, e a luta acabava no passo 324,
## não no 967.)
## Mudou em 21/12/2026, pedido do John ("vi tropas paradas enquanto outras estão lutando"; a unidade livre ajuda
## o bloqueado a até 8 u, `FichaFase.alcance_da_ajuda`): antes, só a tropa da vaga 3 batia; depois, as das
## vagas 0, 4 e 5, ali perto, também batem (nenhuma apanha), e a da frente sobra inteira. As das vagas 1 e 2,
## mais longe, seguem paradas.
## Mudou de novo em 21/12/2026, pedido do John (a tropa atacada defende: quem ataca uma unidade dela é alcançado
## a até 8 u): as das vagas 1 e 2 também batem; antes, paradas.
func test_todas_as_tropas_do_portao_lutam_contra_a_infantaria_que_desce_pelo_meio() -> void:
	var partida := _esperando(6)
	var rota_b := partida.mapa.rotas[1]
	var inimigos: Array[Inimigo] = []
	for k in 5:
		var inimigo := partida.criar_inimigo(Catalogo.unidade(&"fraco_infantaria_1"), 1)
		inimigo.s = rota_b.comprimento - 12.0 - 1.5 * k
		inimigos.append(inimigo)
	var golpes_por_vaga := {}
	var apanharam_por_vaga := {}
	var esperas := {}
	var vidas := {}
	var vaga_de := {}
	for tropa in partida.tropas.em_campo:
		golpes_por_vaga[tropa.vaga] = 0
		apanharam_por_vaga[tropa.vaga] = 0
		for unidade in tropa.unidades:
			esperas[unidade] = 0
			vidas[unidade] = unidade.vida
			vaga_de[unidade] = tropa.vaga
	var vidas_do_castelo := partida.vidas
	for _passo in 3000:
		partida.avancar_passo()
		for unidade: Unidade in esperas:
			if unidade.espera > esperas[unidade]:
				golpes_por_vaga[vaga_de[unidade]] += 1
			esperas[unidade] = unidade.espera
			if unidade.vida < vidas[unidade]:
				apanharam_por_vaga[vaga_de[unidade]] += 1
			vidas[unidade] = unidade.vida
		if inimigos.all(func(i: Inimigo) -> bool: return i.vida <= 0.0):
			break
	assert_true(inimigos.all(func(i: Inimigo) -> bool: return i.vida <= 0.0), "os cinco morrem")
	assert_eq(partida.vidas, vidas_do_castelo, "nenhuma vida perdida")
	for vaga in golpes_por_vaga:
		assert_gt(golpes_por_vaga[vaga], 0, "a tropa da vaga %d bate" % vaga)
		if vaga != 3:
			assert_eq(apanharam_por_vaga[vaga], 0, "a tropa da vaga %d não apanha" % vaga)
	var da_frente := partida.tropas.em_campo.filter(func(t: Tropa) -> bool: return t.vaga == 3)
	assert_eq(da_frente.size(), 1, "a tropa da vaga 3 sobrevive")
	if da_frente.size() == 1:
		# Mudou em 14/12/2026, pedido do John (#264, combate distribuído): ajudantes, flechas e presas se
		# dividem entre os alvos em vez de concentrar.
		# A tropa da frente sobra com mais unidades: antes 3 das 10, depois 8.
		# Mudou em 17/12/2026, pedido de John (ataque das tropas menor: infantaria −17%, arqueiro −10%, cavalaria −20%): a tropa leva mais tempo para matar
		# e perde mais uma unidade; antes 8 das 10, depois 7.
		# Mudou em 21/12/2026, pedido do John (ajuda a até 8 u): com as vizinhas ajudando, antes 7 das 10, depois 10.
		assert_eq((da_frente[0] as Tropa).unidades.size(), 10, "com as 10 unidades")
