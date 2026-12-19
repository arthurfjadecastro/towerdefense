class_name Pedra
extends RefCounted
## Uma pedra da catapulta em voo (#275). Só dados: quem muda é o sistema `Pedras`.

## Crescente a partir de 1, na ordem de lançamento.
var id: int
## De onde saiu (o ponto da torre) e onde cai (o ponto do alvo no lançamento): não acompanha o alvo.
var origem: Vector2
var destino: Vector2
## Quantos passos o voo dura e quantos já voou (o do lançamento conta).
var passos_do_voo: int
var passos_voados: int
## O dano em cada inimigo da área sai na queda: `Dano.por_golpe(ataque, defesa dele)`.
var ataque: float
## O raio da área da queda.
var area: float


## De 0 (saindo) a 1 (caindo): para a tela desenhar o arco.
func fracao_do_voo() -> float:
	return clampf(float(passos_voados) / maxf(1.0, float(passos_do_voo)), 0.0, 1.0)
