class_name Presas
extends RefCounted
## O excedente que para e ataca (decisão do John no #64, opção B): "Para e ataca qualquer unidade
## do jogador que esteja no raio dele, mesmo sem ser bloqueado. O excedente ataca a tropa do
## jogador; só avança quando não tiver mais ninguém vivo no raio dele." Vale para o inimigo corpo
## a corpo sem bloqueador; o arqueiro inimigo tem a regra dele na história dos arqueiros. Quem
## usa é o `Combate`: a escolha da presa entra depois da decisão de bloqueios e o desvio, no
## movimento.

var _mapa: Mapa
var _fase: FichaFase
var _registro: Registro
## As vivas de uma tropa no raio do inimigo da vez; a mesma lista o tempo todo.
var _vivas: Array[Unidade] = []


func _init(mapa: Mapa, fase: FichaFase, registro: Registro) -> void:
	_mapa = mapa
	_fase = fase
	_registro = registro


## Depois dos bloqueios do passo, com o que a decisão mediu. O bloqueado esquece a presa: bloqueio
## vale mais. O corpo a corpo livre fica com a presa que tem enquanto ela está viva e é presa
## possível; senão escolhe de novo, entre as presas possíveis, a com menos inimigos em cima (a que o
## bloqueia ou o tem de presa); empate, a mais próxima (empate, menor id). Mudou em 14/12/2026, pedido
## do John (#264, combate distribuído): antes, a mais próxima, e vários caíam na mesma. Qualquer
## linha serve de presa, ocupada ou não. Ao tomar a primeira presa ele sai do caminho, no ponto
## onde está; a primeira da vida dele conta no registro, na onda dele.
## `unidade_por_id` é o índice do passo, só para consulta.
func escolher(medidas: MedidasDoPasso, unidade_por_id: Dictionary, inimigos: Array[Inimigo] = []) -> void:
	var em_cima := _em_cima(inimigos)
	for j in medidas.livres.size():
		var inimigo := medidas.livres[j]
		if inimigo.bloqueador != 0:
			inimigo.presa = 0
			continue
		if not inimigo.ficha.e_corpo_a_corpo():
			continue
		var ponto := _mapa.ponto_do(inimigo)
		var raio := inimigo.ficha.raio
		if inimigo.presa != 0:
			var atual: Unidade = unidade_por_id.get(inimigo.presa)
			var i := medidas.indice_da_tropa(atual.tropa) if atual != null else -1
			if i >= 0 and _presa_possivel(medidas, j, i, atual, ponto, raio):
				continue
		if inimigo.presa != 0:
			em_cima[inimigo.presa] = em_cima.get(inimigo.presa, 1) - 1
		inimigo.presa = _menos_atacada(medidas, j, ponto, raio, em_cima)
		if inimigo.presa == 0:
			continue
		em_cima[inimigo.presa] = em_cima.get(inimigo.presa, 0) + 1
		if not inimigo.fora_da_rota:
			inimigo.fora_da_rota = true
			inimigo.pos = ponto
		if not inimigo.atacou_sem_bloqueio:
			inimigo.atacou_sem_bloqueio = true
			_registro.registrar_ataque_sem_bloqueio(inimigo.onda)


## Um passo de quem está fora do caminho e não está bloqueado: com presa, em linha reta até o
## contato com ela; sem presa, em linha reta de volta ao ponto do caminho em `s`, de onde saiu,
## e, chegando, volta ao caminho (segue no passo seguinte). Fora do caminho vale a velocidade da
## ficha dele: quem sai do bloco para atacar corre na própria velocidade; a de marcha (a do bloco, a
## do mais lento, #207) só vale no caminho. `unidade_por_id` é o índice do passo, só para consulta.
func mover(inimigos: Array[Inimigo], unidade_por_id: Dictionary) -> void:
	for inimigo in inimigos:
		if not inimigo.fora_da_rota or inimigo.bloqueador != 0:
			continue
		var passo := inimigo.ficha.velocidade * _fase.velocidade_base * Relogio.DURACAO_DO_PASSO
		var presa: Unidade = unidade_por_id.get(inimigo.presa)
		if presa != null:
			inimigo.pos = Mapa.aproximar(inimigo.pos, presa.pos, passo, _fase.contato_corpo_a_corpo)
			continue
		var volta := _mapa.ponto_no_caminho_do(inimigo)
		if Mapa.chega_no_passo(inimigo.pos, volta, passo):
			inimigo.pos = volta
			inimigo.fora_da_rota = false
		else:
			inimigo.pos = Mapa.aproximar(inimigo.pos, volta, passo)


