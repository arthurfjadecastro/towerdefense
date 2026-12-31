class_name AbaDasEras
extends VBoxContainer
## A aba Evoluir Castelo do painel do castelo (#272, GDD §6.4 e §6.6). Desde 26/12/2026 (desenho aprovado pelo
## John), uma árvore: cada era é uma linha, da primeira (embaixo) à última (em cima). À esquerda, o bloco da
## era, com a arte do castelo (se quem usa a aba deu `artes_das_eras`), o nome e o selo ou, na próxima, o botão
## Evoluir. À direita, uma carta por tecnologia da era: a do teto de tropas e, esmaecidas, com "Em breve", as
## que ainda não existem (`EM_BREVE`). Traços verticais ligam a tecnologia à que ela pede. Tocar numa carta ou
## numa era mostra embaixo o que ela dá; a tecnologia se compra ali. Evoluir a era é num toque só.
## Não conhece a partida: recebe as eras, o estado e as recusas do núcleo de quem a usa (`LigacaoDoCastelo`) e
## avisa por sinal.

## O jogador pediu a evolução para a era seguinte.
signal evoluir
## O jogador comprou a tecnologia que aumenta o teto de tropas (GDD §6.6).
signal ampliar_teto

const TAMANHO_DO_TEXTO := 28
const TAMANHO_DO_NOME := 30
const TAMANHO_DO_EVOLUIR := 28
const ALTURA_DA_LINHA := 190
const ALTURA_DO_BOTAO := 60
const LARGURA_DA_ERA := 320
const ALTURA_DO_DETALHE := 126
const LARGURA_DO_COMPRAR := 300
## O espaço entre duas linhas: a seta das eras e os traços das tecnologias.
const ALTURA_DA_SETA := 20
## A moeda à direita do preço (pedido do John em 21/12/2026).
const LADO_DA_MOEDA := 32
const LADO_DO_ICONE := 48
const SEPARACAO := 4
const FOLGA := 10
const ARTE_GRANDE := Vector2(200, 72)
const OPACIDADE_APAGADA := 0.6
const COR_DO_TEXTO := Color(0.97, 0.94, 0.9)
const COR_DO_TEXTO_APAGADO := Color(0.75, 0.7, 0.62)
const COR_DO_TITULO := Color(0.93, 0.82, 0.55)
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
## O botão que pode ser tocado: dourado, com a letra escura.
const COR_DO_EVOLUIR := Color(0.96, 0.77, 0.26)
const COR_DA_BORDA_DO_EVOLUIR := Color(0.48, 0.33, 0.08)
const COR_DO_TEXTO_DO_EVOLUIR := Color(0.16, 0.11, 0.03)
## Sem Ouro, como a carta sem Comida (GDD §5.1).
const COR_SEM_OURO := Color(0.42, 0.12, 0.1)
## A carta da tecnologia comprada e a que está à venda.
const COR_DA_COMPRADA := Color(0.17, 0.3, 0.13)
const COR_A_VENDA := Color(0.29, 0.21, 0.08)
const COR_DA_ESCOLHIDA := Color.WHITE
const NUMERAIS := ["I", "II", "III", "IV", "V"]
const TEXTO_DO_NOME := "%s · %s"
const TEXTO_DA_ATUAL := "Era atual"
const TEXTO_DA_PROXIMA := "Próxima era"
const TEXTO_DA_CONQUISTADA := "Conquistada"
const TEXTO_EM_OBRA := "Em obra"
const TEXTO_DA_BLOQUEADA := "%d de Ouro"
const TEXTO_DO_EVOLUIR := "Evoluir · %d"
## Faltando abates (pedido do John em 27/12/2026), o botão vira a contagem, com a barra embaixo.
const TEXTO_DOS_ABATES := "%d/%d inimigos"
const ALTURA_DA_BARRA := 8.0
const TEXTO_DO_PEDIDO := "%s · pede %d inimigos e %d de Ouro"
const TEXTO_DO_COMPRAR := "Comprar · %d"
const TEXTO_SEM_OURO := "Falta Ouro · %d"
const TEXTO_DA_OBRA := "Construindo… %d s"
const TEXTO_DO_MAXIMO := "Todas as eras conquistadas"
const TEXTO_SEM_ERAS := "Sem eras nesta fase"
const TEXTO_DA_PAUSA := "Em pausa"
const TITULO_DAS_ERAS := "Era do castelo"
const TITULOS_DAS_COLUNAS := ["Tropas", "Muralha", "Cura"]
## As tecnologias que ainda não existem (sugestões do GDD §21): por coluna depois da das Tropas, o nome em
## cada era (vazio: nenhuma), e o ícone.
const EM_BREVE := [
	["Arqueiros na muralha", "Flechas de veneno", "Flechas de fogo"],
	["", "Campo de cura", "Cura maior"],
]
const TEXTO_EM_BREVE := "Em breve"
const ARTES_DAS_COLUNAS := ["icone_tropa.png", "icone_alcance.png", "icone_vida.png"]
const PASTA_DA_ARTE := "res://arte/painel/"
const ARTE_DO_CADEADO := PASTA_DA_ARTE + "icone_cadeado.png"
## A tecnologia do teto de tropas: a carta e o detalhe.
const TEXTO_DO_TETO := "Até %d tropas"
const TEXTO_DA_ATIVA := "Ativa"
const TEXTO_DA_COMPRADA := "Comprada"
const TEXTO_DA_ERA_PEDIDA := "Era %s"
const EXPLICA_O_COMECO := "O limite de tropas em campo no começo da partida."
const EXPLICA_O_TETO := "O limite de tropas em campo sobe para %d."
const PEDE_A_ERA := "Chegue à %s para comprar."
const PEDE_A_ANTERIOR := "Compre antes a da %s."
const TEXTO_DO_GANHO := "Ganha: %s."
const TEXTO_DO_GANHO_DO_TETO := "Libera a tecnologia de %d tropas."
const NADA := Vector2i.ZERO
## O que está escolhido: x diz se é uma tecnologia ou uma era; y, a era dela.
const TECNOLOGIA := 1
const ERA := 2

