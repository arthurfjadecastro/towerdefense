class_name BarraDoTopo
extends MarginContainer
## A barra do topo da partida (GDD §13), num quadro só (pedido do John em 26/12/2026: os elementos estavam
## "descasados"). Na linha de cima, quatro caixas iguais: Comida, Ouro, Favor e a população (as tropas em campo
## e o teto delas, GDD §6.6; a caixa toda em vermelho no limite). Na de baixo: as vidas; a onda, com quanto
## falta para a próxima e a barra que enche até ela; e os botões de pausa, velocidade e menu. No modo de
## carga, embaixo do quadro, as medidas. Só mostra: quem a abastece é a tela, a cada quadro, e quem liga Pausa
## e velocidade é a `LigacaoDasPausas`.
##
## A caixa da onda também mostra o aviso de modo (a pausa tática, #199), em destaque, no lugar da onda, por
## `mostrar_o_aviso`; um aviso novo entra em `Aviso`, `PRIORIDADE_DOS_AVISOS` e `TEXTOS_DOS_AVISOS`.
##
## Os textos têm um contorno escuro, que os separa de qualquer fundo (#255). O quadro não pega toque: o toque
## nele não chega ao mapa porque o `RoteadorDoToque` ignora o que está acima do fim da barra.

## Os toques em Pausa e na velocidade (#199).
signal pausa_pedida
signal velocidade_pedida

const MARGEM_DO_RECORTE := 72
const MARGEM_LATERAL := 24
const LADO_DO_BOTAO := 120
const ALTURA_DAS_MEDIDAS := 56
## Entre o quadro e o que está dentro dele, já com a borda.
const MARGEM_DO_QUADRO := 12
const SEPARACAO := 10
## A linha de cima: com ela a barra tem a mesma altura de antes (244 px abaixo do recorte), e o mapa não muda
## de lugar.
const ALTURA_DOS_RECURSOS := 90
const LARGURA_DAS_VIDAS := 150
const TAMANHO_DO_TEXTO := 40
const TAMANHO_DA_ONDA := 36
## O convite antes da primeira onda e os avisos: duas linhas na caixa da onda.
const TAMANHO_DO_AVISO := 28
const LADO_DO_ICONE := 48.0
const LADO_DA_AMPULHETA := 40.0
const FOLGA_DO_ICONE := 8
const ALTURA_DA_CONTAGEM := 14.0
enum Aviso { NENHUM, PAUSA_TATICA, EVOLUIR, EVOLUIR_A_ERA, PESADO_NA_ESQUERDA, PESADO_NO_MEIO, PESADO_NA_DIREITA }
## Com mais de um aviso ligado, vale o primeiro daqui.
const PRIORIDADE_DOS_AVISOS: Array[Aviso] = [Aviso.PAUSA_TATICA, Aviso.PESADO_NA_ESQUERDA, Aviso.PESADO_NO_MEIO,
		Aviso.PESADO_NA_DIREITA, Aviso.EVOLUIR, Aviso.EVOLUIR_A_ERA]
