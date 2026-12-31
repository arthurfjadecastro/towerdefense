class_name Fonte
extends RefCounted
## Quem causou um dano, para o registro (dano e abates por fonte). As três primeiras seguem a
## ordem de `FichaUnidade.Linha`.

enum Tipo { INFANTARIA, ARQUEIRO, CAVALARIA, TORRE, NENHUMA, HEROI }

## As que têm lugar nas listas por fonte do registro. O herói (#277) é contado à parte, nas linhas
## dele; `NENHUMA`, em lugar nenhum.
const QUANTIDADE := 4

const _NOMES: Array[String] = ["infantaria", "arqueiro", "cavalaria", "torre", "nenhuma", "herói"]


## A fonte de quem bate ou atira: a linha, ou o herói.
static func de_unidade(ficha: FichaUnidade) -> Tipo:
	if ficha.heroi:
		return Tipo.HEROI
	return de_linha(ficha.linha)


static func de_linha(linha: FichaUnidade.Linha) -> Tipo:
	match linha:
		FichaUnidade.Linha.ARQUEIRO:
			return Tipo.ARQUEIRO
		FichaUnidade.Linha.CAVALARIA:
			return Tipo.CAVALARIA
	return Tipo.INFANTARIA


static func nome(fonte: Tipo) -> String:
	return _NOMES[fonte]
