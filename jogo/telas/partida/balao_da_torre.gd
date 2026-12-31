class_name BalaoDaTorre
extends PanelContainer
## O balão da torre construída (pedido do John em 20/12/2026): ao lado da torre tocada, sem cobrir o
## campo de baixo a cima como o card. Mostra o nível, o que a próxima evolução dá, o "Evoluir · 150 de
## Ouro" (dourado; vermelho quando falta Ouro) e as "Melhorias · Em breve", trancadas: as melhorias de
## cada era são as tecnologias, que ficam para depois do MVP. Não conhece a partida: recebe os textos e
## avisa por sinal. Fecha como o card: o toque fora dele, no mapa.

## O jogador tocou no Evoluir.
signal evoluir

const LARGURA := 520
const MARGEM := 20
const SEPARACAO := 10
## Distância entre o balão e a torre.
const AFASTAMENTO := 16
const TAMANHO_DO_TITULO := 32
const TAMANHO_DO_TEXTO := 28
const TAMANHO_DO_BOTAO := 30
## A moeda à direita do preço (pedido do John em 21/12/2026).
const LADO_DA_MOEDA := 40
const ALTURA_DO_EVOLUIR := 110
const ALTURA_DAS_MELHORIAS := 96
const FUNDO_ALFA := 0.94
const TEXTO_DO_MAXIMO := "Nível máximo"
const TEXTO_DAS_MELHORIAS := "Melhorias · Em breve"
const ARTE_DO_CADEADO := "res://arte/painel/icone_cadeado.png"
const COR_DO_MOTIVO := Color(1, 0.75, 0.45)
const COR_DO_EVOLUIR := AbaDasEras.COR_DO_EVOLUIR
const COR_DA_BORDA_DO_EVOLUIR := AbaDasEras.COR_DA_BORDA_DO_EVOLUIR
const COR_DO_TEXTO_DO_EVOLUIR := AbaDasEras.COR_DO_TEXTO_DO_EVOLUIR
const COR_SEM_OURO := AbaDasEras.COR_SEM_OURO
## A letra do Evoluir desligado: clara o bastante para ler o preço no fundo vermelho.
const COR_DO_TEXTO_DESLIGADO := Color(0.95, 0.84, 0.78)

var _titulo: Label
var _texto: Label
var _motivo: Label
var _evoluir: Button
var _melhorias: Button
var _estilo_desligado: StyleBox
var _estilo_sem_ouro: StyleBox


## Cria os nós; `dono` é a tela, para os nomes únicos (`%BotaoEvoluirTorre` etc.) valerem nela.
func montar(dono: Node = null) -> void:
	var raiz := dono if dono != null else self
	name = "BalaoDaTorre"
	unique_name_in_owner = true
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size.x = LARGURA
	PecasDePainel.fundo_translucido(self, FUNDO_ALFA)
	var margem := PecasDePainel.margem(MARGEM, self)
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", SEPARACAO)
	margem.add_child(coluna)
	_titulo = PecasDePainel.rotulo("TituloDoBalao", TAMANHO_DO_TITULO, coluna, raiz)
	_texto = PecasDePainel.rotulo("TextoDoBalao", TAMANHO_DO_TEXTO, coluna, raiz)
	_texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# Com a quebra de linha, a altura do texto depende da largura: fixa a largura dele, para o balão
	# saber a própria altura antes de ser posto ao lado da torre.
	var fundo := get_theme_stylebox(&"panel")
	_texto.custom_minimum_size.x = LARGURA - 2 * MARGEM - fundo.get_margin(SIDE_LEFT) - fundo.get_margin(SIDE_RIGHT)
	_motivo = PecasDePainel.rotulo("MotivoDoBalao", TAMANHO_DO_TEXTO, coluna, raiz)
	_motivo.add_theme_color_override("font_color", COR_DO_MOTIVO)
	_evoluir = PecasDePainel.botao("BotaoEvoluirTorre", "", ALTURA_DO_EVOLUIR, TAMANHO_DO_BOTAO, coluna, raiz)
	_evoluir.pressed.connect(evoluir.emit)
	IconeDaMoeda.no_botao(_evoluir, IconeDaMoeda.Moeda.OURO, LADO_DA_MOEDA)
	_dourar(_evoluir)
	_melhorias = PecasDePainel.botao("BotaoMelhoriasDaTorre", TEXTO_DAS_MELHORIAS, ALTURA_DAS_MELHORIAS,
			TAMANHO_DO_TEXTO, coluna, raiz)
	_melhorias.icon = load(ARTE_DO_CADEADO)
	_melhorias.expand_icon = true
	_melhorias.add_theme_constant_override("icon_max_width", 40)
	_melhorias.disabled = true
	if dono != null:
		owner = dono


