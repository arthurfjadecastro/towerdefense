class_name BarraDoTopo
extends MarginContainer
## A barra do topo da partida (GDD §13): Vidas, Comida e Ouro, as tropas em campo e o teto delas numa segunda
## linha (GDD §6.6; em vermelho no limite), e o botão Menu; embaixo, o texto da
## onda e, à direita dele, Pausa e velocidade (#199); no modo de carga, as medidas. Só mostra: quem a
## abastece é a tela, a cada quadro, e quem liga Pausa e velocidade é a `LigacaoDasPausas`.
##
## A linha da onda também mostra o aviso de modo (a pausa tática, #199), em destaque, no lugar do texto
## da onda, por `mostrar_o_aviso`; um aviso novo entra em `Aviso`, `PRIORIDADE_DOS_AVISOS` e
## `TEXTOS_DOS_AVISOS`.
##
## Sobre o mapa pintado (a cachoeira branca, as pedras) o texto solto não se lia (#255). Os textos (Vidas,
## Comida, Ouro e a linha da onda) ganham um contorno escuro, que os separa de qualquer fundo; atrás deles,
## uma faixa escura leve só apoia a leitura, sem esconder a pintura. A faixa é desenhada no `_draw` da
## barra, atrás dos filhos: não muda o tamanho de nada, não pega toque e não passa por baixo dos botões.

## Os toques em Pausa e na velocidade (#199).
signal pausa_pedida
signal velocidade_pedida

