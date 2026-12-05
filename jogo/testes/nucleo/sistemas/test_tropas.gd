extends GutTest
# As tropas em campo e a última composição.

const Fabrica := preload("res://testes/apoio/fabrica.gd")

var tropas: Tropas


func before_each() -> void:
	tropas = Tropas.new()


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
	return Tropas.new(presets)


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
	var com_presets := Tropas.new(fase_presets)
	com_presets.guardar_preset(0, [Fabrica.cavalaria(), Fabrica.cavalaria()] as Array[FichaUnidade])
	assert_eq(fase_presets[0].unidades[0].linha, FichaUnidade.Linha.INFANTARIA)
