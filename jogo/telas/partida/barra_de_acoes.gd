class_name BarraDeAcoes
extends Control
## Os comandos da partida (GDD §13), `Bandeira` e `Castelo`, num grupo no canto de baixo à direita da
## área do mapa, onde não há rota (#180). Pausa e velocidade ficam na barra do topo desde o #199. A
## barra em si não tem tamanho; esconder a barra esconde o grupo. Só mostra e avisa: quem manda
## comando é a tela. Os botões têm pelo menos 120 x 120 px.

signal bandeira_pedida
signal castelo_pedido

const ALTURA := 120
## Estreita o bastante para não tocar nas rotas; os dois iguais, para o grupo não mudar de largura.
const LARGURA := 180
const TAMANHO_DO_TEXTO := 30
## Menor que os 16 de antes (#199): com o mapa preso embaixo, a tropa parada no fim da rota da direita
## invadiria até 16 px do alto de `Bandeira` nas telas de 1780 a 1820.
const SEPARACAO := 8
## O tema põe 32 px de cada lado do texto; aqui `Bandeira` não caberia em 180.
const MARGEM_DO_TEXTO := 12

var _grupo_dos_comandos: VBoxContainer
var _bandeira: Button
var _castelo: Button


## Cria os nós; `dono` é a tela, para os nomes únicos (`%BotaoBandeira` etc.) valerem nela.
## Chamar depois de pôr a barra na árvore, dentro da tela.
func montar(dono: Node) -> void:
	name = "BarraDeAcoes"
	unique_name_in_owner = true
	owner = dono
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_grupo_dos_comandos = VBoxContainer.new()
	_grupo_dos_comandos.name = "GrupoDosComandos"
	_grupo_dos_comandos.unique_name_in_owner = true
	_grupo_dos_comandos.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_grupo_dos_comandos.add_theme_constant_override("separation", SEPARACAO)
	add_child(_grupo_dos_comandos)
	_grupo_dos_comandos.owner = dono
	_bandeira = _botao("BotaoBandeira", "Bandeira", dono)
	_bandeira.pressed.connect(bandeira_pedida.emit)
	_castelo = _botao("BotaoCastelo", "Castelo", dono)
	_castelo.pressed.connect(castelo_pedido.emit)


## Põe o grupo na margem lateral direita de `area`, com a base `reserva` acima do fim dela (a margem
## dos painéis e a faixa de baixo ficam nessa reserva). Só a tela chama, quando enquadra o mapa.
func posicionar(area: Rect2, reserva: float) -> void:
	_grupo_dos_comandos.size = _grupo_dos_comandos.get_combined_minimum_size()
	_grupo_dos_comandos.position = Vector2(area.end.x - PecasDePainel.MARGEM_LATERAL - _grupo_dos_comandos.size.x,
			area.end.y - reserva - _grupo_dos_comandos.size.y)


## Onde o grupo está na tela (uma lista, para quem confere a tela não depender de quantos são).
func retangulos() -> Array[Rect2]:
	return [_grupo_dos_comandos.get_global_rect()]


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
	_grupo_dos_comandos.add_child(botao)
	botao.owner = dono
	PecasDePainel.estreitar_a_margem_do_texto(botao, MARGEM_DO_TEXTO)
	return botao
