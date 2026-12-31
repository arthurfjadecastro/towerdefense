class_name BarrasDeVida
extends Control
## Uma barra pequena acima de cada unidade e de cada inimigo ferido (vida abaixo da cheia), num
## desenho só: um `Control` em tela cheia com um único `_draw`, sem nó por barra (GDD §3.4 e §13).
## Quem está com a vida cheia não tem barra, para não poluir. Não pega toque.
##
## Nada é refeito sem necessidade: `atualizar` monta as barras em listas reaproveitadas e só pede
## redesenho quando alguma mudou (posição, fração ou quantidade).

## Medidas na base de 1080 de largura; crescem e encolhem com a largura da tela.
const LARGURA := 44.0
const ALTURA := 8.0
## O centro da barra fica esta folga acima do topo da caixa da unidade na tela: com a arte (#197) a
## cabeça do sprite passa do topo da caixa, e a barra fica acima dela.
const FOLGA_ACIMA := 32.0
const LARGURA_BASE_DA_TELA := 1080.0
const COR_DO_FUNDO := Color(0, 0, 0, 0.6)
const COR_DO_JOGADOR := Color(0.3, 0.85, 0.35)
const COR_DO_INIMIGO := Color(0.9, 0.3, 0.25)
## Um contorno escuro em volta da barra inteira, por fora (#255): o verde e o vermelho somem sobre a grama,
## a terra e a água do mapa pintado; o contorno aparece sobre os três. Largura na base de 1080.
const COR_DO_CONTORNO := ContornoEscuro.COR
const LARGURA_DO_CONTORNO := 2.0
## O `xN` dos atacantes da mesma unidade (3 ou mais), acima da borda de trás do grupo: do lado
## oposto ao da unidade atacada, para não cobrir a barra dela nem o número da tropa.
const TAMANHO_DO_CONTADOR := 30
const COR_DO_CONTADOR := Color(1, 0.55, 0.5)
const COR_DO_CONTORNO_DO_CONTADOR := Color(0.25, 0.05, 0.05)
const CONTORNO_DO_CONTADOR := 6
## De 1,2 u acima do chão, na borda de trás do grupo, até o centro do texto, na base de 1080. Com
## isto o texto fica acima do penacho do hoplita (49 px de arte), a peça mais alta a pé.
const FOLGA_DO_CONTADOR := 46.0
## O contador não cobre o número de uma tropa: se as duas caixas se cruzam na tela, ele sobe, na mesma
## vertical, até ficar esta folga (base de 1080) acima do número.
const FOLGA_SOBRE_O_NUMERO := 4.0
const LARGURA_DO_CONTADOR := 200.0

## Quantas vezes o desenho foi pedido e quantas vezes ele rodou (os testes conferem).
var pedidos_de_redesenho := 0
var desenhos := 0

var _centros := PackedVector2Array()
var _fracoes := PackedFloat32Array()
var _do_jogador := PackedByteArray()
var _novos_centros := PackedVector2Array()
var _novas_fracoes := PackedFloat32Array()
var _novos_do_jogador := PackedByteArray()
var _centros_dos_contadores := PackedVector2Array()
var _quantos_dos_contadores := PackedInt32Array()
var _novos_centros_dos_contadores := PackedVector2Array()
var _novos_quantos_dos_contadores := PackedInt32Array()


func _init() -> void:
	name = "BarrasDeVida"
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Refaz a lista das barras com o que está ferido agora. A posição é a da peça na tela: o topo dela
## (altura do desenho) projetado pela câmera. Com o `desenho` dos inimigos, a barra segue a peça
## desenhada (que pode estar espalhada em volta do ponto real); sem ele, o ponto real.
func atualizar(unidades: Array[Unidade], inimigos: Array[Inimigo], vista: VistaDoMapa, mapa: Mapa,
		desenho: DesenhoDeInimigos = null, desenho_de_tropas: DesenhoDeTropas = null) -> void:
	_novos_centros.clear()
	_novas_fracoes.clear()
	_novos_do_jogador.clear()
	var escala := _escala()
	for unidade in unidades:
		if unidade.vida < unidade.ficha.vida:
			var altura: float = (DesenhoDeTropas.TAMANHOS[unidade.ficha.linha] as Vector3).y
			_acrescentar(vista.camera.unproject_position(Vector3(unidade.pos.x, altura, unidade.pos.y)),
					unidade.vida / unidade.ficha.vida, true, escala)
	for inimigo in inimigos:
		if inimigo.vida < inimigo.vida_maxima:
			var ponto := mapa.ponto_do(inimigo)
			if desenho != null:
				var desenhado := desenho.ponto_desenhado(inimigo.id)
				if desenhado != Vector3.INF:
					ponto = Vector2(desenhado.x, desenhado.z)
			var altura: float = (DesenhoDeInimigos.TAMANHOS[inimigo.ficha.linha] as Vector3).y
			if inimigo.ficha.chefe:
				altura *= DesenhoDeInimigos.ALTURA_DO_CHEFE
			_acrescentar(vista.camera.unproject_position(Vector3(ponto.x, altura, ponto.y)),
					inimigo.vida / inimigo.vida_maxima, false, escala)
	_novos_centros_dos_contadores.clear()
	_novos_quantos_dos_contadores.clear()
	if desenho != null:
		var centros := desenho.centros_dos_grupos()
		var quantos := desenho.quantos_dos_grupos()
		var numeros: Array[Rect2] = []
		if desenho_de_tropas != null and not centros.is_empty():
			numeros = desenho_de_tropas.areas_dos_numeros(vista.camera)
		for i in centros.size():
			# A borda de trás do grupo: o 2º círculo, afastado da câmera, na altura das peças.
			var tras := Vector3(centros[i].x, 1.2, centros[i].y - DesenhoDeInimigos.RAIO_DO_2O_CIRCULO)
			var na_tela := vista.camera.unproject_position(tras)
			var centro := na_tela - Vector2(0, FOLGA_DO_CONTADOR * escala)
			if not numeros.is_empty():
				centro = _acima_dos_numeros(centro, quantos[i], numeros, escala)
			_novos_centros_dos_contadores.append(centro)
			_novos_quantos_dos_contadores.append(quantos[i])
	if (_novos_centros == _centros and _novas_fracoes == _fracoes
			and _novos_do_jogador == _do_jogador
			and _novos_centros_dos_contadores == _centros_dos_contadores
			and _novos_quantos_dos_contadores == _quantos_dos_contadores):
		return
	_centros_dos_contadores = _novos_centros_dos_contadores.duplicate()
	_quantos_dos_contadores = _novos_quantos_dos_contadores.duplicate()
	_centros = _novos_centros.duplicate()
	_fracoes = _novas_fracoes.duplicate()
	_do_jogador = _novos_do_jogador.duplicate()
	pedidos_de_redesenho += 1
	queue_redraw()


