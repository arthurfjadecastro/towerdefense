extends GutTest
# As 10 ondas da praia de Troia como dado (GDD §2.2 e §12, D3, D4). Números [P]: proposta aguardando o John.

const Blocos := preload("res://testes/apoio/blocos.gd")

## A última entrada da onda 10 (#207, decisão #240): o 5º e último bloco das rotas, 4 × 75 / 5 = 60 s
## depois do começo da onda (as três rotas têm 24, 24 e 21 inimigos, 5 blocos cada).
## Mudou em 12/12/2026, pedido do John (#264): 45 s entre ondas; antes 4 × 75 / 5 = 60 s, depois 36 s;
## e de novo, 60 s entre ondas: depois 4 × 60 / 5 = 48 s.
## Mudou em 18/12/2026, pedido de John (pelotões de 15 a 20 em falange, o dobro de inimigos, infantaria ou cavalaria com arqueiros em toda rota): as rotas
## da onda 10 têm 50, 49 e 40 inimigos, 3 pelotões cada (o 3º e último pelotão entra 2 × 60 / 3 = 40 s
## depois do começo); antes 48 s, depois 40 s.
## Mudou de novo em 18/12/2026, pedido de John ("tomei uma surra": abate de volta a 1,25 e pelotões de 10 a 15): 4 pelotões nas rotas de
## 50 e 49; antes 40 s, depois 3 × 60 / 4 = 45 s.
## Mudou de novo em 18/12/2026, pedido de John ("a quantidade de inimigos está realmente alta": 1,5× da 4ª onda em diante, em vez do dobro): as rotas
## da onda 10 têm 37, 37 e 30 inimigos, 3 pelotões nas de 37; antes 45 s, depois 2 × 60 / 3 = 40 s.
## Mudou de novo em 18/12/2026, decisão do Claude a pedido do John ("o jogo não pode ficar muito difícil, mas quero uma falange mesmo que menor"): pelotões de até 10, em 2 fileiras de 5; 4 pelotões nas rotas de 37: antes 40 s, depois 3 × 60 / 4 = 45 s.
## Mudou de novo em 18/12/2026, pedido de John (vitória com 20 vidas e muita sobra na 093d184; "avalie se é necessário os 3 e executar"; decisão do Claude: abate −20% e pelotões de até 12, sem força por onda): pelotões de até 12; as rotas de 37 continuam com 4 pelotões (45 s).
## Mudou de novo em 18/12/2026, pedido de John (derrota na 5ª onda na e675566, com o recurso acabando: pelotões de volta a até 10; o abate fica em 1,0): continua 45 s.
## Mudou em 20/12/2026, pedido do John ("nas ondas não deve haver muito momento de respiro"): 50 s entre ondas, antes 60 s: antes 45 s, depois 3 × 50 / 4 = 37,5 s.
## Mudou em 27/12/2026, pedido do John (reta final fácil: sem nível 1 a partir da 8ª, mais inimigos e ondas finais mais juntas): a rota do meio
## da onda 10 tem 71 inimigos, 8 pelotões em 40 s; antes 3 × 50 / 4 = 37,5 s, depois 7 × 40 / 8 = 35 s.
## Mudou em 29/12/2026, pedido do John (lutas longas, opção B: vida dos dois lados e ataque das torres x 4, metade dos inimigos): a rota do meio tem 37, em 4 pelotões; antes 35 s, depois 3 × 40 / 4 = 30 s.
# Mudou em 30/12/2026, pedido do John ("a vinda deve ser constante", mais pressão e pelotão maior: 65% mais inimigos, pelotões de até 12): antes 3 * 40.0 / 4.
const ULTIMA_ENTRADA_DA_ONDA_10 := 4 * 40.0 / 5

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
	return BlocosDaOnda.calcular(onda, ficha.tamanho_do_bloco_da(onda), ficha.duracao_da_onda(onda))


## Mudou em 12/12/2026, pedido do John (#264): partida mais curta; antes 75 s entre ondas, depois 45 s;
## e de novo (45 s ficou duro demais), depois 60 s.
## Mudou em 20/12/2026, pedido do John ("nas ondas não deve haver muito momento de respiro"): antes 60 s,
## depois 50 s (os mesmos inimigos chegam cerca de 20% mais juntos).
func test_dez_ondas_e_a_espera() -> void:
	assert_eq(ficha.ondas.size(), 10)
	assert_eq(ficha.espera_entre_ondas, 50.0)


