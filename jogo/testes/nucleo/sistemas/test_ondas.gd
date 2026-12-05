extends GutTest
# O sistema de ondas: espera, fila de entradas e fim da entrada.

const Fabrica := preload("res://testes/apoio/fabrica.gd")

const ESPERA := 200

var inimigo: FichaUnidade
var onda_a: FichaOnda
var onda_b: FichaOnda
var ondas: Ondas


func before_each() -> void:
	inimigo = Fabrica.inimigo()
	onda_a = Fabrica.onda_a(inimigo)
	onda_b = Fabrica.onda_b(inimigo)
	ondas = Ondas.new([onda_a, onda_b], ESPERA, Fabrica.registro(), Fabrica.eventos())


func test_antes_de_comecar() -> void:
	assert_false(ondas.ja_comecou())
	assert_true(ondas.ha_proxima())
	assert_eq(ondas.proxima(), onda_a)
	assert_eq(ondas.total(), 2)
	assert_eq(ondas.passos_para_a_proxima(0), -1)
	assert_eq(ondas.entradas_de(50).size(), 0)
	assert_false(ondas.entrada_encerrada())


func test_entradas_da_onda_a() -> void:
	ondas.iniciar_proxima(100)
	assert_eq(ondas.iniciadas, 1)
	assert_true(ondas.ja_comecou())
	var primeira := ondas.entradas_de(100)
	assert_eq(primeira.size(), 1)
	assert_eq(primeira[0].rota, 0)
	assert_eq(primeira[0].onda, 1)
	assert_eq(primeira[0].ficha, inimigo)
	assert_eq(ondas.entradas_de(129).size(), 0)
	assert_eq(ondas.entradas_de(130).size(), 1)
	assert_eq(ondas.entradas_de(160).size(), 1)
	assert_eq(ondas.entradas_de(161).size(), 0)
	assert_eq(ondas.entradas_de(1000).size(), 0)


func test_contagem_da_espera() -> void:
	ondas.iniciar_proxima(100)
	assert_eq(ondas.passos_para_a_proxima(100), 200)
	assert_eq(ondas.passos_para_a_proxima(150), 150)
	assert_eq(ondas.passos_para_a_proxima(300), 0)
	assert_eq(ondas.passos_para_a_proxima(400), 0)


func test_entradas_da_onda_b() -> void:
	ondas.iniciar_proxima(100)
	ondas.iniciar_proxima(300)
	ondas.entradas_de(299)
	assert_eq(ondas.entradas_de(339).size(), 0)
	var primeira := ondas.entradas_de(340)
	assert_eq(primeira.size(), 1)
	assert_eq(primeira[0].rota, 1)
	assert_eq(primeira[0].onda, 2)
	var segunda := ondas.entradas_de(360)
	assert_eq(segunda.size(), 1)
	assert_eq(segunda[0].rota, 1)
	assert_eq(segunda[0].onda, 2)


func test_entrada_encerrada_so_depois_do_ultimo_entrar() -> void:
	ondas.iniciar_proxima(100)
	ondas.iniciar_proxima(300)
	assert_false(ondas.entrada_encerrada())
	ondas.entradas_de(359)
	assert_false(ondas.entrada_encerrada())
	ondas.entradas_de(360)
	assert_true(ondas.entrada_encerrada())


func test_depois_da_ultima() -> void:
	ondas.iniciar_proxima(0)
	ondas.iniciar_proxima(200)
	assert_false(ondas.ha_proxima())
	assert_null(ondas.proxima())
	assert_eq(ondas.passos_para_a_proxima(250), -1)


func test_mesmo_passo_dois_grupos_na_ordem_da_ficha() -> void:
	var x := Fabrica.inimigo()
	var y := Fabrica.inimigo()
	var onda := Fabrica.onda([Fabrica.grupo(x, 1, 0), Fabrica.grupo(y, 1, 1)])
	var o := Ondas.new([onda], ESPERA, Fabrica.registro(), Fabrica.eventos())
	o.iniciar_proxima(10)
	var entradas := o.entradas_de(10)
	assert_eq(entradas.size(), 2)
	assert_eq(entradas[0].ficha, x)
	assert_eq(entradas[0].rota, 0)
	assert_eq(entradas[1].ficha, y)
	assert_eq(entradas[1].rota, 1)


