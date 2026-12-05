class_name Combate
extends RefCounted
## Combate (GDD §11 e §2.6): um bloqueador por inimigo, as ajudantes, a herança e a troca do
## bloqueio, e o excedente que para e ataca (decisão #64, em `Presas`). Muda o que é de combate
## (alvo, bloqueador, presa, espera, vida e a posição das unidades e de quem sai do caminho) e
## resolve as mortes. A `Partida` chama as etapas na ordem do passo.

## Um golpe do passo, guardado até todos baterem.
class Golpe:
	var dano: float
	## Golpe num inimigo: quem bateu, para o registro.
	var fonte := Fonte.Tipo.NENHUMA
	## Golpe numa unidade: a linha do inimigo que bateu.
	var linha_do_inimigo := -1

	func _init(valor: float) -> void:
		dano = valor


## Uma tropa parada no ponto, com o que o passo calcula dela uma vez.
class Parada:
	var tropa: Tropa
	## As unidades que podem bloquear neste passo: corpo a corpo, vivas, sem inimigo bloqueado.
	var aptas: Array[Unidade] = []
	var raio_das_aptas := 0.0
	## O maior raio entre todas as unidades: o alcance da tropa no registro do bloqueio.
	var alcance := 0.0
	## A distância a pé do ponto de defesa até o portão.
	var falta := 0.0
	## O ponto de defesa no mapa, e o quadrado da distância além da qual nada a alcança.
	var ponto: Vector2
	var longe_ao_quadrado := 0.0


var _mapa: Mapa
var _fase: FichaFase
var _economia: Economia
var _registro: Registro
var _eventos: Eventos
var _presas: Presas
## Os golpes do passo nos inimigos, ainda não aplicados: id do alvo -> os golpes, na ordem em que
## saíram. O dano de outra fonte (`somar_dano`) entra antes dos golpes corpo a corpo, e
## `trocar_golpes` aplica tudo junto e esvazia.
var _em_inimigos: Dictionary = {}


func _init(mapa: Mapa, fase: FichaFase, economia: Economia, registro: Registro, eventos: Eventos) -> void:
	_mapa = mapa
	_fase = fase
	_economia = economia
	_registro = registro
	_eventos = eventos
	_presas = Presas.new(mapa, fase, registro)


## Dano de outra fonte (as flechas) no acúmulo do passo: sai da vida junto com os golpes corpo a
## corpo, em `trocar_golpes`, e a morte é contada em `resolver_mortes`, como a de um golpe.
func somar_dano(inimigo: Inimigo, dano: float, fonte: Fonte.Tipo) -> void:
	var golpe := Golpe.new(dano)
	golpe.fonte = fonte
	_anotar(_em_inimigos, inimigo.id, golpe)


## Decide quem bloqueia quem (GDD §11.3): os inimigos livres, do mais avançado para o menos,
## ficam cada um com a unidade mais próxima entre as que podem bloqueá-lo. A ajudante também
## pode: ela larga o inimigo que ajudava, porque bloquear todo inimigo livre vem antes de
## concentrar. O bloqueado para de andar já neste passo, mesmo com o bloqueador longe. Depois,
## as unidades que sobraram livres ajudam, e o excedente corpo a corpo toma presa (decisão #64,
## em `Presas`). O inimigo com presa continua livre aqui: quem o alcança o bloqueia, e o
## alcance de quem saiu do caminho é medido pela posição real dele (`_ate_o_inimigo`).
## Roda em todo passo com todas as tropas e todos os inimigos, então o que não muda no passo é
## calculado uma vez: as tropas paradas, as unidades delas que podem bloquear e o maior raio entre
## elas; a distância até cada inimigo livre, uma vez por par (tropa, inimigo).
func decidir_bloqueios(tropas: Tropas, inimigos: Array[Inimigo]) -> void:
	_soltar_pendurados(tropas, inimigos)
	var por_id := _inimigos_por_id(inimigos)
	var paradas: Array[Parada] = []
	var portao := Posicao.no_castelo(_mapa.portao)
	for tropa in tropas.em_campo:
		if tropa.unidades.is_empty() or not tropas.esta_no_ponto(tropa):
			continue
		var parada := Parada.new()
		parada.tropa = tropa
		for unidade in tropa.unidades:
			parada.alcance = maxf(parada.alcance, unidade.ficha.raio)
			if _pode_bloquear(unidade) and not _e_bloqueadora(unidade, por_id):
				parada.aptas.append(unidade)
				parada.raio_das_aptas = maxf(parada.raio_das_aptas, unidade.ficha.raio)
		parada.falta = _mapa.distancia_a_pe(tropa.ponto_de_defesa, portao)
		parada.ponto = _mapa.ponto_de(tropa.ponto_de_defesa)
		var longe := maxf(parada.alcance, parada.raio_das_aptas) + Mapa.FOLGA_DO_ALCANCE
		parada.longe_ao_quadrado = longe * longe
		paradas.append(parada)
	var livres := _do_mais_avancado(inimigos, false)
	# A distância de cada inimigo livre (na ordem de `livres`) a cada tropa parada, a de
	# `_ate_o_inimigo`. A pé nunca é menos que em linha reta: quem está longe em linha reta fica com
	# INF, sem a conta a pé.
	var a_pe: Array[PackedFloat64Array] = []
	for inimigo in livres:
		var ponto := inimigo.pos if inimigo.fora_da_rota else _mapa.ponto_no_caminho(inimigo.rota, inimigo.s)
		var linha := PackedFloat64Array()
		for parada in paradas:
			if ponto.distance_squared_to(parada.ponto) > parada.longe_ao_quadrado:
				linha.append(INF)
			else:
				linha.append(_ate_o_inimigo(parada.tropa, parada.ponto, inimigo))
		a_pe.append(linha)
	_bloquear_livres(paradas, livres, a_pe, por_id)
	_distribuir_ajuda(paradas, inimigos)
	_presas.escolher(tropas, inimigos)
	_acompanhar_passagens(paradas, livres, a_pe)