## A arte fechada do castelo de cada era, na ordem das eras (vazia ou nula: o bloco fica sem imagem).
var artes_das_eras: Array[Texture2D] = []


## O que uma linha (uma era) tem na tela.
class Linha:
	var bloco: PanelContainer
	var estilo: StyleBoxFlat
	var arte: TextureRect
	var nome: Label
	var selo: Label
	var carta: Button
	var estilo_da_carta: StyleBoxFlat
	var nome_da_carta: Label
	var estado: Label
	var moeda: TextureRect
	var cadeado: TextureRect
	## A seta e os traços abaixo da linha (nulos na primeira era).
	var seta: SetaDaEscada
	var tracos: Tracos


var _linhas: Array[Linha] = []
var _escada: VBoxContainer
var _sem_eras: Control
var _botao: Button
var _barra: BarraDeContagem
var _titulo_do_detalhe: Label
var _texto_do_detalhe: Label
var _comprar: Button
var _estilo_sem_ouro: StyleBox
var _dono: Node
var _pode := false
var _pode_comprar := false
## O que a aba mostra agora, para só refazer quando muda (vazio: nada mostrado ainda).
var _visto: Array = []
var _eras: Array[FichaEra] = []
var _era := 0
## O estado da tecnologia do teto de tropas.
var _teto_inicial := 0
var _eras_do_teto: Array[int] = []
var _compradas := 0
var _recusa_do_teto := Recusa.NIVEL_MAXIMO
var _visto_do_teto: Array = []
## O que o jogador tocou; `NADA`: a aba escolhe (`_escolhida`).
var _tocada := NADA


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


## Os traços verticais que ligam cada tecnologia, no centro da coluna, à que ela pede na era de baixo.
class Tracos:
	extends Control
	## Uma cor por coluna; transparente: sem traço.
	var cores: Array[Color] = []:
		set(valor):
			if valor != cores:
				cores = valor
				queue_redraw()

	func _draw() -> void:
		for i in cores.size():
			var meio := size.x * (i + 0.5) / cores.size()
			draw_rect(Rect2(meio - 3.0, 0.0, 6.0, size.y), cores[i])


