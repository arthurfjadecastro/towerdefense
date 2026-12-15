class_name CoresDasUnidades
extends RefCounted
## A cor-base de cada tipo de unidade do jogador: a da caixa da linha que ainda não tem folha, no mapa
## (`DesenhoDeTropas`), e a do lugar ocupado no painel do castelo (`LugaresDaMontagem`, #203). Só
## constantes e uma função; não carrega textura nem malha.

const INFANTARIA := Color(0.92, 0.56, 0.14)
const ARQUEIRO := Color(0.22, 0.62, 0.3)
const CAVALARIA := Color(0.82, 0.2, 0.2)


static func de(linha: FichaUnidade.Linha) -> Color:
	if linha == FichaUnidade.Linha.ARQUEIRO:
		return ARQUEIRO
	if linha == FichaUnidade.Linha.CAVALARIA:
		return CAVALARIA
	return INFANTARIA
