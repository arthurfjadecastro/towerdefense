extends GutTest
const Fabrica := preload("res://testes/apoio/fabrica.gd")
const Ajuda := preload("res://testes/apoio/ajuda.gd")
# A partida: inimigos nas rotas, vidas do castelo, vitória e derrota (GDD §3.4, §10 e §12).
# Fase de teste: rota 0 com 20 u mais 5 u até o portão, velocidade_base 1, 20 passos por segundo
# (0,05 u por passo): o inimigo da rota 0 chega ao portão no passo 500 (decisão #83, N12).

var partida: Partida
var ficha_da_fase: FichaFase


func before_each() -> void:
	ficha_da_fase = Fabrica.fase_de_teste()
	partida = Partida.new(ficha_da_fase)


func test_partida_nova() -> void:
	assert_eq(partida.vidas, 20)
	assert_eq(partida.estado, Partida.Estado.EM_CURSO)
	assert_eq(partida.inimigos.size(), 0)
	assert_eq(partida.relogio.passo, 0)
	assert_false(partida.entrada_encerrada)
	assert_eq(partida.recolher_eventos().size(), 0)


func test_criar_inimigo() -> void:
	var ficha := Fabrica.inimigo()
	var a := partida.criar_inimigo(ficha, 0)
	assert_not_null(a)
	assert_eq(a.s, 0.0)
	assert_eq(a.vida, 100.0)
	assert_eq(a.id, 1)
	assert_eq(a.rota, 0)
	assert_eq(a.onda, 0)
	var b := partida.criar_inimigo(ficha, 1)
	assert_eq(b.id, 2)
	assert_eq(partida.inimigos.size(), 2)
	assert_eq(partida.registro.inimigos_criados, 2)
	var eventos := partida.recolher_eventos()
	assert_eq(eventos.size(), 2)
	assert_eq(eventos[0].tipo, Evento.Tipo.INIMIGO_ENTROU)
	assert_eq(eventos[0].inimigo, 1)
	assert_eq(eventos[0].rota, 0)
	assert_eq(eventos[1].inimigo, 2)
	assert_eq(eventos[1].rota, 1)


func test_criar_inimigo_em_rota_que_nao_existe() -> void:
	assert_null(partida.criar_inimigo(Fabrica.inimigo(), 3))
	assert_null(partida.criar_inimigo(Fabrica.inimigo(), -1))
	assert_eq(partida.inimigos.size(), 0)
	assert_eq(partida.recolher_eventos().size(), 0)
	assert_eq(partida.registro.inimigos_criados, 0)
	assert_eq(partida.criar_inimigo(Fabrica.inimigo(), 0).id, 1, "o id não foi gasto")


func test_um_passo_move_pela_velocidade() -> void:
	var normal := partida.criar_inimigo(Fabrica.inimigo(1.0), 0)
	var rapido := partida.criar_inimigo(Fabrica.inimigo(1.5), 0)
	partida.avancar_passo()
	assert_almost_eq(normal.s, 0.05, 0.000001)
	assert_almost_eq(rapido.s, 0.075, 0.000001)


func test_velocidade_base_da_fase_multiplica() -> void:
	ficha_da_fase.velocidade_base = 2.0
	partida = Partida.new(ficha_da_fase)
	var inimigo := partida.criar_inimigo(Fabrica.inimigo(1.0), 0)
	partida.avancar_passo()
	assert_almost_eq(inimigo.s, 0.1, 0.000001)


func test_chegada_no_passo_500() -> void:
	# Mudou na N12 (#83): a chegada é no portão, 25 u = 500 passos (eram 20 u = 400).
	partida.criar_inimigo(Fabrica.inimigo(), 0)
	partida.recolher_eventos()
	Ajuda.rodar(partida, 499)
	assert_eq(partida.inimigos.size(), 1, "ainda na rota")
	assert_eq(partida.vidas, 20)
	assert_eq(partida.recolher_eventos().size(), 0)
	partida.avancar_passo()
	assert_eq(partida.inimigos.size(), 0)
	assert_eq(partida.vidas, 19)
	var eventos := partida.recolher_eventos()
	assert_eq(eventos.size(), 1)
	assert_eq(eventos[0].tipo, Evento.Tipo.INIMIGO_CHEGOU)
	assert_eq(eventos[0].inimigo, 1)
	assert_eq(eventos[0].rota, 0)
	assert_eq(eventos[0].valor, 1)
	assert_eq(eventos[0].passo, 499)