## Cria os nós fixos, com nomes únicos no `dono` (sem dono, na aba): `%BotaoEvoluirEra`, `%TituloDoDetalhe`,
## `%TextoDoDetalhe` e `%BotaoComprarTecnologia`. As linhas nascem no primeiro `mostrar`: `%BlocoDaEra1`,
## `%Era1`, `%SeloDaEra1`, `%ArteDaEra1`, `%SetaDaEra2`, `%CartaDoTeto1`, `%NomeDoTeto1`, `%EstadoDoTeto1` e
## `%EmBreve_<coluna>_<era>`.
func montar(dono: Node) -> void:
	_dono = dono if dono != null else self
	name = "AbaDasEras"
	add_theme_constant_override("separation", SEPARACAO)
	alignment = BoxContainer.ALIGNMENT_END
	_sem_eras = Control.new()
	add_child(_sem_eras)
	_montar_os_titulos()
	_escada = VBoxContainer.new()
	_escada.add_theme_constant_override("separation", 0)
	add_child(_escada)
	_botao = PecasDePainel.botao("BotaoEvoluirEra", "", ALTURA_DO_BOTAO, TAMANHO_DO_EVOLUIR, _sem_eras, _dono)
	_botao.pressed.connect(_ao_tocar)
	_dourar(_botao)
	_barra = BarraDeContagem.new()
	_barra.cor = COR_DO_EVOLUIR
	_barra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_botao.add_child(_barra)
	_nomear(_barra, "BarraDosAbates")
	_barra.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_barra.offset_left = FOLGA
	_barra.offset_right = -FOLGA
	_barra.offset_top = -ALTURA_DA_BARRA - SEPARACAO
	_barra.offset_bottom = -SEPARACAO
	_montar_o_detalhe()
	var vermelho: StyleBox = _comprar.get_theme_stylebox("disabled").duplicate()
	if vermelho is StyleBoxFlat:
		vermelho.bg_color = COR_SEM_OURO
	_estilo_sem_ouro = vermelho
	visibility_changed.connect(_ao_mudar_a_visibilidade)


func _montar_os_titulos() -> void:
	var faixa := HBoxContainer.new()
	faixa.add_theme_constant_override("separation", FOLGA)
	add_child(faixa)
	var das_eras := _rotulo(TITULO_DAS_ERAS, faixa, COR_DO_TITULO)
	das_eras.custom_minimum_size.x = LARGURA_DA_ERA
	for titulo: String in TITULOS_DAS_COLUNAS:
		_rotulo(titulo, faixa, COR_DO_TITULO).size_flags_horizontal = Control.SIZE_EXPAND_FILL


func _montar_o_detalhe() -> void:
	var caixa := PanelContainer.new()
	caixa.custom_minimum_size.y = ALTURA_DO_DETALHE
	caixa.add_theme_stylebox_override("panel", _estilo_do_bloco())
	add_child(caixa)
	var faixa := HBoxContainer.new()
	faixa.add_theme_constant_override("separation", FOLGA)
	caixa.add_child(faixa)
	var textos := VBoxContainer.new()
	textos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	textos.alignment = BoxContainer.ALIGNMENT_CENTER
	textos.add_theme_constant_override("separation", 0)
	faixa.add_child(textos)
	_titulo_do_detalhe = PecasDePainel.rotulo("TituloDoDetalhe", TAMANHO_DO_NOME, textos, _dono)
	_titulo_do_detalhe.add_theme_color_override("font_color", COR_DO_TITULO)
	_texto_do_detalhe = PecasDePainel.rotulo("TextoDoDetalhe", TAMANHO_DO_TEXTO, textos, _dono)
	_texto_do_detalhe.add_theme_color_override("font_color", COR_DO_TEXTO)
	_texto_do_detalhe.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_texto_do_detalhe.max_lines_visible = 2
	_texto_do_detalhe.add_theme_constant_override("line_spacing", -4)
	_comprar = PecasDePainel.botao("BotaoComprarTecnologia", "", ALTURA_DO_BOTAO, TAMANHO_DO_TEXTO, faixa, _dono)
	_comprar.custom_minimum_size.x = LARGURA_DO_COMPRAR
	_comprar.pressed.connect(_ao_comprar)
	_dourar(_comprar)


## O fundo dourado, com a letra escura, do botão que pode ser tocado, com a moeda à direita.
func _dourar(botao: Button) -> void:
	IconeDaMoeda.no_botao(botao, IconeDaMoeda.Moeda.OURO, LADO_DA_MOEDA)
	for estado in ["normal", "hover", "pressed", "focus", "disabled"]:
		var estilo: StyleBox = botao.get_theme_stylebox(estado, "Button").duplicate()
		estilo.content_margin_left = FOLGA
		estilo.content_margin_right = FOLGA
		if estilo is StyleBoxFlat and estado != "disabled":
			estilo.bg_color = COR_DO_EVOLUIR.darkened(0.12) if estado == "pressed" else COR_DO_EVOLUIR
			estilo.border_color = COR_DA_BORDA_DO_EVOLUIR
		botao.add_theme_stylebox_override(estado, estilo)
	for cor in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		botao.add_theme_color_override(cor, COR_DO_TEXTO_DO_EVOLUIR)
	botao.add_theme_color_override("font_disabled_color", COR_DO_TEXTO)


