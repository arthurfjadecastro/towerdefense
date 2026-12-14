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
## - Bloqueando (GDD §5.6, "Alcançado, vira o bloqueador daquele inimigo"; decidido no #146, opção
##   B; o vínculo nasce no revide do `Combate`): mira o inimigo que segura, mesmo com outros
##   encostados nele.
## - Alcançado sem bloquear ainda: com um inimigo em contato que o tem como presa, mira esse
##   inimigo; com vários, o de menor id [C]. Vale no passo em que ele ainda não o segura: o revide,
##   que cria o bloqueio, vem no fim do passo, e o que ele segurava pode ter acabado de morrer.
## - Senão, entre os que estão a até o raio dele, em linha reta do ponto de defesa da tropa, de
##   qualquer rota (#145, opção C), o com menos flechas já miradas no passo; empate, o mais avançado
##   (menor falta até o portão; empate, menor id). Combate distribuído, #264 (antes, o mais avançado).
## Escolhido a cada disparo, sem trava. E o arqueiro inimigo (`_mirar_unidades`). Os grupos são só
## das tropas paradas no ponto: o arqueiro de tropa em marcha não atira, e ninguém mira nela.
## `unidade_por_id` é o índice do passo, só para consulta.
##
## Mudou em 12/12/2026, pedido do John (#264): o arqueiro da tropa em marcha para e atira assim que um
## inimigo entra no raio dele (`_mirar_em_marcha`), e o arqueiro inimigo mira também as unidades das
## tropas em marcha no raio dele.
func mirar(medidas: MedidasDoPasso, inimigos: Array[Inimigo], unidade_por_id: Dictionary, tropas: Tropas = null) -> void:
	var em_marcha: Array[Tropa] = []
	if tropas != null:
		for tropa in tropas.em_campo:
			if not tropa.unidades.is_empty() and not tropas.esta_no_ponto(tropa):
				em_marcha.append(tropa)
			else:
				for unidade in tropa.unidades:
					unidade.atirando_parado = false
	_mirar_unidades(medidas, inimigos, em_marcha)
	_mirar_quem_encostou(inimigos, unidade_por_id)
	_mirar_em_marcha(em_marcha, inimigos)
	# O arqueiro só tem alvo quando bloqueia: mira o inimigo que segura.
	for grupo in medidas.grupos:
		for unidade in grupo.tropa.unidades:
			if _pronto(unidade) and unidade.mira == 0 and unidade.alvo != 0:
				unidade.mira = unidade.alvo
	# Mudou em 14/12/2026, pedido do John (#264, combate distribuído): antes, todos miravam o mais
	# avançado ao alcance; depois, cada um mira o ao alcance com menos flechas já miradas no passo
	# (empate, o mais avançado), e as flechas se espalham.
	# Ordenados, com o ponto de cada um, e as miras contadas, só se algum arqueiro vai atirar.
	var ordenados: Array[Inimigo] = []
	var pontos := PackedVector2Array()
	var miradas: Dictionary = {}
	var preparado := false
	for grupo in medidas.grupos:
		for unidade in grupo.tropa.unidades:
			if not _pronto(unidade) or unidade.mira != 0:
				continue
			if not preparado:
				ordenados = _mapa.do_mais_avancado(inimigos)
				for inimigo in ordenados:
					pontos.append(_mapa.ponto_do(inimigo))
				miradas = _miradas(medidas, em_marcha)
				preparado = true
			var alvo := _menos_mirado_em_linha_reta(ordenados, pontos, grupo.ponto, unidade.ficha.raio, miradas)
			if alvo != null:
				unidade.mira = alvo.id
				miradas[alvo.id] = miradas.get(alvo.id, 0) + 1


## Disparo do passo: cada arqueiro com mira lança uma flecha da posição dele contra ela, com o
## ataque da ficha, e a espera volta ao intervalo; primeiro os do jogador, depois os inimigos. A
## mira se apaga: a do passo seguinte é decidida de novo.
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
		projeteis.lancar_em_unidade(_mapa.ponto_do(inimigo), unidade.id, inimigo.ataque, ficha.linha, ficha.velocidade_do_projetil, inimigo.id, inimigo.rota)
		inimigo.espera = Relogio.passos_de(ficha.intervalo)


## Arqueiro inimigo (GDD §11.4) livre, com alguma unidade viva do jogador a até o raio dele em
## linha reta, da posição dele até ela (decisão #128): mira a mais próxima (empate, menor id), e
## por isso não anda neste passo. Só de tropa parada no ponto: na tropa em marcha ele não atira
## (decidido no #156, opção A; a que recua, decisão #66, é uma delas). Só unidades: nunca a torre
## nem o castelo.
## Bloqueado, luta corpo a corpo com o bloqueador.
func _mirar_unidades(medidas: MedidasDoPasso, inimigos: Array[Inimigo], em_marcha: Array[Tropa] = []) -> void:
	for inimigo in inimigos:
		if inimigo.ficha.e_corpo_a_corpo() or inimigo.bloqueador != 0:
			continue
		var ponto := _mapa.ponto_do(inimigo)
		inimigo.mira = _unidade_mais_proxima(medidas, ponto, inimigo.ficha.raio)
		if not em_marcha.is_empty():
			inimigo.mira = _mais_proxima_com_as_em_marcha(inimigo.mira, medidas, em_marcha, ponto, inimigo.ficha.raio)


