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
## Mudou em 13/12/2026, pedido do John (#264: batalha dentro das ondas mais duradoura): vida em dobro
## nos dois lados (`vida_das_tropas` e `vida_dos_inimigos` = 2 no balanceamento), antes 180, 81 e 256, depois 360, 162 e 512.
## Mudou em 14/12/2026, pedido do John (#264: "pega a original e adiciona 50 porcento"): vida ×1,5 nos
## dois lados, antes ×2; antes 360, 162 e 512, depois 270, 121,5 e 384.
func test_vida_e_ataque_das_tropas_do_balanceamento() -> void:
	var esperado := { &"infantaria": [270.0, 18.0], &"arqueiro": [121.5, 8.8], &"cavalaria": [384.0, 20.8] }
	for id: StringName in esperado:
		var ficha := Catalogo.unidade(id)
		assert_almost_eq(ficha.vida, esperado[id][0], 0.0001, "vida de %s" % id)
		assert_almost_eq(ficha.ataque, esperado[id][1], 0.0001, "ataque de %s" % id)


## #209 (pedido do John): vida e ataque de todos os inimigos +25%, sem arredondar. Antes, por nível:
## infantaria 100 e 12, 170 e 16, 230 e 20; arqueiro 70 e 10, 110 e 13, 180 e 16; cavalaria 120 e 14,
## 200 e 18, 270 e 22.
## Mudou em 13/12/2026, pedido do John (#264: batalha dentro das ondas mais duradoura): vida em dobro
## nos dois lados (`vida_das_tropas` e `vida_dos_inimigos` = 2 no balanceamento), antes as do quadro x 1/2, depois o dobro.
## Mudou em 14/12/2026, pedido do John (#264: "pega a original e adiciona 50 porcento"): vida ×1,5 nos
## dois lados, antes ×2; a vida de cada ficha de inimigo × 1,5 em vez de × 2.
func test_vida_e_ataque_dos_inimigos_do_balanceamento() -> void:
	var esperado := {
		"infantaria": [[187.5, 15.0], [318.75, 20.0], [431.25, 25.0]],
		"arqueiro": [[131.25, 12.5], [206.25, 16.25], [337.5, 20.0]],
		"cavalaria": [[225.0, 17.5], [375.0, 22.5], [506.25, 27.5]],
	}
	for linha: String in esperado:
		for nivel in [1, 2, 3]:
			var ficha := Catalogo.unidade(StringName("fraco_%s_%d" % [linha, nivel]))
			assert_almost_eq(ficha.vida, esperado[linha][nivel - 1][0], 0.0001, "vida de %s" % ficha.id)
			assert_almost_eq(ficha.ataque, esperado[linha][nivel - 1][1], 0.0001, "ataque de %s" % ficha.id)


## #209: o balanceamento mexe só em vida e ataque; a defesa de todos fica como era.
func test_a_defesa_de_ninguem_mudou() -> void:
	var esperado := {
		&"infantaria": 20.0, &"arqueiro": 0.0, &"cavalaria": 25.0,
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
	# Mudou em 14/12/2026, pedido do John (#264: torre "um pouco acima da vida", que ficou ×1,5): ataque
	# ×1,75 no balanceamento, sem arredondar; antes 11,25 e 14,25, depois 19,6875 e 24,9375.
	var niveis := Catalogo.torre().niveis
	var esperado := [[19.6875, 6.75, 2], [24.9375, 7.875, 2], [24.9375, 7.875, 3]]
	for n in niveis.size():
		assert_almost_eq(niveis[n].ataque_por_flecha, esperado[n][0], 0.0001, "ataque do nível %d" % n)
		assert_almost_eq(niveis[n].raio, esperado[n][1], 0.0001, "raio do nível %d" % n)
		assert_eq(niveis[n].flechas_por_disparo, esperado[n][2], "flechas do nível %d" % n)
		assert_almost_eq(niveis[n].intervalo, 1.0, 0.0001, "intervalo do nível %d" % n)


func test_primeira_evolucao_da_torre_da_mais_raio_e_mais_ataque() -> void:
	var torre := Catalogo.torre()
	assert_gt(torre.niveis[1].raio, torre.niveis[0].raio)
	assert_gt(torre.niveis[1].ataque_por_flecha, torre.niveis[0].ataque_por_flecha)


func test_no_marco_1_nenhuma_evolucao_da_torre_exige_era() -> void:
	# Proposta aguardando o John (#68): o GDD §9 pede a 2ª era para a 2ª evolução,
	# mas as eras são do Marco 2 e a D2 pôs as duas evoluções no Marco 1.
	for nivel in Catalogo.torre().niveis:
		assert_eq(nivel.era_exigida, 0)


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
	var por_nivel := { 1: [22, 9], 2: [24, 12], 3: [27, 12] }
	for linha in ["infantaria", "arqueiro", "cavalaria"]:
		for nivel: int in por_nivel:
			var ficha := Catalogo.unidade(StringName("fraco_%s_%d" % [linha, nivel]))
			assert_eq(ficha.comida_por_abate, por_nivel[nivel][0], "Comida por abate de %s" % ficha.id)
			assert_eq(ficha.ouro_por_abate, por_nivel[nivel][1], "Ouro por abate de %s" % ficha.id)


func test_todo_inimigo_fraco_tira_uma_vida() -> void:
	# GDD §3.4: o inimigo comum tira 1 vida do castelo.
	for id in Catalogo.INIMIGOS:
		assert_eq(Catalogo.unidade(id).vidas_que_tira, 1, "vidas que %s tira" % id)
