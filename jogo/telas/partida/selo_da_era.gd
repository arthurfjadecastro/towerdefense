class_name SeloDaEra
extends Control
## O selo da era no HUD (pedido do John em 20/12/2026, desenho aprovado): um medalhão no canto inferior
## direito, espelho do retrato do herói (`RetratoDoHeroi`), com o castelo da próxima era, a seta dourada
## subindo, o número da era no canto e o custo embaixo. Um toque evolui a era sem abrir o castelo. Sem
## Ouro, o aro e o custo ficam vermelhos, o cadeado entra no lugar da seta e o toque não faz nada (como o
## resto da recusa: pausa, partida encerrada). Faltando abates para a era (pedido do
## John em 27/12/2026), o custo vira a contagem ("72/100"), o aro enche com ela e fica o cadeado. Na obra, o aro enche e o custo vira a contagem. Na era
## máxima, numa fase sem eras e com um painel de baixo aberto, sai da tela. Só mostra e repassa: quem
## evolui é `Partida.evoluir_era`.

const MARGEM := 20.0
const DIAMETRO := 116.0
const ESPESSURA_DO_ARO := 6.0
const FOLGA := 6.0
const ALTURA_DO_CUSTO := 44.0
const TAMANHO_DO_CUSTO := 28
## A contagem dos abates ("278/300") é mais larga que o preço.
const TAMANHO_DA_CONTAGEM := 24
## A moeda à esquerda do preço; some durante a obra, quando o rótulo mostra os segundos.
const LADO_DA_MOEDA := 24.0
const TAMANHO_DO_NUMERO := 24
const DIAMETRO_DO_NUMERO := 44.0
const SEGMENTOS := 48
## O castelo dentro do medalhão: a arte inteira cabe nesta largura, embaixo da seta.
const LARGURA_DO_CASTELO := 96.0
const COR_DO_FUNDO := Color(0.18, 0.14, 0.11, 0.92)
const COR_DO_ARO := Color(0.96, 0.77, 0.26)
const COR_SEM_OURO := Color(0.75, 0.22, 0.17)
## Outra recusa (pausa, partida encerrada): o aro apagado.
const COR_APAGADA := Color(0.42, 0.35, 0.25)
const COR_DA_OBRA_VAZIA := Color(0.29, 0.24, 0.17)
const COR_DA_SETA := Color(0.96, 0.77, 0.26)
const COR_DA_BORDA_DA_SETA := Color(0.48, 0.33, 0.08)
const COR_DO_CUSTO := Color(1.0, 0.88, 0.54)
const COR_DO_FUNDO_DO_CUSTO := Color(0.35, 0.27, 0.06, 0.95)
const COR_DO_CUSTO_SEM_OURO := Color(1.0, 0.54, 0.47)
const COR_DO_FUNDO_DO_CUSTO_SEM_OURO := Color(0.29, 0.09, 0.07, 0.95)
const NUMERAIS := ["I", "II", "III", "IV", "V"]
const ARTE_DO_CADEADO := "res://arte/painel/icone_cadeado.png"

## A arte fechada do castelo de cada era, na ordem das eras (vazia ou nula: o medalhão só com a seta).
var artes_das_eras: Array[Texture2D] = []
var botao: Button
var custo: Label
var numero: Label

var _partida: Partida
var _cadeado: Texture2D
var _fundo_do_custo: StyleBoxFlat
var _moeda: TextureRect
var _margem_com_moeda := 0.0
var _fundo_do_numero: StyleBoxFlat
## O que o desenho mostra agora (para só refazer quando muda).
var _aro := COR_DO_ARO
var _arte: Texture2D
var _com_seta := true
var _fracao := -1.0
## A barra de abates da próxima era, de 0 a 1 (1: cheia, ou a era não pede).
var _abates := 1.0
var _visto: Array = []


