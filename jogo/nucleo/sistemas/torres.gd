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
