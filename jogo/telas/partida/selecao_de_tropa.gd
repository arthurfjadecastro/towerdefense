class_name SelecaoDeTropa
extends RefCounted
## A tropa selecionada com o dedo (GDD §5.3 e §11.1): decide o que um toque no mapa quer dizer
## para a seleção e cuida do que ela mostra (raio, destaque do número e, com ela em marcha, o
## caminho até o ponto dela, tracejado: #264, pedido do John). Mesmo molde da `LigacaoDoCastelo`: a
## tela só repassa o toque e chama `atualizar` a cada quadro. A única coisa que muda na partida são os
## comandos `mover_tropa`, `atacar_inimigo` (#238) e `juntar_tropas` (#264).

## Na pausa, com uma tropa selecionada, o inimigo foi apontado: o painel de informação o mostra. A ordem de ataque não o
## abre (pedido do John em 26/12/2026: "a tropa apenas avança para atacar").
signal inimigo_apontado(id_do_inimigo: int)
## Uma tropa foi escolhida, mesmo que já fosse a selecionada, ou recebeu uma ordem: o painel de informação larga o
## inimigo apontado.
signal tropa_escolhida
## O toque escolheu esta tropa: ela responde com a voz (pedido do John em 27/12/2026). O aperto que começa um
## arrasto também é um toque.
signal foi_escolhida(tropa: Tropa)
## Esta tropa aceitou a ordem de ir a um ponto ou de se juntar a outra: ela responde com a voz.
signal vai_cumprir(tropa: Tropa)
## Esta tropa aceitou uma ordem de ataque: ela solta o grito de guerra.
signal vai_atacar(tropa: Tropa)

## O caminho da tropa selecionada em marcha é refeito quando ela anda isto (em u) desde o último.
const REFAZER_O_CAMINHO := 0.3

## Id da tropa selecionada, ou 0.
var tropa := 0
## Os inimigos desenhados, para achar o inimigo sob o dedo (#238). Sem ele, nenhum inimigo é tocado.
var desenho_de_inimigos: DesenhoDeInimigos

var _partida: Partida
var _vista: VistaDoMapa
var _tropas_na_tela: DesenhoDeTropas
var _desenho: DesenhoDaSelecao
## A tropa e o ponto em que o caminho desenhado começa: ele só é refeito quando ela anda
## `REFAZER_O_CAMINHO` u ou o destino muda.
var _tropa_do_caminho := 0
var _inicio_do_caminho := Vector2.INF
var _fim_do_caminho := Vector2.INF


func _init(partida: Partida, vista: VistaDoMapa, tropas_na_tela: DesenhoDeTropas,
		desenho: DesenhoDaSelecao) -> void:
	_partida = partida
	_vista = vista
	_tropas_na_tela = tropas_na_tela
	_desenho = desenho


## Consulta sem efeito: a que distância, na tela, do centro da tropa que este toque pegaria. `INF`
## se não pegaria nenhuma (ou a partida acabou). É com isto que o roteador decide entre tropa e torre.
func distancia_ate_a_tropa_tocada(ponto_da_tela: Vector2) -> float:
	if not _partida.em_curso():
		return INF
	var tocada := _tropa_tocada(ponto_da_tela)
	if tocada == 0:
		return INF
	var area := _tropas_na_tela.area_na_tela(_partida.tropas.por_id(tocada), _vista.camera)
	return ponto_da_tela.distance_to(area.get_center())


## Consulta sem efeito: a tropa que este toque pegaria (0 se nenhuma, ou a partida acabou).
func tropa_tocada(ponto_da_tela: Vector2) -> int:
	if not _partida.em_curso():
		return 0
	return _tropa_tocada(ponto_da_tela)


