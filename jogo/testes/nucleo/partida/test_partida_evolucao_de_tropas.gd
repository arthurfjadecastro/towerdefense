extends GutTest
# Evolução das tropas pela carta (#273, GDD v0.11 §7.7; ganhos decididos pelo John em 16/12/2026):
# a 1ª evolução exige a Fortificação e a 2ª a Conquista; custos em Ouro por linha (infantaria 130 e
# 220, arqueiro 90 e 160, cavalaria 200 e 350). Cada evolução dá +15% de vida, ataque e defesa,
# acumulado, e a unidade custa +20% de Comida, acumulado. Vale para as unidades em campo (a vida sobe
# na mesma proporção) e para as compradas depois. Infantaria e cavalaria bloqueiam 2 na 2ª.
# Fase de teste com as eras da `Fabrica` e 1000 de Ouro; infantaria de teste: vida 100, ataque 10,
# defesa 0, 70 de Comida.

const Fabrica := preload("res://testes/apoio/fabrica.gd")
const Roteiro := preload("res://testes/apoio/roteiro.gd")

var partida: Partida


func before_each() -> void:
	partida = Partida.new(Fabrica.fase_com_eras())


func _na_era(era: int) -> void:
	partida.era = era


func test_comeca_sem_evolucao_e_a_1a_exige_a_fortificacao() -> void:
	var inf := Fabrica.infantaria()
	assert_eq(partida.nivel_da_linha(FichaUnidade.Linha.INFANTARIA), 0)
	assert_eq(partida.custo_da_evolucao(inf), 130)
	assert_eq(partida.recusa_de_evoluir_tropa(inf), Recusa.ERA_INSUFICIENTE)
	assert_eq(partida.evoluir_tropa(inf), Recusa.ERA_INSUFICIENTE)
	assert_eq(partida.economia.ouro, 1000)
	assert_eq(partida.comandos.size(), 0)


func test_evoluir_paga_o_ouro_e_sobe_o_nivel_da_linha() -> void:
	_na_era(2)
	assert_eq(partida.evoluir_tropa(Fabrica.infantaria()), Recusa.NENHUMA)
	assert_eq(partida.economia.ouro, 870)
	assert_eq(partida.nivel_da_linha(FichaUnidade.Linha.INFANTARIA), 1)
	assert_eq(partida.nivel_da_linha(FichaUnidade.Linha.ARQUEIRO), 0, "só a linha evoluída")
	assert_eq(partida.comandos[0].nome, &"evoluir_tropa")
	var eventos := partida.recolher_eventos()
	assert_eq(eventos.size(), 1)
	assert_eq(eventos[0].tipo, Evento.Tipo.TROPA_EVOLUIDA)
	assert_eq(eventos[0].valor, FichaUnidade.Linha.INFANTARIA)


func test_a_2a_exige_a_conquista_e_depois_e_o_maximo() -> void:
	var inf := Fabrica.infantaria()
	_na_era(2)
	partida.evoluir_tropa(inf)
	assert_eq(partida.custo_da_evolucao(inf), 220)
	assert_eq(partida.evoluir_tropa(inf), Recusa.ERA_INSUFICIENTE)
	_na_era(3)
	assert_eq(partida.evoluir_tropa(inf), Recusa.NENHUMA)
	assert_eq(partida.economia.ouro, 1000 - 130 - 220)
	assert_eq(partida.evoluir_tropa(inf), Recusa.NIVEL_MAXIMO)
	assert_eq(partida.custo_da_evolucao(inf), -1)


func test_sem_ouro_recusa() -> void:
	_na_era(2)
	partida.economia.ouro = 199
	assert_eq(partida.evoluir_tropa(Fabrica.cavalaria()), Recusa.SEM_OURO)
	assert_eq(partida.evoluir_tropa(Fabrica.arqueiro()), Recusa.NENHUMA, "o arqueiro custa 90")


func test_em_pausa_recusa() -> void:
	_na_era(2)
	partida.relogio.pausar_tatica()
	assert_eq(partida.evoluir_tropa(Fabrica.infantaria()), Recusa.PAUSA)
	assert_eq(partida.recusa_de_evoluir_tropa(Fabrica.infantaria()), Recusa.PAUSA)


func test_a_ficha_evoluida_tem_15_por_cento_a_mais_acumulado_e_20_por_cento_de_comida() -> void:
	var inf := Fabrica.infantaria()
	inf.defesa = 20.0
	_na_era(3)
	partida.evoluir_tropa(inf)
	var n1 := partida.ficha_atual(inf)
	assert_almost_eq(n1.vida, 115.0, 0.0001)
	assert_almost_eq(n1.ataque, 11.5, 0.0001)
	assert_almost_eq(n1.defesa, 23.0, 0.0001)
	assert_eq(n1.custo_comida, 84)
	assert_eq(n1.nivel, 2)
	assert_eq(n1.id, inf.id, "o id não muda: o replay e o registro seguem pela linha")
	assert_eq(n1.bloqueio, 1)
	partida.evoluir_tropa(inf)
	var n2 := partida.ficha_atual(inf)
	assert_almost_eq(n2.vida, 132.25, 0.0001)
	assert_almost_eq(n2.ataque, 13.225, 0.0001)
	assert_eq(n2.custo_comida, 101, "70 × 1,44 = 100,8")
	assert_eq(n2.nivel, 3)
	assert_eq(n2.bloqueio, 2, "infantaria bloqueia 2 na 2ª")
	assert_eq(partida.proxima_ficha(inf), null, "nada depois da 2ª")


