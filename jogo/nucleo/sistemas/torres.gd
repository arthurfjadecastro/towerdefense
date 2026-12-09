class_name Torres
extends RefCounted
## As torres do jogador (GDD §9): construir e evoluir nos pontos fixos da fase. Não há como
## destruir nem vender: no Marco 1 só há inimigos comuns, que não destroem torres.

## Na ordem de construção.
var construidas: Array[Torre] = []

var _ficha: FichaTorre
var _mapa: Mapa
var _economia: Economia
var _projeteis: Projeteis
var _registro: Registro
var _eventos: Eventos
var _proximo_id := 1
## Só para consulta, por id, os mesmos de um passo para o outro: o ponto de cada inimigo vivo, a
## distância de cada um na mira da torre da vez e quem já estava na mira dela.
var _pontos: Dictionary = {}
var _distancias: Dictionary = {}
var _ja_estavam: Dictionary = {}


## A ficha da torre vem da fase (nula: a fase não tem torre e nenhum ponto aceita construção).
func _init(fase: FichaFase, mapa: Mapa, economia: Economia, projeteis: Projeteis, registro: Registro, eventos: Eventos) -> void:
	_ficha = fase.torre
	_mapa = mapa
	_economia = economia
	_projeteis = projeteis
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
	var recusa := recusa_de_construir(indice)
	if recusa != Recusa.NENHUMA:
		return recusa
	var pagou := _economia.pagar_ouro(_ficha.custo_ouro)
	assert(pagou, "o Ouro foi conferido antes: cobre o preço")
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


## Por que `construir` recusaria agora, nesta ordem: ponto inválido (fora da lista, ou fase sem
## torre), ponto ocupado e sem Ouro. `Recusa.NENHUMA` se aceitaria.
func recusa_de_construir(indice: int) -> StringName:
	if _ficha == null or indice < 0 or indice >= _mapa.pontos_de_torre.size():
		return Recusa.PONTO_INVALIDO
	if no_ponto(indice) != null:
		return Recusa.PONTO_OCUPADO
	if not _economia.pode_pagar_ouro(_ficha.custo_ouro):
		return Recusa.SEM_OURO
	return Recusa.NENHUMA


## Sobe a torre do ponto `indice` um nível, se a `era` do castelo chega à que ele exige, pelo custo
## dele. Devolve uma `Recusa`.
func evoluir(indice: int, era: int) -> StringName:
	var recusa := recusa_de_evoluir(indice, era)
	if recusa != Recusa.NENHUMA:
		return recusa
	var torre := no_ponto(indice)
	var proximo := _ficha.niveis[torre.nivel + 1]
	var pagou := _economia.pagar_ouro(proximo.custo_ouro)
	assert(pagou, "o Ouro foi conferido antes: cobre o custo")
	torre.nivel += 1
	_registro.registrar_evolucao_de_torre(proximo.custo_ouro)
	_eventos.emitir(Evento.Tipo.TORRE_EVOLUIDA, 0, -1, indice)
	return Recusa.NENHUMA


## Por que `evoluir` recusaria agora, nesta ordem: sem torre no ponto, nível máximo, era
## insuficiente e sem Ouro. `Recusa.NENHUMA` se aceitaria.
func recusa_de_evoluir(indice: int, era: int) -> StringName:
	var torre := no_ponto(indice)
	if torre == null:
		return Recusa.SEM_TORRE
	if torre.nivel + 1 >= _ficha.niveis.size():
		return Recusa.NIVEL_MAXIMO
	var proximo := _ficha.niveis[torre.nivel + 1]
	if proximo.era_exigida > era:
		return Recusa.ERA_INSUFICIENTE
	if not _economia.pode_pagar_ouro(proximo.custo_ouro):
		return Recusa.SEM_OURO
	return Recusa.NENHUMA


