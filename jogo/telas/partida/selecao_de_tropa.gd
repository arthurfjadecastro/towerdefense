class_name SelecaoDeTropa
extends RefCounted
## A tropa selecionada com o dedo (GDD §5.3 e §11.1): decide o que um toque no mapa quer dizer
## para a seleção e cuida do que ela mostra (raio, destaque do número, texto e o caminho da
## última ordem). Mesmo molde da `LigacaoDoCastelo`: a tela só repassa o toque e chama
## `atualizar` a cada quadro. A única coisa que muda na partida é o comando `mover_tropa`.

const TAMANHO_DO_TEXTO := 36
const NOMES_DAS_LINHAS := {
	FichaUnidade.Linha.INFANTARIA: "Infantaria",
	FichaUnidade.Linha.ARQUEIRO: "Arqueiro",
	FichaUnidade.Linha.CAVALARIA: "Cavalaria",
}

## Id da tropa selecionada, ou 0.
var tropa := 0

var _partida: Partida
var _vista: VistaDoMapa
var _tropas_na_tela: DesenhoDeTropas
var _desenho: DesenhoDaSelecao
var _texto: Label
var _onda: Label
## A tropa a que o caminho desenhado pertence.
var _tropa_do_caminho := 0
## Quantas vezes a descrição foi refeita (só quando a tropa ou o número de unidades muda).
var descricoes_refeitas := 0
var _descricao_da_tropa := 0
var _descricao_das_unidades := -1


## O texto da seleção, na barra do topo, no lugar do texto da onda enquanto há seleção (os
## segundos até a próxima onda seguem nos sinalizadores). Uma linha a mais na barra empurraria
## o mapa para baixo e o painel do castelo passaria a cobrir um sinalizador em 1440 de altura.
## Tem a altura da linha da onda, para a barra não mudar de tamanho a cada seleção.
static func novo_texto(onda: Label, dono: Node) -> Label:
	# Linha própria empurraria os sinalizadores para baixo do painel do castelo na tela de 1440.
	var texto := Label.new()
	texto.name = "TextoDaSelecao"
	texto.unique_name_in_owner = true
	texto.visible = false
	texto.custom_minimum_size.y = onda.get_minimum_size().y
	texto.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	texto.add_theme_font_size_override("font_size", TAMANHO_DO_TEXTO)
	onda.get_parent().add_child(texto)
	onda.get_parent().move_child(texto, onda.get_index())
	texto.owner = dono
	return texto


func _init(partida: Partida, vista: VistaDoMapa, tropas_na_tela: DesenhoDeTropas,
		desenho: DesenhoDaSelecao, texto: Label, onda: Label) -> void:
	_partida = partida
	_vista = vista
	_tropas_na_tela = tropas_na_tela
	_desenho = desenho
	_texto = texto
	_onda = onda


## Primeira prioridade do toque no modo normal, já abaixo da barra do topo: a tropa tocada
## seleciona (ou, se já estava, deseleciona). Devolve verdadeiro quando o toque foi numa tropa.
func tocar_na_tropa(ponto_da_tela: Vector2) -> bool:
	if not _partida.em_curso():
		return false
	var tocada := _tropa_tocada(ponto_da_tela)
	if tocada == 0:
		return false
	tropa = 0 if tocada == tropa else tocada
	return true


## Com uma tropa selecionada, o resto do mapa é ordem para ela, inclusive o castelo: `destino` é o
## ponto do mapa tocado (o portão, se o toque foi no castelo; `Vector2.INF` se foi fora do chão).
## Devolve verdadeiro quando a seleção usou o toque. Sem seleção, falso: o toque é de quem vier
## depois (o castelo). Vem depois do ponto de torre, que não é caminhável.
func ordenar(destino: Vector2) -> bool:
	if not _partida.em_curso() or tropa == 0:
		return false
	# Em pausa o toque só olha: a tela nem tenta a ordem e a seleção continua.
	if not _partida.relogio.aceita_comandos():
		return true
	if destino != Vector2.INF:
		_mandar(destino)
	return true


## Tira a seleção (o caminho da última ordem fica até a tropa chegar).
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
			_texto.text = ""
	else:
		_desenho.mostrar_raio(_partida.mapa.ponto_de(selecionada.ponto_de_defesa), _raio_da(selecionada))
		_mostrar_a_descricao(selecionada)
	_texto.visible = selecionada != null
	_onda.visible = selecionada == null
	if _desenho.caminho_visivel():
		var andando := _partida.tropas.por_id(_tropa_do_caminho)
		if encerrada or andando == null or _partida.tropas.esta_no_ponto(andando):
			_desenho.esconder_caminho()


func _tropa_tocada(ponto_da_tela: Vector2) -> int:
	var areas: Array[Rect2] = []
	var ids: Array[int] = []
	for candidata in _partida.tropas.em_campo:
		if candidata.unidades.is_empty():
			continue
		areas.append(_tropas_na_tela.area_na_tela(candidata, _vista.camera))
		ids.append(candidata.id)
	return AlvoDoToque.escolher(ponto_da_tela, areas, ids)


## Uma ordem por seleção: aceita, mostra o caminho e solta a seleção; recusada (pausa), nada muda.
func _mandar(destino: Vector2) -> void:
	if _partida.mover_tropa(tropa, destino) != Recusa.NENHUMA:
		return
	var mandada := _partida.tropas.por_id(tropa)
	_tropa_do_caminho = tropa
	_desenho.mostrar_caminho(_partida.mapa.caminho(mandada.posicao, mandada.ponto_de_defesa))
	tropa = 0


## Um círculo só: o maior entre o de quem atira e o do corpo a corpo.
func _raio_da(da_tropa: Tropa) -> float:
	return maxf(da_tropa.alcance_de_quem_atira(), da_tropa.alcance_do_corpo_a_corpo())


## A descrição só muda com a tropa ou com as unidades vivas dela (as mortes são as únicas mudanças).
func _mostrar_a_descricao(da_tropa: Tropa) -> void:
	if da_tropa.id == _descricao_da_tropa and da_tropa.unidades.size() == _descricao_das_unidades:
		return
	_descricao_da_tropa = da_tropa.id
	_descricao_das_unidades = da_tropa.unidades.size()
	descricoes_refeitas += 1
	_texto.text = _descricao(da_tropa)


## "Tropa 3 · 2 Infantaria, 1 Arqueiro": a contagem por linha, na ordem do enum.
func _descricao(da_tropa: Tropa) -> String:
	var partes := PackedStringArray()
	for linha in NOMES_DAS_LINHAS:
		var quantas := 0
		for unidade in da_tropa.unidades:
			if unidade.ficha.linha == linha:
				quantas += 1
		if quantas > 0:
			partes.append("%d %s" % [quantas, NOMES_DAS_LINHAS[linha]])
	return "Tropa %d · %s" % [da_tropa.id, ", ".join(partes)]
