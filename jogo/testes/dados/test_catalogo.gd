extends GutTest
# As fichas de dados do Marco 1 existem, seguem o contrato e batem com o GDD e as decisões.


func test_tres_tropas_do_jogador() -> void:
	assert_eq(Catalogo.TROPAS, [&"infantaria", &"arqueiro", &"cavalaria"])
	for id in Catalogo.TROPAS:
		var ficha := Catalogo.unidade(id)
		assert_not_null(ficha, "ficha %s" % id)
		assert_eq(ficha.id, id)
		assert_eq(ficha.lado, FichaUnidade.Lado.JOGADOR, "lado de %s" % id)


func test_custos_de_comida_do_gdd() -> void:
	# GDD §4.1
	assert_eq(Catalogo.unidade(&"infantaria").custo_comida, 70)
	assert_eq(Catalogo.unidade(&"arqueiro").custo_comida, 50)
	assert_eq(Catalogo.unidade(&"cavalaria").custo_comida, 110)


func test_bloqueio_do_gdd() -> void:
	# GDD §5.6
	assert_eq(Catalogo.unidade(&"infantaria").bloqueio, 1)
	assert_eq(Catalogo.unidade(&"cavalaria").bloqueio, 1)
	assert_eq(Catalogo.unidade(&"arqueiro").bloqueio, 0)


func test_so_o_arqueiro_ataca_a_distancia_e_tem_raio_maior() -> void:
	assert_true(Catalogo.unidade(&"arqueiro").a_distancia)
	assert_false(Catalogo.unidade(&"infantaria").a_distancia)
	assert_false(Catalogo.unidade(&"cavalaria").a_distancia)
	assert_gt(Catalogo.unidade(&"arqueiro").raio, Catalogo.unidade(&"infantaria").raio)
	# GDD §11.1: o raio corpo a corpo é igual para todos.
	assert_eq(Catalogo.unidade(&"infantaria").raio, Catalogo.unidade(&"cavalaria").raio)


func test_a_flecha_dos_quatro_arqueiros_voa_como_a_da_torre_e_o_corpo_a_corpo_nao_atira() -> void:
	# [C] N9b: 20 u/s, a mesma da flecha da torre. O arqueiro do jogador e os três inimigos.
	var arqueiros := 0
	for id: StringName in Catalogo.TROPAS + Catalogo.INIMIGOS:
		var ficha := Catalogo.unidade(id)
		if ficha.a_distancia:
			arqueiros += 1
			assert_eq(ficha.velocidade_do_projetil, 20.0, "flecha de %s" % id)
		else:
			assert_eq(ficha.velocidade_do_projetil, 0.0, "%s não atira" % id)
	assert_eq(arqueiros, 4)
	assert_eq(Catalogo.unidade(&"arqueiro").velocidade_do_projetil, Catalogo.torre().velocidade_da_flecha)

func test_nove_inimigos_fracos_tres_linhas_em_tres_niveis() -> void:
	assert_eq(Catalogo.INIMIGOS.size(), 9)
	var vistos := {}
	for id in Catalogo.INIMIGOS:
		var ficha := Catalogo.unidade(id)
		assert_not_null(ficha, "ficha %s" % id)
		assert_eq(ficha.id, id)
		assert_eq(ficha.lado, FichaUnidade.Lado.INIMIGO, "lado de %s" % id)
		assert_between(ficha.nivel, 1, 3, "nível de %s" % id)
		vistos[[ficha.linha, ficha.nivel]] = true
	assert_eq(vistos.size(), 9, "cada linha aparece nos três níveis")


func test_pontos_de_onda_seguem_o_nivel() -> void:
	# D3: os níveis valem 1, 2 e 3 pontos no orçamento da onda.
	for id in Catalogo.INIMIGOS:
		var ficha := Catalogo.unidade(id)
		assert_eq(ficha.pontos_de_onda, ficha.nivel, "pontos de %s" % id)


func test_inimigo_mais_forte_a_cada_nivel() -> void:
	for linha in ["infantaria", "arqueiro", "cavalaria"]:
		var anterior: FichaUnidade = null
		for nivel in [1, 2, 3]:
			var ficha := Catalogo.unidade(StringName("fraco_%s_%d" % [linha, nivel]))
			if anterior != null:
				assert_gt(ficha.vida, anterior.vida, "vida de %s" % ficha.id)
				assert_gt(ficha.ataque, anterior.ataque, "ataque de %s" % ficha.id)
				assert_gte(ficha.defesa, anterior.defesa, "defesa de %s" % ficha.id)
			anterior = ficha


