class_name AnimacaoDoLado
extends RefCounted
## O que os desenhos das tropas e dos inimigos fazem igual com a arte (#197): as animações de um
## lado (`AnimacoesDasUnidades`), os avisos de morte do quadro, o sprite de cada unidade e os corpos.
## Cada desenho cuida só do que é dele (onde fica a peça, a tinta, as caixas de reserva).
##
## Os corpos são peças à parte, filhas do nó do desenho, e misturam a transparência para apagar no
## fim (`PecaDeArte.nova(true)`).

var animacoes := AnimacoesDasUnidades.new()
## Quantas vezes a região (o quadro da folha) de um sprite de unidade viva foi gravada.
var regioes_gravadas := 0

var _pai: Node3D
var _tipo_da_morte: Evento.Tipo
var _mortes: Array[int] = []
var _corpos: Array[Sprite3D] = []
var _corpos_usados := 0


## `tipo_da_morte`: o evento que diz quem morreu deste lado (`UNIDADE_MORREU` ou `INIMIGO_MORREU`).
## `direcao_inicial`: para onde a unidade nova olha (`AnimacoesDasUnidades.direcao_inicial`).
func _init(pai: Node3D, tipo_da_morte: Evento.Tipo, direcao_inicial: int) -> void:
	_pai = pai
	_tipo_da_morte = tipo_da_morte
	animacoes.direcao_inicial = direcao_inicial


## Os eventos do quadro: quem morreu vira corpo no próximo `terminar_quadro`.
func receber_eventos(eventos: Array[Evento]) -> void:
	_mortes.clear()
	for evento in eventos:
		if evento.tipo == _tipo_da_morte:
			_mortes.append(evento.inimigo if _tipo_da_morte == Evento.Tipo.INIMIGO_MORREU else evento.valor)
	animacoes.receber_mortes(_mortes)


func comecar_quadro() -> void:
	animacoes.comecar_quadro()


## A animação da unidade `id` com o que se viu dela neste quadro, já com o `ponto` (no mundo) onde ela
## é desenhada e a `cor` dela: é onde e como o corpo fica, se ela morrer.
func observar(id: int, arte: ArteDaUnidade, agora: float, ponto: Vector3, para_o_alvo: Vector2, espera: int,
		vida: float, cor := Color.WHITE) -> AnimacaoDaUnidade:
	var animacao := animacoes.observar(id, arte, agora, Vector2(ponto.x, ponto.z), para_o_alvo, espera, vida)
	animacao.ponto = ponto
	animacao.cor = cor
	return animacao


## Põe no `sprite` o quadro da animação, a cor dela e a posição: o ponto dela mais o avanço do golpe
## (só o sprite anda; o ponto da unidade fica). Devolve se a posição do sprite mudou.
func pintar(sprite: Sprite3D, animacao: AnimacaoDaUnidade, agora: float, tamanho_do_pixel: float) -> bool:
	if PecaDeArte.pintar(sprite, animacao.arte, animacao, agora, tamanho_do_pixel):
		regioes_gravadas += 1
	if sprite.modulate != animacao.cor:
		sprite.modulate = animacao.cor
	var avanco := animacao.avanco_do_golpe(agora)
	var posicao := animacao.ponto + Vector3(avanco.x, 0.0, avanco.y)
	if sprite.position == posicao:
		return false
	sprite.position = posicao
	return true


## Quem saiu vira corpo ou some; desenha os corpos e esconde as peças de corpo que sobram.
func terminar_quadro(agora: float, tamanho_do_pixel: float) -> void:
	animacoes.terminar_quadro(agora)
	_corpos_usados = 0
	for animacao in animacoes.corpos():
		if animacao.arte == null:
			continue
		while _corpos.size() <= _corpos_usados:
			var novo := PecaDeArte.nova(true)
			_pai.add_child(novo)
			_corpos.append(novo)
		var peca := _corpos[_corpos_usados]
		_corpos_usados += 1
		PecaDeArte.pintar(peca, animacao.arte, animacao, agora, tamanho_do_pixel)
		if peca.position != animacao.ponto:
			peca.position = animacao.ponto
		var cor := Color(animacao.cor, animacao.cor.a * animacao.transparencia(agora))
		if peca.modulate != cor:
			peca.modulate = cor
		if not peca.visible:
			peca.visible = true
	for i in range(_corpos_usados, _corpos.size()):
		if _corpos[i].visible:
			_corpos[i].visible = false


func corpos_visiveis() -> int:
	var total := 0
	for corpo in _corpos:
		if corpo.visible:
			total += 1
	return total


func corpo(indice: int) -> Sprite3D:
	return _corpos[indice]


## Esquece animações e corpos; as peças de corpo são do nó do desenho, que as apaga ao remontar.
func limpar() -> void:
	animacoes.limpar()
	_corpos.clear()
	_corpos_usados = 0


## Do ponto `de` (no mapa) ao ponto desenhado `ponto` (no mundo); zero se o ponto não existe.
static func para_o_ponto(de: Vector2, ponto: Vector3) -> Vector2:
	if ponto == Vector3.INF:
		return Vector2.ZERO
	return Vector2(ponto.x, ponto.z) - de
