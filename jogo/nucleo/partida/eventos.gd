class_name Eventos
extends RefCounted
## A lista de eventos da partida, para a tela contar. Quem emite não precisa conhecer a
## `Partida`: recebe esta lista e emite nela.

var _relogio: Relogio
var _lista: Array[Evento] = []


func _init(relogio: Relogio) -> void:
	_relogio = relogio


## O passo do evento é o do relógio no momento.
func emitir(tipo: Evento.Tipo, inimigo: int = 0, rota: int = -1, valor: int = 0, tropa: int = 0) -> void:
	var evento := Evento.new()
	evento.tipo = tipo
	evento.passo = _relogio.passo
	evento.inimigo = inimigo
	evento.rota = rota
	evento.valor = valor
	evento.tropa = tropa
	_lista.append(evento)


## Devolve os eventos acumulados desde a última chamada e esvazia a lista.
func recolher() -> Array[Evento]:
	var recolhidos := _lista
	_lista = []
	return recolhidos
