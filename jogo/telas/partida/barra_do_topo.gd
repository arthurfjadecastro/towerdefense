class_name BarraDoTopo
extends MarginContainer
## A barra do topo da partida (GDD §13): Vidas, Comida e Ouro e o botão Menu; embaixo, o texto da
## onda e, à direita dele, Pausa e velocidade (#199); no modo de carga, as medidas. Só mostra: quem a
## abastece é a tela, a cada quadro, e quem liga Pausa e velocidade é a `LigacaoDasPausas`.
##
## A linha da onda também mostra o aviso de modo (pausa tática, #199; modo bandeira, #200), em destaque,
## no lugar do texto da onda: um jeito só, `mostrar_o_aviso`, para os dois.

## Os toques em Pausa e na velocidade (#199).
signal pausa_pedida
signal velocidade_pedida

const MARGEM_DO_RECORTE := 72
const MARGEM_LATERAL := 40
const ALTURA_DO_BOTAO := 120
const LARGURA_DO_MENU := 200
const ALTURA_DAS_MEDIDAS := 56
const TAMANHO_DO_TEXTO := 40
const SEPARACAO := 16
## Os avisos de modo que a linha da onda mostra no lugar do texto da onda. Com mais de um ligado, vale o
## primeiro de `PRIORIDADE_DOS_AVISOS`.
enum Aviso { NENHUM, PAUSA_TATICA, MODO_BANDEIRA }
const PRIORIDADE_DOS_AVISOS: Array[Aviso] = [Aviso.PAUSA_TATICA, Aviso.MODO_BANDEIRA]
const TEXTO_DA_PAUSA_TATICA := "Pausa tática: olhe o mapa, sem dar ordens"
const TEXTO_DO_MODO_BANDEIRA := "Toque no mapa para pôr a bandeira. Toque nela para cancelar."
## O tamanho da fonte dos avisos: o maior em que o aviso mais comprido, o do modo bandeira, cabe em duas
## linhas no rótulo da onda (608 px ao lado de Pausa e velocidade, em 1080). A primeira linha que a quebra
## faz, "Toque no mapa para pôr a bandeira.", mede 598 px em 34; em 36 mede 633 e a quebra cai antes de
## "bandeira.", o que leva o texto a três linhas (em 40, o tamanho do texto da onda, também).
const TAMANHO_DO_AVISO := 34
const TEXTOS_DOS_AVISOS := {
	Aviso.PAUSA_TATICA: TEXTO_DA_PAUSA_TATICA,
	Aviso.MODO_BANDEIRA: TEXTO_DO_MODO_BANDEIRA,
}
## As vidas ficam desta cor logo depois de uma cair (GDD §3.4).
const COR_DAS_VIDAS_PERDIDAS := Color(1, 0.3, 0.25)

var botao_menu: Button
## O texto da onda: sempre visível (a seleção de tropa tem a faixa dela, embaixo). Quebra em duas
## linhas se não couber ao lado de Pausa e velocidade.
var onda: Label
var medidas: Label

## Quantas vezes cada texto foi refeito (só quando o número mudou; os testes conferem).
var refeitos := 0
## Quantas vezes os textos de Pausa e velocidade foram refeitos (só quando mudam).
var textos_do_tempo_refeitos := 0
var _velocidade_mostrada := 1
## O texto da onda de agora, guardado mesmo enquanto um aviso o tira da linha.
var _texto_da_onda := ""
## Os avisos ligados agora (o que a linha mostra é o de maior prioridade entre eles).
var _avisos_ligados: Array[Aviso] = []
var _aviso_mostrado := Aviso.NENHUM

## Pausa e velocidade, lado a lado, à direita da linha da onda; quem os liga é a `LigacaoDasPausas`,
## pelos sinais.
var _grupo_do_tempo: HBoxContainer
var _pausa: Button
var _velocidade: Button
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

	_grupo_do_tempo = HBoxContainer.new()
	_grupo_do_tempo.name = "GrupoDoTempo"
	_grupo_do_tempo.unique_name_in_owner = true
	_grupo_do_tempo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_grupo_do_tempo.add_theme_constant_override("separation", SEPARACAO)
	linha_da_onda.add_child(_grupo_do_tempo)
	_grupo_do_tempo.owner = dono
	_pausa = PecasDePainel.botao_de_comando("BotaoPausaTatica", "Pausa", _grupo_do_tempo, dono)
	_pausa.pressed.connect(pausa_pedida.emit)
	_velocidade = PecasDePainel.botao_de_comando("BotaoVelocidade", "1x", _grupo_do_tempo, dono)
	_velocidade.pressed.connect(velocidade_pedida.emit)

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
	if da_pausa == _pausa.text and velocidade == _velocidade_mostrada:
		return
	textos_do_tempo_refeitos += 1
	_velocidade_mostrada = velocidade
	_pausa.text = da_pausa
	_velocidade.text = "%dx" % velocidade


## Pausa e velocidade à vista ou não (com a partida encerrada saem).
func mostrar_o_tempo(visivel: bool) -> void:
	_grupo_do_tempo.visible = visivel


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
		_texto_da_onda = texto_da_onda(comecou == 1, iniciadas, ondas.total(), segundos)
		refeitos += 1
		if _aviso_mostrado == Aviso.NENHUM:
			onda.text = _texto_da_onda


## Liga ou desliga o aviso `qual`. Com algum ligado, a linha da onda mostra o de maior prioridade, na
## cor de destaque da interface (a da tropa selecionada) e em `TAMANHO_DO_AVISO`; sem nenhum, volta o
## texto da onda de agora, na cor e no tamanho de sempre. Só mexe na linha quando o que ela mostra muda.
func mostrar_o_aviso(qual: Aviso, ligado: bool) -> void:
	if qual == Aviso.NENHUM or _avisos_ligados.has(qual) == ligado:
		return
	if ligado:
		_avisos_ligados.append(qual)
	else:
		_avisos_ligados.erase(qual)
	var vencedor := Aviso.NENHUM
	for cada in PRIORIDADE_DOS_AVISOS:
		if _avisos_ligados.has(cada):
			vencedor = cada
			break
	if vencedor == _aviso_mostrado:
		return
	_aviso_mostrado = vencedor
	if vencedor == Aviso.NENHUM:
		onda.text = _texto_da_onda
		onda.remove_theme_color_override("font_color")
		onda.add_theme_font_size_override("font_size", TAMANHO_DO_TEXTO)
	else:
		onda.text = TEXTOS_DOS_AVISOS[vencedor]
		onda.add_theme_color_override("font_color", DesenhoDeTropas.COR_DO_DESTAQUE)
		onda.add_theme_font_size_override("font_size", TAMANHO_DO_AVISO)


## O aviso que a linha da onda mostra agora (`NENHUM`: o texto da onda).
func aviso_a_vista() -> Aviso:
	return _aviso_mostrado


## O texto da linha da onda. Antes da primeira onda convida a tocar no sinalizador; depois, a onda
## e, com próxima a caminho (`segundos` >= 0), quanto falta para ela.
static func texto_da_onda(comecou: bool, iniciadas: int, total: int, segundos: int) -> String:
	if not comecou:
		return "Toque no sinalizador para começar" if total > 0 else ""
	var texto := "Onda %d de %d" % [iniciadas, total]
	if segundos >= 0:
		texto += " · próxima em %d s" % segundos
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
