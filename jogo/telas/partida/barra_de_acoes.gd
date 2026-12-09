class_name BarraDeAcoes
extends Control
## As ações da partida (GDD §13), em dois grupos de dois botões, um em cada canto de baixo da área
## do mapa, onde não há rota (#180): o tempo (`Pausa` e `1x`) à esquerda e os comandos (`Bandeira`
## e `Castelo`) à direita. A barra em si não tem tamanho; esconder a barra esconde os dois grupos.
## Só mostra e avisa: quem manda comando é a tela. Os botões têm pelo menos 120 x 120 px.

signal pausa_pedida
signal velocidade_pedida
signal bandeira_pedida
signal castelo_pedido

const ALTURA := 120
## Larga o bastante para `Continuar` e estreita o bastante para não tocar na rota da esquerda (que
## desce até perto da margem nas telas de 1700 a 1900); todos iguais, para o grupo não mudar de
## largura com o texto.
const LARGURA := 180
const TAMANHO_DO_TEXTO := 30
const SEPARACAO := 16
## O tema põe 32 px de cada lado do texto; aqui seriam 64 px a mais por botão e `Continuar` (209 px)
## não caberia no espaço livre dos cantos. Só estes botões têm a margem menor.
const MARGEM_DO_TEXTO := 12
const ESTADOS := [&"normal", &"hover", &"pressed", &"disabled", &"focus"]

## Quantas vezes os textos foram refeitos (só quando mudam; os testes conferem).
var refeitos := 0

var _grupo_do_tempo: VBoxContainer
var _grupo_dos_comandos: VBoxContainer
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
	_grupo_do_tempo = _grupo("GrupoDoTempo", dono)
	_pausa = _botao("BotaoPausaTatica", "Pausa", _grupo_do_tempo, dono)
	_pausa.pressed.connect(pausa_pedida.emit)
	_velocidade = _botao("BotaoVelocidade", "1x", _grupo_do_tempo, dono)
	_velocidade.pressed.connect(velocidade_pedida.emit)
	_grupo_dos_comandos = _grupo("GrupoDosComandos", dono)
	_bandeira = _botao("BotaoBandeira", "Bandeira", _grupo_dos_comandos, dono)
	_bandeira.pressed.connect(bandeira_pedida.emit)
	_castelo = _botao("BotaoCastelo", "Castelo", _grupo_dos_comandos, dono)
	_castelo.pressed.connect(castelo_pedido.emit)


## Põe cada grupo na sua margem lateral de `area` e com a base `reserva` acima do fim dela (a faixa
## de baixo fica nessa reserva). Só a tela chama, quando enquadra o mapa.
func posicionar(area: Rect2, reserva: float) -> void:
	for grupo in [_grupo_do_tempo, _grupo_dos_comandos]:
		grupo.size = grupo.get_combined_minimum_size()
	var base := area.end.y - reserva
	_grupo_do_tempo.position = Vector2(area.position.x + PecasDePainel.MARGEM_LATERAL,
			base - _grupo_do_tempo.size.y)
	_grupo_dos_comandos.position = Vector2(area.end.x - PecasDePainel.MARGEM_LATERAL - _grupo_dos_comandos.size.x,
			base - _grupo_dos_comandos.size.y)


## Onde os dois grupos estão na tela (o do tempo e o dos comandos).
func retangulos() -> Array[Rect2]:
	return [_grupo_do_tempo.get_global_rect(), _grupo_dos_comandos.get_global_rect()]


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


func _grupo(nome: String, dono: Node) -> VBoxContainer:
	var grupo := VBoxContainer.new()
	grupo.name = nome
	grupo.unique_name_in_owner = true
	grupo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grupo.add_theme_constant_override("separation", SEPARACAO)
	add_child(grupo)
	grupo.owner = dono
	return grupo


func _botao(nome: String, texto: String, grupo: Control, dono: Node) -> Button:
	var botao := Button.new()
	botao.name = nome
	botao.unique_name_in_owner = true
	botao.text = texto
	botao.custom_minimum_size = Vector2(LARGURA, ALTURA)
	botao.add_theme_font_size_override("font_size", TAMANHO_DO_TEXTO)
	grupo.add_child(botao)
	botao.owner = dono
	for estado in ESTADOS:
		var caixa: StyleBox = botao.get_theme_stylebox(estado).duplicate()
		caixa.content_margin_left = MARGEM_DO_TEXTO
		caixa.content_margin_right = MARGEM_DO_TEXTO
		botao.add_theme_stylebox_override(estado, caixa)
	return botao
