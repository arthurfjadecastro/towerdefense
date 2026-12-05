class_name Inimigo
extends RefCounted
## Um inimigo vivo na partida. Só dados: quem muda é a `Partida`.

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
## Passos até poder golpear de novo; 0 = pode.
var espera: int
## De quem veio o último dano, na posição das listas por fonte do `Registro`; -1 = de ninguém.
## É por ela que a morte é contada.
var fonte_do_ultimo_dano := -1
