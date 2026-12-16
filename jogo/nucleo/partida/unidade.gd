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
## Contra-ataque (#280; GDD v0.11, §11.4): id do arqueiro inimigo que esta unidade persegue, pela rota,
## depois de ser atingida por ele de longe; 0 = nenhum. A tropa fica parada no ponto de defesa: só ela sai
## do bloco, e o lugar dela fica guardado (`Tropas.lugares`). Acaba quando o arqueiro não vale mais
## (morto, fora de campo, fora do caminho ou além do fim da rota; vira `voltando`) e com qualquer ordem
## do jogador à tropa (`Combate.soltar_tropa`).
var contra_ataque := 0
## Acabou a perseguição: ela volta ao lugar dela no bloco pela rota, sem cortar curva. Com alvo vivo (o
## revide) ela vai ao alvo e a volta fica pendente. Apaga só ao chegar ao lugar, ao sair de novo em
## contra-ataque e com ordem do jogador (`Combate.soltar_tropa`); com o ponto de defesa no castelo, o
## reagrupamento a apaga.
var voltando := false
