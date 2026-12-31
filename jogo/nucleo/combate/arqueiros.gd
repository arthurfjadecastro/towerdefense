class_name Arqueiros
extends RefCounted
## Os arqueiros (GDD §11.4, §5.5 e §5.6): atiram flechas, que voam pelos `Projeteis`, em vez de
## golpear. Quem atira mede em linha reta (decisões #65 e #128), e ninguém sai do lugar para
## atirar. A mira é decidida na etapa de bloqueios, com as posições do começo do passo, e vale só
## até o disparo, que sai depois do movimento, junto com o das torres [C]. Quem usa é o `Combate`.

var _mapa: Mapa
var _fase: FichaFase
## As vivas de uma tropa no raio do arqueiro inimigo da vez; a mesma lista o tempo todo.
var _candidatas: Array[Unidade] = []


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
##   Mudou em 26/12/2026, pedido do John (tropa de arqueiros levando flechas sem reagir): contra o
##   arqueiro inimigo o raio vale também a partir de qualquer arqueiro vivo da tropa (`_perto_de_alguma`), como
##   o dele, que mede até cada unidade. Antes, acertada na beirada, ninguém respondia.
## Escolhido a cada disparo, sem trava. E o arqueiro inimigo (`_mirar_unidades`). Os grupos são só
## das tropas paradas no ponto: o arqueiro de tropa em marcha não para nem atira, só ataca ao chegar
## (GDD v0.11, §7.3 e §11.5). `unidade_por_id` é o índice do passo, só para consulta.
##
## Mudou em 12/12/2026, pedido do John (#264): o arqueiro inimigo mira também as unidades das tropas em
## marcha no raio dele (`tropas`, para achar as em marcha; nulo, só as paradas).
## Mudou em 15/12/2026, pedido do John (#280): saiu o "para e atira" do arqueiro da tropa em marcha, que
## tinha entrado em 12/12/2026 (#264); a tropa segue inteira até o destino sem atirar.
func mirar(medidas: MedidasDoPasso, inimigos: Array[Inimigo], unidade_por_id: Dictionary, tropas: Tropas = null) -> void:
	var em_marcha: Array[Tropa] = []
	if tropas != null:
		for tropa in tropas.em_campo:
			if not tropa.unidades.is_empty() and not tropas.esta_no_ponto(tropa):
				em_marcha.append(tropa)
	_mirar_unidades(medidas, inimigos, em_marcha)
	_mirar_quem_encostou(inimigos, unidade_por_id)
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
				miradas = _miradas(medidas)
				preparado = true
			var alvo := _menos_mirado_em_linha_reta(ordenados, pontos, grupo, unidade.ficha.raio, miradas)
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
			# O alvo da flecha não muda no voo: a vantagem já vai no ataque dela.
			var ataque := ficha.ataque * Vantagem.no_dano(_fase, ficha, alvo.ficha)
			projeteis.lancar(unidade.pos, alvo.id, ataque, Fonte.de_unidade(ficha), ficha.velocidade_do_projetil)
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
		var ataque := inimigo.ataque * Vantagem.no_dano(_fase, ficha, unidade.ficha)
		projeteis.lancar_em_unidade(_mapa.ponto_do(inimigo), unidade.id, ataque, ficha.linha, ficha.velocidade_do_projetil, inimigo.id, inimigo.rota)
		inimigo.espera = Relogio.passos_de(ficha.intervalo)


## Arqueiro inimigo (GDD §11.4) livre, com alguma unidade viva do jogador a até o raio dele em
## linha reta, da posição dele até ela (decisão #128): mira uma delas e, por isso, não anda neste passo. De
## tropa parada no ponto ou em marcha (`em_marcha`; desde 12/12/2026, #264; GDD v0.11, §7.3: "o arqueiro
## inimigo atira nas unidades em marcha que estiverem no raio dele"; a que recua, §11.5, é uma delas). Só
## unidades: nunca a torre nem o castelo. Bloqueado, luta corpo a corpo com o bloqueador.
## Mudou em 16/12/2026, pedido do John (#280; decisões #290 e #292, GDD v0.11, §11.4): antes, cada um
## mirava a unidade mais próxima, e vários miravam a mesma; depois, os arqueiros livres, na ordem da lista
## `inimigos`, miram a unidade com menos arqueiros inimigos já mirando neste passo; empate, a mais próxima;
## empate, menor id. Com unidade livre no raio, dois nunca miram a mesma; sem ela, o arqueiro atira numa já
## mirada, a de menos miras. Um sozinho mira a mais próxima. A distribuição se refaz a cada passo, sem trava.
func _mirar_unidades(medidas: MedidasDoPasso, inimigos: Array[Inimigo], em_marcha: Array[Tropa] = []) -> void:
	var miras: Dictionary = {}
	for inimigo in inimigos:
		if inimigo.ficha.e_corpo_a_corpo() or inimigo.bloqueador != 0:
			continue
		var alvo := _unidade_menos_mirada(medidas, em_marcha, _mapa.ponto_do(inimigo), inimigo.ficha.raio, miras)
		inimigo.mira = alvo
		if alvo != 0:
			miras[alvo] = miras.get(alvo, 0) + 1


