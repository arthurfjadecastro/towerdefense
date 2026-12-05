extends GutTest
# As tropas em campo e a última composição.

const Fabrica := preload("res://testes/apoio/fabrica.gd")

var tropas: Tropas


func before_each() -> void:
	tropas = Tropas.new(Fabrica.formacao_de_teste(), Fabrica.registro(), Fabrica.eventos())


func _dois_inf_e_arq() -> Array[FichaUnidade]:
	var lista: Array[FichaUnidade] = [Fabrica.infantaria(), Fabrica.infantaria(), Fabrica.arqueiro()]
	return lista


func test_criar_numera_tropa_e_unidades_a_partir_de_1() -> void:
	var tropa := tropas.criar(_dois_inf_e_arq(), Posicao.no_castelo(Vector2.ZERO))
	assert_eq(tropa.id, 1)
	assert_eq(tropa.unidades.size(), 3)
	for i in 3:
		assert_eq(tropa.unidades[i].id, i + 1)
		assert_eq(tropa.unidades[i].tropa, 1)
		assert_eq(tropa.unidades[i].vida, 100.0)
		assert_same(tropa.unidades[i].ficha, tropa.fichas()[i])


func test_segunda_tropa_continua_a_numeracao() -> void:
	tropas.criar(_dois_inf_e_arq(), Posicao.no_castelo(Vector2.ZERO))
	var segunda := tropas.criar(_dois_inf_e_arq(), Posicao.no_castelo(Vector2.ZERO))
	assert_eq(segunda.id, 2)
	assert_eq(segunda.unidades[0].id, 4)
	assert_eq(segunda.unidades[2].id, 6)
	assert_eq(segunda.unidades[0].tropa, 2)
	assert_eq(tropas.em_campo.size(), 2)
	assert_eq(tropas.em_campo[0].id, 1)
	assert_eq(tropas.em_campo[1].id, 2)


func test_por_id() -> void:
	tropas.criar(_dois_inf_e_arq(), Posicao.no_castelo(Vector2.ZERO))
	var segunda := tropas.criar(_dois_inf_e_arq(), Posicao.no_castelo(Vector2.ZERO))
	assert_same(tropas.por_id(2), segunda)
	assert_null(tropas.por_id(9))


func test_tem_ultima() -> void:
	assert_false(tropas.tem_ultima())
	tropas.criar(_dois_inf_e_arq(), Posicao.no_castelo(Vector2.ZERO))
	assert_true(tropas.tem_ultima())


func test_guarda_copia_da_lista() -> void:
	var lista := _dois_inf_e_arq()
	var tropa := tropas.criar(lista, Posicao.no_castelo(Vector2.ZERO))
	lista.clear()
	assert_eq(tropa.fichas().size(), 3)
	assert_eq(tropas.ultima_composicao.size(), 3)


func test_custo_da_tropa() -> void:
	var tropa := tropas.criar(_dois_inf_e_arq(), Posicao.no_castelo(Vector2.ZERO))
	assert_eq(tropa.custo(), 190)


func _tropas_com_presets() -> Tropas:
	var presets: Array[FichaPreset] = [
		Fabrica.preset("Pequeno", [Fabrica.infantaria(), Fabrica.infantaria()]),
		Fabrica.preset("Misto", [Fabrica.infantaria(), Fabrica.arqueiro()]),
	]
	return Tropas.new(Fabrica.formacao_de_teste(), Fabrica.registro(), Fabrica.eventos(), presets)


func test_quantidade_de_presets() -> void:
	assert_eq(tropas.quantidade_de_presets(), 0)
	assert_eq(_tropas_com_presets().quantidade_de_presets(), 2)


func test_composicao_do_preset_devolve_copia() -> void:
	var com_presets := _tropas_com_presets()
	var lista := com_presets.composicao_do_preset(0)
	assert_eq(lista.size(), 2)
	lista.clear()
	assert_eq(com_presets.composicao_do_preset(0).size(), 2)
	assert_eq(com_presets.composicao_do_preset(5).size(), 0)
	assert_eq(com_presets.composicao_do_preset(-1).size(), 0)


func test_guardar_preset_troca_so_o_indicado_e_guarda_copia() -> void:
	var com_presets := _tropas_com_presets()
	var nova: Array[FichaUnidade] = [Fabrica.cavalaria(), Fabrica.cavalaria(), Fabrica.cavalaria()]
	com_presets.guardar_preset(1, nova)
	nova.clear()
	assert_eq(com_presets.composicao_do_preset(1).size(), 3)
	assert_eq(com_presets.composicao_do_preset(0).size(), 2)
	assert_eq(com_presets.nome_do_preset(1), "Misto")


