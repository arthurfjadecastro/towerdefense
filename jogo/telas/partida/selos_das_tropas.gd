class_name SelosDasTropas
extends Control
## Os selos das tropas no HUD (pedido do John em 20/12/2026, desenho aprovado no chat): a área de evolução do
## canto inferior direito. Acima do selo da era (`SeloDaEra`), um medalhão menor por tropa que pode evoluir
## agora, isto é, a era permite e o Ouro paga: o rosto da tropa, a seta dourada e o preço. Um toque evolui na
## hora, sem a janela da carta do painel do castelo (o John escolheu o toque único, fora do GDD §7.7, que
## pede a janela; a carta continua com ela). Sem a era, sem Ouro ou no nível máximo, o selo daquela tropa
## sai e os outros descem; sem o selo da era, as tropas descem para o lugar dele; com um painel de baixo
## aberto, saem todos. Só mostra e repassa: quem evolui é `Partida.evoluir_tropa`.

const DIAMETRO := 96.0
const ESPESSURA_DO_ARO := 5.0
const FOLGA := 4.0
const ALTURA_DO_CUSTO := 36.0
const TAMANHO_DO_CUSTO := 24
## Entre um selo e o de baixo.
const ESPACO := 10.0
const ALTURA_DO_SELO := DIAMETRO + FOLGA + ALTURA_DO_CUSTO
## O rosto dentro do medalhão (a arte é quadrada).
const LADO_DO_ROSTO := 80.0
const SEGMENTOS := 40
## O selo da era, embaixo de todos.
const ALTURA_DO_SELO_DA_ERA := SeloDaEra.DIAMETRO + SeloDaEra.FOLGA + SeloDaEra.ALTURA_DO_CUSTO

var _partida: Partida
var _fichas: Array[FichaUnidade] = []
var _selo_da_era: SeloDaEra
var _selos: Array[Medalhao] = []
var _custos: Array[Label] = []
var _visiveis: Array[int] = []
var _visto: Array = []


## Cria os nós; `dono` é a tela (os nomes únicos valem nela). `fichas` são as cartas de tropa, na ordem do
## painel do castelo; `selo_da_era` diz onde os selos começam.
func montar(partida: Partida, fichas: Array[FichaUnidade], selo_da_era: SeloDaEra, dono: Node) -> void:
	_partida = partida
	_fichas = fichas
	_selo_da_era = selo_da_era
	name = "SelosDasTropas"
	unique_name_in_owner = true
	owner = dono
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	offset_right = -SeloDaEra.MARGEM
	offset_left = -SeloDaEra.MARGEM - SeloDaEra.DIAMETRO
	offset_bottom = -(PecasDePainel.MARGEM_DE_BAIXO + RetratoDoHeroi.ESPACO_DA_FAIXA)
	offset_top = offset_bottom - (ALTURA_DO_SELO_DA_ERA + ESPACO + fichas.size() * (ALTURA_DO_SELO + ESPACO))
	grow_horizontal = Control.GROW_DIRECTION_BEGIN
	grow_vertical = Control.GROW_DIRECTION_BEGIN
	for i in fichas.size():
		var selo := Medalhao.new()
		selo.name = "SeloDaTropa%d" % i
		selo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		selo.size = Vector2(DIAMETRO, ALTURA_DO_SELO)
		selo.rosto = PainelDoCastelo._arte(PainelDoCastelo.RETRATOS.get(fichas[i].linha, ""))
		selo.visible = false
		add_child(selo)
		selo.owner = dono
		var botao := Button.new()
		botao.name = "BotaoDoSeloDaTropa%d" % i
		botao.unique_name_in_owner = true
		botao.flat = true
		botao.focus_mode = Control.FOCUS_NONE
		botao.size = selo.size
		botao.pressed.connect(_ao_tocar.bind(i))
		selo.add_child(botao)
		botao.owner = dono
		var custo := PecasDePainel.rotulo("CustoDoSeloDaTropa%d" % i, TAMANHO_DO_CUSTO, selo, dono)
		custo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		custo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		custo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		custo.position = Vector2(0, DIAMETRO + FOLGA)
		custo.size = Vector2(DIAMETRO, ALTURA_DO_CUSTO)
		custo.add_theme_color_override("font_color", SeloDaEra.COR_DO_CUSTO)
		var fundo := StyleBoxFlat.new()
		fundo.set_corner_radius_all(10)
		fundo.set_border_width_all(2)
		fundo.bg_color = SeloDaEra.COR_DO_FUNDO_DO_CUSTO
		fundo.border_color = SeloDaEra.COR_DO_ARO
		custo.add_theme_stylebox_override("normal", fundo)
		IconeDaMoeda.no_rotulo(custo, IconeDaMoeda.Moeda.OURO, SeloDaEra.LADO_DA_MOEDA)
		_selos.append(selo)
		_custos.append(custo)
	atualizar(false)


