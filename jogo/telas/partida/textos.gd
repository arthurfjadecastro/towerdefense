class_name Textos
extends RefCounted
## Ajudante só da tela: o texto de uma contagem de unidades ou de inimigos, no plural certo.

## O plural dos nomes compostos dos inimigos (`jogo/dados/inimigos/`), que a regra do "s" no fim
## não acerta ("Fraco de infantaria, nível 2" não vira "...nível 2s"). Nome que não está aqui cai
## na regra do "s"; um teste confere que todo inimigo dos dados está.
const PLURAIS_DOS_INIMIGOS := {
	"Fraco arqueiro, nível 1": "Fracos arqueiros, nível 1",
	"Fraco arqueiro, nível 2": "Fracos arqueiros, nível 2",
	"Fraco arqueiro, nível 3": "Fracos arqueiros, nível 3",
	"Fraco de cavalaria, nível 1": "Fracos de cavalaria, nível 1",
	"Fraco de cavalaria, nível 2": "Fracos de cavalaria, nível 2",
	"Fraco de cavalaria, nível 3": "Fracos de cavalaria, nível 3",
	"Fraco de infantaria, nível 1": "Fracos de infantaria, nível 1",
	"Fraco de infantaria, nível 2": "Fracos de infantaria, nível 2",
	"Fraco de infantaria, nível 3": "Fracos de infantaria, nível 3",
}


## "1 Arqueiro", "2 Arqueiros", "0 Arqueiros". Sem `plural`, vale o nome com "s" no fim (nome que
## já termina em "s" fica como está); com `plural`, ele vale para qualquer quantidade diferente de 1.
static func contagem(quantos: int, nome: String, plural := "") -> String:
	if quantos == 1:
		return "%d %s" % [quantos, nome]
	if not plural.is_empty():
		return "%d %s" % [quantos, plural]
	if nome.ends_with("s"):
		return "%d %s" % [quantos, nome]
	return "%d %ss" % [quantos, nome]


## Como `contagem`, com o plural da tabela dos inimigos.
static func contagem_de_inimigo(quantos: int, nome: String) -> String:
	return contagem(quantos, nome, PLURAIS_DOS_INIMIGOS.get(nome, ""))
