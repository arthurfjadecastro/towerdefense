class_name GuardaDePresets
extends RefCounted
## Lê e grava os presets do jogador no aparelho. Não conhece a partida (nem as fichas): só os
## ids das unidades. Formato, em JSON: {"versao": 1, "presets": [["infantaria", ...], [], ...]}.
## Fora de uso desde o #203 (os presets saíram do painel; ver `PresetsDoJogador`).
const VERSAO := 1


## Uma lista de ids por preset, na ordem do arquivo. Arquivo que não existe, estragado ou de
## outra versão: lista vazia. Item que não é lista de textos: lista vazia no lugar dele.
static func ler(caminho: String) -> Array[PackedStringArray]:
	var lidos: Array[PackedStringArray] = []
	if not FileAccess.file_exists(caminho):
		return lidos
	var leitor := JSON.new()
	if leitor.parse(FileAccess.get_file_as_string(caminho)) != OK:
		return lidos
	var conteudo = leitor.data
	if not conteudo is Dictionary or conteudo.get("versao") != VERSAO:
		return lidos
	var itens = conteudo.get("presets")
	if not itens is Array:
		return lidos
	for item in itens:
		lidos.append(_ids_de(item))
	return lidos


## Falso se não conseguiu gravar, sem levantar erro. O arquivo é fechado antes de devolver: é
## o fechamento que faz o Godot sincronizar o `user://` com o navegador na web.
static func gravar(caminho: String, presets: Array[PackedStringArray]) -> bool:
	var itens: Array = []
	for ids in presets:
		itens.append(Array(ids))
	var arquivo := FileAccess.open(caminho, FileAccess.WRITE)
	if arquivo == null:
		return false
	arquivo.store_string(JSON.stringify({"versao": VERSAO, "presets": itens}))
	arquivo.close()
	return true


static func _ids_de(item: Variant) -> PackedStringArray:
	var ids := PackedStringArray()
	if not item is Array:
		return ids
	for id in item:
		if not id is String:
			return PackedStringArray()
		ids.append(id)
	return ids
