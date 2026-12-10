extends GutTest
# A partida alimentada pelas ondas: primeira por comando, seguintes sozinhas, antecipação.

const Fabrica := preload("res://testes/apoio/fabrica.gd")
const Ajuda := preload("res://testes/apoio/ajuda.gd")

# Espera de 10 s = 200 passos.
var inimigo: FichaUnidade
var partida: Partida
var eventos: Array[Evento]


func before_each() -> void:
	inimigo = Fabrica.inimigo()
	partida = Partida.new(Fabrica.fase_com_ondas([Fabrica.onda_a(inimigo), Fabrica.onda_b(inimigo)], 10.0))
	eventos = []


func _passos_de_entrada() -> Array[int]:
	var passos: Array[int] = []
	for e in Ajuda.eventos_do_tipo(eventos, Evento.Tipo.INIMIGO_ENTROU):
		passos.append(e.passo)
	return passos


func test_sem_chamar_nada_entra() -> void:
	Ajuda.rodar_recolhendo(partida, 500, eventos)
	assert_eq(partida.inimigos.size(), 0)
	assert_eq(partida.registro.inimigos_criados, 0)
	assert_eq(Ajuda.eventos_do_tipo(eventos, Evento.Tipo.ONDA_COMECOU).size(), 0)
	assert_eq(partida.estado, Partida.Estado.EM_CURSO)


func test_chamar_a_primeira_onda() -> void:
	assert_eq(partida.chamar_primeira_onda(), Recusa.NENHUMA)
	Ajuda.rodar_recolhendo(partida, 1, eventos)
	var comecou := Ajuda.eventos_do_tipo(eventos, Evento.Tipo.ONDA_COMECOU)
	assert_eq(comecou.size(), 1)
	assert_eq(comecou[0].valor, 1)
	# Mudou no #207: os três da onda A entram num bloco, no passo 0; antes um a cada 1,5 s (passos
	# 0, 30 e 60).
	assert_eq(partida.inimigos.size(), 3)
	for i in partida.inimigos:
		assert_eq(i.rota, 0)
		assert_eq(i.onda, 1)
	Ajuda.rodar_recolhendo(partida, 100, eventos)
	assert_eq(partida.inimigos.size(), 3)


func test_a_onda_2_comeca_sozinha_com_a_1_viva() -> void:
	partida.chamar_primeira_onda()
	Ajuda.rodar_recolhendo(partida, 201, eventos)
	var comecou := Ajuda.eventos_do_tipo(eventos, Evento.Tipo.ONDA_COMECOU)
	assert_eq(comecou.size(), 2)
	assert_eq(comecou[1].valor, 2)
	assert_eq(comecou[1].passo, 200)
	var da_onda_1 := 0
	for i in partida.inimigos:
		if i.onda == 1:
			da_onda_1 += 1
	assert_eq(da_onda_1, 3)
	Ajuda.rodar_recolhendo(partida, 100, eventos)
	var entradas_da_2: Array[int] = []
	for e in Ajuda.eventos_do_tipo(eventos, Evento.Tipo.INIMIGO_ENTROU):
		if e.rota == 1:
			entradas_da_2.append(e.passo)
	# Mudou no #207: o bloco da onda 2 entra quando ela começa; antes [240, 260], depois [200, 200].
	assert_eq(entradas_da_2, [200, 200] as Array[int])


func test_chamar_de_novo_e_recusado() -> void:
	partida.chamar_primeira_onda()
	assert_eq(partida.chamar_primeira_onda(), Recusa.ONDA_JA_CHAMADA)


func test_chamar_em_pausa() -> void:
	partida.relogio.pausar_tatica()
	assert_eq(partida.chamar_primeira_onda(), Recusa.PAUSA)
	assert_false(partida.ondas.ja_comecou())


func test_chamar_em_fase_sem_ondas() -> void:
	var sem_ondas := Partida.new(Fabrica.fase_de_teste())
	assert_eq(sem_ondas.chamar_primeira_onda(), Recusa.SEM_PROXIMA_ONDA)
	assert_eq(sem_ondas.antecipar_onda(), Recusa.SEM_PROXIMA_ONDA)


