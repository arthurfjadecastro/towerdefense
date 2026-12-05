class_name BarraDeAcoes
extends VBoxContainer
## A coluna de ações na lateral direita da área do mapa (GDD §13). Só mostra e avisa: quem
## manda comando é a tela. Os botões têm pelo menos 120 x 120 px.

signal bandeira_pedida
signal tropa_pedida

const LADO := 140
const TAMANHO_DO_TEXTO := 30
const SEPARACAO := 16


## Cria os nós; `dono` é a tela, para os nomes únicos (`%BotaoBandeira` etc.) valerem nela.
## Chamar depois de pôr a barra na árvore, dentro da tela.
func montar(dono: Node) -> void:
	name = "BarraDeAcoes"
	unique_name_in_owner = true
	owner = dono
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", SEPARACAO)
	_botao("BotaoBandeira", "Bandeira", dono).pressed.connect(bandeira_pedida.emit)
	# Provisório: o botão Tropa sai na T3b, quando o painel do castelo passa a comprar.
	_botao("BotaoTropaProvisorio", "Tropa", dono).pressed.connect(tropa_pedida.emit)


func _botao(nome: String, texto: String, dono: Node) -> Button:
	var botao := Button.new()
	botao.name = nome
	botao.unique_name_in_owner = true
	botao.text = texto
	botao.custom_minimum_size = Vector2(LADO, LADO)
	botao.add_theme_font_size_override("font_size", TAMANHO_DO_TEXTO)
	add_child(botao)
	botao.owner = dono
	return botao
