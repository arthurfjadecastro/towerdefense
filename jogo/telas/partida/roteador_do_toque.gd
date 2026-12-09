class_name RoteadorDoToque
extends RefCounted
## O que um toque no mapa quer dizer (GDD §5.3, §9 e §13), com a prioridade num lugar só. A tela
## só entrega o toque; o que cai num painel aberto ou num botão não chega aqui. Uma coisa selecionada
## por vez (#200). Na ordem:
## 1. acima do fim da barra do topo não é mapa (os rótulos da barra caem aqui): nada;
## 2. no modo bandeira, o toque no chão move a bandeira;
## 3. uma tropa tocada (seleciona ou deseleciona; selecionar fecha os painéis) ou um ponto de torre
##    ou uma torre (abre o card, que tira a seleção). Se o dedo cai na área dos dois, ganha quem tem
##    o centro mais perto dele; empate, a tropa (a tropa parada ao lado de uma torre tem área de
##    toque que a cobre, T9 #163);
## 4. com tropa selecionada, o corpo do castelo e a área de movimento (o raio do castelo e a rota
##    com folga) são ordem para ela; o resto fecha a seleção, e o toque acaba aí;
## 5. o corpo do castelo, só a caixa dele na tela (abre o painel de treinar);
## 6. o vazio: fecha o que estiver aberto (também na pausa tática, porque não é ordem).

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
	var chao := _vista.no_mapa(ponto_da_tela)
	if _paineis.modo_bandeira:
		if chao == Vector2.INF:
			return
		# A partida pode recusar (pausa): a tela não guarda estado próprio e sai do modo igual.
		_partida.mover_bandeira(chao)
		_paineis.fechar(DonoDosPaineis.PainelAberto.BANDEIRA)
		return
	# As duas consultas não têm efeito: quem age é só um dos dois, uma vez.
	var da_tropa := _selecao.distancia_ate_a_tropa_tocada(ponto_da_tela)
	var da_torre := _torres.distancia_ate_a_torre_tocada(ponto_da_tela)
	var tropa_ganha := da_tropa < INF and (da_tropa < da_torre or is_equal_approx(da_tropa, da_torre))
	if tropa_ganha:
		_selecao.tocar_na_tropa(ponto_da_tela)
		if _selecao.tropa != 0:
			_paineis.fechar()
		return
	if da_torre < INF:
		_torres.tocar(ponto_da_tela)
		return
	# O alto do corpo do castelo aparece acima do chão dele: o castelo é a caixa na tela, não o chão.
	var no_castelo := _vista.castelo_na_tela(ponto_da_tela)
	if _selecao.tem_selecao():
		if no_castelo:
			_selecao.ordenar(_partida.mapa.portao)
		elif _vista.esta_na_area_de_movimento(chao):
			_selecao.ordenar(chao)
		else:
			_paineis.fechar_o_que_esta_aberto()
		return
	if no_castelo:
		_paineis.abrir(DonoDosPaineis.PainelAberto.CASTELO)
		return
	_paineis.fechar_o_que_esta_aberto()
