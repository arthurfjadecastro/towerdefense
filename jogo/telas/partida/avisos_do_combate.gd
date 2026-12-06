class_name AvisosDoCombate
extends RefCounted
## O que a tela avisa do combate (T7, #117; hipóteses H-02 e H-06). Recebe os eventos do núcleo e
## guarda só o que ainda está valendo: tropas sob flechas de longe (GDD §11.4: "cabe ao jogador
## mover a tropa até o atirador"), a vida que acabou de cair e por qual rota (GDD §3.4). Não tem
## nó: quem desenha é o `DesenhoDosAvisos`, o `DesenhoDeTropas` e a `BarraDoTopo`.
##
## Os tempos contam em tempo real (o `delta` do quadro, que a tela só entrega fora da pausa): duram
## o mesmo em 1x e em 2x. Vários passos num quadro chegam juntos em `receber`, e nenhum se perde.

const DURACAO_DAS_FLECHAS := 2.0
const DURACAO_DAS_VIDAS := 1.0
const DURACAO_DO_MARCADOR := 1.5
## Folga para somas de quadros pequenos não deixarem um aviso vivo por erro de conta.
const MEIO_CICLO_DO_PISCAR := 0.25
const FOLGA := 0.000001
const LETRAS_DAS_ROTAS := "ABCDEFGH"

## Por tropa sob flechas, no mesmo índice: o id dela, o tempo que falta e o id do último atirador
## que se sabe vivo (0 = nenhum).
var _tropas: Array[int] = []
var _faltam_as_flechas: Array[float] = []
var _atiradores: Array[int] = []
var _falta_as_vidas := 0.0
var _falta_o_marcador := 0.0
var _vidas_do_marcador := 0
## Tempo que falta da marca de cada rota (a travessia vermelha) e vidas perdidas por cada uma.
var _faltam_as_rotas: Array[float] = []
var _perdidas: Array[int] = []
## Pares de pontos (da tropa, do atirador) das linhas, refeita no lugar a cada `linhas`.
var _linhas := PackedVector2Array()
## Sobe a cada vez que um aviso nasce ou some: quem desenha só refaz o que depende disso quando muda.
var versao := 0


func _init(numero_de_rotas: int) -> void:
	_faltam_as_rotas.resize(numero_de_rotas)
	_faltam_as_rotas.fill(0.0)
	_perdidas.resize(numero_de_rotas)
	_perdidas.fill(0)


## Os eventos recolhidos do quadro, todos os passos juntos. Lê da partida só se a tropa ainda existe.
func receber(eventos: Array[Evento], partida: Partida) -> void:
	for evento in eventos:
		if evento.tipo == Evento.Tipo.UNIDADE_ATINGIDA_DE_LONGE:
			_flechada(evento, partida)
		elif evento.tipo == Evento.Tipo.INIMIGO_CHEGOU and evento.valor > 0:
			_vida_perdida(evento)


## Conta `delta` segundos de tempo real; o que acabou some.
func avancar(delta: float) -> void:
	if delta <= 0.0:
		return
	var i := _tropas.size() - 1
	while i >= 0:
		_faltam_as_flechas[i] -= delta
		if _faltam_as_flechas[i] <= FOLGA:
			_tropas.remove_at(i)
			_faltam_as_flechas.remove_at(i)
			_atiradores.remove_at(i)
			versao += 1
		i -= 1
	if _falta_as_vidas > 0.0:
		_falta_as_vidas -= delta
		if _falta_as_vidas <= FOLGA:
			_falta_as_vidas = 0.0
			versao += 1
	if _falta_o_marcador > 0.0:
		_falta_o_marcador -= delta
		if _falta_o_marcador <= FOLGA:
			_falta_o_marcador = 0.0
			_vidas_do_marcador = 0
			versao += 1
	for rota in _faltam_as_rotas.size():
		if _faltam_as_rotas[rota] > 0.0:
			_faltam_as_rotas[rota] -= delta
			if _faltam_as_rotas[rota] <= FOLGA:
				_faltam_as_rotas[rota] = 0.0
				versao += 1


## Os ids das tropas sob flechas, na ordem em que foram atingidas pela primeira vez.
func tropas_sob_flechas() -> Array[int]:
	return _tropas


func esta_sob_flechas(id_da_tropa: int) -> bool:
	return _tropas.has(id_da_tropa)


