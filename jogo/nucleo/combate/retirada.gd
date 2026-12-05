class_name Retirada
extends RefCounted
## A retirada e a luta no caminho. Retirada (GDD §11.5): a ordem de mover encerra o combate da
## tropa e solta os inimigos que tinham vínculo com ela (`Tropa.recuando_de`); a tropa e eles se
## ignoram, "assim a retirada sempre funciona" (decisões #66 e #129, opção A). Sem lentidão, ataque
## de oportunidade, custo ou recarga: a ordem não mexe na espera de ninguém nem no andar da tropa.
## Enquanto ela anda, ninguém sai da lista por distância. Chegar não apaga a lista (decisões do
## controlador na revisão [C]): parada no ponto, cada um sai quando sai do alcance dela ou quando
## outra tropa o pega ("a não ser que outra unidade entre no raio dele"), em `podar`. Quem morre
## ou chega ao castelo sai sempre. Luta no caminho (GDD §5.3): a tropa que anda e encontra outro
## inimigo para e luta, e só depois segue (`marcar_quem_luta`). Quem usa é o `Combate`.

var _mapa: Mapa
var _fase: FichaFase


func _init(mapa: Mapa, fase: FichaFase) -> void:
	_mapa = mapa
	_fase = fase


## A ordem do jogador (GDD §11.2 e §11.5): as unidades ficam sem alvo, os inimigos que elas
## bloqueavam ficam livres e quem tinha unidade dela como presa a esquece. Os que tinham vínculo
## com ela entram em `recuando_de`, sem apagar os de antes [C]. A ordem para onde ela já está
## também encerra o combate: os que estavam ao alcance continuam ignorados até sair dele.
func soltar(tropa: Tropa, inimigos: Array[Inimigo]) -> void:
	# Chaves inteiras, só consultadas.
	var da_tropa: Dictionary = {}
	var alvos: Dictionary = {}
	for unidade in tropa.unidades:
		da_tropa[unidade.id] = true
		if unidade.alvo != 0:
			alvos[unidade.alvo] = true
	var ponto := _mapa.ponto_de(tropa.posicao)
	var raio_dos_arqueiros := _maior_raio(tropa, true)
	var raio_do_corpo_a_corpo := _maior_raio(tropa, false)
	for inimigo in inimigos:
		# Vínculo [C]: bloqueado ou ajudado por unidade dela, com presa nela, ou ao alcance.
		var vinculo := da_tropa.has(inimigo.bloqueador) or da_tropa.has(inimigo.presa) or alvos.has(inimigo.id)
		if not tropa.recua_de(inimigo.id) and (vinculo or _ao_alcance(tropa, inimigo, _mapa.ponto_do(inimigo), ponto, raio_dos_arqueiros, raio_do_corpo_a_corpo)):
			tropa.recuar_de(inimigo.id)
		if da_tropa.has(inimigo.bloqueador):
			inimigo.bloqueador = 0
		if da_tropa.has(inimigo.presa):
			inimigo.presa = 0
	for unidade in tropa.unidades:
		unidade.alvo = 0
	tropa.lutando_no_caminho = false


