class_name LugaresDaMontagem
extends VBoxContainer
## Os 10 lugares da montagem no painel do castelo (#203), em 2 linhas de 5: a de cima é a fileira da
## frente. Só desenha as vagas que recebe (`mostrar`) e avisa qual lugar foi tocado (`tocado`); quem
## decide o que o toque faz é o painel. Lugar ocupado: a cor-base do tipo (`CoresDasUnidades`), o
## nome e um "×"; lugar vazio: contorno apagado com o número dele, desligado.

## O jogador tocou no lugar `indice` (0 a 9). Lugar vazio é desligado, mas `pressed.emit()` passa por
## cima: quem ouve confere.
signal tocado(indice: int)

## A largura vem da faixa dividida por 5 (pelo menos 120).
## Mudou em 20/12/2026, pedido do John: altura de 120 para 80, para sobrar espaço para as cartas do painel
## (o toque continua confortável: o mínimo dos botões do painel é 56).
const ALTURA := 80
const POR_LINHA := 5
const SEPARACAO := 6
const TAMANHO_DO_NOME := 28
## O "×" do lugar ocupado: grande o bastante para dizer que tocar tira a unidade.
const TAMANHO_DA_MARCA := 32
## A largura da caixa do "×", contada da borda direita do lugar (a margem do lugar fica de fora).
const LARGURA_DA_MARCA := 28
const MARGEM := 8
## O lugar vazio: só o contorno, apagado, com o número dele.
const COR_DO_CONTORNO_VAZIO := Color(0.78, 0.6, 0.25, 0.4)
const COR_DO_FUNDO_VAZIO := Color(0, 0, 0, 0.25)
const COR_DO_NUMERO_VAZIO := Color(0.93, 0.82, 0.55, 0.45)
## O lugar ocupado: letra clara e contornada, para ler em cima do laranja, do verde e do vermelho.
const COR_DO_NOME := Color(1, 0.98, 0.94)
const COR_DO_CONTORNO_DO_NOME := Color(0.08, 0.06, 0.05)
const CONTORNO_DO_NOME := 6
const BORDA := 3
const CANTO := 12
const CLAREAR_A_BORDA := 0.35
const ESCURECER_O_TOCADO := 0.25
## O que um lugar mostra: o tipo (`FichaUnidade.Linha`), `VAZIO`, ou `AINDA_NAO_DESENHADO` (antes do
## primeiro `mostrar`, para ele desenhar tudo).
const VAZIO := -1
const AINDA_NAO_DESENHADO := -2

var _botoes: Array[Button] = []
var _linhas_mostradas: Array[int] = []
## Um estilo por tipo de unidade (e o do vazio), normal e tocado, feitos uma vez.
var _estilos := {}
var _estilos_tocados := {}


## Cria os 10 lugares (`Lugar0` a `Lugar9`, nomes únicos no `dono`), todos vazios.
func montar(dono: Node) -> void:
	name = "Lugares"
	add_theme_constant_override("separation", SEPARACAO)
	var linha: HBoxContainer
	for i in Composicao.MAXIMO_DE_UNIDADES:
		if i % POR_LINHA == 0:
			linha = HBoxContainer.new()
			linha.add_theme_constant_override("separation", SEPARACAO)
			add_child(linha)
		_botoes.append(_lugar(i, linha, dono))
		_linhas_mostradas.append(AINDA_NAO_DESENHADO)
	var vazias: Array[FichaUnidade] = []
	vazias.resize(Composicao.MAXIMO_DE_UNIDADES)
	mostrar(vazias)


## Desenha as vagas (`Composicao.vagas()`: uma ficha ou `null` por lugar). Só refaz o estilo do lugar
## que mudou de tipo.
func mostrar(vagas: Array[FichaUnidade]) -> void:
	for i in vagas.size():
		var ficha := vagas[i]
		var botao := _botoes[i]
		PecasDePainel.atribuir(botao, str(i + 1) if ficha == null else ficha.nome)
		var linha := VAZIO if ficha == null else int(ficha.linha)
		if linha == _linhas_mostradas[i]:
			continue
		_linhas_mostradas[i] = linha
		botao.disabled = ficha == null
		(botao.get_node("Marca") as Label).visible = ficha != null
		for estado in [&"normal", &"hover", &"focus", &"disabled"]:
			botao.add_theme_stylebox_override(estado, _estilo(linha))
		botao.add_theme_stylebox_override(&"pressed", _estilo_tocado(linha))


