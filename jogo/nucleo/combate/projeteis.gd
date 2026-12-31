class_name Projeteis
extends RefCounted
## Os projéteis em voo (GDD §11.7): acompanham o alvo até o impacto, somem se ele não existe mais,
## sem buscar outro, e continuam quando quem atirou troca de alvo ou recebe outra ordem. O alvo é
## um inimigo (torres e arqueiros do jogador) ou uma unidade do jogador (arqueiros inimigos). O
## dano da chegada entra no acúmulo do passo (`DanoDoPasso`): no inimigo, com a fonte de quem
## atirou; na unidade, com a linha do inimigo que atirou.

## Na ordem de lançamento. A mesma instância a partida inteira (a tela pode guardar a referência).
var em_voo: Array[Projetil] = []
## Quantos já saíram, por `Fonte.Tipo`, desde o começo da partida: quem lança encostado no alvo acerta no mesmo passo e
## nem aparece em `em_voo` (os sons contam por aqui).
var lancados: Array[int] = []

var _mapa: Mapa
var _dano: DanoDoPasso
var _proximo_id := 1


func _init(mapa: Mapa, dano: DanoDoPasso) -> void:
	_mapa = mapa
	_dano = dano
	lancados.resize(Fonte.Tipo.size())


## Flecha num inimigo, de quem atirou (`fonte`).
func lancar(origem: Vector2, alvo: int, ataque: float, fonte: Fonte.Tipo, velocidade: float) -> Projetil:
	var projetil := Projetil.new()
	projetil.id = _proximo_id
	_proximo_id += 1
	lancados[fonte] += 1
	projetil.pos = origem
	projetil.origem = origem
	projetil.alvo = alvo
	projetil.ataque = ataque
	projetil.fonte = fonte
	projetil.velocidade = velocidade
	em_voo.append(projetil)
	return projetil


## Flecha do arqueiro inimigo numa unidade do jogador; a linha dele vai para o registro da perda.
func lancar_em_unidade(origem: Vector2, alvo: int, ataque: float, linha_do_inimigo: int, velocidade: float, atirador: int = 0, rota_do_atirador: int = -1) -> Projetil:
	var projetil := lancar(origem, alvo, ataque, Fonte.Tipo.NENHUMA, velocidade)
	projetil.lado_do_alvo = FichaUnidade.Lado.JOGADOR
	projetil.linha_do_inimigo = linha_do_inimigo
	projetil.atirador = atirador
	projetil.rota_do_atirador = rota_do_atirador
	return projetil


## Move cada projétil um passo, em linha reta rumo ao ponto atual do alvo: o do inimigo
## (`Mapa.ponto_do`) ou a posição da unidade. Chega quem está a no máximo o que anda num passo: o
## dano entra no acúmulo do passo e ele sai de `em_voo`. Devolve os que chegaram, na ordem de
## lançamento. Projétil cujo alvo não está mais em campo some sem chegar. O alvo é achado pelos
## índices do passo.
func avancar(indices: IndicesDoPasso) -> Array[Projetil]:
	var chegaram: Array[Projetil] = []
	if em_voo.is_empty():
		return chegaram
	var seguem: Array[Projetil] = []
	for projetil in em_voo:
		var inimigo: Inimigo = null
		var unidade: Unidade = null
		var ponto: Vector2
		if projetil.lado_do_alvo == FichaUnidade.Lado.JOGADOR:
			unidade = indices.unidade_por_id.get(projetil.alvo)
			if unidade == null:
				continue
			ponto = unidade.pos
		else:
			inimigo = indices.inimigo_por_id.get(projetil.alvo)
			if inimigo == null:
				continue
			ponto = _mapa.ponto_do(inimigo)
		projetil.ponto_do_alvo = ponto
		var passo := projetil.velocidade * Relogio.DURACAO_DO_PASSO
		var chega := Mapa.chega_no_passo(projetil.pos, ponto, passo)
		projetil.pos = Mapa.aproximar(projetil.pos, ponto, passo)
		if not chega:
			seguem.append(projetil)
			continue
		if unidade != null:
			_dano.somar_dano_na_unidade(unidade, Dano.por_golpe(projetil.ataque, unidade.ficha.defesa), projetil.linha_do_inimigo)
		else:
			_dano.somar_dano(inimigo, Dano.por_golpe(projetil.ataque, inimigo.defesa), projetil.fonte)
		chegaram.append(projetil)
	em_voo.assign(seguem)
	return chegaram
