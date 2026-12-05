class_name LigacaoDasPausas
extends RefCounted
## Liga as pausas e a velocidade à tela (GDD §3.2 e D6): os botões da barra de ações, a marca da
## pausa tática, o que a pausa deixa fazer e o que ela fecha. Mesmo molde da `LigacaoDoCastelo`:
## a tela só chama `atualizar` a cada quadro; a única coisa que muda na partida é o relógio
## (`pausar_tatica`, `retomar`, `definir_velocidade`).

## O jogo entrou em pausa tática vindo do jogo rodando: a tela fecha o que dá ordem.
signal pausou_tatica
## O jogador confirmou a desistência: a partida acabou em derrota e a tela mostra o resultado.
signal desistiu

const TEXTO_DA_MARCA := "Pausa tática: olhe o mapa, sem dar ordens"
const MARGEM_DE_BAIXO := 96
const TAMANHO_DO_TEXTO := 32
const FUNDO := Color(0.08, 0.08, 0.09, 0.9)

var marca: PanelContainer
var menu: MenuDePausa

var _partida: Partida
var _acoes: BarraDeAcoes
var _torres: LigacaoDasTorres
var _pausa_anterior := Relogio.Pausa.NENHUMA
## A escuta do `visibilitychange` da página (só no export web); guardada para não ser coletada.
var _escuta: JavaScriptObject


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
	menu = MenuDePausa.new()
	tela.add_child(menu)
	menu.montar(tela)
	menu.continuar.connect(_ao_continuar)
	menu.desistir.connect(_ao_desistir)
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


## O botão Menu da barra do topo: pausa pelo menu, que cobre o mapa. Em pausa tática também vale
## (fechar o menu volta para ela, é o relógio que lembra).
func abrir_o_menu() -> void:
	if _partida.estado != Partida.Estado.EM_CURSO or _partida.relogio.pausa == Relogio.Pausa.MENU:
		return
	_partida.relogio.pausar_menu()
	menu.abrir()
	atualizar()


## O aparelho tirou o jogo da frente (outro aplicativo ou, no navegador, outra aba): pausa pelo
## menu. Ao voltar o jogo segue em pausa, o jogador toca em `Continuar`. Com o menu já aberto, nada.
func perdeu_o_foco() -> void:
	abrir_o_menu()


## No navegador o Godot só avisa a perda de foco do canvas; a aba escondida (troca de aba, tela
## apagada) chega pelo evento `visibilitychange` da página. Fora do export web não faz nada.
func ouvir_a_aba_do_navegador() -> void:
	if not OS.has_feature("web") or _escuta != null:
		return
	_escuta = JavaScriptBridge.create_callback(_ao_mudar_a_aba)
	JavaScriptBridge.get_interface("document").addEventListener("visibilitychange", _escuta)


func parar_de_ouvir_a_aba_do_navegador() -> void:
	if _escuta == null:
		return
	JavaScriptBridge.get_interface("document").removeEventListener("visibilitychange", _escuta)
	_escuta = null


## Aba escondida: pausa pelo menu. Ao voltar a ficar visível nada muda: o jogo segue em pausa.
func ao_mudar_a_visibilidade(escondida: bool) -> void:
	if escondida:
		perdeu_o_foco()


func _ao_mudar_a_aba(_argumentos: Array) -> void:
	ao_mudar_a_visibilidade(bool(JavaScriptBridge.get_interface("document").hidden))


func _ao_continuar() -> void:
	_partida.relogio.retomar()
	menu.fechar()
	atualizar()


func _ao_desistir() -> void:
	menu.fechar()
	if _partida.desistir() == Recusa.NENHUMA:
		desistiu.emit()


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