## #209 (pedido do John): vida e ataque das tropas reduzidos, sem arredondar. Antes: infantaria 200 e 20
## (−10%), arqueiro 90 e 14 (−10%), cavalaria 320 e 26 (−20%).
## Mudou em 12/12/2026, pedido do John (#264): ataque do arqueiro −30%, antes 12,6, depois 8,8 (30% a
## menos sobre 12,6 dá 8,82; a ficha usa uma casa decimal, ficou 8,8).
## Mudou em 17/12/2026, pedido de John (tropa forte demais): ataque das tropas −20%, na ficha de cada
## uma (o multiplicador do balanceamento pegaria o Heitor também). Infantaria antes 18, depois 15,0 (−17%, decisão do John
## para a meta M5 do nível 2 continuar valendo);
## arqueiro antes 8,8, depois 7,9 (−10% só nele, decisão do John para o arqueiro ainda abater: 7,92, uma
## casa como a ficha); cavalaria antes 20,8, depois 16,6 (16,64).
func test_vida_e_ataque_das_tropas_do_balanceamento() -> void:
	# Mudou em 23/12/2026, pedido do John (cada tropa com 20% a mais que o inimigo do mesmo nível em vida, ataque e defesa): antes 180 e 15; 81 e 7,9; 256 e 16,6.
	# Mudou em 25/12/2026, pedido do John (ataque do arqueiro -20%: só arqueiros vencia com 20 vidas): antes 12,5, depois 10.
	# Mudou em 29/12/2026, pedido do John (lutas longas, opção B: vida dos dois lados e ataque das torres x 4, metade dos inimigos): vida antes 150, 105 e 180.
	# Mudou de novo em 29/12/2026, pedido do John ("a luta em si está demorada"): de 4 para 2 vezes; vida antes 600, 420 e 720.
	var esperado := { &"infantaria": [300.0, 18.0], &"arqueiro": [210.0, 10.0], &"cavalaria": [360.0, 21.0] }
	for id: StringName in esperado:
		var ficha := Catalogo.unidade(id)
		assert_almost_eq(ficha.vida, esperado[id][0], 0.0001, "vida de %s" % id)
		assert_almost_eq(ficha.ataque, esperado[id][1], 0.0001, "ataque de %s" % id)


## #209 (pedido do John): vida e ataque de todos os inimigos +25%, sem arredondar. Antes, por nível:
## infantaria 100 e 12, 170 e 16, 230 e 20; arqueiro 70 e 10, 110 e 13, 180 e 16; cavalaria 120 e 14,
## 200 e 18, 270 e 22.
func test_vida_e_ataque_dos_inimigos_do_balanceamento() -> void:
	# Mudou em 29/12/2026, pedido do John (lutas longas, opção B: vida dos dois lados e ataque das torres x 4, metade dos inimigos): a vida, antes 125, 212,5 e 287,5; 87,5, 137,5 e 225; 150, 250 e 337,5.
	# Mudou de novo em 29/12/2026, pedido do John ("a luta em si está demorada"): de 4 para 2 vezes; a vida, antes 500, 850 e 1150; 350, 550 e 900; 600, 1000 e 1350.
	var esperado := {
		"infantaria": [[250.0, 15.0], [425.0, 20.0], [575.0, 25.0]],
		"arqueiro": [[175.0, 12.5], [275.0, 16.25], [450.0, 20.0]],
		"cavalaria": [[300.0, 17.5], [500.0, 22.5], [675.0, 27.5]],
	}
	for linha: String in esperado:
		for nivel in [1, 2, 3]:
			var ficha := Catalogo.unidade(StringName("fraco_%s_%d" % [linha, nivel]))
			assert_almost_eq(ficha.vida, esperado[linha][nivel - 1][0], 0.0001, "vida de %s" % ficha.id)
			assert_almost_eq(ficha.ataque, esperado[linha][nivel - 1][1], 0.0001, "ataque de %s" % ficha.id)


## #209: o balanceamento mexe só em vida e ataque; a defesa de todos fica como era.
func test_a_defesa_de_ninguem_mudou() -> void:
	# Mudou em 18/12/2026, pedido de John (o jogo ficou rápido e difícil: defesa das tropas +20%, 2000 de Ouro no começo, dano das torres +20%): na ficha de cada
	# tropa (o multiplicador do balanceamento pegaria o Heitor também); infantaria antes 20, depois 24;
	# cavalaria antes 25, depois 30; o arqueiro tem 0 e fica 0.
	# Mudou em 20/12/2026, pedido do John: o arqueiro ganha defesa (a evolução, que multiplica a defesa,
	# não lhe dava nenhuma); antes 0, depois 15.
	var esperado := {
		# Mudou em 23/12/2026, pedido do John (cada tropa com 20% a mais que o inimigo do mesmo nível em vida, ataque e defesa): antes 24, 15 e 30.
		&"infantaria": 12.0, &"arqueiro": 0.0, &"cavalaria": 18.0,
		&"fraco_infantaria_1": 10.0, &"fraco_infantaria_2": 25.0, &"fraco_infantaria_3": 40.0,
		&"fraco_arqueiro_1": 0.0, &"fraco_arqueiro_2": 10.0, &"fraco_arqueiro_3": 20.0,
		&"fraco_cavalaria_1": 15.0, &"fraco_cavalaria_2": 30.0, &"fraco_cavalaria_3": 45.0,
	}
	assert_eq(esperado.size(), Catalogo.TROPAS.size() + Catalogo.INIMIGOS.size(), "todas as fichas")
	for id: StringName in esperado:
		assert_eq(Catalogo.unidade(id).defesa, esperado[id], "defesa de %s" % id)