## No começo da decisão de bloqueios, logo depois de montar as medidas: a tropa parada no ponto
## tira da lista quem saiu de campo, quem está engajado com outra tropa [C] (`_com_outra_tropa`)
## e quem saiu do alcance dela. Andando, ninguém sai da lista por isso. Os vínculos olhados são os
## do passo anterior; as posições, as do começo do passo.
func podar(medidas: MedidasDoPasso, inimigo_por_id: Dictionary, unidade_por_id: Dictionary) -> void:
	# Uma vez por passo, por inimigo da lista: o ponto dele e, se arqueiro, os ids das tropas com
	# unidade viva no raio dele.
	var pontos: Dictionary = {}
	var tropas_no_raio: Dictionary = {}
	for grupo in medidas.grupos:
		var tropa := grupo.tropa
		var lista := tropa.recuando_de
		if not grupo.no_ponto or lista.is_empty():
			continue
		medidas.preparar_grupos()
		var raio_dos_arqueiros := _maior_raio(tropa, true)
		var raio_do_corpo_a_corpo := _maior_raio(tropa, false)
		# A medida mais barata primeiro, aqui mesmo: a dos arqueiros dela, em linha reta.
		var limite_dos_arqueiros := raio_dos_arqueiros + Mapa.FOLGA_DO_ALCANCE if raio_dos_arqueiros >= 0.0 else -1.0
		for k in range(lista.size() - 1, -1, -1):
			var id := lista[k]
			var inimigo: Inimigo = inimigo_por_id.get(id)
			if inimigo == null:
				tropa.deixar_de_recuar(id)
				continue
			var ponto_dele: Vector2 = pontos.get(id, Vector2.INF)
			if ponto_dele == Vector2.INF:
				ponto_dele = _mapa.ponto_do(inimigo)
				pontos[id] = ponto_dele
			var ao_alcance := grupo.ponto.distance_to(ponto_dele) <= limite_dos_arqueiros
			if not ao_alcance:
				ao_alcance = _ao_alcance(tropa, inimigo, ponto_dele, grupo.ponto, -1.0, raio_do_corpo_a_corpo, grupo)
			# Só pode estar engajado com outra tropa quem está bloqueado, tem presa ou atira.
			var pode_estar_engajado := inimigo.bloqueador != 0 or inimigo.presa != 0 or inimigo.ficha.a_distancia
			if not ao_alcance or (pode_estar_engajado and _com_outra_tropa(tropa, inimigo, ponto_dele, medidas, unidade_por_id, tropas_no_raio)):
				tropa.deixar_de_recuar(id)


## Outra tropa o pegou (GDD §11.5, "a não ser que outra unidade entre no raio dele") [C]: ele está
## bloqueado por unidade de outra tropa, tem presa em unidade de outra tropa, ou é arqueiro inimigo
## livre com unidade viva de outra tropa no raio dele, que não recua dele (é nela que ele atira).
func _com_outra_tropa(tropa: Tropa, inimigo: Inimigo, ponto_dele: Vector2, medidas: MedidasDoPasso, unidade_por_id: Dictionary, tropas_no_raio: Dictionary) -> bool:
	var bloqueadora: Unidade = unidade_por_id.get(inimigo.bloqueador)
	if bloqueadora != null and bloqueadora.tropa != tropa.id:
		return true
	var presa: Unidade = unidade_por_id.get(inimigo.presa)
	if presa != null and presa.tropa != tropa.id:
		return true
	if not inimigo.ficha.a_distancia or inimigo.bloqueador != 0:
		return false
	if not tropas_no_raio.has(inimigo.id):
		tropas_no_raio[inimigo.id] = _tropas_no_raio(medidas, inimigo, ponto_dele)
	for id: int in tropas_no_raio[inimigo.id]:
		if id != tropa.id and not medidas.grupos[medidas.indice_da_tropa(id)].tropa.recua_de(inimigo.id):
			return true
	return false


## Os ids das tropas com unidade viva a até o raio do inimigo, em linha reta; as tropas longe são
## puladas pelo círculo das unidades.
func _tropas_no_raio(medidas: MedidasDoPasso, inimigo: Inimigo, ponto: Vector2) -> Array[int]:
	medidas.preparar_grupos()
	var limite := inimigo.ficha.raio + Mapa.FOLGA_DO_ALCANCE
	var ids: Array[int] = []
	for grupo in medidas.grupos:
		if grupo.centro.distance_to(ponto) - grupo.espalhamento > limite:
			continue
		for unidade in grupo.tropa.unidades:
			if unidade.vida > 0.0 and unidade.pos.distance_to(ponto) <= limite:
				ids.append(grupo.tropa.id)
				break
	return ids


