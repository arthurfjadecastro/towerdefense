class_name FichaGrupoDeOnda
extends Resource
## Um grupo de inimigos iguais que entram pela mesma rota (GDD §12). Entram em blocos de até
## `FichaFase.tamanho_do_bloco`, misturados com os outros grupos da mesma rota na proporção de cada um
## (`BlocosDaOnda`, #207, decisão #240, opção C).

@export var inimigo: FichaUnidade
@export var quantidade: int
@export var rota: int
