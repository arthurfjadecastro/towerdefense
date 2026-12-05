class_name FichaFase
extends Resource
## Contrato de dados da fase (GDD §10 e §11.1). Por enquanto só os campos do mapa.
## Coordenadas em unidades de mapa (u): x cresce para a direita, y na direção do castelo.

@export var id: StringName
@export var nome: String
@export var rotas: Array[PackedVector2Array]
@export var portao: Vector2
@export var raio_do_castelo: float
@export var pontos_de_torre: PackedVector2Array
## Só para a tela e para as fileiras.
@export var largura_da_rota: float
## Área do mapa, para a tela enquadrar.
@export var limites: Rect2
## u por segundo de quem tem velocidade 1,0.
@export var velocidade_base: float
