class_name BarraDoTopo
extends MarginContainer
## A barra do topo da partida (GDD §13): Vidas, Comida e Ouro, o botão Menu e, embaixo, o texto
## da onda (e, no modo de carga, as medidas). Só mostra: quem a abastece é a tela, a cada quadro.

const MARGEM_DO_RECORTE := 72
const MARGEM_LATERAL := 40
const ALTURA_DO_BOTAO := 120
const LARGURA_DO_MENU := 200
const ALTURA_DAS_MEDIDAS := 56
const TAMANHO_DO_TEXTO := 40

var botao_menu: Button
## O texto da onda; a seleção de tropa toma o lugar dele enquanto há seleção.
var onda: Label
var medidas: Label

## Quantas vezes cada texto foi refeito (só quando o número mudou; os testes conferem).
var refeitos := 0

var _vidas: Label
var _comida: Label
var _ouro: Label
var _ultimos: Array[int] = [-1, -1, -1]
var _chave_da_onda_mostrada: Array[int] = []


## Cria os nós; `dono` é a tela, para os nomes únicos (`%Vidas`, `%BotaoMenu` etc.) valerem nela.
## Chamar depois de pôr a barra na árvore, dentro da tela.
func montar(dono: Node, com_medidas: bool) -> void:
	name = "BarraDoTopo"
	unique_name_in_owner = true
	owner = dono
	set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	add_theme_constant_override("margin_top", MARGEM_DO_RECORTE)
	add_theme_constant_override("margin_left", MARGEM_LATERAL)
	add_theme_constant_override("margin_right", MARGEM_LATERAL)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	var coluna := VBoxContainer.new()
	coluna.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(coluna)
	var linha := HBoxContainer.new()
	linha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	linha.add_theme_constant_override("separation", 24)
	coluna.add_child(linha)

	_vidas = _texto("Vidas", linha, dono)
	_comida = _texto("Comida", linha, dono)
	_ouro = _texto("Ouro", linha, dono)

	botao_menu = Button.new()
	botao_menu.name = "BotaoMenu"
	botao_menu.unique_name_in_owner = true
	botao_menu.text = "Menu"
	botao_menu.custom_minimum_size = Vector2(LARGURA_DO_MENU, ALTURA_DO_BOTAO)
	linha.add_child(botao_menu)
	botao_menu.owner = dono

	onda = Label.new()
	onda.name = "Onda"
	onda.unique_name_in_owner = true
	onda.add_theme_font_size_override("font_size", TAMANHO_DO_TEXTO)
	coluna.add_child(onda)
	onda.owner = dono

	medidas = Label.new()
	medidas.name = "Medidas"
	medidas.unique_name_in_owner = true
	medidas.custom_minimum_size.y = ALTURA_DAS_MEDIDAS
	medidas.add_theme_font_size_override("font_size", 36)
	medidas.visible = com_medidas
	coluna.add_child(medidas)
	medidas.owner = dono


func atualizar(partida: Partida) -> void:
	if partida.vidas != _ultimos[0]:
		_ultimos[0] = partida.vidas
		_vidas.text = "Vidas %d" % partida.vidas
		refeitos += 1
	if partida.economia.comida != _ultimos[1]:
		_ultimos[1] = partida.economia.comida
		_comida.text = "Comida %d" % partida.economia.comida
		refeitos += 1
	if partida.economia.ouro != _ultimos[2]:
		_ultimos[2] = partida.economia.ouro
		_ouro.text = "Ouro %d" % partida.economia.ouro
		refeitos += 1
	var chave := _chave_da_onda(partida)
	if chave != _chave_da_onda_mostrada:
		_chave_da_onda_mostrada = chave
		onda.text = _texto_da_onda(partida)
		refeitos += 1


## O que muda o texto da onda: se já começou, quantas iniciaram e os segundos até a próxima.
func _chave_da_onda(partida: Partida) -> Array[int]:
	var ondas := partida.ondas
	if not ondas.ja_comecou():
		return [0, 0, 0]
	var segundos := -1
	if ondas.ha_proxima():
		segundos = ceili(float(ondas.passos_para_a_proxima(partida.relogio.passo)) / Relogio.PASSOS_POR_SEGUNDO)
	return [1, ondas.iniciadas, segundos]


## Antes da primeira onda convida a tocar no sinalizador; com próxima a caminho mostra a contagem.
func _texto_da_onda(partida: Partida) -> String:
	var ondas := partida.ondas
	if not ondas.ja_comecou():
		return "Toque no sinalizador para começar" if ondas.total() > 0 else ""
	var texto := "Onda %d de %d" % [ondas.iniciadas, ondas.total()]
	if ondas.ha_proxima():
		var passos := ondas.passos_para_a_proxima(partida.relogio.passo)
		texto += " · próxima em %d s" % ceili(float(passos) / Relogio.PASSOS_POR_SEGUNDO)
	return texto


func _texto(nome: String, linha: HBoxContainer, dono: Node) -> Label:
	var texto := Label.new()
	texto.name = nome
	texto.unique_name_in_owner = true
	texto.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texto.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	texto.add_theme_font_size_override("font_size", TAMANHO_DO_TEXTO)
	linha.add_child(texto)
	texto.owner = dono
	return texto