## Chamar a cada quadro, depois do selo da era. Com um painel de baixo aberto os selos saem.
func atualizar(com_painel_aberto: bool) -> void:
	if visible == com_painel_aberto:
		visible = not com_painel_aberto
	if com_painel_aberto:
		return
	var visiveis: Array[int] = []
	var custos: Array[int] = []
	for i in _fichas.size():
		if _partida.recusa_de_evoluir_tropa(_fichas[i]) == Recusa.NENHUMA:
			visiveis.append(i)
			custos.append(_partida.custo_da_evolucao(_fichas[i]))
	var com_era := _selo_da_era != null and _selo_da_era.visible
	var visto := [visiveis, custos, com_era]
	if visto == _visto:
		return
	_visto = visto
	_visiveis = visiveis
	# De baixo para cima: o selo da era (quando está), depois as tropas na ordem das cartas.
	var y := size.y - ((ALTURA_DO_SELO_DA_ERA + ESPACO) if com_era else 0.0)
	var x := (size.x - DIAMETRO) / 2.0
	for i in _selos.size():
		var selo := _selos[i]
		var n := visiveis.find(i)
		selo.visible = n >= 0
		if n < 0:
			continue
		y -= ALTURA_DO_SELO
		selo.position = Vector2(x, y)
		y -= ESPACO
		_custos[i].text = str(custos[n])


## Só para os testes: os índices das cartas com selo agora, de baixo para cima.
func visiveis() -> Array[int]:
	return _visiveis.duplicate() if visible else [] as Array[int]


func rosto_no_desenho(indice: int) -> Texture2D:
	return _selos[indice].rosto


## Pede a evolução; recusada (sem Ouro, em pausa, partida encerrada), nada muda.
func _ao_tocar(indice: int) -> void:
	var ficha := _fichas[indice]
	if _partida.recusa_de_evoluir_tropa(ficha) != Recusa.NENHUMA:
		return
	_partida.evoluir_tropa(ficha)
	atualizar(false)


## Um medalhão: o círculo, o rosto da tropa, a seta dourada no alto à direita e o aro dourado.
class Medalhao:
	extends Control

	var rosto: Texture2D

	func _draw() -> void:
		var raio := DIAMETRO / 2.0
		var centro := Vector2(raio, raio)
		draw_circle(centro, raio, SeloDaEra.COR_DO_FUNDO)
		if rosto != null:
			var canto := centro - Vector2(LADO_DO_ROSTO, LADO_DO_ROSTO) / 2.0
			draw_texture_rect(rosto, Rect2(canto, Vector2(LADO_DO_ROSTO, LADO_DO_ROSTO)), false)
		draw_arc(centro, raio - ESPESSURA_DO_ARO / 2.0, 0.0, TAU, SEGMENTOS, SeloDaEra.COR_DO_ARO, ESPESSURA_DO_ARO, true)
		# A seta num círculo escuro, no alto à direita, por cima do aro.
		var meio := Vector2(DIAMETRO - 16.0, 16.0)
		draw_circle(meio, 18.0, SeloDaEra.COR_DA_BORDA_DA_SETA)
		draw_arc(meio, 17.0, 0.0, TAU, 24, SeloDaEra.COR_DO_ARO, 2.0, true)
		var altura := 24.0
		var w := altura * 1.1
		var ponta := meio - Vector2(0, altura / 2.0)
		var seta := PackedVector2Array([
			ponta, ponta + Vector2(w / 2.0, altura * 0.5), ponta + Vector2(w / 5.0, altura * 0.5),
			ponta + Vector2(w / 5.0, altura), ponta + Vector2(-w / 5.0, altura), ponta + Vector2(-w / 5.0, altura * 0.5),
			ponta + Vector2(-w / 2.0, altura * 0.5),
		])
		draw_colored_polygon(seta, SeloDaEra.COR_DA_SETA)
