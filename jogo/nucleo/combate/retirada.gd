class_name Retirada
extends RefCounted
## A retirada e a luta no caminho. Retirada (GDD §11.5): a ordem de mover encerra o combate da
## tropa e solta os inimigos que tinham vínculo com ela; a tropa e eles se ignoram até ela chegar
## ao ponto de defesa novo (`Tropa.recuando_de`), "assim a retirada sempre funciona" (decisões #66
## e #129, opção A). Sem lentidão, ataque de oportunidade, custo ou recarga: a ordem não mexe na
## espera de ninguém nem no andar da tropa. Luta no caminho (GDD §5.3): a tropa que anda e encontra
## outro inimigo para e luta, e só depois segue (`marcar_quem_luta`). Quem usa é o `Combate`.

var _mapa: Mapa
var _fase: FichaFase


func _init(mapa: Mapa, fase: FichaFase) -> void:
	_mapa = mapa
	_fase = fase


## A ordem do jogador (GDD §11.2 e §11.5): as unidades ficam sem alvo, os inimigos que elas
## bloqueavam ficam livres e quem tinha unidade dela como presa a esquece. Os que tinham vínculo
## com ela entram em `recuando_de`, sem apagar os de antes [C]. `ja_no_ponto`: a ordem foi para
## onde ela já está; ela "chega" na hora e a lista esvazia, como em qualquer chegada.
func soltar(tropa: Tropa, inimigos: Array[Inimigo], ja_no_ponto: bool) -> void:
	# Chaves inteiras, só consultadas.
	var da_tropa: Dictionary = {}
	var alvos: Dictionary = {}
	# O maior raio entre as vivas que atiram e entre as de corpo a corpo; -1 se não há.
	var raios := Vector2(-1.0, -1.0)
	for unidade in tropa.unidades:
		da_tropa[unidade.id] = true
		if unidade.alvo != 0:
			alvos[unidade.alvo] = true
		if unidade.vida <= 0.0:
			continue
		if unidade.ficha.a_distancia:
			raios.x = maxf(raios.x, unidade.ficha.raio)
		else:
			raios.y = maxf(raios.y, unidade.ficha.raio)
	var ponto := _mapa.ponto_de(tropa.posicao)
	for inimigo in inimigos:
		if not tropa.recuando_de.has(inimigo.id) and _tem_vinculo(tropa, inimigo, da_tropa, alvos, ponto, raios):
			tropa.recuando_de.append(inimigo.id)
		if da_tropa.has(inimigo.bloqueador):
			inimigo.bloqueador = 0
		if da_tropa.has(inimigo.presa):
			inimigo.presa = 0
	for unidade in tropa.unidades:
		unidade.alvo = 0
	tropa.lutando_no_caminho = false
	if ja_no_ponto:
		tropa.recuando_de.clear()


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
			if grupo.ponto.distance_to(pontos[k]) <= limite and not tropa.recuando_de.has(inimigos[k].id):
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
		tropa.recuando_de.erase(inimigo.id)


## O vínculo com a tropa no momento da ordem [C]: uma unidade dela o bloqueava ou o ajudava a
## bater; ele tinha unidade dela como presa; é arqueiro e tinha unidade viva dela a até o raio
## dele, em linha reta; ou estava ao alcance de alguma unidade viva dela, medido de onde a tropa
## está (decisão do controlador depois da 1ª entrega da N9c, para a retirada sempre funcionar,
## GDD §11.5): em linha reta para quem atira (`raios.x`), a pé para o corpo a corpo (`raios.y`),
## como no bloqueio. "Encontrar um inimigo no trajeto" (§5.3) é encontrar um que não estava ao
## alcance na hora da ordem.
func _tem_vinculo(tropa: Tropa, inimigo: Inimigo, da_tropa: Dictionary, alvos: Dictionary, ponto: Vector2, raios: Vector2) -> bool:
	if da_tropa.has(inimigo.bloqueador) or da_tropa.has(inimigo.presa) or alvos.has(inimigo.id):
		return true
	var ponto_dele := _mapa.ponto_do(inimigo)
	if inimigo.ficha.a_distancia:
		var limite := inimigo.ficha.raio + Mapa.FOLGA_DO_ALCANCE
		for unidade in tropa.unidades:
			if unidade.vida > 0.0 and unidade.pos.distance_to(ponto_dele) <= limite:
				return true
	if raios.x >= 0.0 and ponto.distance_to(ponto_dele) <= raios.x + Mapa.FOLGA_DO_ALCANCE:
		return true
	return raios.y >= 0.0 and MedidasDoPasso.alcanca(_mapa, tropa.posicao, ponto, inimigo, raios.y)