## Cria os nós; `dono` é a tela (os nomes únicos valem nela).
func montar(partida: Partida, dono: Node) -> void:
	_partida = partida
	name = "SeloDaEra"
	unique_name_in_owner = true
	owner = dono
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cadeado = load(ARTE_DO_CADEADO)
	set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	offset_right = -MARGEM
	offset_left = -MARGEM - DIAMETRO
	offset_bottom = -(PecasDePainel.MARGEM_DE_BAIXO + RetratoDoHeroi.ESPACO_DA_FAIXA)
	offset_top = offset_bottom - (DIAMETRO + FOLGA + ALTURA_DO_CUSTO)
	grow_horizontal = Control.GROW_DIRECTION_BEGIN
	grow_vertical = Control.GROW_DIRECTION_BEGIN

	botao = Button.new()
	botao.name = "BotaoDoSelo"
	botao.unique_name_in_owner = true
	botao.flat = true
	botao.focus_mode = Control.FOCUS_NONE
	botao.position = Vector2.ZERO
	botao.size = Vector2(DIAMETRO, DIAMETRO + FOLGA + ALTURA_DO_CUSTO)
	add_child(botao)
	botao.owner = dono
	botao.pressed.connect(_ao_tocar)

	custo = PecasDePainel.rotulo("CustoDoSelo", TAMANHO_DO_CUSTO, self, dono)
	custo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	custo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	custo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	custo.position = Vector2(0, DIAMETRO + FOLGA)
	custo.size = Vector2(DIAMETRO, ALTURA_DO_CUSTO)
	_fundo_do_custo = StyleBoxFlat.new()
	_fundo_do_custo.set_corner_radius_all(12)
	_fundo_do_custo.set_border_width_all(2)
	custo.add_theme_stylebox_override("normal", _fundo_do_custo)
	_moeda = IconeDaMoeda.no_rotulo(custo, IconeDaMoeda.Moeda.OURO, LADO_DA_MOEDA)
	_margem_com_moeda = _fundo_do_custo.content_margin_left

	numero = PecasDePainel.rotulo("NumeroDoSelo", TAMANHO_DO_NUMERO, self, dono)
	numero.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	numero.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	numero.mouse_filter = Control.MOUSE_FILTER_IGNORE
	numero.position = Vector2(-DIAMETRO_DO_NUMERO / 4.0, -DIAMETRO_DO_NUMERO / 4.0)
	numero.size = Vector2(DIAMETRO_DO_NUMERO, DIAMETRO_DO_NUMERO)
	numero.add_theme_color_override("font_color", COR_DO_CUSTO)
	_fundo_do_numero = StyleBoxFlat.new()
	_fundo_do_numero.bg_color = COR_DA_BORDA_DA_SETA
	_fundo_do_numero.border_color = COR_DO_ARO
	_fundo_do_numero.set_border_width_all(2)
	_fundo_do_numero.set_corner_radius_all(int(DIAMETRO_DO_NUMERO / 2.0))
	numero.add_theme_stylebox_override("normal", _fundo_do_numero)
	atualizar(false)


## Chamar a cada quadro. Com um painel de baixo aberto o selo sai, como o retrato do herói.
func atualizar(com_painel_aberto: bool) -> void:
	var eras := _partida.fase.eras
	var castelo := _partida.castelo
	var em_obra := castelo.era_em_obra
	var proxima := em_obra if em_obra != 0 else castelo.era + 1
	var deve := not com_painel_aberto and not eras.is_empty() and proxima <= eras.size()
	if visible != deve:
		visible = deve
	if not deve:
		return
	var recusa := _partida.recusa_de_evoluir_era()
	var segundos := ceili(castelo.passos_da_obra / float(Relogio.PASSOS_POR_SEGUNDO))
	var falta := castelo.abates_que_faltam() if em_obra == 0 else 0
	var visto := [falta, proxima, em_obra, recusa, segundos, castelo.passos_da_obra, artes_das_eras.size()]
	if visto == _visto:
		return
	_visto = visto
	var sem_ouro := em_obra == 0 and recusa == Recusa.SEM_OURO
	numero.text = NUMERAIS[proxima - 1] if proxima <= NUMERAIS.size() else str(proxima)
	if em_obra != 0:
		custo.text = "%d s" % segundos
		_mostrar_a_moeda(false)
		var total := Relogio.passos_de(eras[em_obra - 1].segundos_da_obra)
		_fracao = 1.0 - castelo.passos_da_obra / float(maxi(total, 1))
	elif falta > 0:
		var meta := eras[proxima - 1].abates_para_evoluir
		custo.text = "%d/%d" % [meta - falta, meta]
		_mostrar_a_moeda(false)
		_fracao = -1.0
	else:
		custo.text = str(eras[proxima - 1].custo_ouro)
		_mostrar_a_moeda(true)
		_fracao = -1.0
	custo.add_theme_color_override("font_color", COR_DO_CUSTO_SEM_OURO if sem_ouro else COR_DO_CUSTO)
	_fundo_do_custo.bg_color = COR_DO_FUNDO_DO_CUSTO_SEM_OURO if sem_ouro else COR_DO_FUNDO_DO_CUSTO
	_fundo_do_custo.border_color = COR_SEM_OURO if sem_ouro else COR_DO_ARO
	if sem_ouro:
		_aro = COR_SEM_OURO
	elif recusa == Recusa.NENHUMA or em_obra != 0:
		_aro = COR_DO_ARO
	else:
		_aro = COR_APAGADA
	_abates = castelo.fracao_dos_abates() if em_obra == 0 else 1.0
	custo.add_theme_font_size_override("font_size", TAMANHO_DA_CONTAGEM if falta > 0 else TAMANHO_DO_CUSTO)
	_com_seta = not sem_ouro and falta == 0 and em_obra == 0
	_arte = artes_das_eras[proxima - 1] if proxima <= artes_das_eras.size() else null
	queue_redraw()


