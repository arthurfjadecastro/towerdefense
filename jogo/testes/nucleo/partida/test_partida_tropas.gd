extends GutTest
# Montar e comprar tropas, Repetir (GDD §5.1). Repetir só lê a última tropa (`ultima_tropa`), que a
# tela carrega na montagem; comprá-la sem mudar é `comprar_a_ultima_tropa`, que conta como Repetir (#203).

const Fabrica := preload("res://testes/apoio/fabrica.gd")
const Roteiro := preload("res://testes/apoio/roteiro.gd")

var partida: Partida


func before_each() -> void:
	partida = Partida.new(Fabrica.fase_de_teste())


func _tropa_mista() -> Array[FichaUnidade]:
	return Fabrica.lista([Fabrica.infantaria(), Fabrica.infantaria(), Fabrica.arqueiro()])


func _nada_mudou(comida: int) -> void:
	assert_eq(partida.economia.comida, comida)
	assert_eq(partida.tropas.em_campo.size(), 0)
	assert_eq(partida.comandos.size(), 0)
	assert_eq(partida.registro.tropas_compradas, 0)
	assert_eq(partida.recolher_eventos().size(), 0)


func test_comprar_duas_infantarias() -> void:
	assert_eq(partida.comprar_tropa(Fabrica.duas_infantarias()), Recusa.NENHUMA)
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
	var lista := Fabrica.lista([Fabrica.infantaria(), Fabrica.arqueiro(), Fabrica.cavalaria()])
	assert_eq(partida.comprar_tropa(lista), Recusa.NENHUMA)
	assert_eq(partida.economia.comida, 770)
	assert_eq(partida.registro.unidades_compradas_por_linha, [1, 1, 1] as Array[int])


func test_lista_invalida_e_recusada_sem_mudar_nada() -> void:
	var com_inimigo := Fabrica.lista([Fabrica.infantaria(), Fabrica.inimigo()])
	var onze := Fabrica.lista([])
	for _i in 11:
		onze.append(Fabrica.arqueiro())
	for lista in [Fabrica.lista([Fabrica.infantaria()]), onze, Fabrica.lista([]), com_inimigo]:
		assert_eq(partida.comprar_tropa(lista), Recusa.TROPA_INVALIDA)
		_nada_mudou(1000)


func test_sem_comida() -> void:
	partida.economia.comida = 139
	assert_eq(partida.comprar_tropa(Fabrica.duas_infantarias()), Recusa.SEM_COMIDA)
	_nada_mudou(139)
	partida.economia.comida = 140
	assert_eq(partida.comprar_tropa(Fabrica.duas_infantarias()), Recusa.NENHUMA)
	assert_eq(partida.economia.comida, 0)


func test_em_pausa() -> void:
	partida.relogio.pausar_tatica()
	assert_eq(partida.comprar_tropa(Fabrica.duas_infantarias()), Recusa.PAUSA)
	_nada_mudou(1000)


func test_partida_encerrada() -> void:
	partida.desistir()
	partida.recolher_eventos()
	var comandos := partida.comandos.size()
	assert_eq(partida.comprar_tropa(Fabrica.duas_infantarias()), Recusa.PARTIDA_ENCERRADA)
	assert_eq(partida.comprar_a_ultima_tropa(), Recusa.PARTIDA_ENCERRADA)
	assert_eq(partida.economia.comida, 1000)
	assert_eq(partida.comandos.size(), comandos)
	assert_eq(partida.tropas.em_campo.size(), 0)
	assert_eq(partida.registro.tropas_compradas, 0)
	assert_eq(partida.recolher_eventos().size(), 0)


func test_antes_da_primeira_onda_a_compra_vale() -> void:
	var inimigo := Fabrica.inimigo()
	partida = Partida.new(Fabrica.fase_com_ondas([Fabrica.onda([Fabrica.grupo(inimigo, 2, 0)])]))
	assert_false(partida.ondas.ja_comecou())
	assert_eq(partida.comprar_tropa(Fabrica.duas_infantarias()), Recusa.NENHUMA)


