class_name PainelDoRegistro
extends Control
## O painel do registro da partida (P0-08): o texto num campo só de leitura, que se seleciona e rola;
## `Copiar` e `Fechar`. Copiar pode falhar no celular e no navegador (a área de transferência pede
## permissão): o texto selecionável é a saída garantida, e falhar nunca quebra a tela. Cobre a
## tela inteira e engole o toque.

const FUNDO := Color(0.08, 0.08, 0.09)
## O padrão do campo só de leitura é um cinza apagado sobre este fundo.
const COR_DO_TEXTO := Color(0.92, 0.92, 0.92)
const TAMANHO_DO_TITULO := 56
const TAMANHO_DO_TEXTO := 30
const TAMANHO_DO_BOTAO := 40
const ALTURA_DO_BOTAO := 120
const SEPARACAO := 24
const MARGEM := 48
const AVISO_COPIADO := "Copiado. Se não colar, selecione o texto acima."
const AVISO_NAO_COPIOU := "Não deu para copiar: selecione o texto e copie."

## Quem copia e diz se conseguiu (recebe o texto, devolve verdadeiro ou falso); troca-se nos testes.
## O padrão é a área de transferência do aparelho.
var copiador: Callable = _copiar_na_area_de_transferencia

var _texto: TextEdit
var _aviso: Label


## `dono` é a tela, para os nomes únicos valerem nela. Chamar depois de pôr o painel na árvore.
func montar(dono: Node) -> void:
	name = "PainelDoRegistro"
	unique_name_in_owner = true
	owner = dono
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var fundo := ColorRect.new()
	fundo.color = FUNDO
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fundo)
	var margem := PecasDePainel.margem(MARGEM, self)
	margem.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", SEPARACAO)
	coluna.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margem.add_child(coluna)
	var titulo := PecasDePainel.rotulo("TituloDoRegistro", TAMANHO_DO_TITULO, coluna, dono)
	titulo.text = "Registro da partida"
	_texto = TextEdit.new()
	_texto.name = "TextoDoRegistro"
	_texto.unique_name_in_owner = true
	_texto.editable = false
	_texto.context_menu_enabled = true
	_texto.selecting_enabled = true
	_texto.virtual_keyboard_enabled = false
	_texto.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	_texto.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_texto.add_theme_font_size_override("font_size", TAMANHO_DO_TEXTO)
	_texto.add_theme_color_override("font_readonly_color", COR_DO_TEXTO)
	coluna.add_child(_texto)
	_texto.owner = dono
	_aviso = PecasDePainel.rotulo("AvisoDoRegistro", TAMANHO_DO_TEXTO, coluna, dono)
	_aviso.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var botoes := HBoxContainer.new()
	botoes.add_theme_constant_override("separation", SEPARACAO)
	botoes.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coluna.add_child(botoes)
	var copiar := PecasDePainel.botao("BotaoCopiarRegistro", "Copiar", ALTURA_DO_BOTAO, TAMANHO_DO_BOTAO, botoes, dono)
	copiar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	copiar.pressed.connect(copiar_o_texto)
	var fechar := PecasDePainel.botao("BotaoFecharRegistro", "Fechar", ALTURA_DO_BOTAO, TAMANHO_DO_BOTAO, botoes, dono)
	fechar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fechar.pressed.connect(esconder)


func definir_o_texto(texto: String) -> void:
	_texto.text = texto


func mostrar() -> void:
	_aviso.text = ""
	visible = true


func esconder() -> void:
	visible = false


## Tenta pôr o texto na área de transferência; se o aparelho não deixar, avisa e o texto continua
## selecionável. Nunca dá erro.
func copiar_o_texto() -> void:
	var copiou: bool = copiador.is_valid() and copiador.call(_texto.text) == true
	_aviso.text = AVISO_COPIADO if copiou else AVISO_NAO_COPIOU


static func _copiar_na_area_de_transferencia(texto: String) -> bool:
	if not DisplayServer.has_feature(DisplayServer.FEATURE_CLIPBOARD):
		return false
	DisplayServer.clipboard_set(texto)
	return true
