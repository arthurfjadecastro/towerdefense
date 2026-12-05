extends GutTest

const Fabrica := preload("res://testes/apoio/fabrica.gd")

var _caminho := ""
var _cartas: Array[FichaUnidade]


func before_each() -> void:
	_caminho = "user://teste_presets_do_jogador_%d.json" % Time.get_ticks_usec()
	_cartas = Fabrica.lista([Fabrica.infantaria(), Fabrica.arqueiro(), Fabrica.cavalaria()])


func after_each() -> void:
	if FileAccess.file_exists(_caminho):
		DirAccess.remove_absolute(_caminho)


func _guardar(listas: Array) -> void:
	var tipada: Array[PackedStringArray] = []
	for ids in listas:
		tipada.append(PackedStringArray(ids))
	GuardaDePresets.gravar(_caminho, tipada)


func _ids(unidades: Array[FichaUnidade]) -> Array:
	return unidades.map(func(f: FichaUnidade) -> StringName: return f.id)


func test_sem_arquivo_devolve_copia_com_os_presets_da_fase() -> void:
	var fase := Fabrica.fase_com_presets_vazios()
	var copia := PresetsDoJogador.aplicar(fase, _cartas, _caminho)
	assert_not_same(copia, fase)
	assert_eq(copia.presets.size(), 3)
	for i in 3:
		assert_eq(copia.presets[i].nome, fase.presets[i].nome)
		assert_true(copia.presets[i].unidades.is_empty())


func test_o_guardado_preenche_os_presets_validos_na_ordem() -> void:
	var fase := Fabrica.fase_com_presets_vazios()
	_guardar([["infantaria_de_teste", "infantaria_de_teste"], [],
			["arqueiro_de_teste", "arqueiro_de_teste", "cavalaria_de_teste"]])
	var copia := PresetsDoJogador.aplicar(fase, _cartas, _caminho)
	assert_eq(_ids(copia.presets[0].unidades), [&"infantaria_de_teste", &"infantaria_de_teste"])
	assert_true(copia.presets[1].unidades.is_empty())
	assert_eq(_ids(copia.presets[2].unidades),
			[&"arqueiro_de_teste", &"arqueiro_de_teste", &"cavalaria_de_teste"])
	assert_same(copia.presets[0].unidades[0], _cartas[0], "usa as fichas das cartas")
	assert_eq(copia.presets[0].nome, "Pouco recurso")
	assert_eq(copia.presets[2].nome, "Muito recurso")


func test_a_ficha_original_nao_muda() -> void:
	var fase := Fabrica.fase_com_presets_vazios()
	var presets_de_antes := fase.presets
	_guardar([["infantaria_de_teste", "infantaria_de_teste"], [], []])
	var copia := PresetsDoJogador.aplicar(fase, _cartas, _caminho)
	copia.presets[0].nome = "Mudado"
	assert_same(fase.presets, presets_de_antes)
	assert_not_same(copia.presets, fase.presets)
	for preset in fase.presets:
		assert_true(preset.unidades.is_empty())
	assert_eq(fase.presets[0].nome, "Pouco recurso")


func test_unidade_desconhecida_deixa_so_aquele_preset_vazio() -> void:
	_guardar([["infantaria_de_teste", "dragao"], ["arqueiro_de_teste", "arqueiro_de_teste"], []])
	var copia := PresetsDoJogador.aplicar(Fabrica.fase_com_presets_vazios(), _cartas, _caminho)
	assert_true(copia.presets[0].unidades.is_empty())
	assert_eq(copia.presets[1].unidades.size(), 2)


func test_uma_unidade_so_deixa_o_preset_vazio() -> void:
	_guardar([["infantaria_de_teste"], ["arqueiro_de_teste", "arqueiro_de_teste"], []])
	var copia := PresetsDoJogador.aplicar(Fabrica.fase_com_presets_vazios(), _cartas, _caminho)
	assert_true(copia.presets[0].unidades.is_empty())
	assert_eq(copia.presets[1].unidades.size(), 2)


func test_onze_unidades_deixam_o_preset_vazio() -> void:
	var onze := []
	for _i in 11:
		onze.append("infantaria_de_teste")
	_guardar([onze, ["arqueiro_de_teste", "arqueiro_de_teste"], []])
	var copia := PresetsDoJogador.aplicar(Fabrica.fase_com_presets_vazios(), _cartas, _caminho)
	assert_true(copia.presets[0].unidades.is_empty())
	assert_eq(copia.presets[1].unidades.size(), 2)


func test_listas_que_sobram_sao_ignoradas() -> void:
	var dupla := ["infantaria_de_teste", "infantaria_de_teste"]
	_guardar([dupla, dupla, dupla, dupla, dupla])
	var copia := PresetsDoJogador.aplicar(Fabrica.fase_com_presets_vazios(), _cartas, _caminho)
	assert_eq(copia.presets.size(), 3)


func test_guardar_e_aplicar_devolvem_a_mesma_composicao() -> void:
	var fase := Fabrica.fase_com_presets_vazios()
	var tropas := Fabrica.tropas_sobre(fase, Mapa.new(fase))
	tropas.guardar_preset(1, Fabrica.lista([_cartas[0], _cartas[1], _cartas[1]]))
	assert_true(PresetsDoJogador.guardar(tropas, _caminho))
	var copia := PresetsDoJogador.aplicar(fase, _cartas, _caminho)
	assert_true(copia.presets[0].unidades.is_empty())
	assert_eq(_ids(copia.presets[1].unidades), [&"infantaria_de_teste", &"arqueiro_de_teste", &"arqueiro_de_teste"])
