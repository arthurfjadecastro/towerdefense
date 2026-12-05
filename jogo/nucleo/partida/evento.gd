class_name Evento
extends RefCounted
## Coisa que aconteceu na partida, para a tela contar. A tela só lê; nada aqui muda a regra.

enum Tipo { INIMIGO_ENTROU, INIMIGO_CHEGOU, FIM_DE_FASE }

var tipo: Tipo
## Passo da partida em que aconteceu.
var passo: int
## Id do inimigo, ou 0.
var inimigo: int
## Índice da rota, ou -1.
var rota: int = -1
## INIMIGO_CHEGOU: vidas tiradas. FIM_DE_FASE: estado final (`Partida.Estado`).
var valor: int