# Mudou no #207: o triplo de inimigos em cada grupo triplica o orçamento, antes 10 + 3 por onda
# (10 a 37), depois 3 × (10 + 3 por onda) (30 a 111).
func test_orcamento_de_cada_onda() -> void:
	# Mudou em 16/12/2026, pedido de John (#278): Aquiles entra na onda 10 fora do orçamento dos comuns.
	# Antes a onda 10 tinha 111 pontos; depois 111 dos comuns mais os 3 do chefe.
	for n in range(1, 11):
		var chefe := ficha.ondas[n - 1].chefe()
		var do_chefe := chefe.pontos_de_onda if chefe != null else 0
		# Mudou em 18/12/2026, pedido de John (pelotões de 15 a 20 em falange, o dobro de inimigos, infantaria ou cavalaria com arqueiros em toda rota): o dobro do orçamento;
		# antes 3 × (10 + 3 por onda), de 30 a 111; depois as ondas 1 a 3 continuam (ondas de farme, decisão
		# do John) e da 4ª em diante 6 × (10 + 3 por onda), de 114 a 222.
		# Mudou de novo em 18/12/2026, pedido de John ("a quantidade de inimigos está realmente alta": 1,5× da 4ª onda em diante, em vez do dobro): da 4ª
		# em diante, 4,5 × (10 + 3 por onda), arredondado ao inteiro de uma divisão em grupos inteiros; antes
		# 114 a 222, depois 86 a 166.
		# Mudou em 27/12/2026, pedido do John (reta final fácil: sem nível 1 a partir da 8ª, mais inimigos e ondas finais mais juntas):
		# da 7ª em diante, antes 126, 140, 153 e 166, depois 152, 238, 293 e 350, fora da conta de antes.
		# Mudou em 29/12/2026, pedido do John (metade do nível 3 vira nível 2 nas ondas 8, 9 e 10): antes 238, 293 e 350, depois 228, 270 e 315.
		var pontos := [30, 39, 48, 86, 99, 113, 152, 228, 270, 315]
		# Mudou em 29/12/2026, pedido do John (lutas longas, opção B: vida dos dois lados e ataque das torres x 4, metade dos inimigos): metade de cada grupo.
		# Mudou em 30/12/2026, pedido do John ("a vinda deve ser constante", mais pressão e pelotão maior: 65% mais inimigos, pelotões de até 12): antes [15, 20, 25, 45, 51, 58, 80, 118, 139, 167].
		# Mudou em 30/12/2026, pedido do John (derrota na onda 10 na 053d237: nas ondas 8, 9 e 10 os avulsos saem dos pelotões, em vez de somar): antes 207, 225 e 264.
		pontos = [23, 31, 39, 70, 91, 103, 130, 159, 177, 214]
		assert_eq(ficha.ondas[n - 1].pontos() - do_chefe, pontos[n - 1], "pontos da onda %d" % n)
		# Mudou em 30/12/2026, pedido do John ("a vinda deve ser constante", mais pressão e pelotão maior: 65% mais inimigos, pelotões de até 12): antes até a 6ª, 1,5 e 2,25 vezes; só as 3 primeiras seguem a conta.
		if n <= 3:
			assert_almost_eq(float(pontos[n - 1]), 2.3 * (10 + 3 * (n - 1)), 2.5, "perto da conta, onda %d" % n)
	# Mudou em 30/12/2026, pedido do John ("a vinda deve ser constante", mais pressão e pelotão maior: 65% mais inimigos, pelotões de até 12): antes 170.
	# Mudou em 30/12/2026, pedido do John (derrota na onda 10 na 053d237: nas ondas 8, 9 e 10 os avulsos saem dos pelotões, em vez de somar): antes 267.
	assert_eq(ficha.ondas[9].pontos(), 217, "a onda 10 com Aquiles")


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