func test_toda_ficha_de_unidade_tem_numeros_validos() -> void:
	for id: StringName in Catalogo.TROPAS + Catalogo.INIMIGOS:
		var ficha := Catalogo.unidade(id)
		assert_gt(ficha.vida, 0.0, "vida de %s" % id)
		assert_gt(ficha.ataque, 0.0, "ataque de %s" % id)
		assert_gte(ficha.defesa, 0.0, "defesa de %s" % id)
		assert_gt(ficha.intervalo, 0.0, "intervalo de %s" % id)
		assert_gt(ficha.raio, 0.0, "raio de %s" % id)
		assert_gt(ficha.velocidade, 0.0, "velocidade de %s" % id)
		assert_ne(ficha.nome, "", "nome de %s" % id)


func test_ficha_desconhecida_devolve_nulo() -> void:
	assert_null(Catalogo.unidade(&"nao_existe"))


func test_torre_do_gdd() -> void:
	# GDD §9: 300 de Ouro, 2 flechas por disparo; evoluções a 150 e 300 de Ouro.
	var torre := Catalogo.torre()
	assert_not_null(torre)
	assert_eq(torre.custo_ouro, 300)
	assert_eq(torre.niveis.size(), 3, "base e duas evoluções (D2)")
	assert_eq(torre.niveis[0].flechas_por_disparo, 2)
	assert_eq(torre.niveis[0].custo_ouro, 0, "a base não tem custo de evolução")
	assert_eq(torre.niveis[1].custo_ouro, 150)
	assert_eq(torre.niveis[2].custo_ouro, 300)


func test_ataque_e_raio_da_torre_50_por_cento_acima_do_202() -> void:
	# #202 (pedido do John): metade dos valores de antes, sem arredondar (7,5 e 4,5; evoluções 9,5 e
	# 5,25). Mudou em 12/12/2026, pedido do John (#264): 50% a mais no ataque e no raio, sem arredondar
	# (a ficha usa casas decimais): 7,5 x 1,5 = 11,25; 4,5 x 1,5 = 6,75; 9,5 x 1,5 = 14,25;
	# 5,25 x 1,5 = 7,875. Flechas, intervalo e custos não mudam.
	var niveis := Catalogo.torre().niveis
	# Mudou em 18/12/2026, pedido de John (o jogo ficou rápido e difícil: defesa das tropas +20%, 2000 de Ouro no começo, dano das torres +20%): o ataque de toda
	# torre vezes 1,2 (`ataque_da_torre` do balanceamento); antes 11,25, 14,25 e 14,25, depois 13,5, 17,1 e
	# 17,1. Raio, flechas e intervalo não mudam.
	# Mudou em 18/12/2026, pedido de John (a catapulta combinada mata demais e a torre de flechas fica inútil; cada uma com um papel: a de flechas caça o mais forte, com +40% de dano, e a catapulta fica para a massa, com área −25%): o ataque da ficha vezes 1,4 (11,25 → 15,75 e 14,25 → 19,95); no jogo, antes 13,5, 17,1 e 17,1,
	# depois 18,9, 23,94 e 23,94.
	# Mudou em 18/12/2026, pedido de John ("inverter o raio delas, a torre de flechas passa a ter o raio maior"): o raio, antes 6,75, 7,875 e 7,875 (hoje o da catapulta), depois 10,5, 11,25 e 12,0 (o dela antes).
	# Mudou em 20/12/2026, pedido do John (avaliação de balanceamento: as torres davam 40% do dano): a
	# torre de flechas perde os 20% do `ataque_da_torre` (que volta a 1,0; a ficha não muda); no jogo,
	# antes 18,9, 23,94 e 23,94, depois 15,75, 19,95 e 19,95. A catapulta não muda (ficha vezes 1,2).
	# Mudou em 29/12/2026, pedido do John (lutas longas, opção B: vida dos dois lados e ataque das torres x 4, metade dos inimigos): antes 15,75, 19,95 e 19,95.
	# Mudou de novo em 29/12/2026, pedido do John ("a luta em si está demorada"): de 4 para 2 vezes; antes 63, 79,8 e 79,8.
	var esperado := [[31.5, 10.5, 2], [39.9, 11.25, 2], [39.9, 12.0, 3]]
	for n in niveis.size():
		assert_almost_eq(niveis[n].ataque_por_flecha, esperado[n][0], 0.0001, "ataque do nível %d" % n)
		assert_almost_eq(niveis[n].raio, esperado[n][1], 0.0001, "raio do nível %d" % n)
		assert_eq(niveis[n].flechas_por_disparo, esperado[n][2], "flechas do nível %d" % n)
		assert_almost_eq(niveis[n].intervalo, 1.0, 0.0001, "intervalo do nível %d" % n)


