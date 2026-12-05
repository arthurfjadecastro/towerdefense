extends GutTest
# A economia dentro da partida: renda por tempo e recompensa por abate (GDD §4.2).

const Fabrica := preload("res://testes/apoio/fabrica.gd")
const Ajuda := preload("res://testes/apoio/ajuda.gd")

# Espera de 10 s = 200 passos. O inimigo vale 15 de Comida e 8 de Ouro.
var inimigo: FichaUnidade
var partida: Partida
var eventos: Array[Evento]


func before_each() -> void:
	inimigo = Fabrica.inimigo()
	partida = Partida.new(Fabrica.fase_com_ondas([Fabrica.onda_a(inimigo), _onda_b_sem_atraso()], 10.0))
	eventos = []


func _onda_b_sem_atraso() -> FichaOnda:
	return Fabrica.onda([Fabrica.grupo(inimigo, 2, 1, 0.0, 1.0)])


func _partida_sem_ondas() -> void:
	partida = Partida.new(Fabrica.fase_de_teste())


func test_partida_nova_tem_o_saldo_da_fase() -> void:
	assert_eq(partida.economia.comida, 1000)
	assert_eq(partida.economia.ouro, 1000)


func test_sem_chamar_a_onda_nao_ha_renda() -> void:
	Ajuda.rodar_recolhendo(partida, 1000, eventos)
	assert_eq(partida.economia.comida, 1000)
	assert_eq(partida.economia.ouro, 1000)


func test_renda_comeca_na_primeira_onda_chamada_no_passo_0() -> void:
	partida.chamar_primeira_onda()
	Ajuda.rodar_recolhendo(partida, 19, eventos)
	assert_eq(partida.economia.comida, 1000)
	assert_eq(partida.economia.ouro, 1000)
	Ajuda.rodar_recolhendo(partida, 1, eventos)
	assert_eq(partida.economia.comida, 1001)
	assert_eq(partida.economia.ouro, 1001)
	Ajuda.rodar_recolhendo(partida, 180, eventos)
	assert_eq(partida.economia.comida, 1010)
	assert_eq(partida.economia.ouro, 1010)
	assert_eq(partida.registro.comida_por_tempo, 10)
	assert_eq(partida.registro.ouro_por_tempo, 10)


func test_renda_conta_a_partir_do_passo_da_chamada() -> void:
	Ajuda.rodar_recolhendo(partida, 7, eventos)
	partida.chamar_primeira_onda()
	Ajuda.rodar_recolhendo(partida, 19, eventos)
	assert_eq(partida.relogio.passo, 26)
	assert_eq(partida.economia.comida, 1000)
	Ajuda.rodar_recolhendo(partida, 1, eventos)
	assert_eq(partida.relogio.passo, 27)
	assert_eq(partida.economia.comida, 1001)
	assert_eq(partida.economia.ouro, 1001)


func test_renda_vem_da_ficha_da_fase() -> void:
	var fase := Fabrica.fase_com_ondas([Fabrica.onda_a(inimigo), _onda_b_sem_atraso()], 10.0)
	fase.renda_de_comida_por_segundo = 3
	fase.renda_de_ouro_por_segundo = 0
	partida = Partida.new(fase)
	partida.chamar_primeira_onda()
	Ajuda.rodar_recolhendo(partida, 40, eventos)
	assert_eq(partida.economia.comida, 1006)
	assert_eq(partida.economia.ouro, 1000)


func test_fase_sem_ondas_nao_tem_renda() -> void:
	_partida_sem_ondas()
	Ajuda.rodar_recolhendo(partida, 1000, eventos)
	assert_eq(partida.economia.comida, 1000)
	assert_eq(partida.economia.ouro, 1000)


func test_abate_paga_a_recompensa() -> void:
	_partida_sem_ondas()
	var morto := partida.criar_inimigo(inimigo, 1)
	eventos.append_array(partida.recolher_eventos())
	morto.vida = 0.0
	Ajuda.rodar_recolhendo(partida, 1, eventos)
	assert_eq(partida.inimigos.size(), 0)
	assert_eq(partida.economia.comida, 1015)
	assert_eq(partida.economia.ouro, 1008)
	assert_eq(Ajuda.eventos_do_tipo(eventos, Evento.Tipo.INIMIGO_MORREU).size(), 1)
	assert_eq(Ajuda.eventos_do_tipo(eventos, Evento.Tipo.INIMIGO_MORREU)[0].inimigo, morto.id)
	assert_eq(Ajuda.eventos_do_tipo(eventos, Evento.Tipo.INIMIGO_MORREU)[0].rota, 1)
	assert_eq(Ajuda.eventos_do_tipo(eventos, Evento.Tipo.INIMIGO_MORREU)[0].valor, 15)
	assert_eq(partida.registro.abates, 1)
	assert_eq(partida.registro.comida_por_abate, 15)
	assert_eq(partida.registro.ouro_por_abate, 8)