# Repetir carrega, não compra (#203): ler a última tropa não muda nada na partida.

func test_ler_a_ultima_tropa_sem_compra_anterior_devolve_vazia_e_nao_muda_nada() -> void:
	assert_eq(partida.ultima_tropa(), Fabrica.lista([]))
	_nada_mudou(1000)


func test_ler_a_ultima_tropa_nao_compra() -> void:
	var mista := _tropa_mista()
	partida.comprar_tropa(mista)
	partida.recolher_eventos()
	var comandos := partida.comandos.size()
	assert_eq(partida.ultima_tropa(), mista)
	assert_eq(partida.economia.comida, 810)
	assert_eq(partida.tropas.em_campo.size(), 1)
	assert_eq(partida.comandos.size(), comandos)
	assert_eq(partida.registro.tropas_compradas, 1)
	assert_eq(partida.registro.compras_por_repetir, 0)
	assert_eq(partida.recolher_eventos().size(), 0)


func test_a_ultima_tropa_lida_e_copia() -> void:
	partida.comprar_tropa(_tropa_mista())
	partida.ultima_tropa().clear()
	assert_eq(partida.ultima_tropa().size(), 3)
	assert_eq(partida.comprar_a_ultima_tropa(), Recusa.NENHUMA)
	assert_eq(partida.tropas.em_campo[1].fichas().size(), 3)


# A montagem carregada pela última tropa e comprada sem mudar: a tela usa `comprar_a_ultima_tropa` e
# a compra conta como Repetir; mudada, a tela usa `comprar_tropa` e conta como montagem.
func test_a_ultima_tropa_carregada_e_alterada_conta_como_montagem() -> void:
	partida.comprar_tropa(_tropa_mista())
	var montagem := Composicao.new()
	montagem.carregar(partida.ultima_tropa())
	montagem.remover(0)
	montagem.adicionar(Fabrica.cavalaria())
	assert_eq(partida.comprar_tropa(montagem.unidades), Recusa.NENHUMA)
	assert_eq(partida.registro.compras_por_montagem, 2)
	assert_eq(partida.registro.compras_por_repetir, 0)
	assert_eq(partida.tropas.em_campo[1].fichas()[0].linha, FichaUnidade.Linha.CAVALARIA, "na ordem das vagas")


## Uma partida gravada com uma compra de cada origem, reproduzida pelos comandos, dá o mesmo resultado.
func test_reproduzir_as_compras_gravadas_da_o_mesmo_resultado() -> void:
	var inimigo := Fabrica.inimigo()
	var fase := Fabrica.fase_com_ondas([Fabrica.onda([Fabrica.grupo(inimigo, 3, 0)])])
	partida = Partida.new(fase)
	var acoes: Array[Dictionary] = [
		{ "passo": 0, "fazer": func(p: Partida) -> void: assert_eq(p.comprar_tropa(_tropa_mista()), Recusa.NENHUMA) },
		{ "passo": 5, "fazer": func(p: Partida) -> void: assert_eq(p.chamar_primeira_onda(), Recusa.NENHUMA) },
		{ "passo": 10, "fazer": func(p: Partida) -> void: assert_eq(p.comprar_a_ultima_tropa(), Recusa.NENHUMA) },
		{ "passo": 20, "fazer": func(p: Partida) -> void: assert_eq(p.comprar_preset(1), Recusa.NENHUMA) },
		{ "passo": 30, "fazer": func(p: Partida) -> void: assert_eq(p.comprar_a_ultima_tropa(), Recusa.NENHUMA) },
	]
	Roteiro.rodar(partida, 400, acoes)
	var origens: Array = partida.comandos.filter(func(c: Comando) -> bool: return c.nome == &"comprar_tropa") \
			.map(func(c: Comando) -> StringName: return c.dados["origem"])
	assert_eq(origens, [&"montagem", &"repetir", &"preset", &"repetir"])
	var de_novo := Partida.new(fase)
	Roteiro.repetir_comandos(self, de_novo, partida.comandos, 400, _ficha_de_teste)
	assert_eq(de_novo.registro.como_texto(), partida.registro.como_texto())
	assert_eq(de_novo.economia.comida, partida.economia.comida)
	assert_eq(de_novo.tropas.em_campo.size(), partida.tropas.em_campo.size())
	assert_eq(de_novo.registro.compras_por_repetir, 2)


