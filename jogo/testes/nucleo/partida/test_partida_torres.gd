extends GutTest
# Construir e evoluir a torre (GDD §9 e D2), pelos comandos da partida. A fase de teste tem os
# pontos de torre (-10,-10) e (10,-10), 1000 de Ouro e a torre da `Fabrica` (300; evoluções a 150
# e 300).

const Fabrica := preload("res://testes/apoio/fabrica.gd")

var partida: Partida


func before_each() -> void:
	partida = Partida.new(Fabrica.fase_de_teste())


## Nada mudou desde o estado de `ouro`, `torres` construídas e `comandos` registrados.
func _nada_mudou(ouro: int, torres: int = 0, comandos: int = 0) -> void:
	assert_eq(partida.economia.ouro, ouro, "ouro")
	assert_eq(partida.torres.construidas.size(), torres, "torres")
	assert_eq(partida.comandos.size(), comandos, "comandos")
	assert_eq(partida.registro.torres_construidas, torres, "registro")
	assert_eq(partida.recolher_eventos().size(), 0, "eventos")


func test_construir_no_ponto_0() -> void:
	assert_eq(partida.construir_torre(0), Recusa.NENHUMA)
	assert_eq(partida.economia.ouro, 700)
	assert_eq(partida.torres.construidas.size(), 1)
	var torre := partida.torres.construidas[0]
	assert_eq(torre.id, 1)
	assert_eq(torre.ponto, 0)
	assert_eq(torre.pos, Vector2(-10, -10))
	assert_eq(torre.nivel, 0)
	assert_eq(partida.torres.no_ponto(0), torre)
	assert_null(partida.torres.no_ponto(1))
	var eventos := partida.recolher_eventos()
	assert_eq(eventos.size(), 1)
	assert_eq(eventos[0].tipo, Evento.Tipo.TORRE_CONSTRUIDA)
	assert_eq(eventos[0].valor, 0)
	assert_eq(eventos[0].inimigo, 0)
	assert_eq(eventos[0].rota, -1)
	assert_eq(partida.comandos.size(), 1)
	assert_eq(partida.comandos[0].nome, &"construir_torre")
	assert_eq(partida.comandos[0].dados, { "ponto": 0 })
	assert_eq(partida.registro.valor_de("torres construídas"), "1")
	assert_eq(partida.registro.valor_de("ouro gasto em torres"), "300")


func test_duas_torres_em_pontos_diferentes() -> void:
	assert_eq(partida.construir_torre(1), Recusa.NENHUMA)
	assert_eq(partida.construir_torre(0), Recusa.NENHUMA)
	assert_eq(partida.economia.ouro, 400)
	assert_eq(partida.torres.construidas.size(), 2)
	assert_eq(partida.torres.construidas[0].ponto, 1, "na ordem de construção")
	assert_eq(partida.torres.construidas[0].pos, Vector2(10, -10))
	assert_eq(partida.torres.construidas[1].id, 2)
	assert_eq(partida.torres.no_ponto(0), partida.torres.construidas[1])


func test_ponto_ocupado() -> void:
	partida.construir_torre(0)
	partida.recolher_eventos()
	assert_eq(partida.construir_torre(0), Recusa.PONTO_OCUPADO)
	_nada_mudou(700, 1, 1)


func test_ponto_invalido() -> void:
	assert_eq(partida.construir_torre(2), Recusa.PONTO_INVALIDO)
	assert_eq(partida.construir_torre(-1), Recusa.PONTO_INVALIDO)
	_nada_mudou(1000)


func test_fase_sem_torre_nao_aceita_construcao() -> void:
	var fase := Fabrica.fase_de_teste()
	fase.torre = null
	partida = Partida.new(fase)
	assert_eq(partida.construir_torre(0), Recusa.PONTO_INVALIDO)
	_nada_mudou(1000)
	assert_eq(partida.evoluir_torre(0), Recusa.SEM_TORRE)


func test_sem_ouro() -> void:
	partida.economia.ouro = 299
	assert_eq(partida.construir_torre(0), Recusa.SEM_OURO)
	_nada_mudou(299)
	partida.economia.ouro = 300
	assert_eq(partida.construir_torre(0), Recusa.NENHUMA)
	assert_eq(partida.economia.ouro, 0)


func test_em_pausa() -> void:
	partida.relogio.pausar_tatica()
	assert_eq(partida.construir_torre(0), Recusa.PAUSA)
	_nada_mudou(1000)
	partida.relogio.retomar()
	partida.construir_torre(0)
	partida.recolher_eventos()
	partida.relogio.pausar_menu()
	assert_eq(partida.evoluir_torre(0), Recusa.PAUSA)
	assert_eq(partida.torres.no_ponto(0).nivel, 0)
	_nada_mudou(700, 1, 1)


func test_partida_encerrada() -> void:
	partida.construir_torre(1)
	partida.desistir()
	partida.recolher_eventos()
	assert_eq(partida.construir_torre(0), Recusa.PARTIDA_ENCERRADA)
	assert_eq(partida.evoluir_torre(1), Recusa.PARTIDA_ENCERRADA)
	assert_eq(partida.torres.no_ponto(1).nivel, 0)
	_nada_mudou(700, 1, 2)