func test_presets_nao_alteram_a_ficha_da_fase() -> void:
	var fase_presets: Array[FichaPreset] = [Fabrica.preset("A", [Fabrica.infantaria(), Fabrica.infantaria()])]
	var com_presets := Tropas.new(Fabrica.formacao_de_teste(), Fabrica.registro(), Fabrica.eventos(), fase_presets)
	com_presets.guardar_preset(0, [Fabrica.cavalaria(), Fabrica.cavalaria()] as Array[FichaUnidade])
	assert_eq(fase_presets[0].unidades[0].linha, FichaUnidade.Linha.INFANTARIA)


# Movimento (GDD §5.2 e §5.3)

func test_velocidade_da_tropa_e_a_da_unidade_mais_lenta() -> void:
	var so_infantaria := tropas.criar([Fabrica.infantaria(), Fabrica.infantaria()] as Array[FichaUnidade], Posicao.no_castelo(Vector2.ZERO))
	var mista := tropas.criar([Fabrica.infantaria(), Fabrica.cavalaria_rapida()] as Array[FichaUnidade], Posicao.no_castelo(Vector2.ZERO))
	var so_cavalaria := tropas.criar([Fabrica.cavalaria_rapida(), Fabrica.cavalaria_rapida()] as Array[FichaUnidade], Posicao.no_castelo(Vector2.ZERO))
	assert_eq(so_infantaria.velocidade(), 1.0)
	assert_eq(mista.velocidade(), 1.0)
	assert_eq(so_cavalaria.velocidade(), 1.6)


func test_tropa_nasce_com_o_ponto_de_defesa_igual_a_posicao_e_independente() -> void:
	var tropa := tropas.criar(_dois_inf_e_arq(), Posicao.no_castelo(Vector2(1, 2)))
	assert_eq(tropa.ponto_de_defesa.ponto, Vector2(1, 2))
	assert_not_same(tropa.ponto_de_defesa, tropa.posicao)


func test_definir_ponto_troca_o_ponto_de_defesa() -> void:
	var mapa := Mapa.new(Fabrica.fase_de_teste())
	var destino := Posicao.na_rota(0, 10.0)
	var tropa := tropas.criar(_dois_inf_e_arq(), Posicao.no_castelo(Vector2.ZERO))
	tropas.definir_ponto(tropa, destino, mapa)
	assert_eq(tropa.ponto_de_defesa.rota, 0)
	assert_eq(tropa.ponto_de_defesa.s, 10.0)
	assert_not_same(tropa.ponto_de_defesa, destino)


func test_mover_anda_um_passo_e_devolve_as_que_chegaram() -> void:
	var mapa := Mapa.new(Fabrica.fase_de_teste())
	var tropa := tropas.criar(_dois_inf_e_arq(), Posicao.no_castelo(Vector2.ZERO))
	tropas.definir_ponto(tropa, Posicao.na_rota(0, 10.0), mapa)
	assert_false(tropas.esta_no_ponto(tropa, mapa))
	var chegaram := tropas.mover(mapa, 1.0)
	assert_eq(chegaram.size(), 0)
	assert_almost_eq(mapa.distancia_a_pe(tropa.posicao, tropa.ponto_de_defesa), 14.95, 0.0001)


func test_mover_nao_passa_do_destino_e_chega_uma_vez_so() -> void:
	var mapa := Mapa.new(Fabrica.fase_de_teste())
	var tropa := tropas.criar(_dois_inf_e_arq(), Posicao.no_castelo(Vector2.ZERO))
	tropas.definir_ponto(tropa, Posicao.no_castelo(Vector2(0.01, 0)), mapa)
	var chegaram := tropas.mover(mapa, 1.0)
	assert_eq(chegaram, [tropa] as Array[Tropa])
	assert_eq(tropa.posicao.ponto, Vector2(0.01, 0))
	assert_true(tropas.esta_no_ponto(tropa, mapa))
	assert_eq(tropas.mover(mapa, 1.0).size(), 0)
	assert_eq(tropa.posicao.ponto, Vector2(0.01, 0))


func test_tropa_no_ponto_nao_se_mexe() -> void:
	var mapa := Mapa.new(Fabrica.fase_de_teste())
	var tropa := tropas.criar(_dois_inf_e_arq(), Posicao.no_castelo(Vector2.ZERO))
	assert_true(tropas.esta_no_ponto(tropa, mapa))
	assert_eq(tropas.mover(mapa, 1.0).size(), 0)
	assert_eq(tropa.posicao.ponto, Vector2.ZERO)


