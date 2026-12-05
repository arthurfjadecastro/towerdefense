class_name Retirada
extends RefCounted
## A retirada (GDD §11.5): a ordem de mover encerra o combate da tropa e solta os inimigos que
## tinham vínculo com ela; a tropa e eles se ignoram até ela chegar ao ponto de defesa novo
## (`Tropa.recuando_de`), "assim a retirada sempre funciona" (decisões #66 e #129, opção A). Sem
## lentidão, ataque de oportunidade, custo ou recarga: a ordem não mexe na espera de ninguém nem no
## andar da tropa. Quem usa é o `Combate`.

var _mapa: Mapa


func _init(mapa: Mapa) -> void:
	_mapa = mapa


## A ordem do jogador (GDD §11.2 e §11.5): as unidades ficam sem alvo, os inimigos que elas
## bloqueavam ficam livres e quem tinha unidade dela como presa a esquece. Os que tinham vínculo
## com ela entram em `recuando_de`, sem apagar os de antes [C]. `ja_no_ponto`: a ordem foi para
## onde ela já está; ela "chega" na hora e a lista esvazia, como em qualquer chegada.
func soltar(tropa: Tropa, inimigos: Array[Inimigo], ja_no_ponto: bool) -> void:
	# Chaves inteiras, só consultadas.
	var da_tropa: Dictionary = {}
	var alvos: Dictionary = {}
	for unidade in tropa.unidades:
		da_tropa[unidade.id] = true
		if unidade.alvo != 0:
			alvos[unidade.alvo] = true
	var ponto := _mapa.ponto_de(tropa.posicao)
	for inimigo in inimigos:
		if not tropa.recuando_de.has(inimigo.id) and _tem_vinculo(tropa, inimigo, da_tropa, alvos, ponto):
			tropa.recuando_de.append(inimigo.id)
		if da_tropa.has(inimigo.bloqueador):
			inimigo.bloqueador = 0
		if da_tropa.has(inimigo.presa):
			inimigo.presa = 0
	for unidade in tropa.unidades:
		unidade.alvo = 0
	if ja_no_ponto:
		tropa.recuando_de.clear()


## O inimigo saiu de campo (morreu ou chegou ao castelo): nenhuma tropa recua mais dele.
static func esquecer(tropas: Tropas, inimigo: Inimigo) -> void:
	for tropa in tropas.em_campo:
		tropa.recuando_de.erase(inimigo.id)


## O vínculo com a tropa no momento da ordem [C]: uma unidade dela o bloqueava ou o ajudava a
## bater; ele tinha unidade dela como presa; é arqueiro e tinha unidade viva dela a até o raio
## dele, em linha reta; ou um arqueiro dela atirou nele por último e ele ainda está a até o raio
## desse arqueiro, em linha reta do lugar da tropa (como a mira).
func _tem_vinculo(tropa: Tropa, inimigo: Inimigo, da_tropa: Dictionary, alvos: Dictionary, ponto: Vector2) -> bool:
	if da_tropa.has(inimigo.bloqueador) or da_tropa.has(inimigo.presa) or alvos.has(inimigo.id):
		return true
	var ponto_dele := _mapa.ponto_do(inimigo)
	if inimigo.ficha.a_distancia:
		var limite := inimigo.ficha.raio + Mapa.FOLGA_DO_ALCANCE
		for unidade in tropa.unidades:
			if unidade.vida > 0.0 and unidade.pos.distance_to(ponto_dele) <= limite:
				return true
	for unidade in tropa.unidades:
		if unidade.ultimo_disparo == inimigo.id and ponto.distance_to(ponto_dele) <= unidade.ficha.raio + Mapa.FOLGA_DO_ALCANCE:
			return true
	return false