## Um comando de compra por Repetir gravado no formato de antes (#203) ainda se reproduz igual.
func test_comando_de_repetir_gravado_antes_se_reproduz_igual() -> void:
	var comandos: Array[Comando] = [
		Comando.new(0, &"comprar_tropa", { "unidades": "infantaria_de_teste,infantaria_de_teste,arqueiro_de_teste", "origem": &"montagem" }),
		Comando.new(3, &"comprar_tropa", { "unidades": "infantaria_de_teste,infantaria_de_teste,arqueiro_de_teste", "origem": &"repetir" }),
	]
	Roteiro.repetir_comandos(self, partida, comandos, 10, _ficha_de_teste)
	assert_eq(partida.tropas.em_campo.size(), 2)
	assert_eq(partida.economia.comida, 620)
	assert_eq(partida.registro.compras_por_repetir, 1)
	assert_true(partida.comandos[1].igual_a(comandos[1]), "grava do mesmo jeito")


func _ficha_de_teste(id: String) -> FichaUnidade:
	match id:
		"infantaria_de_teste":
			return Fabrica.infantaria()
		"arqueiro_de_teste":
			return Fabrica.arqueiro()
		"cavalaria_de_teste":
			return Fabrica.cavalaria()
	return null


func test_comprar_a_ultima_sem_compra_anterior() -> void:
	assert_eq(partida.comprar_a_ultima_tropa(), Recusa.SEM_TROPA_ANTERIOR)
	_nada_mudou(1000)


func test_comprar_a_ultima_cria_a_mesma_tropa_e_conta_como_repetir() -> void:
	partida.comprar_tropa(_tropa_mista())
	assert_eq(partida.comprar_a_ultima_tropa(), Recusa.NENHUMA)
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


func test_comprar_a_ultima_sem_saldo() -> void:
	partida.comprar_tropa(_tropa_mista())
	partida.economia.comida = 189
	var comandos := partida.comandos.size()
	assert_eq(partida.comprar_a_ultima_tropa(), Recusa.SEM_COMIDA)
	assert_eq(partida.economia.comida, 189)
	assert_eq(partida.tropas.em_campo.size(), 1)
	assert_eq(partida.comandos.size(), comandos)
	assert_eq(partida.registro.compras_por_repetir, 0)


func test_comprar_a_ultima_em_pausa() -> void:
	partida.comprar_tropa(_tropa_mista())
	partida.relogio.pausar_tatica()
	assert_eq(partida.comprar_a_ultima_tropa(), Recusa.PAUSA)
	assert_eq(partida.tropas.em_campo.size(), 1)


func test_mudar_a_lista_depois_da_compra_nao_muda_o_comprado() -> void:
	var lista := _tropa_mista()
	partida.comprar_tropa(lista)
	lista.clear()
	assert_eq(partida.tropas.em_campo[0].fichas().size(), 3)
	assert_eq(partida.comprar_a_ultima_tropa(), Recusa.NENHUMA)
	assert_eq(partida.tropas.em_campo[1].fichas().size(), 3)


func test_dez_compras_esvaziam_o_saldo() -> void:
	var dois_arqueiros := Fabrica.lista([Fabrica.arqueiro(), Fabrica.arqueiro()])
	for _i in 10:
		assert_eq(partida.comprar_tropa(dois_arqueiros), Recusa.NENHUMA)
	assert_eq(partida.economia.comida, 0)
	assert_eq(partida.comprar_tropa(dois_arqueiros), Recusa.SEM_COMIDA)
	assert_eq(partida.tropas.em_campo.size(), 10)