func test_a_ordem_das_recusas_de_construir() -> void:
	# Ponto ocupado e sem Ouro ao mesmo tempo: ocupado vem antes. Inválido vem antes de sem Ouro.
	partida.construir_torre(0)
	partida.economia.ouro = 0
	assert_eq(partida.construir_torre(0), Recusa.PONTO_OCUPADO)
	assert_eq(partida.construir_torre(5), Recusa.PONTO_INVALIDO)
	partida.relogio.pausar_tatica()
	assert_eq(partida.construir_torre(5), Recusa.PAUSA)


func test_construir_antes_da_primeira_onda_vale() -> void:
	# D6: todo comando de jogo funciona em tempo de partida, com ou sem onda.
	var inimigo := Fabrica.inimigo()
	partida = Partida.new(Fabrica.fase_com_ondas([Fabrica.onda([Fabrica.grupo(inimigo, 2, 0)])]))
	assert_false(partida.ondas.ja_comecou())
	assert_eq(partida.construir_torre(0), Recusa.NENHUMA)


func test_evoluir_ponto_vazio_ou_inexistente() -> void:
	assert_eq(partida.evoluir_torre(0), Recusa.SEM_TORRE)
	assert_eq(partida.evoluir_torre(2), Recusa.SEM_TORRE)
	assert_eq(partida.evoluir_torre(-1), Recusa.SEM_TORRE)
	_nada_mudou(1000)


func test_evoluir_duas_vezes_e_parar_no_maximo() -> void:
	partida.construir_torre(0)
	partida.recolher_eventos()
	assert_eq(partida.evoluir_torre(0), Recusa.NENHUMA)
	var torre := partida.torres.no_ponto(0)
	assert_eq(torre.nivel, 1)
	assert_eq(partida.economia.ouro, 550)
	var eventos := partida.recolher_eventos()
	assert_eq(eventos.size(), 1)
	assert_eq(eventos[0].tipo, Evento.Tipo.TORRE_EVOLUIDA)
	assert_eq(eventos[0].valor, 0)
	assert_eq(partida.comandos[1].nome, &"evoluir_torre")
	assert_eq(partida.comandos[1].dados, { "ponto": 0 })
	assert_eq(partida.registro.valor_de("evoluções de torre"), "1")
	assert_eq(partida.registro.valor_de("ouro gasto em torres"), "450")
	assert_eq(partida.evoluir_torre(0), Recusa.NENHUMA)
	assert_eq(torre.nivel, 2)
	assert_eq(partida.economia.ouro, 250)
	assert_eq(partida.registro.valor_de("evoluções de torre"), "2")
	assert_eq(partida.registro.valor_de("ouro gasto em torres"), "750")
	partida.recolher_eventos()
	assert_eq(partida.evoluir_torre(0), Recusa.NIVEL_MAXIMO)
	assert_eq(torre.nivel, 2)
	assert_eq(partida.economia.ouro, 250)
	assert_eq(partida.comandos.size(), 3)
	assert_eq(partida.registro.evolucoes_de_torre, 2)
	assert_eq(partida.recolher_eventos().size(), 0)


func test_evoluir_sem_ouro() -> void:
	partida.construir_torre(0)
	partida.recolher_eventos()
	partida.economia.ouro = 149
	assert_eq(partida.evoluir_torre(0), Recusa.SEM_OURO)
	assert_eq(partida.torres.no_ponto(0).nivel, 0)
	assert_eq(partida.registro.evolucoes_de_torre, 0)
	_nada_mudou(149, 1, 1)
	partida.economia.ouro = 150
	assert_eq(partida.evoluir_torre(0), Recusa.NENHUMA)
	partida.economia.ouro = 299
	assert_eq(partida.evoluir_torre(0), Recusa.SEM_OURO, "a 2ª custa 300")
	assert_eq(partida.torres.no_ponto(0).nivel, 1)


func test_a_era_exigida_trava_a_evolucao() -> void:
	var fase := Fabrica.fase_de_teste()
	fase.torre.niveis[2].era_exigida = 2
	partida = Partida.new(fase)
	partida.construir_torre(0)
	assert_eq(partida.evoluir_torre(0), Recusa.NENHUMA)
	partida.recolher_eventos()
	partida.economia.ouro = 0
	# Era insuficiente vem antes de sem Ouro.
	assert_eq(partida.evoluir_torre(0), Recusa.ERA_INSUFICIENTE)
	partida.economia.ouro = 1000
	assert_eq(partida.evoluir_torre(0), Recusa.ERA_INSUFICIENTE)
	_nada_mudou(1000, 1, 2)
	assert_eq(partida.torres.no_ponto(0).nivel, 1)
	partida.era = 2
	assert_eq(partida.evoluir_torre(0), Recusa.NENHUMA)
	assert_eq(partida.torres.no_ponto(0).nivel, 2)


func test_a_partida_comeca_na_primeira_era() -> void:
	assert_eq(partida.era, 1)


func test_nivel_maximo_vem_antes_de_sem_ouro() -> void:
	partida.construir_torre(0)
	partida.evoluir_torre(0)
	partida.evoluir_torre(0)
	partida.economia.ouro = 0
	assert_eq(partida.evoluir_torre(0), Recusa.NIVEL_MAXIMO)
