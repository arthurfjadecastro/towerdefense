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


func _init(mapa: Mapa, fase: FichaFase, registro: Registro) -> void:
	_mapa = mapa
	_fase = fase
	_registro = registro


## Depois dos bloqueios do passo, com o que a decisão mediu. O bloqueado esquece a presa: bloqueio
## vale mais. O corpo a corpo livre fica com a presa que tem enquanto ela está viva, numa tropa
## parada e é presa possível; senão escolhe de novo a mais próxima (empate, menor id). Qualquer
## linha serve de presa, ocupada ou não. Ao tomar a primeira presa ele sai do caminho, no ponto
## onde está; a primeira da vida dele conta no registro, na onda dele.
func escolher(medidas: MedidasDoPasso) -> void:
	# Id da unidade -> índice da tropa parada dela; montado só se alguém já tem presa.
	var parada_da_unidade: Dictionary = {}
	for j in medidas.livres.size():
		var inimigo := medidas.livres[j]
		if inimigo.bloqueador != 0:
			inimigo.presa = 0
			continue
		if inimigo.ficha.a_distancia:
			continue
		var ponto := _mapa.ponto_do(inimigo)
		var raio := inimigo.ficha.raio
		if inimigo.presa != 0:
			if parada_da_unidade.is_empty():
				parada_da_unidade = _paradas_das_unidades(medidas)
			if parada_da_unidade.has(inimigo.presa):
				var i: int = parada_da_unidade[inimigo.presa]
				var atual := _unidade(medidas.paradas[i], inimigo.presa)
				if _presa_possivel(medidas, j, i, atual, ponto, raio):
					continue
		inimigo.presa = _mais_proxima(medidas, j, ponto, raio)
		if inimigo.presa == 0:
			continue
		if not inimigo.fora_da_rota:
			inimigo.fora_da_rota = true
			inimigo.pos = ponto
		if not inimigo.atacou_sem_bloqueio:
			inimigo.atacou_sem_bloqueio = true
			_registro.registrar_ataque_sem_bloqueio(inimigo.onda)


## Um passo de quem está fora do caminho e não está bloqueado: com presa, em linha reta até o
## contato com ela; sem presa, em linha reta de volta ao ponto do caminho em `s`, de onde saiu,
## e, chegando, volta ao caminho (segue no passo seguinte). Na velocidade dele.
func mover(tropas: Tropas, inimigos: Array[Inimigo]) -> void:
	# Só para consulta por id; nunca percorrido. Montado só se alguém tem presa.
	var por_id: Dictionary = {}
	for inimigo in inimigos:
		if inimigo.presa != 0:
			for tropa in tropas.em_campo:
				for unidade in tropa.unidades:
					por_id[unidade.id] = unidade
			break
	for inimigo in inimigos:
		if not inimigo.fora_da_rota or inimigo.bloqueador != 0:
			continue
		var passo := inimigo.ficha.velocidade * _fase.velocidade_base * Relogio.DURACAO_DO_PASSO
		var presa: Unidade = por_id.get(inimigo.presa)
		if presa != null:
			inimigo.pos = Mapa.aproximar(inimigo.pos, presa.pos, passo, _fase.contato_corpo_a_corpo)
			continue
		var volta := _mapa.ponto_no_caminho(inimigo.rota, inimigo.s)
		if Mapa.chega_no_passo(inimigo.pos, volta, passo):
			inimigo.pos = volta
			inimigo.fora_da_rota = false
		else:
			inimigo.pos = Mapa.aproximar(inimigo.pos, volta, passo)


## A unidade viva de uma tropa parada é presa possível do livre `j` [C]: a até o raio dele em
## linha reta, do ponto dele até ela, e com o caminho a pé cabendo no raio (decisão #65: o corpo a
## corpo mede a pé). Para o caminho a pé até a unidade vale um limite por baixo: a pé (pelo `s`)
## até o ponto de defesa da tropa, menos a linha reta da unidade a esse ponto. É generoso na mesma
## rota e no castelo e barra a rota vizinha, onde o caminho dá a volta pelo castelo. A tropa
## andando por ordem do jogador não serve de presa [C] (provisório até a retirada da N9c, #129).
static func _presa_possivel(medidas: MedidasDoPasso, j: int, i: int, unidade: Unidade, ponto: Vector2, raio: float) -> bool:
	if unidade == null or unidade.vida <= 0.0:
		return false
	var limite := raio + Mapa.FOLGA_DO_ALCANCE
	if unidade.pos.distance_to(ponto) > limite:
		return false
	var parada := medidas.paradas[i]
	var ate_o_ponto := unidade.pos.distance_to(parada.ponto)
	# A pé nunca é menos que em linha reta: poupa a conta a pé de quem está longe.
	if parada.ponto.distance_to(medidas.caminho(j)) - ate_o_ponto > limite:
		return false
	return medidas.a_pe(j, i) - ate_o_ponto <= limite


## O id da presa possível mais próxima do livre `j` (empate, menor id); 0 se ninguém.
static func _mais_proxima(medidas: MedidasDoPasso, j: int, ponto: Vector2, raio: float) -> int:
	var escolhida: Unidade = null
	var menor := INF
	for i in medidas.paradas.size():
		var parada := medidas.paradas[i]
		if parada.centro.distance_to(ponto) - parada.espalhamento > raio + Mapa.FOLGA_DO_ALCANCE:
			continue
		for unidade in parada.tropa.unidades:
			if not _presa_possivel(medidas, j, i, unidade, ponto, raio):
				continue
			var distancia := unidade.pos.distance_to(ponto)
			if distancia < menor or (distancia == menor and unidade.id < escolhida.id):
				escolhida = unidade
				menor = distancia
	return escolhida.id if escolhida != null else 0


## Só para consulta por id; nunca percorrido.
static func _paradas_das_unidades(medidas: MedidasDoPasso) -> Dictionary:
	var por_id: Dictionary = {}
	for i in medidas.paradas.size():
		for unidade in medidas.paradas[i].tropa.unidades:
			por_id[unidade.id] = i
	return por_id


static func _unidade(parada: MedidasDoPasso.Parada, id: int) -> Unidade:
	for unidade in parada.tropa.unidades:
		if unidade.id == id:
			return unidade
	return null