func test_vida_negativa_tambem_e_morte() -> void:
	_partida_sem_ondas()
	partida.criar_inimigo(inimigo, 0).vida = -30.0
	Ajuda.rodar_recolhendo(partida, 1, eventos)
	assert_eq(partida.inimigos.size(), 0)
	assert_eq(partida.registro.abates, 1)


func test_inimigo_vivo_nao_morre() -> void:
	_partida_sem_ondas()
	partida.criar_inimigo(inimigo, 0)
	Ajuda.rodar_recolhendo(partida, 1, eventos)
	assert_eq(partida.inimigos.size(), 1)
	assert_eq(partida.economia.comida, 1000)
	assert_eq(partida.registro.abates, 0)


func test_a_lista_de_inimigos_continua_a_mesma_instancia() -> void:
	_partida_sem_ondas()
	var lista := partida.inimigos
	partida.criar_inimigo(inimigo, 0).vida = 0.0
	Ajuda.rodar_recolhendo(partida, 1, eventos)
	assert_same(partida.inimigos, lista)


func test_morrer_no_passo_em_que_chegaria_nao_tira_vida() -> void:
	_partida_sem_ondas()
	var morto := partida.criar_inimigo(inimigo, 0)
	# Mudou na N12 (#83): um passo antes do portão (25 u), não do fim da rota (20 u).
	morto.s = partida.mapa.comprimento_ate_o_portao(0) - 0.05
	morto.vida = 0.0
	Ajuda.rodar_recolhendo(partida, 1, eventos)
	assert_eq(partida.vidas, 20)
	assert_eq(partida.economia.comida, 1015)
	assert_eq(partida.registro.chegadas_por_rota[0], 0)
	assert_eq(partida.registro.abates, 1)


func test_chegar_ao_castelo_nao_da_recompensa() -> void:
	_partida_sem_ondas()
	var vivo := partida.criar_inimigo(inimigo, 0)
	# Mudou na N12 (#83): um passo antes do portão (25 u), não do fim da rota (20 u).
	vivo.s = partida.mapa.comprimento_ate_o_portao(0) - 0.05
	Ajuda.rodar_recolhendo(partida, 1, eventos)
	assert_eq(partida.vidas, 19)
	assert_eq(partida.economia.comida, 1000)
	assert_eq(partida.economia.ouro, 1000)
	assert_eq(partida.registro.abates, 0)


func test_dois_mortos_no_mesmo_passo_em_ordem_de_criacao() -> void:
	_partida_sem_ondas()
	var primeiro := partida.criar_inimigo(inimigo, 0)
	var segundo := partida.criar_inimigo(inimigo, 2)
	primeiro.vida = 0.0
	segundo.vida = 0.0
	Ajuda.rodar_recolhendo(partida, 1, eventos)
	assert_eq(partida.economia.comida, 1030)
	assert_eq(partida.economia.ouro, 1016)
	var mortes := Ajuda.eventos_do_tipo(eventos, Evento.Tipo.INIMIGO_MORREU)
	assert_eq(mortes.size(), 2)
	assert_eq(mortes[0].inimigo, primeiro.id)
	assert_eq(mortes[1].inimigo, segundo.id)
	assert_eq(partida.registro.abates, 2)


func test_vitoria_por_abate_no_mesmo_passo() -> void:
	_partida_sem_ondas()
	partida.entrada_encerrada = true
	partida.criar_inimigo(inimigo, 0).vida = 0.0
	Ajuda.rodar_recolhendo(partida, 1, eventos)
	assert_eq(partida.estado, Partida.Estado.VITORIA)
	assert_eq(partida.vidas, 20)
	assert_eq(partida.estrelas(), 3)


# --- O que o jogador recebe ao antecipar (GDD §4.3) ---


