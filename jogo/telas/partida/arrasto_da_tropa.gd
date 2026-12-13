class_name ArrastoDaTropa
extends RefCounted
## Mover a tropa arrastando o dedo (#205) e a ordem de ataque pelo arrasto (#238; desenho confirmado
## pelo John no chat em 12/12/2026). O apertar continua sendo o toque de sempre (`RoteadorDoToque`):
## numa tropa, seleciona. Se o dedo que apertou numa tropa anda mais de `LIMIAR` px, vira arrasto: a
## tropa fica selecionada (o raio aparece) e a `MiraDoArrasto` mostra a linha da tropa até o dedo e, com
## o dedo sobre um inimigo, as espadas cruzadas. Ao soltar:
## - sobre um inimigo (com as espadas): ordem de ataque;
## - no corpo do castelo: ordem para o portão (o painel do castelo não abre);
## - no chão da área de movimento: ordem para o ponto, como o toque;
## - em qualquer outro lugar (barra do topo, fora do chão): nada, e a tropa continua selecionada.
## Junção (#264, pedido do John): com o dedo sobre outra tropa parada no ponto dela, a linha fica dourada
## e aparecem os dois anéis unidos acima do dedo; soltar com eles à vista junta as tropas (a arrastada
## anda até a outra). Para não juntar, basta soltar ao lado, fora dela. O mesmo vale no toque: com uma
## tropa selecionada, apertar em outra parada mostra os anéis (`apertar_para_juntar`); soltar sobre ela
## junta, e soltar fora dela não faz nada.
## Toque curto (até `LIMIAR`) continua sendo só o toque. Em pausa tática o arrasto não começa, e a pausa
## ou o fim da partida no meio dele o cancelam.

## Na tela base de 1080 de largura (o projeto estica a tela para ela).
const LIMIAR := 24.0

enum Estado { REPOUSO, PENDENTE, ARRASTANDO, JUNTANDO }

var estado := Estado.REPOUSO

var _partida: Partida
var _vista: VistaDoMapa
var _barra: Control
var _selecao: SelecaoDeTropa
var _tropas_na_tela: DesenhoDeTropas
var _mira: MiraDoArrasto
var _tropa := 0
var _origem := Vector2.ZERO
var _dedo := Vector2.ZERO


func _init(partida: Partida, vista: VistaDoMapa, barra_do_topo: Control, selecao: SelecaoDeTropa,
		tropas_na_tela: DesenhoDeTropas, mira: MiraDoArrasto) -> void:
	_partida = partida
	_vista = vista
	_barra = barra_do_topo
	_selecao = selecao
	_tropas_na_tela = tropas_na_tela
	_mira = mira


## O dedo apertou em `ponto`; `tropa_tocada` é a tropa que o toque pegou (0 se nenhuma).
func apertar(ponto: Vector2, tropa_tocada: int) -> void:
	cancelar()
	if tropa_tocada == 0 or not _partida.em_curso():
		return
	_tropa = tropa_tocada
	_origem = ponto
	_dedo = ponto
	estado = Estado.PENDENTE


## Com a tropa `origem` selecionada, o dedo apertou em `ponto`, sobre a tropa `destino` (#264): os anéis
## aparecem já, e soltar sobre ela junta.
func apertar_para_juntar(ponto: Vector2, origem: int, destino: int) -> void:
	cancelar()
	if origem == 0 or destino == 0 or not _partida.em_curso():
		return
	_tropa = origem
	_origem = ponto
	_dedo = ponto
	estado = Estado.JUNTANDO
	_mostrar()


func mover(ponto: Vector2) -> void:
	if estado == Estado.REPOUSO:
		return
	_dedo = ponto
	if estado == Estado.JUNTANDO:
		_mostrar()
		return
	if estado == Estado.PENDENTE:
		if ponto.distance_to(_origem) <= LIMIAR or not _partida.relogio.aceita_comandos():
			return
		if _partida.tropas.por_id(_tropa) == null:
			cancelar()
			return
		estado = Estado.ARRASTANDO
		_selecao.selecionar(_tropa)
	_mostrar()


## O dedo soltou em `ponto`: no arrasto, a ordem (ou nada); no toque curto, nada além do toque.
func soltar(ponto: Vector2) -> void:
	var arrastando := estado == Estado.ARRASTANDO
	var juntando := estado == Estado.JUNTANDO
	_dedo = ponto
	cancelar()
	if not (arrastando or juntando) or not _partida.em_curso() or not _partida.relogio.aceita_comandos():
		return
	if _partida.tropas.por_id(_tropa) == null or ponto.y < _barra.get_global_rect().end.y:
		return
	_selecao.selecionar(_tropa)
	var destino := _tropa_para_juntar(ponto)
	if destino != 0:
		_selecao.juntar(destino)
		return
	if juntando:
		return
	var inimigo := _selecao.inimigo_tocado(ponto)
	if inimigo != 0:
		_selecao.atacar(inimigo)
		return
	if _vista.castelo_na_tela(ponto):
		_selecao.ordenar(_partida.mapa.portao)
		return
	var chao := _vista.no_mapa(ponto)
	if _vista.esta_na_area_de_movimento(chao, _partida.mapa):
		_selecao.ordenar(chao)


## Volta ao repouso, sem ordem, e esconde a mira.
func cancelar() -> void:
	estado = Estado.REPOUSO
	_mira.esconder()


## Chamar a cada quadro: a pausa ou o fim da partida cancelam; a linha acompanha a tropa.
func atualizar() -> void:
	if estado == Estado.REPOUSO:
		return
	if not _partida.em_curso() or not _partida.relogio.aceita_comandos():
		cancelar()
		return
	if estado == Estado.ARRASTANDO or estado == Estado.JUNTANDO:
		_mostrar()


## A tropa sob o dedo com que a arrastada pode se juntar (#264), ou 0.
func _tropa_para_juntar(ponto: Vector2) -> int:
	if ponto.y < _barra.get_global_rect().end.y:
		return 0
	var tocada := _selecao.tropa_tocada(ponto)
	if tocada == 0 or tocada == _tropa or _selecao.tropa != _tropa or not _selecao.pode_juntar(tocada):
		return 0
	return tocada


func _mostrar() -> void:
	var tropa := _partida.tropas.por_id(_tropa)
	if tropa == null or tropa.unidades.is_empty():
		cancelar()
		return
	var de := _tropas_na_tela.area_na_tela(tropa, _vista.camera).get_center()
	var juntar := _tropa_para_juntar(_dedo)
	if juntar != 0:
		_mira.mostrar_juncao(de, _dedo, juntar,
				_tropas_na_tela.area_na_tela(_partida.tropas.por_id(juntar), _vista.camera))
		return
	if estado == Estado.JUNTANDO:
		_mira.esconder()
		return
	var inimigo := 0
	var area := Rect2()
	if _dedo.y >= _barra.get_global_rect().end.y:
		inimigo = _selecao.inimigo_tocado(_dedo)
	if inimigo != 0:
		for vivo in _partida.inimigos:
			if vivo.id == inimigo:
				area = _selecao.desenho_de_inimigos.area_na_tela(vivo, _vista.camera)
	_mira.mostrar(de, _dedo, inimigo, area)
