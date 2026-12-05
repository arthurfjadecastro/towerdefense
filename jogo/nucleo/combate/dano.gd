class_name Dano
extends RefCounted
## Fórmula de dano do GDD §11.6. Conta em ponto flutuante; arredondar é só na exibição.

const DANO_MINIMO := 1.0
## Folga para a divisão exata não virar um golpe a mais por erro de ponto flutuante.
const FOLGA := 0.000000001


## Dano de um golpe: ataque × 100 ÷ (100 + defesa), nunca abaixo de 1.
static func por_golpe(ataque: float, defesa: float) -> float:
	return maxf(DANO_MINIMO, ataque * 100.0 / (100.0 + defesa))


## Quantos ataques zeram a vida, com o dano de cada ataque já calculado.
static func golpes_para_matar(vida: float, dano_por_ataque: float) -> int:
	return maxi(1, ceili(vida / dano_por_ataque - FOLGA))
