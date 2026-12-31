extends GutTest
# As metas de tempo para matar (docs/STATUS_V0.md, #21) conferidas nas fichas de dados.
# M1 é decisão do John (D9, #33); M2 a M8 são proposta aguardando o John.
# Tempo para matar = golpes para zerar a vida × intervalo, um contra um.

const BASE := &"fraco_infantaria_1"


func _tempo(atacante: FichaUnidade, alvo: FichaUnidade) -> float:
	var dano := Dano.por_golpe(atacante.ataque, alvo.defesa)
	return Dano.golpes_para_matar(alvo.vida, dano) * atacante.intervalo


func _tempo_da_torre(nivel: FichaNivelTorre, alvo: FichaUnidade) -> float:
	var dano := Dano.por_golpe(nivel.ataque_por_flecha, alvo.defesa) * nivel.flechas_por_disparo
	return Dano.golpes_para_matar(alvo.vida, dano) * nivel.intervalo


## Meta suspensa até o John refazer as metas depois do teste do pacote (decisões na #202, para a torre,
## e na #209, para tropas e inimigos): afirma o valor de hoje, para uma regressão aparecer, e fica
## pendente com a faixa da meta, o medido e o motivo. A meta e a faixa continuam escritas no teste.
func _meta_a_refazer(medido: float, valor_de_hoje: float, faixa: String, issue: int) -> void:
	assert_almost_eq(medido, valor_de_hoje, 0.001)
	pending("meta de %s, medido %s s: a refazer depois do teste do pacote, decisão do John na #%d" % [
			faixa, ("%.2f" % medido).trim_suffix("0").trim_suffix("0").trim_suffix(".").replace(".", ","), issue])


## Meta M1: a infantaria mata o caso base em 5 a 7 s. Suspensa no #209.
func test_m1_infantaria_mata_o_caso_base_em_5_a_7_s() -> void:
	var tempo := _tempo(Catalogo.unidade(&"infantaria"), Catalogo.unidade(BASE))
	# Mudou no #209: infantaria com −10% de ataque e caso base com +25% de vida; antes 6 s, depois 8 s.
	# Mudou em 17/12/2026, pedido de John (ataque da infantaria −17%): antes 8 s, depois 10 s.
	# Mudou em 23/12/2026, pedido do John (cada tropa com 20% a mais que o inimigo do mesmo nível em vida, ataque e defesa): antes 10 s, depois 8 s.
	# Mudou em 29/12/2026, pedido do John (lutas longas, opção B: vida dos dois lados e ataque das torres x 4, metade dos inimigos): antes 8 s.
	# Mudou de novo em 29/12/2026, pedido do John ("a luta em si está demorada": de 4 para 2 vezes; Heitor mais fraco): antes 31.0.
	_meta_a_refazer(tempo, 16.0, "5 a 7 s", 209)


## Meta M2: o arqueiro mata o caso base em 7 a 9 s. Suspensa no #209.
func test_m2_arqueiro_mata_o_caso_base_em_7_a_9_s() -> void:
	var tempo := _tempo(Catalogo.unidade(&"arqueiro"), Catalogo.unidade(BASE))
	# Mudou no #209: arqueiro com −10% de ataque e caso base com +25% de vida; antes 8 s, depois 11 s.
	# Mudou em 12/12/2026, pedido do John (#264): ataque do arqueiro −30% (12,6 → 8,8). Antes 11 s, depois 16 s.
	# Mudou em 17/12/2026, pedido de John (ataque do arqueiro −10%): antes 16 s, depois 18 s.
	# Mudou em 23/12/2026, pedido do John (cada tropa com 20% a mais que o inimigo do mesmo nível em vida, ataque e defesa): antes 18 s, depois 11 s.
	# Mudou em 25/12/2026, pedido do John (ataque do arqueiro -20%: só arqueiros vencia com 20 vidas): antes 11 s, depois 14 s.
	# Mudou em 29/12/2026, pedido do John (lutas longas, opção B: vida dos dois lados e ataque das torres x 4, metade dos inimigos): antes 14 s.
	# Mudou de novo em 29/12/2026, pedido do John ("a luta em si está demorada": de 4 para 2 vezes; Heitor mais fraco): antes 55.0.
	_meta_a_refazer(tempo, 28.0, "7 a 9 s", 209)


## Meta M3: a cavalaria mata o caso base em 4 a 5 s. Suspensa no #209.
func test_m3_cavalaria_mata_o_caso_base_em_4_a_5_s() -> void:
	var tempo := _tempo(Catalogo.unidade(&"cavalaria"), Catalogo.unidade(BASE))
	# Mudou no #209: cavalaria com −20% de ataque e caso base com +25% de vida; antes 5 s, depois 7 s.
	# Mudou em 17/12/2026, pedido de John (ataque da cavalaria −20%): antes 7 s, depois 9 s.
	# Mudou em 23/12/2026, pedido do John (cada tropa com 20% a mais que o inimigo do mesmo nível em vida, ataque e defesa): antes 9 s, depois 7 s.
	# Mudou em 29/12/2026, pedido do John (lutas longas, opção B: vida dos dois lados e ataque das torres x 4, metade dos inimigos): antes 7 s.
	# Mudou de novo em 29/12/2026, pedido do John ("a luta em si está demorada": de 4 para 2 vezes; Heitor mais fraco): antes 27.0.
	_meta_a_refazer(tempo, 14.0, "4 a 5 s", 209)


