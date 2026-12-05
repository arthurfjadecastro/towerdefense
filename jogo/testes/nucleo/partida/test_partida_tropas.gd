extends GutTest
# Montar e comprar tropas, Repetir (GDD §5.1).

const Fabrica := preload("res://testes/apoio/fabrica.gd")

var partida: Partida


func before_each() -> void:
	partida = Partida.new(Fabrica.fase_de_teste())


func _lista(fichas: Array) -> Array[FichaUnidade]:
	var lista: Array[FichaUnidade] = []
	for f in fichas:
		lista.append(f)
	return lista


func _duas_infantarias() -> Array[FichaUnidade]:
	return _lista([Fabrica.infantaria(), Fabrica.infantaria()])


func _tropa_mista() -> Array[FichaUnidade]:
	return _lista([Fabrica.infantaria(), Fabrica.infantaria(), Fabrica.arqueiro()])


func _nada_mudou(comida: int) -> void:
	assert_eq(partida.economia.comida, comida)
	assert_eq(partida.tropas.em_campo.size(), 0)
	assert_eq(partida.comandos.size(), 0)
	assert_eq(partida.registro.tropas_compradas, 0)
	assert_eq(partida.recolher_eventos().size(), 0)


func test_comprar_duas_infantarias() -> void:
	assert_eq(partida.comprar_tropa(_duas_infantarias()), Recusa.NENHUMA)
	assert_eq(partida.economia.comida, 860)
	assert_eq(partida.tropas.em_campo.size(), 1)
	var tropa := partida.tropas.em_campo[0]
	assert_eq(partida.mapa.ponto_de(tropa.posicao), partida.mapa.portao)
	var eventos := partida.recolher_eventos()
	assert_eq(eventos.size(), 1)
	assert_eq(eventos[0].tipo, Evento.Tipo.TROPA_CRIADA)
	assert_eq(eventos[0].valor, 1)
	assert_eq(eventos[0].inimigo, 0)
	assert_eq(eventos[0].rota, -1)
	assert_eq(partida.comandos.size(), 1)
	var comando := partida.comandos[0]
	assert_eq(comando.nome, &"comprar_tropa")
	assert_eq(comando.dados["unidades"], "infantaria_de_teste,infantaria_de_teste")
	assert_eq(comando.dados["origem"], &"montagem")
	assert_eq(partida.registro.tropas_compradas, 1)
	assert_eq(partida.registro.compras_por_montagem, 1)
	assert_eq(partida.registro.unidades_compradas_por_linha, [2, 0, 0] as Array[int])
	assert_eq(partida.registro.comida_gasta_em_tropas, 140)


func test_tropa_mista_custa_a_soma() -> void:
	var lista := _lista([Fabrica.infantaria(), Fabrica.arqueiro(), Fabrica.cavalaria()])
	assert_eq(partida.comprar_tropa(lista), Recusa.NENHUMA)
	assert_eq(partida.economia.comida, 770)
	assert_eq(partida.registro.unidades_compradas_por_linha, [1, 1, 1] as Array[int])


func test_lista_invalida_e_recusada_sem_mudar_nada() -> void:
	var com_inimigo := _lista([Fabrica.infantaria(), Fabrica.inimigo()])
	var onze := _lista([])
	for _i in 11:
		onze.append(Fabrica.arqueiro())
	for lista in [_lista([Fabrica.infantaria()]), onze, _lista([]), com_inimigo]:
		assert_eq(partida.comprar_tropa(lista), Recusa.TROPA_INVALIDA)
		_nada_mudou(1000)


func test_sem_comida() -> void:
	partida.economia.comida = 139
	assert_eq(partida.comprar_tropa(_duas_infantarias()), Recusa.SEM_COMIDA)
	_nada_mudou(139)
	partida.economia.comida = 140
	assert_eq(partida.comprar_tropa(_duas_infantarias()), Recusa.NENHUMA)
	assert_eq(partida.economia.comida, 0)


func test_em_pausa() -> void:
	partida.relogio.pausar_tatica()
	assert_eq(partida.comprar_tropa(_duas_infantarias()), Recusa.PAUSA)
	_nada_mudou(1000)