func test_primeira_evolucao_da_torre_da_mais_raio_e_mais_ataque() -> void:
	var torre := Catalogo.torre()
	assert_gt(torre.niveis[1].raio, torre.niveis[0].raio)
	assert_gt(torre.niveis[1].ataque_por_flecha, torre.niveis[0].ataque_por_flecha)


func test_a_2a_evolucao_da_torre_exige_a_fortificacao() -> void:
	# Mudou em 16/12/2026, pedido do John (#274, Marco 2): com as eras no jogo, a 2ª evolução passa a
	# exigir a Fortificação (era 2), como no GDD v0.11 §8.4; antes nenhum nível exigia era (0, 0, 0),
	# depois 0, 0, 2.
	var niveis := Catalogo.torre().niveis
	assert_eq(niveis[0].era_exigida, 0)
	assert_eq(niveis[1].era_exigida, 0)
	assert_eq(niveis[2].era_exigida, 2)


func test_segunda_evolucao_da_torre_da_a_terceira_flecha() -> void:
	# Proposta aguardando o John (#58).
	assert_eq(Catalogo.torre().niveis[2].flechas_por_disparo, 3)


func test_velocidade_e_pausa_das_flechas_da_torre() -> void:
	# Decisão do construtor: a flecha cruza o raio da base em menos de meio segundo, e as flechas
	# de um disparo saem com uma pausa curta entre elas (GDD §9 e §11.7).
	var torre := Catalogo.torre()
	assert_eq(torre.velocidade_da_flecha, 20.0)
	assert_eq(torre.pausa_entre_flechas, 0.15)


## #208 (pedido do John): o abate rende a metade do que rendia, arredondada para cima; antes 15 e 8
## (nível 1), 18 e 9 (nível 2), 20 e 10 (nível 3). Igual nas três linhas.
## Mudou no #250 (pedido do John): o abate rende o dobro do que rendia no pacote; antes 8 e 4, 9 e 5,
## 10 e 5; depois 16 e 8, 18 e 10, 20 e 10. Igual nas três linhas.
func test_o_abate_rende_50_por_cento_mais_que_no_250() -> void:
	# Antes (#250, o dobro do #208): 16 e 8, 18 e 10, 20 e 10. Mudou em 12/12/2026, pedido do John
	# (#264): 50% a mais, sem sobra a arredondar: 16 x 1,5 = 24, 8 x 1,5 = 12, 18 x 1,5 = 27,
	# 10 x 1,5 = 15, 20 x 1,5 = 30.
	# Mudou de novo em 12/12/2026, pedido do John (#264): a metade, arredondada para cima; antes 24 e 12,
	# 27 e 15, 30 e 15; depois 12 e 6, 14 e 8, 15 e 8.
	# Mudou de novo em 12/12/2026, pedido do John (#264, a partida ficou dura demais): 25% a menos que
	# 24 e 12, 27 e 15, 30 e 15, arredondado para cima; antes 12 e 6, 14 e 8, 15 e 8; depois 18 e 9,
	# 21 e 12, 23 e 12.
	# Mudou em 13/12/2026, pedido do John (#264: números em variáveis): os arquivos dos inimigos voltam a
	# 24 e 12, 27 e 15, 30 e 15, e os 25% a menos vão para o `comida_do_abate` e o `ouro_do_abate` do arquivo de
	# balanceamento (0,75, em test_balanceamento); a ficha que o catálogo entrega não muda.
	# Mudou em 13/12/2026, pedido do John (#264: comida 30% a mais): a Comida do abate, antes 18, 21 e 23,
	# depois 24, 27 e 30 (o arquivo vezes 0,975, para cima); o Ouro não muda.
	# Mudou em 13/12/2026, pedido do John (#264: "reduzir um pouco a comida 10%", depois da vitória com 3,3 mil de Comida sobrando):
	# antes 24, 27 e 30, depois 22, 24 e 27 (o arquivo vezes 0,8775, para cima).
	# Mudou em 14/12/2026, pedido do John (#264: "cheguei ao final com mais de 6k de comida", opção A): Comida do abate −20% (0,8775 → 0,702);
	# antes 22, 24 e 27, depois 17, 19 e 22 (24, 27 e 30 vezes 0,702, para cima).
	# Mudou em 16/12/2026, pedido de John (balanceamento depois da derrota na 5ª onda: Heitor com vida 1200 e defesa 60, abate a 100% da ficha, 1500 de Comida e 900 de Ouro no começo, retorno de 25%):
	# o abate volta ao valor do arquivo; antes 17 e 9, 19 e 12, 22 e 12; depois 24 e 12, 27 e 15, 30 e 15.
	# Mudou em 17/12/2026, pedido de John (herói fraco e recurso escasso na 0c55077: Heitor 1800/60/80, 50% mais rápido e regenerando 10 por segundo, tropas 30% mais rápidas, abate 25% maior, 2000 de Comida e 1200 de Ouro no começo):
	# o abate 25% maior; antes 24 e 12, 27 e 15, 30 e 15; depois 30 e 15, 34 e 19 (33,75 e 18,75), 38 e 19
	# (37,5 e 18,75).
	# Mudou em 18/12/2026, pedido de John (o dobro de inimigos em pelotões e muita comida sobrando): abate
	# −40% (1,25 → 0,75); antes 30 e 15, 34 e 19, 38 e 19; depois 18 e 9, 21 e 12 (20,25 e 11,25), 23 e 12
	# (22,5 e 11,25).
	# Mudou de novo em 18/12/2026, pedido de John ("tomei uma surra": abate de volta a 1,25 e pelotões de 10 a 15): antes 18 e 9, 21 e 12, 23 e 12;
	# depois de volta a 30 e 15, 34 e 19, 38 e 19.
	# Mudou de novo em 18/12/2026, pedido de John (vitória com 20 vidas e muita sobra na 093d184; "avalie se é necessário os 3 e executar"; decisão do Claude: abate −20% e pelotões de até 12, sem força por onda): antes 30 e 15, 34 e 19, 38 e 19; depois 24 e 12, 27 e 15, 30 e 15.
	# Mudou em 20/12/2026, pedido do John (vitória comprando tudo com Ouro sobrando na 333c135: Ouro do abate −20%, 1,0 → 0,8; 1300 de Ouro no começo): o Ouro, antes 12, 15 e 15, depois 10 (9,6), 12 e 12; a Comida não muda.
	# Mudou em 23/12/2026, pedido do John (vitória perfeita na b01870a comprando tudo, com 4.565 de Ouro sobrando): Ouro do abate, 0,8 → 0,5; antes 10, 12 e 12, depois 6, 8 (7,5) e 8.
	# Mudou em 29/12/2026, pedido do John (lutas longas, opção B: vida dos dois lados e ataque das torres x 4, metade dos inimigos): cada abate vale mais
	# (Comida x 1,3 e Ouro x 2); antes 24 e 6, 27 e 8, 30 e 8.
	# Mudou em 30/12/2026, pedido do John ("a vinda deve ser constante", mais pressão e pelotão maior: 65% mais inimigos, pelotões de até 12): antes 32 e 12, 36 e 15, 39 e 15.
	var por_nivel := { 1: [27, 8], 2: [30, 9], 3: [33, 9] }
	for linha in ["infantaria", "arqueiro", "cavalaria"]:
		for nivel: int in por_nivel:
			var ficha := Catalogo.unidade(StringName("fraco_%s_%d" % [linha, nivel]))
			assert_eq(ficha.comida_por_abate, por_nivel[nivel][0], "Comida por abate de %s" % ficha.id)
			assert_eq(ficha.ouro_por_abate, por_nivel[nivel][1], "Ouro por abate de %s" % ficha.id)