# Mudou em 18/12/2026, pedido de John (pelotões de 15 a 20 em falange, o dobro de inimigos, infantaria ou cavalaria com arqueiros em toda rota): antes blocos de até 5, depois pelotões de até 20.
# Mudou de novo em 18/12/2026, pedido de John ("tomei uma surra": abate de volta a 1,25 e pelotões de 10 a 15): antes até 20, depois até 15.
# Mudou de novo em 18/12/2026, decisão do Claude a pedido do John ("o jogo não pode ficar muito difícil, mas quero uma falange mesmo que menor"): pelotões de até 10, em 2 fileiras de 5: antes até 15, depois até 10.
# Mudou de novo em 18/12/2026, pedido de John (vitória com 20 vidas e muita sobra na 093d184; "avalie se é necessário os 3 e executar"; decisão do Claude: abate −20% e pelotões de até 12, sem força por onda): antes até 10, depois até 12.
# Mudou de novo em 18/12/2026, pedido de John (derrota na 5ª onda na e675566, com o recurso acabando: pelotões de volta a até 10; o abate fica em 1,0): antes até 12, depois até 10.
func test_ondas_sem_problemas_e_pelotoes_de_ate_12() -> void:
	assert_eq(ficha.problemas(), PackedStringArray())
	# Mudou em 30/12/2026, pedido do John ("a vinda deve ser constante", mais pressão e pelotão maior: 65% mais inimigos, pelotões de até 12): antes 10.
	assert_eq(ficha.tamanho_do_bloco, 12)
	assert_eq(ficha.unidades_por_fileira, 5, "a falange em fileiras de 5")


## Pedido do John (18/12/2026): os inimigos chegam em pelotões.
## Mudou de novo em 18/12/2026, pedido de John ("tomei uma surra": abate de volta a 1,25 e pelotões de 10 a 15): antes de 15 a 20, depois de 10 a 15.
## Mudou de novo em 18/12/2026, decisão do Claude a pedido do John ("o jogo não pode ficar muito difícil, mas quero uma falange mesmo que menor"): pelotões de até 10, em 2 fileiras de 5: antes de 10 a 15, depois de 6 a 10.
## Mudou de novo em 18/12/2026, pedido de John (vitória com 20 vidas e muita sobra na 093d184; "avalie se é necessário os 3 e executar"; decisão do Claude: abate −20% e pelotões de até 12, sem força por onda): antes de 6 a 10, depois de 7 a 12.
## Mudou de novo em 18/12/2026, pedido de John (derrota na 5ª onda na e675566, com o recurso acabando: pelotões de volta a até 10; o abate fica em 1,0): antes de 7 a 12, depois de 6 a 10.
## Mudou em 30/12/2026, pedido do John ("a vinda deve ser constante", mais pressão e pelotão maior: 65% mais inimigos, pelotões de até 12): antes de 6 a 10.
func test_todo_pelotao_da_praia_tem_de_6_a_12_inimigos() -> void:
	for n in ficha.ondas.size():
		for bloco in _blocos(ficha.ondas[n]):
			var quantos := 0
			for parte in bloco.partes:
				quantos += parte.quantidade
			assert_between(quantos, 6, 12, "onda %d, rota %d, %.0f s" % [n + 1, bloco.rota, bloco.instante])


## Pedido do John (18/12/2026): em toda rota de toda onda, infantaria ou cavalaria na frente e
## arqueiros atrás, e todo pelotão com os dois.
func test_todo_pelotao_da_praia_combina_a_frente_com_arqueiros() -> void:
	for n in ficha.ondas.size():
		var onda := ficha.ondas[n]
		for bloco in _blocos(onda):
			var frente := 0
			var arqueiros := 0
			for parte in bloco.partes:
				var inimigo := onda.grupos[parte.grupo].inimigo
				if inimigo.chefe:
					continue
				if inimigo.a_distancia:
					arqueiros += parte.quantidade
				else:
					frente += parte.quantidade
			assert_gt(frente, 0, "onda %d, rota %d: a frente" % [n + 1, bloco.rota])
			assert_gt(arqueiros, 0, "onda %d, rota %d: os arqueiros" % [n + 1, bloco.rota])