## Os inimigos livres, do mais avançado para o menos, ficam cada um com a unidade mais próxima
## entre as que o alcançam.
func _bloquear_livres(paradas: Array[Parada], livres: Array[Inimigo], a_pe: Array[PackedFloat64Array], por_id: Dictionary) -> void:
	for j in livres.size():
		var inimigo := livres[j]
		var ponto := _mapa.ponto_do(inimigo)
		var escolhida: Unidade = null
		var menor := INF
		for i in paradas.size():
			var parada := paradas[i]
			if a_pe[j][i] > parada.raio_das_aptas + Mapa.FOLGA_DO_ALCANCE:
				continue
			for unidade in parada.aptas:
				# Quem já foi escolhida neste passo não está mais livre.
				if _e_bloqueadora(unidade, por_id) or not _no_raio(a_pe[j][i], unidade):
					continue
				var distancia := unidade.pos.distance_to(ponto)
				if distancia < menor or (distancia == menor and _vem_antes(unidade, escolhida)):
					escolhida = unidade
					menor = distancia
		if escolhida != null:
			escolhida.alvo = inimigo.id
			inimigo.bloqueador = escolhida.id
			_encerrar_passagem(inimigo, escolhida)


## Registro do bloqueio (H-05) [C]: o inimigo livre que esteve ao alcance de uma tropa parada e
## sai dele pelo lado do castelo (menos caminho até o portão que o ponto de defesa) sem ter sido
## bloqueado por ela passou por ela; conta uma vez por par (inimigo, tropa), na onda dele. Tropa
## que saiu de campo ou foi mandada andar antes disso não conta. O alcance é o maior raio entre as
## unidades dela, a pé do ponto de defesa, como o do bloqueio.
func _acompanhar_passagens(paradas: Array[Parada], livres: Array[Inimigo], a_pe: Array[PackedFloat64Array]) -> void:
	for j in livres.size():
		var inimigo := livres[j]
		if inimigo.bloqueador != 0:
			continue
		# Fora do caminho ele não passa por ninguém (o s não muda): só pode entrar no alcance.
		var fora := inimigo.fora_da_rota
		var falta := _mapa.falta_para_o_portao(inimigo)
		var dentro: Array[int] = []
		var saiu_para_o_castelo: Array[int] = []
		for i in paradas.size():
			if a_pe[j][i] <= paradas[i].alcance + Mapa.FOLGA_DO_ALCANCE:
				dentro.append(paradas[i].tropa.id)
			elif falta < paradas[i].falta:
				saiu_para_o_castelo.append(paradas[i].tropa.id)
		var seguem: Array[int] = []
		for id in inimigo.ao_alcance_de:
			if dentro.has(id) or fora:
				seguem.append(id)
			elif saiu_para_o_castelo.has(id):
				inimigo.passagens_encerradas.append(id)
				_registro.registrar_passagem_sem_bloqueio(inimigo.onda)
		for id in dentro:
			if not seguem.has(id) and not inimigo.passagens_encerradas.has(id):
				seguem.append(id)
		inimigo.ao_alcance_de = seguem