func test_chamar_com_a_partida_encerrada() -> void:
	partida.desistir()
	assert_eq(partida.chamar_primeira_onda(), Recusa.PARTIDA_ENCERRADA)
	assert_eq(partida.antecipar_onda(), Recusa.PARTIDA_ENCERRADA)


func test_antecipar_antes_da_primeira() -> void:
	assert_eq(partida.antecipar_onda(), Recusa.SEM_PROXIMA_ONDA)
	assert_eq(partida.comandos.size(), 0)


func test_antecipar_em_pausa() -> void:
	partida.chamar_primeira_onda()
	partida.relogio.pausar_tatica()
	assert_eq(partida.antecipar_onda(), Recusa.PAUSA)


func test_antecipar_sem_proxima_onda_nao_acrescenta_nada() -> void:
	partida.chamar_primeira_onda()
	Ajuda.rodar_recolhendo(partida, 20, eventos)
	assert_eq(partida.antecipar_onda(), Recusa.NENHUMA)
	var comandos_antes := partida.comandos.size()
	assert_eq(partida.antecipar_onda(), Recusa.SEM_PROXIMA_ONDA)
	assert_eq(partida.ondas.iniciadas, 2)
	assert_eq(partida.comandos.size(), comandos_antes)
	assert_eq(partida.registro.antecipacoes, 1)


func test_antecipar_no_passo_20() -> void:
	partida.chamar_primeira_onda()
	Ajuda.rodar_recolhendo(partida, 20, eventos)
	assert_eq(partida.antecipar_onda(), Recusa.NENHUMA)
	Ajuda.rodar_recolhendo(partida, 100, eventos)
	var antecipada := Ajuda.eventos_do_tipo(eventos, Evento.Tipo.ONDA_ANTECIPADA)
	assert_eq(antecipada.size(), 1)
	assert_eq(antecipada[0].valor, 180)
	var comecou := Ajuda.eventos_do_tipo(eventos, Evento.Tipo.ONDA_COMECOU)
	assert_eq(comecou[1].valor, 2)
	assert_eq(comecou[1].passo, 20)
	# Mudou no #207: cada onda entra num bloco, quando começa; antes onda 1 em 0, 30 e 60 e onda 2 em
	# 60 e 80 ([0, 30, 60, 60, 80]), depois onda 1 em 0 e onda 2 em 20.
	assert_eq(_passos_de_entrada(), [0, 0, 0, 20, 20] as Array[int])
	var ondas_na_ordem: Array[int] = []
	for i in partida.inimigos:
		ondas_na_ordem.append(i.onda)
	assert_eq(ondas_na_ordem, [1, 1, 1, 2, 2] as Array[int])


# Com espera de 10 s a janela de 15 s cobre a espera toda, então a cadeia ainda é possível;
# a regra decidida (#67) está nos testes de espera de 75 s, mais abaixo.
func test_antecipar_em_cadeia_quando_a_janela_cobre_a_espera_toda() -> void:
	partida = Partida.new(Fabrica.fase_com_ondas([Fabrica.onda_a(inimigo), Fabrica.onda_b(inimigo), Fabrica.onda_a(inimigo)], 10.0))
	partida.chamar_primeira_onda()
	Ajuda.rodar_recolhendo(partida, 20, eventos)
	partida.antecipar_onda()
	partida.antecipar_onda()
	Ajuda.rodar_recolhendo(partida, 100, eventos)
	assert_eq(partida.ondas.iniciadas, 3)
	assert_eq(partida.registro.passos_antecipados, 380)
	assert_eq(partida.registro.inicio_das_ondas, [0, 20, 20] as Array[int])
	var pulos: Array[int] = []
	for e in Ajuda.eventos_do_tipo(eventos, Evento.Tipo.ONDA_ANTECIPADA):
		pulos.append(e.valor)
	assert_eq(pulos, [180, 200] as Array[int])
	var comecos: Array[int] = []
	var numeros: Array[int] = []
	for e in Ajuda.eventos_do_tipo(eventos, Evento.Tipo.ONDA_COMECOU):
		comecos.append(e.passo)
		numeros.append(e.valor)
	assert_eq(comecos, [0, 20, 20] as Array[int])
	assert_eq(numeros, [1, 2, 3] as Array[int])
	# Mudou no #207: cada onda entra num bloco, quando começa; antes [0, 20, 30, 50, 60, 60, 80, 80],
	# depois a onda 1 em 0 e as ondas 2 e 3 em 20.
	assert_eq(_passos_de_entrada(), [0, 0, 0, 20, 20, 20, 20, 20] as Array[int])
	var por_onda := { 1: 0, 2: 0, 3: 0 }
	for i in partida.inimigos:
		por_onda[i.onda] += 1
	assert_eq(por_onda, { 1: 3, 2: 2, 3: 3 })


