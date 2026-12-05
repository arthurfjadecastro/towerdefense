class_name Ondas
extends RefCounted
## As ondas de uma fase (GDD §3, item 3, §3.1 e §12). Guarda quais já começaram, a contagem
## da espera e a fila de entradas marcadas por passo. Tempo sempre em passos.

## Quantas ondas já começaram.
var iniciadas := 0

var _fichas: Array[FichaOnda]
var _espera: int
var _inicio_da_ultima := 0
var _inicio_da_primeira := -1
var _fila: Array[EntradaDeOnda] = []


func _init(fichas: Array[FichaOnda], espera_em_passos: int) -> void:
	_fichas = fichas
	_espera = espera_em_passos


func total() -> int:
	return _fichas.size()


func ja_comecou() -> bool:
	return iniciadas > 0


func ha_proxima() -> bool:
	return iniciadas < _fichas.size()


## A próxima onda a começar, ou nulo.
func proxima() -> FichaOnda:
	if not ha_proxima():
		return null
	return _fichas[iniciadas]


## Passo em que a primeira onda começou; -1 antes dela.
func inicio_da_primeira() -> int:
	return _inicio_da_primeira


## Passos até a próxima onda começar sozinha. -1 antes da primeira (que só começa por
## comando) e quando não há próxima.
func passos_para_a_proxima(passo: int) -> int:
	if not ja_comecou() or not ha_proxima():
		return -1
	return maxi(0, _inicio_da_ultima + _espera - passo)


## Começa a próxima onda neste passo e marca as entradas dela.
func iniciar_proxima(passo: int) -> void:
	if not ha_proxima():
		return
	var numero := iniciadas + 1
	var onda := _fichas[iniciadas]
	for g in onda.grupos.size():
		var grupo := onda.grupos[g]
		for k in grupo.quantidade:
			var entrada := EntradaDeOnda.new()
			entrada.passo = passo + Relogio.passos_de(grupo.atraso + k * grupo.espacamento)
			entrada.onda = numero
			entrada.grupo = g
			entrada.k = k
			entrada.ficha = grupo.inimigo
			entrada.rota = grupo.rota
			_fila.append(entrada)
	iniciadas = numero
	_inicio_da_ultima = passo
	if numero == 1:
		_inicio_da_primeira = passo


## Tira da fila e devolve as entradas devidas até este passo, na ordem: passo, onda, grupo, k.
func entradas_de(passo: int) -> Array[EntradaDeOnda]:
	var devidas: Array[EntradaDeOnda] = []
	var restantes: Array[EntradaDeOnda] = []
	for entrada in _fila:
		if entrada.passo <= passo:
			devidas.append(entrada)
		else:
			restantes.append(entrada)
	_fila = restantes
	devidas.sort_custom(func(a: EntradaDeOnda, b: EntradaDeOnda) -> bool: return a.vem_antes_de(b))
	return devidas


## Todas as ondas começaram e já entrou o último inimigo.
func entrada_encerrada() -> bool:
	return not ha_proxima() and _fila.is_empty()
