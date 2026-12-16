extends GutTest
# As 10 ondas da praia de Troia como dado (GDD §2.2 e §12, D3, D4). Números [P]: proposta aguardando o John.

const Blocos := preload("res://testes/apoio/blocos.gd")

## A última entrada da onda 10 (#207, decisão #240): o 5º e último bloco das rotas, 4 × 75 / 5 = 60 s
## depois do começo da onda (as três rotas têm 24, 24 e 21 inimigos, 5 blocos cada).
## Mudou em 12/12/2026, pedido do John (#264): 45 s entre ondas; antes 4 × 75 / 5 = 60 s, depois 36 s;
## e de novo, 60 s entre ondas: depois 4 × 60 / 5 = 48 s.
const ULTIMA_ENTRADA_DA_ONDA_10 := 4 * 60.0 / 5

var ficha: FichaFase


func before_each() -> void:
	ficha = Catalogo.fase(&"praia_de_troia")


func _niveis_da_onda(onda: FichaOnda) -> Array[int]:
	var niveis: Array[int] = []
	for g in onda.grupos:
		if not niveis.has(g.inimigo.nivel):
			niveis.append(g.inimigo.nivel)
	return niveis


func _maior_nivel(onda: FichaOnda) -> int:
	var maior := 0
	for n in _niveis_da_onda(onda):
		maior = maxi(maior, n)
	return maior


func _rotas_da_onda(onda: FichaOnda) -> Array[int]:
	var rotas: Array[int] = []
	for g in onda.grupos:
		if not rotas.has(g.rota):
			rotas.append(g.rota)
	return rotas


## Os blocos da onda pela regra da fase (#207).
func _blocos(onda: FichaOnda) -> Array[BlocoDaOnda]:
	return BlocosDaOnda.calcular(onda, ficha.tamanho_do_bloco, ficha.espera_entre_ondas)


## Mudou em 12/12/2026, pedido do John (#264): partida mais curta; antes 75 s entre ondas, depois 45 s;
## e de novo (45 s ficou duro demais), depois 60 s.
func test_dez_ondas_e_a_espera() -> void:
	assert_eq(ficha.ondas.size(), 10)
	assert_eq(ficha.espera_entre_ondas, 60.0)


# Mudou no #207: o triplo de inimigos em cada grupo triplica o orçamento, antes 10 + 3 por onda
# (10 a 37), depois 3 × (10 + 3 por onda) (30 a 111).
func test_orcamento_de_cada_onda() -> void:
	# Mudou em 16/12/2026, pedido de John (#278): Aquiles entra na onda 10 fora do orçamento dos comuns.
	# Antes a onda 10 tinha 111 pontos; depois 111 dos comuns mais os 3 do chefe.
	for n in range(1, 11):
		var chefe := ficha.ondas[n - 1].chefe()
		var do_chefe := chefe.pontos_de_onda if chefe != null else 0
		assert_eq(ficha.ondas[n - 1].pontos() - do_chefe, 3 * (10 + 3 * (n - 1)), "pontos da onda %d" % n)
	assert_eq(ficha.ondas[9].pontos(), 114, "a onda 10 com Aquiles")


func test_ondas_1_e_2_so_de_nivel_1() -> void:
	for n in [1, 2]:
		assert_eq(_maior_nivel(ficha.ondas[n - 1]), 1, "onda %d" % n)


func test_cada_grupo_e_valido() -> void:
	for n in ficha.ondas.size():
		for g in ficha.ondas[n].grupos:
			assert_not_null(g.inimigo, "onda %d" % (n + 1))
			assert_eq(g.inimigo.lado, FichaUnidade.Lado.INIMIGO)
			assert_gte(g.quantidade, 1)
			assert_between(g.rota, 0, 2)


func test_ondas_sem_problemas_e_blocos_de_5() -> void:
	assert_eq(ficha.problemas(), PackedStringArray())
	assert_eq(ficha.tamanho_do_bloco, 5)


func test_inimigos_melhorados_a_partir_da_onda_4_e_da_7() -> void:
	for n in range(1, 4):
		assert_lt(_maior_nivel(ficha.ondas[n - 1]), 2, "onda %d" % n)
	assert_eq(_maior_nivel(ficha.ondas[3]), 2)
	for n in range(1, 7):
		assert_lt(_maior_nivel(ficha.ondas[n - 1]), 3, "onda %d" % n)
	assert_eq(_maior_nivel(ficha.ondas[6]), 3)


func test_a_onda_1_usa_uma_rota_e_a_10_usa_tres() -> void:
	assert_eq(_rotas_da_onda(ficha.ondas[0]).size(), 1)
	assert_eq(_rotas_da_onda(ficha.ondas[9]).size(), 3)


