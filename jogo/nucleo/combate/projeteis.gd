class_name Projeteis
extends RefCounted
## Os projéteis em voo (GDD §11.7): acompanham o alvo até o impacto, somem se ele não existe mais,
## sem buscar outro, e continuam quando quem atirou troca de alvo ou recebe outra ordem. O dano da
## chegada entra no acúmulo do passo do `Combate`, com a fonte de quem atirou.

## Na ordem de lançamento. A mesma instância a partida inteira (a tela pode guardar a referência).
var em_voo: Array[Projetil] = []

var _mapa: Mapa
var _combate: Combate
var _proximo_id := 1


func _init(mapa: Mapa, combate: Combate) -> void:
	_mapa = mapa
	_combate = combate


func lancar(origem: Vector2, alvo: int, ataque: float, fonte: Fonte.Tipo, velocidade: float) -> Projetil:
	var projetil := Projetil.new()
	projetil.id = _proximo_id
	_proximo_id += 1
	projetil.pos = origem
	projetil.alvo = alvo
	projetil.ataque = ataque
	projetil.fonte = fonte
	projetil.velocidade = velocidade
	em_voo.append(projetil)
	return projetil


## Move cada projétil um passo, em linha reta rumo ao ponto atual do alvo. Chega quem está a no
## máximo o que anda num passo: o dano entra no acúmulo do passo e ele sai de `em_voo`. Devolve
## os que chegaram, na ordem de lançamento. Projétil cujo alvo não está em `inimigos` some sem
## chegar.
func avancar(inimigos: Array[Inimigo]) -> Array[Projetil]:
	var por_id: Dictionary = {}
	for inimigo in inimigos:
		por_id[inimigo.id] = inimigo
	var chegaram: Array[Projetil] = []
	var seguem: Array[Projetil] = []
	for projetil in em_voo:
		var alvo: Inimigo = por_id.get(projetil.alvo)
		if alvo == null:
			continue
		var ponto := _mapa.rotas[alvo.rota].ponto_em(alvo.s)
		var passo := projetil.velocidade * Relogio.DURACAO_DO_PASSO
		var falta := projetil.pos.distance_to(ponto)
		if falta <= passo + Mapa.FOLGA_DO_ALCANCE:
			projetil.pos = ponto
			_combate.somar_dano(alvo, Dano.por_golpe(projetil.ataque, alvo.ficha.defesa), projetil.fonte)
			chegaram.append(projetil)
		else:
			projetil.pos += (ponto - projetil.pos) / falta * passo
			seguem.append(projetil)
	em_voo.assign(seguem)
	return chegaram