static func _estilo_do_bloco() -> StyleBoxFlat:
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = COR_DO_BLOCO
	estilo.border_color = COR_DA_BORDA
	estilo.set_border_width_all(2)
	estilo.set_corner_radius_all(10)
	estilo.set_content_margin_all(FOLGA)
	estilo.content_margin_top = SEPARACAO
	estilo.content_margin_bottom = SEPARACAO
	return estilo


## Um rótulo centrado, sem nome próprio e que não pega toque.
func _rotulo(texto: String, pai: Control, cor: Color) -> Label:
	var rotulo := Label.new()
	rotulo.text = texto
	rotulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rotulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rotulo.add_theme_font_size_override("font_size", TAMANHO_DO_TEXTO)
	rotulo.add_theme_color_override("font_color", cor)
	pai.add_child(rotulo)
	return rotulo


func _nomear(no: Node, nome: String) -> void:
	no.name = nome
	no.unique_name_in_owner = true
	no.owner = _dono


static func _imagem(textura: Texture2D, tamanho: Vector2, pai: Control) -> TextureRect:
	var imagem := TextureRect.new()
	imagem.texture = textura
	imagem.custom_minimum_size = tamanho
	imagem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	imagem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	imagem.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	imagem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pai.add_child(imagem)
	return imagem


static func _coluna(pai: Control) -> VBoxContainer:
	var coluna := VBoxContainer.new()
	coluna.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coluna.alignment = BoxContainer.ALIGNMENT_CENTER
	coluna.add_theme_constant_override("separation", SEPARACAO)
	pai.add_child(coluna)
	return coluna


## Chamado a cada quadro por quem conhece a partida. `era` é a que vale (a partir de 1), `em_obra` a da
## obra (0 sem obra) e `segundos` o que falta dela; `recusa` é a que a evolução teria agora, e `abates` os inimigos
## abatidos até aqui.
func mostrar(eras: Array[FichaEra], era: int, em_obra: int, segundos: int, recusa: StringName, abates := 0) -> void:
	var meta := eras[era].abates_para_evoluir if era < eras.size() else 0
	abates = mini(abates, meta)
	var visto := [abates, eras.size(), era, em_obra, segundos, recusa, artes_das_eras.size()]
	if visto == _visto and eras == _eras:
		return
	_visto = visto
	_eras = eras
	_era = era
	_pode = recusa == Recusa.NENHUMA
	if _linhas.size() != eras.size():
		_montar_as_linhas(eras.size())
	for n in range(1, eras.size() + 1):
		_mostrar_o_bloco(n, em_obra)
	_mostrar_o_botao(em_obra, segundos, recusa, abates, meta)
	_mostrar_as_tecnologias()


## A tecnologia do teto de tropas: o teto do começo (0: a fase não tem teto), as eras que a têm (a partir de 1,
## na ordem da compra), quantas já foram compradas e a recusa que a próxima teria agora.
func mostrar_o_teto(teto_inicial: int, eras_do_teto: Array[int], compradas: int, recusa: StringName) -> void:
	var visto := [teto_inicial, eras_do_teto, compradas, recusa]
	if visto == _visto_do_teto:
		return
	_visto_do_teto = visto
	_teto_inicial = teto_inicial
	_eras_do_teto = eras_do_teto
	_compradas = compradas
	_recusa_do_teto = recusa
	_mostrar_as_tecnologias()


## Só para os testes: o bloco da era `n` é o da era atual (a borda verde).
func era_acesa(n: int) -> bool:
	return _linhas[n - 1].estilo.border_color == COR_DA_BORDA_DA_ATUAL


## Só para os testes: o fundo que o botão Evoluir mostra agora.
func cor_de_fundo_do_botao() -> Color:
	return _fundo_de(_botao)


## Só para os testes: o fundo que o botão Comprar mostra agora.
func cor_de_fundo_do_comprar() -> Color:
	return _fundo_de(_comprar)


static func _fundo_de(botao: Button) -> Color:
	return (botao.get_theme_stylebox("disabled" if botao.disabled else "normal") as StyleBoxFlat).bg_color


## O toque no bloco de uma era ou na carta de uma tecnologia: o detalhe embaixo passa a ser o dela.
func escolher(tipo: int, n: int) -> void:
	_tocada = Vector2i(tipo, n)
	_mostrar_as_tecnologias()


func _ao_tocar() -> void:
	# `pressed.emit()` passa por cima de botão desligado: a regra é conferida aqui também.
	if _pode:
		evoluir.emit()