## O ataque pesado da próxima onda (pedido do John em 27/12/2026), por rota, no começo da onda anterior.
const AVISOS_DA_ROTA_PESADA: Array[Aviso] = [Aviso.PESADO_NA_ESQUERDA, Aviso.PESADO_NO_MEIO, Aviso.PESADO_NA_DIREITA]
const SEGUNDOS_DO_ATAQUE_PESADO := 10.0
const TEXTO_DA_PAUSA_TATICA := "Pausa tática: olhe o mapa, sem dar ordens"
## A dica para quem ainda não evoluiu nenhuma tropa (pedido do John em 27/12/2026), no começo da onda.
const TEXTO_DA_DICA_DE_EVOLUIR := "Inimigos mais fortes vêm aí: evolua suas tropas no castelo"
## Na 1ª era nenhuma tropa evolui ainda.
const TEXTO_DA_DICA_DA_ERA := "Inimigos mais fortes vêm aí: evolua a era no castelo"
const ONDA_DA_DICA := 3
const SEGUNDOS_DA_DICA := 12.0
const TEXTOS_DOS_AVISOS := {
	Aviso.PAUSA_TATICA: TEXTO_DA_PAUSA_TATICA,
	Aviso.EVOLUIR: TEXTO_DA_DICA_DE_EVOLUIR,
	Aviso.EVOLUIR_A_ERA: TEXTO_DA_DICA_DA_ERA,
	Aviso.PESADO_NA_ESQUERDA: "Próxima onda: ataque pesado pela esquerda",
	Aviso.PESADO_NO_MEIO: "Próxima onda: ataque pesado pelo meio",
	Aviso.PESADO_NA_DIREITA: "Próxima onda: ataque pesado pela direita",
}
const TEXTO_DO_CONVITE := "Toque no sinalizador para começar"
## As vidas ficam desta cor logo depois de uma cair (GDD §3.4).
const COR_DAS_VIDAS_PERDIDAS := Color(1, 0.3, 0.25)
## A população fica desta cor quando o teto é atingido (GDD §6.6).
const COR_DO_LIMITE := COR_DAS_VIDAS_PERDIDAS
const COR_DO_TEMPO := Color(0.96, 0.77, 0.27)
## Quanto falta para a onda do chefe.
const COR_DO_TEMPO_DO_CHEFE := Color(1, 0.42, 0.34)
const PASTA_DAS_ARTES := "res://arte/painel/"
const COR_DO_CONTORNO_DO_TEXTO := ContornoEscuro.COR
const CONTORNO_DO_TEXTO := 8

var botao_menu: BotaoDeFigura
## O texto da onda ("Onda 3/10"), o convite antes da primeira ou o aviso de agora.
var onda: Label
## Quanto falta para a próxima onda ("35 s"); some sem próxima e com um aviso no lugar.
var tempo: Label
## A barra que enche até a próxima onda.
var contagem: BarraDeContagem
var medidas: Label

## Quantas vezes cada texto foi refeito (só quando o número mudou; os testes conferem).
var refeitos := 0
## Quantas vezes o botão de pausa e o texto da velocidade foram refeitos (só quando mudam).
var textos_do_tempo_refeitos := 0
var _velocidade_mostrada := 1
var _em_pausa := false
## O que a caixa da onda mostra agora, guardado mesmo enquanto um aviso o tira de lá.
var _texto_da_onda := ""
var _com_contagem := false
## Os avisos ligados agora (o que a caixa mostra é o de maior prioridade entre eles).
var _avisos_ligados: Array[Aviso] = []
var _aviso_mostrado := Aviso.NENHUM
## A era e se a barra de abates da próxima está cheia, e desde que passo é assim.
var _momento_da_dica: Array = []
var _passo_do_momento := 0

