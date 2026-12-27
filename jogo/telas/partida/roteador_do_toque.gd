class_name RoteadorDoToque
extends RefCounted
## O que um toque no mapa quer dizer (GDD §5.3, §9 e §13), com a prioridade num lugar só. A tela
## só entrega o toque; o que cai num painel aberto ou num botão não chega aqui. Uma coisa selecionada
## por vez (#200). Na ordem:
## 1. acima do fim da barra do topo não é mapa (os rótulos da barra caem aqui): nada;
## 2. uma tropa (seleciona ou deseleciona; selecionar fecha os painéis; juntar tropas é só arrastando,
##    `ArrastoDaTropa`, #264), um ponto de torre ou uma torre
##    (abre o card, que tira a seleção). Se o dedo cai na área dos dois, ganha quem tem o centro mais
##    perto dele; empate, a tropa (a tropa parada ao lado de uma torre tem área de toque que a cobre,
##    T9 #163). Antes disso, sem nada selecionado, o toque num inimigo mostra quem ele é no painel de
##    informação (pedido do John em 26/12/2026); na luta, ganha quem está mais perto do dedo, o inimigo ou
##    a unidade da tropa;
## 3. com tropa selecionada, o toque que não pega tropa nenhuma e pega um inimigo de centro mais perto
##    do dedo que o da torre tocada: ordem de ataque (#238); na pausa, só o mostra no painel de informação. Na tropa, vale o passo 2: em luta, o inimigo
##    fica em cima dela, e o toque nela continua selecionando;
## 4. com tropa selecionada: a área de movimento (a área do castelo e a rota com folga) fora do corpo
##    do castelo é ordem para o ponto tocado; as torres dos lados do castelo são ordem para o portão; o meio
##    do castelo cai no passo 5; o resto fecha a seleção, e o toque acaba aí;
## 5. o meio do corpo do castelo, o arco com a porta (pedido do John em 27/12/2026; antes o corpo inteiro):
##    abre o painel, o que tira a seleção de tropa, se houver (#225, decisão #216). Em pausa tática ou com a partida encerrada não abre, e a seleção fica;
## 6. o vazio: fecha o que estiver aberto (também na pausa tática, porque não é ordem).
## Com o herói selecionado (pedido do John em 20/12/2026), o segundo toque é sempre movimento: o toque
## no próprio herói tira a seleção, o num inimigo (onde a mira mostra as espadas) é ataque, e o resto
## segue o passo 4 mesmo perto de outra tropa, de um ponto de torre ou de uma torre, onde ele pode
## andar (na área de movimento, fora do corpo do castelo); fora dela, o toque segue a ordem de sempre.

## O painel de informação (pedido do John em 26/12/2026): o toque num inimigo, sem seleção, o abre.
var informacao: PainelDeInformacao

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