func test_inimigos_melhorados_a_partir_da_onda_4_e_da_7() -> void:
	for n in range(1, 4):
		assert_lt(_maior_nivel(ficha.ondas[n - 1]), 2, "onda %d" % n)
	assert_eq(_maior_nivel(ficha.ondas[3]), 2)
	for n in range(1, 7):
		assert_lt(_maior_nivel(ficha.ondas[n - 1]), 3, "onda %d" % n)
	assert_eq(_maior_nivel(ficha.ondas[6]), 3)


## Pedido do John (27/12/2026): "a partir da 8 onda não deva vir mais inimigos nível 1".
func test_a_partir_da_onda_8_nao_vem_mais_nivel_1() -> void:
	for n in range(8, 11):
		for g in ficha.ondas[n - 1].grupos:
			assert_true(g.inimigo.chefe or g.inimigo.nivel >= 2, "onda %d: %s" % [n, g.inimigo.nome])
	assert_true(_niveis_da_onda(ficha.ondas[6]).has(1), "a onda 7 ainda mistura")


## Pedido do John (29/12/2026, três derrotas seguidas nas ondas 9 e 10): metade dos inimigos de nível 3 das ondas 8, 9 e
## 10 vira nível 2 da mesma linha, na mesma rota (a sobra ímpar vira nível 2). Antes 18, 43 e 70, depois 8, 20 e 35.
func test_o_nivel_3_das_ondas_finais() -> void:
	var de_nivel_3: Array[int] = []
	for n in range(8, 11):
		var quantos := 0
		for g in ficha.ondas[n - 1].grupos:
			if g.inimigo.nivel == 3 and not g.inimigo.chefe:
				quantos += g.quantidade
		de_nivel_3.append(quantos)
	# Mudou em 29/12/2026, pedido do John (lutas longas, opção B: vida dos dois lados e ataque das torres x 4, metade dos inimigos): antes 8, 20 e 35.
	# Mudou em 30/12/2026, pedido do John ("a vinda deve ser constante", mais pressão e pelotão maior: 65% mais inimigos, pelotões de até 12): antes [4, 11, 19].
	# Mudou em 30/12/2026, pedido do John (derrota na onda 10 na 053d237: nas ondas 8, 9 e 10 os avulsos saem dos pelotões, em vez de somar): antes 7, 17 e 30.
	assert_eq(de_nivel_3, [5, 15, 26] as Array[int])


## Pedido do John (27/12/2026): pressão nas ondas finais. A 9ª chega 45 s depois da 8ª, e a 10ª, 40 s depois da 9ª;
## as outras continuam a 50 s.
## Mudou em 27/12/2026, pedido do John (retorno de uma jogadora: "pressão maior em uma rota"): antes as três rotas por
## igual; depois metade da onda vem por uma rota só: esquerda na 8ª, direita na 9ª e meio na 10ª, com o Aquiles.
func test_as_ondas_finais_vem_mais_juntas_e_pesam_numa_rota() -> void:
	var duracoes: Array[float] = []
	for onda in ficha.ondas:
		duracoes.append(ficha.duracao_da_onda(onda))
	assert_eq(duracoes, [50.0, 50.0, 50.0, 50.0, 50.0, 50.0, 50.0, 45.0, 40.0, 40.0] as Array[float])
	for n in range(8, 11):
		var por_rota := [0, 0, 0]
		for g in ficha.ondas[n - 1].grupos:
			por_rota[g.rota] += g.quantidade
		var pesada := ficha.ondas[n - 1].rota_pesada
		assert_eq(pesada, [0, 2, 1][n - 8], "onda %d" % n)
		assert_almost_eq(por_rota[pesada] / float(ficha.ondas[n - 1].quantidade_total()), 0.5, 0.01, "onda %d: %s" % [n, por_rota])
		por_rota.remove_at(pesada)
		assert_almost_eq(por_rota[0], por_rota[1], 1.0, "onda %d: as outras duas por igual" % n)
	for n in range(1, 8):
		assert_eq(ficha.ondas[n - 1].rota_pesada, -1, "onda %d" % n)