## Pausa e velocidade, lado a lado; quem os liga é a `LigacaoDasPausas`, pelos sinais.
var _grupo_do_tempo: HBoxContainer
var _pausa: BotaoDeFigura
var _velocidade: BotaoDeFigura
var _quadro: PanelContainer
## A população (pedido do John em 26/12/2026): some numa fase sem teto.
var _caixa_das_tropas: PanelContainer
var _tropas: Label
var _tropas_vistas := Vector2i(-1, -1)
var _no_limite := false
## O Favor (#277): some numa fase sem herói.
var _caixa_do_favor: PanelContainer
var _favor: Label
var _vidas: Label
var _vidas_em_vermelho := false
var _comida: Label
var _ouro: Label
## Vidas, Comida, Ouro e Favor mostrados.
var _ultimos: Array[int] = [-1, -1, -1, -1]
var _linha_do_tempo: HBoxContainer
## O que a caixa da onda mostra agora: se já começou, quantas iniciaram e os segundos até a próxima.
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
	coluna.add_theme_constant_override("separation", 0)
	add_child(coluna)
	_quadro = PanelContainer.new()
	_quadro.name = "QuadroDoTopo"
	_quadro.unique_name_in_owner = true
	_quadro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_quadro.add_theme_stylebox_override("panel", QuadroDaPartida.fundo(MARGEM_DO_QUADRO))
	coluna.add_child(_quadro)
	_quadro.owner = dono
	var linhas := VBoxContainer.new()
	linhas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	linhas.add_theme_constant_override("separation", SEPARACAO)
	_quadro.add_child(linhas)

	var recursos := _linha(linhas)
	_comida = _numero("Comida", "IconeDaComidaNoTopo", "icone_comida.png", _caixa(recursos), dono)
	_ouro = _numero("Ouro", "IconeDoOuroNoTopo", "icone_ouro.png", _caixa(recursos), dono)
	_caixa_do_favor = _caixa(recursos)
	_favor = _numero("Favor", "IconeDoFavorNoTopo", "icone_favor.png", _caixa_do_favor, dono)
	_caixa_das_tropas = _caixa(recursos)
	_tropas = _numero("Tropas", "IconeDasTropasNoTopo", "icone_tropa.png", _caixa_das_tropas, dono)
	for caixa: Control in recursos.get_children():
		caixa.custom_minimum_size.y = ALTURA_DOS_RECURSOS

	var de_baixo := _linha(linhas)
	# A altura da linha não depende dos botões estarem à vista: a área do mapa não muda.
	de_baixo.custom_minimum_size.y = LADO_DO_BOTAO
	var caixa_das_vidas := _caixa(de_baixo)
	caixa_das_vidas.size_flags_horizontal = Control.SIZE_FILL
	caixa_das_vidas.custom_minimum_size.x = LARGURA_DAS_VIDAS
	_vidas = _numero("Vidas", "IconeDasVidasNoTopo", "icone_vida.png", caixa_das_vidas, dono)
	_montar_a_onda(_caixa(de_baixo), dono)

	_grupo_do_tempo = _linha(de_baixo)
	_grupo_do_tempo.name = "GrupoDoTempo"
	_grupo_do_tempo.unique_name_in_owner = true
	_grupo_do_tempo.owner = dono
	_pausa = BotaoDeFigura.criar("BotaoPausaTatica", BotaoDeFigura.Figura.PAUSA, LADO_DO_BOTAO, _grupo_do_tempo, dono)
	_pausa.pressed.connect(pausa_pedida.emit)
	_velocidade = BotaoDeFigura.criar("BotaoVelocidade", BotaoDeFigura.Figura.NENHUMA, LADO_DO_BOTAO, _grupo_do_tempo, dono)
	_velocidade.text = "1x"
	_velocidade.pressed.connect(velocidade_pedida.emit)
	botao_menu = BotaoDeFigura.criar("BotaoMenu", BotaoDeFigura.Figura.MENU, LADO_DO_BOTAO, de_baixo, dono)

	medidas = Label.new()
	medidas.name = "Medidas"
	medidas.unique_name_in_owner = true
	medidas.custom_minimum_size.y = ALTURA_DAS_MEDIDAS
	medidas.add_theme_font_size_override("font_size", 36)
	medidas.visible = com_medidas
	coluna.add_child(medidas)
	medidas.owner = dono


## Se a partida está em pausa tática (o botão passa a ser o de continuar) e a velocidade atual (`1x` ou `2x`).
func definir_o_tempo(em_pausa: bool, velocidade: int) -> void:
	if em_pausa == _em_pausa and velocidade == _velocidade_mostrada:
		return
	textos_do_tempo_refeitos += 1
	_em_pausa = em_pausa
	_velocidade_mostrada = velocidade
	_pausa.mostrar(BotaoDeFigura.Figura.CONTINUAR if em_pausa else BotaoDeFigura.Figura.PAUSA)
	_velocidade.text = "%dx" % velocidade


## Pausa e velocidade à vista ou não (com a partida encerrada saem).
func mostrar_o_tempo(visivel: bool) -> void:
	_grupo_do_tempo.visible = visivel


## Pinta o texto das vidas de vermelho ou o devolve à cor normal; só mexe no tema quando muda.
func destacar_vidas(vermelho: bool) -> void:
	if vermelho == _vidas_em_vermelho:
		return
	_vidas_em_vermelho = vermelho
	_pintar(_vidas, vermelho, COR_DAS_VIDAS_PERDIDAS)