## Devolve o id da tropa tocada (selecionada ou deselecionada pelo toque), ou 0: é dela que o arrasto
## pode começar (#205).
func tocar(ponto_da_tela: Vector2) -> int:
	if ponto_da_tela.y < _barra.get_global_rect().end.y:
		return 0
	# As consultas não têm efeito: quem age é só um, uma vez.
	var da_tropa := _selecao.distancia_ate_a_tropa_tocada(ponto_da_tela)
	var da_torre := _torres.distancia_ate_a_torre_tocada(ponto_da_tela)
	# No meio do castelo o toque é dele, mesmo que a área de toque de uma tropa parada em frente chegue até ali.
	if _vista.centro_do_castelo_na_tela().has_point(ponto_da_tela):
		da_tropa = INF
	if _heroi_selecionado():
		var heroi := _selecao.tropa
		if da_tropa < INF and _selecao.tropa_tocada(ponto_da_tela) == heroi:
			_selecao.tocar_na_tropa(ponto_da_tela)
			return heroi
		if _selecao.distancia_ate_o_inimigo_tocado(ponto_da_tela) < INF:
			_selecao.atacar(_selecao.inimigo_tocado(ponto_da_tela))
			return 0
		# Onde o herói pode andar, nem outra tropa nem a torre pegam o toque: cai no passo 4.
		if _pode_andar_ate(ponto_da_tela):
			da_tropa = INF
			da_torre = INF
	# Tocar numa tropa continua sendo selecionar, mesmo com um inimigo em cima dela (na luta).
	if _selecao.tem_selecao() and da_tropa == INF:
		var do_inimigo := _selecao.distancia_ate_o_inimigo_tocado(ponto_da_tela)
		if do_inimigo < INF and do_inimigo < da_torre:
			_selecao.atacar(_selecao.inimigo_tocado(ponto_da_tela))
			return 0
	# Sem seleção, o toque no inimigo mostra quem ele é; na luta, com uma tropa também sob o dedo, só se ele
	# está mais perto do dedo que o meio dela e que a unidade dela mais perto. Devolve a tropa: o mesmo aperto
	# ainda pode virar arrasto dela. Sobre o corpo do castelo, o toque é do castelo.
	if not _selecao.tem_selecao() and informacao != null and not _vista.castelo_na_tela(ponto_da_tela):
		var do_inimigo := _selecao.distancia_ate_o_inimigo_tocado(ponto_da_tela)
		if do_inimigo < INF and do_inimigo < da_torre and (da_tropa == INF or do_inimigo
				< minf(da_tropa, _selecao.distancia_ate_a_unidade_mais_perto(_selecao.tropa_tocada(ponto_da_tela), ponto_da_tela))):
			_paineis.fechar()
			informacao.mostrar_o_inimigo(_selecao.inimigo_tocado(ponto_da_tela))
			return _selecao.tropa_tocada(ponto_da_tela) if da_tropa < INF else 0
	if da_tropa < INF and _nao_perde(da_tropa, da_torre):
		var tocada := _selecao.tropa_tocada(ponto_da_tela)
		_selecao.tocar_na_tropa(ponto_da_tela)
		if _selecao.tropa != 0:
			_paineis.fechar()
		return tocada
	if da_torre < INF:
		_torres.tocar(ponto_da_tela)
		return 0
	# O alto do corpo do castelo aparece acima do chão dele: o castelo é a caixa na tela, não o chão.
	var no_meio_do_castelo := _vista.centro_do_castelo_na_tela().has_point(ponto_da_tela)
	if _selecao.tem_selecao() and not no_meio_do_castelo:
		if _vista.castelo_na_tela(ponto_da_tela):
			_selecao.ordenar(_partida.mapa.portao)
			return 0
		var chao := _vista.chao_da_ordem(ponto_da_tela)
		if _vista.esta_na_area_de_movimento(chao, _partida.mapa):
			_selecao.ordenar(chao)
		else:
			_paineis.fechar_o_que_esta_aberto()
		return 0
	if no_meio_do_castelo:
		_paineis.abrir(DonoDosPaineis.PainelAberto.CASTELO)
		return 0
	_paineis.fechar_o_que_esta_aberto()
	return 0


## `a` não perde para `b`: está mais perto, ou empata.
static func _nao_perde(a: float, b: float) -> bool:
	return a < b or is_equal_approx(a, b)


## A seleção é o herói: o segundo toque dele é movimento.
func _heroi_selecionado() -> bool:
	if not _selecao.tem_selecao():
		return false
	var tropa := _partida.tropas.por_id(_selecao.tropa)
	return tropa != null and tropa.e_heroi()


## O toque no ponto da tela dá ordem de andar (passo 4): a área de movimento e as torres dos lados do castelo.
func _pode_andar_ate(ponto_da_tela: Vector2) -> bool:
	if _vista.centro_do_castelo_na_tela().has_point(ponto_da_tela):
		return false
	return _vista.castelo_na_tela(ponto_da_tela) or _vista.esta_na_area_de_movimento(_vista.chao_da_ordem(ponto_da_tela), _partida.mapa)