## O id da unidade viva a até `raio` de `ponto` com menos miras em `miras` (id -> quantas); empate, a mais
## próxima; empate, menor id; 0 se ninguém. As tropas paradas inteiras longe demais são puladas pelo
## círculo das unidades; a conta de cada candidata roda por inimigo, por tropa e por unidade em todo passo,
## por isso a comparação das candidatas aparece duas vezes, uma para as tropas paradas e outra para as em
## marcha, de propósito: repetida em vez de chamada, para não pagar uma chamada por candidata.
func _unidade_menos_mirada(medidas: MedidasDoPasso, em_marcha: Array[Tropa], ponto: Vector2, raio: float, miras: Dictionary) -> int:
	var limite := raio + Mapa.FOLGA_DO_ALCANCE
	var escolhida: Unidade = null
	var menos := 0
	var menor := INF
	for grupo in medidas.grupos:
		grupo.vivas_no_raio(ponto, limite, _candidatas)
		for unidade in _candidatas:
			var n: int = miras.get(unidade.id, 0)
			var distancia := unidade.pos.distance_to(ponto)
			if escolhida == null or n < menos or (n == menos and (distancia < menor or (distancia == menor and unidade.id < escolhida.id))):
				escolhida = unidade
				menos = n
				menor = distancia
	for tropa in em_marcha:
		for unidade in tropa.unidades:
			if not MedidasDoPasso.Grupo.viva_no_raio(unidade, ponto, limite):
				continue
			var n: int = miras.get(unidade.id, 0)
			var distancia := unidade.pos.distance_to(ponto)
			if escolhida == null or n < menos or (n == menos and (distancia < menor or (distancia == menor and unidade.id < escolhida.id))):
				escolhida = unidade
				menos = n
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


## Quantos arqueiros do jogador já miram cada inimigo neste passo. Só os das tropas paradas: em marcha
## ninguém mira (#280).
static func _miradas(medidas: MedidasDoPasso) -> Dictionary:
	var miradas: Dictionary = {}
	for grupo in medidas.grupos:
		for unidade in grupo.tropa.unidades:
			if unidade.mira != 0:
				miradas[unidade.mira] = miradas.get(unidade.mira, 0) + 1
	return miradas


## Entre os de `ordenados` (do mais avançado para o menos) a até `raio` do ponto do `grupo` em linha reta
## (`pontos` na mesma ordem), ou, arqueiro inimigo, de algum arqueiro dele, o com menos miras em `miradas`; empate, o mais avançado. Nulo se ninguém.
static func _menos_mirado_em_linha_reta(ordenados: Array[Inimigo], pontos: PackedVector2Array, grupo: MedidasDoPasso.Grupo, raio: float, miradas: Dictionary) -> Inimigo:
	var limite := raio + Mapa.FOLGA_DO_ALCANCE
	var escolhido: Inimigo = null
	var menor := 0
	for k in ordenados.size():
		if grupo.ponto.distance_to(pontos[k]) > limite and not _perto_de_alguma(ordenados[k], pontos[k], grupo, limite):
			continue
		var n: int = miradas.get(ordenados[k].id, 0)
		if escolhido == null or n < menor:
			escolhido = ordenados[k]
			menor = n
			if n == 0:
				break
	return escolhido


## O `inimigo`, em `ponto`, é arqueiro e está a até `limite` de algum arqueiro vivo do `grupo`. O corpo a
## corpo não conta: ele avança para lutar e esticaria o alcance de quem ficou no lugar.
static func _perto_de_alguma(inimigo: Inimigo, ponto: Vector2, grupo: MedidasDoPasso.Grupo, limite: float) -> bool:
	if not inimigo.ficha.a_distancia or not grupo.tem_viva_no_raio(ponto, limite):
		return false
	for unidade in grupo.tropa.unidades:
		if unidade.ficha.a_distancia and MedidasDoPasso.Grupo.viva_no_raio(unidade, ponto, limite):
			return true
	return false
