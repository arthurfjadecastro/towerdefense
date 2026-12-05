class_name PainelDoCastelo
extends PanelContainer
## O painel de treinar tropas (GDD §5.1 e §13): cartas, montagem, Repetir e presets. Guarda a
## `Composicao` que o jogador monta e não conhece a partida: recebe o saldo e os presets de
## quem o usa e avisa o que o jogador quer por sinais. A montagem só some quando a tela manda
## (`limpar_montagem`), depois que a partida aceitou a compra.

## `preset` é o índice do preset que ficou intacto na montagem, ou -1 se foi montagem.
signal confirmar(unidades: Array[FichaUnidade], preset: int)
signal repetir
signal salvar_preset(indice: int, unidades: Array[FichaUnidade])
signal fechar

const TAMANHO_DO_TITULO := 30
const TAMANHO_DO_TEXTO := 26
const TAMANHO_DA_CARTA := 22
const TAMANHO_DO_BOTAO := 30
const ALTURA_DO_BOTAO := 120
const ALTURA_DA_CARTA := 120
const LARGURA_DO_FECHAR := 220
const MARGEM := 6
const SEPARACAO := 6
const FUNDO_ALFA := 0.9
const PRESETS_NA_TELA := 3
const COR_DA_CARTA_SEM_SALDO := Color(1, 0.55, 0.5)
const COR_DO_MODO_SALVAR := Color(0.6, 1, 0.65)

var _cartas: Array[FichaUnidade] = []
var _botoes_das_cartas: Array[Button] = []
var _composicao := Composicao.new()
var _saldo := 0
var _tem_ultima := false
var _custo_da_ultima := 0
var _preset_intacto := -1
var _modo_salvar := false
var _nomes_dos_presets := PackedStringArray()
var _composicoes_dos_presets: Array = []
var _botoes_dos_presets: Array[Button] = []
var _texto_da_montagem: Label
var _botao_limpar: Button
var _botao_repetir: Button
var _botao_confirmar: Button
var _botao_salvar: Button
var _linha_das_cartas: HBoxContainer


