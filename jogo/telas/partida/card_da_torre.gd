class_name CardDaTorre
extends PanelContainer
## O card da torre (GDD §9 e §13): construir num ponto vazio ou evoluir uma torre, com o que ela
## tem ou ganha e o custo. Não conhece a partida: recebe os textos e o que dá para comprar e avisa
## o que o jogador quer por sinais. Os tamanhos seguem o painel do castelo, e a altura é a mesma
## em todo estado (o texto reserva as três linhas e o motivo divide a linha do título), para o card não
## pular quando o botão liga ou desliga.

## Construir ou evoluir, conforme o que o card está mostrando.
signal comprar
signal fechar
## O jogador tocou no tipo de torre `indice` da escolha do ponto vazio (#275).
signal escolher_tipo(indice: int)

const MARGEM_LATERAL := PecasDePainel.MARGEM_LATERAL
const MARGEM_DE_BAIXO := PecasDePainel.MARGEM_DE_BAIXO
const MARGEM := 24
const SEPARACAO := 8
const TAMANHO_DO_TITULO := 40
const TAMANHO_DO_TEXTO := 30
const TAMANHO_DO_BOTAO := 30
const ALTURA_DO_BOTAO := 120
const LARGURA_DO_FECHAR := 220
const LINHAS_RESERVADAS := 3
const FUNDO_ALFA := 0.9
const COR_DO_MOTIVO := Color(1, 0.75, 0.45)
## O tipo de torre escolhido no ponto vazio (#275).
const COR_DO_TIPO_ESCOLHIDO := Color(0.85, 0.66, 0.25)
const COR_DA_LETRA_DO_TIPO_ESCOLHIDO := Color(0.12, 0.08, 0.04)

var _titulo: Label
var _texto: Label
var _motivo: Label
var _comprar: Button
## A escolha do tipo de torre no ponto vazio (#275): um botão por tipo, criado na primeira vez.
var _escolha: HBoxContainer
var _tipos: Array[Button] = []
var _dono_dos_nomes: Node


## Cria os nós; `dono` é a tela, para os nomes únicos (`%BotaoComprarTorre` etc.) valerem nela;
## sem dono, valem no próprio card. Chamar já dentro da árvore.
func montar(dono: Node = null) -> void:
	var raiz := dono if dono != null else self
	name = "CardDaTorre"
	unique_name_in_owner = true
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	PecasDePainel.ancorar_embaixo(self)
	PecasDePainel.fundo_translucido(self, FUNDO_ALFA)
	var margem := PecasDePainel.margem(MARGEM, self)
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", SEPARACAO)
	margem.add_child(coluna)

	# O motivo divide a linha do título, à direita: não ocupa uma linha só dele e a altura não muda
	# quando ele aparece. O card baixo deixa o campo à vista (e fora dos sinalizadores em 1440).
	# A escolha do tipo (#275) fica no alto; só aparece nas fases com mais de um tipo de torre.
	_dono_dos_nomes = raiz
	_escolha = HBoxContainer.new()
	_escolha.name = "EscolhaDaTorre"
	_escolha.unique_name_in_owner = true
	_escolha.add_theme_constant_override("separation", 16)
	_escolha.visible = false
	coluna.add_child(_escolha)
	_escolha.owner = raiz
	var cabecalho := HBoxContainer.new()
	coluna.add_child(cabecalho)
	_titulo = _rotulo("TituloDoCard", TAMANHO_DO_TITULO, cabecalho, raiz)
	_titulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_motivo = _rotulo("MotivoDoCard", TAMANHO_DO_TEXTO, cabecalho, raiz)
	_motivo.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_motivo.add_theme_color_override("font_color", COR_DO_MOTIVO)
	_texto = _rotulo("TextoDoCard", TAMANHO_DO_TEXTO, coluna, raiz)
	_texto.custom_minimum_size.y = _altura_de_linhas(_texto, LINHAS_RESERVADAS)

	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 16)
	# Sem o botão de comprar, o de fechar fica no canto, onde estava.
	linha.alignment = BoxContainer.ALIGNMENT_END
	coluna.add_child(linha)
	_comprar = _botao("BotaoComprarTorre", linha, raiz)
	_comprar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_comprar.pressed.connect(comprar.emit)
	var botao_fechar := _botao("BotaoFecharCard", linha, raiz)
	botao_fechar.text = "Fechar"
	botao_fechar.custom_minimum_size.x = LARGURA_DO_FECHAR
	botao_fechar.pressed.connect(fechar.emit)
	if dono != null:
		owner = dono


