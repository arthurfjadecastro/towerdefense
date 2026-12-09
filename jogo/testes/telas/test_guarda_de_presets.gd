extends GutTest

var _caminho := ""


func before_each() -> void:
	_caminho = "user://teste_guarda_%d.json" % Time.get_ticks_usec()


func after_each() -> void:
	if FileAccess.file_exists(_caminho):
		DirAccess.remove_absolute(_caminho)


func _escrever(texto: String) -> void:
	var arquivo := FileAccess.open(_caminho, FileAccess.WRITE)
	arquivo.store_string(texto)
	arquivo.close()


func _presets(listas: Array) -> Array[PackedStringArray]:
	var tipada: Array[PackedStringArray] = []
	for ids in listas:
		tipada.append(PackedStringArray(ids))
	return tipada


func test_gravar_e_ler_devolve_o_mesmo() -> void:
	var guardado := _presets([["infantaria", "infantaria"], [], ["arqueiro", "arqueiro", "cavalaria"]])
	assert_true(GuardaDePresets.gravar(_caminho, guardado))
	assert_eq(GuardaDePresets.ler(_caminho), guardado)


func test_o_arquivo_tem_o_formato_combinado() -> void:
	GuardaDePresets.gravar(_caminho, _presets([["infantaria", "arqueiro"], []]))
	var lido = JSON.parse_string(FileAccess.get_file_as_string(_caminho))
	assert_eq(int(lido["versao"]), 1)
	assert_eq(lido["presets"], [["infantaria", "arqueiro"], []])


func test_arquivo_que_nao_existe_devolve_lista_vazia() -> void:
	assert_eq(GuardaDePresets.ler(_caminho).size(), 0)


func test_texto_que_nao_e_json_devolve_lista_vazia() -> void:
	_escrever("isto não é json {{{")
	assert_eq(GuardaDePresets.ler(_caminho).size(), 0)


func test_arquivo_vazio_devolve_lista_vazia() -> void:
	_escrever("")
	assert_eq(GuardaDePresets.ler(_caminho).size(), 0)


func test_json_que_nao_e_objeto_devolve_lista_vazia() -> void:
	_escrever("[1, 2]")
	assert_eq(GuardaDePresets.ler(_caminho).size(), 0)


func test_sem_a_chave_presets_devolve_lista_vazia() -> void:
	_escrever('{"versao": 1}')
	assert_eq(GuardaDePresets.ler(_caminho).size(), 0)


func test_presets_que_nao_e_lista_devolve_lista_vazia() -> void:
	_escrever('{"versao": 1, "presets": "infantaria"}')
	assert_eq(GuardaDePresets.ler(_caminho).size(), 0)


func test_item_que_nao_e_lista_de_textos_vira_lista_vazia_e_os_outros_valem() -> void:
	_escrever('{"versao": 1, "presets": [["infantaria", "infantaria"], 5, ["arqueiro", 3], "x", ["cavalaria", "cavalaria"]]}')
	assert_eq(GuardaDePresets.ler(_caminho), _presets([["infantaria", "infantaria"], [], [], [], ["cavalaria", "cavalaria"]]))


func test_versao_diferente_devolve_lista_vazia() -> void:
	_escrever('{"versao": 2, "presets": [["infantaria", "infantaria"]]}')
	assert_eq(GuardaDePresets.ler(_caminho).size(), 0)


func test_sem_versao_devolve_lista_vazia() -> void:
	_escrever('{"presets": [["infantaria", "infantaria"]]}')
	assert_eq(GuardaDePresets.ler(_caminho).size(), 0)


func test_gravar_num_caminho_impossivel_devolve_falso() -> void:
	assert_false(GuardaDePresets.gravar("user://pasta_que_nao_existe_n14/arquivo.json", _presets([[]])))
