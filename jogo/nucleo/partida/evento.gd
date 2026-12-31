class_name Evento
extends RefCounted
## Coisa que aconteceu na partida, para a tela contar. A tela só lê; nada aqui muda a regra.

enum Tipo { INIMIGO_ENTROU, INIMIGO_CHEGOU, FIM_DE_FASE, ONDA_COMECOU, ONDA_ANTECIPADA, INIMIGO_MORREU, TROPA_CRIADA, TROPA_CHEGOU, UNIDADE_MORREU, TROPA_ELIMINADA, TORRE_CONSTRUIDA, TORRE_EVOLUIDA, UNIDADE_ATINGIDA_DE_LONGE, TROPA_JUNTADA, ERA_EM_OBRA, ERA_SUBIU, TROPA_EVOLUIDA, HEROI_CAIU, HEROI_VOLTOU, CHEFE_EM_FURIA }

var tipo: Tipo
## Passo da partida em que aconteceu.
var passo: int
## Id do inimigo, ou 0.
var inimigo: int
## Índice da rota, ou -1.
var rota: int = -1
## INIMIGO_CHEGOU: vidas tiradas. FIM_DE_FASE: estado final (`Partida.Estado`).
## ONDA_COMECOU: número da onda, a partir de 1. ONDA_ANTECIPADA: passos pulados.
## INIMIGO_MORREU: Comida recebida. TROPA_CRIADA, TROPA_CHEGOU e TROPA_ELIMINADA: id da tropa
## (inimigo = 0, rota = -1). UNIDADE_MORREU: id da unidade (inimigo = 0, rota = -1).
## TORRE_CONSTRUIDA e TORRE_EVOLUIDA: índice do ponto de torre (inimigo = 0, rota = -1).
## TROPA_EVOLUIDA (#273): a linha evoluída (`FichaUnidade.Linha`).
## HEROI_CAIU e HEROI_VOLTOU (#277): id da tropa do herói que saiu de campo, ou da que voltou.
## ERA_EM_OBRA e ERA_SUBIU (#272): a era da obra que começou, ou a que passou a valer (a partir de 1).
## UNIDADE_ATINGIDA_DE_LONGE: id da unidade que levou a flecha do arqueiro inimigo; `inimigo` é o
## atirador (0 se já não existe) e `rota` a rota dele; `tropa` é a tropa da unidade, guardada aqui
## porque a unidade pode já ter morrido quando a tela lê o evento.
var valor: int
## UNIDADE_ATINGIDA_DE_LONGE: id da tropa da unidade atingida; TROPA_JUNTADA (#264): id da tropa que
## saiu de campo, com `valor` o id da que ficou com as unidades dela; 0 nos outros.
var tropa: int
