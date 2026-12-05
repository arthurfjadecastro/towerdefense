class_name Torre
extends RefCounted
## Uma torre construída (GDD §9). Só dados: quem muda é o sistema `Torres`.

## Crescente a partir de 1, na ordem de construção.
var id: int
## Índice em `Mapa.pontos_de_torre`.
var ponto: int
var pos: Vector2
## Índice em `FichaTorre.niveis`: 0 = base, 1 e 2 = evoluções.
var nivel: int
## Id do inimigo travado; 0 = nenhum.
var alvo: int
## Ids dos inimigos dentro do raio, na ordem em que entraram.
var na_mira: Array[int] = []