## O inimigo bloqueado por uma unidade não conta passagem pela tropa dela.
static func _encerrar_passagem(inimigo: Inimigo, bloqueadora: Unidade) -> void:
	inimigo.ao_alcance_de.erase(bloqueadora.tropa)
	if not inimigo.passagens_encerradas.has(bloqueadora.tropa):
		inimigo.passagens_encerradas.append(bloqueadora.tropa)


## Desempate de quem bloqueia, à mesma distância [C]: a livre antes da ajudante (que teria de
## largar o alvo); entre iguais, a de menor id.
static func _vem_antes(unidade: Unidade, escolhida: Unidade) -> bool:
	var livre := unidade.alvo == 0
	var escolhida_livre := escolhida.alvo == 0
	if livre != escolhida_livre:
		return livre
	return unidade.id < escolhida.id


## Ajuda (GDD §11.3, "concentrar vários no mesmo alvo"): a unidade corpo a corpo que continua
## livre depois dos bloqueios bate no inimigo bloqueado mais avançado ao alcance da tropa dela
## [C], sem virar a bloqueadora; assim as ajudantes de uma tropa concentram no mesmo alvo. Sem
## limite de ajudantes por inimigo ("sem limite de unidades por área").
func _distribuir_ajuda(paradas: Array[Parada], inimigos: Array[Inimigo]) -> void:
	# Ordenados só se alguma tropa tem quem ajudar.
	var bloqueados: Array[Inimigo] = []
	var ordenados := false
	for parada in paradas:
		var livres: Array[Unidade] = []
		for unidade in parada.aptas:
			if unidade.alvo == 0:
				livres.append(unidade)
		if livres.is_empty():
			continue
		if not ordenados:
			bloqueados = _do_mais_avancado(inimigos, true)
			ordenados = true
		if bloqueados.is_empty():
			return
		var a_pe: Array[float] = []
		for inimigo in bloqueados:
			a_pe.append(_ate_o_inimigo(parada.tropa, parada.ponto, inimigo))
		for unidade in livres:
			for j in bloqueados.size():
				if _no_raio(a_pe[j], unidade):
					unidade.alvo = bloqueados[j].id
					break


## O raio da unidade parte do ponto de defesa da tropa, não de onde ela está [C], e o corpo a
## corpo mede a pé (GDD §11.1): a tropa na vaga do lado alcança igual à do meio.
func ao_alcance(tropa: Tropa, unidade: Unidade, inimigo: Inimigo) -> bool:
	return _no_raio(_ate_o_inimigo(tropa, _mapa.ponto_de(tropa.ponto_de_defesa), inimigo), unidade)


## A distância da tropa ao inimigo que decide o alcance dela: no caminho, a pé do ponto de defesa
## (GDD §11.1); fora do caminho (decisão #64), em linha reta do ponto de defesa até a posição real
## dele [C]: é o círculo que o jogador vê ao selecionar a tropa. `ponto_da_tropa` é o ponto de
## defesa no mapa, já calculado.
func _ate_o_inimigo(tropa: Tropa, ponto_da_tropa: Vector2, inimigo: Inimigo) -> float:
	if inimigo.fora_da_rota:
		return ponto_da_tropa.distance_to(inimigo.pos)
	return _mapa.distancia_a_pe(tropa.ponto_de_defesa, _mapa.posicao_do(inimigo))


## `distancia`: do ponto de defesa da tropa da unidade até o inimigo, a de `_ate_o_inimigo`.
static func _no_raio(distancia: float, unidade: Unidade) -> bool:
	return distancia <= unidade.ficha.raio + Mapa.FOLGA_DO_ALCANCE


## Um passo de quem está fora do caminho (decisão #64): até a presa ou de volta ao caminho.
func mover_inimigos_fora_da_rota(tropas: Tropas, inimigos: Array[Inimigo]) -> void:
	_presas.mover(tropas, inimigos)