func test_todo_inimigo_fraco_tira_uma_vida() -> void:
	# GDD §3.4: o inimigo comum tira 1 vida do castelo.
	for id in Catalogo.INIMIGOS:
		assert_eq(Catalogo.unidade(id).vidas_que_tira, 1, "vidas que %s tira" % id)


func test_a_praia_oferece_a_catapulta_depois_da_torre_de_flechas() -> void:
	# #275 (pedido do John): o ponto vazio oferece a torre de flechas e a catapulta.
	var tipos := Catalogo.fase(&"praia_de_troia").tipos_de_torre()
	assert_eq(tipos.size(), 2)
	assert_eq(tipos[0].id, &"torre")
	assert_eq(tipos[1].id, &"catapulta")
	assert_eq(tipos[1], Catalogo.catapulta())


func test_catapulta_com_os_numeros_aprovados() -> void:
	# #275, aprovado pelo John em 16/12/2026: preço 450; pedra com 1 s de voo; 0,3 s entre as pedras.
	# Por nível: custo, dano em área, área, intervalo, raio, raio interno, pedras, era exigida.
	var catapulta := Catalogo.catapulta()
	assert_eq(catapulta.nome, "Catapulta")
	assert_eq(catapulta.custo_ouro, 450)
	assert_true(catapulta.lanca_pedras())
	assert_almost_eq(catapulta.segundos_de_voo, 1.0, 0.0001)
	assert_almost_eq(catapulta.pausa_entre_flechas, 0.3, 0.0001)
	# Mudou em 17/12/2026, pedido de John (catapultas fortes demais): dano pela metade; antes 10, 12 e 14,
	# depois 5, 6 e 7. O resto não muda.
	var esperado := [
		# Mudou em 18/12/2026, pedido de John (o jogo ficou rápido e difícil: defesa das tropas +20%, 2000 de Ouro no começo, dano das torres +20%): o dano da
		# catapulta vezes 1,2 (`ataque_da_torre`); antes 5, 6 e 7, depois 6, 7,2 e 8,4.
		# Mudou em 18/12/2026, pedido de John (a catapulta combinada mata demais e a torre de flechas fica inútil; cada uma com um papel: a de flechas caça o mais forte, com +40% de dano, e a catapulta fica para a massa, com área −25%): área antes 1,5, 1,75 e 2,0, depois 1,125, 1,3125 e 1,5.
		# Mudou em 18/12/2026, pedido de John ("inverter o raio delas, a torre de flechas passa a ter o raio maior"): o raio, antes 10,5, 11,25 e 12,0, depois 6,75, 7,875 e 7,875 (o da torre de flechas antes); o
		# raio interno (3,5) não muda.
		# Mudou em 20/12/2026, pedido do John: o `ataque_da_torre` voltou a 1,0 para tirar 20% só da torre de
		# flechas; a ficha da catapulta passou de 5, 6 e 7 para 6, 7,2 e 8,4, e o dano no jogo não muda.
		# Mudou em 29/12/2026, pedido do John (lutas longas, opção B: vida dos dois lados e ataque das torres x 4, metade dos inimigos): antes 6, 7,2 e 8,4.
		# Mudou de novo em 29/12/2026, pedido do John ("a luta em si está demorada"): antes 24, 28,8 e 33,6.
		[0, 12.0, 1.125, 2.5, 6.75, 3.5, 1, 0],
		[225, 14.4, 1.3125, 2.3, 7.875, 3.5, 1, 0],
		[400, 16.8, 1.5, 2.1, 7.875, 3.5, 2, 2],
	]
	assert_eq(catapulta.niveis.size(), 3)
	for n in esperado.size():
		var nivel := catapulta.niveis[n]
		var e: Array = esperado[n]
		assert_eq(nivel.custo_ouro, e[0], "custo do nível %d" % n)
		assert_almost_eq(nivel.ataque_por_flecha, e[1], 0.0001, "dano do nível %d" % n)
		assert_almost_eq(nivel.area, e[2], 0.0001, "área do nível %d" % n)
		assert_almost_eq(nivel.intervalo, e[3], 0.0001, "intervalo do nível %d" % n)
		assert_almost_eq(nivel.raio, e[4], 0.0001, "raio do nível %d" % n)
		assert_almost_eq(nivel.raio_interno, e[5], 0.0001, "raio interno do nível %d" % n)
		assert_eq(nivel.flechas_por_disparo, e[6], "pedras do nível %d" % n)
		assert_eq(nivel.era_exigida, e[7], "era do nível %d" % n)