## Consulta sem efeito: o inimigo sob o dedo (0 se nenhum, ou a partida acabou), pela área de toque de
## cada inimigo desenhado (`AlvoDoToque`, como as tropas).
func inimigo_tocado(ponto_da_tela: Vector2) -> int:
	if not _partida.em_curso() or desenho_de_inimigos == null:
		return 0
	var areas: Array[Rect2] = []
	var ids: Array[int] = []
	for inimigo in _partida.inimigos:
		if not desenho_de_inimigos.foi_desenhado(inimigo.id):
			continue
		areas.append(desenho_de_inimigos.area_na_tela(inimigo, _vista.camera))
		ids.append(inimigo.id)
	return AlvoDoToque.escolher(ponto_da_tela, areas, ids)


## Consulta sem efeito: a que distância, na tela, do centro do inimigo que este toque pegaria; `INF`
## se nenhum. O roteador compara com a da tropa e a da torre.
func distancia_ate_o_inimigo_tocado(ponto_da_tela: Vector2) -> float:
	var tocado := inimigo_tocado(ponto_da_tela)
	if tocado == 0:
		return INF
	for inimigo in _partida.inimigos:
		if inimigo.id == tocado:
			return ponto_da_tela.distance_to(desenho_de_inimigos.area_na_tela(inimigo, _vista.camera).get_center())
	return INF


## A que distância, na tela, do ponto tocado está a unidade mais perto da tropa `id`: na luta, com as áreas
## misturadas, o roteador a compara com a do inimigo.
func distancia_ate_a_unidade_mais_perto(id: int, ponto_da_tela: Vector2) -> float:
	var menor := INF
	for unidade in _partida.tropas.por_id(id).unidades:
		var meio := Vector3(unidade.pos.x, DesenhoDeTropas.TAMANHOS[unidade.ficha.linha].y / 2.0, unidade.pos.y)
		menor = minf(menor, ponto_da_tela.distance_to(_vista.camera.unproject_position(meio)))
	return menor


## O jogador escolheu a tropa `id` por fora do mapa (o retrato do herói): seleciona, e ela responde.
func escolher(id: int) -> void:
	selecionar(id)
	if id != 0 and tropa == id:
		foi_escolhida.emit(_partida.tropas.por_id(id))


## Seleciona a tropa `id` (o arrasto, que começou nela).
func selecionar(id: int) -> void:
	if _partida.em_curso() and _partida.tropas.por_id(id) != null:
		tropa = id
		tropa_escolhida.emit()


## A tropa tocada seleciona (ou, se já estava, deseleciona), já abaixo da barra do topo e depois de
## o roteador ter decidido que a tropa venceu a torre. Devolve verdadeiro quando o toque foi numa tropa.
func tocar_na_tropa(ponto_da_tela: Vector2) -> bool:
	if not _partida.em_curso():
		return false
	var tocada := _tropa_tocada(ponto_da_tela)
	if tocada == 0:
		return false
	tropa = 0 if tocada == tropa else tocada
	tropa_escolhida.emit()
	if tropa != 0:
		foi_escolhida.emit(_partida.tropas.por_id(tropa))
	return true


## Há uma tropa selecionada e a partida segue: o toque que não pegou outro alvo é dela.
func tem_selecao() -> bool:
	return _partida.em_curso() and tropa != 0


## Manda a tropa selecionada para `destino`, um ponto da área de movimento (o roteador já conferiu; o
## portão, se o toque foi no corpo do castelo). Em pausa o toque só olha: a tela nem tenta a ordem e
## a seleção continua.
func ordenar(destino: Vector2) -> void:
	if not tem_selecao() or not _partida.relogio.aceita_comandos():
		return
	_mandar(destino)


## Ordem de ataque (#238) da tropa selecionada contra o inimigo `id_do_inimigo`. Como `ordenar`: em
## pausa nem tenta; aceita e solta a seleção.
func atacar(id_do_inimigo: int) -> void:
	if not tem_selecao():
		return
	if not _partida.relogio.aceita_comandos():
		inimigo_apontado.emit(id_do_inimigo)
		return
	if _partida.atacar_inimigo(tropa, id_do_inimigo) != Recusa.NENHUMA:
		return
	vai_atacar.emit(_partida.tropas.por_id(tropa))
	_soltar()