## Um passo de movimento das unidades. Com alvo, a unidade anda em linha reta até o contato com
## ele; sem alvo, para o seu lugar no bloco. O lugar anda junto com a tropa, e a unidade é pelo
## menos tão rápida quanto a tropa; sem alvo e fora do lugar ela se reagrupa mais rápido (fator da
## fase), senão quem ficou para trás nunca alcançaria o bloco em movimento.
func mover_unidades(tropas: Tropas, inimigos: Array[Inimigo]) -> void:
	var por_id := _inimigos_por_id(inimigos)
	for tropa in tropas.em_campo:
		var lugares := tropas.lugares(tropa)
		for i in tropa.unidades.size():
			var unidade := tropa.unidades[i]
			var passo := _passo_de(unidade.ficha)
			if por_id.has(unidade.alvo):
				unidade.pos = Mapa.aproximar(unidade.pos, _mapa.ponto_do(por_id[unidade.alvo]), passo, _fase.contato_corpo_a_corpo)
			else:
				unidade.pos = Mapa.aproximar(unidade.pos, lugares[i], passo * _fase.fator_de_reagrupamento)


## Troca de golpes do passo (GDD §11.5 a §11.7). A espera de todos diminui, em combate ou fora
## dele. Primeiro o revide. Bate quem tem par (a unidade, o seu alvo; o inimigo, o seu bloqueador
## ou, sem ele, a sua presa), está em contato com ele e tem a espera zerada; todo golpe acerta. O dano é somado por alvo, junto com o de
## `somar_dano`, e só descontado depois que todos bateram: dois que se matam no mesmo passo
## morrem os dois.
func trocar_golpes(tropas: Tropas, inimigos: Array[Inimigo]) -> void:
	var unidades := _unidades_em_campo(tropas)
	for unidade in unidades:
		unidade.espera = maxi(0, unidade.espera - 1)
	for inimigo in inimigos:
		inimigo.espera = maxi(0, inimigo.espera - 1)
	var inimigo_por_id := _inimigos_por_id(inimigos)
	var unidade_por_id := _unidades_por_id(unidades)
	_revidar(inimigos, unidade_por_id)
	# Id da unidade -> os golpes que ela levou neste passo, na ordem em que saíram.
	var em_unidades: Dictionary = {}
	for unidade in unidades:
		var alvo: Inimigo = inimigo_por_id.get(unidade.alvo)
		if alvo != null and unidade.espera == 0 and _em_contato(unidade, alvo):
			var golpe := Golpe.new(Dano.por_golpe(unidade.ficha.ataque, alvo.ficha.defesa))
			golpe.fonte = Fonte.de_linha(unidade.ficha.linha)
			_anotar(_em_inimigos, alvo.id, golpe)
			unidade.espera = Relogio.passos_de(unidade.ficha.intervalo)
	for inimigo in inimigos:
		# O bloqueado bate só no bloqueador; a presa só existe sem bloqueador.
		var alvo: Unidade = unidade_por_id.get(inimigo.bloqueador if inimigo.bloqueador != 0 else inimigo.presa)
		if alvo != null and inimigo.espera == 0 and _em_contato(alvo, inimigo):
			var golpe := Golpe.new(Dano.por_golpe(inimigo.ficha.ataque, alvo.ficha.defesa))
			golpe.linha_do_inimigo = inimigo.ficha.linha
			_anotar(em_unidades, alvo.id, golpe)
			inimigo.espera = Relogio.passos_de(inimigo.ficha.intervalo)
	for inimigo in inimigos:
		if _em_inimigos.has(inimigo.id):
			_aplicar_no_inimigo(inimigo, _em_inimigos[inimigo.id])
	_em_inimigos = {}
	for unidade in unidades:
		if em_unidades.has(unidade.id):
			_aplicar_na_unidade(unidade, em_unidades[unidade.id])


## Revide [C]: a unidade corpo a corpo livre que é presa de um inimigo em contato com ela passa a
## bloqueá-lo no passo do contato, mesmo fora do alcance do ponto de defesa: ninguém apanha parado
## sem responder.
func _revidar(inimigos: Array[Inimigo], unidade_por_id: Dictionary) -> void:
	for inimigo in inimigos:
		if inimigo.bloqueador != 0 or inimigo.presa == 0:
			continue
		var presa: Unidade = unidade_por_id.get(inimigo.presa)
		if presa != null and presa.alvo == 0 and _pode_bloquear(presa) and _em_contato(presa, inimigo):
			presa.alvo = inimigo.id
			inimigo.bloqueador = presa.id
			inimigo.presa = 0
			_encerrar_passagem(inimigo, presa)


