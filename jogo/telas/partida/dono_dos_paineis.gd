class_name DonoDosPaineis
extends RefCounted
## Quem decide qual painel está aberto (GDD §13): castelo, card da torre, painel da onda e card do chefe
## (#278) nunca ficam abertos juntos, nem com uma tropa selecionada (#200: uma seleção por vez). Abrir
## um fecha os outros e tira a seleção de tropa por aqui; o toque no vazio fecha tudo por `fechar_o_que_esta_aberto`;
## selecionar uma tropa fecha os painéis pelo `RoteadorDoToque`. Pausa e velocidade ficam na barra do
## topo e não somem com painel nenhum. Um painel novo entra em `PainelAberto` e nas duas funções
## privadas, em nenhum outro lugar.
##
## O que está aberto é lido dos próprios painéis, que também se fecham sozinhos (pelo botão Fechar ou
## pelo fim da partida).

enum PainelAberto { NENHUM, CASTELO, CARD_DA_TORRE, ONDA, CHEFE }

## Os painéis que a exclusão cobre.
const PAINEIS: Array[PainelAberto] = [PainelAberto.CASTELO, PainelAberto.CARD_DA_TORRE, PainelAberto.ONDA,
		PainelAberto.CHEFE]

## O card do chefe (#278); nulo nos testes que montam os painéis sem ele. Abre sozinho, pelo toque no
## chefe (como o card da torre): `abrir(CHEFE)` só fecha os outros.
var card_do_chefe: CardDoChefe

var _partida: Partida
var _castelo: LigacaoDoCastelo
var _torres: LigacaoDasTorres
var _painel_da_onda: PainelDaOnda
var _selecao: SelecaoDeTropa


func _init(partida: Partida, castelo: LigacaoDoCastelo, torres: LigacaoDasTorres,
		painel_da_onda: PainelDaOnda, selecao: SelecaoDeTropa) -> void:
	_partida = partida
	_castelo = castelo
	_torres = torres
	_painel_da_onda = painel_da_onda
	_selecao = selecao


## O painel que está aberto agora (`NENHUM` se nenhum).
func aberto() -> PainelAberto:
	for qual in PAINEIS:
		if _esta_aberto(qual):
			return qual
	return PainelAberto.NENHUM


## Abre `qual`, fecha os outros e tira a seleção de tropa. O castelo dá ordem: com a partida encerrada
## ou em pausa não abre (devolve falso e nada muda). O card da torre abre sozinho, pelo toque no ponto:
## aqui só se fecha o que estava aberto. `NENHUM` fecha tudo.
func abrir(qual: PainelAberto) -> bool:
	if qual == PainelAberto.NENHUM:
		fechar()
		return true
	if qual == PainelAberto.CASTELO and not _aceita_ordens():
		return false
	for outro in PAINEIS:
		if outro != qual:
			_fechar_um(outro)
	_selecao.limpar()
	match qual:
		PainelAberto.CASTELO:
			_castelo.abrir()
		PainelAberto.ONDA:
			_painel_da_onda.visible = true
	return true


## Sem argumento fecha todos; com `qual`, só aquele.
func fechar(qual: PainelAberto = PainelAberto.NENHUM) -> void:
	if qual == PainelAberto.NENHUM:
		for cada in PAINEIS:
			_fechar_um(cada)
	else:
		_fechar_um(qual)


## O toque no vazio (#200): fecha todos os painéis e tira a seleção de tropa. Não é ordem: vale também
## na pausa tática.
func fechar_o_que_esta_aberto() -> void:
	_selecao.limpar()
	fechar()


## Na pausa tática só se olha (pedido #69): fecha o que dá ordem. O card da torre fica.
func fechar_o_que_da_ordem() -> void:
	for cada in [PainelAberto.ONDA, PainelAberto.CASTELO]:
		_fechar_um(cada)


func _aceita_ordens() -> bool:
	return _partida.em_curso() and _partida.relogio.aceita_comandos()


func _esta_aberto(qual: PainelAberto) -> bool:
	match qual:
		PainelAberto.CASTELO:
			return _castelo.painel.visible
		PainelAberto.CARD_DA_TORRE:
			return _torres.aberto_na_tela()
		PainelAberto.ONDA:
			return _painel_da_onda.visible
		PainelAberto.CHEFE:
			return card_do_chefe != null and card_do_chefe.visible
	return false


func _fechar_um(qual: PainelAberto) -> void:
	match qual:
		PainelAberto.CASTELO:
			_castelo.fechar()
		PainelAberto.CARD_DA_TORRE:
			_torres.fechar()
		PainelAberto.ONDA:
			_painel_da_onda.visible = false
		PainelAberto.CHEFE:
			if card_do_chefe != null:
				card_do_chefe.fechar_o_card()
