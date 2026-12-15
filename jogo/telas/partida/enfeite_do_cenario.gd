class_name EnfeiteDoCenario
extends Resource
## Um enfeite do cenário pintado (#255): uma arte em pé no chão, virada para a câmera como o castelo
## (`PecaDeArte.configurar`), só de enfeite (não é tocável nem tem regra). Mora na lista `enfeites` do
## `CenarioPintado`. Um enfeite só entra se não cobrir, na tela, as tropas que esperam no portão, as
## rotas, os pontos de torre (com a torre) nem o castelo (o teste de `test_castelo_no_mapa.gd`).

## O nome do nó (por ele os testes acham o enfeite).
@export var nome: StringName
@export var textura: Texture2D
## Onde a base fica no chão: x e z do mundo.
@export var posicao: Vector2
## A linha da arte que pisa no chão, contando de cima a partir de 0 (as de baixo ficam sob o chão).
@export var linha_da_base: int
## O tamanho de um pixel da arte, em u.
@export var tamanho_do_pixel: float
## Desenhado espelhado na horizontal.
@export var espelhado: bool


## O `offset` do sprite (sem centralizar): a linha da base no chão, no meio da arte.
func deslocamento() -> Vector2:
	return Vector2(-textura.get_width() / 2.0, -(textura.get_height() - 1 - linha_da_base))