func _ao_comprar() -> void:
	if not _pode_comprar:
		return
	# O detalhe fica na comprada, sem o botão: o toque duplo não compra a seguinte.
	_tocada = Vector2i(TECNOLOGIA, _eras_do_teto[_compradas])
	ampliar_teto.emit()


## Fechada ou trocada de aba, a aba volta a escolher sozinha o que o detalhe mostra.
func _ao_mudar_a_visibilidade() -> void:
	if not is_visible_in_tree() and _tocada != NADA:
		_tocada = NADA
		_mostrar_as_tecnologias()


func _ao_tocar_no_bloco(evento: InputEvent, n: int) -> void:
	var clique := evento as InputEventMouseButton
	if clique != null and clique.pressed and clique.button_index == MOUSE_BUTTON_LEFT:
		escolher(ERA, n)


## As linhas vão de cima (a última era) para baixo (a primeira).
func _montar_as_linhas(quantas: int) -> void:
	if _botao.get_parent() != _sem_eras:
		_botao.reparent(_sem_eras, false)
		_botao.owner = _dono
	for no in _escada.get_children():
		_escada.remove_child(no)
		no.queue_free()
	_linhas.clear()
	for n in range(1, quantas + 1):
		_linhas.append(Linha.new())
	for n in range(quantas, 0, -1):
		_criar_a_linha(n)


func _criar_a_linha(n: int) -> void:
	var linha := _linhas[n - 1]
	var faixa := HBoxContainer.new()
	faixa.custom_minimum_size.y = ALTURA_DA_LINHA
	faixa.add_theme_constant_override("separation", FOLGA)
	_escada.add_child(faixa)
	_criar_o_bloco(n, linha, faixa)
	var cartas := HBoxContainer.new()
	cartas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cartas.add_theme_constant_override("separation", FOLGA)
	faixa.add_child(cartas)
	_criar_a_carta_do_teto(n, linha, cartas)
	for coluna in EM_BREVE.size():
		_criar_a_carta_em_breve(n, coluna, cartas)
	if n == 1:
		return
	var vao := HBoxContainer.new()
	vao.custom_minimum_size.y = ALTURA_DA_SETA
	vao.add_theme_constant_override("separation", FOLGA)
	_escada.add_child(vao)
	linha.seta = SetaDaEscada.new()
	linha.seta.custom_minimum_size.x = LARGURA_DA_ERA
	vao.add_child(linha.seta)
	_nomear(linha.seta, "SetaDaEra%d" % n)
	linha.tracos = Tracos.new()
	linha.tracos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vao.add_child(linha.tracos)


func _criar_o_bloco(n: int, linha: Linha, pai: Control) -> void:
	linha.bloco = PanelContainer.new()
	linha.bloco.custom_minimum_size.x = LARGURA_DA_ERA
	linha.estilo = _estilo_do_bloco()
	linha.bloco.add_theme_stylebox_override("panel", linha.estilo)
	linha.bloco.gui_input.connect(_ao_tocar_no_bloco.bind(n))
	pai.add_child(linha.bloco)
	_nomear(linha.bloco, "BlocoDaEra%d" % n)
	var coluna := _coluna(linha.bloco)
	linha.arte = _imagem(null, ARTE_GRANDE, coluna)
	_nomear(linha.arte, "ArteDaEra%d" % n)
	linha.nome = _rotulo("", coluna, COR_DO_TEXTO)
	linha.nome.add_theme_font_size_override("font_size", TAMANHO_DO_NOME)
	_nomear(linha.nome, "Era%d" % n)
	linha.selo = _rotulo("", coluna, COR_DO_TEXTO_APAGADO)
	_nomear(linha.selo, "SeloDaEra%d" % n)


func _criar_a_carta_do_teto(n: int, linha: Linha, pai: Control) -> void:
	linha.carta = Button.new()
	linha.carta.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	linha.estilo_da_carta = _estilo_do_bloco()
	for estado in ["normal", "hover", "pressed", "focus"]:
		linha.carta.add_theme_stylebox_override(estado, linha.estilo_da_carta)
	linha.carta.pressed.connect(escolher.bind(TECNOLOGIA, n))
	pai.add_child(linha.carta)
	_nomear(linha.carta, "CartaDoTeto%d" % n)
	var coluna := _coluna(linha.carta)
	coluna.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 4)
	_imagem(load(PASTA_DA_ARTE + ARTES_DAS_COLUNAS[0]), Vector2(LADO_DO_ICONE, LADO_DO_ICONE), coluna)
	linha.nome_da_carta = _nome_da_tecnologia("", coluna)
	_nomear(linha.nome_da_carta, "NomeDoTeto%d" % n)
	var pe := HBoxContainer.new()
	pe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pe.alignment = BoxContainer.ALIGNMENT_CENTER
	pe.add_theme_constant_override("separation", SEPARACAO)
	coluna.add_child(pe)
	linha.cadeado = _imagem(load(ARTE_DO_CADEADO), Vector2(LADO_DA_MOEDA, LADO_DA_MOEDA), pe)
	linha.estado = _rotulo("", pe, COR_DO_TEXTO)
	_nomear(linha.estado, "EstadoDoTeto%d" % n)
	linha.moeda = _imagem(IconeDaMoeda.textura(IconeDaMoeda.Moeda.OURO), Vector2(LADO_DA_MOEDA, LADO_DA_MOEDA), pe)