## Pedido do John (30/12/2026): de 1 a 3 avulsos entre um pelotão e o seguinte, da 2ª onda em diante. A 1ª continua só com os pelotões.
func test_os_avulsos_da_praia() -> void:
	assert_eq(ficha.primeira_onda_com_avulsos, 2)
	var por_onda: Array[int] = []
	var com_ouro: Array[int] = []
	var total: Array[int] = []
	var ondas := Ondas.new(ficha, Economia.new(0, 0), Registro.new(3), Eventos.new(Relogio.new()))
	for n in ficha.ondas.size():
		ondas.iniciar_proxima(0)
		var entradas := ondas.entradas_de(1000000)
		var avulsos := entradas.filter(func(e: EntradaDeOnda) -> bool: return e.avulso)
		por_onda.append(avulsos.size())
		com_ouro.append(avulsos.filter(func(e: EntradaDeOnda) -> bool: return e.rende_ouro).size())
		total.append(entradas.size())
	assert_eq(por_onda, [0, 8, 11, 16, 18, 18, 18, 23, 23, 23] as Array[int])
	# Pedido do John (30/12/2026): nas ondas 8, 9 e 10 os avulsos saíram dos pelotões, em vez de somar; por isso rendem o Ouro
	# que rendiam lá, e o total dessas ondas é o de antes dos avulsos (100, 104 e 117, mais o Aquiles).
	assert_eq(com_ouro, [0, 0, 0, 0, 0, 0, 0, 23, 23, 23] as Array[int])
	assert_eq(total, [23, 39, 50, 79, 93, 96, 99, 100, 104, 118] as Array[int])
	for n in range(1, 10):
		assert_gt(total[n], total[n - 1], "a quantidade cresce, onda %d" % (n + 1))


func test_a_onda_1_usa_uma_rota_e_a_10_usa_tres() -> void:
	assert_eq(_rotas_da_onda(ficha.ondas[0]).size(), 1)
	assert_eq(_rotas_da_onda(ficha.ondas[9]).size(), 3)


func test_total_de_inimigos() -> void:
	var total := 0
	for onda in ficha.ondas:
		total += onda.quantidade_total()
	# Mudou no #207: o triplo de cada grupo, antes 179, depois 537.
	# Mudou em 16/12/2026, pedido de John (#278): Aquiles na onda 10; antes 537, depois 538.
	# Mudou em 18/12/2026, pedido de John (pelotões de 15 a 20 em falange, o dobro de inimigos, infantaria ou cavalaria com arqueiros em toda rota): o dobro de cada onda;
	# antes 538, depois 958 (as ondas 1 a 3, de farme, continuam com 117; da 4ª à 10ª os comuns, 420,
	# dobram para 840, e o Aquiles continua um só).
	# Mudou de novo em 18/12/2026, pedido de John ("a quantidade de inimigos está realmente alta": 1,5× da 4ª onda em diante, em vez do dobro): antes 958, depois 748.
	# Mudou em 27/12/2026, pedido do John (reta final fácil: sem nível 1 a partir da 8ª, mais inimigos e ondas finais mais juntas): antes 748, depois 832.
	# Mudou em 29/12/2026, pedido do John (lutas longas, opção B: vida dos dois lados e ataque das torres x 4, metade dos inimigos): antes 832.
	# Mudou em 30/12/2026, pedido do John ("a vinda deve ser constante", mais pressão e pelotão maior: 65% mais inimigos, pelotões de até 12): antes 432.
	# Mudou em 30/12/2026, pedido do John (derrota na onda 10 na 053d237: nas ondas 8, 9 e 10 os avulsos saem dos pelotões, em vez de somar): antes 712.
	assert_eq(total, 643)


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
				assert_lt(instantes.back(), ficha.duracao_da_onda(ficha.ondas[n]), "onda %d, rota %d" % [n + 1, rota])


## Pedido do John (30/12/2026): "minha tropa ficou parada aguardando a chegada dos inimigos dentro da onda, a vinda deve
## ser constante". Da 4ª onda em diante, toda rota aberta recebe um pelotão a cada 17 s no máximo (antes, 25 s); a rota
## que está abrindo na 4ª, a direita, a cada 25 s.
func test_os_pelotoes_chegam_sem_muita_espera() -> void:
	for n in range(4, 11):
		for rota in 3:
			var quantos := Blocos.da_rota(_blocos(ficha.ondas[n - 1]), rota).size()
			var intervalo := ficha.duracao_da_onda(ficha.ondas[n - 1]) / maxi(1, quantos)
			assert_lt(intervalo, 25.1 if n == 4 and rota == 2 else 17.0, "onda %d, rota %d" % [n, rota])