func test_a_contagem_recomeca_na_antecipacao() -> void:
	partida = Partida.new(Fabrica.fase_com_ondas([Fabrica.onda_a(inimigo), Fabrica.onda_b(inimigo), Fabrica.onda_a(inimigo)], 10.0))
	partida.chamar_primeira_onda()
	Ajuda.rodar_recolhendo(partida, 20, eventos)
	partida.antecipar_onda()
	Ajuda.rodar_recolhendo(partida, 250, eventos)
	var comecou := Ajuda.eventos_do_tipo(eventos, Evento.Tipo.ONDA_COMECOU)
	assert_eq(comecou.size(), 3)
	assert_eq(comecou[2].valor, 3)
	assert_eq(comecou[2].passo, 220)


func test_antecipar_no_passo_em_que_a_onda_comecaria_sozinha() -> void:
	partida = Partida.new(Fabrica.fase_com_ondas([Fabrica.onda_a(inimigo), Fabrica.onda_b(inimigo), Fabrica.onda_a(inimigo)], 10.0))
	partida.chamar_primeira_onda()
	Ajuda.rodar_recolhendo(partida, 200, eventos)
	assert_eq(partida.antecipar_onda(), Recusa.NENHUMA)
	Ajuda.rodar_recolhendo(partida, 1, eventos)
	assert_eq(partida.ondas.iniciadas, 2)
	assert_eq(partida.registro.inicio_das_ondas, [0, 200] as Array[int])
	# Nada foi antecipado: o comando fica na lista, mas não conta como antecipação.
	assert_eq(partida.comandos.size(), 2)
	assert_eq(partida.comandos[1].nome, &"antecipar_onda")
	assert_eq(partida.registro.antecipacoes, 0)
	assert_eq(partida.registro.passos_antecipados, 0)
	assert_eq(Ajuda.eventos_do_tipo(eventos, Evento.Tipo.ONDA_ANTECIPADA).size(), 0)
	assert_eq(Ajuda.eventos_do_tipo(eventos, Evento.Tipo.ONDA_COMECOU).size(), 2)


# Mudou no #207: o último inimigo é o bloco da onda 2, no passo 200 em que ela começa; antes no 260.
func test_entrada_encerrada_no_passo_do_ultimo() -> void:
	partida.chamar_primeira_onda()
	Ajuda.rodar_recolhendo(partida, 200, eventos)
	assert_false(partida.entrada_encerrada)
	Ajuda.rodar_recolhendo(partida, 1, eventos)
	assert_true(partida.entrada_encerrada)


func test_vitoria_quando_todos_chegam() -> void:
	partida.chamar_primeira_onda()
	Ajuda.rodar_recolhendo(partida, 2000, eventos)
	assert_eq(partida.estado, Partida.Estado.VITORIA)
	assert_eq(partida.vidas, 15)
	assert_eq(partida.registro.inicio_das_ondas, [0, 200] as Array[int])


# --- Os blocos (#207) pela partida ---


