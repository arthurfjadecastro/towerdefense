class_name Arqueiros
extends RefCounted
## Os arqueiros (GDD §11.4, §5.5 e §5.6): atiram flechas, que voam pelos `Projeteis`, em vez de
## golpear. Quem atira mede em linha reta (decisões #65 e #128), e ninguém sai do lugar para
## atirar. A mira é decidida na etapa de bloqueios, com as posições do começo do passo, e vale só
## até o disparo, que sai depois do movimento, junto com o das torres [C]. Quem usa é o `Combate`.

var _mapa: Mapa
var _fase: FichaFase


func _init(mapa: Mapa, fase: FichaFase) -> void:
	_mapa = mapa
	_fase = fase


## Depois dos bloqueios e das presas do passo. Arqueiro do jogador pronto (vivo, espera zerada):
## - Alcançado (GDD §5.6, "bloqueia mantendo ataque e intervalo"): com um inimigo em contato que o
##   tem como presa, mira esse inimigo; com vários, o de menor id [C]. Não vira bloqueador.
## - Senão, de tropa parada no ponto: o inimigo mais avançado (menor falta até o portão; empate,
##   menor id) entre os que estão a até o raio dele, em linha reta do ponto de defesa da tropa [C].
## Escolhido a cada disparo, sem trava. Tropa andando não atira [C] (a luta no caminho é da
## retirada, N9c). E o arqueiro inimigo (`_mirar_unidades`). `unidade_por_id` é o índice do passo
## do `Combate`, só para consulta.
func mirar(medidas: MedidasDoPasso, inimigos: Array[Inimigo], unidade_por_id: Dictionary) -> void:
	_mirar_unidades(medidas, inimigos)
	_mirar_quem_encostou(inimigos, unidade_por_id)
	# Ordenados, com o ponto de cada um, só se algum arqueiro vai atirar.
	var ordenados: Array[Inimigo] = []
	var pontos := PackedVector2Array()
	var ordenou := false
	for parada in medidas.paradas:
		var maior := -1.0
		for unidade in parada.tropa.unidades:
			if _pronto(unidade) and unidade.mira == 0:
				maior = maxf(maior, unidade.ficha.raio)
		if maior < 0.0:
			continue
		if not ordenou:
			ordenados = _do_mais_avancado(inimigos)
			for inimigo in ordenados:
				pontos.append(_mapa.ponto_do(inimigo))
			ordenou = true
		# O primeiro ao alcance pelo maior raio vale para todos que têm esse raio.
		var primeiro := _primeiro_ao_alcance(ordenados, pontos, parada.ponto, maior)
		for unidade in parada.tropa.unidades:
			if not _pronto(unidade) or unidade.mira != 0:
				continue
			var alvo := primeiro
			if unidade.ficha.raio < maior:
				alvo = _primeiro_ao_alcance(ordenados, pontos, parada.ponto, unidade.ficha.raio)
			if alvo != null:
				unidade.mira = alvo.id


## Disparo do passo: cada arqueiro com mira lança uma flecha da posição dele contra ela, com o
## ataque da ficha, e a espera volta ao intervalo; primeiro os do jogador, depois os inimigos. A
## mira se apaga: a do passo seguinte é decidida de novo. `indices` são os do passo do `Combate`.
func disparar(tropas: Tropas, inimigos: Array[Inimigo], projeteis: Projeteis, indices: IndicesDoPasso) -> void:
	for tropa in tropas.em_campo:
		for unidade in tropa.unidades:
			if unidade.mira == 0:
				continue
			var alvo: Inimigo = indices.inimigo_por_id.get(unidade.mira)
			unidade.mira = 0
			if alvo == null:
				continue
			var ficha := unidade.ficha
			projeteis.lancar(unidade.pos, alvo.id, ficha.ataque, Fonte.de_linha(ficha.linha), ficha.velocidade_do_projetil)
			unidade.espera = Relogio.passos_de(ficha.intervalo)
	for inimigo in inimigos:
		if inimigo.mira == 0:
			continue
		var unidade: Unidade = indices.unidade_por_id.get(inimigo.mira)
		inimigo.mira = 0
		# Parado com mira, ele espera o intervalo para atirar.
		if unidade == null or inimigo.espera != 0:
			continue
		var ficha := inimigo.ficha
		projeteis.lancar_em_unidade(_mapa.ponto_do(inimigo), unidade.id, ficha.ataque, ficha.linha, ficha.velocidade_do_projetil)
		inimigo.espera = Relogio.passos_de(ficha.intervalo)