## Cria os nós, com uma carta por ficha, na ordem. Os nomes únicos (`%Carta0`, `%BotaoConfirmar`
## etc.) valem no dono (a tela) ou, sem dono, no próprio painel. Chamar já dentro da árvore.
func montar(cartas: Array[FichaUnidade], dono: Node = null) -> void:
	_cartas = cartas
	var raiz := dono if dono != null else self
	name = "PainelDoCastelo"
	unique_name_in_owner = true
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	var fundo: StyleBox = get_theme_stylebox("panel", "PanelContainer").duplicate()
	if fundo is StyleBoxFlat:
		fundo.bg_color.a = FUNDO_ALFA
		# A margem de dentro é a do MarginContainer: cada pixel de altura conta nas telas curtas.
		fundo.content_margin_left = 0
		fundo.content_margin_right = 0
		fundo.content_margin_top = 0
		fundo.content_margin_bottom = 0
	add_theme_stylebox_override("panel", fundo)
	var margem := MarginContainer.new()
	for lado in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		margem.add_theme_constant_override(lado, MARGEM)
	add_child(margem)
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", SEPARACAO)
	margem.add_child(coluna)

	# Título, montagem e Fechar na mesma faixa e os botões em três filas: o painel precisa ser
	# baixo para não cobrir os sinalizadores quando a tela é curta.
	var topo := HBoxContainer.new()
	topo.add_theme_constant_override("separation", SEPARACAO)
	coluna.add_child(topo)
	var resumo := VBoxContainer.new()
	resumo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	resumo.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	resumo.add_theme_constant_override("separation", 0)
	topo.add_child(resumo)
	var titulo := Label.new()
	titulo.text = "Castelo"
	titulo.add_theme_font_size_override("font_size", TAMANHO_DO_TITULO)
	resumo.add_child(titulo)
	_texto_da_montagem = Label.new()
	_texto_da_montagem.name = "TextoDaMontagem"
	_texto_da_montagem.unique_name_in_owner = true
	_texto_da_montagem.add_theme_font_size_override("font_size", TAMANHO_DO_TEXTO)
	resumo.add_child(_texto_da_montagem)
	_texto_da_montagem.owner = raiz
	var botao_fechar := _botao("BotaoFecharCastelo", "Fechar", topo, raiz)
	botao_fechar.size_flags_horizontal = Control.SIZE_SHRINK_END
	botao_fechar.custom_minimum_size.x = LARGURA_DO_FECHAR
	botao_fechar.pressed.connect(fechar.emit)

	_linha_das_cartas = HBoxContainer.new()
	_linha_das_cartas.add_theme_constant_override("separation", SEPARACAO)
	coluna.add_child(_linha_das_cartas)
	for i in cartas.size():
		var carta := _botao("Carta%d" % i, _texto_da_carta(cartas[i]), _linha_das_cartas, raiz)
		carta.custom_minimum_size = Vector2(0, ALTURA_DA_CARTA)
		carta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		carta.add_theme_font_size_override("font_size", TAMANHO_DA_CARTA)
		carta.pressed.connect(_ao_tocar_na_carta.bind(i))
		_botoes_das_cartas.append(carta)

	var acoes := HBoxContainer.new()
	acoes.add_theme_constant_override("separation", SEPARACAO)
	coluna.add_child(acoes)
	_botao_limpar = _botao("BotaoLimpar", "Limpar", acoes, raiz)
	_botao_limpar.pressed.connect(limpar_montagem)
	_botao_repetir = _botao("BotaoRepetir", "Repetir", acoes, raiz)
	_botao_repetir.pressed.connect(_ao_tocar_em_repetir)
	_botao_confirmar = _botao("BotaoConfirmar", "", acoes, raiz)
	_botao_confirmar.size_flags_stretch_ratio = 1.6
	_botao_confirmar.pressed.connect(_ao_tocar_em_confirmar)

	var linha_dos_presets := HBoxContainer.new()
	linha_dos_presets.add_theme_constant_override("separation", SEPARACAO)
	coluna.add_child(linha_dos_presets)
	for i in PRESETS_NA_TELA:
		var preset := _botao("Preset%d" % i, "", linha_dos_presets, raiz)
		preset.pressed.connect(_ao_tocar_no_preset.bind(i))
		_botoes_dos_presets.append(preset)
	_botao_salvar = _botao("BotaoSalvarPreset", "Salvar preset", linha_dos_presets, raiz)
	_botao_salvar.pressed.connect(_ao_tocar_em_salvar)
	if dono != null:
		owner = dono
	_atualizar_tudo()


## Chamado a cada quadro pela tela. `destino` é o texto do botão de confirmar (GDD §5.1).
func atualizar(saldo_de_comida: int, tem_ultima: bool, custo_da_ultima: int, destino: String) -> void:
	_saldo = saldo_de_comida
	_tem_ultima = tem_ultima
	_custo_da_ultima = custo_da_ultima
	_atribuir(_botao_confirmar, destino)
	_atualizar_tudo()


## Cada composição é um `Array[FichaUnidade]`; `nomes` e `composicoes` andam juntos.
func definir_presets(nomes: PackedStringArray, composicoes: Array) -> void:
	_nomes_dos_presets = nomes
	_composicoes_dos_presets = composicoes
	_atualizar_tudo()


func composicao() -> Composicao:
	return _composicao


## A tela chama depois de uma compra aceita.
func limpar_montagem() -> void:
	_composicao.limpar()
	_preset_intacto = -1
	_atualizar_tudo()


func _ao_tocar_na_carta(indice: int) -> void:
	var ficha := _cartas[indice]
	# `pressed.emit()` passa por cima de botão desligado: a regra é conferida aqui também.
	if not _composicao.cabe(ficha, _saldo):
		return
	_composicao.adicionar(ficha)
	_preset_intacto = -1
	_atualizar_tudo()


func _ao_tocar_em_confirmar() -> void:
	if not _pode_confirmar():
		return
	confirmar.emit(_composicao.unidades.duplicate(), _preset_intacto)


func _ao_tocar_em_repetir() -> void:
	if _pode_repetir():
		repetir.emit()


func _ao_tocar_em_salvar() -> void:
	if not _composicao.pode_confirmar():
		return
	_modo_salvar = not _modo_salvar
	_atualizar_tudo()


