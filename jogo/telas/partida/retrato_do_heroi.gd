class_name RetratoDoHeroi
extends Control
## O retrato do herói no HUD (#277, provisório): o rosto, recortado da folha dele, num círculo no canto
## inferior esquerdo (pedido do John em 16/12/2026), na base à esquerda do castelo (pedido do John em 21/12/2026:
## maior e mais abaixo; a faixa da seleção começa à direita dele, `LARGURA_DA_COLUNA`), com a barra de vida
## e o Favor embaixo, numa coluna estreita na grama à esquerda do castelo. Tocar no retrato seleciona o herói. Caído, o retrato
## fica cinza com a contagem da espera; acabada a espera, o retrato mostra "Reviver · 150" (em vermelho
## sem o Favor) e o toque nele revive. Só mostra e repassa: quem revive é `Partida.reviver_heroi`.

## O toque no retrato com o herói em campo (a tela seleciona a tropa dele).
signal heroi_tocado(id_da_tropa: int)

const MARGEM := 20.0
## Acima da margem de baixo, o lugar da faixa da seleção (até duas linhas), que os selos da direita não cobrem.
const ESPACO_DA_FAIXA := 150.0
## Mudou em 21/12/2026, pedido do John ("deve ser maior"): de 116 para 150.
const DIAMETRO := 150.0
## A coluna do retrato e do Favor na esquerda da tela: a faixa da seleção começa depois dela.
const LARGURA_DA_COLUNA := MARGEM + DIAMETRO + MARGEM
const ESPESSURA_DO_ARO := 6.0
const ALTURA_DA_VIDA := 12.0
const FOLGA := 8.0
const TAMANHO_DO_ESTADO := 24
const TAMANHO_DO_FAVOR := 28
const ALTURA_DO_FAVOR := 76.0
const SEGMENTOS := 48
const COR_DO_ARO := Color(0.93, 0.76, 0.32)
const COR_DO_FUNDO := Color(0.12, 0.11, 0.1, 0.85)
const COR_DA_VIDA := Color(0.35, 0.8, 0.3)
const COR_DA_VIDA_BAIXA := Color(0.95, 0.3, 0.25)
const COR_DO_FUNDO_DA_VIDA := Color(0.1, 0.1, 0.1, 0.8)
## O rosto caído: escurecido.
const COR_DE_CAIDO := Color(0.35, 0.35, 0.35)
const COR_SEM_FAVOR := Color(1, 0.35, 0.3)
## O centro do rosto na célula da folha, em fração da altura visível a partir dos pés.
const ALTURA_DO_ROSTO := 0.72
## Mudou em 26/12/2026, pedido do John ("esticada"): cada pixel da folha vira 4 x 4 na tela, exatos e sem
## suavização, com a cabeça e os ombros; antes só o rosto, esticado 5,6 vezes.
const ESCALA_DO_ROSTO := 4.0
const DIRECAO_DO_ROSTO := DirecaoDaArte.SUDESTE

var botao_do_retrato: Button
## O texto sobre o retrato caído: a contagem ("Volta em\n42 s") ou "Reviver\n150".
var estado: Label
var favor: Label
## Quantas vezes os textos foram refeitos (só quando mudam).
var textos_refeitos := 0

var _partida: Partida
var _tem_heroi := false
## A folha do rosto e a região dele nela; nula sem a arte (só o círculo).
var _folha: Texture2D
var _regiao_do_rosto := Rect2()
var _caido := false
var _pode_reviver := false
var _fracao_da_vida := 1.0
var _favor_mostrado := -1
var _segundos_mostrados := -1
var _sem_favor_mostrado := false