func test_tropa_sem_unidades_nao_anda_e_nao_tem_velocidade() -> void:
	var mapa := Mapa.new(Fabrica.fase_de_teste())
	var tropa := tropas.criar(_dois_inf_e_arq(), Posicao.no_castelo(Vector2.ZERO))
	tropas.definir_ponto(tropa, Posicao.na_rota(0, 10.0), mapa)
	tropa.unidades.clear()
	assert_eq(tropa.velocidade(), 0.0)
	for _i in 10:
		assert_eq(tropas.mover(mapa, 1.0).size(), 0)
	assert_eq(tropa.posicao.ponto, Vector2.ZERO)
	assert_true(tropa.posicao.esta_no_castelo())


# Bandeira, ordem de movimento e chegada (GDD §5.2 e §5.3), com registro e eventos.

var relogio: Relogio
var registro: Registro
var eventos: Eventos


## Tropas como a partida monta: portão em (0,0), com registro e eventos.
func _tropas_da_partida() -> Tropas:
	relogio = Relogio.new()
	registro = Registro.new(3)
	eventos = Eventos.new(relogio)
	return Tropas.new(Fabrica.formacao_de_teste(), registro, eventos)


func test_bandeira_nasce_no_portao() -> void:
	var t := Tropas.new(Fabrica.formacao_de_teste(), Fabrica.registro(), Fabrica.eventos(), [] as Array[FichaPreset], Vector2(3, 4))
	assert_true(t.bandeira.esta_no_castelo())
	assert_eq(t.bandeira.ponto, Vector2(3, 4))


func test_mover_bandeira_vai_ao_ponto_valido_mais_proximo_e_conta() -> void:
	var mapa := Mapa.new(Fabrica.fase_de_teste())
	var t := _tropas_da_partida()
	t.mover_bandeira(Vector2(-40, 3), mapa)
	assert_eq(t.bandeira.rota, 1)
	assert_almost_eq(t.bandeira.s, 0.0, 0.0001)
	t.mover_bandeira(Vector2(1, 1), mapa)
	assert_true(t.bandeira.esta_no_castelo())
	assert_eq(registro.movimentos_da_bandeira, 2)


func test_mandar_tropa_que_nao_existe_e_recusado() -> void:
	var mapa := Mapa.new(Fabrica.fase_de_teste())
	var t := _tropas_da_partida()
	assert_eq(t.mandar(1, Vector2(0, -15), mapa), Recusa.TROPA_INEXISTENTE)
	assert_eq(registro.ordens_de_movimento, 0)


func test_mandar_da_o_ponto_mais_proximo_e_conta() -> void:
	var mapa := Mapa.new(Fabrica.fase_de_teste())
	var t := _tropas_da_partida()
	var tropa := t.criar(Fabrica.duas_infantarias(), Posicao.no_castelo(Vector2.ZERO))
	assert_eq(t.mandar(tropa.id, Vector2(2, -15), mapa), Recusa.NENHUMA)
	assert_eq(tropa.ponto_de_defesa.rota, 0)
	assert_almost_eq(tropa.ponto_de_defesa.s, 10.0, 0.0001)
	assert_eq(registro.ordens_de_movimento, 1)


func test_mover_avisa_a_chegada() -> void:
	var mapa := Mapa.new(Fabrica.fase_de_teste())
	var t := _tropas_da_partida()
	var tropa := t.criar(Fabrica.duas_infantarias(), Posicao.no_castelo(Vector2.ZERO))
	t.definir_ponto(tropa, Posicao.no_castelo(Vector2(0.01, 0)), mapa)
	relogio.passo = 12
	t.mover(mapa, 1.0)
	var recolhidos := eventos.recolher()
	assert_eq(recolhidos.size(), 1)
	assert_eq(recolhidos[0].tipo, Evento.Tipo.TROPA_CHEGOU)
	assert_eq(recolhidos[0].passo, 12)
	assert_eq(recolhidos[0].valor, tropa.id)
	assert_eq(recolhidos[0].inimigo, 0)
	assert_eq(recolhidos[0].rota, -1)


# Compras e presets (GDD §5.1), com registro e eventos. Infantaria de teste: 70 de Comida.

func _tropas_da_partida_com_presets() -> Tropas:
	relogio = Relogio.new()
	registro = Registro.new(3)
	eventos = Eventos.new(relogio)
	var presets: Array[FichaPreset] = [
		Fabrica.preset("Pequeno", [Fabrica.infantaria(), Fabrica.infantaria()]),
		Fabrica.preset("Inválido", [Fabrica.infantaria()]),
	]
	return Tropas.new(Fabrica.formacao_de_teste(), registro, eventos, presets)