## Só para os testes: a tela não usa. O fundo que o lugar `indice` mostra agora.
func cor_de_fundo(indice: int) -> Color:
	var botao := _botoes[indice]
	return (botao.get_theme_stylebox("disabled" if botao.disabled else "normal") as StyleBoxFlat).bg_color


## Um lugar é um botão: o texto é o nome do tipo ou o número; o "×" é um rótulo no canto de cima, à
## direita.
func _lugar(indice: int, pai: Control, dono: Node) -> Button:
	var botao := PecasDePainel.botao("Lugar%d" % indice, str(indice + 1), ALTURA, TAMANHO_DO_NOME, pai, dono)
	botao.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	botao.clip_text = true
	botao.focus_mode = Control.FOCUS_NONE
	for cor in [&"font_color", &"font_hover_color", &"font_pressed_color", &"font_focus_color",
			&"font_hover_pressed_color"]:
		botao.add_theme_color_override(cor, COR_DO_NOME)
	botao.add_theme_color_override(&"font_disabled_color", COR_DO_NUMERO_VAZIO)
	botao.add_theme_color_override(&"font_outline_color", COR_DO_CONTORNO_DO_NOME)
	botao.add_theme_constant_override(&"outline_size", CONTORNO_DO_NOME)
	var marca := Label.new()
	marca.name = "Marca"
	marca.text = "×"
	marca.mouse_filter = Control.MOUSE_FILTER_IGNORE
	marca.add_theme_font_size_override("font_size", TAMANHO_DA_MARCA)
	marca.add_theme_color_override("font_color", COR_DO_NOME)
	marca.add_theme_color_override("font_outline_color", COR_DO_CONTORNO_DO_NOME)
	marca.add_theme_constant_override("outline_size", CONTORNO_DO_NOME)
	marca.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	marca.offset_left = -LARGURA_DA_MARCA - MARGEM
	marca.offset_right = -MARGEM
	marca.offset_top = 0
	marca.visible = false
	botao.add_child(marca)
	botao.pressed.connect(tocado.emit.bind(indice))
	return botao


## O estilo do lugar com a unidade da linha `linha`, ou o do vazio (`VAZIO`).
func _estilo(linha: int) -> StyleBoxFlat:
	if not _estilos.has(linha):
		var estilo := StyleBoxFlat.new()
		estilo.set_corner_radius_all(CANTO)
		estilo.set_border_width_all(BORDA)
		estilo.set_content_margin_all(MARGEM)
		if linha == VAZIO:
			estilo.bg_color = COR_DO_FUNDO_VAZIO
			estilo.border_color = COR_DO_CONTORNO_VAZIO
		else:
			var cor := CoresDasUnidades.de(linha as FichaUnidade.Linha)
			estilo.bg_color = cor
			estilo.border_color = cor.lightened(CLAREAR_A_BORDA)
			# O "×" fica no canto de cima, à direita: o nome se centra no resto, sem encostar nele (com o
			# lugar de 80 de altura, pedido do John de 20/12/2026, os dois se encontravam).
			estilo.content_margin_right = MARGEM + LARGURA_DA_MARCA
		_estilos[linha] = estilo
	return _estilos[linha]


func _estilo_tocado(linha: int) -> StyleBoxFlat:
	if not _estilos_tocados.has(linha):
		var estilo := _estilo(linha).duplicate() as StyleBoxFlat
		estilo.bg_color = estilo.bg_color.darkened(ESCURECER_O_TOCADO)
		_estilos_tocados[linha] = estilo
	return _estilos_tocados[linha]