func test_partida_encerrada() -> void:
	partida.desistir()
	partida.recolher_eventos()
	var comandos := partida.comandos.size()
	assert_eq(partida.comprar_tropa(_duas_infantarias()), Recusa.PARTIDA_ENCERRADA)
	assert_eq(partida.repetir_ultima_tropa(), Recusa.PARTIDA_ENCERRADA)
	assert_eq(partida.economia.comida, 1000)
	assert_eq(partida.comandos.size(), comandos)


func test_antes_da_primeira_onda_a_compra_vale() -> void:
	var inimigo := Fabrica.inimigo()
	partida = Partida.new(Fabrica.fase_com_ondas([Fabrica.onda([Fabrica.grupo(inimigo, 2, 0)])]))
	assert_false(partida.ondas.ja_comecou())
	assert_eq(partida.comprar_tropa(_duas_infantarias()), Recusa.NENHUMA)


func test_repetir_sem_compra_anterior() -> void:
	assert_eq(partida.repetir_ultima_tropa(), Recusa.SEM_TROPA_ANTERIOR)
	_nada_mudou(1000)


func test_repetir_cria_a_mesma_tropa() -> void:
	partida.comprar_tropa(_tropa_mista())
	assert_eq(partida.repetir_ultima_tropa(), Recusa.NENHUMA)
	assert_eq(partida.economia.comida, 620)
	assert_eq(partida.tropas.em_campo.size(), 2)
	var segunda := partida.tropas.em_campo[1]
	assert_eq(segunda.id, 2)
	assert_eq(segunda.fichas().size(), 3)
	assert_eq(segunda.fichas()[2].linha, FichaUnidade.Linha.ARQUEIRO)
	assert_eq(partida.registro.compras_por_repetir, 1)
	assert_eq(partida.registro.compras_por_montagem, 1)
	assert_eq(partida.registro.tropas_compradas, 2)
	assert_eq(partida.comandos[1].nome, &"comprar_tropa")
	assert_eq(partida.comandos[1].dados["origem"], &"repetir")


func test_repetir_sem_saldo() -> void:
	partida.comprar_tropa(_tropa_mista())
	partida.economia.comida = 189
	var comandos := partida.comandos.size()
	assert_eq(partida.repetir_ultima_tropa(), Recusa.SEM_COMIDA)
	assert_eq(partida.economia.comida, 189)
	assert_eq(partida.tropas.em_campo.size(), 1)
	assert_eq(partida.comandos.size(), comandos)
	assert_eq(partida.registro.compras_por_repetir, 0)


func test_repetir_em_pausa() -> void:
	partida.comprar_tropa(_tropa_mista())
	partida.relogio.pausar_tatica()
	assert_eq(partida.repetir_ultima_tropa(), Recusa.PAUSA)
	assert_eq(partida.tropas.em_campo.size(), 1)


func test_mudar_a_lista_depois_da_compra_nao_muda_o_comprado() -> void:
	var lista := _tropa_mista()
	partida.comprar_tropa(lista)
	lista.clear()
	assert_eq(partida.tropas.em_campo[0].fichas().size(), 3)
	assert_eq(partida.repetir_ultima_tropa(), Recusa.NENHUMA)
	assert_eq(partida.tropas.em_campo[1].fichas().size(), 3)


func test_dez_compras_esvaziam_o_saldo() -> void:
	var dois_arqueiros := _lista([Fabrica.arqueiro(), Fabrica.arqueiro()])
	for _i in 10:
		assert_eq(partida.comprar_tropa(dois_arqueiros), Recusa.NENHUMA)
	assert_eq(partida.economia.comida, 0)
	assert_eq(partida.comprar_tropa(dois_arqueiros), Recusa.SEM_COMIDA)
	assert_eq(partida.tropas.em_campo.size(), 10)


func test_registro_em_texto_com_as_linhas_novas() -> void:
	partida.comprar_tropa(_lista([Fabrica.infantaria(), Fabrica.infantaria(), Fabrica.arqueiro()]))
	partida.repetir_ultima_tropa()
	var linhas := partida.registro.como_texto().split("\n")
	assert_eq("\n".join(linhas.slice(linhas.size() - 6)), "\n".join([
		"tropas compradas: 2",
		"compras por montagem: 1",
		"compras por repetir: 1",
		"compras por preset: 0",
		"unidades compradas por linha: 4, 2, 0",
		"comida gasta em tropas: 380",
	]))