## Cria os nós; `dono` é a tela (os nomes únicos valem nela). Sem herói na fase, fica escondido.
func montar(partida: Partida, folhas: FolhasDasUnidades, dono: Node) -> void:
	_partida = partida
	name = "RetratoDoHeroi"
	unique_name_in_owner = true
	owner = dono
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var altura := DIAMETRO + FOLGA + ALTURA_DA_VIDA + FOLGA + ALTURA_DO_FAVOR
	set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	offset_left = MARGEM
	offset_right = MARGEM + DIAMETRO
	# Mudou em 21/12/2026, pedido do John ("mais abaixo na base do lado esquerdo do Castelo"): antes acima do
	# lugar da faixa da seleção, depois na margem de baixo.
	offset_bottom = -PecasDePainel.MARGEM_DE_BAIXO
	offset_top = offset_bottom - altura
	grow_vertical = Control.GROW_DIRECTION_BEGIN
	visible = partida.heroi.ficha() != null
	_tem_heroi = visible
	_achar_o_rosto(folhas)

	botao_do_retrato = Button.new()
	botao_do_retrato.name = "BotaoDoRetrato"
	botao_do_retrato.unique_name_in_owner = true
	botao_do_retrato.flat = true
	botao_do_retrato.focus_mode = Control.FOCUS_NONE
	botao_do_retrato.position = Vector2.ZERO
	botao_do_retrato.size = Vector2(DIAMETRO, DIAMETRO + FOLGA + ALTURA_DA_VIDA)
	add_child(botao_do_retrato)
	botao_do_retrato.owner = dono
	botao_do_retrato.pressed.connect(_ao_tocar_no_retrato)

	estado = _texto("EstadoDoHeroi", Rect2(0, 0, DIAMETRO, DIAMETRO), TAMANHO_DO_ESTADO, dono)
	favor = _texto("FavorDoHeroi", Rect2(-MARGEM, DIAMETRO + FOLGA * 2 + ALTURA_DA_VIDA, DIAMETRO + MARGEM * 2,
			ALTURA_DO_FAVOR), TAMANHO_DO_FAVOR, dono)
	favor.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	atualizar()


## Com um painel de baixo aberto o retrato sai, como a faixa da seleção: o painel não o cobre pela metade.
func mostrar(com_painel_aberto: bool) -> void:
	var deve := _tem_heroi and not com_painel_aberto
	if visible != deve:
		visible = deve


## Chamar a cada quadro.
func atualizar() -> void:
	if not visible:
		return
	var heroi := _partida.heroi
	var tropa := heroi.tropa()
	var caido := heroi.estado == Heroi.Estado.CAIDO
	var fracao := 0.0
	if tropa != null and not tropa.unidades.is_empty():
		var unidade := tropa.unidades[0]
		fracao = clampf(unidade.vida / unidade.ficha.vida, 0.0, 1.0)
	var passos := heroi.passos_para_reviver()
	var pode := caido and passos == 0
	if caido != _caido or pode != _pode_reviver or not is_equal_approx(fracao, _fracao_da_vida):
		_caido = caido
		_pode_reviver = pode
		_fracao_da_vida = fracao
		queue_redraw()
	_mostrar_o_favor(_partida.economia.favor)
	var segundos := ceili(passos * Relogio.DURACAO_DO_PASSO) if caido else -1
	var sem_favor := pode and _partida.recusa_de_reviver_heroi() == Recusa.SEM_FAVOR
	if segundos != _segundos_mostrados or sem_favor != _sem_favor_mostrado:
		_segundos_mostrados = segundos
		_sem_favor_mostrado = sem_favor
		textos_refeitos += 1
		if not caido:
			estado.text = ""
		elif pode:
			estado.text = "Reviver\n%d" % _partida.fase.favor_para_reviver
		else:
			estado.text = "Volta em\n%d s" % segundos
		estado.add_theme_color_override("font_color", COR_SEM_FAVOR if sem_favor else Color.WHITE)


