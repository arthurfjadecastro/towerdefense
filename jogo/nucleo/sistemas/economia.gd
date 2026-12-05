class_name Economia
extends RefCounted
## Comida e Ouro da partida (GDD §4). Sempre inteiros e nunca negativos; só esta classe soma e subtrai.

## Folga para 10,5 não virar 10 por erro de conta do ponto flutuante.
const FOLGA_DO_ARREDONDAMENTO := 0.000000001

var comida: int
var ouro: int


func _init(comida_inicial: int, ouro_inicial: int) -> void:
	comida = comida_inicial
	ouro = ouro_inicial


func receber_comida(quantia: int) -> void:
	if quantia > 0:
		comida += quantia


func receber_ouro(quantia: int) -> void:
	if quantia > 0:
		ouro += quantia


## Falso, sem mudar nada, se não há saldo ou se a quantia é negativa.
func pagar_comida(quantia: int) -> bool:
	if quantia < 0 or quantia > comida:
		return false
	comida -= quantia
	return true


func pagar_ouro(quantia: int) -> bool:
	if quantia < 0 or quantia > ouro:
		return false
	ouro -= quantia
	return true


## Fração de uma quantia, arredondada para o inteiro mais próximo, meio para cima.
static func parte_de(quantia: int, fracao: float) -> int:
	return floori(quantia * fracao + 0.5 + FOLGA_DO_ARREDONDAMENTO)