## A tecnologia que ainda não existe: esmaecida, com "Em breve", e o toque nela não faz nada. Sem nome na era,
## o lugar fica vazio.
func _criar_a_carta_em_breve(n: int, coluna_: int, pai: Control) -> void:
	var nome := _nome_em_breve(coluna_, n)
	var carta: Control = PanelContainer.new() if nome != "" else Control.new()
	carta.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pai.add_child(carta)
	if nome == "":
		return
	var estilo := _estilo_do_bloco()
	estilo.set_content_margin_all(SEPARACAO)
	carta.add_theme_stylebox_override("panel", estilo)
	carta.modulate = Color(1, 1, 1, OPACIDADE_APAGADA)
	_nomear(carta, "EmBreve_%d_%d" % [coluna_ + 1, n])
	var coluna := _coluna(carta)
	_imagem(load(PASTA_DA_ARTE + ARTES_DAS_COLUNAS[coluna_ + 1]), Vector2(LADO_DO_ICONE, LADO_DO_ICONE), coluna)
	_nome_da_tecnologia(nome, coluna)
	_rotulo(TEXTO_EM_BREVE, coluna, COR_DO_TEXTO_APAGADO)


static func _nome_em_breve(coluna: int, n: int) -> String:
	var nomes: Array = EM_BREVE[coluna]
	return nomes[n - 1] if n <= nomes.size() else ""


func _nome_da_tecnologia(texto: String, pai: Control) -> Label:
	var nome := _rotulo(texto, pai, COR_DO_TEXTO)
	nome.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nome.add_theme_constant_override("line_spacing", -6)
	return nome


func _mostrar_o_bloco(n: int, em_obra: int) -> void:
	var linha := _linhas[n - 1]
	var ficha := _eras[n - 1]
	PecasDePainel.atribuir(linha.nome, _nome_da_era(n))
	var proxima := n == _era + 1
	var selo := TEXTO_DA_BLOQUEADA % ficha.custo_ouro
	var cor_do_selo := COR_DO_TEXTO_APAGADO
	if n == _era:
		selo = TEXTO_DA_ATUAL
		cor_do_selo = COR_DO_SELO_DA_ATUAL
	elif n < _era:
		selo = TEXTO_DA_CONQUISTADA
	elif proxima:
		selo = TEXTO_EM_OBRA if n == em_obra else TEXTO_DA_PROXIMA
		cor_do_selo = COR_DO_SELO_DA_PROXIMA
	PecasDePainel.atribuir(linha.selo, selo)
	linha.selo.add_theme_color_override("font_color", cor_do_selo)
	# Na próxima era, o botão Evoluir ocupa o lugar do selo.
	linha.selo.visible = not proxima
	linha.estilo.bg_color = COR_DO_BLOCO_DA_PROXIMA if proxima else COR_DO_BLOCO
	linha.estilo.border_color = COR_DA_BORDA_DA_ATUAL if n == _era else (COR_DA_BORDA_DA_PROXIMA if proxima else COR_DA_BORDA)
	linha.bloco.modulate = Color(1, 1, 1, OPACIDADE_APAGADA) if n > _era + 1 else Color.WHITE
	linha.arte.texture = artes_das_eras[n - 1] if n <= artes_das_eras.size() else null
	linha.arte.visible = linha.arte.texture != null
	if linha.seta != null:
		linha.seta.acesa = proxima


func _nome_da_era(n: int) -> String:
	return TEXTO_DO_NOME % [_numeral(n), _eras[n - 1].nome]


static func _numeral(n: int) -> String:
	return NUMERAIS[n - 1] if n <= NUMERAIS.size() else str(n)


