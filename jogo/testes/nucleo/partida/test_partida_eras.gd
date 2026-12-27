extends GutTest
# As eras do castelo (#272, GDD §8): Fundação → Fortificação → Conquista, pagas em Ouro no toque, com
# uma obra de alguns segundos; a era nova só vale no fim da obra. A era não muda números: libera
# evoluções (#274: a 2ª evolução da torre exige a Fortificação). Fase de teste com as eras da
# `Fabrica` (500 e 800 de Ouro, obras de 5 s = 100 passos) e 1000 de Ouro.

const Fabrica := preload("res://testes/apoio/fabrica.gd")
const Roteiro := preload("res://testes/apoio/roteiro.gd")
const PASSOS_DA_OBRA := 100

var partida: Partida


func before_each() -> void:
	partida = Partida.new(Fabrica.fase_com_eras())


func _rodar(passos: int) -> void:
	for _i in passos:
		partida.avancar_passo()


func _tipos(eventos: Array[Evento]) -> Array:
	var tipos := []
	for evento in eventos:
		tipos.append(evento.tipo)
	return tipos


func test_comeca_na_fundacao_sem_obra() -> void:
	assert_eq(partida.era, 1)
	assert_eq(partida.castelo.era_em_obra, 0)
	assert_eq(partida.castelo.nome_da_era(), "Fundação")
	assert_eq(partida.castelo.proxima_era().nome, "Fortificação")
	assert_eq(partida.recusa_de_evoluir_era(), Recusa.NENHUMA)


func test_evoluir_paga_no_toque_e_abre_a_obra() -> void:
	assert_eq(partida.evoluir_era(), Recusa.NENHUMA)
	assert_eq(partida.economia.ouro, 500)
	assert_eq(partida.era, 1, "a era nova só vale no fim da obra")
	assert_eq(partida.castelo.era_em_obra, 2)
	assert_almost_eq(partida.castelo.fracao_da_obra(), 0.0, 0.0001)
	var eventos := partida.recolher_eventos()
	assert_eq(_tipos(eventos), [Evento.Tipo.ERA_EM_OBRA])
	assert_eq(eventos[0].valor, 2)
	assert_eq(partida.comandos_como_texto(), partida.comandos[0].como_texto())
	assert_eq(partida.comandos[0].nome, &"evoluir_era")


func test_a_obra_dura_5_segundos_e_o_jogo_segue() -> void:
	partida.evoluir_era()
	partida.recolher_eventos()
	_rodar(PASSOS_DA_OBRA - 1)
	assert_eq(partida.era, 1)
	assert_eq(partida.castelo.era_em_obra, 2)
	assert_almost_eq(partida.castelo.fracao_da_obra(), 0.99, 0.0001)
	assert_eq(partida.relogio.passo, PASSOS_DA_OBRA - 1, "o jogo roda durante a obra")
	_rodar(1)
	assert_eq(partida.era, 2)
	assert_eq(partida.castelo.era_em_obra, 0)
	assert_eq(partida.castelo.nome_da_era(), "Fortificação")
	var eventos := partida.recolher_eventos()
	assert_eq(_tipos(eventos), [Evento.Tipo.ERA_SUBIU])
	assert_eq(eventos[0].valor, 2)


func test_durante_a_obra_recusa_outra_evolucao() -> void:
	partida.evoluir_era()
	assert_eq(partida.recusa_de_evoluir_era(), Recusa.OBRA_EM_ANDAMENTO)
	assert_eq(partida.evoluir_era(), Recusa.OBRA_EM_ANDAMENTO)
	assert_eq(partida.economia.ouro, 500)
	assert_eq(partida.comandos.size(), 1)


func test_sem_ouro_recusa_e_nada_muda() -> void:
	partida.economia.ouro = 499
	assert_eq(partida.recusa_de_evoluir_era(), Recusa.SEM_OURO)
	assert_eq(partida.evoluir_era(), Recusa.SEM_OURO)
	assert_eq(partida.economia.ouro, 499)
	assert_eq(partida.castelo.era_em_obra, 0)
	assert_eq(partida.comandos.size(), 0)
	assert_eq(partida.recolher_eventos().size(), 0)


func test_conquista_custa_800_e_depois_e_o_maximo() -> void:
	partida.economia.ouro = 1300
	partida.evoluir_era()
	_rodar(PASSOS_DA_OBRA)
	assert_eq(partida.castelo.proxima_era().custo_ouro, 800)
	assert_eq(partida.evoluir_era(), Recusa.NENHUMA)
	assert_eq(partida.economia.ouro, 0, "sem onda chamada, não entra renda")
	_rodar(PASSOS_DA_OBRA)
	assert_eq(partida.era, 3)
	assert_eq(partida.castelo.nome_da_era(), "Conquista")
	assert_null(partida.castelo.proxima_era())
	partida.economia.ouro = 5000
	assert_eq(partida.evoluir_era(), Recusa.NIVEL_MAXIMO)