## Dez na rota 0 e quinze na rota 1: dois blocos de 5 na rota 0 e três na rota 1.
func _onda_em_duas_rotas() -> FichaOnda:
	return Fabrica.onda([Fabrica.grupo(inimigo, 10, 0), Fabrica.grupo(inimigo, 15, 1)])


func test_os_blocos_entram_nos_passos_da_regra() -> void:
	# Espera de 10 s: rota 0 a cada 10 s / 2, rota 1 a cada 10 s / 3.
	var espera := 10.0
	partida = Partida.new(Fabrica.fase_com_ondas([_onda_em_duas_rotas()], espera))
	partida.chamar_primeira_onda()
	Ajuda.rodar_recolhendo(partida, Relogio.passos_de(espera), eventos)
	var por_passo := {}
	for e in Ajuda.eventos_do_tipo(eventos, Evento.Tipo.INIMIGO_ENTROU):
		var chave := "%d:%d" % [e.rota, e.passo]
		por_passo[chave] = por_passo.get(chave, 0) + 1
	var esperado := {}
	for j in 2:
		esperado["0:%d" % Relogio.passos_de(j * espera / 2)] = 5
	for j in 3:
		esperado["1:%d" % Relogio.passos_de(j * espera / 3)] = 5
	assert_eq(por_passo, esperado)


## Os passos de `INIMIGO_ENTROU` da onda em duas rotas, com a partida rodando por quadros de `DELTA`
## em `velocidade` e, se `pausar_no_quadro` >= 0, uma pausa tática de `QUADROS_EM_PAUSA` quadros a
## partir dele, até a entrada acabar.
func _passos_de_entrada_por_quadros(velocidade: int, pausar_no_quadro: int) -> Array[int]:
	const DELTA := 0.1
	const QUADROS_EM_PAUSA := 30
	const LIMITE_DE_QUADROS := 1000
	var p := Partida.new(Fabrica.fase_com_ondas([_onda_em_duas_rotas()], 10.0))
	p.relogio.definir_velocidade(velocidade)
	p.chamar_primeira_onda()
	var passos: Array[int] = []
	for quadro in LIMITE_DE_QUADROS:
		if quadro == pausar_no_quadro:
			p.relogio.pausar_tatica()
		if quadro == pausar_no_quadro + QUADROS_EM_PAUSA:
			p.relogio.retomar()
		p.avancar(DELTA)
		for e in Ajuda.eventos_do_tipo(p.recolher_eventos(), Evento.Tipo.INIMIGO_ENTROU):
			passos.append(e.passo)
		if p.entrada_encerrada:
			break
	return passos


func test_os_blocos_entram_nos_mesmos_passos_em_1x_em_2x_e_com_pausa() -> void:
	var em_1x := _passos_de_entrada_por_quadros(1, -1)
	assert_eq(em_1x.size(), 25, "as duas rotas entraram inteiras")
	assert_eq(_passos_de_entrada_por_quadros(2, -1), em_1x, "em 2x")
	assert_eq(_passos_de_entrada_por_quadros(1, 20), em_1x, "com uma pausa no meio, em 1x")
	assert_eq(_passos_de_entrada_por_quadros(2, 20), em_1x, "com uma pausa no meio, em 2x")


func test_as_identidades_de_um_bloco_sao_seguidas_com_outra_rota_no_mesmo_passo() -> void:
	# No passo 0 entram um bloco de 5 na rota 1 e outro de 5 na rota 0. O desenho põe cada inimigo
	# numa das 5 faixas da rota por `id % 5`: as identidades seguidas dão as 5 faixas a cada bloco.
	var onda := Fabrica.onda([Fabrica.grupo(inimigo, 5, 1), Fabrica.grupo(inimigo, 5, 0)])
	partida = Partida.new(Fabrica.fase_com_ondas([onda], 10.0))
	partida.chamar_primeira_onda()
	partida.avancar_passo()
	assert_eq(partida.inimigos.size(), 10)
	for rota in [0, 1]:
		var ids: Array[int] = []
		for i in partida.inimigos:
			if i.rota == rota:
				ids.append(i.id)
		ids.sort()
		assert_eq(ids.back() - ids.front(), 4, "rota %d: ids seguidos %s" % [rota, ids])
		var faixas := {}
		for id in ids:
			faixas[id % 5] = true
		assert_eq(faixas.size(), 5, "rota %d" % rota)


