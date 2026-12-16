class_name SelecaoDeTropa
extends RefCounted
## A tropa selecionada com o dedo (GDD §5.3 e §11.1): decide o que um toque no mapa quer dizer
## para a seleção e cuida do que ela mostra (raio, destaque do número, texto e, com ela em marcha, o
## caminho até o ponto dela, tracejado: #264, pedido do John). Mesmo molde da `LigacaoDoCastelo`: a
## tela só repassa o toque e chama `atualizar` a cada quadro. A única coisa que muda na partida são os
## comandos `mover_tropa`, `atacar_inimigo` (#238) e `juntar_tropas` (#264).

const NOMES_DAS_LINHAS := {
	FichaUnidade.Linha.INFANTARIA: "Infantaria",
	FichaUnidade.Linha.ARQUEIRO: "Arqueiro",
	FichaUnidade.Linha.CAVALARIA: "Cavalaria",
}

## O que a tropa em marcha mostra depois da composição (decisões #142, #143 e #145).
const TEXTO_ANDANDO := "andando (não luta até chegar)"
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
## O texto da `FaixaDaSelecao`; a linha da onda, na barra do topo, nunca é tocada pela seleção.
var _texto: Label
## A tropa e o ponto em que o caminho desenhado começa: ele só é refeito quando ela anda
## `REFAZER_O_CAMINHO` u ou o destino muda.
var _tropa_do_caminho := 0
var _inicio_do_caminho := Vector2.INF
var _fim_do_caminho := Vector2.INF
## Quantas vezes a descrição foi refeita (só quando a tropa ou o número de unidades muda).
var descricoes_refeitas := 0
var _descricao_da_tropa := 0
var _descricao_das_unidades := -1
var _descricao_da_situacao: StringName = &""
## A vida do herói descrita (#277), em inteiro: a descrição dele muda com ela.
var _descricao_da_vida := -1


func _init(partida: Partida, vista: VistaDoMapa, tropas_na_tela: DesenhoDeTropas,
		desenho: DesenhoDaSelecao, texto: Label) -> void:
	_partida = partida
	_vista = vista
	_tropas_na_tela = tropas_na_tela
	_desenho = desenho
	_texto = texto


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


## Seleciona a tropa `id` (o arrasto, que começou nela).
func selecionar(id: int) -> void:
	if _partida.em_curso() and _partida.tropas.por_id(id) != null:
		tropa = id


## A tropa tocada seleciona (ou, se já estava, deseleciona), já abaixo da barra do topo e depois de
## o roteador ter decidido que a tropa venceu a torre. Devolve verdadeiro quando o toque foi numa tropa.
func tocar_na_tropa(ponto_da_tela: Vector2) -> bool:
	if not _partida.em_curso():
		return false
	var tocada := _tropa_tocada(ponto_da_tela)
	if tocada == 0:
		return false
	tropa = 0 if tocada == tropa else tocada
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
	if not tem_selecao() or not _partida.relogio.aceita_comandos():
		return
	if _partida.atacar_inimigo(tropa, id_do_inimigo) != Recusa.NENHUMA:
		return
	_soltar()


## Consulta sem efeito (#264): a tropa selecionada pode se juntar à `id`? Outra tropa, com unidades,
## parada no ponto dela, fora da pausa e com a partida em curso.
func pode_juntar(id: int) -> bool:
	if not tem_selecao() or id == 0 or id == tropa or not _partida.relogio.aceita_comandos():
		return false
	var origem := _partida.tropas.por_id(tropa)
	var destino := _partida.tropas.por_id(id)
	# O herói (#277) não se junta, nem recebe quem se junta.
	return (origem != null and destino != null and not origem.unidades.is_empty()
			and not destino.unidades.is_empty() and not origem.e_heroi() and not destino.e_heroi()
			and destino.juntar_com == 0
			and _partida.tropas.esta_no_ponto(destino))


## Junção (#264) da tropa selecionada com a `id`: como `atacar`, aceita e solta a seleção.
func juntar(id: int) -> void:
	if not pode_juntar(id):
		return
	if _partida.juntar_tropas(tropa, id) != Recusa.NENHUMA:
		return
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
		if _descricao_da_tropa != 0:
			_descricao_da_tropa = 0
			_descricao_das_unidades = -1
			_descricao_da_situacao = &""
			_descricao_da_vida = -1
			_texto.text = ""
	else:
		_desenho.mostrar_raio(selecionada.centro_do_alcance(_partida.mapa), _raio_da(selecionada))
		_mostrar_a_descricao(selecionada)
	_texto.visible = selecionada != null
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
	_soltar()


func _soltar() -> void:
	tropa = 0


## Um círculo só: o maior entre o de quem atira e o do corpo a corpo.
func _raio_da(da_tropa: Tropa) -> float:
	return maxf(da_tropa.alcance_de_quem_atira(), da_tropa.alcance_do_corpo_a_corpo())


## A descrição só muda com a tropa, com as unidades vivas dela (as mortes) ou com ela começar ou
## terminar a marcha.
func _mostrar_a_descricao(da_tropa: Tropa) -> void:
	var situacao := da_tropa.situacao(_partida.mapa)
	var vida := ceili(da_tropa.unidades[0].vida) if da_tropa.e_heroi() else -1
	if (da_tropa.id == _descricao_da_tropa and da_tropa.unidades.size() == _descricao_das_unidades
			and situacao == _descricao_da_situacao and vida == _descricao_da_vida):
		return
	_descricao_da_tropa = da_tropa.id
	_descricao_da_vida = vida
	_descricao_das_unidades = da_tropa.unidades.size()
	_descricao_da_situacao = situacao
	descricoes_refeitas += 1
	_texto.text = _descricao(da_tropa, situacao)


## "Tropa 3 · 2 Infantaria, 1 Arqueiro": a contagem por linha, na ordem do enum; em marcha, o estado.
## O herói (#277): "Heitor · Vida 540/600 · Ataque 45 · Defesa 35 · Bloqueia 2".
func _descricao(da_tropa: Tropa, situacao: StringName) -> String:
	if da_tropa.e_heroi():
		return _descricao_do_heroi(da_tropa.unidades[0], situacao)
	var partes := PackedStringArray()
	for linha in NOMES_DAS_LINHAS:
		var quantas := 0
		for unidade in da_tropa.unidades:
			if unidade.ficha.linha == linha:
				quantas += 1
		if quantas > 0:
			partes.append(Textos.contagem(quantas, NOMES_DAS_LINHAS[linha]))
	var texto := "Tropa %d · %s" % [da_tropa.id, ", ".join(partes)]
	if situacao == &"andando":
		texto += " · " + TEXTO_ANDANDO
	return texto


static func _descricao_do_heroi(heroi: Unidade, situacao: StringName) -> String:
	var ficha := heroi.ficha
	var texto := "%s · Vida %d/%d · Ataque %d · Defesa %d · Bloqueia %d" % [ficha.nome, ceili(heroi.vida),
			roundi(ficha.vida), roundi(ficha.ataque), roundi(ficha.defesa), ficha.bloqueio]
	if situacao == &"andando":
		texto += " · " + TEXTO_ANDANDO
	return texto