func test_inimigo_que_tira_duas_vidas() -> void:
	# Mudou na N12 (#83): a chegada é no portão, 25 u = 500 passos (eram 20 u = 400).
	partida.criar_inimigo(Fabrica.inimigo(1.0, 2), 0)
	Ajuda.rodar(partida, 500)
	assert_eq(partida.vidas, 18)


func test_vidas_nao_ficam_negativas() -> void:
	# Mudou na N12 (#83): a chegada é no portão, 25 u = 500 passos (eram 20 u = 400).
	partida.vidas = 1
	partida.criar_inimigo(Fabrica.inimigo(1.0, 2), 0)
	partida.recolher_eventos()
	Ajuda.rodar(partida, 500)
	assert_eq(partida.vidas, 0)
	var chegadas := Ajuda.eventos_do_tipo(partida.recolher_eventos(), Evento.Tipo.INIMIGO_CHEGOU)
	assert_eq(chegadas.size(), 1)
	assert_eq(chegadas[0].valor, 1, "só a vida que existia")


func test_derrota_quando_as_vidas_zeram() -> void:
	# Mudou na N12 (#83): a chegada é no portão, 25 u = 500 passos (eram 20 u = 400).
	partida.vidas = 1
	partida.criar_inimigo(Fabrica.inimigo(), 0)
	partida.recolher_eventos()
	Ajuda.rodar(partida, 500)
	assert_eq(partida.estado, Partida.Estado.DERROTA)
	assert_eq(partida.estrelas(), 0)
	var fins := Ajuda.eventos_do_tipo(partida.recolher_eventos(), Evento.Tipo.FIM_DE_FASE)
	assert_eq(fins.size(), 1)
	assert_eq(fins[0].valor, Partida.Estado.DERROTA)
	assert_eq(fins[0].passo, 499)


func test_depois_do_fim_nada_muda() -> void:
	# Mudou na N12 (#83): a chegada é no portão, 25 u = 500 passos (eram 20 u = 400).
	partida.vidas = 1
	partida.criar_inimigo(Fabrica.inimigo(), 0)
	Ajuda.rodar(partida, 10)
	var segundo := partida.criar_inimigo(Fabrica.inimigo(), 1)
	Ajuda.rodar(partida, 490)
	assert_eq(partida.estado, Partida.Estado.DERROTA)
	partida.recolher_eventos()
	var passo := partida.relogio.passo
	var s := segundo.s
	Ajuda.rodar(partida, 100)
	assert_eq(partida.relogio.passo, passo)
	assert_eq(segundo.s, s)
	assert_eq(partida.recolher_eventos().size(), 0)
	assert_eq(partida.avancar(1.0), 0)
	assert_null(partida.criar_inimigo(Fabrica.inimigo(), 0))


func test_mapa_vazio_sem_entrada_encerrada_nao_e_vitoria() -> void:
	Ajuda.rodar(partida, 10)
	assert_eq(partida.estado, Partida.Estado.EM_CURSO)


func test_vitoria_quando_o_ultimo_inimigo_chega_com_vidas_sobrando() -> void:
	# Mudou na N12 (#83): a chegada é no portão, 25 u = 500 passos (eram 20 u = 400).
	partida.criar_inimigo(Fabrica.inimigo(), 0)
	partida.entrada_encerrada = true
	Ajuda.rodar(partida, 499)
	assert_eq(partida.estado, Partida.Estado.EM_CURSO, "ainda há um inimigo vivo")
	partida.avancar_passo()
	assert_eq(partida.estado, Partida.Estado.VITORIA)
	assert_eq(partida.vidas, 19)


func test_vitoria_com_entrada_encerrada_e_nenhum_inimigo() -> void:
	partida.entrada_encerrada = true
	partida.avancar_passo()
	assert_eq(partida.estado, Partida.Estado.VITORIA)
	var fins := Ajuda.eventos_do_tipo(partida.recolher_eventos(), Evento.Tipo.FIM_DE_FASE)
	assert_eq(fins.size(), 1)
	assert_eq(fins[0].valor, Partida.Estado.VITORIA)


