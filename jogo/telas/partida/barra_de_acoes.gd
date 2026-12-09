class_name BarraDeAcoes
extends Control
## Os comandos da partida (GDD §13), `Bandeira` e `Castelo`, num grupo no canto de baixo à direita da
## área do mapa, onde não há rota (#180). Pausa e velocidade ficam na barra do topo desde o #199. A
## barra em si não tem tamanho; esconder a barra esconde o grupo. Só mostra e avisa: quem manda
## comando é a tela. Os botões têm pelo menos 120 x 120 px.

signal bandeira_pedida
signal castelo_pedido

## O vão entre `Bandeira` e `Castelo`. Pequeno para o alto de `Bandeira` ficar abaixo da tropa parada
## no fim da rota da direita, que nas telas de 1780 a 1820 desce perto do grupo; a outra metade da conta
## é `TelaPartida.FOLGA_ACIMA_DA_FAIXA`, que segura o grupo acima da faixa do modo.
const SEPARACAO := 8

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
	_bandeira = PecasDePainel.botao_de_comando("BotaoBandeira", "Bandeira", _grupo_dos_comandos, dono)
	_bandeira.pressed.connect(bandeira_pedida.emit)
	_castelo = PecasDePainel.botao_de_comando("BotaoCastelo", "Castelo", _grupo_dos_comandos, dono)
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