# Mudou no #207: antes, na rota do centro, 8 infantarias a cada 1,5 s (a última em 10,5 s) e os 4
# arqueiros a partir de 14,5 s; depois, 24 infantarias em 5 blocos e 12 arqueiros em 3 blocos, os
# 8 blocos a cada 75 / 8 = 9,375 s, as infantarias primeiro (ordem da lista). Na rota C, 12
# cavalarias em 3 blocos de 4, a cada 25 s.
# Mudou no #207 (decisão #240, opção C): os blocos do centro misturam infantaria e arqueiros na
# proporção da rota (2 para 1), antes 5 blocos só de infantaria e depois 3 só de arqueiros (grupos
# [0, 0, 0, 0, 0, 1, 1, 1]), depois todo bloco com os dois: infantarias [3, 4, 3, 3, 3, 3, 2, 3] e
# arqueiros [2, 1, 2, 2, 1, 1, 2, 1]; quantidades, instantes e a rota C não mudam.
# Mudou em 18/12/2026, pedido de John (pelotões de 15 a 20 em falange; as ondas 1 a 3 são de farme, no
# tamanho de antes): o centro tem 20 infantarias e 10 arqueiros em 2 pelotões de 15 (10 infantarias e 5
# arqueiros), a cada 30 s; antes 8 blocos de 4 ou 5. A rota C tem 12 cavalarias e 6 arqueiros num pelotão
# de 18, na velocidade dos arqueiros (1,0); antes 3 blocos de 4 cavalarias, a cada 20 s, na velocidade
# delas (1,5).
# Mudou de novo em 18/12/2026, pedido de John ("tomei uma surra": abate de volta a 1,25 e pelotões de 10 a 15): o centro tem 22 infantarias e 11
# arqueiros em 3 pelotões de 11 (7 ou 8 infantarias e 4 ou 3 arqueiros), a cada 20 s; antes 20 e 10 em 2
# pelotões de 15, a cada 30 s. A rota C tem 10 cavalarias e 5 arqueiros num pelotão de 15; antes 12 e 6,
# 18. A onda continua com 48.
# Mudou de novo em 18/12/2026, decisão do Claude a pedido do John ("o jogo não pode ficar muito difícil, mas quero uma falange mesmo que menor"): pelotões de até 10, em 2 fileiras de 5: o centro em 4 pelotões de 8 ou 9 (2 ou 3 arqueiros), a cada 15 s; antes 3 de 11, a cada 20 s.
# A rota C em 2 pelotões de 8 e 7, a cada 30 s; antes 1 de 15.
func test_os_blocos_da_onda_3() -> void:
	var onda := ficha.ondas[2]
	var blocos := _blocos(onda)
	var centro := Blocos.da_rota(blocos, 1)
	# Mudou de novo em 18/12/2026, pedido de John (vitória com 20 vidas e muita sobra na 093d184; "avalie se é necessário os 3 e executar"; decisão do Claude: abate −20% e pelotões de até 12, sem força por onda): o centro em 3 pelotões de 11 (3 ou 4 arqueiros), a cada 20 s; antes 4 de 8 ou 9, a cada 15 s.
	# A rota C continua em 2 pelotões de 8 e 7.
	# Mudou de novo em 18/12/2026, pedido de John (derrota na 5ª onda na e675566, com o recurso acabando: pelotões de volta a até 10; o abate fica em 1,0): o centro volta a 4 pelotões de 8 ou 9 (2 ou 3 arqueiros), a cada 15 s; antes 3 de 11, a cada 20 s.
	var tamanhos := Blocos.quantidades(centro)
	# Mudou em 29/12/2026, pedido do John (lutas longas, opção B: vida dos dois lados e ataque das torres x 4, metade dos inimigos): o centro, antes 4
	# pelotões a cada 12,5 s, depois 2 a cada 25 s; a rota C, antes 2 pelotões de 7 e 8, depois 1 de 8.
	# Mudou em 30/12/2026, pedido do John ("a vinda deve ser constante", mais pressão e pelotão maior: 65% mais inimigos, pelotões de até 12): antes 2).
	assert_eq(tamanhos.size(), 3)
	# Mudou em 20/12/2026, pedido do John ("nas ondas não deve haver muito momento de respiro"): 50 s entre ondas, antes 60 s: os pelotões a cada 12,5 s, antes a cada 15 s.
	# Mudou em 30/12/2026, pedido do John ("a vinda deve ser constante", mais pressão e pelotão maior: 65% mais inimigos, pelotões de até 12): antes [0.0, 25.0].
	assert_eq(Blocos.instantes(centro), [0.0, 50.0 / 3, 100.0 / 3] as Array[float])
	var infantarias := Blocos.do_grupo_por_bloco(centro, 0)
	var arqueiros := Blocos.do_grupo_por_bloco(centro, 1)
	# Mudou em 30/12/2026, pedido do John ("a vinda deve ser constante", mais pressão e pelotão maior: 65% mais inimigos, pelotões de até 12): antes in 2:.
	for j in 3:
		assert_between(tamanhos[j], 8, 9, "o pelotão %d" % j)
		assert_eq(infantarias[j] + arqueiros[j], tamanhos[j])
		assert_between(arqueiros[j], 2, 3, "os arqueiros do pelotão %d" % j)
	# Mudou em 30/12/2026, pedido do John ("a vinda deve ser constante", mais pressão e pelotão maior: 65% mais inimigos, pelotões de até 12): antes [1.0, 1.0].
	assert_eq(Blocos.velocidades(centro), [1.0, 1.0, 1.0] as Array[float])
	assert_eq(onda.grupos[0].inimigo.linha, FichaUnidade.Linha.INFANTARIA)
	assert_eq(onda.grupos[1].inimigo.linha, FichaUnidade.Linha.ARQUEIRO)
	var rota_c := Blocos.da_rota(blocos, 2)
	var tamanhos_c := Blocos.quantidades(rota_c)
	tamanhos_c.sort()
	# Mudou em 30/12/2026, pedido do John ("a vinda deve ser constante", mais pressão e pelotão maior: 65% mais inimigos, pelotões de até 12): antes [8].
	assert_eq(tamanhos_c, [6, 7] as Array[int])
	# Mudou em 30/12/2026, pedido do John ("a vinda deve ser constante", mais pressão e pelotão maior: 65% mais inimigos, pelotões de até 12): antes [0.0].
	assert_eq(Blocos.instantes(rota_c), [0.0, 25.0] as Array[float])
	# Mudou em 30/12/2026, pedido do John ("a vinda deve ser constante", mais pressão e pelotão maior: 65% mais inimigos, pelotões de até 12): antes [1.0].
	assert_eq(Blocos.velocidades(rota_c), [1.0, 1.0] as Array[float], "cavalaria com arqueiros: na velocidade deles")
	assert_eq(Blocos.da_rota(blocos, 0).size(), 0)