## `titulo`: "Torre de flechas · Nível 1". `linhas`: o que a evolução dá (no nível máximo, o que a
## torre tem). `custo`: Ouro da evolução, ou -1 no nível máximo (o Evoluir some). `motivo` diz por que
## não dá, quando não dá; `sem_ouro` pinta o Evoluir de vermelho (a falta é de Ouro).
func mostrar(titulo: String, linhas: PackedStringArray, custo: int, pode_evoluir: bool, motivo := "",
		sem_ouro := false) -> void:
	visible = true
	PecasDePainel.atribuir(_titulo, titulo)
	PecasDePainel.atribuir(_texto, "\n".join(linhas))
	_evoluir.visible = custo >= 0
	if custo < 0:
		motivo = TEXTO_DO_MAXIMO
	else:
		PecasDePainel.atribuir(_evoluir, "Evoluir · %d de Ouro" % custo)
	_evoluir.disabled = not pode_evoluir
	PecasDePainel.atribuir(_motivo, "" if pode_evoluir else motivo)
	_motivo.visible = not _motivo.text.is_empty()
	var desligado := _estilo_sem_ouro if sem_ouro else _estilo_desligado
	if _evoluir.get_theme_stylebox(&"disabled") != desligado:
		_evoluir.add_theme_stylebox_override(&"disabled", desligado)
	reset_size()


## Põe o balão ao lado de `torre` (a área dela na tela): à direita quando cabe, senão à esquerda, na
## altura do meio dela, sem sair de `area` (o campo entre a barra do topo e a base).
func posicionar(torre: Rect2, area: Rect2) -> void:
	reset_size()
	var tamanho := get_combined_minimum_size()
	var x := torre.end.x + AFASTAMENTO
	if x + tamanho.x > area.end.x:
		x = torre.position.x - AFASTAMENTO - tamanho.x
	x = clampf(x, area.position.x, maxf(area.position.x, area.end.x - tamanho.x))
	var y := torre.get_center().y - tamanho.y / 2.0
	y = clampf(y, area.position.y, maxf(area.position.y, area.end.y - tamanho.y))
	position = Vector2(x, y)


func fechar() -> void:
	visible = false


## O Evoluir dourado, como o da aba das eras; desligado fica com o fundo do tema, ou vermelho sem Ouro.
func _dourar(botao: Button) -> void:
	_estilo_desligado = botao.get_theme_stylebox(&"disabled", &"Button").duplicate()
	var vermelho: StyleBox = _estilo_desligado.duplicate()
	if vermelho is StyleBoxFlat:
		(vermelho as StyleBoxFlat).bg_color = COR_SEM_OURO
	_estilo_sem_ouro = vermelho
	for estado in [&"normal", &"hover", &"pressed", &"focus"]:
		var dourado: StyleBox = botao.get_theme_stylebox(estado, &"Button").duplicate()
		if dourado is StyleBoxFlat:
			(dourado as StyleBoxFlat).bg_color = COR_DO_EVOLUIR.darkened(0.12) if estado == &"pressed" else COR_DO_EVOLUIR
			(dourado as StyleBoxFlat).border_color = COR_DA_BORDA_DO_EVOLUIR
		botao.add_theme_stylebox_override(estado, dourado)
	botao.add_theme_stylebox_override(&"disabled", _estilo_desligado)
	for cor in [&"font_color", &"font_hover_color", &"font_pressed_color", &"font_focus_color"]:
		botao.add_theme_color_override(cor, COR_DO_TEXTO_DO_EVOLUIR)
	botao.add_theme_color_override(&"font_disabled_color", COR_DO_TEXTO_DESLIGADO)