func test_a_torre_de_flechas_nao_lanca_pedras() -> void:
	assert_false(Catalogo.torre().lanca_pedras())
	assert_eq(Catalogo.torre().niveis[0].area, 0.0)
	assert_eq(Catalogo.torre().niveis[0].raio_interno, 0.0)


func test_o_heroi_da_praia_e_o_heitor_com_os_numeros_aprovados() -> void:
	# #277 (desenho confirmado pelo John em 16/12/2026): vida 600, ataque 45, defesa 35, corpo a corpo
	# como a infantaria, sem custo de Comida.
	# Mudou em 16/12/2026, pedido do John: o bloqueio fica 1 (o combate segura um inimigo por unidade);
	# antes 2 (GDD §7.6), depois 1.
	var heitor := Catalogo.unidade(&"heitor")
	assert_not_null(heitor)
	assert_eq(Catalogo.fase(&"praia_de_troia").heroi, heitor)
	assert_true(heitor.heroi)
	assert_eq(heitor.nome, "Heitor")
	assert_eq(heitor.lado, FichaUnidade.Lado.JOGADOR)
	# Mudou em 16/12/2026, pedido de John (balanceamento depois da derrota na 5ª onda): herói com pouca
	# vida e defesa; vida antes 600, depois 1200; defesa antes 35, depois 60; o ataque fica 45.
	# Mudou em 17/12/2026, pedido de John (herói fraco e recurso escasso na 0c55077): vida antes 1200,
	# depois 1800; ataque antes 45, depois 60; defesa antes 60, depois 80.
	# Mudou em 17/12/2026, pedido de John (velocidade geral +20%, ataque das tropas −20%, vida do Heitor −30%): vida antes 1800,
	# depois 1260 (1800 x 0,7).
	# Mudou em 29/12/2026, pedido do John (lutas longas, opção B: vida dos dois lados e ataque das torres x 4, metade dos inimigos): antes 1260.
	# Mudou de novo em 29/12/2026, pedido do John ("o Heitor está roubado, segura uma onda sozinho"): antes 5040.
	assert_eq(heitor.vida, 2016.0)
	# Mudou em 17/12/2026, pedido de John (Heitor com dano e regeneração altos na 10e3a41; mais velocidade): ataque antes 60, depois 50.
	# Mudou em 29/12/2026, pedido do John (lutas longas, opção B: vida dos dois lados e ataque das torres x 4, metade dos inimigos): antes 50, depois 150, para
	# a parte dele nos abates voltar à de antes.
	# Mudou de novo em 29/12/2026, pedido do John ("o Heitor está roubado, segura uma onda sozinho"): antes 150.
	assert_eq(heitor.ataque, 60.0)
	# Mudou em 21/12/2026, pedido do John ("a defesa do Heitor deve ser semelhante à do Aquiles, ele deve tankar bem"; opção 3: defesa 100 e regeneração 4, vida e ataque iguais): defesa antes 80, depois 100.
	assert_eq(heitor.defesa, 100.0)
	assert_eq(heitor.bloqueio, 1)
	assert_false(heitor.a_distancia)
	assert_eq(heitor.raio, Catalogo.unidade(&"infantaria").raio)
	# Mudou em 17/12/2026, pedido de John (herói fraco e recurso escasso na 0c55077): velocidade antes 1,0, depois 1,5
	# (50% mais rápido); regenera 10 de vida por segundo (regra nova; antes não regenerava).
	# Mudou em 17/12/2026, pedido de John (Heitor com dano e regeneração altos na 10e3a41; mais velocidade): velocidade antes
	# 1,5, depois 1,95 (+30%); regeneração antes 10 por segundo, depois 2.
	assert_eq(heitor.velocidade, 1.95)
	# Mudou em 21/12/2026, pedido do John ("a defesa do Heitor deve ser semelhante à do Aquiles, ele deve tankar bem"; opção 3: defesa 100 e regeneração 4, vida e ataque iguais): regeneração antes 2 por segundo, depois 4.
	# Mudou em 29/12/2026, pedido do John (lutas longas, opção B: vida dos dois lados e ataque das torres x 4, metade dos inimigos): antes 4.
	# Mudou de novo em 29/12/2026, pedido do John ("o Heitor está roubado, segura uma onda sozinho"): antes 16, na proporção da vida.
	assert_almost_eq(heitor.regeneracao_por_segundo, 6.4, 0.0001)
	# Pedido do John em 23/12/2026 (#295, regra nova): parado no castelo, recupera 20 por segundo; fora dele, 4.
	# Mudou em 29/12/2026, pedido do John (lutas longas, opção B: vida dos dois lados e ataque das torres x 4, metade dos inimigos): antes 20 no castelo.
	# Mudou de novo em 29/12/2026, pedido do John ("o Heitor está roubado, segura uma onda sozinho"): antes 80 no castelo.
	assert_eq(heitor.regeneracao_no_castelo, 32.0)
	assert_eq(heitor.custo_comida, 0)


