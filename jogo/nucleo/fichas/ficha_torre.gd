class_name FichaTorre
extends Resource
## Contrato de dados de um tipo de torre (GDD §9): preço de construir e os níveis, na ordem. A torre de
## flechas lança flechas que acompanham o alvo; a catapulta (#275), pedras que caem no ponto onde o alvo
## estava no lançamento e acertam todos os inimigos da área (`FichaNivelTorre.area`).

@export var id: StringName
@export var nome: String
@export var custo_ouro: int
@export var niveis: Array[FichaNivelTorre]
## Na escolha do ponto vazio (pedido do John em 20/12/2026): o tipo numa faixa curta ("ALVO ÚNICO ·
## LONGE"), para que serve em uma frase e a arte da carta (o nível 1). Vazios: a carta fica sem eles.
@export var etiqueta: String
@export var proposito: String
@export var arte_da_carta: Texture2D
## Segundos de voo da pedra, do lançamento até a queda. 0 = a torre lança flechas, não pedras.
@export var segundos_de_voo: float
## Unidades de mapa por segundo; a flecha acompanha o alvo até o impacto (GDD §11.7).
@export var velocidade_da_flecha: float
## Segundos entre as flechas (ou pedras) de um mesmo disparo (GDD §9: várias flechas em sequência).
@export var pausa_entre_flechas: float


## Se lança pedras em área (a catapulta) em vez de flechas.
func lanca_pedras() -> bool:
	return segundos_de_voo > 0.0