# Decisão #240, opção C: onde a cavalaria vem no mesmo bloco de um inimigo mais lento, o bloco anda
# na velocidade do mais lento.
# Mudou em 18/12/2026, pedido de John (pelotões de 15 a 20 em falange, o dobro de inimigos, infantaria ou cavalaria com arqueiros em toda rota): antes só nas ondas 6 e 8 a
# cavalaria vinha misturada; depois todo pelotão com cavalaria traz arqueiros e marcha na velocidade deles.
func test_a_cavalaria_misturada_da_praia_marcha_na_velocidade_do_mais_lento() -> void:
	var com_cavalaria := 0
	for n in ficha.ondas.size():
		var onda := ficha.ondas[n]
		for bloco in _blocos(onda):
			var linhas := {}
			var mais_lento := INF
			for parte in bloco.partes:
				var inimigo := onda.grupos[parte.grupo].inimigo
				linhas[inimigo.linha] = true
				mais_lento = minf(mais_lento, inimigo.velocidade)
			if linhas.has(FichaUnidade.Linha.CAVALARIA):
				com_cavalaria += 1
				assert_gt(linhas.size(), 1, "onda %d, rota %d: cavalaria com outro tipo" % [n + 1, bloco.rota])
				assert_eq(bloco.velocidade, mais_lento, "onda %d, rota %d, %.2f s" % [n + 1, bloco.rota, bloco.instante])
	assert_gt(com_cavalaria, 0)


