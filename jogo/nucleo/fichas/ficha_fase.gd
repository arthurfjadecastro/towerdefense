class_name FichaFase
extends Resource
## Contrato de dados da fase (GDD §10 e §11.1). Os campos do mapa e as ondas.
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
## Vidas do castelo no começo da fase (GDD §3.4).
@export var vidas: int
## Menor número de vidas que ainda vale 3 estrelas, e 2 estrelas; abaixo disso, 1.
@export var estrelas_3_a_partir_de: int
@export var estrelas_2_a_partir_de: int
## As ondas, na ordem em que começam.
@export var ondas: Array[FichaOnda]
## Segundos entre o início de uma onda e o início da seguinte (D4).
@export var espera_entre_ondas: float