## O botão Evoluir fica no bloco da próxima era; na última, some; sem eras, fica sozinho na aba.
func _mostrar_o_botao(em_obra: int, segundos: int, recusa: StringName, abates: int, meta: int) -> void:
	_barra.visible = abates < meta
	var ultima := not _eras.is_empty() and _era >= _eras.size()
	var pai: Node = _sem_eras
	if not _eras.is_empty() and not ultima:
		pai = _linhas[_era].bloco.get_child(0)
	if _botao.get_parent() != pai:
		_botao.reparent(pai, false)
		_botao.owner = _dono
	_botao.visible = not ultima
	_sem_eras.visible = _eras.is_empty()
	_sem_eras.custom_minimum_size.y = ALTURA_DO_BOTAO if _eras.is_empty() else 0
	if _eras.is_empty():
		_botao.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
		_escrever_no_botao(_botao, TEXTO_SEM_ERAS, false, false)
	elif ultima:
		_escrever_no_botao(_botao, TEXTO_DO_MAXIMO, false, false)
	elif em_obra != 0:
		_escrever_no_botao(_botao, TEXTO_DA_OBRA % segundos, false, false)
	elif abates < meta:
		_escrever_no_botao(_botao, TEXTO_DOS_ABATES % [abates, meta], false, false)
		_barra.encher(float(abates) / meta)
	else:
		_mostrar_o_preco(_botao, TEXTO_DO_EVOLUIR, _eras[_era].custo_ouro, recusa)


## O texto, a moeda e a cor de um botão com preço, conforme a recusa: vermelho sem Ouro; na pausa, "Em pausa".
func _mostrar_o_preco(botao: Button, texto: String, custo: int, recusa: StringName) -> void:
	if recusa == Recusa.PAUSA:
		_escrever_no_botao(botao, TEXTO_DA_PAUSA, false, false)
	elif recusa == Recusa.SEM_OURO:
		_escrever_no_botao(botao, TEXTO_SEM_OURO % custo, true, false)
		botao.add_theme_stylebox_override("disabled", _estilo_sem_ouro)
	else:
		_escrever_no_botao(botao, texto % custo, true, recusa == Recusa.NENHUMA)


func _escrever_no_botao(botao: Button, texto: String, com_preco: bool, ligado: bool) -> void:
	PecasDePainel.atribuir(botao, texto)
	IconeDaMoeda.mostrar_no_botao(botao, IconeDaMoeda.Moeda.OURO, com_preco)
	botao.disabled = not ligado
	botao.remove_theme_stylebox_override("disabled")


## As cartas do teto de tropas, os traços entre as linhas e o detalhe embaixo.
func _mostrar_as_tecnologias() -> void:
	var escolhida := _escolhida()
	for n in range(1, _eras.size() + 1):
		_mostrar_a_carta(n, escolhida == Vector2i(TECNOLOGIA, n))
		if n > 1:
			_linhas[n - 1].tracos.cores = _cores_dos_tracos(n)
	_mostrar_o_detalhe(escolhida)


## O que o detalhe mostra: o que o jogador tocou ou, sem toque, a tecnologia que já dá para comprar nesta era,
## a próxima era ou, sem mais nada a comprar, a última tecnologia.
func _escolhida() -> Vector2i:
	if _tocada != NADA and _tocada.y <= _eras.size():
		return _tocada
	if _compradas < _eras_do_teto.size() and _eras_do_teto[_compradas] <= _era:
		return Vector2i(TECNOLOGIA, _eras_do_teto[_compradas])
	if _era < _eras.size():
		return Vector2i(ERA, _era + 1)
	return Vector2i(TECNOLOGIA, _eras_do_teto.back()) if not _eras_do_teto.is_empty() else NADA


## A tecnologia do teto da era `n` está valendo: a do começo ou uma comprada.
func _teto_ativo(n: int) -> bool:
	return _teto_da_era(n) > 0 and (n == 1 or _eras_do_teto.find(n) < _compradas)


## O teto da carta da era `n`, ou 0 se a era não tem a tecnologia.
func _teto_da_era(n: int) -> int:
	if _teto_inicial <= 0:
		return 0
	if _eras_do_teto.has(n):
		return _eras[n - 1].teto_de_tropas
	return _teto_inicial if n == 1 else 0


