class_name PainelDaOnda
extends PanelContainer
## O painel da próxima onda (GDD §4.1; desenho confirmado pelo John em 26/12/2026): o título, quantos inimigos
## vêm (ou o aviso do chefe, em vermelho), uma coluna por rota com a imagem, a quantidade, o tipo e o nível de
## cada inimigo, e o botão dourado de começar ou antecipar. Só mostra e avisa; quem manda comando é a tela.

signal acao_pedida
signal fechar_pedido

const TAMANHO_DO_TITULO := 44
const TAMANHO_DO_SUBTITULO := 28
const TAMANHO_DA_ROTA := 28
const TAMANHO_DO_BOTAO := 36
const ALTURA_DO_BOTAO := 120
const MARGEM := 20
const FOLGA := 12
const COR_DO_SUBTITULO := Color(0.75, 0.7, 0.6)
const COR_DA_ROTA := Color(0.96, 0.84, 0.5)
## O aviso da onda do chefe (#279).
const COR_DO_AVISO := Color(1, 0.4, 0.32)

## Quantas vezes as colunas foram refeitas (só quando a onda muda).
var colunas_refeitas := 0

var _folhas: FolhasDasUnidades
var _titulo: Label
var _subtitulo: Label
var _colunas: HBoxContainer
var _botao: Button
var _onda: FichaOnda


## Cria os nós; `dono` é a tela, para os nomes únicos (`%PainelDaOnda` etc.) valerem nela.
func montar(folhas: FolhasDasUnidades, dono: Node) -> void:
	_folhas = folhas
	name = "PainelDaOnda"
	unique_name_in_owner = true
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_theme_stylebox_override("panel", QuadroDaPartida.fundo(MARGEM))
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", FOLGA)
	add_child(coluna)

	var topo := HBoxContainer.new()
	coluna.add_child(topo)
	var textos := VBoxContainer.new()
	textos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	textos.alignment = BoxContainer.ALIGNMENT_CENTER
	textos.add_theme_constant_override("separation", 0)
	topo.add_child(textos)
	_titulo = PecasDePainel.rotulo("TituloDaOnda", TAMANHO_DO_TITULO, textos, dono)
	_subtitulo = PecasDePainel.rotulo("SubtituloDaOnda", TAMANHO_DO_SUBTITULO, textos, dono)
	var fechar := BotaoDeFigura.criar("BotaoFecharOnda", BotaoDeFigura.Figura.FECHAR, ALTURA_DO_BOTAO, topo, dono)
	fechar.pressed.connect(fechar_pedido.emit)

	_colunas = HBoxContainer.new()
	_colunas.name = "ColunasDaOnda"
	_colunas.unique_name_in_owner = true
	_colunas.add_theme_constant_override("separation", FOLGA)
	coluna.add_child(_colunas)
	_colunas.owner = dono

	_botao = PecasDePainel.botao("BotaoDaOnda", "", ALTURA_DO_BOTAO, TAMANHO_DO_BOTAO, coluna, dono)
	QuadroDaPartida.dourar(_botao)
	_botao.pressed.connect(acao_pedida.emit)
	owner = dono


## `ligado` é falso quando a partida recusaria o pedido agora (pausa, fora da janela).
func mostrar_onda(titulo: String, onda: FichaOnda, rotulo_do_botao: String, ligado := true) -> void:
	PecasDePainel.atribuir(_titulo, titulo)
	PecasDePainel.atribuir(_botao, rotulo_do_botao)
	_botao.disabled = not ligado
	if onda != _onda:
		_onda = onda
		_refazer()


## Só para os testes: "Esquerda: 3 Infantaria, 2 Arqueiro | Meio: ...".
func descricao() -> String:
	var partes := PackedStringArray()
	for coluna in _colunas.get_children():
		var itens := PackedStringArray()
		for linha in coluna.find_children("*", "LinhaDeUnidade", true, false):
			itens.append((linha as LinhaDeUnidade).texto())
		partes.append("%s: %s" % [coluna.get_meta("rota"), ", ".join(itens)])
	return " | ".join(partes)


func _refazer() -> void:
	colunas_refeitas += 1
	for filho in _colunas.get_children():
		_colunas.remove_child(filho)
		filho.queue_free()
	var aviso := ResumoDaOnda.aviso(_onda)
	var rotas := ResumoDaOnda.por_rota(_onda)
	var total := ResumoDaOnda.total_de_inimigos(_onda)
	_subtitulo.text = aviso if aviso != "" else "%d %s em %d %s" % [total, "inimigo" if total == 1 else "inimigos",
			rotas.size(), "rota" if rotas.size() == 1 else "rotas"]
	_subtitulo.add_theme_color_override("font_color", COR_DO_AVISO if aviso != "" else COR_DO_SUBTITULO)
	add_theme_stylebox_override("panel", QuadroDaPartida.fundo(MARGEM, aviso != ""))
	for rota in rotas:
		_colunas.add_child(_coluna_da(rota))
	# Encolhe até o conteúdo: a altura cresce para cima a partir da base.
	offset_top = offset_bottom


func _coluna_da(rota: Dictionary) -> PanelContainer:
	var quadro := PanelContainer.new()
	quadro.set_meta("rota", ResumoDaOnda.nome_da_rota(rota["rota"]).capitalize())
	quadro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	quadro.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	quadro.size_flags_stretch_ratio = 1.0
	quadro.custom_minimum_size.x = 1
	quadro.add_theme_stylebox_override("panel", QuadroDaPartida.caixa())
	var pilha := VBoxContainer.new()
	pilha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pilha.add_theme_constant_override("separation", 6)
	quadro.add_child(pilha)
	var nome := Label.new()
	nome.text = quadro.get_meta("rota")
	nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nome.add_theme_font_size_override("font_size", TAMANHO_DA_ROTA)
	nome.add_theme_color_override("font_color", COR_DO_AVISO if rota["rota"] == _onda.rota_pesada else COR_DA_ROTA)
	pilha.add_child(nome)
	for item: Dictionary in rota["itens"]:
		pilha.add_child(LinhaDeUnidade.criar(item, _folhas))
	return quadro
