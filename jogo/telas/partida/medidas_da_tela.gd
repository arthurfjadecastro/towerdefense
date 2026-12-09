class_name MedidasDaTela
extends RefCounted
## O que só a tela sabe medir, porque é relógio de parede (spec §11; P0-08): quantas vezes e por
## quanto tempo houve pausa tática e pausa de menu, e por quanto tempo a partida correu em 2x. Soma
## o `delta` real do quadro conforme o estado do relógio. Nada conta com a partida encerrada.
##
## Também mede os quadros (T11, #169): só os da partida em curso, sem pausa e depois que a primeira
## onda começou (a preparação tem pouco na tela e a montagem da fase tem um quadro pesado: os dois
## distorceriam a medida), separados em 1x e 2x. Guarda só somas e contagens, nunca uma lista por
## quadro. Quadro acima de `QUADRO_MAXIMO` é uma travada do jogo rodando: fica fora da média e do
## pior quadro e só é contada em `travadas`. (Sair da aba abre o menu de pausa; esse quadro nem conta.)

var pausas_taticas := 0
var segundos_em_pausa_tatica := 0.0
var pausas_de_menu := 0
var segundos_em_pausa_de_menu := 0.0
var segundos_em_2x := 0.0
## Índice 0 é 1x, índice 1 é 2x.
var quadros: Array[int] = [0, 0]
var segundos_dos_quadros: Array[float] = [0.0, 0.0]
var pior_quadro: Array[float] = [0.0, 0.0]
var quadros_lentos: Array[int] = [0, 0]
var travadas := 0

const QUADRO_MAXIMO := 1.0
## Abaixo de 30 quadros por segundo.
const QUADRO_LENTO := 0.0334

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
			var v := 1 if relogio.velocidade == 2 else 0
			if v == 1:
				segundos_em_2x += delta
			if not partida.ondas.ja_comecou():
				return
			if delta > QUADRO_MAXIMO:
				travadas += 1
				return
			quadros[v] += 1
			segundos_dos_quadros[v] += delta
			pior_quadro[v] = maxf(pior_quadro[v], delta)
			if delta > QUADRO_LENTO:
				quadros_lentos[v] += 1


## `58 (pior quadro 41 ms; 12 lentos de 20431)`, ou `sem medida`. Só monta texto quando pedido.
func texto_dos_quadros(velocidade: int) -> String:
	var v := 1 if velocidade == 2 else 0
	if quadros[v] == 0 or segundos_dos_quadros[v] <= 0.0:
		return "sem medida"
	# O menos 1e-6 evita que 20,000000000000004 ms vire 21 no arredondamento para cima.
	return "%d (pior quadro %d ms; %d lentos de %d)" % [roundi(quadros[v] / segundos_dos_quadros[v]),
			ceili(pior_quadro[v] * 1000.0 - 0.000001), quadros_lentos[v], quadros[v]]
