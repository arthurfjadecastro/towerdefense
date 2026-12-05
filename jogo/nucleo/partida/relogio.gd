class_name Relogio
extends RefCounted
## Relógio da partida (GDD §3.2 e §17). Converte o tempo real de cada quadro em passos
## fixos e guarda pausa e velocidade. Não muda nenhuma regra: só diz quantos passos rodar.
## O tempo real vem de fora (a tela); aqui não há relógio de parede.

enum Pausa { NENHUMA, TATICA, MENU }

const PASSOS_POR_SEGUNDO := 20
const DURACAO_DO_PASSO := 1.0 / PASSOS_POR_SEGUNDO
## Teto por quadro em 1x (em 2x vale o dobro, para um quadro lento não anular o 2x, GDD §3.2):
## quando a aba volta do fundo o quadro vem enorme, e a partida não pode disparar para
## recuperar. O que passa do teto é descartado.
const MAXIMO_DE_PASSOS_POR_QUADRO := 8
## Folga, em fração de passo, para a soma de quadros não perder um passo por erro de conta.
const FOLGA := 0.000001

## Passos de partida já rodados. Quem roda o passo chama `contar_passo`.
var passo := 0
var velocidade := 1
var pausa := Pausa.NENHUMA

var _sobra := 0.0
var _antes_do_menu := Pausa.NENHUMA


## Quantos passos de tempo de partida cabem em tantos segundos (75 s = 1500 passos).
static func passos_de(segundos: float) -> int:
	return roundi(segundos * PASSOS_POR_SEGUNDO)


## Recebe o tempo real do quadro e devolve quantos passos rodar agora.
func consumir(delta_real: float) -> int:
	if pausa != Pausa.NENHUMA or delta_real <= 0.0:
		return 0
	_sobra += delta_real * velocidade
	var passos := floori(_sobra / DURACAO_DO_PASSO + FOLGA)
	var teto := MAXIMO_DE_PASSOS_POR_QUADRO * velocidade
	if passos > teto:
		_sobra = 0.0
		return teto
	_sobra = maxf(0.0, _sobra - passos * DURACAO_DO_PASSO)
	return passos


## Quanto do próximo passo já passou, de 0 até quase 1. A tela usa para suavizar o desenho
## entre dois passos; não muda regra nenhuma.
func fracao_do_passo() -> float:
	return _sobra / DURACAO_DO_PASSO


func contar_passo() -> void:
	passo += 1


## Tempo de partida, em segundos.
func segundos() -> float:
	return passo * DURACAO_DO_PASSO


## Em pausa nenhum comando de jogo é aceito (D6).
func aceita_comandos() -> bool:
	return pausa == Pausa.NENHUMA


func definir_velocidade(nova: int) -> bool:
	if nova != 1 and nova != 2:
		return false
	velocidade = nova
	return true


## Com o menu aberto, a pausa tática não troca nada: o menu cobre o mapa.
func pausar_tatica() -> void:
	if pausa == Pausa.NENHUMA:
		pausa = Pausa.TATICA


func pausar_menu() -> void:
	if pausa != Pausa.MENU:
		_antes_do_menu = pausa
		pausa = Pausa.MENU


## Fechar o menu devolve o que havia antes dele (a pausa tática, se era o caso).
func retomar() -> void:
	if pausa == Pausa.MENU:
		pausa = _antes_do_menu
		_antes_do_menu = Pausa.NENHUMA
	else:
		pausa = Pausa.NENHUMA