func test_o_favor_da_praia_do_gdd() -> void:
	# GDD v0.11 §5.5: 100 no início, 1 por segundo; reviver custa 150 depois de 60 s.
	var praia := Catalogo.fase(&"praia_de_troia")
	assert_eq(praia.favor_inicial, 100)
	assert_eq(praia.renda_de_favor_por_segundo, 1)
	assert_eq(praia.segundos_para_reviver, 60.0)
	assert_eq(praia.favor_para_reviver, 150)


func test_o_chefe_aquiles_com_os_numeros_aprovados() -> void:
	# #278 (desenho confirmado pelo John em 16/12/2026): vida 2400, ataque 60, defesa 50, sem poderes,
	# abate 3 vezes o fraco de nível 1 (72 e 36 na ficha, com o balanceamento do abate por cima).
	var aquiles := Catalogo.unidade(&"aquiles")
	assert_not_null(aquiles)
	assert_true(aquiles.chefe)
	assert_eq(aquiles.nome, "Aquiles")
	assert_eq(aquiles.lado, FichaUnidade.Lado.INIMIGO)
	# Mudou em 18/12/2026, pedido de John (Aquiles com todos os status dobrados): antes vida 2400, ataque 60 e
	# defesa 50; depois 4800, 120 e 100.
	# Mudou em 27/12/2026, pedido do John ("para ele realmente ser um desafio"): vida antes 4800, depois 9000; e a fúria,
	# regra nova: com metade da vida, o dobro do ataque, dois golpes por segundo e 100 de vida por segundo.
	# Mudou em 29/12/2026, pedido do John (lutas longas, opção B: vida dos dois lados e ataque das torres x 4, metade dos inimigos): só o dobro para o
	# Aquiles, que não muda com a vida dos comuns (a ficha guarda 9000, que o balanceamento multiplica por 2); antes 9000. A recuperação dobra junto.
	assert_eq(aquiles.vida, 18000.0)
	assert_eq(aquiles.furia_abaixo_de, 0.5)
	assert_eq(aquiles.ataque_em_furia, 2.0)
	assert_eq(aquiles.intervalo_em_furia, 0.5)
	# Mudou em 30/12/2026, pedido do John ("Aquiles está com a regeneração muito alta"): antes 200.
	assert_eq(aquiles.regeneracao_em_furia, 60.0)
	assert_eq(aquiles.ataque, 120.0)
	assert_eq(aquiles.defesa, 100.0)
	# Mudou em 21/12/2026, pedido do John ("Aquiles deve ter regeneração também"): regenera 15 de vida por segundo
	# (antes 0), a mesma proporção do Heitor (4 em 1260, cerca de 0,3% por segundo).
	# Mudou em 29/12/2026, pedido do John (lutas longas, opção B: vida dos dois lados e ataque das torres x 4, metade dos inimigos): antes 15.
	assert_eq(aquiles.regeneracao_por_segundo, 30.0)
	assert_false(aquiles.a_distancia)
	var fraco := load("res://dados/inimigos/fraco_infantaria_1.tres") as FichaUnidade
	var base := load("res://dados/inimigos/aquiles.tres") as FichaUnidade
	assert_eq(base.comida_por_abate, fraco.comida_por_abate * 3)
	assert_eq(base.ouro_por_abate, fraco.ouro_por_abate * 3)
	var heitor := Catalogo.unidade(&"heitor")
	# Mudou em 16/12/2026, pedido de John (balanceamento depois da derrota na 5ª onda: Heitor com vida 1200 e defesa 60, abate a 100% da ficha, 1500 de Comida e 900 de Ouro no começo, retorno de 25%): com o Heitor
	# em 1200 de vida, o Aquiles tem o dobro; antes mais que o triplo (600), depois mais que o Heitor.
	assert_gt(aquiles.vida, heitor.vida, "acima do Heitor")