func test_grupo_de_quantidade_zero_nao_gera_entrada() -> void:
	var onda := Fabrica.onda([Fabrica.grupo(inimigo, 0, 0)])
	var o := Ondas.new([onda], ESPERA, Fabrica.registro(), Fabrica.eventos())
	o.iniciar_proxima(0)
	assert_eq(o.entradas_de(1000).size(), 0)
	assert_true(o.entrada_encerrada())


func test_entradas_atrasadas_vem_na_ordem_do_passo() -> void:
	var x := Fabrica.inimigo()
	var y := Fabrica.inimigo()
	# X (primeiro na ficha) entra no passo 140; Y, no 120.
	var onda := Fabrica.onda([Fabrica.grupo(x, 1, 0, 2.0), Fabrica.grupo(y, 1, 1, 1.0)])
	var o := Ondas.new([onda], ESPERA, Fabrica.registro(), Fabrica.eventos())
	o.iniciar_proxima(100)
	var atrasadas := o.entradas_de(1000)
	assert_eq(atrasadas.size(), 2)
	assert_eq(atrasadas[0].ficha, y)
	assert_eq(atrasadas[1].ficha, x)


func test_entrada_atrasada_devolve_o_que_ficou_para_tras() -> void:
	ondas.iniciar_proxima(100)
	ondas.entradas_de(100)
	assert_eq(ondas.entradas_de(131).size(), 1)
	assert_eq(ondas.entradas_de(160).size(), 1)


func test_mesmo_passo_a_onda_menor_vem_primeiro() -> void:
	ondas.iniciar_proxima(0)
	ondas.iniciar_proxima(20)
	ondas.entradas_de(59)
	# Onda 1 (k = 2) e onda 2 (k = 0) entram juntas no passo 60.
	var entradas := ondas.entradas_de(60)
	assert_eq(entradas.size(), 2)
	assert_eq(entradas[0].onda, 1)
	assert_eq(entradas[1].onda, 2)


func test_iniciar_sem_proxima_nao_faz_nada() -> void:
	var o := Ondas.new([] as Array[FichaOnda], ESPERA, Fabrica.registro(), Fabrica.eventos())
	o.iniciar_proxima(0)
	assert_eq(o.iniciadas, 0)
	assert_eq(o.entradas_de(10).size(), 0)


func test_inicio_da_primeira_onda() -> void:
	assert_eq(ondas.inicio_da_primeira(), -1, "antes de começar")
	ondas.iniciar_proxima(100)
	assert_eq(ondas.inicio_da_primeira(), 100)
	ondas.iniciar_proxima(250)
	assert_eq(ondas.inicio_da_primeira(), 100, "a segunda não muda")


# Com registro e eventos: o começo das ondas, a espera vencida, a primeira chamada e a
# antecipação (GDD §3, item 3, e §3.1). Fase de teste: renda 1/s, extra da antecipação 10%.

var relogio: Relogio
var registro: Registro
var eventos: Eventos


func _ondas_da_partida() -> Ondas:
	relogio = Relogio.new()
	registro = Registro.new(3)
	eventos = Eventos.new(relogio)
	return Ondas.new([onda_a, onda_b], ESPERA, registro, eventos)


func _tipos(lista: Array[Evento]) -> Array[int]:
	var tipos: Array[int] = []
	for evento in lista:
		tipos.append(evento.tipo)
	return tipos


func test_comecar_uma_onda_conta_no_registro_e_avisa() -> void:
	var o := _ondas_da_partida()
	relogio.passo = 100
	o.iniciar_proxima(100)
	assert_eq(registro.inicio_das_ondas, [100] as Array[int])
	var recolhidos := eventos.recolher()
	assert_eq(recolhidos.size(), 1)
	assert_eq(recolhidos[0].tipo, Evento.Tipo.ONDA_COMECOU)
	assert_eq(recolhidos[0].passo, 100)
	assert_eq(recolhidos[0].valor, 1)


func test_chamar_a_primeira() -> void:
	var o := _ondas_da_partida()
	assert_eq(o.chamar_primeira(0), Recusa.NENHUMA)
	assert_eq(o.iniciadas, 1)
	assert_eq(o.chamar_primeira(5), Recusa.ONDA_JA_CHAMADA)
	assert_eq(o.iniciadas, 1)
	var sem_ondas := Ondas.new([] as Array[FichaOnda], ESPERA, Fabrica.registro(), Fabrica.eventos())
	assert_eq(sem_ondas.chamar_primeira(0), Recusa.SEM_PROXIMA_ONDA)