## Quem tem vida zerada sai antes da chegada: morrer no passo em que chegaria não tira vida.
## Primeiro os inimigos, depois as unidades e, por fim, as tropas que ficaram vazias. É o único
## lugar que conta mortes, seja qual for a via que zerou a vida: pela fonte do último dano.
func resolver_mortes(tropas: Tropas, inimigos: Array[Inimigo]) -> void:
	var mortos: Array[Inimigo] = []
	for inimigo in inimigos:
		if inimigo.vida <= 0.0:
			mortos.append(inimigo)
	for inimigo in mortos:
		inimigos.erase(inimigo)
		soltar_bloqueador(tropas, inimigo)
		_economia.receber_abate(inimigo.ficha.comida_por_abate, inimigo.ficha.ouro_por_abate)
		_registro.registrar_abate_por_fonte(inimigo.fonte_do_ultimo_dano)
		_eventos.emitir(Evento.Tipo.INIMIGO_MORREU, inimigo.id, inimigo.rota, maxi(0, inimigo.ficha.comida_por_abate))
	for unidade in tropas.retirar_mortas():
		_passar_o_bloqueio(tropas, inimigos, unidade)
		_economia.receber_retorno(Economia.parte_de(unidade.ficha.custo_comida, _fase.retorno_por_unidade_morta))
		_registro.registrar_unidade_perdida(unidade.ficha.linha, unidade.linha_do_ultimo_dano)
		_eventos.emitir(Evento.Tipo.UNIDADE_MORREU, 0, -1, unidade.id)
	for tropa in tropas.retirar_vazias():
		_eventos.emitir(Evento.Tipo.TROPA_ELIMINADA, 0, -1, tropa.id)


## O inimigo saiu (morreu): quem o bloqueava fica sem alvo e volta para o seu lugar.
func soltar_bloqueador(tropas: Tropas, inimigo: Inimigo) -> void:
	for tropa in tropas.em_campo:
		for unidade in tropa.unidades:
			if unidade.alvo == inimigo.id:
				unidade.alvo = 0


## A ordem do jogador encerra o combate da tropa (GDD §11.2 e §11.5): as unidades ficam sem
## alvo e os inimigos que elas bloqueavam ficam livres. A espera de cada um não é mexida.
func soltar_tropa(tropa: Tropa, inimigos: Array[Inimigo]) -> void:
	for unidade in tropa.unidades:
		unidade.alvo = 0
		soltar_bloqueado(inimigos, unidade)


## Herança (GDD §11.3): morta a bloqueadora, a ajudante do inimigo mais próxima dele em linha
## reta (empate, menor id) vira a bloqueadora no mesmo passo, e ele não fica um passo livre. A
## espera dela continua. Sem ajudante, ele fica livre.
func _passar_o_bloqueio(tropas: Tropas, inimigos: Array[Inimigo], morta: Unidade) -> void:
	for inimigo in inimigos:
		if inimigo.bloqueador != morta.id:
			continue
		var ponto := _mapa.ponto_do(inimigo)
		var herdeira: Unidade = null
		var menor := INF
		for tropa in tropas.em_campo:
			for unidade in tropa.unidades:
				if unidade.alvo != inimigo.id:
					continue
				var distancia := unidade.pos.distance_to(ponto)
				if distancia < menor or (distancia == menor and unidade.id < herdeira.id):
					herdeira = unidade
					menor = distancia
		inimigo.bloqueador = 0
		if herdeira != null:
			inimigo.bloqueador = herdeira.id
			_encerrar_passagem(inimigo, herdeira)


## A ordem do jogador soltou a unidade: o inimigo que ela bloqueava fica livre e, se ninguém o
## bloquear no passo seguinte, volta a andar.
func soltar_bloqueado(inimigos: Array[Inimigo], unidade: Unidade) -> void:
	for inimigo in inimigos:
		if inimigo.bloqueador == unidade.id:
			inimigo.bloqueador = 0


## Guarda contra vínculo pendurado: a unidade cujo alvo não está mais entre os inimigos fica
## livre, e o inimigo cujo bloqueador não está mais em campo também. A ajudante de um inimigo que
## ficou sem bloqueador também fica livre: só se ajuda contra inimigo bloqueado.
func _soltar_pendurados(tropas: Tropas, inimigos: Array[Inimigo]) -> void:
	var inimigo_por_id := _inimigos_por_id(inimigos)
	var unidades := _unidades_em_campo(tropas)
	var unidade_por_id := _unidades_por_id(unidades)
	for inimigo in inimigos:
		if inimigo.bloqueador != 0 and not unidade_por_id.has(inimigo.bloqueador):
			inimigo.bloqueador = 0
	for unidade in unidades:
		if unidade.alvo == 0:
			continue
		var alvo: Inimigo = inimigo_por_id.get(unidade.alvo)
		if alvo == null or alvo.bloqueador == 0:
			unidade.alvo = 0


