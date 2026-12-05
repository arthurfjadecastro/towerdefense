class_name Inimigo
extends RefCounted
## Um inimigo vivo na partida. Só dados: quem muda são os sistemas (`Inimigos`, `Combate` e
## `Castelo`).

## Crescente a partir de 1, na ordem de criação.
var id: int
var ficha: FichaUnidade
var rota: int
## Distância percorrida na rota.
var s: float
var vida: float
## 0 = fora de onda.
var onda: int
## Id da unidade que o bloqueia; 0 = livre.
var bloqueador: int
## Verdadeiro enquanto está fora do caminho (decisão #64): indo até a presa, lutando ou voltando
## ao ponto do caminho em `s`, de onde saiu. O `s` não muda enquanto isso.
var fora_da_rota := false
## Onde ele está quando fora do caminho.
var pos: Vector2
## Id da unidade do jogador que ele ataca sem estar bloqueado; 0 = nenhuma.
var presa: int
## Passos até poder golpear de novo; 0 = pode.
var espera: int
## De quem veio o último dano. É por ela que a morte é contada.
var fonte_do_ultimo_dano := Fonte.Tipo.NENHUMA
