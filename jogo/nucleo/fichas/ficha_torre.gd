class_name FichaTorre
extends Resource
## Contrato de dados da torre (GDD §9): preço de construir e os níveis, na ordem.

@export var id: StringName
@export var nome: String
@export var custo_ouro: int
@export var niveis: Array[FichaNivelTorre]