const MARGEM_DO_RECORTE := 72
const MARGEM_LATERAL := 40
const ALTURA_DO_BOTAO := 120
const LARGURA_DO_MENU := 200
const ALTURA_DAS_MEDIDAS := 56
const TAMANHO_DO_TEXTO := 40
## O ícone antes dos contadores de Comida e de Ouro.
const LADO_DO_ICONE := 48.0
const FOLGA_DO_ICONE := 2
const SEPARACAO := 16
## Os avisos de modo que a linha da onda mostra no lugar do texto da onda. Com mais de um ligado, vale o
## primeiro de `PRIORIDADE_DOS_AVISOS`.
enum Aviso { NENHUM, PAUSA_TATICA }
const PRIORIDADE_DOS_AVISOS: Array[Aviso] = [Aviso.PAUSA_TATICA]
const TEXTO_DA_PAUSA_TATICA := "Pausa tática: olhe o mapa, sem dar ordens"
## O tamanho da fonte dos avisos, menor que o do texto da onda, para o aviso caber em duas linhas no
## rótulo da onda (608 px ao lado de Pausa e velocidade, em 1080; test_pausas_na_tela.gd confere).
const TAMANHO_DO_AVISO := 34
const TEXTOS_DOS_AVISOS := {
	Aviso.PAUSA_TATICA: TEXTO_DA_PAUSA_TATICA,
}
## As vidas ficam desta cor logo depois de uma cair (GDD §3.4).
const COR_DAS_VIDAS_PERDIDAS := Color(1, 0.3, 0.25)
## As tropas em campo ficam desta cor quando o teto é atingido (GDD §6.6).
const COR_DO_LIMITE := COR_DAS_VIDAS_PERDIDAS
const TEXTO_DAS_TROPAS := "Tropas %d/%d"
const ARTE_DAS_TROPAS := "res://arte/painel/icone_tropa.png"
## O contorno dos textos: a cor escura dos nomes da montagem (`LugaresDaMontagem`), a mesma dos contornos
## do chão. O texto do tema, o vermelho das vidas e o amarelo do aviso ficam a 4,5 para 1 ou mais contra
## ele (`test_legibilidade_sobre_o_cenario.gd`): o contorno isola o texto de qualquer fundo.
const COR_DO_CONTORNO_DO_TEXTO := ContornoEscuro.COR
const CONTORNO_DO_TEXTO := 8
## A faixa atrás dos textos: a cor do botão pressionado do tema, translúcida o bastante para a pintura (a
## cachoeira) aparecer por trás. Ela só apoia: quem garante o contraste é o contorno. O canto é o do
## botão; sem borda, porque não é botão.
const COR_DA_FAIXA := Color(0.1, 0.09, 0.08, 0.55)
const CANTO_DA_FAIXA := 14
## Quanto a faixa passa da borda esquerda dos textos (dentro da margem lateral).
const SOBRA_DA_FAIXA := 16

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
## As tropas em campo e o teto (pedido do John em 26/12/2026): some numa fase sem teto.
var _grupo_das_tropas: HBoxContainer
var _tropas: Label
var _tropas_vistas := Vector2i(-1, -1)
var _vidas: Label
var _vidas_em_vermelho := false
var _comida: Label
var _ouro: Label
var _ultimos: Array[int] = [-1, -1, -1]
## O que o texto da onda mostra agora: se já começou, quantas iniciaram e os segundos até a próxima.
var _onda_comecou := -1
var _onda_iniciadas := -1
var _onda_segundos := -2
## As linhas da barra (a dos números e Menu, a da onda e do tempo): a faixa segue a altura delas.
var _linha: HBoxContainer
var _linha_da_onda: HBoxContainer
## Os estilos das duas partes da faixa (os cantos mudam com a largura de cada uma).
var _estilos_da_faixa: Array[StyleBoxFlat] = []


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
	_linha = linha
	linha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	linha.add_theme_constant_override("separation", 24)
	coluna.add_child(linha)

	# Duas linhas de texto na altura do botão Menu: a barra não cresce.
	var numeros := VBoxContainer.new()
	numeros.mouse_filter = Control.MOUSE_FILTER_IGNORE
	numeros.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	numeros.alignment = BoxContainer.ALIGNMENT_CENTER
	numeros.add_theme_constant_override("separation", 0)
	linha.add_child(numeros)
	var recursos := HBoxContainer.new()
	recursos.mouse_filter = Control.MOUSE_FILTER_IGNORE
	recursos.add_theme_constant_override("separation", 24)
	numeros.add_child(recursos)

	_vidas = _texto("Vidas", recursos, dono)
	_comida = _texto("Comida", _com_icone("IconeDaComidaNoTopo", IconeDaMoeda.Moeda.COMIDA, recursos, dono), dono)
	_ouro = _texto("Ouro", _com_icone("IconeDoOuroNoTopo", IconeDaMoeda.Moeda.OURO, recursos, dono), dono)
	_grupo_das_tropas = _com_icone("IconeDasTropasNoTopo", IconeDaMoeda.Moeda.COMIDA, numeros, dono)
	(_grupo_das_tropas.get_child(0) as TextureRect).texture = load(ARTE_DAS_TROPAS)
	_tropas = _texto("Tropas", _grupo_das_tropas, dono)

	botao_menu = Button.new()
	botao_menu.name = "BotaoMenu"
	botao_menu.unique_name_in_owner = true
	botao_menu.text = "Menu"
	botao_menu.custom_minimum_size = Vector2(LARGURA_DO_MENU, ALTURA_DO_BOTAO)
	linha.add_child(botao_menu)
	botao_menu.owner = dono

	var linha_da_onda := HBoxContainer.new()
	_linha_da_onda = linha_da_onda
	linha_da_onda.mouse_filter = Control.MOUSE_FILTER_IGNORE
	linha_da_onda.add_theme_constant_override("separation", SEPARACAO)
	# A altura da linha não depende de Pausa e velocidade estarem à vista: a área do mapa não muda.
	linha_da_onda.custom_minimum_size.y = ALTURA_DO_BOTAO
	coluna.add_child(linha_da_onda)

	onda = Label.new()
	onda.name = "Onda"
	onda.unique_name_in_owner = true
	onda.add_theme_font_size_override("font_size", TAMANHO_DO_TEXTO)
	_contornar(onda)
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

	for _parte in 2:
		var estilo := StyleBoxFlat.new()
		estilo.bg_color = COR_DA_FAIXA
		_estilos_da_faixa.append(estilo)
	for no: Control in [linha, linha_da_onda, _vidas, _ouro, onda]:
		no.item_rect_changed.connect(queue_redraw)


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


## As tropas em campo sobre o teto ("Tropas 42/50"), em vermelho com o teto atingido; sem teto (0), some.
func _mostrar_as_tropas(em_campo: int, teto: int) -> void:
	var visto := Vector2i(em_campo, teto)
	if visto == _tropas_vistas:
		return
	_tropas_vistas = visto
	_grupo_das_tropas.visible = teto > 0
	_tropas.text = TEXTO_DAS_TROPAS % [em_campo, teto]
	if teto > 0 and em_campo >= teto:
		_tropas.add_theme_color_override("font_color", COR_DO_LIMITE)
	else:
		_tropas.remove_theme_color_override("font_color")
	refeitos += 1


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
	_mostrar_as_tropas(partida.unidades_em_campo(), partida.teto_de_tropas())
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
		var proxima := ondas.proxima()
		var chefe := proxima.chefe() if proxima != null else null
		_texto_da_onda = texto_da_onda(comecou == 1, iniciadas, ondas.total(), segundos,
				chefe.nome if chefe != null else "")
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


