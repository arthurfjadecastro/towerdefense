class_name FichaTorre
extends Resource
## Contrato de dados da torre (GDD §9): preço de construir e os níveis, na ordem.

@export var id: StringName
@export var nome: String
@export var custo_ouro: int
@export var niveis: Array[FichaNivelTorre]
## Unidades de mapa por segundo; a flecha acompanha o alvo até o impacto (GDD §11.7).
@export var velocidade_da_flecha: float
## Segundos entre as flechas de um mesmo disparo (GDD §9: várias flechas em sequência).
@export var pausa_entre_flechas: float
