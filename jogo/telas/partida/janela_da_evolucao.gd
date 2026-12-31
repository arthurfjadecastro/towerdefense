class_name JanelaDaEvolucao
extends PanelContainer
## A janela pequena da evolução de tropa (#273, GDD §7.7): por cima do painel do castelo, o título com
## o preço, os ganhos (antes → depois) e Cancelar e Confirmar. Só o Confirmar pede a evolução.

signal confirmada

const TAMANHO_DO_TITULO := 32
const TAMANHO_DO_TEXTO := 28
const ALTURA_DO_BOTAO := 120
const MARGEM := 24
const SEPARACAO := 16
const SETA := " → "

var _titulo: Label
var _ganhos: Label


func montar(dono: Node) -> void:
	name = "JanelaDaEvolucao"
	unique_name_in_owner = true
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	PecasDePainel.fundo_translucido(self, 1.0, true)
	var coluna := VBoxContainer.new()
	coluna.alignment = BoxContainer.ALIGNMENT_CENTER
	coluna.add_theme_constant_override("separation", SEPARACAO)
	PecasDePainel.margem(MARGEM, self).add_child(coluna)
	owner = dono
	# O título e a moeda do preço numa linha só, no meio (pedido do John em 21/12/2026).
	var linha_do_titulo := HBoxContainer.new()
	linha_do_titulo.alignment = BoxContainer.ALIGNMENT_CENTER
	linha_do_titulo.add_theme_constant_override("separation", 8)
	coluna.add_child(linha_do_titulo)
	_titulo = PecasDePainel.rotulo("TituloDaEvolucao", TAMANHO_DO_TITULO, linha_do_titulo, dono)
	_titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var moeda := IconeDaMoeda.novo(IconeDaMoeda.Moeda.OURO, TAMANHO_DO_TITULO, "IconeDoOuroDaEvolucao")
	moeda.unique_name_in_owner = true
	linha_do_titulo.add_child(moeda)
	moeda.owner = dono
	_ganhos = PecasDePainel.rotulo("GanhosDaEvolucao", TAMANHO_DO_TEXTO, coluna, dono)
	_ganhos.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var botoes := HBoxContainer.new()
	botoes.add_theme_constant_override("separation", SEPARACAO)
	coluna.add_child(botoes)
	var cancelar := PecasDePainel.botao("BotaoCancelarEvolucao", "Cancelar", ALTURA_DO_BOTAO, TAMANHO_DO_TEXTO, botoes, dono)
	cancelar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cancelar.pressed.connect(hide)
	var confirmar := PecasDePainel.botao("BotaoConfirmarEvolucao", "Confirmar", ALTURA_DO_BOTAO, TAMANHO_DO_TEXTO, botoes, dono)
	confirmar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	confirmar.pressed.connect(_ao_confirmar)


## Abre a janela com os ganhos de `atual` para `proxima`, pelo `custo` em Ouro.
func abrir(atual: FichaUnidade, proxima: FichaUnidade, custo: int) -> void:
	_titulo.text = "Evoluir para %s · %d de Ouro" % [proxima.nome, custo]
	var linhas := PackedStringArray([
		_linha("Vida", atual.vida, proxima.vida),
		_linha("Ataque", atual.ataque, proxima.ataque),
		_linha("Defesa", atual.defesa, proxima.defesa),
		_linha("Comida por unidade", atual.custo_comida, proxima.custo_comida),
	])
	if proxima.bloqueio != atual.bloqueio:
		linhas.append(_linha("Bloqueia", atual.bloqueio, proxima.bloqueio))
	_ganhos.text = "\n".join(linhas)
	visible = true


func _linha(nome: String, antes: float, depois: float) -> String:
	return nome + " " + LigacaoDasTorres.numero(antes) + SETA + LigacaoDasTorres.numero(depois)


func _ao_confirmar() -> void:
	hide()
	confirmada.emit()