## A unidade viva do grupo `i` é presa possível do livre `j` [C]: a até o raio dele em linha
## reta, do ponto dele até ela (`MedidasDoPasso.Grupo`), e com o caminho a pé cabendo no raio
## (`_a_pe_cabe`). Os grupos são só das tropas paradas no ponto: a unidade de tropa em marcha não é
## presa de ninguém (decidido no #156, opção A; a que recua não é atacada por quem soltou, #129).
static func _presa_possivel(medidas: MedidasDoPasso, j: int, i: int, unidade: Unidade, ponto: Vector2, raio: float) -> bool:
	var limite := raio + Mapa.FOLGA_DO_ALCANCE
	if unidade == null or not MedidasDoPasso.Grupo.viva_no_raio(unidade, ponto, limite):
		return false
	return _a_pe_cabe(medidas, j, i, unidade, limite)


## Decisão #65: o corpo a corpo mede a pé. Para o caminho a pé até a unidade vale um limite por
## baixo: a pé (pelo `s`) até o ponto de defesa da tropa, menos a linha reta da unidade a esse
## ponto. É generoso na mesma rota e no castelo e barra a rota vizinha, onde o caminho dá a volta
## pelo castelo.
static func _a_pe_cabe(medidas: MedidasDoPasso, j: int, i: int, unidade: Unidade, limite: float) -> bool:
	var grupo := medidas.grupos[i]
	var ate_o_ponto := unidade.pos.distance_to(grupo.ponto)
	# A pé nunca é menos que em linha reta: poupa a conta a pé de quem está longe.
	if grupo.ponto.distance_to(medidas.caminho(j)) - ate_o_ponto > limite:
		return false
	return medidas.a_pe(j, i) - ate_o_ponto <= limite


## O id da presa possível do livre `j` com menos inimigos em `em_cima`; empate, a mais próxima
## (empate, menor id); 0 se ninguém.
func _menos_atacada(medidas: MedidasDoPasso, j: int, ponto: Vector2, raio: float, em_cima: Dictionary) -> int:
	var limite := raio + Mapa.FOLGA_DO_ALCANCE
	var escolhida: Unidade = null
	var menos := 0
	var menor := INF
	for i in medidas.grupos.size():
		var grupo := medidas.grupos[i]
		if not grupo.tem_viva_no_raio(ponto, limite):
			continue
		grupo.vivas_no_raio(ponto, limite, _vivas)
		for unidade in _vivas:
			if not _a_pe_cabe(medidas, j, i, unidade, limite):
				continue
			var n: int = em_cima.get(unidade.id, 0)
			var distancia := unidade.pos.distance_to(ponto)
			if escolhida == null or n < menos or (n == menos and (distancia < menor or (distancia == menor and unidade.id < escolhida.id))):
				escolhida = unidade
				menos = n
				menor = distancia
	return escolhida.id if escolhida != null else 0


## Quantos inimigos estão em cima de cada unidade: o que ela bloqueia e os que a têm de presa.
static func _em_cima(inimigos: Array[Inimigo]) -> Dictionary:
	var em_cima: Dictionary = {}
	for inimigo in inimigos:
		var unidade := inimigo.bloqueador if inimigo.bloqueador != 0 else inimigo.presa
		if unidade != 0:
			em_cima[unidade] = em_cima.get(unidade, 0) + 1
	return em_cima
