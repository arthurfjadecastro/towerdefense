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
## possível; senão escolhe de novo a mais próxima (empate, menor id). Qualquer
## linha serve de presa, ocupada ou não. Ao tomar a primeira presa ele sai do caminho, no ponto
## onde está; a primeira da vida dele conta no registro, na onda dele.
## `unidade_por_id` é o índice do passo, só para consulta.
func escolher(medidas: MedidasDoPasso, unidade_por_id: Dictionary) -> void:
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
## e, chegando, volta ao caminho (segue no passo seguinte). Na velocidade dele. `unidade_por_id`
## é o índice do passo, só para consulta.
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
## (`_a_pe_cabe`). Vale para a tropa andando também (decisão #64), menos para quem ela soltou e de
## quem recua (#129: "a tropa que recua não é atacada pelos inimigos que ela soltou").
static func _presa_possivel(medidas: MedidasDoPasso, j: int, i: int, unidade: Unidade, ponto: Vector2, raio: float) -> bool:
	var limite := raio + Mapa.FOLGA_DO_ALCANCE
	if unidade == null or not MedidasDoPasso.Grupo.viva_no_raio(unidade, ponto, limite):
		return false
	if medidas.grupos[i].tropa.recua_de(medidas.livres[j].id):
		return false
	return _a_pe_cabe(medidas, j, i, unidade, limite)


## Decisão #65: o corpo a corpo mede a pé. Para o caminho a pé até a unidade vale um limite por
## baixo: a pé (pelo `s`) até onde a tropa está (o ponto de defesa, se parada nele), menos a linha
## reta da unidade a esse ponto. É generoso na mesma rota e no castelo e barra a rota vizinha, onde
## o caminho dá a volta pelo castelo.
static func _a_pe_cabe(medidas: MedidasDoPasso, j: int, i: int, unidade: Unidade, limite: float) -> bool:
	var grupo := medidas.grupos[i]
	var ate_o_ponto := unidade.pos.distance_to(grupo.ponto)
	# A pé nunca é menos que em linha reta: poupa a conta a pé de quem está longe.
	if grupo.ponto.distance_to(medidas.caminho(j)) - ate_o_ponto > limite:
		return false
	return medidas.a_pe(j, i) - ate_o_ponto <= limite


## O id da presa possível mais próxima do livre `j` (empate, menor id); 0 se ninguém.
func _mais_proxima(medidas: MedidasDoPasso, j: int, ponto: Vector2, raio: float) -> int:
	var limite := raio + Mapa.FOLGA_DO_ALCANCE
	var id_do_livre := medidas.livres[j].id
	var escolhida: Unidade = null
	var menor := INF
	for i in medidas.grupos.size():
		var grupo := medidas.grupos[i]
		if not grupo.tem_viva_no_raio(ponto, limite) or grupo.tropa.recua_de(id_do_livre):
			continue
		grupo.vivas_no_raio(ponto, limite, _vivas)
		for unidade in _vivas:
			if not _a_pe_cabe(medidas, j, i, unidade, limite):
				continue
			var distancia := unidade.pos.distance_to(ponto)
			if distancia < menor or (distancia == menor and unidade.id < escolhida.id):
				escolhida = unidade
				menor = distancia
	return escolhida.id if escolhida != null else 0