func _dificuldade(onda: FichaOnda) -> float:
	var soma := 0.0
	for g in onda.grupos:
		soma += g.quantidade * g.inimigo.vida * (100.0 + g.inimigo.defesa) / 100.0
	return soma


## Mudou em 30/12/2026, pedido do John (derrota na onda 10 na 053d237: nas ondas 8, 9 e 10 os avulsos saem dos pelotões, em vez de somar): antes até a 10ª. Com os avulsos, a conta
## das dez está em `test_os_avulsos_da_praia`.
func test_a_quantidade_nos_pelotoes_cresce_ate_a_onda_7() -> void:
	for n in range(2, 8):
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
	# Mudou em 18/12/2026, pedido de John (pelotões de 15 a 20 em falange, o dobro de inimigos, infantaria ou cavalaria com arqueiros em toda rota): o dobro;
	# antes [30, 39, 48, 51, 54, 57, 60, 63, 66, 70], depois [30, 39, 48, 102, 108, 114, 120, 126, 132, 139]
	# (as ondas 1 a 3 são de farme e não dobram).
	# Mudou de novo em 18/12/2026, pedido de John ("a quantidade de inimigos está realmente alta": 1,5× da 4ª onda em diante, em vez do dobro): antes
	# [30, 39, 48, 102, 108, 114, 120, 126, 132, 139], depois [30, 39, 48, 77, 81, 86, 90, 94, 99, 104].
	# Mudou em 27/12/2026, pedido do John (reta final fácil: sem nível 1 a partir da 8ª, mais inimigos e ondas finais mais juntas):
	# da 7ª em diante, antes 90, 94, 99 e 104, depois 95, 110, 125 e 141 (140 e o Aquiles).
	# Mudou em 29/12/2026, pedido do John (lutas longas, opção B: vida dos dois lados e ataque das torres x 4, metade dos inimigos): antes
	# [30, 39, 48, 77, 81, 86, 95, 110, 125, 141]; o Aquiles continua um só.
	# Mudou em 30/12/2026, pedido do John ("a vinda deve ser constante", mais pressão e pelotão maior: 65% mais inimigos, pelotões de até 12): antes [15, 20, 25, 40, 42, 44, 50, 57, 64, 75].
	# Mudou em 30/12/2026, pedido do John (derrota na onda 10 na 053d237: nas ondas 8, 9 e 10 os avulsos saem dos pelotões, em vez de somar): antes 100, 104 e 118.
	assert_eq(quantidades, [23, 31, 39, 63, 75, 78, 81, 77, 81, 95] as Array[int])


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
# Mudou em 18/12/2026, pedido de John (pelotões de 15 a 20 em falange, o dobro de inimigos, infantaria ou cavalaria com arqueiros em toda rota): a última
# entrada da onda 10, antes 48 s, depois 40 s; o fim sem defesa continua entre 9 e 11 min.
func test_conta_de_tempo_da_fase() -> void:
	var inicio := 0.0
	for n in 9:
		inicio += ficha.duracao_da_onda(ficha.ondas[n])
	# Mudou em 20/12/2026, pedido do John ("nas ondas não deve haver muito momento de respiro"): 50 s entre ondas, antes 60 s: o início da onda 10, antes 540 s, depois 450 s; o fim sem defesa, antes cerca de 10,3 min,
	# depois cerca de 8,6 min; a faixa, antes entre 9 e 11 min, depois entre 8 e 9 (o GDD §10.5 fala em 10 a 11).
	# Mudou em 27/12/2026, pedido do John (reta final fácil: sem nível 1 a partir da 8ª, mais inimigos e ondas finais mais juntas):
	# o início da onda 10, antes 450 s, depois 7 × 50 + 45 + 40 = 435 s.
	assert_eq(inicio, 435.0)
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
	assert_between(fim / 60.0, 8.0, 9.0, "minutos de partida")