## Os inimigos de uma rota, em ordem de identidade.
func _da_rota(rota: int) -> Array[Inimigo]:
	var lista: Array[Inimigo] = []
	for i in partida.inimigos:
		if i.rota == rota:
			lista.append(i)
	lista.sort_custom(func(a: Inimigo, b: Inimigo) -> bool: return a.id < b.id)
	return lista


# --- Os blocos misturados (#207, decisão #240, opção C) ---


## Passos rodados nos testes de marcha: o da entrada mais 100.
const PASSOS_DE_MARCHA := 101


## Quanto anda, em `PASSOS_DE_MARCHA` passos, um inimigo que marcha a `velocidade`.
func _distancia_em_marcha(velocidade: float) -> float:
	return PASSOS_DE_MARCHA * velocidade * partida.fase.velocidade_base * Relogio.DURACAO_DO_PASSO


func test_o_bloco_misturado_entra_com_identidades_seguidas_e_anda_junto() -> void:
	# Rota 0: 2 infantarias (1,0) e 3 cavalarias (1,5) num bloco só. Rota 1: 4 cavalarias, no mesmo
	# passo.
	var infantaria := Fabrica.inimigo(1.0)
	var cavalaria := Fabrica.inimigo(1.5)
	var onda := Fabrica.onda([Fabrica.grupo(infantaria, 2, 0), Fabrica.grupo(cavalaria, 4, 1), Fabrica.grupo(cavalaria, 3, 0)])
	partida = Partida.new(Fabrica.fase_com_ondas([onda], 10.0))
	partida.chamar_primeira_onda()
	partida.avancar_passo()
	var misturado := _da_rota(0)
	var ids: Array[int] = []
	var fichas: Array[FichaUnidade] = []
	for i in misturado:
		ids.append(i.id)
		fichas.append(i.ficha)
	assert_eq(ids, [1, 2, 3, 4, 5] as Array[int], "o bloco da rota 0 primeiro, com ids seguidos")
	assert_eq(fichas, [infantaria, infantaria, cavalaria, cavalaria, cavalaria] as Array[FichaUnidade])
	Ajuda.rodar(partida, PASSOS_DE_MARCHA - 1)
	# Sem tropas no caminho: todos do bloco na mesma distância, a da infantaria.
	for i in misturado:
		assert_almost_eq(i.s, misturado[0].s, 0.000001, "inimigo %d" % i.id)
	assert_almost_eq(misturado[0].s, _distancia_em_marcha(infantaria.velocidade), 0.000001)


func test_o_bloco_so_de_cavalaria_anda_mais_que_o_misturado() -> void:
	var infantaria := Fabrica.inimigo(1.0)
	var cavalaria := Fabrica.inimigo(1.5)
	# Rota 0: 1 infantaria e 4 cavalarias. Rota 1: 5 cavalarias. Os dois blocos no passo 0.
	var onda := Fabrica.onda([Fabrica.grupo(infantaria, 1, 0), Fabrica.grupo(cavalaria, 4, 0), Fabrica.grupo(cavalaria, 5, 1)])
	partida = Partida.new(Fabrica.fase_com_ondas([onda], 10.0))
	partida.chamar_primeira_onda()
	Ajuda.rodar(partida, PASSOS_DE_MARCHA)
	var cavalaria_misturada := _da_rota(0).back() as Inimigo
	var cavalaria_sozinha := _da_rota(1).back() as Inimigo
	assert_same(cavalaria_misturada.ficha, cavalaria)
	assert_almost_eq(cavalaria_misturada.s, _distancia_em_marcha(infantaria.velocidade), 0.000001, "na velocidade da infantaria")
	assert_almost_eq(cavalaria_sozinha.s, _distancia_em_marcha(cavalaria.velocidade), 0.000001, "na velocidade dela")
	assert_gt(cavalaria_sozinha.s, cavalaria_misturada.s)