## As tropas em campo sobre o teto ("42/50"); com o teto atingido, o texto e a caixa em vermelho; sem teto
## (0), a caixa some.
func _mostrar_as_tropas(em_campo: int, teto: int) -> void:
	var visto := Vector2i(em_campo, teto)
	if visto == _tropas_vistas:
		return
	_tropas_vistas = visto
	_caixa_das_tropas.visible = teto > 0
	_tropas.text = "%d/%d" % [em_campo, teto]
	var no_limite := teto > 0 and em_campo >= teto
	if no_limite != _no_limite:
		_no_limite = no_limite
		_pintar(_tropas, no_limite, COR_DO_LIMITE)
		_caixa_das_tropas.add_theme_stylebox_override("panel", QuadroDaPartida.caixa(no_limite))
	refeitos += 1


## A caixa da população está em vermelho (o teto foi atingido).
func populacao_no_limite() -> bool:
	return _no_limite


func cor_das_vidas() -> Color:
	return _vidas.get_theme_color("font_color")


func atualizar(partida: Partida) -> void:
	_mostrar_o_numero(0, _vidas, partida.vidas)
	_mostrar_o_numero(1, _comida, partida.economia.comida)
	_mostrar_o_numero(2, _ouro, partida.economia.ouro)
	var com_heroi := partida.heroi.ficha() != null
	if _caixa_do_favor.visible != com_heroi:
		_caixa_do_favor.visible = com_heroi
	if com_heroi:
		_mostrar_o_numero(3, _favor, partida.economia.favor)
	_mostrar_as_tropas(partida.unidades_em_campo(), partida.teto_de_tropas())
	var ondas := partida.ondas
	var comecou := 1 if ondas.ja_comecou() else 0
	var iniciadas := ondas.iniciadas if comecou == 1 else 0
	var segundos := -1
	if comecou == 1 and ondas.ha_proxima():
		var passos := ondas.passos_para_a_proxima(partida.relogio.passo)
		segundos = ceili(float(passos) / Relogio.PASSOS_POR_SEGUNDO)
		contagem.encher(1.0 - float(passos) / maxf(1.0, ondas.passos_da_espera()))
	if comecou != _onda_comecou or iniciadas != _onda_iniciadas or segundos != _onda_segundos:
		_onda_comecou = comecou
		_onda_iniciadas = iniciadas
		_onda_segundos = segundos
		var proxima := ondas.proxima()
		var chefe := proxima.chefe() if proxima != null else null
		_texto_da_onda = texto_da_onda(comecou == 1, iniciadas, ondas.total())
		_com_contagem = segundos >= 0
		_mostrar_o_tempo(segundos, chefe.nome if chefe != null else "")
		refeitos += 1
		_mostrar_a_onda()


## Liga ou desliga o aviso `qual`. Com algum ligado, a caixa da onda mostra só o de maior prioridade, na cor de
## destaque da interface (a da tropa selecionada); sem nenhum, volta a onda de agora. Só mexe na caixa quando
## o que ela mostra muda.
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
	_mostrar_a_onda()


## Chamar a cada quadro: mostra ou tira a dica de evoluir. Com a obra da 2ª era em andamento, ou faltando abates para
## ela, não há o que pedir: a dica vem quando a barra de abates enche (pedido do John em 27/12/2026).
func dar_a_dica(partida: Partida) -> void:
	# Da 2ª era em diante as tropas já podem evoluir: nada mais adiante repete a dica.
	var momento := [mini(partida.castelo.era, 2), partida.castelo.era > 1 or partida.castelo.abates_que_faltam() == 0]
	if momento != _momento_da_dica:
		_momento_da_dica = momento
		_passo_do_momento = partida.relogio.passo
	var cabe := _cabe_a_dica(partida)
	var na_primeira_era := partida.castelo.era < 2
	mostrar_o_aviso(Aviso.EVOLUIR, cabe and not na_primeira_era)
	mostrar_o_aviso(Aviso.EVOLUIR_A_ERA, cabe and na_primeira_era and partida.castelo.era_em_obra == 0
			and partida.castelo.abates_que_faltam() == 0)


