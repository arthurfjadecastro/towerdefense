class_name RoteadorDoToque
extends RefCounted
## O que um toque no mapa quer dizer (GDD §5.3, §9 e §13), com a prioridade num lugar só. A tela
## só entrega o toque. Acima do fim da barra do topo não é mapa (os rótulos da barra caem aqui).
## No modo bandeira, o toque no chão move a bandeira. No modo normal, na ordem:
## 1. uma tropa tocada (seleciona ou deseleciona) ou um ponto de torre ou uma torre (abre o card).
##    Se o dedo cai na área dos dois, ganha quem tem o centro mais perto dele; empate, a tropa
##    (a tropa parada ao lado de uma torre tem área de toque que a cobre, T9 #163);
## 2. com tropa selecionada, o resto do mapa é ordem para ela, inclusive o castelo;
## 3. o castelo (abre o painel de treinar);
## 4. nada.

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
		return
	if da_torre < INF:
		_torres.tocar(ponto_da_tela)
		return
	# O alto do corpo do castelo aparece acima do chão dele: confere a tela e depois o chão.
	var no_castelo := _vista.castelo_na_tela(ponto_da_tela)
	if _selecao.ordenar(_partida.mapa.portao if no_castelo else chao):
		return
	if no_castelo or _vista.e_o_castelo(chao):
		_paineis.abrir(DonoDosPaineis.PainelAberto.CASTELO)