func test_fase_sem_eras_nao_evolui() -> void:
	partida = Partida.new(Fabrica.fase_de_teste())
	assert_eq(partida.era, 1)
	assert_null(partida.castelo.proxima_era())
	assert_eq(partida.recusa_de_evoluir_era(), Recusa.NIVEL_MAXIMO)
	assert_eq(partida.evoluir_era(), Recusa.NIVEL_MAXIMO)


func test_em_pausa_recusa() -> void:
	partida.relogio.pausar_tatica()
	assert_eq(partida.evoluir_era(), Recusa.PAUSA)
	assert_eq(partida.recusa_de_evoluir_era(), Recusa.PAUSA)
	assert_eq(partida.economia.ouro, 1000)


func test_a_obra_nao_anda_em_pausa() -> void:
	partida.evoluir_era()
	partida.relogio.pausar_tatica()
	partida.avancar(10.0)
	assert_eq(partida.castelo.era_em_obra, 2)
	assert_almost_eq(partida.castelo.fracao_da_obra(), 0.0, 0.0001)


func test_o_registro_conta_as_evolucoes_de_era() -> void:
	partida.evoluir_era()
	_rodar(PASSOS_DA_OBRA)
	assert_eq(partida.registro.valor_de("evoluções de era"), "1")
	assert_eq(partida.registro.valor_de("ouro gasto em eras"), "500")
	assert_eq(partida.registro.valor_de("ouro gasto em torres"), "0", "a era não conta como torre")


func test_a_fortificacao_libera_a_2a_evolucao_da_torre() -> void:
	# #274: a 2ª evolução exige a Fortificação (era 2). Durante a obra ainda não vale.
	partida.fase.torre.niveis[2].era_exigida = 2
	partida.economia.ouro = 5000
	partida.construir_torre(0)
	partida.evoluir_torre(0)
	assert_eq(partida.evoluir_torre(0), Recusa.ERA_INSUFICIENTE)
	partida.evoluir_era()
	assert_eq(partida.recusa_de_evoluir_torre(0), Recusa.ERA_INSUFICIENTE, "durante a obra")
	_rodar(PASSOS_DA_OBRA)
	assert_eq(partida.evoluir_torre(0), Recusa.NENHUMA)
	assert_eq(partida.torres.no_ponto(0).nivel, 2)


func test_a_era_ainda_aceita_escrita_direta() -> void:
	# Os testes de tela pulam a obra escrevendo a era.
	partida.era = 3
	assert_eq(partida.castelo.era, 3)
	assert_eq(partida.recusa_de_evoluir_era(), Recusa.NIVEL_MAXIMO)


func test_a_partida_roteirizada_repete_a_evolucao_de_era() -> void:
	partida.evoluir_era()
	_rodar(PASSOS_DA_OBRA + 5)
	var copia := Partida.new(Fabrica.fase_com_eras())
	Roteiro.repetir_comandos(self, copia, partida.comandos, PASSOS_DA_OBRA + 5, func(_id: String) -> FichaUnidade: return null)
	assert_eq(copia.era, 2)
	assert_eq(copia.comandos_como_texto(), partida.comandos_como_texto())


# --- A barra de abates (pedido do John em 27/12/2026): a era pede inimigos abatidos, além do Ouro ---


func _pedindo(abates: int) -> void:
	var fase := Fabrica.fase_com_eras()
	fase.eras[1].abates_para_evoluir = abates
	partida = Partida.new(fase)


func test_a_era_pede_os_abates_antes_do_ouro() -> void:
	_pedindo(3)
	partida.economia.ouro = 0
	assert_eq(partida.recusa_de_evoluir_era(), Recusa.SEM_ABATES)
	partida.economia.ouro = 5000
	partida.registro.abates = 2
	assert_eq(partida.evoluir_era(), Recusa.SEM_ABATES)
	assert_eq(partida.economia.ouro, 5000, "recusada, não paga")
	assert_eq(partida.castelo.abates_que_faltam(), 1)
	assert_almost_eq(partida.castelo.fracao_dos_abates(), 0.6667, 0.001)
	partida.registro.abates = 3
	assert_eq(partida.castelo.abates_que_faltam(), 0)
	partida.economia.ouro = 499
	assert_eq(partida.recusa_de_evoluir_era(), Recusa.SEM_OURO)
	partida.economia.ouro = 500
	assert_eq(partida.evoluir_era(), Recusa.NENHUMA)


func test_sem_pedir_abates_so_o_ouro_conta() -> void:
	assert_eq(partida.castelo.abates_que_faltam(), 0)
	assert_eq(partida.castelo.fracao_dos_abates(), 1.0)
	partida.era = 3
	assert_eq(partida.castelo.abates_que_faltam(), 0, "na última era não falta nada")