func test_duas_chegadas_no_mesmo_passo_zerando_as_vidas_e_derrota() -> void:
	# Mudou na N12 (#83): a chegada é no portão, 25 u = 500 passos (eram 20 u = 400).
	partida.vidas = 1
	partida.criar_inimigo(Fabrica.inimigo(), 0)
	partida.criar_inimigo(Fabrica.inimigo(), 0)
	partida.entrada_encerrada = true
	partida.recolher_eventos()
	Ajuda.rodar(partida, 500)
	assert_eq(partida.estado, Partida.Estado.DERROTA)
	assert_eq(partida.vidas, 0)
	var eventos := partida.recolher_eventos()
	var chegadas := Ajuda.eventos_do_tipo(eventos, Evento.Tipo.INIMIGO_CHEGOU)
	assert_eq(chegadas.size(), 2)
	assert_eq(chegadas[0].inimigo, 1)
	assert_eq(chegadas[0].valor, 1, "o primeiro tira a última vida")
	assert_eq(chegadas[1].inimigo, 2)
	assert_eq(chegadas[1].valor, 0, "o segundo chega com as vidas já em zero")
	var fins := Ajuda.eventos_do_tipo(eventos, Evento.Tipo.FIM_DE_FASE)
	assert_eq(fins.size(), 1)
	assert_eq(fins[0].valor, Partida.Estado.DERROTA)
	assert_eq(partida.registro.chegadas_por_rota, [2, 0, 0] as Array[int])
	assert_eq(partida.registro.vidas_perdidas_por_rota, [1, 0, 0] as Array[int])


func test_estrelas_na_vitoria() -> void:
	var casos := {20: 3, 17: 3, 16: 2, 10: 2, 9: 1, 1: 1}
	for vidas in casos:
		var p := Partida.new(Fabrica.fase_de_teste())
		p.vidas = vidas
		p.entrada_encerrada = true
		p.avancar_passo()
		assert_eq(p.estado, Partida.Estado.VITORIA, "vitória com %d vidas" % vidas)
		assert_eq(p.estrelas(), casos[vidas], "estrelas com %d vidas" % vidas)
		assert_eq(p.registro.estrelas, casos[vidas], "estrelas no registro com %d vidas" % vidas)


func test_estrelas_em_curso_sao_zero() -> void:
	assert_eq(partida.estrelas(), 0)


func test_desistir_em_curso() -> void:
	Ajuda.rodar(partida, 5)
	assert_eq(partida.desistir(), Recusa.NENHUMA)
	assert_eq(partida.estado, Partida.Estado.DERROTA)
	assert_eq(partida.comandos.size(), 1)
	assert_eq(partida.comandos[0].nome, &"desistir")
	assert_eq(partida.comandos[0].passo, 5)
	assert_eq(partida.desistir(), Recusa.PARTIDA_ENCERRADA)
	assert_eq(partida.comandos.size(), 1)


func test_desistir_em_pausa_tatica_e_aceito() -> void:
	partida.relogio.pausar_tatica()
	assert_eq(partida.desistir(), Recusa.NENHUMA)
	assert_eq(partida.estado, Partida.Estado.DERROTA)


func test_avancar_roda_os_passos_do_relogio() -> void:
	var rodados := 0
	for _i in 60:
		rodados += partida.avancar(1.0 / 60.0)
	assert_eq(rodados, 20)
	assert_eq(partida.relogio.passo, 20)


func test_avancar_em_pausa_nao_roda() -> void:
	partida.relogio.pausar_tatica()
	assert_eq(partida.avancar(1.0), 0)
	assert_eq(partida.relogio.passo, 0)


func test_recolher_eventos_esvazia_a_lista() -> void:
	# Mudou na N12 (#83): a chegada é no portão, 25 u = 500 passos (eram 20 u = 400).
	partida.criar_inimigo(Fabrica.inimigo(), 0)
	Ajuda.rodar(partida, 500)
	var eventos := partida.recolher_eventos()
	assert_eq(eventos.size(), 2, "entrada e chegada, acumuladas em vários passos")
	assert_eq(partida.recolher_eventos().size(), 0)