## A mira `atual` (entre as tropas paradas) ou uma unidade viva de tropa em marcha mais perto de `ponto`, a
## até `raio` (empate, menor id).
static func _mais_proxima_com_as_em_marcha(atual: int, medidas: MedidasDoPasso, em_marcha: Array[Tropa], ponto: Vector2, raio: float) -> int:
	var limite := raio + Mapa.FOLGA_DO_ALCANCE
	var escolhida := atual
	var menor := INF
	if atual != 0:
		for grupo in medidas.grupos:
			for unidade in grupo.tropa.unidades:
				if unidade.id == atual:
					menor = unidade.pos.distance_to(ponto)
	for tropa in em_marcha:
		for unidade in tropa.unidades:
			if unidade.vida <= 0.0:
				continue
			var distancia := unidade.pos.distance_to(ponto)
			if distancia <= limite and (distancia < menor or (distancia == menor and unidade.id < escolhida)):
				escolhida = unidade.id
				menor = distancia
	return escolhida


## Arqueiros das tropas em marcha: com um inimigo a até o raio dele, em linha reta da posição dele, o
## arqueiro para (`Unidade.atirando_parado`) e, pronto, mira o mais avançado entre eles (empate, menor
## id). Sem ninguém no raio, volta a acompanhar a tropa.
func _mirar_em_marcha(em_marcha: Array[Tropa], inimigos: Array[Inimigo]) -> void:
	if em_marcha.is_empty():
		return
	var ordenados := _mapa.do_mais_avancado(inimigos)
	for tropa in em_marcha:
		for unidade in tropa.unidades:
			unidade.atirando_parado = false
			if unidade.vida <= 0.0 or unidade.ficha.e_corpo_a_corpo():
				continue
			var limite := unidade.ficha.raio + Mapa.FOLGA_DO_ALCANCE
			for inimigo in ordenados:
				if inimigo.vida > 0.0 and unidade.pos.distance_to(_mapa.ponto_do(inimigo)) <= limite:
					unidade.atirando_parado = true
					if _pronto(unidade) and unidade.mira == 0:
						unidade.mira = inimigo.id
					break


## O id da unidade viva mais próxima de `ponto` a até `raio` (empate, menor id); 0 se ninguém. As
## tropas inteiras longe demais são puladas pelo círculo das unidades.
static func _unidade_mais_proxima(medidas: MedidasDoPasso, ponto: Vector2, raio: float) -> int:
	var limite := raio + Mapa.FOLGA_DO_ALCANCE
	var escolhida: Unidade = null
	var menor := INF
	for grupo in medidas.grupos:
		var candidata := grupo.mais_proxima_no_raio(ponto, limite)
		if candidata == null:
			continue
		var distancia := candidata.pos.distance_to(ponto)
		if distancia < menor or (distancia == menor and candidata.id < escolhida.id):
			escolhida = candidata
			menor = distancia
	return escolhida.id if escolhida != null else 0


## Os inimigos, na ordem dos ids: o primeiro que encosta num arqueiro pronto é o de menor id. O
## que já bloqueia outro mira esse outro (`mirar`).
func _mirar_quem_encostou(inimigos: Array[Inimigo], unidade_por_id: Dictionary) -> void:
	for inimigo in inimigos:
		if inimigo.presa == 0 or inimigo.bloqueador != 0:
			continue
		var presa: Unidade = unidade_por_id.get(inimigo.presa)
		if presa == null or presa.mira != 0 or presa.alvo != 0 or not _pronto(presa):
			continue
		if MedidasDoPasso.em_contato(_fase, presa, _mapa.ponto_do(inimigo)):
			presa.mira = inimigo.id


static func _pronto(unidade: Unidade) -> bool:
	return unidade.ficha.a_distancia and unidade.espera == 0 and unidade.vida > 0.0


## Quantos arqueiros do jogador já miram cada inimigo neste passo (tropas paradas e em marcha).
static func _miradas(medidas: MedidasDoPasso, em_marcha: Array[Tropa]) -> Dictionary:
	var miradas: Dictionary = {}
	var tropas: Array[Tropa] = em_marcha.duplicate()
	for grupo in medidas.grupos:
		tropas.append(grupo.tropa)
	for tropa in tropas:
		for unidade in tropa.unidades:
			if unidade.mira != 0:
				miradas[unidade.mira] = miradas.get(unidade.mira, 0) + 1
	return miradas


## Entre os de `ordenados` (do mais avançado para o menos) a até `raio` de `ponto` em linha reta
## (`pontos` na mesma ordem), o com menos miras em `miradas`; empate, o mais avançado. Nulo se ninguém.
static func _menos_mirado_em_linha_reta(ordenados: Array[Inimigo], pontos: PackedVector2Array, ponto: Vector2, raio: float, miradas: Dictionary) -> Inimigo:
	var limite := raio + Mapa.FOLGA_DO_ALCANCE
	var escolhido: Inimigo = null
	var menor := 0
	for k in ordenados.size():
		if ponto.distance_to(pontos[k]) > limite:
			continue
		var n: int = miradas.get(ordenados[k].id, 0)
		if escolhido == null or n < menor:
			escolhido = ordenados[k]
			menor = n
			if n == 0:
				break
	return escolhido
