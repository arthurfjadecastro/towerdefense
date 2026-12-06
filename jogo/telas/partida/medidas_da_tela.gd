class_name MedidasDaTela
extends RefCounted
## O que só a tela sabe medir, porque é relógio de parede (spec §11; P0-08): quantas vezes e por
## quanto tempo houve pausa tática e pausa de menu, e por quanto tempo a partida correu em 2x. Soma
## o `delta` real do quadro conforme o estado do relógio. Nada conta com a partida encerrada.

var pausas_taticas := 0
var segundos_em_pausa_tatica := 0.0
var pausas_de_menu := 0
var segundos_em_pausa_de_menu := 0.0
var segundos_em_2x := 0.0
## As vidas perdidas por rota, que o `AvisosDoCombate` conta; a tela entrega o mesmo vetor.
var vidas_perdidas_por_rota: Array[int] = []

var _pausa_anterior := Relogio.Pausa.NENHUMA


func medir(partida: Partida, delta: float) -> void:
	if not partida.em_curso():
		return
	var relogio := partida.relogio
	var pausa := relogio.pausa
	# Fechar o menu de volta para a pausa tática não é uma pausa tática nova.
	if pausa == Relogio.Pausa.TATICA and _pausa_anterior == Relogio.Pausa.NENHUMA:
		pausas_taticas += 1
	elif pausa == Relogio.Pausa.MENU and _pausa_anterior != Relogio.Pausa.MENU:
		pausas_de_menu += 1
	_pausa_anterior = pausa
	if delta <= 0.0:
		return
	match pausa:
		Relogio.Pausa.TATICA:
			segundos_em_pausa_tatica += delta
		Relogio.Pausa.MENU:
			segundos_em_pausa_de_menu += delta
		_:
			if relogio.velocidade == 2:
				segundos_em_2x += delta