func test_onda_antecipada_com_outra_entrando_entra_inteira() -> void:
	# Espera de 75 s: a onda 1 (36 na rota 0, 8 blocos) ainda está entrando quando a 2 é antecipada.
	var primeira := Fabrica.onda([Fabrica.grupo(inimigo, 36, 0)])
	var segunda := Fabrica.onda([Fabrica.grupo(inimigo, 21, 0), Fabrica.grupo(inimigo, 4, 2)])
	var fase := Fabrica.fase_com_ondas([primeira, segunda], 75.0)
	fase.vidas = 100
	partida = Partida.new(fase)
	partida.chamar_primeira_onda()
	Ajuda.rodar_recolhendo(partida, 1250, eventos)
	assert_eq(partida.antecipar_onda(), Recusa.NENHUMA)
	Ajuda.rodar_recolhendo(partida, 1600, eventos)
	assert_true(partida.entrada_encerrada)
	assert_eq(Ajuda.eventos_do_tipo(eventos, Evento.Tipo.INIMIGO_ENTROU).size(), 36 + 21 + 4)
	assert_eq(partida.registro.inimigos_criados, 61)


func test_grupo_de_rota_inexistente_nao_quebra() -> void:
	var com_rota_ruim := Fabrica.onda([Fabrica.grupo(inimigo, 2, 9), Fabrica.grupo(inimigo, 1, 0)])
	partida = Partida.new(Fabrica.fase_com_ondas([com_rota_ruim], 10.0))
	partida.chamar_primeira_onda()
	Ajuda.rodar_recolhendo(partida, 2000, eventos)
	assert_eq(partida.registro.inimigos_criados, 1)
	assert_eq(partida.estado, Partida.Estado.VITORIA)


func test_comandos_aceitos_ficam_na_lista() -> void:
	partida.antecipar_onda()
	partida.chamar_primeira_onda()
	partida.chamar_primeira_onda()
	Ajuda.rodar_recolhendo(partida, 20, eventos)
	partida.antecipar_onda()
	assert_eq(partida.comandos.size(), 2)
	assert_eq(partida.comandos[0].nome, &"chamar_primeira_onda")
	assert_eq(partida.comandos[0].passo, 0)
	assert_eq(partida.comandos[1].nome, &"antecipar_onda")
	assert_eq(partida.comandos[1].passo, 20)
	assert_eq(partida.comandos[1].dados["origem"], &"botao")


