class_name RoteadorDoToque
extends RefCounted
## O que um toque no mapa quer dizer (GDD §5.3, §9 e §13), com a prioridade num lugar só. A tela
## só entrega o toque; o que cai num painel aberto ou num botão não chega aqui. Uma coisa selecionada
## por vez (#200). Na ordem:
## 1. acima do fim da barra do topo não é mapa (os rótulos da barra caem aqui): nada;
## 2. uma tropa (seleciona ou deseleciona; selecionar fecha os painéis; com outra tropa selecionada e
##    esta parada no ponto dela, é o começo da junção, #264: nada muda até o dedo soltar, `juntar_com`), um ponto de torre ou uma torre
##    (abre o card, que tira a seleção). Se o dedo cai na área dos dois, ganha quem tem o centro mais
##    perto dele; empate, a tropa (a tropa parada ao lado de uma torre tem área de toque que a cobre,
##    T9 #163);
## 3. com tropa selecionada, o toque que não pega tropa nenhuma e pega um inimigo de centro mais perto
##    do dedo que o da torre tocada: ordem de ataque (#238). Na tropa, vale o passo 2: em luta, o inimigo
##    fica em cima dela, e o toque nela continua selecionando;
## 4. com tropa selecionada: a área de movimento (a área do castelo e a rota com folga) fora do corpo
##    do castelo é ordem para o ponto tocado; o corpo do castelo cai no passo 5; o resto fecha a
##    seleção, e o toque acaba aí;
## 5. o corpo do castelo, só a caixa dele na tela: abre o painel, o que tira a seleção de tropa, se
##    houver (#225, decisão #216). Em pausa tática ou com a partida encerrada não abre, e a seleção fica;
## 6. o vazio: fecha o que estiver aberto (também na pausa tática, porque não é ordem).

var _partida: Partida
var _vista: VistaDoMapa
var _barra: Control
var _selecao: SelecaoDeTropa
var _torres: LigacaoDasTorres
var _paineis: DonoDosPaineis
## A tropa em que o último toque começou uma junção (#264), ou 0: a tela passa ao `ArrastoDaTropa`.
var juntar_com := 0


func _init(partida: Partida, vista: VistaDoMapa, barra_do_topo: Control, selecao: SelecaoDeTropa,
		torres: LigacaoDasTorres, paineis: DonoDosPaineis) -> void:
	_partida = partida
	_vista = vista
	_barra = barra_do_topo
	_selecao = selecao
	_torres = torres
	_paineis = paineis


## Devolve o id da tropa tocada (selecionada ou deselecionada pelo toque), ou 0: é dela que o arrasto
## pode começar (#205).
func tocar(ponto_da_tela: Vector2) -> int:
	juntar_com = 0
	if ponto_da_tela.y < _barra.get_global_rect().end.y:
		return 0
	# As consultas não têm efeito: quem age é só um, uma vez.
	var da_tropa := _selecao.distancia_ate_a_tropa_tocada(ponto_da_tela)
	var da_torre := _torres.distancia_ate_a_torre_tocada(ponto_da_tela)
	# Tocar numa tropa continua sendo selecionar, mesmo com um inimigo em cima dela (na luta).
	if _selecao.tem_selecao() and da_tropa == INF:
		var do_inimigo := _selecao.distancia_ate_o_inimigo_tocado(ponto_da_tela)
		if do_inimigo < INF and do_inimigo < da_torre:
			_selecao.atacar(_selecao.inimigo_tocado(ponto_da_tela))
			return 0
	if da_tropa < INF and _nao_perde(da_tropa, da_torre):
		var tocada := _selecao.tropa_tocada(ponto_da_tela)
		if _selecao.pode_juntar(tocada):
			juntar_com = tocada
			return 0
		_selecao.tocar_na_tropa(ponto_da_tela)
		if _selecao.tropa != 0:
			_paineis.fechar()
		return tocada
	if da_torre < INF:
		_torres.tocar(ponto_da_tela)
		return 0
	# O alto do corpo do castelo aparece acima do chão dele: o castelo é a caixa na tela, não o chão.
	var no_castelo := _vista.castelo_na_tela(ponto_da_tela)
	if _selecao.tem_selecao() and not no_castelo:
		var chao := _vista.no_mapa(ponto_da_tela)
		if _vista.esta_na_area_de_movimento(chao, _partida.mapa):
			_selecao.ordenar(chao)
		else:
			_paineis.fechar_o_que_esta_aberto()
		return 0
	if no_castelo:
		_paineis.abrir(DonoDosPaineis.PainelAberto.CASTELO)
		return 0
	_paineis.fechar_o_que_esta_aberto()
	return 0


## `a` não perde para `b`: está mais perto, ou empata.
static func _nao_perde(a: float, b: float) -> bool:
	return a < b or is_equal_approx(a, b)
