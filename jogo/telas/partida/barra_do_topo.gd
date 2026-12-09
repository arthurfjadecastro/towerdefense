class_name BarraDoTopo
extends MarginContainer
## A barra do topo da partida (GDD §13): Vidas, Comida e Ouro e o botão Menu; embaixo, o texto da
## onda e, à direita dele, Pausa e velocidade (#199); no modo de carga, as medidas. Só mostra: quem a
## abastece é a tela, a cada quadro, e quem liga Pausa e velocidade é a `LigacaoDasPausas`.

const MARGEM_DO_RECORTE := 72
const MARGEM_LATERAL := 40
const ALTURA_DO_BOTAO := 120
const LARGURA_DO_MENU := 200
const ALTURA_DAS_MEDIDAS := 56
const TAMANHO_DO_TEXTO := 40
## Pausa e velocidade (#199): largos o bastante para `Continuar`, com a margem do texto menor que a do
## tema (32 px de cada lado não deixariam `Continuar` caber em 180).
const LARGURA_DO_TEMPO := 180
const TAMANHO_DO_TEXTO_DO_TEMPO := 30
const MARGEM_DO_TEXTO_DO_TEMPO := 12
const SEPARACAO := 16
## As vidas ficam desta cor logo depois de uma cair (GDD §3.4).
const COR_DAS_VIDAS_PERDIDAS := Color(1, 0.3, 0.25)

var botao_menu: Button
## O texto da onda: sempre visível (a seleção de tropa tem a faixa dela, embaixo). Quebra em duas
## linhas se não couber ao lado de Pausa e velocidade.
var onda: Label
var medidas: Label
## Pausa e velocidade, lado a lado, à direita da linha da onda; a `LigacaoDasPausas` os liga.
var grupo_do_tempo: HBoxContainer
var botao_pausa: Button
var botao_velocidade: Button

## Quantas vezes cada texto foi refeito (só quando o número mudou; os testes conferem).
var refeitos := 0
## Quantas vezes os textos de Pausa e velocidade foram refeitos (só quando mudam).
var textos_do_tempo_refeitos := 0
var _velocidade_mostrada := 1

var _vidas: Label
var _vidas_em_vermelho := false
var _comida: Label
var _ouro: Label
var _ultimos: Array[int] = [-1, -1, -1]
## O que o texto da onda mostra agora: se já começou, quantas iniciaram e os segundos até a próxima.
var _onda_comecou := -1
var _onda_iniciadas := -1
var _onda_segundos := -2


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

	var linha_da_onda := HBoxContainer.new()
	linha_da_onda.mouse_filter = Control.MOUSE_FILTER_IGNORE
	linha_da_onda.add_theme_constant_override("separation", SEPARACAO)
	# A altura da linha não depende de Pausa e velocidade estarem à vista: a área do mapa não muda.
	linha_da_onda.custom_minimum_size.y = ALTURA_DO_BOTAO
	coluna.add_child(linha_da_onda)

	onda = Label.new()
	onda.name = "Onda"
	onda.unique_name_in_owner = true
	onda.add_theme_font_size_override("font_size", TAMANHO_DO_TEXTO)
	onda.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	onda.size_flags_vertical = Control.SIZE_FILL
	onda.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	onda.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# Sem isto, antes do primeiro layout (largura zero) o rótulo pediria uma linha por palavra e a
	# barra, e com ela o topo da área do mapa, cresceria por um quadro. A linha tem 120 de altura:
	# cabem duas linhas da fonte 40 (os testes conferem que nenhuma fica escondida).
	onda.clip_text = true
	linha_da_onda.add_child(onda)
	onda.owner = dono

	grupo_do_tempo = HBoxContainer.new()
	grupo_do_tempo.name = "GrupoDoTempo"
	grupo_do_tempo.unique_name_in_owner = true
	grupo_do_tempo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grupo_do_tempo.add_theme_constant_override("separation", SEPARACAO)
	linha_da_onda.add_child(grupo_do_tempo)
	grupo_do_tempo.owner = dono
	botao_pausa = _botao_do_tempo("BotaoPausaTatica", "Pausa", dono)
	botao_velocidade = _botao_do_tempo("BotaoVelocidade", "1x", dono)

	medidas = Label.new()
	medidas.name = "Medidas"
	medidas.unique_name_in_owner = true
	medidas.custom_minimum_size.y = ALTURA_DAS_MEDIDAS
	medidas.add_theme_font_size_override("font_size", 36)
	medidas.visible = com_medidas
	coluna.add_child(medidas)
	medidas.owner = dono


## O texto do botão de pausa (`Pausa` ou `Continuar`) e o da velocidade atual (`1x` ou `2x`).
func definir_textos_do_tempo(da_pausa: String, velocidade: int) -> void:
	if da_pausa == botao_pausa.text and velocidade == _velocidade_mostrada:
		return
	textos_do_tempo_refeitos += 1
	_velocidade_mostrada = velocidade
	botao_pausa.text = da_pausa
	botao_velocidade.text = "%dx" % velocidade


## Pinta o texto das vidas de vermelho ou o devolve à cor normal; só mexe no tema quando muda.
func destacar_vidas(vermelho: bool) -> void:
	if vermelho == _vidas_em_vermelho:
		return
	_vidas_em_vermelho = vermelho
	if vermelho:
		_vidas.add_theme_color_override("font_color", COR_DAS_VIDAS_PERDIDAS)
	else:
		_vidas.remove_theme_color_override("font_color")


func cor_das_vidas() -> Color:
	return _vidas.get_theme_color("font_color")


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
	var ondas := partida.ondas
	var comecou := 1 if ondas.ja_comecou() else 0
	var iniciadas := ondas.iniciadas if comecou == 1 else 0
	var segundos := -1
	if comecou == 1 and ondas.ha_proxima():
		segundos = ceili(float(ondas.passos_para_a_proxima(partida.relogio.passo)) / Relogio.PASSOS_POR_SEGUNDO)
	if comecou != _onda_comecou or iniciadas != _onda_iniciadas or segundos != _onda_segundos:
		_onda_comecou = comecou
		_onda_iniciadas = iniciadas
		_onda_segundos = segundos
		onda.text = _texto_da_onda(partida)
		refeitos += 1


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


func _botao_do_tempo(nome: String, texto: String, dono: Node) -> Button:
	var botao := Button.new()
	botao.name = nome
	botao.unique_name_in_owner = true
	botao.text = texto
	botao.custom_minimum_size = Vector2(LARGURA_DO_TEMPO, ALTURA_DO_BOTAO)
	botao.add_theme_font_size_override("font_size", TAMANHO_DO_TEXTO_DO_TEMPO)
	grupo_do_tempo.add_child(botao)
	botao.owner = dono
	PecasDePainel.estreitar_a_margem_do_texto(botao, MARGEM_DO_TEXTO_DO_TEMPO)
	return botao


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
