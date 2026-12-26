class_name Economia
extends RefCounted
## Comida e Ouro da partida (GDD §4). Sempre inteiros e nunca negativos; só esta classe soma e subtrai.

## Folga para 10,5 não virar 10 por erro de conta do ponto flutuante.
const FOLGA_DO_ARREDONDAMENTO := 0.000000001

var comida: int
var ouro: int
## Favor (#277): paga a volta do herói. Começa em `FichaFase.favor_inicial` (a `Partida` dá).
var favor: int

var _registro: Registro


## Com `registro`, cada recebimento por fonte também é contado nele.
func _init(comida_inicial: int, ouro_inicial: int, registro: Registro = null) -> void:
	comida = comida_inicial
	ouro = ouro_inicial
	_registro = registro


func receber_comida(quantia: int) -> void:
	if quantia > 0:
		comida += quantia


func receber_ouro(quantia: int) -> void:
	if quantia > 0:
		ouro += quantia


## Renda por tempo (GDD §4.2): entra ao fim de cada segundo de partida, contado em passos
## desde a primeira onda. Em 2x rende o dobro por segundo real, o mesmo por tempo de partida.
func renda_do_passo(passos_desde_a_primeira_onda: int, de_comida: int, de_ouro: int, de_favor: int = 0) -> void:
	if passos_desde_a_primeira_onda <= 0:
		return
	if passos_desde_a_primeira_onda % Relogio.PASSOS_POR_SEGUNDO != 0:
		return
	receber_renda(de_comida, de_ouro, de_favor)


## A renda por tempo no passo `passo` da partida (o que está rodando, a partir de 0), contada
## desde o passo em que a primeira onda começou (`inicio_da_primeira_onda`; -1 = ainda não).
func renda_da_partida(passo: int, inicio_da_primeira_onda: int, de_comida: int, de_ouro: int, de_favor: int = 0) -> void:
	if inicio_da_primeira_onda < 0:
		return
	renda_do_passo(passo + 1 - inicio_da_primeira_onda, de_comida, de_ouro, de_favor)


func receber_renda(de_comida: int, de_ouro: int, de_favor: int = 0) -> void:
	de_comida = maxi(0, de_comida)
	de_ouro = maxi(0, de_ouro)
	de_favor = maxi(0, de_favor)
	receber_comida(de_comida)
	receber_ouro(de_ouro)
	favor += de_favor
	if _registro != null:
		_registro.registrar_renda_por_tempo(de_comida, de_ouro, de_favor)


func receber_abate(de_comida: int, de_ouro: int) -> void:
	de_comida = maxi(0, de_comida)
	de_ouro = maxi(0, de_ouro)
	receber_comida(de_comida)
	receber_ouro(de_ouro)
	if _registro != null:
		_registro.registrar_abate(de_comida, de_ouro)


func receber_antecipacao(premio: Premio) -> void:
	receber_comida(premio.comida)
	receber_ouro(premio.ouro)
	if _registro != null:
		_registro.registrar_premio_de_antecipacao(maxi(0, premio.comida), maxi(0, premio.ouro))


## Retorno por unidade morta (GDD §4.4): entra na hora.
func receber_retorno(de_comida: int) -> void:
	de_comida = maxi(0, de_comida)
	receber_comida(de_comida)
	if _registro != null:
		_registro.registrar_retorno(de_comida)


## Falso, sem mudar nada, se não há saldo ou se a quantia é negativa.
func pagar_comida(quantia: int) -> bool:
	if not pode_pagar_comida(quantia):
		return false
	comida -= quantia
	return true


func pagar_ouro(quantia: int) -> bool:
	if not pode_pagar_ouro(quantia):
		return false
	ouro -= quantia
	return true


func pagar_favor(quantia: int) -> bool:
	if not pode_pagar_favor(quantia):
		return false
	favor -= quantia
	return true


func pode_pagar_favor(quantia: int) -> bool:
	return quantia >= 0 and quantia <= favor


## O que `pagar_comida` aceita: quantia não negativa que o saldo cobre (a compra de tropas confere
## por aqui antes de pagar).
func pode_pagar_comida(quantia: int) -> bool:
	return quantia >= 0 and quantia <= comida


## O que `pagar_ouro` aceita: quantia não negativa que o saldo cobre. Quem confere antes de pagar
## (as recusas das torres) usa isto, para a consulta e o pagamento não divergirem.
func pode_pagar_ouro(quantia: int) -> bool:
	return quantia >= 0 and quantia <= ouro


## Fração de uma quantia, arredondada para o inteiro mais próximo, meio para cima.
## Nunca devolve negativo.
static func parte_de(quantia: int, fracao: float) -> int:
	return maxi(0, floori(quantia * fracao + 0.5 + FOLGA_DO_ARREDONDAMENTO))