## Meta M4: a torre base mata o caso base em 3 a 4 s (docs/STATUS_V0.md). Suspensa no #202: o John pôs a
## torre com metade do ataque e decidiu na issue que as metas são refeitas depois do teste. Até lá o
## teste prende o valor de hoje (uma regressão da torre aparece) e fica pendente.
func test_m4_torre_mata_o_caso_base_em_3_a_4_s() -> void:
	var tempo := _tempo_da_torre(Catalogo.torre().niveis[0], Catalogo.unidade(BASE))
	# Mudou no #202: torre com metade do ataque; antes 4,0 s, depois 8,0 s.
	# Mudou no #209: a torre não muda, mas o caso base ganhou +25% de vida (100 para 125); antes 8,0 s,
	# depois 10,0 s.
	# Mudou em 12/12/2026, pedido do John (#264): ataque da torre 50% maior (7,5 para 11,25 por flecha);
	# antes 10,0 s, depois 7,0 s.
	# Mudou em 18/12/2026, pedido de John (defesa das tropas +20%, 2000 de Ouro no começo, dano das torres +20%): antes 7,0 s, depois 6,0 s.
	# Mudou em 18/12/2026, pedido de John (cada torre com um papel: a de flechas caça o mais forte, com +40% de dano e o raio que era da catapulta; a catapulta com área −25% e o raio que era da torre de flechas): antes 6,0 s, depois 4,0 s (dentro da meta).
	# Mudou em 20/12/2026, pedido do John (avaliação de balanceamento: torre de flechas sem os 20% do
	# `ataque_da_torre`): antes 4,0 s, depois 5,0 s.
	_meta_a_refazer(tempo, 5.0, "3 a 4 s", 202)


func test_m5_niveis_2_e_3_levam_cerca_de_2_e_3_vezes_o_tempo() -> void:
	var infantaria := Catalogo.unidade(&"infantaria")
	for linha in ["infantaria", "arqueiro", "cavalaria"]:
		var t1 := _tempo(infantaria, Catalogo.unidade(StringName("fraco_%s_1" % linha)))
		var t2 := _tempo(infantaria, Catalogo.unidade(StringName("fraco_%s_2" % linha)))
		var t3 := _tempo(infantaria, Catalogo.unidade(StringName("fraco_%s_3" % linha)))
		assert_between(t2 / t1, 1.7, 2.3, "nível 2 do fraco de %s" % linha)
		assert_between(t3 / t1, 2.5, 3.3, "nível 3 do fraco de %s" % linha)


## Meta M6: o caso base mata uma infantaria em 18 a 22 s. Suspensa no #209.
func test_m6_caso_base_mata_uma_infantaria_em_18_a_22_s() -> void:
	var tempo := _tempo(Catalogo.unidade(BASE), Catalogo.unidade(&"infantaria"))
	# Mudou no #209: caso base com +25% de ataque e infantaria com −10% de vida; antes 20 s, depois 15 s.
	# Mudou em 23/12/2026, pedido do John (cada tropa com 20% a mais que o inimigo do mesmo nível em vida, ataque e defesa): antes 15 s, depois 12 s.
	# Mudou em 29/12/2026, pedido do John (lutas longas, opção B: vida dos dois lados e ataque das torres x 4, metade dos inimigos): antes 12 s.
	# Mudou de novo em 29/12/2026, pedido do John ("a luta em si está demorada": de 4 para 2 vezes; Heitor mais fraco): antes 45.0.
	_meta_a_refazer(tempo, 23.0, "18 a 22 s", 209)


## Meta M7: o caso base mata um arqueiro em 7 a 9 s. Suspensa no #209.
func test_m7_caso_base_mata_um_arqueiro_em_7_a_9_s() -> void:
	var tempo := _tempo(Catalogo.unidade(BASE), Catalogo.unidade(&"arqueiro"))
	# Mudou no #209: caso base com +25% de ataque e arqueiro com −10% de vida; antes 8 s, depois 6 s.
	# Mudou em 20/12/2026, pedido do John: arqueiro com defesa 15 (antes 0); antes 6 s, depois 7 s.
	# Mudou em 29/12/2026, pedido do John (lutas longas, opção B: vida dos dois lados e ataque das torres x 4, metade dos inimigos): antes 7 s.
	# Mudou de novo em 29/12/2026, pedido do John ("a luta em si está demorada": de 4 para 2 vezes; Heitor mais fraco): antes 28.0.
	_meta_a_refazer(tempo, 14.0, "7 a 9 s", 209)


## Meta M8: o caso base mata uma cavalaria em 30 a 36 s. Suspensa no #209.
func test_m8_caso_base_mata_uma_cavalaria_em_30_a_36_s() -> void:
	var tempo := _tempo(Catalogo.unidade(BASE), Catalogo.unidade(&"cavalaria"))
	# Mudou no #209: caso base com +25% de ataque e cavalaria com −20% de vida; antes 34 s, depois 22 s.
	# Mudou em 18/12/2026, pedido de John (defesa das tropas +20%, 2000 de Ouro no começo, dano das torres +20%): cavalaria com defesa 30 (antes
	# 25); antes 22 s, depois 23 s.
	# Mudou em 23/12/2026, pedido do John (cada tropa com 20% a mais que o inimigo do mesmo nível em vida, ataque e defesa): antes 23 s, depois 15 s.
	# Mudou em 29/12/2026, pedido do John (lutas longas, opção B: vida dos dois lados e ataque das torres x 4, metade dos inimigos): antes 15 s.
	# Mudou de novo em 29/12/2026, pedido do John ("a luta em si está demorada": de 4 para 2 vezes; Heitor mais fraco): antes 57.0.
	_meta_a_refazer(tempo, 29.0, "30 a 36 s", 209)