## Disparo (GDD §9: várias flechas em sequência), depois do movimento. A espera diminui 1 por
## passo, com ou sem alvo. Com alvo e espera zerada, a torre lança a primeira flecha e as outras
## do disparo saem a cada pausa da ficha, contra o alvo que a torre tiver no momento de cada uma;
## sem alvo nesse momento, a flecha é perdida [C]. O ataque é o do nível no momento do lançamento.
## Com pausa 0, uma flecha por passo: a que falta é conferida no passo seguinte, e o passo é a
## menor unidade de tempo. Um disparo novo descarta as flechas que faltavam do anterior [C].
func disparar() -> void:
	if construidas.is_empty():
		return
	var pausa := Relogio.passos_de(_ficha.pausa_entre_flechas)
	for torre in construidas:
		if torre.flechas_por_lancar > 0:
			torre.passos_ate_a_flecha -= 1
			if torre.passos_ate_a_flecha <= 0:
				_lancar(torre)
				torre.flechas_por_lancar -= 1
				torre.passos_ate_a_flecha = pausa
		torre.espera = maxi(0, torre.espera - 1)
		if torre.espera == 0 and torre.alvo != 0:
			var nivel := _ficha.niveis[torre.nivel]
			_lancar(torre)
			torre.flechas_por_lancar = nivel.flechas_por_disparo - 1
			torre.passos_ate_a_flecha = pausa
			torre.espera = Relogio.passos_de(nivel.intervalo)


func _lancar(torre: Torre) -> void:
	if torre.alvo == 0:
		return
	var ataque := _ficha.niveis[torre.nivel].ataque_por_flecha
	_projeteis.lancar(torre.pos, torre.alvo, ataque, Fonte.Tipo.TORRE, _ficha.velocidade_da_flecha)


## Trava de alvo (GDD §9, ao pé da letra), antes do movimento. A mira de cada torre perde quem
## morreu, chegou ao castelo ou saiu do raio e ganha, no fim, quem entrou (no mesmo passo, menor
## id primeiro). Sem alvo, ou com o alvo morto, a torre trava no primeiro da mira; com o alvo vivo
## fora do raio, no mais próximo dentro dele; com o alvo vivo no raio, não troca, nem bloqueado.
func escolher_alvos(inimigos: Array[Inimigo]) -> void:
	if construidas.is_empty():
		return
	_pontos.clear()
	for inimigo in inimigos:
		if inimigo.vida > 0.0:
			_pontos[inimigo.id] = _mapa.ponto_do(inimigo)
	for torre in construidas:
		_atualizar_mira(torre, inimigos)
		if _distancias.has(torre.alvo):
			continue
		if _pontos.has(torre.alvo):
			torre.alvo = _mais_proximo(torre.na_mira, _distancias)
		else:
			torre.alvo = torre.na_mira[0] if not torre.na_mira.is_empty() else 0


## O raio é medido em linha reta do ponto da torre (decidido no #65): ela alcança outra rota. Deixa em
## `_distancias` a distância de cada inimigo que está na mira, por id. A mira muda no lugar: sai
## quem não está mais no raio, e quem entrou vai para o fim, na ordem dos ids.
func _atualizar_mira(torre: Torre, inimigos: Array[Inimigo]) -> void:
	var raio := _ficha.niveis[torre.nivel].raio + Mapa.FOLGA_DO_ALCANCE
	_distancias.clear()
	for inimigo in inimigos:
		if _pontos.has(inimigo.id):
			var distancia := torre.pos.distance_to(_pontos[inimigo.id])
			if distancia <= raio:
				_distancias[inimigo.id] = distancia
	var mira := torre.na_mira
	for k in range(mira.size() - 1, -1, -1):
		if not _distancias.has(mira[k]):
			mira.remove_at(k)
	_ja_estavam.clear()
	for id in mira:
		_ja_estavam[id] = true
	for inimigo in inimigos:
		if _distancias.has(inimigo.id) and not _ja_estavam.has(inimigo.id):
			mira.append(inimigo.id)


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
