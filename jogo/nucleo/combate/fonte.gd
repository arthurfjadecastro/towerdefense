class_name Fonte
extends RefCounted
## Quem causou um dano, para o registro (dano e abates por fonte). As três primeiras seguem a
## ordem de `FichaUnidade.Linha`.

enum Tipo { INFANTARIA, ARQUEIRO, CAVALARIA, TORRE, NENHUMA }

## As que contam no registro; `NENHUMA` não tem lugar nas listas por fonte.
const QUANTIDADE := 4

const _NOMES: Array[String] = ["infantaria", "arqueiro", "cavalaria", "torre", "nenhuma"]


static func de_linha(linha: FichaUnidade.Linha) -> Tipo:
	match linha:
		FichaUnidade.Linha.ARQUEIRO:
			return Tipo.ARQUEIRO
		FichaUnidade.Linha.CAVALARIA:
			return Tipo.CAVALARIA
	return Tipo.INFANTARIA


static func nome(fonte: Tipo) -> String:
	return _NOMES[fonte]