## Pontos do chão em pares: o centro da tropa e o atirador, enquanto a tropa está sob flechas e o
## atirador existe. Refeita no lugar (o mesmo vetor a cada chamada). Com o `desenho` dos inimigos, a
## linha vai até a peça desenhada do atirador.
func linhas(partida: Partida, desenho: DesenhoDeInimigos = null) -> PackedVector2Array:
	_linhas.clear()
	for i in _tropas.size():
		var tropa := partida.tropas.por_id(_tropas[i])
		var atirador := _inimigo_por_id(partida, _atiradores[i])
		if tropa == null or atirador == null or tropa.unidades.is_empty():
			continue
		var soma := Vector2.ZERO
		for unidade in tropa.unidades:
			soma += unidade.pos
		_linhas.append(soma / tropa.unidades.size())
		var ponto := partida.mapa.ponto_do(atirador)
		if desenho != null:
			var desenhado := desenho.ponto_desenhado(atirador.id)
			if desenhado != Vector3.INF:
				ponto = Vector2(desenhado.x, desenhado.z)
		_linhas.append(ponto)
	return _linhas


func vidas_em_vermelho() -> bool:
	return _falta_as_vidas > 0.0


func marcador_no_portao() -> bool:
	return _falta_o_marcador > 0.0


## `-1`, `-3`...: as vidas que caíram desde que o marcador acendeu.
func texto_do_marcador() -> String:
	return "-%d" % _vidas_do_marcador


func rota_marcada(rota: int) -> bool:
	return rota >= 0 and rota < _faltam_as_rotas.size() and _faltam_as_rotas[rota] > 0.0


## A travessia da rota pisca durante a marca: acesa 0,25 s, apagada 0,25 s, começando acesa.
func rota_acesa(rota: int) -> bool:
	if not rota_marcada(rota):
		return false
	var decorrido := DURACAO_DO_MARCADOR - _faltam_as_rotas[rota]
	return floori(decorrido / MEIO_CICLO_DO_PISCAR) % 2 == 0


func rotas_marcadas() -> Array[int]:
	var lista: Array[int] = []
	for rota in _faltam_as_rotas.size():
		if _faltam_as_rotas[rota] > 0.0:
			lista.append(rota)
	return lista


## Vidas perdidas por rota na partida, na ordem das rotas.
func vidas_perdidas_por_rota() -> Array[int]:
	return _perdidas


## `A 3, B 0, C 4`: as rotas pelas letras.
static func texto_das_vidas_por_rota(perdidas: Array[int]) -> String:
	var partes: Array[String] = []
	for rota in perdidas.size():
		partes.append("%s %d" % [LETRAS_DAS_ROTAS[rota], perdidas[rota]])
	return ", ".join(partes)


func _flechada(evento: Evento, partida: Partida) -> void:
	if partida.tropas.por_id(evento.tropa) == null:
		return
	var i := _tropas.find(evento.tropa)
	if i < 0:
		_tropas.append(evento.tropa)
		_faltam_as_flechas.append(DURACAO_DAS_FLECHAS)
		_atiradores.append(evento.inimigo)
		versao += 1
		return
	_faltam_as_flechas[i] = DURACAO_DAS_FLECHAS
	if evento.inimigo != 0:
		_atiradores[i] = evento.inimigo


func _vida_perdida(evento: Evento) -> void:
	if _falta_as_vidas <= 0.0:
		versao += 1
	_falta_as_vidas = DURACAO_DAS_VIDAS
	if _falta_o_marcador <= 0.0:
		_vidas_do_marcador = 0
		versao += 1
	_falta_o_marcador = DURACAO_DO_MARCADOR
	_vidas_do_marcador += evento.valor
	# O número do marcador mudou: quem desenha precisa reler o texto.
	versao += 1
	if evento.rota >= 0 and evento.rota < _perdidas.size():
		if _faltam_as_rotas[evento.rota] <= 0.0:
			versao += 1
		_faltam_as_rotas[evento.rota] = DURACAO_DO_MARCADOR
		_perdidas[evento.rota] += evento.valor


static func _inimigo_por_id(partida: Partida, id: int) -> Inimigo:
	if id == 0:
		return null
	for inimigo in partida.inimigos:
		if inimigo.id == id:
			return inimigo
	return null