## Chamar a cada quadro: nos primeiros segundos de uma onda, avisa a rota do ataque pesado da próxima.
func avisar_o_ataque_pesado(partida: Partida) -> void:
	var proxima := partida.ondas.proxima()
	var rota := -1
	if proxima != null and partida.ondas.ja_comecou() and _nos_primeiros(partida, SEGUNDOS_DO_ATAQUE_PESADO):
		rota = proxima.rota_pesada
	for i in AVISOS_DA_ROTA_PESADA.size():
		mostrar_o_aviso(AVISOS_DA_ROTA_PESADA[i], i == rota)


static func _nos_primeiros(partida: Partida, segundos: float) -> bool:
	return partida.relogio.passo - partida.registro.inicio_das_ondas.back() < Relogio.passos_de(segundos)


## Da onda da dica em diante, se nenhuma tropa foi evoluída ainda e há mais ondas: nos primeiros segundos dela ou
## do momento em que passou a haver o que fazer (a barra de abates cheia, a era nova).
func _cabe_a_dica(partida: Partida) -> bool:
	if partida.registro.inicio_das_ondas.size() < ONDA_DA_DICA or not partida.ondas.ha_proxima() or partida.registro.evolucoes_de_tropa > 0:
		return false
	var desde := maxi(partida.registro.inicio_das_ondas[ONDA_DA_DICA - 1], _passo_do_momento)
	return partida.relogio.passo - desde < Relogio.passos_de(SEGUNDOS_DA_DICA)


## O aviso que a caixa da onda mostra agora (`NENHUM`: a onda).
func aviso_a_vista() -> Aviso:
	return _aviso_mostrado


## O quadro atrás de tudo, na tela, e a cor dele.
func area_do_quadro() -> Rect2:
	return _quadro.get_global_rect()


func cor_do_quadro() -> Color:
	return QuadroDaPartida.COR_DO_FUNDO


## O texto da caixa da onda: antes da primeira, convida a tocar no sinalizador; depois, a onda de agora.
static func texto_da_onda(comecou: bool, iniciadas: int, total: int) -> String:
	if not comecou:
		return TEXTO_DO_CONVITE if total > 0 else ""
	return "Onda %d/%d" % [iniciadas, total]


## Quanto falta para a próxima onda; vazio sem próxima. `chefe`: o nome do chefe dela (#278), que a avisa.
static func texto_do_tempo(segundos: int, chefe := "") -> String:
	if segundos < 0:
		return ""
	return "%d s" % segundos if chefe == "" else "%s %d s" % [chefe, segundos]


## A onda ou o aviso, no tamanho de cada um: a frase (convite ou aviso) usa a caixa inteira, em duas linhas.
func _mostrar_a_onda() -> void:
	var com_aviso := _aviso_mostrado != Aviso.NENHUM
	var frase := com_aviso or _onda_comecou != 1
	onda.text = TEXTOS_DOS_AVISOS[_aviso_mostrado] if com_aviso else _texto_da_onda
	onda.add_theme_font_size_override("font_size", TAMANHO_DO_AVISO if frase else TAMANHO_DA_ONDA)
	_pintar(onda, com_aviso, DesenhoDeTropas.COR_DO_DESTAQUE)
	var conta := _com_contagem and not com_aviso
	_linha_do_tempo.visible = conta
	contagem.visible = conta


## Com o nome do chefe, menor e em vermelho, para caber ao lado da onda.
func _mostrar_o_tempo(segundos: int, chefe: String) -> void:
	tempo.text = texto_do_tempo(segundos, chefe)
	tempo.add_theme_font_size_override("font_size", TAMANHO_DO_AVISO if chefe != "" else TAMANHO_DA_ONDA)
	_pintar(tempo, true, COR_DO_TEMPO_DO_CHEFE if chefe != "" else COR_DO_TEMPO)