func test_o_arqueiro_nao_passa_a_bloquear() -> void:
	var arq := Fabrica.arqueiro()
	_na_era(3)
	partida.evoluir_tropa(arq)
	partida.evoluir_tropa(arq)
	assert_eq(partida.ficha_atual(arq).bloqueio, 0)


func test_proxima_ficha_mostra_o_ganho_antes_de_pagar() -> void:
	var inf := Fabrica.infantaria()
	var proxima := partida.proxima_ficha(inf)
	assert_almost_eq(proxima.vida, 115.0, 0.0001)
	assert_eq(proxima.custo_comida, 84)
	assert_eq(partida.ficha_atual(inf), inf, "sem evolução, a própria ficha")


func test_a_compra_depois_da_evolucao_sai_evoluida_e_paga_a_comida_nova() -> void:
	var inf := Fabrica.infantaria()
	_na_era(2)
	partida.evoluir_tropa(inf)
	var comida := partida.economia.comida
	assert_eq(partida.comprar_tropa(Fabrica.lista([Fabrica.infantaria(), Fabrica.infantaria()])), Recusa.NENHUMA)
	assert_eq(partida.economia.comida, comida - 168)
	var unidade := partida.tropas.em_campo[0].unidades[0]
	assert_eq(unidade.ficha.nivel, 2)
	assert_almost_eq(unidade.vida, 115.0, 0.0001)


func test_as_unidades_em_campo_evoluem_com_a_vida_proporcional() -> void:
	partida.comprar_tropa(Fabrica.lista([Fabrica.infantaria(), Fabrica.arqueiro()]))
	var tropa := partida.tropas.em_campo[0]
	var inf := tropa.unidades[0]
	var arq := tropa.unidades[1]
	inf.vida = 50.0
	_na_era(2)
	partida.evoluir_tropa(Fabrica.infantaria())
	assert_eq(inf.ficha.nivel, 2)
	assert_almost_eq(inf.vida, 57.5, 0.0001, "metade da vida nova")
	assert_eq(arq.ficha.nivel, 1, "o arqueiro não evoluiu")
	_na_era(3)
	partida.evoluir_tropa(Fabrica.infantaria())
	assert_eq(inf.ficha.nivel, 3)
	assert_almost_eq(inf.vida, 66.125, 0.0001)


func test_repetir_depois_da_evolucao_compra_a_tropa_evoluida() -> void:
	partida.comprar_tropa(Fabrica.lista([Fabrica.infantaria(), Fabrica.infantaria()]))
	_na_era(2)
	partida.evoluir_tropa(Fabrica.infantaria())
	assert_eq(partida.ultima_tropa()[0].nivel, 2, "a última tropa já vem com a ficha atual")
	var comida := partida.economia.comida
	assert_eq(partida.comprar_a_ultima_tropa(), Recusa.NENHUMA)
	assert_eq(partida.economia.comida, comida - 168)
	assert_eq(partida.tropas.em_campo[1].unidades[0].ficha.nivel, 2)


func test_o_registro_conta_as_evolucoes_de_tropa() -> void:
	_na_era(2)
	partida.evoluir_tropa(Fabrica.infantaria())
	partida.evoluir_tropa(Fabrica.arqueiro())
	assert_eq(partida.registro.valor_de("evoluções de tropa"), "2")
	assert_eq(partida.registro.valor_de("ouro gasto em evoluções de tropa"), "220")


func test_o_replay_repete_a_evolucao() -> void:
	partida.economia.ouro = 1000
	partida.evoluir_era()
	for _i in 100:
		partida.avancar_passo()
	partida.evoluir_tropa(Fabrica.infantaria())
	partida.comprar_tropa(Fabrica.lista([Fabrica.infantaria(), Fabrica.infantaria()]))
	for _i in 5:
		partida.avancar_passo()
	var copia := Partida.new(Fabrica.fase_com_eras())
	Roteiro.repetir_comandos(self, copia, partida.comandos, 106, func(_id: String) -> FichaUnidade: return Fabrica.infantaria())
	assert_eq(copia.comandos_como_texto(), partida.comandos_como_texto())
	assert_eq(copia.nivel_da_linha(FichaUnidade.Linha.INFANTARIA), 1)
	assert_eq(copia.economia.comida, partida.economia.comida)


func test_a_ficha_evoluida_leva_o_nome_da_evolucao() -> void:
	# Pedido do John em 21/12/2026: cada evolução tem nome (Infantaria Pesada, Infantaria Campeã…).
	var inf := Fabrica.infantaria()
	inf.nomes_das_evolucoes = PackedStringArray(["Infantaria Pesada", "Infantaria Campeã"])
	assert_eq(partida.proxima_ficha(inf).nome, "Infantaria Pesada")
	_na_era(2)
	partida.evoluir_tropa(inf)
	assert_eq(partida.ficha_atual(inf).nome, "Infantaria Pesada")
	assert_eq(partida.proxima_ficha(inf).nome, "Infantaria Campeã")
	_na_era(3)
	partida.evoluir_tropa(inf)
	assert_eq(partida.ficha_atual(inf).nome, "Infantaria Campeã")
	assert_null(partida.proxima_ficha(inf))


func test_sem_nomes_a_evolucao_fica_com_o_nome_da_base() -> void:
	var arq := Fabrica.arqueiro()
	_na_era(2)
	partida.evoluir_tropa(arq)
	assert_eq(partida.ficha_atual(arq).nome, arq.nome)