## A tropa fora do ponto de defesa em combate não anda (controle coletivo, GDD §5.3) [C]: para
## enquanto alguma unidade dela tem alvo (bloqueia, ajuda, revida), algum arqueiro vivo dela tem
## um inimigo a até o raio dele, em linha reta de onde ela está, ou uma unidade dela é presa de um
## inimigo encostado nela (ela não abandona quem apanha). Quem ela soltou e de quem recua não
## conta. Depois das decisões do passo; sem nada disso, ela volta a andar no mesmo passo.
func marcar_quem_luta(medidas: MedidasDoPasso, inimigos: Array[Inimigo], unidade_por_id: Dictionary) -> void:
	var em_marcha := false
	for grupo in medidas.grupos:
		grupo.tropa.lutando_no_caminho = false
		em_marcha = em_marcha or not grupo.no_ponto
	if not em_marcha:
		return
	# O ponto de cada inimigo, só se alguma tropa em marcha tem arqueiro.
	var pontos := PackedVector2Array()
	var mediu := false
	for grupo in medidas.grupos:
		if grupo.no_ponto:
			continue
		var tropa := grupo.tropa
		var raio_dos_arqueiros := -1.0
		for unidade in tropa.unidades:
			if unidade.alvo != 0:
				tropa.lutando_no_caminho = true
				break
			if unidade.ficha.a_distancia and unidade.vida > 0.0:
				raio_dos_arqueiros = maxf(raio_dos_arqueiros, unidade.ficha.raio)
		if tropa.lutando_no_caminho or raio_dos_arqueiros < 0.0:
			continue
		if not mediu:
			for inimigo in inimigos:
				pontos.append(_mapa.ponto_do(inimigo))
			mediu = true
		var limite := raio_dos_arqueiros + Mapa.FOLGA_DO_ALCANCE
		for k in inimigos.size():
			if grupo.ponto.distance_to(pontos[k]) <= limite and not tropa.recua_de(inimigos[k].id):
				tropa.lutando_no_caminho = true
				break
	var contato := _fase.contato_corpo_a_corpo + Mapa.FOLGA_DO_ALCANCE
	for inimigo in inimigos:
		if inimigo.presa == 0 or inimigo.bloqueador != 0:
			continue
		var presa: Unidade = unidade_por_id.get(inimigo.presa)
		if presa != null and presa.pos.distance_to(_mapa.ponto_do(inimigo)) <= contato:
			var i := medidas.indice_da_tropa(presa.tropa)
			if i >= 0 and not medidas.grupos[i].no_ponto:
				medidas.grupos[i].tropa.lutando_no_caminho = true


## O inimigo saiu de campo (morreu ou chegou ao castelo): nenhuma tropa recua mais dele.
static func esquecer(tropas: Tropas, inimigo: Inimigo) -> void:
	for tropa in tropas.em_campo:
		tropa.deixar_de_recuar(inimigo.id)


## Ao alcance, entre a tropa (em `ponto`) e o inimigo [C]: alguma unidade viva dela o alcança,
## de onde a tropa está, em linha reta para quem atira e a pé para o corpo a corpo, como no
## bloqueio; ou ele tem unidade viva dela a até o raio dele, em linha reta (simetria: o arqueiro
## inimigo e o corpo a corpo). É a medida da ordem (decisão do controlador depois da 1ª entrega:
## "encontrar um inimigo no trajeto", GDD §5.3, é encontrar um que não estava ao alcance na hora
## da ordem) e a de quem continua na lista depois da chegada. Cobre toda interação do passo: o
## bloqueio, a ajuda, a mira, a presa e o arqueiro inimigo medem igual ou menos. Com o `grupo`
## (na poda), a tropa inteira longe do raio dele é pulada pelo círculo das unidades.
func _ao_alcance(tropa: Tropa, inimigo: Inimigo, ponto_dele: Vector2, ponto: Vector2, raio_dos_arqueiros: float, raio_do_corpo_a_corpo: float, grupo: MedidasDoPasso.Grupo = null) -> bool:
	if raio_dos_arqueiros >= 0.0 and ponto.distance_to(ponto_dele) <= raio_dos_arqueiros + Mapa.FOLGA_DO_ALCANCE:
		return true
	if raio_do_corpo_a_corpo >= 0.0 and MedidasDoPasso.alcanca(_mapa, tropa.posicao, ponto, inimigo, raio_do_corpo_a_corpo):
		return true
	var limite := inimigo.ficha.raio + Mapa.FOLGA_DO_ALCANCE
	if grupo != null and grupo.centro.distance_to(ponto_dele) - grupo.espalhamento > limite:
		return false
	for unidade in tropa.unidades:
		if unidade.vida > 0.0 and unidade.pos.distance_to(ponto_dele) <= limite:
			return true
	return false


## O maior raio entre as unidades vivas da tropa que atiram (`a_distancia`) ou que lutam corpo a
## corpo; -1 se não há nenhuma.
static func _maior_raio(tropa: Tropa, a_distancia: bool) -> float:
	var maior := -1.0
	for unidade in tropa.unidades:
		if unidade.vida > 0.0 and unidade.ficha.a_distancia == a_distancia:
			maior = maxf(maior, unidade.ficha.raio)
	return maior
