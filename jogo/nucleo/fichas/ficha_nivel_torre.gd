class_name FichaNivelTorre
extends Resource
## Um nível da torre: a base (custo 0) ou uma evolução.

## Ouro para chegar a este nível a partir do anterior. A base custa 0 aqui:
## o preço de construir fica em FichaTorre.custo_ouro.
@export var custo_ouro: int
## Na catapulta, o dano da pedra em cada inimigo da área.
@export var ataque_por_flecha: float
## Na catapulta, as pedras de cada disparo.
@export var flechas_por_disparo: int = 1
## Segundos entre dois disparos.
@export var intervalo: float = 1.0
## Raio em unidades de mapa.
@export var raio: float
## Só na catapulta: o raio da área da queda da pedra, em unidades de mapa (0 = flecha, sem área).
@export var area: float
## Só na catapulta: quem está mais perto do que isto da torre não entra na mira (0 = nenhum).
@export var raio_interno: float
## Era do castelo exigida para comprar este nível (0 = nenhuma). As eras entram no Marco 2.
@export var era_exigida: int
