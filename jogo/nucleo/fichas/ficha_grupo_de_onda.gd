class_name FichaGrupoDeOnda
extends Resource
## Um grupo de inimigos iguais que entram pela mesma rota, um atrás do outro (GDD §12).

@export var inimigo: FichaUnidade
@export var quantidade: int
@export var rota: int
## Segundos entre o início da onda e a entrada do primeiro do grupo.
@export var atraso: float
## Segundos entre um inimigo do grupo e o seguinte.
@export var espacamento: float
