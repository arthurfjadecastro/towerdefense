class_name BarraDeAcoes
extends GridContainer
## As ações na lateral direita da área do mapa (GDD §13), em uma coluna ou, nas telas baixas,
## em duas (a tela decide). Só mostra e avisa: quem manda comando é a tela. Os botões têm pelo
## menos 120 x 120 px.

signal pausa_pedida
signal velocidade_pedida
signal bandeira_pedida
signal castelo_pedido

const ALTURA := 140
## Larga o bastante para `Continuar`; todos iguais, para a coluna não mudar de largura com o texto.
const LARGURA := 240
const TAMANHO_DO_TEXTO := 30
const SEPARACAO := 16

## Quantas vezes os textos foram refeitos (só quando mudam; os testes conferem).
var refeitos := 0

var _pausa: Button
var _velocidade: Button
var _velocidade_mostrada := 1
var _bandeira: Button
var _castelo: Button


## Cria os nós; `dono` é a tela, para os nomes únicos (`%BotaoBandeira` etc.) valerem nela.
## Chamar depois de pôr a barra na árvore, dentro da tela.
func montar(dono: Node) -> void:
	name = "BarraDeAcoes"
	unique_name_in_owner = true
	owner = dono
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	columns = 1
	add_theme_constant_override("h_separation", SEPARACAO)
	add_theme_constant_override("v_separation", SEPARACAO)
	_pausa = _botao("BotaoPausaTatica", "Pausa", dono)
	_pausa.pressed.connect(pausa_pedida.emit)
	_velocidade = _botao("BotaoVelocidade", "1x", dono)
	_velocidade.pressed.connect(velocidade_pedida.emit)
	_bandeira = _botao("BotaoBandeira", "Bandeira", dono)
	_bandeira.pressed.connect(bandeira_pedida.emit)
	_castelo = _botao("BotaoCastelo", "Castelo", dono)
	_castelo.pressed.connect(castelo_pedido.emit)


## O texto do botão de pausa (`Pausa` ou `Continuar`) e o da velocidade atual (`1x` ou `2x`).
func definir_textos(da_pausa: String, velocidade: int) -> void:
	if da_pausa == _pausa.text and velocidade == _velocidade_mostrada:
		return
	refeitos += 1
	_velocidade_mostrada = velocidade
	_pausa.text = da_pausa
	_velocidade.text = "%dx" % velocidade


## Na pausa tática os botões que dão ordem ficam desligados (decisão do pedido #69).
func desligar_as_ordens(desligar: bool) -> void:
	_bandeira.disabled = desligar
	_castelo.disabled = desligar


func _botao(nome: String, texto: String, dono: Node) -> Button:
	var botao := Button.new()
	botao.name = nome
	botao.unique_name_in_owner = true
	botao.text = texto
	botao.custom_minimum_size = Vector2(LARGURA, ALTURA)
	botao.add_theme_font_size_override("font_size", TAMANHO_DO_TEXTO)
	add_child(botao)
	botao.owner = dono
	return botao
