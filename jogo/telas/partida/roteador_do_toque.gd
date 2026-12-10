class_name RoteadorDoToque
extends RefCounted
## O que um toque no mapa quer dizer (GDD §5.3, §9 e §13), com a prioridade num lugar só. A tela
## só entrega o toque; o que cai num painel aberto ou num botão não chega aqui. Uma coisa selecionada
## por vez (#200). A bandeira não é alvo de toque (#225): o toque no pano ou no disco é tratado como o
## chão debaixo do dedo. Na ordem:
## 1. acima do fim da barra do topo não é mapa (os rótulos da barra caem aqui): nada;
## 2. uma tropa (seleciona ou deseleciona; selecionar fecha os painéis), um ponto de torre ou uma torre
##    (abre o card, que tira a seleção). Se o dedo cai na área dos dois, ganha quem tem o centro mais
##    perto dele; empate, a tropa (a tropa parada ao lado de uma torre tem área de toque que a cobre,
##    T9 #163);
## 3. com tropa selecionada: a área de movimento (a área do castelo e a rota com folga) fora do corpo
##    do castelo é ordem para o ponto tocado; o corpo do castelo cai no passo 4; o resto fecha a
##    seleção, e o toque acaba aí;
## 4. o corpo do castelo, só a caixa dele na tela: abre o painel, o que tira a seleção de tropa, se
##    houver (#225, decisão #216). Em pausa tática ou com a partida encerrada não abre, e a seleção fica;
## 5. o vazio: fecha o que estiver aberto (também na pausa tática, porque não é ordem).

var _partida: Partida
var _vista: VistaDoMapa
var _barra: Control
var _selecao: SelecaoDeTropa
var _torres: LigacaoDasTorres
var _paineis: DonoDosPaineis


func _init(partida: Partida, vista: VistaDoMapa, barra_do_topo: Control, selecao: SelecaoDeTropa,
		torres: LigacaoDasTorres, paineis: DonoDosPaineis) -> void:
	_partida = partida
	_vista = vista
	_barra = barra_do_topo
	_selecao = selecao
	_torres = torres
	_paineis = paineis


func tocar(ponto_da_tela: Vector2) -> void:
	if ponto_da_tela.y < _barra.get_global_rect().end.y:
		return
	# As consultas não têm efeito: quem age é só um, uma vez.
	var da_tropa := _selecao.distancia_ate_a_tropa_tocada(ponto_da_tela)
	var da_torre := _torres.distancia_ate_a_torre_tocada(ponto_da_tela)
	if da_tropa < INF and _nao_perde(da_tropa, da_torre):
		_selecao.tocar_na_tropa(ponto_da_tela)
		if _selecao.tropa != 0:
			_paineis.fechar()
		return
	if da_torre < INF:
		_torres.tocar(ponto_da_tela)
		return
	# O alto do corpo do castelo aparece acima do chão dele: o castelo é a caixa na tela, não o chão.
	var no_castelo := _vista.castelo_na_tela(ponto_da_tela)
	if _selecao.tem_selecao() and not no_castelo:
		var chao := _vista.no_mapa(ponto_da_tela)
		if _vista.esta_na_area_de_movimento(chao, _partida.mapa):
			_selecao.ordenar(chao)
		else:
			_paineis.fechar_o_que_esta_aberto()
		return
	if no_castelo:
		_paineis.abrir(DonoDosPaineis.PainelAberto.CASTELO)
		return
	_paineis.fechar_o_que_esta_aberto()


## `a` não perde para `b`: está mais perto, ou empata.
static func _nao_perde(a: float, b: float) -> bool:
	return a < b or is_equal_approx(a, b)