## O círculo, o rosto, o aro e a barra de vida.
func _draw() -> void:
	var centro := Vector2(DIAMETRO, DIAMETRO) / 2.0
	var raio := DIAMETRO / 2.0
	draw_circle(centro, raio, COR_DO_FUNDO)
	var cor := COR_DE_CAIDO if _caido else Color.WHITE
	if _folha != null:
		var pontos := PackedVector2Array()
		var uvs := PackedVector2Array()
		var tamanho := _folha.get_size()
		var meio := _regiao_do_rosto.get_center()
		var raio_na_folha := _regiao_do_rosto.size.x / 2.0
		for i in SEGMENTOS:
			var direcao := Vector2.from_angle(TAU * i / SEGMENTOS)
			pontos.append(centro + direcao * _diametro_do_rosto() / 2.0)
			uvs.append((meio + direcao * raio_na_folha) / tamanho)
		draw_colored_polygon(pontos, cor, uvs, _folha)
	var aro := COR_DO_ARO if not _caido or _pode_reviver else COR_DE_CAIDO
	draw_arc(centro, raio - ESPESSURA_DO_ARO / 2.0, 0.0, TAU, SEGMENTOS, aro, ESPESSURA_DO_ARO, true)
	var barra := Rect2(0, DIAMETRO + FOLGA, DIAMETRO, ALTURA_DA_VIDA)
	draw_rect(barra, COR_DO_FUNDO_DA_VIDA)
	if _fracao_da_vida > 0.0:
		var cheia := COR_DA_VIDA if _fracao_da_vida > 0.3 else COR_DA_VIDA_BAIXA
		draw_rect(Rect2(barra.position, Vector2(barra.size.x * _fracao_da_vida, barra.size.y)), cheia)


## A cor e a vida desenhadas agora (para os testes).
func caido_no_desenho() -> bool:
	return _caido


func fracao_da_vida_no_desenho() -> float:
	return _fracao_da_vida


func tem_rosto() -> bool:
	return _folha != null


## Quantos pixels da tela cada pixel da folha ocupa no rosto (0 sem a arte).
func escala_do_rosto() -> float:
	return _diametro_do_rosto() / _regiao_do_rosto.size.x if _folha != null else 0.0


static func _diametro_do_rosto() -> float:
	return DIAMETRO - ESPESSURA_DO_ARO


func _mostrar_o_favor(valor: int) -> void:
	if valor == _favor_mostrado:
		return
	_favor_mostrado = valor
	textos_refeitos += 1
	favor.text = "Favor\n%d" % valor


## Em campo, seleciona; caído, tenta reviver (recusado na espera, sem o Favor ou na pausa).
func _ao_tocar_no_retrato() -> void:
	var tropa := _partida.heroi.tropa()
	if tropa != null:
		heroi_tocado.emit(tropa.id)
		return
	_partida.reviver_heroi()
	atualizar()


## O rosto: um círculo na figura parada, quase de frente, da folha do herói.
func _achar_o_rosto(folhas: FolhasDasUnidades) -> void:
	var ficha := _partida.heroi.ficha()
	if ficha == null or folhas == null:
		return
	var arte := folhas.arte_do_jogador(ficha)
	if arte == null or not arte.valida():
		return
	var estado := AnimacaoDaUnidade.Estado.PARADO
	_folha = arte.textura(estado, DIRECAO_DO_ROSTO)
	if _folha == null:
		return
	var celula := arte.regiao(estado, DIRECAO_DO_ROSTO, 0)
	# Em pixel inteiro, para nenhum sair cortado.
	var meio := (celula.position + Vector2(arte.pes.x, arte.pes.y - arte.altura_visivel * ALTURA_DO_ROSTO)).round()
	var raio := _diametro_do_rosto() / ESCALA_DO_ROSTO / 2.0
	_regiao_do_rosto = Rect2(meio - Vector2(raio, raio), Vector2(raio, raio) * 2.0)


func _texto(nome: String, onde: Rect2, tamanho: int, dono: Node) -> Label:
	var rotulo := Label.new()
	rotulo.name = nome
	rotulo.unique_name_in_owner = true
	rotulo.add_theme_font_size_override("font_size", tamanho)
	rotulo.add_theme_color_override("font_outline_color", ContornoEscuro.COR)
	rotulo.add_theme_constant_override("outline_size", 8)
	rotulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rotulo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	rotulo.position = onde.position
	rotulo.size = onde.size
	rotulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(rotulo)
	rotulo.owner = dono
	return rotulo