func _mostrar_o_numero(qual: int, rotulo: Label, valor: int) -> void:
	if valor == _ultimos[qual]:
		return
	_ultimos[qual] = valor
	rotulo.text = Textos.milhar(valor)
	refeitos += 1


## A caixa da onda: em cima, o texto e, à direita, a ampulheta e quanto falta; embaixo, a barra que enche.
func _montar_a_onda(caixa: PanelContainer, dono: Node) -> void:
	var coluna := VBoxContainer.new()
	coluna.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coluna.alignment = BoxContainer.ALIGNMENT_CENTER
	coluna.add_theme_constant_override("separation", 6)
	caixa.add_child(coluna)
	var linha := _linha(coluna)
	linha.size_flags_vertical = Control.SIZE_EXPAND_FILL
	onda = _texto("Onda", TAMANHO_DA_ONDA, linha, dono)
	onda.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	onda.size_flags_vertical = Control.SIZE_FILL
	onda.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	onda.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# Sem isto, antes do primeiro layout (largura zero) o rótulo pediria uma linha por palavra e a barra, e com
	# ela o topo da área do mapa, cresceria por um quadro.
	onda.clip_text = true
	_linha_do_tempo = _linha(linha)
	_linha_do_tempo.add_theme_constant_override("separation", FOLGA_DO_ICONE)
	_icone("IconeDoTempoNoTopo", "icone_tempo.png", LADO_DA_AMPULHETA, _linha_do_tempo, dono)
	tempo = _texto("TempoDaOnda", TAMANHO_DA_ONDA, _linha_do_tempo, dono)
	contagem = BarraDeContagem.new()
	contagem.name = "ContagemDaOnda"
	contagem.unique_name_in_owner = true
	contagem.custom_minimum_size.y = ALTURA_DA_CONTAGEM
	contagem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	contagem.cor = COR_DO_TEMPO
	coluna.add_child(contagem)
	contagem.owner = dono


static func _linha(pai: Control) -> HBoxContainer:
	var linha := HBoxContainer.new()
	linha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	linha.add_theme_constant_override("separation", SEPARACAO)
	pai.add_child(linha)
	return linha


## Uma caixa do quadro; na mesma linha, todas da mesma largura.
static func _caixa(pai: Control) -> PanelContainer:
	var caixa := PanelContainer.new()
	caixa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caixa.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	caixa.add_theme_stylebox_override("panel", QuadroDaPartida.caixa())
	pai.add_child(caixa)
	return caixa


## O ícone e o número, juntos no meio da caixa; devolve o rótulo do número.
static func _numero(nome: String, nome_do_icone: String, arte: String, caixa: PanelContainer, dono: Node) -> Label:
	var linha := _linha(caixa)
	linha.alignment = BoxContainer.ALIGNMENT_CENTER
	linha.add_theme_constant_override("separation", FOLGA_DO_ICONE)
	_icone(nome_do_icone, arte, LADO_DO_ICONE, linha, dono)
	return _texto(nome, TAMANHO_DO_TEXTO, linha, dono)


static func _icone(nome: String, arte: String, lado: float, linha: Control, dono: Node) -> void:
	var icone := QuadroDaPartida.icone(load(PASTA_DAS_ARTES + arte), lado)
	icone.name = nome
	icone.unique_name_in_owner = true
	linha.add_child(icone)
	icone.owner = dono


static func _texto(nome: String, tamanho: int, linha: Control, dono: Node) -> Label:
	var texto := PecasDePainel.rotulo(nome, tamanho, linha, dono)
	texto.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	texto.add_theme_color_override("font_outline_color", COR_DO_CONTORNO_DO_TEXTO)
	texto.add_theme_constant_override("outline_size", CONTORNO_DO_TEXTO)
	return texto


static func _pintar(rotulo: Label, ligado: bool, cor: Color) -> void:
	if ligado:
		rotulo.add_theme_color_override("font_color", cor)
	else:
		rotulo.remove_theme_color_override("font_color")