## Consulta sem efeito (#264): a tropa selecionada pode se juntar à `id` agora? Fora da pausa, com a partida em
## curso, e se o núcleo aceitaria (`Tropas.recusa_de_juntar`: parada no ponto, sem herói, dentro do limite).
func pode_juntar(id: int) -> bool:
	return (tem_selecao() and id != 0 and _partida.relogio.aceita_comandos()
			and _partida.tropas.recusa_de_juntar(tropa, id) == Recusa.NENHUMA)


## Junção (#264) da tropa selecionada com a `id`: como `atacar`, aceita e solta a seleção.
func juntar(id: int) -> void:
	if not pode_juntar(id):
		return
	var que_vai := _partida.tropas.por_id(tropa)
	if _partida.juntar_tropas(tropa, id) != Recusa.NENHUMA:
		return
	vai_cumprir.emit(que_vai)
	_soltar()


## Tira a seleção (e com ela o caminho).
func limpar() -> void:
	tropa = 0


## Chamar a cada quadro, antes de desenhar as tropas.
func atualizar() -> void:
	var encerrada := not _partida.em_curso()
	var selecionada := _partida.tropas.por_id(tropa) if tropa != 0 else null
	if encerrada or selecionada == null or selecionada.unidades.is_empty():
		tropa = 0
		selecionada = null
	_tropas_na_tela.destacar(tropa)
	if selecionada == null:
		_desenho.esconder_raio()
	else:
		_desenho.mostrar_raio(selecionada.centro_do_alcance(_partida.mapa), _raio_da(selecionada))
	_mostrar_o_caminho(selecionada)


## O caminho da tropa selecionada em marcha, de onde ela está até o ponto dela; parada ou sem seleção,
## nenhum.
func _mostrar_o_caminho(selecionada: Tropa) -> void:
	if selecionada == null or _partida.tropas.esta_no_ponto(selecionada):
		if _desenho.caminho_visivel():
			_desenho.esconder_caminho()
		_tropa_do_caminho = 0
		return
	var inicio := _partida.mapa.ponto_de(selecionada.posicao)
	var fim := _partida.mapa.ponto_de(selecionada.ponto_de_defesa)
	if (selecionada.id == _tropa_do_caminho and fim == _fim_do_caminho
			and inicio.distance_to(_inicio_do_caminho) < REFAZER_O_CAMINHO and _desenho.caminho_visivel()):
		return
	_tropa_do_caminho = selecionada.id
	_inicio_do_caminho = inicio
	_fim_do_caminho = fim
	_desenho.mostrar_caminho(_partida.mapa.caminho(selecionada.posicao, selecionada.ponto_de_defesa))


func _tropa_tocada(ponto_da_tela: Vector2) -> int:
	var areas: Array[Rect2] = []
	var ids: Array[int] = []
	for candidata in _partida.tropas.em_campo:
		if candidata.unidades.is_empty():
			continue
		areas.append(_tropas_na_tela.area_na_tela(candidata, _vista.camera))
		ids.append(candidata.id)
	return AlvoDoToque.escolher(ponto_da_tela, areas, ids)


## Uma ordem por seleção: aceita, solta a seleção; recusada (pausa), nada muda.
func _mandar(destino: Vector2) -> void:
	if _partida.mover_tropa(tropa, destino) != Recusa.NENHUMA:
		return
	vai_cumprir.emit(_partida.tropas.por_id(tropa))
	_soltar()


func _soltar() -> void:
	tropa = 0
	tropa_escolhida.emit()


## Um círculo só: o maior entre o de quem atira e o do corpo a corpo.
func _raio_da(da_tropa: Tropa) -> float:
	return maxf(da_tropa.alcance_de_quem_atira(), da_tropa.alcance_do_corpo_a_corpo())
