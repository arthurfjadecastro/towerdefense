class_name GuardaDoSom
extends RefCounted
## O que o jogador ligou ou desligou no som, guardado no aparelho: a música e os efeitos, cada um por si (pedido do John
## em 26/12/2026). Em JSON: {"versao": 1, "musica": true, "efeitos": true}. Caminho vazio: não lê nem grava (o padrão
## dos testes).

const VERSAO := 1
const CAMINHO_PADRAO := "user://som.json"

var musica := true
var efeitos := true
var _caminho := ""


## Arquivo que não existe, estragado ou de outra versão: tudo ligado.
func _init(caminho := "") -> void:
	_caminho = caminho
	if caminho == "" or not FileAccess.file_exists(caminho):
		return
	var leitor := JSON.new()
	if leitor.parse(FileAccess.get_file_as_string(caminho)) != OK:
		return
	var lido = leitor.data
	if not lido is Dictionary or lido.get("versao") != VERSAO:
		return
	musica = lido.get("musica") != false
	efeitos = lido.get("efeitos") != false


## Falso se não conseguiu gravar, sem levantar erro. O arquivo é fechado antes de devolver: na web é o fechamento que
## sincroniza o `user://` com o navegador.
func gravar() -> bool:
	if _caminho == "":
		return false
	var arquivo := FileAccess.open(_caminho, FileAccess.WRITE)
	if arquivo == null:
		return false
	arquivo.store_string(JSON.stringify({"versao": VERSAO, "musica": musica, "efeitos": efeitos}))
	arquivo.close()
	return true