func test_o_aquiles_vem_so_na_ultima_onda_da_praia_pela_rota_do_meio() -> void:
	var ondas := Catalogo.fase(&"praia_de_troia").ondas
	for n in ondas.size() - 1:
		assert_null(ondas[n].chefe(), "onda %d" % (n + 1))
	var ultima := ondas[ondas.size() - 1]
	assert_eq(ultima.chefe(), Catalogo.unidade(&"aquiles"))
	var quantos := 0
	for grupo in ultima.grupos:
		if grupo.inimigo.chefe:
			quantos += grupo.quantidade
			assert_eq(grupo.rota, 1)
	assert_eq(quantos, 1)


## Mudou em 17/12/2026, pedido de John (herói fraco e recurso escasso na 0c55077): as tropas 30% mais rápidas; infantaria e
## arqueiro antes 1,0, depois 1,3; cavalaria antes 1,6, depois 2,1 (1,6 x 1,3 = 2,08). Os inimigos não mudam.
func test_a_velocidade_das_tropas_do_jogador() -> void:
	# Mudou em 17/12/2026, pedido de John (Heitor com dano e regeneração altos na 10e3a41; mais velocidade): +30% de novo;
	# infantaria e arqueiro antes 1,3, depois 1,69; cavalaria antes 2,1, depois 2,73.
	assert_eq(Catalogo.unidade(&"infantaria").velocidade, 1.69)
	assert_eq(Catalogo.unidade(&"arqueiro").velocidade, 1.69)
	assert_eq(Catalogo.unidade(&"cavalaria").velocidade, 2.73)
	assert_eq(Catalogo.unidade(&"fraco_infantaria_1").velocidade, 1.0)
	assert_eq(Catalogo.unidade(&"fraco_cavalaria_1").velocidade, 1.5)


## Pedido do John, 23/12/2026: em cada nível, a tropa tem 20% a mais que o inimigo equivalente em vida, defesa e
## dano por segundo (a base contra o nível 1, a 1ª evolução contra o 2, a 2ª contra o 3). O ataque do arqueiro é a
## exceção (pedido do John, 25/12/2026): 80% do golpe do inimigo, porque atirar de longe já é a vantagem dele.
func test_cada_tropa_tem_20_por_cento_a_mais_que_o_inimigo_do_mesmo_nivel() -> void:
	var fase := Catalogo.fase(&"praia_de_troia")
	var evolucoes := EvolucoesDasTropas.new(fase, null, null, null)
	for linha: String in ["infantaria", "cavalaria", "arqueiro"]:
		var base := Catalogo.unidade(StringName(linha))
		for nivel in 3:
			var tropa := base if nivel == 0 else evolucoes._evoluir_a_ficha(base, nivel)
			var inimigo := Catalogo.unidade(StringName("fraco_%s_%d" % [linha, nivel + 1]))
			var qual := "%s no nível %d" % [linha, nivel + 1]
			assert_almost_eq(tropa.vida, inimigo.vida * 1.2, 0.001, "vida: " + qual)
			assert_almost_eq(tropa.defesa, inimigo.defesa * 1.2, 0.001, "defesa: " + qual)
			var ataque := inimigo.ataque * (0.8 if linha == "arqueiro" else 1.2)
			assert_almost_eq(tropa.ataque, ataque, 0.001, "ataque: " + qual)
			assert_eq(tropa.intervalo, 1.0, "intervalo: " + qual)