func test_registro_em_texto_com_as_linhas_novas() -> void:
	partida.comprar_tropa(Fabrica.lista([Fabrica.infantaria(), Fabrica.infantaria(), Fabrica.arqueiro()]))
	partida.comprar_a_ultima_tropa()
	assert_eq(partida.registro.valor_de("tropas compradas"), "2")
	assert_eq(partida.registro.valor_de("compras por montagem"), "1")
	assert_eq(partida.registro.valor_de("compras por repetir"), "1")
	assert_eq(partida.registro.valor_de("compras por preset"), "0")
	assert_eq(partida.registro.valor_de("unidades compradas por linha"), "4, 2, 0")
	assert_eq(partida.registro.valor_de("comida gasta em tropas"), "380")


# Presets (GDD §5.1)

func test_comprar_preset_zero() -> void:
	assert_eq(partida.comprar_preset(0), Recusa.NENHUMA)
	assert_eq(partida.economia.comida, 860)
	assert_eq(partida.tropas.em_campo.size(), 1)
	assert_eq(partida.tropas.em_campo[0].fichas().size(), 2)
	assert_eq(partida.registro.compras_por_preset, 1)
	assert_eq(partida.registro.tropas_compradas, 1)
	assert_eq(partida.comandos[0].nome, &"comprar_tropa")
	assert_eq(partida.comandos[0].dados["origem"], &"preset")
	assert_eq(partida.comandos[0].dados["preset"], 0)
	assert_eq(partida.recolher_eventos()[0].tipo, Evento.Tipo.TROPA_CRIADA)


func test_comprar_a_ultima_depois_de_preset_repete_o_preset() -> void:
	partida.comprar_preset(1)
	assert_eq(partida.comprar_a_ultima_tropa(), Recusa.NENHUMA)
	assert_eq(partida.tropas.em_campo[1].fichas().size(), 5)
	assert_eq(partida.economia.comida, 380)


func test_comprar_preset_um_custa_310() -> void:
	partida.comprar_preset(1)
	assert_eq(partida.economia.comida, 690)
	assert_eq(partida.registro.comida_gasta_em_tropas, 310)
	assert_eq(partida.registro.unidades_compradas_por_linha, [3, 2, 0] as Array[int])


func test_preset_inexistente_e_recusado() -> void:
	assert_eq(partida.comprar_preset(2), Recusa.PRESET_INVALIDO)
	assert_eq(partida.comprar_preset(-1), Recusa.PRESET_INVALIDO)
	_nada_mudou(1000)


func test_preset_sem_saldo_e_em_pausa() -> void:
	partida.economia.comida = 139
	assert_eq(partida.comprar_preset(0), Recusa.SEM_COMIDA)
	_nada_mudou(139)
	partida.relogio.pausar_tatica()
	assert_eq(partida.comprar_preset(0), Recusa.PAUSA)
	_nada_mudou(139)


func test_comprar_preset_com_partida_encerrada() -> void:
	partida.desistir()
	var comandos := partida.comandos.size()
	partida.recolher_eventos()
	assert_eq(partida.comprar_preset(0), Recusa.PARTIDA_ENCERRADA)
	assert_eq(partida.economia.comida, 1000)
	assert_eq(partida.tropas.em_campo.size(), 0)
	assert_eq(partida.comandos.size(), comandos)
	assert_eq(partida.registro.tropas_compradas, 0)
	assert_eq(partida.recolher_eventos().size(), 0)


