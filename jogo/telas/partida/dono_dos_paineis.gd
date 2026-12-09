class_name DonoDosPaineis
extends RefCounted
## Quem decide qual painel está aberto (GDD §13): castelo, card da torre, painel da onda e o modo
## bandeira nunca ficam abertos juntos, nem com uma tropa selecionada (#200: uma seleção por vez).
## Abrir um fecha os outros e tira a seleção de tropa por aqui; o toque no vazio fecha tudo por
## `fechar_o_que_esta_aberto`; selecionar uma tropa fecha os painéis pelo `RoteadorDoToque`. A barra
## de ações (Bandeira e Castelo), que os painéis de baixo cobrem, aparece ou some junto. Pausa e velocidade
## ficam na barra do topo e não somem com painel nenhum. Um painel novo entra em `PainelAberto`
## e nas duas funções privadas, em nenhum outro lugar.
##
## O que está aberto é lido dos próprios painéis (que também se fecham sozinhos, pelo botão
## Fechar ou pelo fim da partida), menos o modo bandeira, que não tem painel e é guardado aqui.

enum PainelAberto { NENHUM, CASTELO, CARD_DA_TORRE, ONDA, BANDEIRA }

## Os painéis que a exclusão cobre.
const PAINEIS: Array[PainelAberto] = [PainelAberto.CASTELO, PainelAberto.CARD_DA_TORRE,
		PainelAberto.ONDA, PainelAberto.BANDEIRA]

## Verdadeiro entre o pedido da bandeira e o toque no chão que a move (ou o cancelar).
var modo_bandeira := false

var _partida: Partida
var _castelo: LigacaoDoCastelo
var _torres: LigacaoDasTorres
var _painel_da_onda: PainelDaOnda
var _faixa_do_modo: FaixaDoModo
var _acoes: BarraDeAcoes
var _selecao: SelecaoDeTropa


func _init(partida: Partida, castelo: LigacaoDoCastelo, torres: LigacaoDasTorres,
		painel_da_onda: PainelDaOnda, faixa_do_modo: FaixaDoModo, acoes: BarraDeAcoes,
		selecao: SelecaoDeTropa) -> void:
	_partida = partida
	_castelo = castelo
	_torres = torres
	_painel_da_onda = painel_da_onda
	_faixa_do_modo = faixa_do_modo
	_acoes = acoes
	_selecao = selecao


## O painel que está aberto agora (`NENHUM` se nenhum).
func aberto() -> PainelAberto:
	for qual in PAINEIS:
		if _esta_aberto(qual):
			return qual
	return PainelAberto.NENHUM


## Abre `qual`, fecha os outros e tira a seleção de tropa. O castelo e a bandeira dão ordem: com a
## partida encerrada ou em pausa não abrem (devolve falso e nada muda). O card da torre abre sozinho,
## pelo toque no ponto: aqui só se fecha o que estava aberto. `NENHUM` fecha tudo.
func abrir(qual: PainelAberto) -> bool:
	if qual == PainelAberto.NENHUM:
		fechar()
		return true
	if (qual == PainelAberto.CASTELO or qual == PainelAberto.BANDEIRA) and not _aceita_ordens():
		return false
	for outro in PAINEIS:
		if outro != qual:
			_fechar_um(outro)
	_selecao.limpar()
	match qual:
		PainelAberto.CASTELO:
			_castelo.abrir()
		PainelAberto.BANDEIRA:
			modo_bandeira = true
			_faixa_do_modo.visible = true
		PainelAberto.ONDA:
			_painel_da_onda.visible = true
	return true


## Sem argumento fecha todos; com `qual`, só aquele. A barra de ações (Bandeira e Castelo) volta pela
## visibilidade do castelo e do card; aqui só se confere o fim da partida, que a esconde com tudo
## fechado.
func fechar(qual: PainelAberto = PainelAberto.NENHUM) -> void:
	if qual == PainelAberto.NENHUM:
		for cada in PAINEIS:
			_fechar_um(cada)
	else:
		_fechar_um(qual)
	atualizar_a_barra_de_acoes()


## O toque no vazio (#200): fecha todos os painéis e tira a seleção de tropa. Não é ordem: vale também
## na pausa tática.
func fechar_o_que_esta_aberto() -> void:
	_selecao.limpar()
	fechar()


## Na pausa tática só se olha (pedido #69): fecha o que dá ordem. O card da torre fica.
func fechar_o_que_da_ordem() -> void:
	for cada in [PainelAberto.BANDEIRA, PainelAberto.ONDA, PainelAberto.CASTELO]:
		_fechar_um(cada)


## Os painéis de baixo (castelo, card da torre e onda) cobrem Bandeira e Castelo: a barra de ações
## fica escondida enquanto um está aberto. O modo bandeira não tem painel e a deixa à vista.
func atualizar_a_barra_de_acoes() -> void:
	_acoes.visible = (not _esta_aberto(PainelAberto.CASTELO) and not _esta_aberto(PainelAberto.CARD_DA_TORRE)
			and not _esta_aberto(PainelAberto.ONDA) and _partida.em_curso())


func _aceita_ordens() -> bool:
	return _partida.em_curso() and _partida.relogio.aceita_comandos()


func _esta_aberto(qual: PainelAberto) -> bool:
	match qual:
		PainelAberto.CASTELO:
			return _castelo.painel.visible
		PainelAberto.CARD_DA_TORRE:
			return _torres.card.visible
		PainelAberto.ONDA:
			return _painel_da_onda.visible
		PainelAberto.BANDEIRA:
			return modo_bandeira
	return false


func _fechar_um(qual: PainelAberto) -> void:
	match qual:
		PainelAberto.CASTELO:
			_castelo.fechar()
		PainelAberto.CARD_DA_TORRE:
			_torres.fechar()
		PainelAberto.ONDA:
			_painel_da_onda.visible = false
		PainelAberto.BANDEIRA:
			modo_bandeira = false
			_faixa_do_modo.visible = false
