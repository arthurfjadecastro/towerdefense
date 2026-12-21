class_name AbaDasEras
extends VBoxContainer
## A aba Evoluir Castelo do painel do castelo (#272, GDD §8), como uma escada (pedido do John em
## 20/12/2026): as eras sobem de baixo para cima, ligadas por setas. Cada bloco tem a arte do castelo da
## era (se quem usa a aba deu `artes_das_eras`), o nome, o selo (atual, próxima, bloqueada, conquistada,
## em obra), o que a era dá ao chegar e as tecnologias, fechadas com "Em breve" (GDD §6.6, depois do
## MVP). O botão de evoluir fica no bloco da próxima era e pede a evolução num toque só; durante a obra,
## conta os segundos. Não conhece a partida: recebe as eras, o estado e a recusa do núcleo de quem a usa
## (`LigacaoDoCastelo`) e avisa por sinal.

## O jogador pediu a evolução para a era seguinte.
signal evoluir

const TAMANHO_DO_TEXTO := 28
const TAMANHO_DO_NOME := 32
const ALTURA_DO_BOTAO := 96
## A moeda à direita do preço (pedido do John em 21/12/2026).
const LADO_DA_MOEDA := 40
const SEPARACAO := 6
const MARGEM_DO_BLOCO := 12
const ALTURA_DA_SETA := 28
## A arte do castelo: inteira no bloco da próxima era e da obra, pela metade nos outros.
const ARTE_GRANDE := Vector2(274, 116)
const ARTE_PEQUENA := Vector2(137, 58)
const OPACIDADE_APAGADA := 0.6
const COR_DO_TEXTO := Color(0.97, 0.94, 0.9)
const COR_DO_TEXTO_APAGADO := Color(0.75, 0.7, 0.62)
const COR_DO_BLOCO := Color(0.14, 0.11, 0.08)
const COR_DA_BORDA := Color(0.42, 0.34, 0.21)
## A próxima era: a borda dourada e o fundo mais quente.
const COR_DO_BLOCO_DA_PROXIMA := Color(0.23, 0.17, 0.09)
const COR_DA_BORDA_DA_PROXIMA := Color(0.96, 0.77, 0.26)
## A era atual: a borda verde, como o selo dela.
const COR_DA_BORDA_DA_ATUAL := Color(0.56, 0.82, 0.42)
const COR_DO_SELO_DA_ATUAL := Color(0.66, 0.83, 0.54)
const COR_DO_SELO_DA_PROXIMA := Color(0.96, 0.77, 0.26)
const COR_DA_SETA := Color(0.96, 0.77, 0.26)
const COR_DA_SETA_APAGADA := Color(0.42, 0.35, 0.25)
## O Evoluir que pode ser tocado: dourado, com a letra escura, como no desenho aprovado.
const COR_DO_EVOLUIR := Color(0.96, 0.77, 0.26)
const COR_DA_BORDA_DO_EVOLUIR := Color(0.48, 0.33, 0.08)
const COR_DO_TEXTO_DO_EVOLUIR := Color(0.16, 0.11, 0.03)
## Sem Ouro, como a carta sem Comida (GDD §5.1).
const COR_SEM_OURO := Color(0.42, 0.12, 0.1)
const NUMERAIS := ["I", "II", "III", "IV", "V"]
const TEXTO_DO_NOME := "%s · %s"
const TEXTO_DA_ATUAL := "Era atual"
const TEXTO_DA_PROXIMA := "Próxima era"
const TEXTO_DA_CONQUISTADA := "Conquistada"
const TEXTO_EM_OBRA := "Em obra"
const TEXTO_DA_BLOQUEADA := "Bloqueada · %d de Ouro"
const TEXTO_DO_GANHO := "Ganha: %s"
const TEXTO_DAS_TECNOLOGIAS := "Tecnologias: Em breve"
const TEXTO_DO_EVOLUIR := "Evoluir para %s · %d de Ouro"
const TEXTO_DA_OBRA := "Construindo %s… %d s"
const TEXTO_DO_MAXIMO := "Todas as eras conquistadas"
const TEXTO_SEM_ERAS := "Sem eras nesta fase"
const MOTIVO_SEM_OURO := "Falta Ouro"
const MOTIVO_DA_PAUSA := "Em pausa"
const ARTE_DO_CADEADO := "res://arte/painel/icone_cadeado.png"