## O círculo, o castelo da próxima era, a seta (ou o cadeado) e o aro (na obra, enchendo).
func _draw() -> void:
	var centro := Vector2(DIAMETRO, DIAMETRO) / 2.0
	var raio := DIAMETRO / 2.0
	draw_circle(centro, raio, COR_DO_FUNDO)
	if _arte != null:
		var tamanho := _arte.get_size()
		var altura := LARGURA_DO_CASTELO * tamanho.y / tamanho.x
		var cor := Color(0.45, 0.45, 0.45) if not _com_seta and _fracao < 0.0 else Color.WHITE
		draw_texture_rect(_arte, Rect2(Vector2(centro.x - LARGURA_DO_CASTELO / 2.0, DIAMETRO * 0.52), Vector2(LARGURA_DO_CASTELO, altura)), false, cor)
	if _com_seta:
		_desenhar_a_seta(Vector2(centro.x, DIAMETRO * 0.14), DIAMETRO * 0.36)
	elif _fracao < 0.0 and _cadeado != null:
		var lado := DIAMETRO * 0.3
		draw_texture_rect(_cadeado, Rect2(Vector2(centro.x - lado / 2.0, DIAMETRO * 0.16), Vector2(lado, lado)), false)
	var meio_do_aro := raio - ESPESSURA_DO_ARO / 2.0
	if _fracao >= 0.0:
		draw_arc(centro, meio_do_aro, 0.0, TAU, SEGMENTOS, COR_DA_OBRA_VAZIA, ESPESSURA_DO_ARO, true)
		if _fracao > 0.0:
			draw_arc(centro, meio_do_aro, -PI / 2.0, -PI / 2.0 + TAU * _fracao, SEGMENTOS, _aro, ESPESSURA_DO_ARO, true)
	elif _abates < 1.0:
		draw_arc(centro, meio_do_aro, 0.0, TAU, SEGMENTOS, COR_DA_OBRA_VAZIA, ESPESSURA_DO_ARO, true)
		if _abates > 0.0:
			draw_arc(centro, meio_do_aro, -PI / 2.0, -PI / 2.0 + TAU * _abates, SEGMENTOS, COR_DO_ARO, ESPESSURA_DO_ARO, true)
	else:
		draw_arc(centro, meio_do_aro, 0.0, TAU, SEGMENTOS, _aro, ESPESSURA_DO_ARO, true)


func _desenhar_a_seta(ponta: Vector2, altura: float) -> void:
	var w := altura * 1.1
	var seta := PackedVector2Array([
		ponta, ponta + Vector2(w / 2.0, altura * 0.5), ponta + Vector2(w / 5.0, altura * 0.5),
		ponta + Vector2(w / 5.0, altura), ponta + Vector2(-w / 5.0, altura), ponta + Vector2(-w / 5.0, altura * 0.5),
		ponta + Vector2(-w / 2.0, altura * 0.5),
	])
	draw_colored_polygon(seta, COR_DA_SETA)
	var contorno := seta.duplicate()
	contorno.append(ponta)
	draw_polyline(contorno, COR_DA_BORDA_DA_SETA, 2.0, true)


## Só para os testes: o que o desenho mostra agora.
func cor_do_aro() -> Color:
	return _aro


func seta_no_desenho() -> bool:
	return _com_seta


func arte_no_desenho() -> Texture2D:
	return _arte


func fracao_dos_abates() -> float:
	return _abates


## A parte da obra já feita (0 a 1); -1 sem obra.
func fracao_da_obra() -> float:
	return _fracao


## Pede a evolução; recusada (sem Ouro, na obra, em pausa), nada muda.
func _ao_tocar() -> void:
	if _partida.recusa_de_evoluir_era() != Recusa.NENHUMA:
		return
	_partida.evoluir_era()
	atualizar(false)


func _mostrar_a_moeda(com_moeda: bool) -> void:
	if _moeda.visible == com_moeda:
		return
	_moeda.visible = com_moeda
	_fundo_do_custo.content_margin_left = _margem_com_moeda if com_moeda else -1.0
