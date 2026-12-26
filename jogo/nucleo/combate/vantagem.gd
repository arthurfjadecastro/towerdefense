class_name Vantagem
extends RefCounted
## A vantagem entre tropas (pedido do John em 23 e 26/12/2026; GDD §7.5): infantaria vence cavalaria, cavalaria vence
## arqueiro e arqueiro vence infantaria. Vale para os dois lados. Herói, chefe e torre ficam de fora. Os números são
## da fase, e vêm de `dados/balanceamento.tres`.

const _VENCE := {
	FichaUnidade.Linha.INFANTARIA: FichaUnidade.Linha.CAVALARIA,
	FichaUnidade.Linha.CAVALARIA: FichaUnidade.Linha.ARQUEIRO,
	FichaUnidade.Linha.ARQUEIRO: FichaUnidade.Linha.INFANTARIA,
}


## A linha que a `linha` vence.
static func vence(linha: FichaUnidade.Linha) -> FichaUnidade.Linha:
	return _VENCE[linha]


## A linha que vence a `linha`.
static func perde_de(linha: FichaUnidade.Linha) -> FichaUnidade.Linha:
	return _VENCE.find_key(linha)


## Quanto vale o golpe ou a flecha de `quem_bate` em `quem_apanha` (1: o de sempre). Multiplica o ataque, antes da defesa.
static func no_dano(fase: FichaFase, quem_bate: FichaUnidade, quem_apanha: FichaUnidade) -> float:
	if quem_bate.linha == quem_apanha.linha or _de_fora(quem_bate) or _de_fora(quem_apanha):
		return 1.0
	return fase.dano_com_vantagem if _VENCE[quem_bate.linha] == quem_apanha.linha else fase.dano_com_desvantagem


static func _de_fora(ficha: FichaUnidade) -> bool:
	return ficha.heroi or ficha.chefe
