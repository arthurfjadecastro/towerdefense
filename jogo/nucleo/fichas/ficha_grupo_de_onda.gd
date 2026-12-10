class_name FichaGrupoDeOnda
extends Resource
## Um grupo de inimigos iguais que entram pela mesma rota (GDD §12). Entram em blocos de até
## `FichaFase.tamanho_do_bloco`, depois dos grupos que vêm antes dele na lista da onda pela mesma rota
## (`BlocosDaOnda`, #207).

@export var inimigo: FichaUnidade
@export var quantidade: int
@export var rota: int
