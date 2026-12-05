class_name LigacaoDasPausas
extends RefCounted
## Liga as pausas e a velocidade à tela (GDD §3.2 e D6): os botões da barra de ações, a marca da
## pausa tática, o que a pausa deixa fazer e o que ela fecha. Mesmo molde da `LigacaoDoCastelo`:
## a tela só chama `atualizar` a cada quadro; a única coisa que muda na partida é o relógio
## (`pausar_tatica`, `retomar`, `definir_velocidade`).

## O jogo entrou em pausa tática vindo do jogo rodando: a tela fecha o que dá ordem.
signal pausou_tatica

const TEXTO_DA_MARCA := "Pausa tática: olhe o mapa, sem dar ordens"
const MARGEM_DE_BAIXO := 96
const TAMANHO_DO_TEXTO := 32
const FUNDO := Color(0.08, 0.08, 0.09, 0.9)

var marca: PanelContainer

var _partida: Partida
var _acoes: BarraDeAcoes
var _torres: LigacaoDasTorres
var _pausa_anterior := Relogio.Pausa.NENHUMA


## Cria a marca como filha da `tela`, que é a dona dos nomes únicos. A marca fica na margem de
## baixo, que o mapa e os painéis não usam: assim nunca cobre o mapa nem os sinalizadores.
func _init(partida: Partida, acoes: BarraDeAcoes, torres: LigacaoDasTorres, tela: Control) -> void:
	_partida = partida
	_acoes = acoes
	_torres = torres
	marca = PanelContainer.new()
	marca.name = "MarcaDePausa"
	marca.unique_name_in_owner = true
	marca.visible = false
	marca.mouse_filter = Control.MOUSE_FILTER_IGNORE
	marca.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	marca.offset_top = -MARGEM_DE_BAIXO
	marca.offset_bottom = 0
	marca.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var fundo := StyleBoxFlat.new()
	fundo.bg_color = FUNDO
	marca.add_theme_stylebox_override("panel", fundo)
	tela.add_child(marca)
	marca.owner = tela
	var texto := Label.new()
	texto.name = "TextoDaMarca"
	texto.unique_name_in_owner = true
	texto.text = TEXTO_DA_MARCA
	texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	texto.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	texto.add_theme_font_size_override("font_size", TAMANHO_DO_TEXTO)
	marca.add_child(texto)
	texto.owner = tela
	acoes.pausa_pedida.connect(_ao_pedir_a_pausa)
	acoes.velocidade_pedida.connect(_ao_pedir_a_velocidade)


## Chamar a cada quadro e depois de cada pedido: tudo o que aparece vem do relógio.
func atualizar() -> void:
	var relogio := _partida.relogio
	var tatica := relogio.pausa == Relogio.Pausa.TATICA
	marca.visible = tatica
	_acoes.definir_textos("Continuar" if tatica else "Pausa", "%dx" % relogio.velocidade)
	_acoes.desligar_as_ordens(not relogio.aceita_comandos())
	_torres.so_olhar = not relogio.aceita_comandos()
	var entrou := tatica and _pausa_anterior == Relogio.Pausa.NENHUMA
	_pausa_anterior = relogio.pausa
	if entrou:
		pausou_tatica.emit()


## O mesmo botão pausa e continua. Só vale com a partida em curso e sem o menu por cima.
func _ao_pedir_a_pausa() -> void:
	if _partida.estado != Partida.Estado.EM_CURSO:
		return
	var relogio := _partida.relogio
	if relogio.pausa == Relogio.Pausa.NENHUMA:
		relogio.pausar_tatica()
	elif relogio.pausa == Relogio.Pausa.TATICA:
		relogio.retomar()
	atualizar()


func _ao_pedir_a_velocidade() -> void:
	var relogio := _partida.relogio
	relogio.definir_velocidade(1 if relogio.velocidade == 2 else 2)
	atualizar()
