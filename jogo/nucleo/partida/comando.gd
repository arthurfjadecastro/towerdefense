class_name Comando
extends RefCounted
## Um comando de jogo aceito: é o que permite repetir uma partida igual.

var passo: int
var nome: StringName
## Argumentos do comando; vazio quando não há.
var dados: Dictionary


func _init(passo_: int, nome_: StringName, dados_: Dictionary = {}) -> void:
	passo = passo_
	nome = nome_
	dados = dados_


## "passo nome chave=valor chave=valor", com as chaves em ordem alfabética.
func como_texto() -> String:
	var chaves: Array[String] = []
	for chave in dados:
		chaves.append(str(chave))
	chaves.sort()
	var partes: Array[String] = [str(passo), str(nome)]
	for chave in chaves:
		partes.append("%s=%s" % [chave, dados[chave]])
	return " ".join(partes)


func igual_a(outro: Comando) -> bool:
	return passo == outro.passo and nome == outro.nome and dados == outro.dados