## Arqueiro inimigo (GDD §11.4) livre, com alguma unidade viva do jogador a até o raio dele em
## linha reta, da posição dele até ela (decisão #128): mira a mais próxima (empate, menor id), de
## tropa parada ou andando [C] (não atirar em quem recua é da N9c, #66), e por isso não anda neste
## passo. Só unidades: nunca a torre nem o castelo. Bloqueado, luta corpo a corpo com o bloqueador.
func _mirar_unidades(medidas: MedidasDoPasso, inimigos: Array[Inimigo]) -> void:
	for inimigo in inimigos:
		if not inimigo.ficha.a_distancia or inimigo.bloqueador != 0:
			continue
		medidas.preparar_grupos()
		inimigo.mira = _unidade_mais_proxima(medidas, _mapa.ponto_do(inimigo), inimigo.ficha.raio)


## O id da unidade viva mais próxima de `ponto` a até `raio` (empate, menor id); 0 se ninguém. As
## tropas inteiras longe demais são puladas pelo círculo das unidades.
static func _unidade_mais_proxima(medidas: MedidasDoPasso, ponto: Vector2, raio: float) -> int:
	var limite := raio + Mapa.FOLGA_DO_ALCANCE
	var escolhida: Unidade = null
	var menor := INF
	var paradas := medidas.paradas.size()
	for k in paradas + medidas.em_marcha.size():
		var grupo := medidas.paradas[k] if k < paradas else medidas.em_marcha[k - paradas]
		if grupo.centro.distance_to(ponto) - grupo.espalhamento > limite:
			continue
		for unidade in grupo.tropa.unidades:
			if unidade.vida <= 0.0:
				continue
			var distancia := unidade.pos.distance_to(ponto)
			if distancia > limite:
				continue
			if distancia < menor or (distancia == menor and unidade.id < escolhida.id):
				escolhida = unidade
				menor = distancia
	return escolhida.id if escolhida != null else 0


## Os inimigos, na ordem dos ids: o primeiro que encosta num arqueiro pronto é o de menor id.
func _mirar_quem_encostou(inimigos: Array[Inimigo], unidade_por_id: Dictionary) -> void:
	var contato := _fase.contato_corpo_a_corpo + Mapa.FOLGA_DO_ALCANCE
	for inimigo in inimigos:
		if inimigo.presa == 0 or inimigo.bloqueador != 0:
			continue
		var presa: Unidade = unidade_por_id.get(inimigo.presa)
		if presa == null or presa.mira != 0 or not _pronto(presa):
			continue
		if presa.pos.distance_to(_mapa.ponto_do(inimigo)) <= contato:
			presa.mira = inimigo.id


static func _pronto(unidade: Unidade) -> bool:
	return unidade.ficha.a_distancia and unidade.espera == 0 and unidade.vida > 0.0


static func _primeiro_ao_alcance(ordenados: Array[Inimigo], pontos: PackedVector2Array, ponto: Vector2, raio: float) -> Inimigo:
	var limite := raio + Mapa.FOLGA_DO_ALCANCE
	for k in ordenados.size():
		if ponto.distance_to(pontos[k]) <= limite:
			return ordenados[k]
	return null


## Todos os inimigos, do mais avançado (menor falta até o portão) para o menos; empate, menor id. A
## falta de cada um é calculada uma vez, antes de ordenar.
func _do_mais_avancado(inimigos: Array[Inimigo]) -> Array[Inimigo]:
	var faltas := PackedFloat64Array()
	var ordem: Array[int] = []
	for k in inimigos.size():
		faltas.append(_mapa.falta_para_o_portao(inimigos[k]))
		ordem.append(k)
	ordem.sort_custom(func(i: int, j: int) -> bool:
		if faltas[i] != faltas[j]:
			return faltas[i] < faltas[j]
		return inimigos[i].id < inimigos[j].id)
	var lista: Array[Inimigo] = []
	for k in ordem:
		lista.append(inimigos[k])
	return lista