func test_dois_inimigos_na_mesma_rota_chegam_na_ordem_de_criacao() -> void:
	# Mudou na N12 (#83): a chegada é no portão, 25 u = 500 passos (eram 20 u = 400).
	partida.criar_inimigo(Fabrica.inimigo(), 0)
	Ajuda.rodar(partida, 10)
	partida.criar_inimigo(Fabrica.inimigo(), 0)
	partida.recolher_eventos()
	Ajuda.rodar(partida, 500)
	var chegadas := Ajuda.eventos_do_tipo(partida.recolher_eventos(), Evento.Tipo.INIMIGO_CHEGOU)
	assert_eq(chegadas.size(), 2)
	assert_eq(chegadas[0].inimigo, 1)
	assert_eq(chegadas[1].inimigo, 2)
	assert_eq(chegadas[1].passo - chegadas[0].passo, 10)


func test_registro_conta_chegada_por_rota_e_por_onda() -> void:
	# Mudou na N12 (#83): a chegada é no portão, 25 u = 500 passos (eram 20 u = 400).
	partida.criar_inimigo(Fabrica.inimigo(), 0, 2)
	Ajuda.rodar(partida, 500)
	assert_eq(partida.registro.chegadas_por_rota, [1, 0, 0] as Array[int])
	assert_eq(partida.registro.vidas_perdidas_por_rota, [1, 0, 0] as Array[int])
	assert_eq(partida.registro.vidas_perdidas_por_onda, [0, 0, 1] as Array[int])


func test_fim_de_fase_preenche_o_registro() -> void:
	# Mudou na N12 (#83): a chegada é no portão, 25 u = 500 passos (eram 20 u = 400).
	partida.criar_inimigo(Fabrica.inimigo(), 0)
	partida.entrada_encerrada = true
	Ajuda.rodar(partida, 500)
	assert_eq(partida.registro.resultado, Partida.Estado.VITORIA)
	assert_eq(partida.registro.vidas_no_fim, 19)
	assert_eq(partida.registro.estrelas, 3)
	assert_eq(partida.registro.passos, 500)


func test_desistir_registra_o_passo_do_relogio() -> void:
	Ajuda.rodar(partida, 7)
	partida.desistir()
	assert_eq(partida.registro.passos, 7)
	assert_eq(partida.registro.resultado, Partida.Estado.DERROTA)
	assert_eq(partida.registro.estrelas, 0)
	assert_eq(partida.registro.vidas_no_fim, 20)


func test_a_lista_de_inimigos_e_sempre_a_mesma_instancia() -> void:
	# Mudou na N12 (#83): a chegada é no portão, 25 u = 500 passos (eram 20 u = 400).
	var lista := partida.inimigos
	partida.criar_inimigo(Fabrica.inimigo(), 0)
	partida.criar_inimigo(Fabrica.inimigo(1.5), 0)
	Ajuda.rodar(partida, 500)
	assert_same(partida.inimigos, lista)
	assert_eq(lista.size(), 0)


func test_onda_negativa_vale_fora_de_onda() -> void:
	# Mudou na N12 (#83): a chegada é no portão, 25 u = 500 passos (eram 20 u = 400).
	var inimigo := partida.criar_inimigo(Fabrica.inimigo(), 0, -3)
	assert_eq(inimigo.onda, 0)
	Ajuda.rodar(partida, 500)
	assert_eq(partida.registro.vidas_perdidas_por_onda, [1] as Array[int])


func test_derrota_por_chegada_registra_duracao_e_vidas() -> void:
	# Mudou na N12 (#83): a chegada é no portão, 25 u = 500 passos (eram 20 u = 400).
	partida.vidas = 1
	partida.criar_inimigo(Fabrica.inimigo(), 0)
	Ajuda.rodar(partida, 500)
	assert_eq(partida.estado, Partida.Estado.DERROTA)
	assert_eq(partida.registro.passos, 500)
	assert_eq(partida.registro.vidas_no_fim, 0)