func test_antecipar_no_passo_20_paga_renda_pulada_e_extra() -> void:
	partida.chamar_primeira_onda()
	Ajuda.rodar_recolhendo(partida, 20, eventos)
	assert_eq(partida.economia.comida, 1001)
	assert_eq(partida.economia.ouro, 1001)
	assert_eq(partida.antecipar_onda(), Recusa.NENHUMA)
	assert_eq(partida.economia.comida, 1013)
	assert_eq(partida.economia.ouro, 1011)
	assert_eq(partida.registro.comida_por_antecipacao, 12)
	assert_eq(partida.registro.ouro_por_antecipacao, 10)
	assert_eq(partida.registro.comida_por_tempo, 1, "a renda pulada não entra em por tempo")


func test_antecipar_com_um_passo_faltando_nao_paga() -> void:
	partida.chamar_primeira_onda()
	Ajuda.rodar_recolhendo(partida, 199, eventos)
	assert_eq(partida.economia.comida, 1009)
	assert_eq(partida.economia.ouro, 1009)
	assert_eq(partida.antecipar_onda(), Recusa.NENHUMA)
	assert_eq(partida.economia.comida, 1009)
	assert_eq(partida.economia.ouro, 1009)
	assert_eq(partida.registro.comida_por_antecipacao, 0)


func test_antecipacao_recusada_nao_muda_o_saldo() -> void:
	assert_eq(partida.antecipar_onda(), Recusa.SEM_PROXIMA_ONDA, "antes da primeira")
	partida.chamar_primeira_onda()
	Ajuda.rodar_recolhendo(partida, 20, eventos)
	partida.relogio.pausar_tatica()
	assert_eq(partida.antecipar_onda(), Recusa.PAUSA)
	assert_eq(partida.economia.comida, 1001)
	partida.relogio.retomar()
	partida.antecipar_onda()
	var saldo := partida.economia.comida
	assert_eq(partida.antecipar_onda(), Recusa.SEM_PROXIMA_ONDA, "depois da última")
	assert_eq(partida.economia.comida, saldo)
	assert_eq(partida.registro.comida_por_antecipacao, 12)


func test_premio_antes_da_primeira_onda_e_zero() -> void:
	var premio := partida.premio_de_antecipar_agora()
	assert_eq(premio.comida, 0)
	assert_eq(premio.ouro, 0)


func test_premio_no_passo_20_e_o_que_antecipar_paga() -> void:
	partida.chamar_primeira_onda()
	Ajuda.rodar_recolhendo(partida, 20, eventos)
	var comida_antes := partida.economia.comida
	var ouro_antes := partida.economia.ouro
	var premio := partida.premio_de_antecipar_agora()
	assert_eq(premio.comida, 12)
	assert_eq(premio.ouro, 10)
	assert_eq(partida.economia.comida, comida_antes, "perguntar não paga")
	assert_eq(partida.registro.comida_por_antecipacao, 0, "perguntar não registra")
	partida.antecipar_onda()
	assert_eq(partida.economia.comida - comida_antes, premio.comida)
	assert_eq(partida.economia.ouro - ouro_antes, premio.ouro)


func test_premio_depois_da_ultima_onda_comecar_e_zero() -> void:
	partida.chamar_primeira_onda()
	Ajuda.rodar_recolhendo(partida, 20, eventos)
	partida.antecipar_onda()
	var premio := partida.premio_de_antecipar_agora()
	assert_eq(premio.comida, 0)
	assert_eq(premio.ouro, 0)


func test_antecipar_em_cadeia_com_tres_ondas() -> void:
	partida = Partida.new(Fabrica.fase_com_ondas([Fabrica.onda_a(inimigo), _onda_b_sem_atraso(), Fabrica.onda_a(inimigo)], 10.0))
	partida.chamar_primeira_onda()
	assert_eq(partida.antecipar_onda(), Recusa.NENHUMA)
	assert_eq(partida.economia.comida, 1013, "renda 10 + extra 3")
	assert_eq(partida.economia.ouro, 1012, "renda 10 + extra 2")
	assert_eq(partida.antecipar_onda(), Recusa.NENHUMA)
	assert_eq(partida.economia.comida, 1028, "renda 10 + extra 5")
	assert_eq(partida.economia.ouro, 1024, "renda 10 + extra 2")


# --- Correções da revisão ---


func test_premio_em_pausa_e_zero() -> void:
	partida.chamar_primeira_onda()
	Ajuda.rodar_recolhendo(partida, 20, eventos)
	partida.relogio.pausar_tatica()
	var premio := partida.premio_de_antecipar_agora()
	assert_eq(premio.comida, 0)
	assert_eq(premio.ouro, 0)