## A arte fechada do castelo de cada era, na ordem das eras (vazia ou nula: o bloco fica sem imagem).
var artes_das_eras: Array[Texture2D] = []

var _blocos: Array[PanelContainer] = []
var _estilos: Array[StyleBoxFlat] = []
var _artes: Array[TextureRect] = []
var _nomes: Array[Label] = []
var _selos: Array[Label] = []
var _ganhos: Array[Label] = []
var _setas: Array[SetaDaEscada] = []
var _sem_eras: Control
var _botao: Button
var _estilo_sem_ouro: StyleBox
var _dono: Node
var _pode := false
var _era := 0
## O que a aba mostra agora, para só refazer quando muda (vazio: nada mostrado ainda).
var _visto: Array = []
var _eras: Array[FichaEra] = []


## Uma seta para cima entre dois blocos: dourada quando leva à próxima era.
class SetaDaEscada:
	extends Control
	var acesa := false:
		set(valor):
			acesa = valor
			queue_redraw()

	func _draw() -> void:
		var meio := size.x / 2.0
		var h := size.y
		var w := h * 1.1
		var seta := PackedVector2Array([
			Vector2(meio, 0), Vector2(meio + w / 2.0, h * 0.55), Vector2(meio + w / 5.0, h * 0.55),
			Vector2(meio + w / 5.0, h), Vector2(meio - w / 5.0, h), Vector2(meio - w / 5.0, h * 0.55),
			Vector2(meio - w / 2.0, h * 0.55),
		])
		draw_colored_polygon(seta, AbaDasEras.COR_DA_SETA if acesa else AbaDasEras.COR_DA_SETA_APAGADA)


## Cria os nós (`%BlocoDaEra1`, `%Era1`, `%SeloDaEra1`, `%GanhoDaEra1`, `%TecnologiasDaEra1`,
## `%ArteDaEra1`, `%SetaDaEra2`…, `%BotaoEvoluirEra`) com nomes únicos no `dono` (sem dono, na aba).
func montar(dono: Node) -> void:
	_dono = dono if dono != null else self
	name = "AbaDasEras"
	add_theme_constant_override("separation", SEPARACAO)
	alignment = BoxContainer.ALIGNMENT_END
	_sem_eras = Control.new()
	add_child(_sem_eras)
	_botao = PecasDePainel.botao("BotaoEvoluirEra", "", ALTURA_DO_BOTAO, TAMANHO_DO_TEXTO, _sem_eras, _dono)
	_botao.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_botao.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_botao.pressed.connect(_ao_tocar)
	IconeDaMoeda.no_botao(_botao, IconeDaMoeda.Moeda.OURO, LADO_DA_MOEDA)
	var vermelho: StyleBox = _botao.get_theme_stylebox("disabled", "Button").duplicate()
	if vermelho is StyleBoxFlat:
		vermelho.bg_color = COR_SEM_OURO
	_estilo_sem_ouro = vermelho
	for estado in ["normal", "hover", "pressed", "focus"]:
		var dourado: StyleBox = _botao.get_theme_stylebox(estado, "Button").duplicate()
		if dourado is StyleBoxFlat:
			dourado.bg_color = COR_DO_EVOLUIR.darkened(0.12) if estado == "pressed" else COR_DO_EVOLUIR
			dourado.border_color = COR_DA_BORDA_DO_EVOLUIR
		_botao.add_theme_stylebox_override(estado, dourado)
	for cor in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		_botao.add_theme_color_override(cor, COR_DO_TEXTO_DO_EVOLUIR)


## Chamado a cada quadro por quem conhece a partida. `era` é a que vale (a partir de 1), `em_obra` a da
## obra (0 sem obra) e `segundos` o que falta dela; `recusa` é a que a evolução teria agora.
func mostrar(eras: Array[FichaEra], era: int, em_obra: int, segundos: int, recusa: StringName) -> void:
	var visto := [eras.size(), era, em_obra, segundos, recusa, artes_das_eras.size()]
	if visto == _visto and eras == _eras:
		return
	_visto = visto
	_eras = eras
	_era = era
	_pode = recusa == Recusa.NENHUMA
	_montar_os_blocos(eras.size())
	for n in eras.size():
		_mostrar_o_bloco(n + 1, eras[n], era, em_obra)
	_por_o_botao(eras.size(), era, em_obra)
	_mostrar_o_botao(eras, era, em_obra, segundos, recusa)


