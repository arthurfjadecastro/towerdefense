class_name Unidade
extends RefCounted
## Um combatente do jogador.

## Crescente a partir de 1, na ordem de criação, entre todas as tropas.
var id: int
var ficha: FichaUnidade
## Começa em `ficha.vida`.
var vida: float
## Id da tropa a que pertence.
var tropa: int
## Onde a unidade está no mapa. Nasce no seu lugar do bloco.
var pos: Vector2
## Id do inimigo que ela bloqueia e ataca; 0 = nenhum.
var alvo: int
## Arqueiro: id do inimigo em que ele atira neste passo; 0 = nenhum. Decidida na etapa de
## bloqueios e apagada no disparo.
var mira: int
## Passos até poder golpear de novo; 0 = pode.
var espera: int
## Linha do inimigo que deu o último dano nela; -1 = nenhum. É por ela que a perda é contada.
var linha_do_ultimo_dano := -1
## Arqueiro de tropa em marcha com inimigo no raio neste passo: não anda, atira (pedido do John,
## 12/12/2026, #264). Decidido a cada passo pelos `Arqueiros`.
var atirando_parado := false