func _ao_tocar_no_preset(indice: int) -> void:
	if indice >= _composicoes_dos_presets.size():
		return
	if _modo_salvar:
		if not _composicao.pode_confirmar():
			return
		_modo_salvar = false
		salvar_preset.emit(indice, _composicao.unidades.duplicate())
		_atualizar_tudo()
		return
	var unidades: Array[FichaUnidade] = _composicoes_dos_presets[indice]
	if Composicao.custo_de(unidades) > _saldo:
		return
	_composicao.limpar()
	for ficha in unidades:
		_composicao.adicionar(ficha)
	_preset_intacto = indice
	_atualizar_tudo()


func _pode_confirmar() -> bool:
	return _composicao.pode_confirmar() and _composicao.custo() <= _saldo


func _pode_repetir() -> bool:
	return _tem_ultima and _custo_da_ultima <= _saldo


func _atualizar_tudo() -> void:
	if _botao_confirmar == null:
		return
	if _modo_salvar and not _composicao.pode_confirmar():
		_modo_salvar = false
	for i in _botoes_das_cartas.size():
		var cabe := _composicao.cabe(_cartas[i], _saldo)
		_botoes_das_cartas[i].disabled = not cabe
		_botoes_das_cartas[i].modulate = Color.WHITE if cabe else COR_DA_CARTA_SEM_SALDO
	_atribuir(_texto_da_montagem, _texto_da_montagem_agora())
	_botao_limpar.disabled = _composicao.quantidade() == 0
	_botao_confirmar.disabled = not _pode_confirmar()
	_atribuir(_botao_repetir, "Repetir (%d)" % _custo_da_ultima if _tem_ultima else "Repetir")
	_botao_repetir.disabled = not _pode_repetir()
	_botao_salvar.disabled = not _composicao.pode_confirmar()
	_botao_salvar.modulate = COR_DO_MODO_SALVAR if _modo_salvar else Color.WHITE
	_atualizar_presets()


func _atualizar_presets() -> void:
	for i in _botoes_dos_presets.size():
		var botao := _botoes_dos_presets[i]
		var existe := i < _composicoes_dos_presets.size() and i < _nomes_dos_presets.size()
		botao.visible = existe
		if not existe:
			continue
		var custo := Composicao.custo_de(_composicoes_dos_presets[i])
		if _modo_salvar:
			_atribuir(botao, "Salvar em %s" % _nomes_dos_presets[i])
			botao.disabled = false
		else:
			_atribuir(botao, "%s (%d)" % [_nomes_dos_presets[i], custo])
			botao.disabled = custo > _saldo


func _texto_da_montagem_agora() -> String:
	var primeira := "Tropa %d de %d · %d de Comida" % [_composicao.quantidade(),
			Composicao.MAXIMO_DE_UNIDADES, _composicao.custo()]
	if _composicao.quantidade() == 0:
		return primeira + "\nToque nas cartas para montar"
	var partes := PackedStringArray()
	for ficha in _cartas:
		var quantas := _composicao.unidades.count(ficha)
		if quantas > 0:
			partes.append("%d %s" % [quantas, ficha.nome])
	return primeira + "\n" + ", ".join(partes)


func _texto_da_carta(ficha: FichaUnidade) -> String:
	return "%s\n%d de Comida\nVida %d · Ataque %d · Defesa %d" % [ficha.nome, ficha.custo_comida,
			roundi(ficha.vida), roundi(ficha.ataque), roundi(ficha.defesa)]


## Só mexe no nó quando o texto muda: trocar texto igual refaz o desenho à toa.
func _atribuir(no: Control, texto: String) -> void:
	if no.text != texto:
		no.text = texto


func _botao(nome: String, texto: String, pai: Control, dono: Node) -> Button:
	var botao := Button.new()
	botao.name = nome
	botao.unique_name_in_owner = true
	botao.text = texto
	botao.custom_minimum_size.y = ALTURA_DO_BOTAO
	botao.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	botao.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	botao.add_theme_font_size_override("font_size", TAMANHO_DO_BOTAO)
	pai.add_child(botao)
	botao.owner = dono
	return botao