## A cor da faixa atrás dos textos.
func cor_da_faixa() -> Color:
	return COR_DA_FAIXA


## As duas partes da faixa, no espaço da barra: a de cima, da borda esquerda de Vidas à direita de Ouro, na
## altura da linha de cima, até o alto da linha da onda (as duas se emendam); a de baixo, atrás da linha da
## onda. Vazio antes de a barra ser montada.
func faixas() -> Array[Rect2]:
	if _linha == null:
		return []
	var de_cima := _no_meu_espaco(_linha)
	var vidas := _no_meu_espaco(_vidas)
	var ouro := _no_meu_espaco(_ouro)
	var da_onda := _no_meu_espaco(_linha_da_onda)
	var texto_da_onda := _no_meu_espaco(onda)
	var esquerda := vidas.position.x - SOBRA_DA_FAIXA
	var cima := Rect2(esquerda, de_cima.position.y, ouro.end.x - esquerda, da_onda.position.y - de_cima.position.y)
	var baixo := Rect2(texto_da_onda.position.x - SOBRA_DA_FAIXA, da_onda.position.y,
			texto_da_onda.end.x - texto_da_onda.position.x + SOBRA_DA_FAIXA, da_onda.size.y)
	return [cima, baixo]


func _draw() -> void:
	var partes := faixas()
	if partes.size() != 2:
		return
	var cima := partes[0]
	var baixo := partes[1]
	# As duas partes formam uma peça só: os cantos onde elas se emendam ficam retos.
	var a_de_cima_passa := cima.end.x > baixo.end.x
	_cantos(_estilos_da_faixa[0], true, true, a_de_cima_passa, false)
	_cantos(_estilos_da_faixa[1], false, not a_de_cima_passa, true, true)
	draw_style_box(_estilos_da_faixa[0], cima)
	draw_style_box(_estilos_da_faixa[1], baixo)


static func _cantos(estilo: StyleBoxFlat, cima_esquerda: bool, cima_direita: bool, baixo_direita: bool,
		baixo_esquerda: bool) -> void:
	estilo.corner_radius_top_left = CANTO_DA_FAIXA if cima_esquerda else 0
	estilo.corner_radius_top_right = CANTO_DA_FAIXA if cima_direita else 0
	estilo.corner_radius_bottom_right = CANTO_DA_FAIXA if baixo_direita else 0
	estilo.corner_radius_bottom_left = CANTO_DA_FAIXA if baixo_esquerda else 0


func _no_meu_espaco(no: Control) -> Rect2:
	return Rect2(no.global_position - global_position, no.size)


## O texto da linha da onda. Antes da primeira onda convida a tocar no sinalizador; depois, a onda
## e, com próxima a caminho (`segundos` >= 0), quanto falta para ela.
## `chefe`: o nome do chefe da próxima onda (#278), que a avisa no lugar de "próxima"; vazio sem chefe.
static func texto_da_onda(comecou: bool, iniciadas: int, total: int, segundos: int, chefe := "") -> String:
	if not comecou:
		return "Toque no sinalizador para começar" if total > 0 else ""
	var texto := "Onda %d de %d" % [iniciadas, total]
	if segundos >= 0:
		texto += " · %s em %d s" % [chefe if chefe != "" else "próxima", segundos]
	return texto


func _texto(nome: String, linha: BoxContainer, dono: Node) -> Label:
	var texto := Label.new()
	texto.name = nome
	texto.unique_name_in_owner = true
	texto.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texto.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	texto.add_theme_font_size_override("font_size", TAMANHO_DO_TEXTO)
	_contornar(texto)
	linha.add_child(texto)
	texto.owner = dono
	return texto


## O ícone da moeda logo antes do contador dela (pedido do John em 21/12/2026), juntos num grupo, com
## uma folga pequena entre os dois; devolve o grupo, onde o contador entra.
func _com_icone(nome: String, moeda: IconeDaMoeda.Moeda, linha: BoxContainer, dono: Node) -> HBoxContainer:
	var grupo := HBoxContainer.new()
	grupo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grupo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grupo.add_theme_constant_override("separation", FOLGA_DO_ICONE)
	linha.add_child(grupo)
	var icone := IconeDaMoeda.novo(moeda, LADO_DO_ICONE, nome)
	icone.unique_name_in_owner = true
	grupo.add_child(icone)
	icone.owner = dono
	return grupo


static func _contornar(texto: Label) -> void:
	texto.add_theme_color_override("font_outline_color", COR_DO_CONTORNO_DO_TEXTO)
	texto.add_theme_constant_override("outline_size", CONTORNO_DO_TEXTO)
