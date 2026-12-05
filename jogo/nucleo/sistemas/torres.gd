class_name Torres
extends RefCounted
## As torres do jogador (GDD §9): construir e evoluir nos pontos fixos da fase. Não há como
## destruir nem vender: no Marco 1 só há inimigos comuns, que não destroem torres.

## Na ordem de construção.
var construidas: Array[Torre] = []

var _ficha: FichaTorre
var _mapa: Mapa
var _economia: Economia
var _registro: Registro
var _eventos: Eventos
var _proximo_id := 1


## A ficha da torre vem da fase (nula: a fase não tem torre e nenhum ponto aceita construção).
func _init(fase: FichaFase, mapa: Mapa, economia: Economia, registro: Registro, eventos: Eventos) -> void:
	_ficha = fase.torre
	_mapa = mapa
	_economia = economia
	_registro = registro
	_eventos = eventos


## Nulo se o ponto está vazio ou não existe.
func no_ponto(indice: int) -> Torre:
	for torre in construidas:
		if torre.ponto == indice:
			return torre
	return null


## Constrói no ponto `indice`, no nível base, pelo preço da ficha. Devolve uma `Recusa`.
func construir(indice: int) -> StringName:
	if _ficha == null or indice < 0 or indice >= _mapa.pontos_de_torre.size():
		return Recusa.PONTO_INVALIDO
	if no_ponto(indice) != null:
		return Recusa.PONTO_OCUPADO
	if not _economia.pagar_ouro(_ficha.custo_ouro):
		return Recusa.SEM_OURO
	var torre := Torre.new()
	torre.id = _proximo_id
	_proximo_id += 1
	torre.ponto = indice
	torre.pos = _mapa.pontos_de_torre[indice]
	torre.nivel = 0
	construidas.append(torre)
	_registro.registrar_torre_construida(_ficha.custo_ouro)
	_eventos.emitir(Evento.Tipo.TORRE_CONSTRUIDA, 0, -1, indice)
	return Recusa.NENHUMA


## Sobe a torre do ponto `indice` um nível, se a `era` do castelo chega à que ele exige, pelo custo
## dele. Devolve uma `Recusa`.
func evoluir(indice: int, era: int) -> StringName:
	var torre := no_ponto(indice)
	if torre == null:
		return Recusa.SEM_TORRE
	if torre.nivel + 1 >= _ficha.niveis.size():
		return Recusa.NIVEL_MAXIMO
	var proximo := _ficha.niveis[torre.nivel + 1]
	if proximo.era_exigida > era:
		return Recusa.ERA_INSUFICIENTE
	if not _economia.pagar_ouro(proximo.custo_ouro):
		return Recusa.SEM_OURO
	torre.nivel += 1
	_registro.registrar_evolucao_de_torre(proximo.custo_ouro)
	_eventos.emitir(Evento.Tipo.TORRE_EVOLUIDA, 0, -1, indice)
	return Recusa.NENHUMA


## Trava de alvo (GDD §9, ao pé da letra), antes do movimento. A mira de cada torre perde quem
## morreu, chegou ao castelo ou saiu do raio e ganha, no fim, quem entrou (no mesmo passo, menor
## id primeiro). Sem alvo, ou com o alvo morto, a torre trava no primeiro da mira; com o alvo vivo
## fora do raio, no mais próximo dentro dele; com o alvo vivo no raio, não troca, nem bloqueado.
func escolher_alvos(inimigos: Array[Inimigo]) -> void:
	if construidas.is_empty():
		return
	# O ponto de cada inimigo vivo, por id; só para consulta.
	var pontos: Dictionary = {}
	for inimigo in inimigos:
		if inimigo.vida > 0.0:
			pontos[inimigo.id] = _mapa.rotas[inimigo.rota].ponto_em(inimigo.s)
	for torre in construidas:
		var distancias := _atualizar_mira(torre, inimigos, pontos)
		if distancias.has(torre.alvo):
			continue
		if pontos.has(torre.alvo):
			torre.alvo = _mais_proximo(torre.na_mira, distancias)
		else:
			torre.alvo = torre.na_mira[0] if not torre.na_mira.is_empty() else 0


## O raio é medido em linha reta do ponto da torre [P, #65]: ela alcança outra rota. Devolve a
## distância de cada inimigo que está na mira, por id (só para consulta).
func _atualizar_mira(torre: Torre, inimigos: Array[Inimigo], pontos: Dictionary) -> Dictionary:
	var raio := _ficha.niveis[torre.nivel].raio + Mapa.FOLGA_DO_ALCANCE
	var distancias: Dictionary = {}
	for inimigo in inimigos:
		if pontos.has(inimigo.id):
			var distancia := torre.pos.distance_to(pontos[inimigo.id])
			if distancia <= raio:
				distancias[inimigo.id] = distancia
	var ficaram: Array[int] = []
	var ja_estavam: Dictionary = {}
	for id in torre.na_mira:
		if distancias.has(id):
			ficaram.append(id)
			ja_estavam[id] = true
	for inimigo in inimigos:
		if distancias.has(inimigo.id) and not ja_estavam.has(inimigo.id):
			ficaram.append(inimigo.id)
	torre.na_mira = ficaram
	return distancias


## O id mais próximo da torre entre os da mira; empate, menor id. 0 se a mira está vazia.
static func _mais_proximo(na_mira: Array[int], distancias: Dictionary) -> int:
	var escolhido := 0
	var menor := INF
	for id in na_mira:
		var distancia: float = distancias[id]
		if distancia < menor or (distancia == menor and id < escolhido):
			escolhido = id
			menor = distancia
	return escolhido