func test_comandos_como_texto_uma_linha_por_comando() -> void:
	partida.chamar_primeira_onda()
	Ajuda.rodar_recolhendo(partida, 20, eventos)
	partida.antecipar_onda()
	assert_eq(partida.comandos_como_texto(), "0 chamar_primeira_onda
20 antecipar_onda origem=botao")


func test_registro_da_antecipacao() -> void:
	partida.chamar_primeira_onda()
	Ajuda.rodar_recolhendo(partida, 20, eventos)
	partida.antecipar_onda()
	assert_eq(partida.registro.inicio_das_ondas, [0, 20] as Array[int])
	assert_eq(partida.registro.antecipacoes, 1)
	assert_eq(partida.registro.antecipacoes_por_toque_duplo, 0)
	assert_eq(partida.registro.passos_antecipados, 180)


func test_registro_da_antecipacao_por_toque_duplo() -> void:
	partida.chamar_primeira_onda()
	Ajuda.rodar_recolhendo(partida, 20, eventos)
	partida.antecipar_onda(&"toque_duplo")
	assert_eq(partida.registro.antecipacoes, 1)
	assert_eq(partida.registro.antecipacoes_por_toque_duplo, 1)
	assert_eq(partida.comandos[1].dados["origem"], &"toque_duplo")


# --- A janela de 15 s da decisão #67: espera de 75 s = 1500 passos, janela = 300 ---


func _partida_de_75s() -> void:
	partida = Partida.new(Fabrica.fase_com_ondas([Fabrica.onda_a(inimigo), Fabrica.onda_b(inimigo), Fabrica.onda_a(inimigo)], 75.0))
	partida.chamar_primeira_onda()


func test_antecipar_fora_da_janela_pela_partida() -> void:
	_partida_de_75s()
	Ajuda.rodar_recolhendo(partida, 600, eventos)
	var comandos_antes := partida.comandos.size()
	assert_eq(partida.antecipar_onda(), Recusa.FORA_DA_JANELA)
	assert_eq(partida.antecipar_onda(&"toque_duplo"), Recusa.FORA_DA_JANELA)
	assert_eq(partida.comandos.size(), comandos_antes, "recusado não vira comando")
	assert_eq(partida.ondas.iniciadas, 1)
	assert_eq(partida.registro.antecipacoes, 0)
	var premio := partida.premio_de_antecipar_agora()
	assert_eq(premio.comida + premio.ouro, 0, "fora da janela o botão mostra zeros")


func test_antecipar_dentro_da_janela_paga_o_que_o_botao_mostrava() -> void:
	_partida_de_75s()
	# Passo 1200 (faltam 300 passos): a janela abre.
	Ajuda.rodar_recolhendo(partida, 1200, eventos)
	var premio := partida.premio_de_antecipar_agora()
	assert_gt(premio.comida, 0)
	var comida_antes := partida.economia.comida
	var ouro_antes := partida.economia.ouro
	assert_eq(partida.antecipar_onda(), Recusa.NENHUMA)
	assert_eq(partida.economia.comida - comida_antes, premio.comida)
	assert_eq(partida.economia.ouro - ouro_antes, premio.ouro)
	assert_eq(partida.ondas.iniciadas, 2)


func test_sem_cadeia_na_partida() -> void:
	_partida_de_75s()
	Ajuda.rodar_recolhendo(partida, 1200, eventos)
	assert_eq(partida.antecipar_onda(), Recusa.NENHUMA)
	Ajuda.rodar_recolhendo(partida, 1, eventos)
	assert_eq(partida.antecipar_onda(), Recusa.FORA_DA_JANELA)
	# A onda 3 começa sozinha em 1200 + 1500 = 2700; a janela dela abre em 2400.
	Ajuda.rodar_recolhendo(partida, 1199, eventos)
	assert_eq(partida.relogio.passo, 2400)
	assert_eq(partida.antecipar_onda(), Recusa.NENHUMA)


func test_pausa_e_encerrada_vem_antes_da_janela() -> void:
	_partida_de_75s()
	partida.relogio.pausar_tatica()
	assert_eq(partida.antecipar_onda(), Recusa.PAUSA)
	partida.relogio.retomar()
	partida.desistir()
	assert_eq(partida.antecipar_onda(), Recusa.PARTIDA_ENCERRADA)


## Os índices do passo são montados depois da etapa das ondas: o inimigo que entra pela onda num
## passo já é visto pelo combate nesse mesmo passo. Tropa de duas infantarias parada na rota 0 em
## s = 0,5: as duas ficam a √0,5 = 0,71 u da entrada (contato 1 u). O inimigo entra no passo 0, é
## bloqueado pela primeira, a segunda o ajuda, e as duas batem (10 cada) no próprio passo 0.
func test_o_inimigo_que_entra_pela_onda_e_golpeado_no_passo_em_que_entra() -> void:
	partida = Partida.new(Fabrica.fase_com_ondas([Fabrica.onda([Fabrica.grupo(inimigo, 1, 0)])], 10.0))
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 0.5)
	partida.chamar_primeira_onda()
	partida.avancar_passo()
	assert_eq(partida.inimigos.size(), 1, "entrou no passo 0")
	var entrou := partida.inimigos[0]
	assert_eq(entrou.bloqueador, tropa.unidades[0].id)
	assert_eq(entrou.vida, 80.0, "golpeado no passo em que entrou")
