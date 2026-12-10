class_name RoteadorDoToque
extends RefCounted
## O que um toque no mapa quer dizer (GDD §5.3, §9 e §13), com a prioridade num lugar só. A tela
## só entrega o toque; o que cai num painel aberto ou num botão não chega aqui. Uma coisa selecionada
## por vez (#200). Na ordem:
## 1. acima do fim da barra do topo não é mapa (os rótulos da barra caem aqui): nada;
## 2. no modo bandeira: o toque na própria bandeira cancela o modo; o corpo do castelo põe a bandeira
##    no portão; fora do chão, nada; qualquer outro toque no chão põe a bandeira lá (encaixada pelo
##    núcleo) e sai do modo;
## 3. uma tropa (seleciona ou deseleciona; selecionar fecha os painéis), um ponto de torre ou uma torre
##    (abre o card, que tira a seleção) ou a bandeira (entra no modo bandeira, que tira a seleção e
##    fecha os painéis). Se o dedo cai na área de mais de um, ganha quem tem o centro mais perto dele
##    (o da bandeira é o centro do pano); empate, a tropa, e depois a bandeira (a tropa parada ao lado
##    de uma torre tem área de toque que a cobre, T9 #163). Com tropa selecionada a bandeira fica fora
##    desta disputa: o toque nela é ordem (passo 4);
## 4. com tropa selecionada: a área de toque da bandeira é ordem para o ponto da bandeira e o corpo
##    do castelo, para o portão (o chão debaixo do pano ou da muralha fica longe do alvo que o jogador
##    vê); a área de movimento (a área do castelo e a rota com folga) é ordem para o ponto tocado; o
##    resto fecha a seleção, e o toque acaba aí;
## 5. o corpo do castelo, só a caixa dele na tela (abre o painel de treinar);
## 6. o vazio: fecha o que estiver aberto (também na pausa tática, porque não é ordem).

## O id da bandeira para o `AlvoDoToque` (só há uma).
const ID_DA_BANDEIRA := 1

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
		_tocar_no_modo_bandeira(ponto_da_tela, chao)
		return
	# As consultas não têm efeito: quem age é só um, uma vez.
	var da_tropa := _selecao.distancia_ate_a_tropa_tocada(ponto_da_tela)
	var da_torre := _torres.distancia_ate_a_torre_tocada(ponto_da_tela)
	var com_selecao := _selecao.tem_selecao()
	var da_bandeira := distancia_ate_a_bandeira_tocada(ponto_da_tela)
	var bandeira_na_disputa := INF if com_selecao else da_bandeira
	if da_tropa < INF and _nao_perde(da_tropa, da_torre) and _nao_perde(da_tropa, bandeira_na_disputa):
		_selecao.tocar_na_tropa(ponto_da_tela)
		if _selecao.tropa != 0:
			_paineis.fechar()
		return
	if bandeira_na_disputa < INF and _nao_perde(bandeira_na_disputa, da_torre):
		# Em pausa ou com a partida encerrada o modo não liga e nada muda: a bandeira é alvo, não vazio.
		_paineis.abrir(DonoDosPaineis.PainelAberto.BANDEIRA)
		return
	if da_torre < INF:
		_torres.tocar(ponto_da_tela)
		return
	# O alto do corpo do castelo aparece acima do chão dele: o castelo é a caixa na tela, não o chão.
	var no_castelo := _vista.castelo_na_tela(ponto_da_tela)
	if com_selecao:
		if da_bandeira < INF:
			_selecao.ordenar(DesenhoDaBandeira.ponto_da_bandeira(_partida))
		elif no_castelo:
			_selecao.ordenar(_partida.mapa.portao)
		elif _vista.esta_na_area_de_movimento(chao, _partida.mapa):
			_selecao.ordenar(chao)
		else:
			_paineis.fechar_o_que_esta_aberto()
		return
	if no_castelo:
		_paineis.abrir(DonoDosPaineis.PainelAberto.CASTELO)
		return
	_paineis.fechar_o_que_esta_aberto()


## Consulta sem efeito: a que distância, na tela, do centro do pano está o toque, se ele cai na área de
## toque da bandeira (o pano com a folga e o lado mínimo do `AlvoDoToque`); `INF` se não cai, ou se a
## partida acabou.
func distancia_ate_a_bandeira_tocada(ponto_da_tela: Vector2) -> float:
	if not _partida.em_curso():
		return INF
	var pano := DesenhoDaBandeira.area_do_pano_na_tela(DesenhoDaBandeira.ponto_da_bandeira(_partida), _vista.camera)
	var areas: Array[Rect2] = [pano]
	var ids: Array[int] = [ID_DA_BANDEIRA]
	if AlvoDoToque.escolher(ponto_da_tela, areas, ids) != ID_DA_BANDEIRA:
		return INF
	return ponto_da_tela.distance_to(pano.get_center())


## A partida pode recusar pôr a bandeira (pausa): a tela não guarda estado próprio e sai do modo igual.
## O toque no corpo do castelo põe a bandeira no portão, como a ordem de tropa (#201): o chão debaixo da
## muralha é área do castelo escondida atrás do desenho, e a bandeira e as tropas compradas depois
## ficariam cobertas por ela.
func _tocar_no_modo_bandeira(ponto_da_tela: Vector2, chao: Vector2) -> void:
	if distancia_ate_a_bandeira_tocada(ponto_da_tela) < INF:
		_paineis.fechar(DonoDosPaineis.PainelAberto.BANDEIRA)
		return
	if _vista.castelo_na_tela(ponto_da_tela):
		chao = _partida.mapa.portao
	if chao == Vector2.INF:
		return
	_partida.mover_bandeira(chao)
	_paineis.fechar(DonoDosPaineis.PainelAberto.BANDEIRA)


## `a` não perde para `b`: está mais perto, ou empata.
static func _nao_perde(a: float, b: float) -> bool:
	return a < b or is_equal_approx(a, b)