func _mostrar_a_carta(n: int, escolhida: bool) -> void:
	var linha := _linhas[n - 1]
	var teto := _teto_da_era(n)
	# Sem a tecnologia, a carta some mas o lugar dela fica, para as colunas não mudarem.
	linha.carta.disabled = teto == 0
	linha.carta.modulate = Color.TRANSPARENT if teto == 0 else Color.WHITE
	if teto == 0:
		return
	PecasDePainel.atribuir(linha.nome_da_carta, TEXTO_DO_TETO % teto)
	var ativo := _teto_ativo(n)
	var a_venda := not ativo and _eras_do_teto.find(n) == _compradas and n <= _era
	var estado := str(_eras[n - 1].custo_do_teto)
	if ativo:
		estado = TEXTO_DA_ATIVA if not _eras_do_teto.has(n) else TEXTO_DA_COMPRADA
	elif n > _era:
		estado = TEXTO_DA_ERA_PEDIDA % _numeral(n)
	PecasDePainel.atribuir(linha.estado, estado)
	linha.moeda.visible = not ativo and n <= _era
	linha.cadeado.visible = not ativo and not a_venda
	var sem_ouro := a_venda and _recusa_do_teto == Recusa.SEM_OURO
	var estilo := linha.estilo_da_carta
	estilo.bg_color = COR_DA_COMPRADA if ativo else (COR_SEM_OURO if sem_ouro else (COR_A_VENDA if a_venda else COR_DO_BLOCO))
	estilo.border_color = COR_DA_BORDA_DA_ATUAL if ativo else (COR_DA_BORDA_DA_PROXIMA if a_venda else COR_DA_BORDA)
	if escolhida:
		estilo.border_color = COR_DA_ESCOLHIDA
	estilo.set_border_width_all(4 if escolhida else 2)
	if not ativo and not a_venda:
		linha.carta.modulate = Color(1, 1, 1, OPACIDADE_APAGADA if not escolhida else 0.85)


## Entre a linha `n` e a de baixo: verde quando a tecnologia de baixo já vale.
func _cores_dos_tracos(n: int) -> Array[Color]:
	var cores: Array[Color] = [Color.TRANSPARENT]
	if _teto_da_era(n) > 0 and _teto_da_era(n - 1) > 0:
		cores[0] = COR_DA_BORDA_DA_ATUAL if _teto_ativo(n - 1) else COR_DA_SETA_APAGADA
	for coluna in EM_BREVE.size():
		var liga := _nome_em_breve(coluna, n) != "" and _nome_em_breve(coluna, n - 1) != ""
		cores.append(COR_DA_SETA_APAGADA if liga else Color.TRANSPARENT)
	return cores


func _mostrar_o_detalhe(escolhida: Vector2i) -> void:
	_pode_comprar = false
	_comprar.visible = false
	var n := escolhida.y
	if escolhida == NADA:
		PecasDePainel.atribuir(_titulo_do_detalhe, "")
		PecasDePainel.atribuir(_texto_do_detalhe, "")
		return
	if escolhida.x == ERA:
		var ficha := _eras[n - 1]
		PecasDePainel.atribuir(_titulo_do_detalhe, _nome_da_era(n) if n <= _era or ficha.abates_para_evoluir == 0
				else TEXTO_DO_PEDIDO % [_nome_da_era(n), ficha.abates_para_evoluir, ficha.custo_ouro])
		PecasDePainel.atribuir(_texto_do_detalhe, _ganho_da_era(n))
		return
	PecasDePainel.atribuir(_titulo_do_detalhe, TEXTO_DO_TETO % _teto_da_era(n))
	var ordem := _eras_do_teto.find(n)
	var texto := EXPLICA_O_COMECO if ordem < 0 else EXPLICA_O_TETO % _teto_da_era(n)
	if not _teto_ativo(n):
		if ordem > _compradas:
			texto += "\n" + PEDE_A_ANTERIOR % _eras[_eras_do_teto[_compradas] - 1].nome
		elif n > _era:
			texto += "\n" + PEDE_A_ERA % _eras[n - 1].nome
		else:
			_comprar.visible = true
			_pode_comprar = _recusa_do_teto == Recusa.NENHUMA
			_mostrar_o_preco(_comprar, TEXTO_DO_COMPRAR, _eras[n - 1].custo_do_teto, _recusa_do_teto)
	PecasDePainel.atribuir(_texto_do_detalhe, texto)


## O que a era dá: as evoluções (`FichaEra.libera`) e a tecnologia do teto de tropas dela.
func _ganho_da_era(n: int) -> String:
	var partes := PackedStringArray()
	if _eras[n - 1].libera != "":
		partes.append(TEXTO_DO_GANHO % _eras[n - 1].libera)
	if _eras_do_teto.has(n):
		partes.append(TEXTO_DO_GANHO_DO_TETO % _teto_da_era(n))
	return "\n".join(partes) if not partes.is_empty() else "A era do começo da partida."
