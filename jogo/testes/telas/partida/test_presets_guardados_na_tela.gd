extends "res://testes/apoio/base_de_tela.gd"

const Fabrica := preload("res://testes/apoio/fabrica.gd")
const ToqueDireto := preload("res://testes/apoio/toque_direto.gd")
const MontagemPelaTela := preload("res://testes/apoio/montagem_pela_tela.gd")
const CENA := preload("res://telas/partida/tela_partida.tscn")

var _caminho := ""


func before_each() -> void:
	_caminho = "user://teste_presets_na_tela_%d.json" % Time.get_ticks_usec()


func after_each() -> void:
	if FileAccess.file_exists(_caminho):
		DirAccess.remove_absolute(_caminho)


func _fase() -> FichaFase:
	var f := Fabrica.fase_com_presets_vazios()
	f.comida_inicial = 1000
	return f


func _montar(caminho: String, fase: FichaFase = null) -> TelaPartida:
	var vp := SubViewport.new()
	vp.size = Vector2i(1080, 1920)
	add_child_autofree(vp)
	var tela: TelaPartida = CENA.instantiate()
	tela.configurar_fase(fase if fase != null else _fase())
	tela.configurar_cartas(Fabrica.lista([Fabrica.infantaria(), Fabrica.arqueiro(), Fabrica.cavalaria()]))
	tela.caminho_dos_presets = caminho
	vp.add_child(tela)
	tela.set_process(false)
	await wait_process_frames(2)
	return tela


func _abrir(tela: TelaPartida) -> void:
	ToqueDireto.tocar_no_castelo(tela)
	tela._process(0.05)


func _montar_e_salvar(tela: TelaPartida, preset: int) -> void:
	_abrir(tela)
	MontagemPelaTela.montar(tela, [0, 0])
	tela.get_node("%BotaoSalvarPreset").pressed.emit()
	tela.get_node("%" + "Preset%d" % preset).pressed.emit()


func _guardado() -> Array:
	var lido = JSON.parse_string(FileAccess.get_file_as_string(_caminho))
	return lido["presets"]


func test_salvar_grava_no_arquivo_e_a_proxima_tela_comeca_com_o_preset() -> void:
	var primeira := await _montar(_caminho)
	_montar_e_salvar(primeira, 0)
	assert_true(FileAccess.file_exists(_caminho))
	assert_eq(_guardado()[0], ["infantaria_de_teste", "infantaria_de_teste"])
	var segunda := await _montar(_caminho)
	assert_false(segunda.partida.tropas.preset_vazio(0))
	assert_eq(segunda.partida.tropas.composicao_do_preset(0).size(), 2)
	assert_true(segunda.partida.tropas.preset_vazio(1))
	_abrir(segunda)
	assert_string_contains(segunda.get_node("%Preset0").text, "140")


func test_tela_sem_caminho_comeca_com_os_presets_vazios_e_a_ficha_fica_intacta() -> void:
	var fase := _fase()
	var primeira := await _montar(_caminho, fase)
	_montar_e_salvar(primeira, 0)
	var terceira := await _montar("", fase)
	for i in 3:
		assert_true(terceira.partida.tropas.preset_vazio(i))
	for preset in fase.presets:
		assert_true(preset.unidades.is_empty(), "a ficha compartilhada não muda")


func test_salvar_recusado_nao_grava() -> void:
	var tela := await _montar(_caminho)
	_abrir(tela)
	MontagemPelaTela.montar(tela, [0, 0])
	tela.partida.relogio.pausar_tatica()
	var unidades: Array[FichaUnidade] = tela.get_node("%PainelDoCastelo").composicao().unidades.duplicate()
	assert_eq(tela.partida.salvar_preset(0, unidades), Recusa.PAUSA)
	tela.get_node("%BotaoSalvarPreset").pressed.emit()
	tela.get_node("%Preset0").pressed.emit()
	assert_true(tela.partida.tropas.preset_vazio(0))
	assert_false(FileAccess.file_exists(_caminho), "recusado não cria o arquivo")


func test_arquivo_estragado_abre_vazio_e_salvar_conserta() -> void:
	var arquivo := FileAccess.open(_caminho, FileAccess.WRITE)
	arquivo.store_string("{{ estragado")
	arquivo.close()
	var tela := await _montar(_caminho)
	for i in 3:
		assert_true(tela.partida.tropas.preset_vazio(i))
	_montar_e_salvar(tela, 2)
	assert_eq(_guardado()[2], ["infantaria_de_teste", "infantaria_de_teste"])
	var outra := await _montar(_caminho)
	assert_false(outra.partida.tropas.preset_vazio(2))
