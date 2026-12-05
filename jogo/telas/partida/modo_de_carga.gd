class_name ModoDeCarga
extends RefCounted
## O modo de carga da tela da partida: mantém `quantidade` inimigos em campo e mede o custo
## de cada passo, para testar desempenho (`?carga=200` no link ou `--carga=200` no PC).

## Vidas do castelo no modo de carga: a partida não pode acabar durante a medição.
const VIDAS := 1000000
## Quantos inimigos a carga cria por quadro, para a entrada não chegar toda junta.
const CRIADOS_POR_QUADRO := 25
const QUADROS_NA_MEDIA := 60

var quantidade: int

var _fichas: Array[FichaUnidade] = []
var _criados := 0
## Últimos quadros: tempo gasto em `partida.avancar` (µs) e passos que rodou.
var _tempos: Array[int] = []
var _passos: Array[int] = []


func _init(quantidade_: int) -> void:
	quantidade = quantidade_
	for id in Catalogo.INIMIGOS:
		_fichas.append(Catalogo.unidade(id))


## `?carga=200` no link (web) ou `--carga=200` nos argumentos de usuário (PC). 0 = desligado.
static func pedida() -> int:
	if OS.has_feature("web"):
		var valor = JavaScriptBridge.eval("new URLSearchParams(window.location.search).get('carga')")
		return maxi(0, int(valor)) if valor != null else 0
	for argumento in OS.get_cmdline_user_args():
		if argumento.begins_with("--carga="):
			return maxi(0, argumento.trim_prefix("--carga=").to_int())
	return 0


## Cópia da fase sem ondas e com vidas de sobra; a original não muda.
static func fase_de(original: FichaFase) -> FichaFase:
	var copia: FichaFase = original.duplicate(true)
	copia.vidas = VIDAS
	var sem_ondas: Array[FichaOnda] = []
	copia.ondas = sem_ondas
	return copia


func completar(partida: Partida) -> void:
	var rotas := partida.mapa.rotas.size()
	var criados := 0
	while partida.inimigos.size() < quantidade and criados < CRIADOS_POR_QUADRO:
		var k := _criados
		# O deslocamento k / 9 faz cada ficha passar por todas as rotas.
		partida.criar_inimigo(_fichas[k % _fichas.size()], (k + k / _fichas.size()) % rotas)
		_criados += 1
		criados += 1


## Registra o quadro e devolve o texto das medidas.
func medir(partida: Partida, microssegundos: int, passos: int) -> String:
	_tempos.append(microssegundos)
	_passos.append(passos)
	if _tempos.size() > QUADROS_NA_MEDIA:
		_tempos.pop_front()
		_passos.pop_front()
	var total_us := 0
	var total_passos := 0
	for i in _tempos.size():
		total_us += _tempos[i]
		total_passos += _passos[i]
	var ms_por_passo := total_us / 1000.0 / maxi(total_passos, 1)
	return "%d inimigos · %d qps · %.2f ms por passo" % [
		partida.inimigos.size(), roundi(Engine.get_frames_per_second()), ms_por_passo]