## `titulo`: "Construir torre", "Evoluir torre" ou "Torre no nível máximo". `linhas`: o que a torre
## tem ou ganha, uma por linha. `custo`: Ouro, ou -1 se não há o que comprar (o botão some).
## `pode_comprar`: se o saldo cobre (e a era permite); `motivo` diz por que não, quando não.
## O verbo do botão é a primeira palavra do título.
func mostrar(titulo: String, linhas: PackedStringArray, custo: int, pode_comprar: bool, motivo: String = "") -> void:
	visible = true
	PecasDePainel.atribuir(_titulo, titulo)
	PecasDePainel.atribuir(_texto, "\n".join(linhas))
	PecasDePainel.atribuir(_motivo, "" if pode_comprar else motivo)
	_comprar.visible = custo >= 0
	if custo >= 0:
		PecasDePainel.atribuir(_comprar, "%s (%d de Ouro)" % [titulo.get_slice(" ", 0), custo])
	_comprar.disabled = not pode_comprar


## A escolha do tipo de torre (#275): um botão por nome em `nomes` ("Catapulta · 450"), com o de
## índice `escolhido` aceso. `escolhido` -1 (a torre já construída) deixa a linha invisível e sem
## resposta ao toque, mas guardando o lugar, para o card não mudar de altura. Sem nomes (a fase tem um
## tipo só), a linha some.
func mostrar_tipos(nomes: PackedStringArray, escolhido: int) -> void:
	_escolha.visible = not nomes.is_empty()
	if nomes.is_empty():
		return
	while _tipos.size() < nomes.size():
		var indice := _tipos.size()
		var botao := _botao("BotaoTipoDaTorre%d" % indice, _escolha, _dono_dos_nomes)
		botao.toggle_mode = true
		_acender_quando_escolhido(botao)
		botao.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		botao.pressed.connect(func() -> void: escolher_tipo.emit(indice))
		_tipos.append(botao)
	for i in _tipos.size():
		var botao := _tipos[i]
		botao.visible = i < nomes.size()
		if i < nomes.size():
			PecasDePainel.atribuir(botao, nomes[i])
		botao.set_pressed_no_signal(i == escolhido)
		botao.disabled = escolhido < 0
	var alfa := 0.0 if escolhido < 0 else 1.0
	if _escolha.modulate.a != alfa:
		_escolha.modulate.a = alfa
	_escolha.mouse_filter = Control.MOUSE_FILTER_IGNORE if escolhido < 0 else Control.MOUSE_FILTER_PASS


## O tipo escolhido fica com o fundo dourado e a letra escura, para não se confundir com o outro.
func _acender_quando_escolhido(botao: Button) -> void:
	var aceso: StyleBox = botao.get_theme_stylebox(&"pressed").duplicate()
	if aceso is StyleBoxFlat:
		(aceso as StyleBoxFlat).bg_color = COR_DO_TIPO_ESCOLHIDO
	for estado in [&"pressed", &"hover_pressed"]:
		botao.add_theme_stylebox_override(estado, aceso)
	for cor in [&"font_pressed_color", &"font_hover_pressed_color"]:
		botao.add_theme_color_override(cor, COR_DA_LETRA_DO_TIPO_ESCOLHIDO)


## A altura exata de `quantas` linhas na fonte do rótulo.
func _altura_de_linhas(rotulo: Label, quantas: int) -> float:
	rotulo.text = "A" + "\nA".repeat(quantas - 1)
	var altura := rotulo.get_minimum_size().y
	rotulo.text = ""
	return altura


func _rotulo(nome: String, tamanho: int, pai: Control, dono: Node) -> Label:
	return PecasDePainel.rotulo(nome, tamanho, pai, dono)


func _botao(nome: String, pai: Control, dono: Node) -> Button:
	return PecasDePainel.botao(nome, "", ALTURA_DO_BOTAO, TAMANHO_DO_BOTAO, pai, dono)