## Só para os testes: o bloco da era `n` é o da era atual (a borda verde).
func era_acesa(n: int) -> bool:
	return _estilos[n - 1].border_color == COR_DA_BORDA_DA_ATUAL


## Só para os testes: o fundo que o botão mostra agora.
func cor_de_fundo_do_botao() -> Color:
	var estilo := _botao.get_theme_stylebox("disabled" if _botao.disabled else "normal") as StyleBoxFlat
	return estilo.bg_color


func _ao_tocar() -> void:
	# `pressed.emit()` passa por cima de botão desligado: a regra é conferida aqui também.
	if not _pode:
		return
	evoluir.emit()


## Os blocos vão de cima (a última era) para baixo (a primeira), com uma seta entre cada dois.
func _montar_os_blocos(quantas: int) -> void:
	if _blocos.size() >= quantas:
		for i in _blocos.size():
			_blocos[i].visible = i < quantas
			if i > 0:
				_setas[i].visible = i < quantas
		return
	while _blocos.size() < quantas:
		_criar_o_bloco(_blocos.size() + 1)
	# Reordena: a era mais alta em cima.
	var ordem: Array[Control] = []
	for i in range(_blocos.size() - 1, -1, -1):
		ordem.append(_blocos[i])
		if i > 0:
			ordem.append(_setas[i])
	for posicao in ordem.size():
		move_child(ordem[posicao], posicao)


func _criar_o_bloco(n: int) -> void:
	if n > 1:
		var seta := SetaDaEscada.new()
		seta.name = "SetaDaEra%d" % n
		seta.unique_name_in_owner = true
		seta.custom_minimum_size = Vector2(0, ALTURA_DA_SETA)
		add_child(seta)
		_dar_dono(seta)
		_setas.resize(n)
		_setas[n - 1] = seta
	else:
		_setas.resize(1)
	var bloco := PanelContainer.new()
	bloco.name = "BlocoDaEra%d" % n
	bloco.unique_name_in_owner = true
	add_child(bloco)
	_dar_dono(bloco)
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = COR_DO_BLOCO
	estilo.border_color = COR_DA_BORDA
	estilo.set_border_width_all(2)
	estilo.set_corner_radius_all(10)
	estilo.set_content_margin_all(MARGEM_DO_BLOCO)
	bloco.add_theme_stylebox_override("panel", estilo)
	var linhas := VBoxContainer.new()
	linhas.add_theme_constant_override("separation", SEPARACAO)
	bloco.add_child(linhas)
	var topo := HBoxContainer.new()
	topo.add_theme_constant_override("separation", MARGEM_DO_BLOCO)
	linhas.add_child(topo)
	var arte := TextureRect.new()
	arte.name = "ArteDaEra%d" % n
	arte.unique_name_in_owner = true
	arte.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	arte.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	arte.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	topo.add_child(arte)
	_dar_dono(arte)
	var textos := VBoxContainer.new()
	textos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	textos.alignment = BoxContainer.ALIGNMENT_CENTER
	topo.add_child(textos)
	var nome := PecasDePainel.rotulo("Era%d" % n, TAMANHO_DO_NOME, textos, _dono)
	var selo := PecasDePainel.rotulo("SeloDaEra%d" % n, TAMANHO_DO_TEXTO, textos, _dono)
	var ganho := PecasDePainel.rotulo("GanhoDaEra%d" % n, TAMANHO_DO_TEXTO, linhas, _dono)
	ganho.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var faixa := HBoxContainer.new()
	faixa.add_theme_constant_override("separation", SEPARACAO)
	linhas.add_child(faixa)
	var cadeado := TextureRect.new()
	cadeado.texture = load(ARTE_DO_CADEADO)
	cadeado.custom_minimum_size = Vector2(32, 32)
	cadeado.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	cadeado.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	cadeado.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	faixa.add_child(cadeado)
	var tecnologias := PecasDePainel.rotulo("TecnologiasDaEra%d" % n, TAMANHO_DO_TEXTO, faixa, _dono)
	PecasDePainel.atribuir(tecnologias, TEXTO_DAS_TECNOLOGIAS)
	tecnologias.add_theme_color_override("font_color", COR_DO_TEXTO_APAGADO)
	_blocos.append(bloco)
	_estilos.append(estilo)
	_artes.append(arte)
	_nomes.append(nome)
	_selos.append(selo)
	_ganhos.append(ganho)