func test_salvar_preset_muda_as_compras_seguintes_e_nao_a_ficha() -> void:
	var fase := Fabrica.fase_de_teste()
	partida = Partida.new(fase)
	var cavalarias := Fabrica.lista([Fabrica.cavalaria(), Fabrica.cavalaria()])
	assert_eq(partida.salvar_preset(0, cavalarias), Recusa.NENHUMA)
	assert_eq(partida.comprar_preset(0), Recusa.NENHUMA)
	assert_eq(partida.economia.comida, 780)
	assert_eq(fase.presets[0].unidades.size(), 2)
	assert_eq(fase.presets[0].unidades[0].linha, FichaUnidade.Linha.INFANTARIA)
	var salvar := partida.comandos[0]
	assert_eq(salvar.nome, &"salvar_preset")
	assert_eq(salvar.dados["preset"], 0)
	assert_eq(salvar.dados["unidades"], "cavalaria_de_teste,cavalaria_de_teste")


func test_salvar_preset_guarda_copia() -> void:
	var lista := Fabrica.lista([Fabrica.cavalaria(), Fabrica.cavalaria()])
	partida.salvar_preset(0, lista)
	lista.clear()
	assert_eq(partida.comprar_preset(0), Recusa.NENHUMA)
	assert_eq(partida.economia.comida, 780)


func test_salvar_preset_recusas() -> void:
	assert_eq(partida.salvar_preset(5, Fabrica.duas_infantarias()), Recusa.PRESET_INVALIDO)
	assert_eq(partida.salvar_preset(-1, Fabrica.duas_infantarias()), Recusa.PRESET_INVALIDO)
	assert_eq(partida.salvar_preset(0, Fabrica.lista([Fabrica.infantaria()])), Recusa.TROPA_INVALIDA)
	assert_eq(partida.comandos.size(), 0)
	assert_eq(partida.comprar_preset(0), Recusa.NENHUMA)
	assert_eq(partida.economia.comida, 860)
	partida.desistir()
	var comandos := partida.comandos.size()
	assert_eq(partida.salvar_preset(0, Fabrica.lista([Fabrica.cavalaria(), Fabrica.cavalaria()])), Recusa.PARTIDA_ENCERRADA)
	assert_eq(partida.comandos.size(), comandos)
	assert_eq(partida.tropas.composicao_do_preset(0).size(), 2)
	assert_eq(partida.tropas.composicao_do_preset(0)[0].linha, FichaUnidade.Linha.INFANTARIA)


func test_salvar_preset_nao_vale_em_pausa() -> void:
	var cavalarias := Fabrica.lista([Fabrica.cavalaria(), Fabrica.cavalaria()])
	partida.relogio.pausar_tatica()
	assert_eq(partida.salvar_preset(0, cavalarias), Recusa.PAUSA)
	partida.relogio.retomar()
	partida.relogio.pausar_menu()
	assert_eq(partida.salvar_preset(0, cavalarias), Recusa.PAUSA)
	assert_eq(partida.comandos.size(), 0)
	assert_eq(partida.tropas.composicao_do_preset(0)[0].linha, FichaUnidade.Linha.INFANTARIA)
	partida.relogio.retomar()
	assert_eq(partida.salvar_preset(0, cavalarias), Recusa.NENHUMA)


func test_salvar_preset_em_pausa_vem_antes_das_recusas_de_conteudo() -> void:
	partida.relogio.pausar_tatica()
	assert_eq(partida.salvar_preset(9, Fabrica.duas_infantarias()), Recusa.PAUSA)
	assert_eq(partida.salvar_preset(0, Fabrica.lista([Fabrica.infantaria()])), Recusa.PAUSA)


func test_salvar_preset_encerrada_e_em_pausa_e_partida_encerrada() -> void:
	partida.relogio.pausar_tatica()
	partida.desistir()
	assert_eq(partida.salvar_preset(0, Fabrica.duas_infantarias()), Recusa.PARTIDA_ENCERRADA)


