class_name Projetil
extends RefCounted
## Um projétil em voo (GDD §11.7). Só dados: quem muda é o sistema `Projeteis`.

## Crescente a partir de 1, na ordem de lançamento.
var id: int
var pos: Vector2
## Id do inimigo que ele acompanha.
var alvo: int
## O dano sai na chegada: `Dano.por_golpe(ataque, defesa do alvo)`.
var ataque: float
var fonte: Fonte.Tipo
## Unidades de mapa por segundo.
var velocidade: float
