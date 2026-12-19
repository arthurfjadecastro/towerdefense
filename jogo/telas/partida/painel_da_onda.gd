class_name PainelDaOnda
extends PanelContainer
## O painel da próxima onda (GDD §3.1): título, o que vem por rota, o botão de começar ou
## antecipar e o de fechar. Só mostra e avisa; quem manda comando é a tela.

signal acao_pedida
signal fechar_pedido

const TAMANHO_DO_TITULO := 44
const TAMANHO_DO_TEXTO := 32
const TAMANHO_DO_BOTAO := 32
const ALTURA_DO_BOTAO := 120
const LARGURA_DO_FECHAR := 220
const MARGEM := 24
const FUNDO_ALFA := 0.82
## O aviso da onda do chefe (#279), em vermelho, logo abaixo do título.
const COR_DO_AVISO := Color(1, 0.4, 0.32)

var _titulo: Label
var _aviso: Label
var _texto: Label
var _botao: Button


## Cria os nós; `dono` é a tela, para os nomes únicos (`%PainelDaOnda` etc.) valerem nela.
func montar(dono: Node) -> void:
	name = "PainelDaOnda"
	unique_name_in_owner = true
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	# Um pouco translúcido, para o castelo não sumir por trás do painel.
	PecasDePainel.fundo_translucido(self, FUNDO_ALFA)
	var margem := PecasDePainel.margem(MARGEM, self)
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 8)
	margem.add_child(coluna)

	_titulo = PecasDePainel.rotulo("TituloDaOnda", TAMANHO_DO_TITULO, coluna, dono)
	_aviso = PecasDePainel.rotulo("AvisoDaOnda", TAMANHO_DO_TEXTO, coluna, dono)
	_aviso.add_theme_color_override("font_color", COR_DO_AVISO)
	_aviso.visible = false
	_texto = PecasDePainel.rotulo("TextoDaOnda", TAMANHO_DO_TEXTO, coluna, dono)
	_texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 16)
	coluna.add_child(linha)
	_botao = _botao_de("BotaoDaOnda", linha, dono)
	_botao.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_botao.pressed.connect(acao_pedida.emit)
	var fechar := _botao_de("BotaoFecharOnda", linha, dono)
	fechar.text = "Fechar"
	fechar.custom_minimum_size.x = LARGURA_DO_FECHAR
	fechar.pressed.connect(fechar_pedido.emit)
	owner = dono


## `ligado` é falso quando a partida recusaria o pedido agora (pausa, fora da janela). `aviso`: a linha
## vermelha da onda do chefe (#279), escondida se vazia.
func mostrar_onda(titulo: String, texto: String, rotulo_do_botao: String, ligado := true, aviso := "") -> void:
	PecasDePainel.atribuir(_titulo, titulo)
	PecasDePainel.atribuir(_aviso, aviso)
	if _aviso.visible != not aviso.is_empty():
		_aviso.visible = not aviso.is_empty()
	PecasDePainel.atribuir(_texto, texto)
	PecasDePainel.atribuir(_botao, rotulo_do_botao)
	_botao.disabled = not ligado


func _botao_de(nome: String, pai: Control, dono: Node) -> Button:
	return PecasDePainel.botao(nome, "", ALTURA_DO_BOTAO, TAMANHO_DO_BOTAO, pai, dono)