func test_nome_do_preset() -> void:
	assert_eq(partida.tropas.nome_do_preset(0), "Pequeno")
	assert_eq(partida.tropas.nome_do_preset(1), "Grande")
	assert_eq(partida.tropas.nome_do_preset(2), "")
	assert_eq(partida.tropas.nome_do_preset(-1), "")


func test_preset_de_composicao_invalida_e_recusado_sem_mudar_nada() -> void:
	var fase := Fabrica.fase_de_teste()
	fase.presets = [Fabrica.preset("Curto", Fabrica.lista([Fabrica.infantaria()])), fase.presets[0]]
	partida = Partida.new(fase)
	assert_eq(partida.comprar_preset(0), Recusa.PRESET_INVALIDO)
	_nada_mudou(1000)
	assert_false(partida.tropas.tem_ultima())
	assert_eq(partida.comprar_preset(1), Recusa.NENHUMA)


func test_salvar_preset_nao_muda_a_ultima_composicao() -> void:
	partida.comprar_preset(0)
	partida.salvar_preset(0, Fabrica.lista([Fabrica.cavalaria(), Fabrica.cavalaria()]))
	assert_eq(partida.comprar_a_ultima_tropa(), Recusa.NENHUMA)
	assert_eq(partida.tropas.em_campo[1].fichas()[0].linha, FichaUnidade.Linha.INFANTARIA)
	assert_eq(partida.economia.comida, 720)


func test_salvar_preset_nao_vaza_para_outra_partida() -> void:
	var fase := Fabrica.fase_de_teste()
	var primeira := Partida.new(fase)
	primeira.salvar_preset(0, Fabrica.lista([Fabrica.cavalaria(), Fabrica.cavalaria()]))
	var segunda := Partida.new(fase)
	assert_eq(segunda.comprar_preset(0), Recusa.NENHUMA)
	assert_eq(segunda.economia.comida, 860)


# Ordem das recusas

func test_comprar_a_ultima_sem_anterior_em_pausa_e_pausa() -> void:
	partida.relogio.pausar_tatica()
	assert_eq(partida.comprar_a_ultima_tropa(), Recusa.PAUSA)


func test_lista_invalida_e_sem_comida_e_tropa_invalida() -> void:
	partida.economia.comida = 0
	assert_eq(partida.comprar_tropa(Fabrica.lista([Fabrica.infantaria()])), Recusa.TROPA_INVALIDA)


func test_salvar_preset_indice_e_lista_invalidos_e_preset_invalido() -> void:
	assert_eq(partida.salvar_preset(9, Fabrica.lista([Fabrica.infantaria()])), Recusa.PRESET_INVALIDO)


func test_encerrada_e_em_pausa_e_partida_encerrada() -> void:
	partida.relogio.pausar_tatica()
	partida.desistir()
	assert_eq(partida.comprar_tropa(Fabrica.duas_infantarias()), Recusa.PARTIDA_ENCERRADA)
	assert_eq(partida.comprar_a_ultima_tropa(), Recusa.PARTIDA_ENCERRADA)
	assert_eq(partida.comprar_preset(0), Recusa.PARTIDA_ENCERRADA)


func test_preset_invalido_vem_antes_de_sem_comida() -> void:
	partida.economia.comida = 0
	assert_eq(partida.comprar_preset(7), Recusa.PRESET_INVALIDO)
	assert_eq(partida.comprar_preset(0), Recusa.SEM_COMIDA)


# Revisão da N15: o saldo é conferido pela mesma regra do pagamento; custo negativo não é tropa de
# graça (antes caía na asserção "o saldo foi conferido antes").
func test_tropa_de_custo_negativo_e_sem_comida_e_nada_muda() -> void:
	var barata := Fabrica.infantaria()
	barata.custo_comida = -10
	var comida := partida.economia.comida
	assert_eq(partida.comprar_tropa(Fabrica.lista([barata, barata])), Recusa.SEM_COMIDA)
	assert_eq(partida.tropas.em_campo.size(), 0)
	assert_eq(partida.economia.comida, comida)