func test_colocar_no_lugar_poe_as_unidades_nos_lugares_do_bloco() -> void:
	var mapa := Mapa.new(Fabrica.fase_de_teste())
	var tropa := tropas.criar(Fabrica.duas_infantarias(), Posicao.na_rota(0, 10.0))
	tropas.colocar_no_lugar(tropa, mapa)
	assert_eq(tropa.unidades[0].pos, tropas.lugares(tropa, mapa)[0])
	assert_eq(tropa.unidades[1].pos, tropas.lugares(tropa, mapa)[1])


func test_comprar_paga_cria_no_portao_manda_para_a_bandeira_conta_e_avisa() -> void:
	var mapa := Mapa.new(Fabrica.fase_de_teste())
	var economia := Economia.new(200, 0)
	var t := _tropas_da_partida_com_presets()
	t.mover_bandeira(Vector2(0, -15), mapa)
	relogio.passo = 9
	assert_eq(t.comprar(Fabrica.duas_infantarias(), economia, mapa), Recusa.NENHUMA)
	assert_eq(economia.comida, 60)
	assert_eq(t.em_campo.size(), 1)
	var tropa := t.em_campo[0]
	assert_eq(mapa.ponto_de(tropa.posicao), mapa.portao)
	assert_eq(tropa.ponto_de_defesa.rota, 0)
	assert_almost_eq(tropa.ponto_de_defesa.s, 10.0, 0.0001)
	assert_eq(tropa.unidades[0].pos, Vector2(0.5, 0), "nasce no lugar do bloco no portão")
	assert_eq(registro.compras_por_montagem, 1)
	assert_eq(registro.comida_gasta_em_tropas, 140)
	var recolhidos := eventos.recolher()
	assert_eq(recolhidos.size(), 1)
	assert_eq(recolhidos[0].tipo, Evento.Tipo.TROPA_CRIADA)
	assert_eq(recolhidos[0].passo, 9)
	assert_eq(recolhidos[0].valor, tropa.id)


func test_comprar_recusa_lista_invalida_antes_do_saldo_e_nada_muda() -> void:
	var mapa := Mapa.new(Fabrica.fase_de_teste())
	var economia := Economia.new(10, 0)
	var t := _tropas_da_partida_com_presets()
	assert_eq(t.comprar(Fabrica.lista([Fabrica.infantaria()]), economia, mapa), Recusa.TROPA_INVALIDA)
	assert_eq(t.comprar(Fabrica.duas_infantarias(), economia, mapa), Recusa.SEM_COMIDA)
	assert_eq(economia.comida, 10)
	assert_eq(t.em_campo.size(), 0)
	assert_eq(registro.tropas_compradas, 0)
	assert_eq(eventos.recolher().size(), 0)


func test_comprar_preset() -> void:
	var mapa := Mapa.new(Fabrica.fase_de_teste())
	var economia := Economia.new(1000, 0)
	var t := _tropas_da_partida_com_presets()
	assert_eq(t.comprar_preset(5, economia, mapa), Recusa.PRESET_INVALIDO, "índice que não existe")
	assert_eq(t.comprar_preset(1, economia, mapa), Recusa.PRESET_INVALIDO, "composição inválida")
	assert_eq(t.comprar_preset(0, economia, mapa), Recusa.NENHUMA)
	assert_eq(economia.comida, 860)
	assert_eq(registro.compras_por_preset, 1)


func test_repetir_a_ultima() -> void:
	var mapa := Mapa.new(Fabrica.fase_de_teste())
	var economia := Economia.new(1000, 0)
	var t := _tropas_da_partida_com_presets()
	assert_eq(t.repetir_ultima(economia, mapa), Recusa.SEM_TROPA_ANTERIOR)
	t.comprar(Fabrica.duas_infantarias(), economia, mapa)
	assert_eq(t.repetir_ultima(economia, mapa), Recusa.NENHUMA)
	assert_eq(t.em_campo.size(), 2)
	assert_eq(registro.compras_por_repetir, 1)
	assert_eq(economia.comida, 720)


func test_salvar_preset() -> void:
	var t := _tropas_da_partida_com_presets()
	var nova := Fabrica.lista([Fabrica.cavalaria(), Fabrica.cavalaria()])
	assert_eq(t.salvar_preset(2, nova), Recusa.PRESET_INVALIDO)
	assert_eq(t.salvar_preset(0, Fabrica.lista([Fabrica.cavalaria()])), Recusa.TROPA_INVALIDA)
	assert_eq(t.composicao_do_preset(0)[0].linha, FichaUnidade.Linha.INFANTARIA, "nada mudou")
	assert_eq(t.salvar_preset(0, nova), Recusa.NENHUMA)
	assert_eq(t.composicao_do_preset(0)[0].linha, FichaUnidade.Linha.CAVALARIA)
