class_name AnimacaoDoLado
extends RefCounted
## O que os desenhos das tropas e dos inimigos fazem igual com a arte (#197): as animações de um
## lado (`AnimacoesDasUnidades`), os avisos de morte do quadro, o sprite de cada unidade e os corpos.
## Cada desenho cuida só do que é dele (onde fica a peça, a tinta, as caixas de reserva).
##
## Os corpos são peças à parte, filhas do nó do desenho, e misturam a transparência para apagar no
## fim (`PecaDeArte.nova(true)`).
##
## Quem atira de longe sem bloquear não tem alvo que a tela leia: a `mira` nasce e se apaga dentro do
## passo. A tela vira o arqueiro pela flecha que ele acabou de lançar (as de `em_voo` com id novo):
## a do inimigo guarda o atirador; a do jogador não, e vale a flecha nova mais perto do arqueiro.
## O inimigo cuja flecha chegou no mesmo quadro é achado pelo `UNIDADE_ATINGIDA_DE_LONGE`.

var animacoes := AnimacoesDasUnidades.new()
## Quantas vezes a região (o quadro da folha) de um sprite de unidade viva foi gravada.
var regioes_gravadas := 0

var _pai: Node3D
var _tipo_da_morte: Evento.Tipo
var _mortes: Array[int] = []
var _corpos: Array[Sprite3D] = []
var _corpos_usados := 0
var _lado_do_alvo_das_flechas: FichaUnidade.Lado
var _ultima_flecha := 0
## Os tiros vistos no quadro: o atirador (0 se a flecha não diz), onde a flecha está e o ponto do alvo.
var _atiradores := PackedInt32Array()
var _tiros_de := PackedVector2Array()
var _tiros_para := PackedVector2Array()


## `tipo_da_morte`: o evento que diz quem morreu deste lado (`UNIDADE_MORREU` ou `INIMIGO_MORREU`).
## `direcao_inicial`: para onde a unidade nova olha (`AnimacoesDasUnidades.direcao_inicial`).
## `lado_do_alvo_das_flechas`: o lado em que as flechas deste lado acertam.
func _init(pai: Node3D, tipo_da_morte: Evento.Tipo, direcao_inicial: int,
		lado_do_alvo_das_flechas: FichaUnidade.Lado) -> void:
	_pai = pai
	_tipo_da_morte = tipo_da_morte
	animacoes.direcao_inicial = direcao_inicial
	_lado_do_alvo_das_flechas = lado_do_alvo_das_flechas


## Os eventos do quadro: quem morreu vira corpo no próximo `terminar_quadro`.
func receber_eventos(eventos: Array[Evento]) -> void:
	_mortes.clear()
	for evento in eventos:
		if evento.tipo == _tipo_da_morte:
			_mortes.append(evento.inimigo if _tipo_da_morte == Evento.Tipo.INIMIGO_MORREU else evento.valor)
	animacoes.receber_mortes(_mortes)


## As flechas em voo no fim dos passos do quadro: as de id novo, lançadas por este lado (não as das
## torres), são os tiros do quadro.
func receber_flechas(em_voo: Array[Projetil]) -> void:
	var maior := _ultima_flecha
	for flecha in em_voo:
		if flecha.id <= _ultima_flecha:
			continue
		maior = maxi(maior, flecha.id)
		if flecha.lado_do_alvo != _lado_do_alvo_das_flechas:
			continue
		if flecha.atirador == 0 and flecha.fonte != Fonte.Tipo.ARQUEIRO:
			continue
		acrescentar_tiro(flecha.atirador, flecha.pos, flecha.ponto_do_alvo)
	_ultima_flecha = maior


## Um tiro do quadro: `atirador` 0 quando não se sabe; `de` é onde a flecha está (`Vector2.INF` se ela
## já chegou).
func acrescentar_tiro(atirador: int, de: Vector2, para: Vector2) -> void:
	_atiradores.append(atirador)
	_tiros_de.append(de)
	_tiros_para.append(para)


## Se a unidade golpeou agora, vira o golpe para o alvo do tiro dela: o da flecha com o id dela como
## atirador (a que acabou de sair vale mais que uma antiga que chegou agora), senão o da flecha nova
## sem atirador mais perto dela.
func virar_quem_atirou(animacao: AnimacaoDaUnidade, agora: float) -> void:
	if not animacao.golpeou_em(agora) or _atiradores.is_empty():
		return
	var pos := animacao.pos_vista
	var escolhido := -1
	var menor := INF
	var chegou := -1
	var saiu := -1
	for i in _atiradores.size():
		if _atiradores[i] == animacao.id:
			if _tiros_de[i] != Vector2.INF:
				saiu = i
				break
			chegou = i
		elif _atiradores[i] == 0 and _tiros_de[i] != Vector2.INF and _tiros_de[i].distance_to(pos) < menor:
			menor = _tiros_de[i].distance_to(pos)
			escolhido = i
	if saiu >= 0:
		escolhido = saiu
	elif chegou >= 0:
		escolhido = chegou
	if escolhido >= 0:
		animacao.virar_o_golpe_para(_tiros_para[escolhido] - pos)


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
	_atiradores.clear()
	_tiros_de.clear()
	_tiros_para.clear()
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


## Esquece animações, flechas vistas e corpos; as peças de corpo são do nó do desenho, que as apaga ao
## remontar. Os ids das flechas recomeçam na partida nova.
func limpar() -> void:
	animacoes.limpar()
	_ultima_flecha = 0
	_atiradores.clear()
	_tiros_de.clear()
	_tiros_para.clear()
	_corpos.clear()
	_corpos_usados = 0


## Do ponto `de` (no mapa) ao ponto desenhado `ponto` (no mundo); zero se o ponto não existe.
static func para_o_ponto(de: Vector2, ponto: Vector3) -> Vector2:
	if ponto == Vector3.INF:
		return Vector2.ZERO
	return Vector2(ponto.x, ponto.z) - de
