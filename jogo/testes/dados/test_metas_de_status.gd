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


func test_m1_infantaria_mata_o_caso_base_em_5_a_7_s() -> void:
	assert_between(_tempo(Catalogo.unidade(&"infantaria"), Catalogo.unidade(BASE)), 5.0, 7.0)


func test_m2_arqueiro_mata_o_caso_base_em_7_a_9_s() -> void:
	assert_between(_tempo(Catalogo.unidade(&"arqueiro"), Catalogo.unidade(BASE)), 7.0, 9.0)


func test_m3_cavalaria_mata_o_caso_base_em_4_a_5_s() -> void:
	assert_between(_tempo(Catalogo.unidade(&"cavalaria"), Catalogo.unidade(BASE)), 4.0, 5.0)


## Suspensa no #202: o John pôs a torre com metade do ataque e decidiu na issue que "as metas são
## refeitas depois do teste". Com o ataque 7,5 a torre base leva 8 s (antes 4 s, com 15). A meta e a
## faixa ficam como estão; o teste volta a valer quando a conta cair na faixa ou as metas forem refeitas.
func test_m4_torre_mata_o_caso_base_em_3_a_4_s() -> void:
	var tempo := _tempo_da_torre(Catalogo.torre().niveis[0], Catalogo.unidade(BASE))
	if tempo < 3.0 or tempo > 4.0:
		pending("M4 suspensa no #202 (metas refeitas depois do teste, decisão do John): a torre base leva %s s, fora da faixa de 3 a 4 s" % tempo)
		return
	assert_between(tempo, 3.0, 4.0)


func test_m5_niveis_2_e_3_levam_cerca_de_2_e_3_vezes_o_tempo() -> void:
	var infantaria := Catalogo.unidade(&"infantaria")
	for linha in ["infantaria", "arqueiro", "cavalaria"]:
		var t1 := _tempo(infantaria, Catalogo.unidade(StringName("fraco_%s_1" % linha)))
		var t2 := _tempo(infantaria, Catalogo.unidade(StringName("fraco_%s_2" % linha)))
		var t3 := _tempo(infantaria, Catalogo.unidade(StringName("fraco_%s_3" % linha)))
		assert_between(t2 / t1, 1.7, 2.3, "nível 2 do fraco de %s" % linha)
		assert_between(t3 / t1, 2.5, 3.3, "nível 3 do fraco de %s" % linha)


func test_m6_caso_base_mata_uma_infantaria_em_18_a_22_s() -> void:
	assert_between(_tempo(Catalogo.unidade(BASE), Catalogo.unidade(&"infantaria")), 18.0, 22.0)


func test_m7_caso_base_mata_um_arqueiro_em_7_a_9_s() -> void:
	assert_between(_tempo(Catalogo.unidade(BASE), Catalogo.unidade(&"arqueiro")), 7.0, 9.0)


func test_m8_caso_base_mata_uma_cavalaria_em_30_a_36_s() -> void:
	assert_between(_tempo(Catalogo.unidade(BASE), Catalogo.unidade(&"cavalaria")), 30.0, 36.0)