func test_total_de_inimigos() -> void:
	var total := 0
	for onda in ficha.ondas:
		total += onda.quantidade_total()
	# Mudou no #207: o triplo de cada grupo, antes 179, depois 537.
	# Mudou em 16/12/2026, pedido de John (#278): Aquiles na onda 10; antes 537, depois 538.
	assert_eq(total, 538)


# Mudou no #207: antes os grupos de uma rota se seguiam pelos atrasos (o segundo começava depois do
# último do primeiro); depois cada rota solta um bloco por vez, em instantes crescentes, e o último
# entra antes da onda seguinte.
func test_blocos_da_mesma_rota_nao_se_sobrepoem() -> void:
	for n in ficha.ondas.size():
		var blocos := _blocos(ficha.ondas[n])
		for rota in 3:
			var instantes := Blocos.instantes(Blocos.da_rota(blocos, rota))
			for j in range(1, instantes.size()):
				assert_gt(instantes[j], instantes[j - 1], "onda %d, rota %d" % [n + 1, rota])
			if not instantes.is_empty():
				assert_lt(instantes.back(), ficha.espera_entre_ondas, "onda %d, rota %d" % [n + 1, rota])


# Mudou no #207: antes, na rota do centro, 8 infantarias a cada 1,5 s (a última em 10,5 s) e os 4
# arqueiros a partir de 14,5 s; depois, 24 infantarias em 5 blocos e 12 arqueiros em 3 blocos, os
# 8 blocos a cada 75 / 8 = 9,375 s, as infantarias primeiro (ordem da lista). Na rota C, 12
# cavalarias em 3 blocos de 4, a cada 25 s.
# Mudou no #207 (decisão #240, opção C): os blocos do centro misturam infantaria e arqueiros na
# proporção da rota (2 para 1), antes 5 blocos só de infantaria e depois 3 só de arqueiros (grupos
# [0, 0, 0, 0, 0, 1, 1, 1]), depois todo bloco com os dois: infantarias [3, 4, 3, 3, 3, 3, 2, 3] e
# arqueiros [2, 1, 2, 2, 1, 1, 2, 1]; quantidades, instantes e a rota C não mudam.
func test_os_blocos_da_onda_3() -> void:
	var onda := ficha.ondas[2]
	var blocos := _blocos(onda)
	var centro := Blocos.da_rota(blocos, 1)
	assert_eq(Blocos.quantidades(centro), [5, 5, 5, 5, 4, 4, 4, 4] as Array[int])
	var instantes: Array[float] = []
	for j in centro.size():
		instantes.append(j * ficha.espera_entre_ondas / centro.size())
	assert_eq(Blocos.instantes(centro), instantes)
	assert_eq(Blocos.do_grupo_por_bloco(centro, 0), [3, 4, 3, 3, 3, 3, 2, 3] as Array[int], "as infantarias de cada bloco")
	assert_eq(Blocos.do_grupo_por_bloco(centro, 1), [2, 1, 2, 2, 1, 1, 2, 1] as Array[int], "os arqueiros de cada bloco")
	assert_eq(Blocos.velocidades(centro), [1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0] as Array[float])
	assert_eq(onda.grupos[0].inimigo.linha, FichaUnidade.Linha.INFANTARIA)
	assert_eq(onda.grupos[1].inimigo.linha, FichaUnidade.Linha.ARQUEIRO)
	var rota_c := Blocos.da_rota(blocos, 2)
	assert_eq(Blocos.quantidades(rota_c), [4, 4, 4] as Array[int])
	# Mudou em 12/12/2026, pedido do John (#264): 45 s entre ondas; antes [0, 25, 50], depois [0, 15, 30];
	# e de novo, 60 s: depois [0, 20, 40].
	assert_eq(Blocos.instantes(rota_c), [0.0, 20.0, 40.0] as Array[float])
	assert_eq(Blocos.velocidades(rota_c), [1.5, 1.5, 1.5] as Array[float], "só cavalaria: na velocidade dela")
	assert_eq(Blocos.da_rota(blocos, 0).size(), 0)


# Decisão #240, opção C: onde a cavalaria vem no mesmo bloco de um inimigo mais lento, o bloco anda
# na velocidade do mais lento. Na praia isso acontece na onda 6 (rota C, infantaria e cavalaria) e
# na onda 8 (centro, cavalaria e arqueiros).
func test_a_cavalaria_misturada_da_praia_marcha_na_velocidade_do_mais_lento() -> void:
	# Os blocos da rota: 5 na onda 6 (21 inimigos) e 4 na onda 8 (18).
	var blocos_da_rota := { 6: 5, 8: 4 }
	for n: int in [6, 8]:
		var onda := ficha.ondas[n - 1]
		var misturados := 0
		for bloco in _blocos(onda):
			var linhas := {}
			for parte in bloco.partes:
				linhas[onda.grupos[parte.grupo].inimigo.linha] = true
			if linhas.has(FichaUnidade.Linha.CAVALARIA) and linhas.size() > 1:
				misturados += 1
				assert_eq(bloco.velocidade, 1.0, "onda %d, rota %d, %.2f s" % [n, bloco.rota, bloco.instante])
		assert_eq(misturados, blocos_da_rota[n], "onda %d: todo bloco da rota com cavalaria e outro tipo" % n)