func test_premio_depois_de_desistir_e_zero() -> void:
	partida.chamar_primeira_onda()
	Ajuda.rodar_recolhendo(partida, 20, eventos)
	partida.desistir()
	var premio := partida.premio_de_antecipar_agora()
	assert_eq(premio.comida, 0)
	assert_eq(premio.ouro, 0)


func test_antecipar_no_passo_em_que_a_onda_comecaria_sozinha_nao_paga() -> void:
	partida.chamar_primeira_onda()
	Ajuda.rodar_recolhendo(partida, 200, eventos)
	var comida := partida.economia.comida
	var ouro := partida.economia.ouro
	var premio := partida.premio_de_antecipar_agora()
	assert_eq(premio.comida, 0)
	assert_eq(premio.ouro, 0)
	partida.antecipar_onda()
	assert_eq(partida.economia.comida, comida)
	assert_eq(partida.economia.ouro, ouro)
	assert_eq(partida.registro.antecipacoes, 0)


func test_renda_mantem_o_ritmo_depois_de_antecipar() -> void:
	partida.chamar_primeira_onda()
	Ajuda.rodar_recolhendo(partida, 20, eventos)
	partida.antecipar_onda()
	assert_eq(partida.economia.comida, 1013)
	Ajuda.rodar_recolhendo(partida, 19, eventos)
	assert_eq(partida.relogio.passo, 39)
	assert_eq(partida.economia.comida, 1013)
	Ajuda.rodar_recolhendo(partida, 1, eventos)
	assert_eq(partida.economia.comida, 1014)
	assert_eq(partida.economia.ouro, 1012)
	Ajuda.rodar_recolhendo(partida, 19, eventos)
	assert_eq(partida.economia.comida, 1014)
	Ajuda.rodar_recolhendo(partida, 1, eventos)
	assert_eq(partida.economia.comida, 1015)


func test_renda_para_depois_do_fim() -> void:
	partida.chamar_primeira_onda()
	Ajuda.rodar_recolhendo(partida, 20, eventos)
	partida.desistir()
	var comida := partida.economia.comida
	var ouro := partida.economia.ouro
	for _i in 100:
		partida.avancar_passo()
	assert_eq(partida.economia.comida, comida)
	assert_eq(partida.economia.ouro, ouro)


func _sessenta_quadros() -> void:
	for _i in 60:
		partida.avancar(1.0 / 60.0)


func test_renda_em_1x_por_quadros() -> void:
	partida.chamar_primeira_onda()
	_sessenta_quadros()
	assert_eq(partida.economia.comida, 1001)
	assert_eq(partida.economia.ouro, 1001)


func test_renda_em_2x_por_quadros() -> void:
	partida.chamar_primeira_onda()
	partida.relogio.definir_velocidade(2)
	_sessenta_quadros()
	assert_eq(partida.economia.comida, 1002)
	assert_eq(partida.economia.ouro, 1002)


func test_renda_em_pausa_por_quadros_e_zero() -> void:
	partida.chamar_primeira_onda()
	partida.relogio.pausar_tatica()
	_sessenta_quadros()
	assert_eq(partida.economia.comida, 1000)
	assert_eq(partida.economia.ouro, 1000)


func test_dado_negativo_nao_mexe_no_saldo_nem_no_registro() -> void:
	var fase := Fabrica.fase_com_ondas([Fabrica.onda_a(inimigo), _onda_b_sem_atraso()], 10.0)
	fase.renda_de_comida_por_segundo = -2
	fase.renda_de_ouro_por_segundo = -2
	partida = Partida.new(fase)
	partida.chamar_primeira_onda()
	Ajuda.rodar_recolhendo(partida, 40, eventos)
	assert_eq(partida.economia.comida, 1000)
	assert_eq(partida.registro.comida_por_tempo, 0)
	assert_eq(partida.registro.ouro_por_tempo, 0)


func test_premio_nunca_e_negativo() -> void:
	var fase := Fabrica.fase_com_ondas([Fabrica.onda_a(inimigo), _onda_b_sem_atraso()], 10.0)
	fase.renda_de_comida_por_segundo = -2
	fase.renda_de_ouro_por_segundo = -2
	fase.extra_da_antecipacao = -0.1
	# 180 passos pulados numa janela de 200 passos (o último número é a janela, não a espera).
	var premio := Premio.de_antecipar(fase, _onda_b_sem_atraso(), 180, 200)
	assert_eq(premio.comida, 0)
	assert_eq(premio.ouro, 0)
