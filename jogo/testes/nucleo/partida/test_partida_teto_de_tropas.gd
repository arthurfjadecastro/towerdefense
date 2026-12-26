extends GutTest
# O teto de tropas (pedido do John, 26/12/2026; GDD §6.6): cada unidade viva em campo ocupa 1 lugar (o herói
# não), a compra que passa do teto é recusada e o teto sobe com a tecnologia de cada era, paga em Ouro, em
# ordem. Fase de teste: teto 10, depois 12 (Fortificação, 300) e 15 (Conquista, 500).

const Fabrica := preload("res://testes/apoio/fabrica.gd")

var partida: Partida


func before_each() -> void:
	partida = Partida.new(Fabrica.fase_com_teto())
	partida.economia.comida = 100000
	partida.economia.ouro = 2000


func _tropa(quantas: int) -> Array[FichaUnidade]:
	var lista: Array[FichaUnidade] = []
	for _i in quantas:
		lista.append(Fabrica.infantaria())
	return lista


func test_cada_unidade_em_campo_ocupa_um_lugar() -> void:
	assert_eq(partida.teto_de_tropas(), 10)
	assert_eq(partida.unidades_em_campo(), 0)
	assert_eq(partida.comprar_tropa(_tropa(3)), Recusa.NENHUMA)
	assert_eq(partida.comprar_tropa(_tropa(4)), Recusa.NENHUMA)
	assert_eq(partida.unidades_em_campo(), 7)
	assert_eq(partida.vagas_para_tropas(), 3)


func test_a_compra_ate_o_teto_vale_e_a_que_passa_e_recusada_sem_cobrar() -> void:
	partida.comprar_tropa(_tropa(7))
	var comida := partida.economia.comida
	assert_eq(partida.comprar_tropa(_tropa(4)), Recusa.TETO_DE_TROPAS)
	assert_eq(partida.economia.comida, comida, "recusada não cobra")
	assert_eq(partida.unidades_em_campo(), 7)
	assert_eq(partida.comprar_tropa(_tropa(3)), Recusa.NENHUMA, "exatamente até o teto")
	assert_eq(partida.vagas_para_tropas(), 0)
	assert_eq(partida.comprar_tropa(_tropa(2)), Recusa.TETO_DE_TROPAS)


func test_repetir_e_preset_tambem_respeitam_o_teto() -> void:
	partida.comprar_tropa(_tropa(6))
	assert_eq(partida.comprar_a_ultima_tropa(), Recusa.TETO_DE_TROPAS)
	partida.salvar_preset(0, _tropa(5))
	assert_eq(partida.comprar_preset(0), Recusa.TETO_DE_TROPAS)
	assert_eq(partida.unidades_em_campo(), 6)


func test_a_morte_libera_o_lugar() -> void:
	partida.comprar_tropa(_tropa(10))
	assert_eq(partida.vagas_para_tropas(), 0)
	for n in 2:
		partida.tropas.em_campo[0].unidades[n].vida = 0.0
	assert_eq(partida.unidades_em_campo(), 8, "a unidade morta não ocupa lugar")
	assert_eq(partida.comprar_tropa(_tropa(2)), Recusa.NENHUMA)


func test_o_heroi_nao_conta() -> void:
	var fase := Catalogo.fase(&"praia_de_troia")
	var praia := Partida.new(fase)
	assert_not_null(fase.heroi)
	assert_eq(praia.tropas.em_campo.size(), 1, "o herói está em campo")
	assert_eq(praia.unidades_em_campo(), 0)


func test_juntar_tropas_nao_muda_a_conta() -> void:
	partida.comprar_tropa(_tropa(4))
	partida.comprar_tropa(_tropa(4))
	var ids := partida.tropas.em_campo.map(func(t: Tropa) -> int: return t.id)
	assert_eq(partida.juntar_tropas(ids[1], ids[0]), Recusa.NENHUMA)
	for _i in 400:
		partida.avancar_passo()
	assert_eq(partida.unidades_em_campo(), 8)


func test_a_ampliacao_espera_a_era_e_o_ouro() -> void:
	assert_eq(partida.recusa_de_ampliar_teto_de_tropas(), Recusa.ERA_INSUFICIENTE)
	assert_eq(partida.ampliar_teto_de_tropas(), Recusa.ERA_INSUFICIENTE)
	partida.era = 2
	assert_eq(partida.teto_de_tropas(), 10, "a era só libera: o teto sobe com a compra")
	partida.economia.ouro = 299
	assert_eq(partida.ampliar_teto_de_tropas(), Recusa.SEM_OURO)
	partida.economia.ouro = 300
	assert_eq(partida.ampliar_teto_de_tropas(), Recusa.NENHUMA)
	assert_eq(partida.economia.ouro, 0)
	assert_eq(partida.teto_de_tropas(), 12)
	assert_eq(partida.recusa_de_ampliar_teto_de_tropas(), Recusa.ERA_INSUFICIENTE, "a segunda é da Conquista")


func test_as_duas_ampliacoes_vao_em_ordem_ate_o_maximo() -> void:
	partida.era = 3
	assert_eq(partida.ampliar_teto_de_tropas(), Recusa.NENHUMA)
	assert_eq(partida.teto_de_tropas(), 12, "na Conquista, a primeira compra ainda é a da Fortificação")
	assert_eq(partida.ampliar_teto_de_tropas(), Recusa.NENHUMA)
	assert_eq(partida.teto_de_tropas(), 15)
	assert_eq(partida.economia.ouro, 1200)
	assert_eq(partida.ampliar_teto_de_tropas(), Recusa.NIVEL_MAXIMO)
	assert_eq(partida.registro.valor_de("ampliações do teto de tropas"), "2")
	assert_eq(partida.registro.valor_de("ouro gasto no teto de tropas"), "800")
	assert_eq(partida.comandos.size(), 2, "as aceitas entram na lista de comandos")
	assert_eq(partida.comandos[0].nome, &"ampliar_teto_de_tropas")


func test_em_pausa_a_ampliacao_e_recusada() -> void:
	partida.era = 2
	partida.relogio.pausar_tatica()
	assert_eq(partida.recusa_de_ampliar_teto_de_tropas(), Recusa.PAUSA)
	assert_eq(partida.ampliar_teto_de_tropas(), Recusa.PAUSA)


func test_a_fase_sem_teto_nao_limita() -> void:
	var livre := Partida.new(Fabrica.fase_com_eras())
	livre.economia.comida = 100000
	for _i in 9:
		assert_eq(livre.comprar_tropa(_tropa(10)), Recusa.NENHUMA)
	assert_eq(livre.teto_de_tropas(), 0, "0: sem teto")
	assert_eq(livre.recusa_de_ampliar_teto_de_tropas(), Recusa.NIVEL_MAXIMO)
