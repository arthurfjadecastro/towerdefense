class_name AnimacoesDasUnidades
extends RefCounted
## As animações das unidades de um lado (tropas do jogador ou inimigos) e os corpos de quem morreu
## (#197). Os corpos são guardados aqui, pela tela; o núcleo já tirou a unidade da partida.
##
## A cada quadro: `receber_mortes` com os ids dos avisos de morte do quadro, `comecar_quadro`,
## `observar` cada unidade da lista e `terminar_quadro`. Quem não foi observado saiu: com aviso de
## morte vira corpo; sem ele (o inimigo que chegou ao castelo) some na hora.

## Para onde a unidade nova olha antes de andar ou golpear: as tropas do jogador para o norte (para o
## mar, de onde vem o inimigo), os inimigos para o sul.
var direcao_inicial := DirecaoDaArte.SUL

## Por id (chave inteira, na ordem de criação): a animação de quem está na lista.
var _vivas: Dictionary = {}
var _corpos: Array[AnimacaoDaUnidade] = []
var _mortos: Dictionary = {}
var _quadro := 0
var _observadas := 0
var _saindo: Array[int] = []


func receber_mortes(ids: Array[int]) -> void:
	for id in ids:
		_mortos[id] = true


func comecar_quadro() -> void:
	_quadro += 1
	_observadas = 0


## A animação da unidade `id`, já com o que se viu dela neste quadro; criada na primeira vez.
func observar(id: int, arte: ArteDaUnidade, agora: float, pos: Vector2, para_o_alvo: Vector2, espera: int,
		vida: float) -> AnimacaoDaUnidade:
	var animacao: AnimacaoDaUnidade = _vivas.get(id)
	if animacao == null:
		animacao = AnimacaoDaUnidade.new(id, arte, agora, pos, espera, vida, direcao_inicial)
		_vivas[id] = animacao
	else:
		# A unidade troca de arte em vida quando a linha dela chega à folha de elite (#302).
		if animacao.arte != arte:
			animacao.arte = arte
		animacao.observar(agora, pos, para_o_alvo, espera, vida)
	animacao.vista_no_quadro = _quadro
	_observadas += 1
	return animacao


## Quem saiu vira corpo ou some; os corpos que já ficaram o tempo deles saem.
func terminar_quadro(agora: float) -> void:
	if _vivas.size() > _observadas:
		_saindo.clear()
		for id: int in _vivas:
			if (_vivas[id] as AnimacaoDaUnidade).vista_no_quadro != _quadro:
				_saindo.append(id)
		for id in _saindo:
			var animacao: AnimacaoDaUnidade = _vivas[id]
			_vivas.erase(id)
			if _mortos.has(id):
				animacao.morrer(agora)
				_corpos.append(animacao)
	_mortos.clear()
	for i in range(_corpos.size() - 1, -1, -1):
		if _corpos[i].acabou(agora):
			_corpos.remove_at(i)


## A animação de quem está na lista, ou nula.
func animacao_de(id: int) -> AnimacaoDaUnidade:
	return _vivas.get(id)


## Os corpos no chão, na ordem em que caíram.
func corpos() -> Array[AnimacaoDaUnidade]:
	return _corpos


func quantas_vivas() -> int:
	return _vivas.size()


func limpar() -> void:
	_vivas.clear()
	_corpos.clear()
	_mortos.clear()