func _em_contato(unidade: Unidade, inimigo: Inimigo) -> bool:
	return unidade.pos.distance_to(_mapa.ponto_do(inimigo)) <= _fase.contato_corpo_a_corpo + Mapa.FOLGA_DO_ALCANCE


static func _anotar(golpes_por_alvo: Dictionary, id_do_alvo: int, golpe: Golpe) -> void:
	if not golpes_por_alvo.has(id_do_alvo):
		golpes_por_alvo[id_do_alvo] = []
	golpes_por_alvo[id_do_alvo].append(golpe)


## Desconta a soma dos golpes e anota a fonte do último. O registro conta, por fonte, só o que
## de fato saiu da vida.
func _aplicar_no_inimigo(inimigo: Inimigo, golpes: Array) -> void:
	var restante := maxf(inimigo.vida, 0.0)
	for golpe: Golpe in golpes:
		inimigo.vida -= golpe.dano
		var descontado := minf(golpe.dano, restante)
		restante -= descontado
		_registro.registrar_dano_por_fonte(golpe.fonte, descontado)
	var ultimo: Golpe = golpes.back()
	inimigo.fonte_do_ultimo_dano = ultimo.fonte


func _aplicar_na_unidade(unidade: Unidade, golpes: Array) -> void:
	for golpe: Golpe in golpes:
		unidade.vida -= golpe.dano
	var ultimo: Golpe = golpes.back()
	unidade.linha_do_ultimo_dano = ultimo.linha_do_inimigo


## Todas as unidades em campo, na ordem das tropas e, dentro delas, das unidades.
static func _unidades_em_campo(tropas: Tropas) -> Array[Unidade]:
	var lista: Array[Unidade] = []
	for tropa in tropas.em_campo:
		lista.append_array(tropa.unidades)
	return lista


## Só bloqueia (e só ajuda) quem está vivo e tem capacidade de bloqueio: é o corpo a corpo.
func _pode_bloquear(unidade: Unidade) -> bool:
	return unidade.vida > 0.0 and unidade.ficha.bloqueio >= 1


## Uma unidade segura um inimigo por vez (todas as fichas do Marco 1 têm bloqueio 0 ou 1). Ter
## alvo não basta: a ajudante tem alvo e não é a bloqueadora dele.
static func _e_bloqueadora(unidade: Unidade, inimigo_por_id: Dictionary) -> bool:
	var alvo: Inimigo = inimigo_por_id.get(unidade.alvo)
	return alvo != null and alvo.bloqueador == unidade.id


## Os inimigos sem bloqueador (ou, com `bloqueados`, só os que têm), do mais avançado (menor
## distância até o portão) para o menos; empate, menor id.
func _do_mais_avancado(inimigos: Array[Inimigo], bloqueados: bool) -> Array[Inimigo]:
	var lista: Array[Inimigo] = []
	for inimigo in inimigos:
		if (inimigo.bloqueador != 0) == bloqueados:
			lista.append(inimigo)
	# A falta de cada um, uma vez, antes de ordenar; só para consulta por id.
	var faltas: Dictionary = {}
	for inimigo in lista:
		faltas[inimigo.id] = _mapa.falta_para_o_portao(inimigo)
	lista.sort_custom(func(a: Inimigo, b: Inimigo) -> bool:
		var falta_a: float = faltas[a.id]
		var falta_b: float = faltas[b.id]
		if falta_a != falta_b:
			return falta_a < falta_b
		return a.id < b.id)
	return lista


## Só para consulta por id; nunca percorrido.
func _inimigos_por_id(inimigos: Array[Inimigo]) -> Dictionary:
	var por_id: Dictionary = {}
	for inimigo in inimigos:
		por_id[inimigo.id] = inimigo
	return por_id


## Só para consulta por id; nunca percorrido.
static func _unidades_por_id(unidades: Array[Unidade]) -> Dictionary:
	var por_id: Dictionary = {}
	for unidade in unidades:
		por_id[unidade.id] = unidade
	return por_id


## Distância que quem tem esta ficha anda num passo.
func _passo_de(ficha: FichaUnidade) -> float:
	return ficha.velocidade * _fase.velocidade_base * Relogio.DURACAO_DO_PASSO
