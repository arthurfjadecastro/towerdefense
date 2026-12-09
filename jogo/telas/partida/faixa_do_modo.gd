class_name FaixaDoModo
extends PanelContainer
## A faixa que explica o modo em que a tela está e deixa sair dele, no mesmo lugar do painel
## da onda. Só mostra e avisa: quem muda o modo é a tela.

signal cancelar_pedido

const MARGEM_INTERNA := 16
const TAMANHO_DO_TEXTO := 32
const ALTURA_DO_BOTAO := 120
const LARGURA_DO_BOTAO := 240
## A margem do fundo do tema, de cada lado, por fora da margem de dentro.
const MARGEM_DO_FUNDO := 16
## A altura da faixa na tela (o botão e as duas margens, em cima e embaixo): a tela reserva este
## espaço acima da margem de baixo para os botões de ação não a cruzarem.
const ALTURA := ALTURA_DO_BOTAO + 2 * (MARGEM_INTERNA + MARGEM_DO_FUNDO)


## Cria os nós; `dono` é a tela, para os nomes únicos (`%FaixaDoModo` etc.) valerem nela.
## Chamar depois de pôr a faixa na árvore, dentro da tela.
func montar(dono: Node, texto: String) -> void:
	name = "FaixaDoModo"
	unique_name_in_owner = true
	owner = dono
	visible = false
	PecasDePainel.ancorar_embaixo(self)
	var margem := PecasDePainel.margem(MARGEM_INTERNA, self)
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", MARGEM_INTERNA)
	margem.add_child(linha)
	var rotulo := Label.new()
	rotulo.name = "TextoDoModo"
	rotulo.unique_name_in_owner = true
	rotulo.text = texto
	rotulo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rotulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rotulo.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	rotulo.add_theme_font_size_override("font_size", TAMANHO_DO_TEXTO)
	linha.add_child(rotulo)
	rotulo.owner = dono
	var cancelar := Button.new()
	cancelar.name = "BotaoCancelarModo"
	cancelar.unique_name_in_owner = true
	cancelar.text = "Cancelar"
	cancelar.custom_minimum_size = Vector2(LARGURA_DO_BOTAO, ALTURA_DO_BOTAO)
	cancelar.add_theme_font_size_override("font_size", TAMANHO_DO_TEXTO)
	cancelar.pressed.connect(cancelar_pedido.emit)
	linha.add_child(cancelar)
	cancelar.owner = dono