func test_entradas_do_passo_comecam_a_onda_que_venceu_a_espera() -> void:
	var o := _ondas_da_partida()
	assert_eq(o.entradas_do_passo(0).size(), 0, "a primeira só começa por comando")
	assert_eq(o.iniciadas, 0)
	o.chamar_primeira(0)
	assert_eq(o.entradas_do_passo(0).size(), 1)
	assert_eq(o.entradas_do_passo(199).size(), 2, "as outras duas da onda 1")
	assert_eq(o.iniciadas, 1)
	o.entradas_do_passo(200)
	assert_eq(o.iniciadas, 2, "a espera de 200 passos venceu")
	assert_eq(registro.inicio_das_ondas, [0, 200] as Array[int])
	var segunda := o.entradas_do_passo(240)
	assert_eq(segunda.size(), 1)
	assert_eq(segunda[0].onda, 2)


func test_recusa_de_antecipar() -> void:
	var o := _ondas_da_partida()
	assert_eq(o.recusa_de_antecipar(), Recusa.SEM_PROXIMA_ONDA, "antes da primeira")
	o.chamar_primeira(0)
	assert_eq(o.recusa_de_antecipar(), Recusa.NENHUMA)
	o.iniciar_proxima(50)
	assert_eq(o.recusa_de_antecipar(), Recusa.SEM_PROXIMA_ONDA, "todas começaram")
	assert_eq(Ondas.new([] as Array[FichaOnda], ESPERA, Fabrica.registro(), Fabrica.eventos()).recusa_de_antecipar(), Recusa.SEM_PROXIMA_ONDA)


func test_premio_de_antecipar() -> void:
	var fase := Fabrica.fase_de_teste()
	var o := _ondas_da_partida()
	assert_eq(o.premio_de_antecipar(0, fase).comida, 0, "recusada: zeros")
	o.chamar_primeira(0)
	# Pulando 100 passos (5 s): renda de 5 + 10% × 100/200 de 30 (2 inimigos de 15) = 1,5 → 2.
	var premio := o.premio_de_antecipar(100, fase)
	assert_eq(premio.comida, 7)
	assert_eq(premio.ouro, 6)


func test_antecipar_paga_conta_avisa_e_comeca() -> void:
	var fase := Fabrica.fase_de_teste()
	var o := _ondas_da_partida()
	var economia := Economia.new(0, 0, registro)
	o.chamar_primeira(0)
	eventos.recolher()
	relogio.passo = 100
	assert_eq(o.antecipar(100, true, economia, fase), Recusa.NENHUMA)
	assert_eq(o.iniciadas, 2)
	assert_eq(economia.comida, 7)
	assert_eq(economia.ouro, 6)
	assert_eq(registro.antecipacoes, 1)
	assert_eq(registro.antecipacoes_por_toque_duplo, 1)
	assert_eq(registro.passos_antecipados, 100)
	var recolhidos := eventos.recolher()
	assert_eq(_tipos(recolhidos), [Evento.Tipo.ONDA_ANTECIPADA, Evento.Tipo.ONDA_COMECOU] as Array[int])
	assert_eq(recolhidos[0].valor, 100)
	assert_eq(recolhidos[1].valor, 2)


func test_antecipar_sem_passos_pulados_so_comeca() -> void:
	var fase := Fabrica.fase_de_teste()
	var o := _ondas_da_partida()
	var economia := Economia.new(0, 0, registro)
	o.chamar_primeira(0)
	eventos.recolher()
	assert_eq(o.antecipar(200, false, economia, fase), Recusa.NENHUMA)
	assert_eq(o.iniciadas, 2)
	assert_eq(economia.comida, 0)
	assert_eq(registro.antecipacoes, 0)
	assert_eq(_tipos(eventos.recolher()), [Evento.Tipo.ONDA_COMECOU] as Array[int])


func test_antecipar_recusado_nao_muda_nada() -> void:
	var fase := Fabrica.fase_de_teste()
	var o := _ondas_da_partida()
	var economia := Economia.new(0, 0, registro)
	assert_eq(o.antecipar(0, false, economia, fase), Recusa.SEM_PROXIMA_ONDA)
	assert_eq(o.iniciadas, 0)
	assert_eq(eventos.recolher().size(), 0)
