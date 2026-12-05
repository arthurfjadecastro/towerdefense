class_name Ondas
extends RefCounted
## As ondas de uma fase (GDD §3, item 3, §3.1 e §12). Guarda quais já começaram, a contagem
## da espera e a fila de entradas marcadas por passo. Tempo sempre em passos.

## Quantas ondas já começaram.
var iniciadas := 0

var _fichas: Array[FichaOnda]
var _espera: int
var _inicio_da_ultima := 0
## Entradas ainda por vir: { "passo", "onda", "grupo", "k", "ficha", "rota" }.
var _fila: Array[Dictionary] = []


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
			_fila.append({
				"passo": passo + Relogio.passos_de(grupo.atraso + k * grupo.espacamento),
				"onda": numero,
				"grupo": g,
				"k": k,
				"ficha": grupo.inimigo,
				"rota": grupo.rota,
			})
	iniciadas = numero
	_inicio_da_ultima = passo


## Tira da fila e devolve as entradas devidas até este passo, na ordem: passo, onda, grupo, k.
## Cada uma é { "ficha": FichaUnidade, "rota": int, "onda": int }.
func entradas_de(passo: int) -> Array[Dictionary]:
	var devidas: Array[Dictionary] = []
	var restantes: Array[Dictionary] = []
	for entrada in _fila:
		if entrada["passo"] <= passo:
			devidas.append(entrada)
		else:
			restantes.append(entrada)
	_fila = restantes
	devidas.sort_custom(_vem_antes)
	var saida: Array[Dictionary] = []
	for entrada in devidas:
		saida.append({ "ficha": entrada["ficha"], "rota": entrada["rota"], "onda": entrada["onda"] })
	return saida


## Todas as ondas começaram e já entrou o último inimigo.
func entrada_encerrada() -> bool:
	return not ha_proxima() and _fila.is_empty()


# Ordem total (sem empates), porque o sort do Godot não é estável.
static func _vem_antes(a: Dictionary, b: Dictionary) -> bool:
	for chave in ["passo", "onda", "grupo", "k"]:
		if a[chave] != b[chave]:
			return a[chave] < b[chave]
	return false