func _dificuldade(onda: FichaOnda) -> float:
	var soma := 0.0
	for g in onda.grupos:
		soma += g.quantidade * g.inimigo.vida * (100.0 + g.inimigo.defesa) / 100.0
	return soma


func test_a_quantidade_cresce_a_cada_onda() -> void:
	for n in range(2, 11):
		assert_gt(ficha.ondas[n - 1].quantidade_total(), ficha.ondas[n - 2].quantidade_total(), "onda %d" % n)


func test_a_dificuldade_cresce_a_cada_onda() -> void:
	for n in range(2, 11):
		assert_gt(_dificuldade(ficha.ondas[n - 1]), _dificuldade(ficha.ondas[n - 2]), "onda %d" % n)


func test_quantidades_de_inimigos_por_onda() -> void:
	var quantidades: Array[int] = []
	for onda in ficha.ondas:
		quantidades.append(onda.quantidade_total())
	# Mudou no #207: o triplo de cada grupo, antes [10, 13, 16, 17, 18, 19, 20, 21, 22, 23].
	# Mudou em 16/12/2026, pedido de John (#278): Aquiles na onda 10; antes 69 nela, depois 70.
	assert_eq(quantidades, [30, 39, 48, 51, 54, 57, 60, 63, 66, 70] as Array[int])


# Mudou no #207: a última entrada da onda 10 passa a ser o último bloco da rota com mais blocos (a
# rota B, 7 blocos: 6 × 75 / 7 = 64,3 s), antes 15,5 s (o último inimigo entrava antes de 700 s).
# O fim da partida sem defesa, antes 12,2 min, depois 13,0 min, continua entre 11 e 14.
# Mudou no #207 (decisão #240, opção C): os blocos contam a rota inteira, não cada grupo, e a rota B
# da onda 10 (três grupos de cavalaria, 6 + 12 + 6) passa de 7 blocos (2 + 3 + 2) a 5; a última
# entrada, antes 6 × 75 / 7 = 64,3 s, depois 4 × 75 / 5 = 60 s. O fim sem defesa, antes 13,0 min,
# depois cerca de 12,9 min, continua entre 11 e 14.
# Mudou no #250 (todos 40% mais rápidos): a infantaria atravessa a rota mais longa em 30,8 s (antes
# 43,2 s); o fim sem defesa, antes 778 s (cerca de 13,0 min), depois 766 s (cerca de 12,8 min), continua
# entre 11 e 14.
# Mudou em 12/12/2026, pedido do John (#264: partida mais curta, 45 s entre ondas): o início da onda 10,
# antes 675 s, depois 405 s; o fim sem defesa, antes cerca de 12,8 min, depois 405 + 36 + 30,8 = 471,8 s
# (cerca de 7,9 min); a faixa, antes entre 11 e 14 min, depois entre 7 e 9.
# Mudou de novo em 12/12/2026 (#264, 45 s ficou duro demais: 60 s): o início da onda 10, antes 405 s,
# depois 540 s; o fim sem defesa, antes cerca de 7,9 min, depois 540 + 48 + 30,8 = 618,8 s (cerca de
# 10,3 min); a faixa, antes entre 7 e 9 min, depois entre 9 e 11.
func test_conta_de_tempo_da_fase() -> void:
	var inicio := 9 * ficha.espera_entre_ondas
	assert_eq(inicio, 540.0)
	var ultima := 0.0
	for bloco in _blocos(ficha.ondas[9]):
		ultima = maxf(ultima, bloco.instante)
	assert_almost_eq(ultima, ULTIMA_ENTRADA_DA_ONDA_10, 0.001)
	# Sem defesa e sem antecipação: a última entrada mais a infantaria na rota mais longa.
	var mapa := Mapa.new(ficha)
	var mais_longa := 0.0
	for rota in mapa.rotas:
		mais_longa = maxf(mais_longa, rota.comprimento)
	var infantaria := ficha.ondas[0].grupos[0].inimigo
	assert_eq(infantaria.linha, FichaUnidade.Linha.INFANTARIA)
	var travessia := mais_longa / (infantaria.velocidade * ficha.velocidade_base)
	var fim := inicio + ultima + travessia
	assert_between(fim / 60.0, 9.0, 11.0, "minutos de partida")