## Para os testes: uma entrada por barra, na ordem das unidades e depois dos inimigos.
func barras() -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	for i in _centros.size():
		lista.append({"centro": _centros[i], "fracao": _fracoes[i], "do_jogador": _do_jogador[i] == 1})
	return lista


## O retângulo, na tela, do texto do contador `indice`.
func area_do_contador(indice: int) -> Rect2:
	var tamanho := _tamanho_do_contador(_quantos_dos_contadores[indice], _escala())
	return Rect2(_centros_dos_contadores[indice] - tamanho / 2.0, tamanho)


## Para os testes: o centro e o texto de cada contador.
func contadores() -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	for i in _centros_dos_contadores.size():
		lista.append({"centro": _centros_dos_contadores[i], "texto": "x%d" % _quantos_dos_contadores[i]})
	return lista


func _draw() -> void:
	desenhos += 1
	var escala := _escala()
	var tamanho := Vector2(LARGURA, ALTURA) * escala
	var contorno := LARGURA_DO_CONTORNO * escala
	for i in _centros.size():
		var canto := _centros[i] - tamanho / 2.0
		# O traço do retângulo sem preenchimento fica centrado na borda: crescer meio traço o deixa por fora.
		draw_rect(Rect2(canto, tamanho).grow(contorno / 2.0), COR_DO_CONTORNO, false, contorno)
		draw_rect(Rect2(canto, tamanho), COR_DO_FUNDO)
		var cor := COR_DO_JOGADOR if _do_jogador[i] == 1 else COR_DO_INIMIGO
		draw_rect(Rect2(canto, Vector2(tamanho.x * _fracoes[i], tamanho.y)), cor)
	var fonte := get_theme_default_font()
	var tamanho_da_fonte := roundi(TAMANHO_DO_CONTADOR * escala)
	var largura := LARGURA_DO_CONTADOR * escala
	for i in _centros_dos_contadores.size():
		var texto := "x%d" % _quantos_dos_contadores[i]
		var linha_de_base := _centros_dos_contadores[i] + Vector2(-largura / 2.0,
				(fonte.get_ascent(tamanho_da_fonte) - fonte.get_descent(tamanho_da_fonte)) / 2.0)
		draw_string_outline(fonte, linha_de_base, texto, HORIZONTAL_ALIGNMENT_CENTER, largura, tamanho_da_fonte,
				roundi(CONTORNO_DO_CONTADOR * escala), COR_DO_CONTORNO_DO_CONTADOR)
		draw_string(fonte, linha_de_base, texto, HORIZONTAL_ALIGNMENT_CENTER, largura, tamanho_da_fonte, COR_DO_CONTADOR)


func _acrescentar(topo_na_tela: Vector2, fracao: float, do_jogador: bool, escala: float) -> void:
	_novos_centros.append(topo_na_tela - Vector2(0, FOLGA_ACIMA * escala))
	_novas_fracoes.append(clampf(fracao, 0.0, 1.0))
	_novos_do_jogador.append(1 if do_jogador else 0)


## O centro do contador depois de subir acima de cada número que ele cobriria. Uma passada por número
## basta: subir só o afasta dos que já ficaram abaixo.
func _acima_dos_numeros(centro: Vector2, quantos: int, numeros: Array[Rect2], escala: float) -> Vector2:
	var tamanho := _tamanho_do_contador(quantos, escala)
	for _vez in numeros.size():
		var subiu := false
		for numero in numeros:
			if Rect2(centro - tamanho / 2.0, tamanho).intersects(numero):
				centro.y = numero.position.y - FOLGA_SOBRE_O_NUMERO * escala - tamanho.y / 2.0
				subiu = true
		if not subiu:
			break
	return centro


func _tamanho_do_contador(quantos: int, escala: float) -> Vector2:
	var fonte := get_theme_default_font()
	var tamanho_da_fonte := roundi(TAMANHO_DO_CONTADOR * escala)
	var largura := fonte.get_string_size("x%d" % quantos, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho_da_fonte).x
	return Vector2(largura, fonte.get_ascent(tamanho_da_fonte) + fonte.get_descent(tamanho_da_fonte))


func _escala() -> float:
	return get_viewport_rect().size.x / LARGURA_BASE_DA_TELA