func _dar_dono(no: Node) -> void:
	no.owner = _dono


func _mostrar_o_bloco(n: int, ficha: FichaEra, era: int, em_obra: int) -> void:
	var numeral: String = NUMERAIS[n - 1] if n <= NUMERAIS.size() else str(n)
	PecasDePainel.atribuir(_nomes[n - 1], TEXTO_DO_NOME % [numeral, ficha.nome])
	var selo := TEXTO_DA_BLOQUEADA % ficha.custo_ouro
	var cor_do_selo := COR_DO_TEXTO_APAGADO
	if n == era:
		selo = TEXTO_DA_ATUAL
		cor_do_selo = COR_DO_SELO_DA_ATUAL
	elif n < era:
		selo = TEXTO_DA_CONQUISTADA
	elif n == em_obra:
		selo = TEXTO_EM_OBRA
		cor_do_selo = COR_DO_SELO_DA_PROXIMA
	elif n == era + 1:
		selo = TEXTO_DA_PROXIMA
		cor_do_selo = COR_DO_SELO_DA_PROXIMA
	PecasDePainel.atribuir(_selos[n - 1], selo)
	_selos[n - 1].add_theme_color_override("font_color", cor_do_selo)
	var ganho := _ganhos[n - 1]
	ganho.visible = ficha.libera != ""
	PecasDePainel.atribuir(ganho, TEXTO_DO_GANHO % ficha.libera)
	var proxima := n == era + 1
	var estilo := _estilos[n - 1]
	estilo.bg_color = COR_DO_BLOCO_DA_PROXIMA if proxima else COR_DO_BLOCO
	estilo.border_color = COR_DA_BORDA_DA_ATUAL if n == era else (COR_DA_BORDA_DA_PROXIMA if proxima else COR_DA_BORDA)
	estilo.set_border_width_all(3 if proxima else 2)
	_blocos[n - 1].modulate = Color(1, 1, 1, OPACIDADE_APAGADA) if n > era + 1 else Color.WHITE
	var arte := _artes[n - 1]
	arte.texture = artes_das_eras[n - 1] if n <= artes_das_eras.size() else null
	arte.visible = arte.texture != null
	arte.custom_minimum_size = ARTE_GRANDE if proxima else ARTE_PEQUENA
	if n > 1:
		_setas[n - 1].acesa = proxima


## O botão vai para o bloco da era em obra ou da próxima; na última era, para o bloco dela; sem eras,
## fica sozinho na aba.
func _por_o_botao(quantas: int, era: int, em_obra: int) -> void:
	var pai: Node = _sem_eras
	if quantas > 0:
		var alvo := em_obra if em_obra != 0 else mini(era + 1, quantas)
		pai = _blocos[alvo - 1].get_child(0)
	_sem_eras.visible = quantas == 0
	if _botao.get_parent() != pai:
		_botao.reparent(pai, false)
		_dar_dono(_botao)


func _mostrar_o_botao(eras: Array[FichaEra], era: int, em_obra: int, segundos: int, recusa: StringName) -> void:
	var texto := ""
	if eras.is_empty():
		texto = TEXTO_SEM_ERAS
	elif em_obra != 0:
		texto = TEXTO_DA_OBRA % [eras[em_obra - 1].nome, segundos]
	elif era >= eras.size():
		texto = TEXTO_DO_MAXIMO
	else:
		var proxima := eras[era]
		texto = TEXTO_DO_EVOLUIR % [proxima.nome, proxima.custo_ouro]
		if recusa == Recusa.SEM_OURO:
			texto += "\n" + MOTIVO_SEM_OURO
		elif recusa == Recusa.PAUSA:
			texto += "\n" + MOTIVO_DA_PAUSA
	PecasDePainel.atribuir(_botao, texto)
	IconeDaMoeda.mostrar_no_botao(_botao, IconeDaMoeda.Moeda.OURO, texto.begins_with(TEXTO_DO_EVOLUIR.get_slice("%", 0)))
	_botao.disabled = not _pode
	if recusa == Recusa.SEM_OURO:
		_botao.add_theme_stylebox_override("disabled", _estilo_sem_ouro)
	else:
		_botao.remove_theme_stylebox_override("disabled")
