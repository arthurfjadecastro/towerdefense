## Para os testes: monta e compra tropa pelo painel do castelo, como o jogador (#203). Tocar numa carta
## põe a unidade no primeiro lugar vazio, tocar num lugar ocupado o esvazia e só o botão Treinar tropa
## compra. Os nomes dos nós ficam aqui, num lugar só.
##
## `no` é a tela da partida (os nomes únicos valem nela) ou o painel montado sem dono. `toque` recebe
## `(botao: Button, nome: String)` e faz o toque (um teste que confere se o botão está à vista e ligado
## passa o seu); sem ele, o toque é `pressed.emit()`, que chega ao painel mesmo com o botão desligado.

const BOTAO_DE_COMPRAR := "BotaoComprarTropa"


static func tocar(no: Node, nome: String, toque := Callable()) -> void:
	var botao := no.get_node("%" + nome) as Button
	if toque.is_valid():
		toque.call(botao, nome)
	else:
		botao.pressed.emit()


## Põe o multiplicador das três cartas em 1, para cada toque pôr uma unidade. Mudou em 26/12/2026, pedido do
## John: ele começa em 5 (antes 1); os testes que contam toques continuam com uma unidade por toque. Vale uma
## vez por painel: depois, o multiplicador que o teste escolher fica.
static func uma_por_toque(no: Node) -> void:
	var primeiro := no.get_node("%MenosDaCarta0") as Button
	if primeiro.has_meta(&"uma_por_toque"):
		return
	primeiro.set_meta(&"uma_por_toque", true)
	for i in 3:
		var menos := no.get_node_or_null("%%MenosDaCarta%d" % i) as Button
		while menos != null and not menos.disabled:
			menos.pressed.emit()


## Toca nas cartas, na ordem (os índices das cartas, 0 a 2), uma unidade por toque (`uma_por_toque`).
static func montar(no: Node, cartas: Array, toque := Callable()) -> void:
	uma_por_toque(no)
	for carta: int in cartas:
		tocar(no, "Carta%d" % carta, toque)


## Toca no lugar `indice` (0 a 9; o jogador vê o número `indice + 1`).
static func tirar(no: Node, indice: int, toque := Callable()) -> void:
	tocar(no, "Lugar%d" % indice, toque)


static func comprar(no: Node, toque := Callable()) -> void:
	tocar(no, BOTAO_DE_COMPRAR, toque)


static func montar_e_comprar(no: Node, cartas: Array, toque := Callable()) -> void:
	montar(no, cartas, toque)
	comprar(no, toque)


static func botao_de_comprar(no: Node) -> Button:
	return no.get_node("%" + BOTAO_DE_COMPRAR)
