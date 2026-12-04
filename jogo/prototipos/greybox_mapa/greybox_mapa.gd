class_name PrototipoGreyboxMapa
extends Control
## PROTÓTIPO DESCARTÁVEL · issue #20 · hipótese H-04 (#5).
##
## Pergunta: as 3 rotas da praia cabem na tela em pé sem rolar, e tropas em fileira
## são fáceis de tocar com o dedo?
##
## Três variantes do mapa na mesma tela, trocadas pela barra de baixo, pelas setas do
## teclado ou por `?variante=A|B|C` no link. Sem regra de jogo, sem dado salvo, sem
## acabamento. Este código não vai para o main: veja o LEIAME.md desta pasta.

signal voltar

const SELECOES_POR_TESTE := 10
const VARIANTE_PADRAO := 1  # B, a câmera inclinada da decisão D10 (2,5D)
## Folga somada em volta do bloco da tropa para formar a área de toque, em pixels da tela
## base (1080 de largura). É o número a discutir depois do teste.
const FOLGA_TOQUE := 16.0
const MARGEM_DO_MAPA := 12.0
const LARGURA_ROTA := 3.0
const PASSO_UNIDADE := 0.42
const UNIDADES_POR_FILEIRA := 5
const ALTURA_UNIDADE := 0.55
const ALTURA_CASTELO := 2.0
const TAMANHO_CASTELO := Vector2(7.0, 3.0)
## Chão do mapa no plano x (largura) e z (profundidade; o castelo fica no z positivo).
const CHAO := Rect2(-9.0, -16.0, 18.0, 32.0)
const FAIXA_DO_MAR := 1.5

const COR_FUNDO := Color(0.1, 0.1, 0.11)
const COR_CHAO := Color(0.62, 0.6, 0.55)
const COR_MAR := Color(0.36, 0.44, 0.5)
const COR_ROTA := Color(0.43, 0.41, 0.38)
const COR_CASTELO := Color(0.27, 0.27, 0.31)
const COR_TORRE := Color(0.82, 0.8, 0.7)
const COR_AREA := Color(1.0, 0.95, 0.2, 0.9)

## Cor-base por tipo (GDD §5.4) e raio mostrado ao selecionar (GDD §11.1: corpo a corpo
## cerca de três diâmetros de uma infantaria; arqueiro maior).
const TIPOS := {
	"infantaria": {"cor": Color(0.92, 0.56, 0.14), "raio": 1.1},
	"cavalaria": {"cor": Color(0.82, 0.2, 0.2), "raio": 1.1},
	"arqueiros": {"cor": Color(0.22, 0.62, 0.3), "raio": 2.4},
}
## As 6 tropas da fileira: tipo e quantidade de unidades (2 a 10, GDD §5).
const TROPAS := [
	["infantaria", 10], ["arqueiros", 6],
	["cavalaria", 4], ["infantaria", 2],
	["arqueiros", 10], ["cavalaria", 8],
]
## Lugar de cada tropa em volta do ponto de defesa: duas colunas, três fileiras (GDD §5.4).
const LUGARES := [
	Vector2(-1.3, -1.4), Vector2(1.3, -1.4),
	Vector2(-1.3, 0.0), Vector2(1.3, 0.0),
	Vector2(-1.3, 1.4), Vector2(1.3, 1.4),
]

## Tamanho das tropas na tela. Não há medida fechada no GDD (regras de mapa pendentes,
## §19), então o teste roda nos três e o resultado diz em qual foi.
const TAMANHOS := [
	{"chave": "P", "fator": 0.75},
	{"chave": "M", "fator": 1.0},
	{"chave": "G", "fator": 1.35},
]
const TAMANHO_PADRAO := 1

const VARIANTES := [
	{
		"chave": "A", "nome": "De cima", "ortografica": true, "inclinacao": 90.0,
		"castelo": Vector2(0.0, 13.5), "defesa": Vector2(0.0, 3.0),
		"rotas": [
			[Vector2(-6.0, -14.5), Vector2(-6.0, -3.0), Vector2(-3.5, 6.0), Vector2(-2.5, 11.5)],
			[Vector2(0.0, -14.5), Vector2(0.0, 11.5)],
			[Vector2(6.0, -14.5), Vector2(6.0, -3.0), Vector2(3.5, 6.0), Vector2(2.5, 11.5)],
		],
		"torres": [Vector2(-3.0, -6.0), Vector2(3.0, -6.0), Vector2(-3.2, 8.5), Vector2(3.2, 8.5)],
	},
	{
		"chave": "B", "nome": "Inclinada", "ortografica": false, "inclinacao": 58.0,
		"castelo": Vector2(0.0, 13.5), "defesa": Vector2(0.0, 4.0),
		"rotas": [
			[Vector2(-7.0, -14.5), Vector2(-7.3, -8.0), Vector2(-5.0, -1.0), Vector2(-5.6, 5.0), Vector2(-2.8, 11.5)],
			[Vector2(0.0, -14.5), Vector2(1.5, -9.0), Vector2(-1.5, -2.0), Vector2(0.0, 4.0), Vector2(0.0, 11.5)],
			[Vector2(7.0, -14.5), Vector2(6.0, -9.0), Vector2(7.3, -2.0), Vector2(5.0, 5.0), Vector2(2.8, 11.5)],
		],
		"torres": [Vector2(-3.4, -9.5), Vector2(3.8, -5.0), Vector2(-3.1, -0.5), Vector2(3.0, 8.0)],
	},
	{
		"chave": "C", "nome": "Flancos", "ortografica": false, "inclinacao": 46.0,
		"castelo": Vector2(0.0, 13.5), "defesa": Vector2(0.5, 1.0),
		"rotas": [
			[Vector2(-9.0, -6.0), Vector2(-5.0, -5.0), Vector2(-4.6, 2.0), Vector2(-6.0, 8.0), Vector2(-4.2, 13.0)],
			[Vector2(0.0, -14.5), Vector2(0.0, -8.0), Vector2(1.0, 0.0), Vector2(0.0, 11.5)],
			[Vector2(9.0, -10.0), Vector2(5.5, -9.0), Vector2(5.0, -1.0), Vector2(6.5, 6.0), Vector2(4.2, 13.0)],
		],
		"torres": [Vector2(-2.3, -5.5), Vector2(2.8, -4.5), Vector2(-2.4, 6.0), Vector2(3.4, 5.5)],
	},
]

var variante := VARIANTE_PADRAO
var tamanho := TAMANHO_PADRAO
var em_teste := false
var alvo_atual := -1
var selecionada := -1
var rodada := 0
var erros_tropa_errada := 0
var erros_no_vazio := 0
## Um texto por teste terminado nesta sessão (some ao fechar o jogo).
var resultados: Array[String] = []

var _tropas: Array[Dictionary] = []
var _tempos_ms: Array[int] = []
var _inicio_da_rodada_ms := 0
var _mostrar_areas := false
var _sorteio := RandomNumberGenerator.new()

var _mundo: Node3D
var _mapa: Node3D
var _camera: Camera3D
var _topo: PanelContainer
var _barra: PanelContainer
var _instrucao: Label
var _placar: Label
var _botao_teste: Button
var _nome_variante: Label
var _botao_tamanho: Button
var _painel_resultado: PanelContainer
var _texto_resultado: Label


func _ready() -> void:
	_sorteio.randomize()
	_montar_mundo()
	_montar_hud()
	variante = _variante_do_link()
	_montar_variante()
	get_viewport().size_changed.connect(enquadrar)


# ---------- o que os testes e a tela usam ----------

func mudar_variante(indice: int) -> void:
	variante = posmod(indice, VARIANTES.size())
	_gravar_variante_no_link()
	_montar_variante()


func mudar_tamanho(indice: int) -> void:
	tamanho = posmod(indice, TAMANHOS.size())
	_montar_variante()


## Parte da tela livre para o mapa: entre o painel de cima e a barra de baixo.
func area_do_mapa() -> Rect2:
	var tela := get_viewport_rect().size
	var cima := _topo.get_combined_minimum_size().y
	var baixo := _barra.get_combined_minimum_size().y
	return Rect2(0.0, cima, tela.x, tela.y - cima - baixo)


## Onde caem na tela os cantos do chão, o topo do castelo e todos os pontos das rotas.
func pontos_do_mapa_na_tela() -> PackedVector2Array:
	var pontos := PackedVector2Array()
	for p in _pontos_de_enquadramento():
		pontos.append(_camera.unproject_position(p))
	for rota: Array in VARIANTES[variante]["rotas"]:
		for p: Vector2 in rota:
			pontos.append(_camera.unproject_position(Vector3(p.x, 0.0, p.y)))
	return pontos


func quantidade_de_tropas() -> int:
	return _tropas.size()


## Área de toque da tropa na tela: o bloco das unidades visto pela câmera, mais a folga.
func retangulo_de_toque(indice: int) -> Rect2:
	var tropa := _tropas[indice]
	var centro: Vector3 = tropa["no"].position
	var meia: Vector3 = tropa["meia"]
	var ret := Rect2()
	var primeiro := true
	for x in [-meia.x, meia.x]:
		for y in [0.0, meia.y]:
			for z in [-meia.z, meia.z]:
				var p := _camera.unproject_position(centro + Vector3(x, y, z))
				if primeiro:
					ret = Rect2(p, Vector2.ZERO)
					primeiro = false
				else:
					ret = ret.expand(p)
	return ret.grow(FOLGA_TOQUE)


## Tropa tocada num ponto da tela, ou -1. Em áreas sobrepostas vale a de centro mais perto.
func tropa_em(pos: Vector2) -> int:
	var achada := -1
	var menor := INF
	for i in _tropas.size():
		var ret := retangulo_de_toque(i)
		if ret.has_point(pos):
			var distancia := ret.get_center().distance_squared_to(pos)
			if distancia < menor:
				menor = distancia
				achada = i
	return achada


func iniciar_teste() -> void:
	em_teste = true
	rodada = 0
	erros_tropa_errada = 0
	erros_no_vazio = 0
	_tempos_ms.clear()
	_painel_resultado.hide()
	_selecionar(-1)
	_botao_teste.text = "Recomeçar"
	_placar.text = "Seleção 1 de %d · erros 0" % SELECOES_POR_TESTE
	_proximo_alvo()


## Um toque no mapa. Fora do teste só seleciona; no teste, conta acerto ou erro e avança.
func tocar(pos: Vector2) -> void:
	var tocada := tropa_em(pos)
	_selecionar(tocada)
	if not em_teste:
		_instrucao.text = "Toque livre" if tocada == -1 else _descricao(tocada)
		return
	_tempos_ms.append(Time.get_ticks_msec() - _inicio_da_rodada_ms)
	var ultimo := "certo"
	if tocada == -1:
		erros_no_vazio += 1
		ultimo = "errou (no vazio)"
	elif tocada != alvo_atual:
		erros_tropa_errada += 1
		ultimo = "errou (tropa %d)" % (tocada + 1)
	rodada += 1
	if rodada >= SELECOES_POR_TESTE:
		_terminar_teste()
		return
	_placar.text = "Seleção %d de %d · erros %d · último: %s" % [
		rodada + 1, SELECOES_POR_TESTE, erros(), ultimo]
	_proximo_alvo()


func erros() -> int:
	return erros_tropa_errada + erros_no_vazio


## Coloca a câmera o mais perto possível com o mapa inteiro dentro da área livre.
## Entre posições quase tão próximas (até 4% mais longe), fica a mais centralizada.
func enquadrar() -> void:
	var area := area_do_mapa().grow(-MARGEM_DO_MAPA)
	var candidatas: Array[Vector3] = []  # x = posição z da câmera, y = medida, z = desvio do centro
	var menor := INF
	for passo in range(-24, 25):
		var z := passo * 0.5
		var medida := _menor_medida_que_cabe(z, area)
		if medida == INF:
			continue
		menor = minf(menor, medida)
		candidatas.append(Vector3(z, medida, absf(_centro_vertical_do_mapa() - area.get_center().y)))
	var melhor := Vector3(0.0, 400.0, INF)
	for c in candidatas:
		if c.y <= menor * 1.04 and c.z < melhor.z:
			melhor = c
	_aplicar_camera(melhor.x, melhor.y)
	queue_redraw()


# ---------- entrada ----------

func _gui_input(event: InputEvent) -> void:
	var clique := event as InputEventMouseButton
	if clique != null and clique.pressed and clique.button_index == MOUSE_BUTTON_LEFT:
		tocar(clique.position)
		accept_event()


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_left"):
		mudar_variante(variante - 1)
	elif event.is_action_pressed("ui_right"):
		mudar_variante(variante + 1)


func _draw() -> void:
	if not _mostrar_areas:
		return
	for i in _tropas.size():
		draw_rect(retangulo_de_toque(i), COR_AREA, false, 3.0)


# ---------- teste de toque ----------

func _proximo_alvo() -> void:
	var novo := _sorteio.randi_range(0, _tropas.size() - 1)
	while novo == alvo_atual:
		novo = _sorteio.randi_range(0, _tropas.size() - 1)
	alvo_atual = novo
	_instrucao.text = "Toque na tropa %d · %s" % [alvo_atual + 1, _tropas[alvo_atual]["tipo"]]
	_instrucao.add_theme_color_override("font_color", _tropas[alvo_atual]["cor"].lightened(0.35))
	_inicio_da_rodada_ms = Time.get_ticks_msec()


func _terminar_teste() -> void:
	em_teste = false
	alvo_atual = -1
	var soma := 0
	for t in _tempos_ms:
		soma += t
	var tela := get_viewport_rect().size
	var v: Dictionary = VARIANTES[variante]
	var texto := "Variante %s · %s · tropas %s: %d erros em %d (%d em tropa errada, %d no vazio) · %.1f s por toque · tela %d × %d · folga de toque %d px" % [
		v["chave"], v["nome"], TAMANHOS[tamanho]["chave"],
		erros(), SELECOES_POR_TESTE, erros_tropa_errada, erros_no_vazio,
		soma / 1000.0 / maxi(_tempos_ms.size(), 1), int(tela.x), int(tela.y), int(FOLGA_TOQUE)]
	resultados.append(texto)
	print("[greybox H-04] ", texto)
	_instrucao.remove_theme_color_override("font_color")
	_instrucao.text = "Teste terminado"
	_placar.text = "%d erros em %d" % [erros(), SELECOES_POR_TESTE]
	_botao_teste.text = "Iniciar teste de toque"
	_texto_resultado.text = "Resultados desta sessão (anote na H-04, issue #5):\n\n" + "\n\n".join(resultados)
	_painel_resultado.show()


func _descricao(indice: int) -> String:
	var tropa := _tropas[indice]
	return "Tropa %d · %s · %d unidades" % [indice + 1, tropa["tipo"], tropa["unidades"]]


func _selecionar(indice: int) -> void:
	if selecionada != -1 and selecionada < _tropas.size():
		_tropas[selecionada]["anel"].hide()
	selecionada = indice
	if indice != -1:
		_tropas[indice]["anel"].show()


# ---------- câmera ----------

func _pontos_de_enquadramento() -> Array[Vector3]:
	var pontos: Array[Vector3] = []
	for x in [CHAO.position.x, CHAO.end.x]:
		for z in [CHAO.position.y, CHAO.end.y]:
			pontos.append(Vector3(x, 0.0, z))
	var castelo: Vector2 = VARIANTES[variante]["castelo"]
	for x in [-TAMANHO_CASTELO.x / 2.0, TAMANHO_CASTELO.x / 2.0]:
		for z in [-TAMANHO_CASTELO.y / 2.0, TAMANHO_CASTELO.y / 2.0]:
			pontos.append(Vector3(castelo.x + x, ALTURA_CASTELO, castelo.y + z))
	return pontos


## Menor distância (ou tamanho, na câmera de cima) em que o mapa todo cabe na área.
func _menor_medida_que_cabe(z: float, area: Rect2) -> float:
	var perto := 2.0
	var longe := 400.0
	_aplicar_camera(z, longe)
	if not _mapa_cabe(area):
		return INF
	for _i in 24:
		var meio := (perto + longe) / 2.0
		_aplicar_camera(z, meio)
		if _mapa_cabe(area):
			longe = meio
		else:
			perto = meio
	_aplicar_camera(z, longe)
	return longe


## Meio da altura que o mapa ocupa na tela, com a câmera como está.
func _centro_vertical_do_mapa() -> float:
	var cima := INF
	var baixo := -INF
	for p in _pontos_de_enquadramento():
		var y := _camera.unproject_position(p).y
		cima = minf(cima, y)
		baixo = maxf(baixo, y)
	return (cima + baixo) / 2.0


func _aplicar_camera(z: float, medida: float) -> void:
	var v: Dictionary = VARIANTES[variante]
	_camera.rotation_degrees = Vector3(-float(v["inclinacao"]), 0.0, 0.0)
	if v["ortografica"]:
		_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
		_camera.size = medida
		_camera.position = Vector3(0.0, 60.0, z)
	else:
		_camera.projection = Camera3D.PROJECTION_PERSPECTIVE
		_camera.fov = 30.0
		_camera.position = Vector3(0.0, 0.0, z) + _camera.basis.z * medida


func _mapa_cabe(area: Rect2) -> bool:
	for p in _pontos_de_enquadramento():
		if _camera.is_position_behind(p) or not area.has_point(_camera.unproject_position(p)):
			return false
	return true


# ---------- link (só no navegador) ----------

func _variante_do_link() -> int:
	if not OS.has_feature("web"):
		return VARIANTE_PADRAO
	var chave: Variant = JavaScriptBridge.eval(
			"new URLSearchParams(window.location.search).get('variante') || ''", true)
	for i in VARIANTES.size():
		if str(chave).to_upper() == VARIANTES[i]["chave"]:
			return i
	return VARIANTE_PADRAO


func _gravar_variante_no_link() -> void:
	if not OS.has_feature("web"):
		return
	JavaScriptBridge.eval(
			"(function(){var u=new URL(window.location.href);u.searchParams.set('variante','%s');window.history.replaceState(null,'',u);})()" % VARIANTES[variante]["chave"], true)


# ---------- montagem do mapa ----------

func _montar_mundo() -> void:
	_mundo = Node3D.new()
	add_child(_mundo)
	var ambiente := WorldEnvironment.new()
	ambiente.environment = Environment.new()
	ambiente.environment.background_mode = Environment.BG_COLOR
	ambiente.environment.background_color = COR_FUNDO
	_mundo.add_child(ambiente)
	_camera = Camera3D.new()
	_camera.near = 0.5
	_camera.far = 600.0
	_mundo.add_child(_camera)
	_camera.make_current()


func _montar_variante() -> void:
	em_teste = false
	alvo_atual = -1
	selecionada = -1
	if _mapa != null:
		_mundo.remove_child(_mapa)
		_mapa.queue_free()
	_tropas.clear()
	_mapa = Node3D.new()
	_mundo.add_child(_mapa)
	var v: Dictionary = VARIANTES[variante]

	_caixa(Vector3(CHAO.size.x, 0.02, CHAO.size.y), Vector3(0.0, -0.01, 0.0), COR_CHAO)
	_caixa(Vector3(CHAO.size.x, 0.02, FAIXA_DO_MAR),
			Vector3(0.0, 0.0, CHAO.position.y + FAIXA_DO_MAR / 2.0), COR_MAR)
	var nomes := ["A", "B", "C"]
	var rotas: Array = v["rotas"]
	for r in rotas.size():
		_rota(rotas[r])
		var inicio: Vector2 = rotas[r][0]
		_rotulo(nomes[r], Vector3(inicio.x, 0.6, inicio.y), 72)
	for torre: Vector2 in v["torres"]:
		_disco(0.75, 0.5, Vector3(torre.x, 0.25, torre.y), COR_TORRE)
	var castelo: Vector2 = v["castelo"]
	_caixa(Vector3(TAMANHO_CASTELO.x, ALTURA_CASTELO, TAMANHO_CASTELO.y),
			Vector3(castelo.x, ALTURA_CASTELO / 2.0, castelo.y), COR_CASTELO)
	_caixa(Vector3(1.6, 1.2, 0.3),
			Vector3(castelo.x, 0.6, castelo.y - TAMANHO_CASTELO.y / 2.0 - 0.15), COR_ROTA.darkened(0.4))

	var defesa: Vector2 = v["defesa"]
	var fator: float = TAMANHOS[tamanho]["fator"]
	for i in TROPAS.size():
		var lugar: Vector2 = LUGARES[i] * fator
		_tropa(i, TROPAS[i][0], TROPAS[i][1], Vector3(defesa.x + lugar.x, 0.0, defesa.y + lugar.y), fator)

	_nome_variante.text = "%s · %s" % [v["chave"], v["nome"]]
	_botao_tamanho.text = "Tropas %s" % TAMANHOS[tamanho]["chave"]
	_instrucao.remove_theme_color_override("font_color")
	_instrucao.text = "Toque livre"
	_placar.text = "Toque numa tropa ou inicie o teste"
	_botao_teste.text = "Iniciar teste de toque"
	_painel_resultado.hide()
	enquadrar()


func _material(cor: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = cor
	if cor.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m


func _caixa(tamanho: Vector3, posicao: Vector3, cor: Color, pai: Node3D = null) -> MeshInstance3D:
	var malha := BoxMesh.new()
	malha.size = tamanho
	return _peca(malha, posicao, cor, pai)


func _disco(raio: float, altura: float, posicao: Vector3, cor: Color, pai: Node3D = null) -> MeshInstance3D:
	var malha := CylinderMesh.new()
	malha.top_radius = raio
	malha.bottom_radius = raio
	malha.height = altura
	malha.radial_segments = 24
	malha.rings = 1
	return _peca(malha, posicao, cor, pai)


func _peca(malha: Mesh, posicao: Vector3, cor: Color, pai: Node3D) -> MeshInstance3D:
	var peca := MeshInstance3D.new()
	peca.mesh = malha
	peca.material_override = _material(cor)
	peca.position = posicao
	(pai if pai != null else _mapa).add_child(peca)
	return peca


func _rotulo(texto: String, posicao: Vector3, tamanho: int, pai: Node3D = null) -> void:
	var rotulo := Label3D.new()
	rotulo.text = texto
	rotulo.font_size = tamanho
	rotulo.outline_size = 14
	rotulo.pixel_size = 0.012
	rotulo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	rotulo.no_depth_test = true
	rotulo.position = posicao
	(pai if pai != null else _mapa).add_child(rotulo)


func _rota(pontos: Array) -> void:
	for i in pontos.size():
		var a: Vector2 = pontos[i]
		_disco(LARGURA_ROTA / 2.0, 0.02, Vector3(a.x, 0.01, a.y), COR_ROTA)
		if i + 1 < pontos.size():
			var b: Vector2 = pontos[i + 1]
			var meio := (a + b) / 2.0
			var trecho := _caixa(Vector3(LARGURA_ROTA, 0.02, a.distance_to(b)),
					Vector3(meio.x, 0.01, meio.y), COR_ROTA)
			trecho.rotation.y = atan2(b.x - a.x, b.y - a.y)


func _tropa(indice: int, tipo: String, unidades: int, posicao: Vector3, fator: float) -> void:
	var no := Node3D.new()
	no.position = posicao
	no.scale = Vector3.ONE * fator
	_mapa.add_child(no)
	# Cada tropa recebe um tom próprio da cor do tipo (GDD §5.4).
	var cor: Color = TIPOS[tipo]["cor"]
	cor = cor.lightened(0.18) if indice % 2 == 0 else cor.darkened(0.12)
	var colunas := mini(unidades, UNIDADES_POR_FILEIRA)
	var fileiras := ceili(float(unidades) / UNIDADES_POR_FILEIRA)
	for u in unidades:
		var coluna := u % UNIDADES_POR_FILEIRA
		var fileira := u / UNIDADES_POR_FILEIRA
		var x := (coluna - (colunas - 1) / 2.0) * PASSO_UNIDADE
		var z := (fileira - (fileiras - 1) / 2.0) * PASSO_UNIDADE
		# A fileira de trás fica um pouco mais escura, só para as unidades não se fundirem.
		var tom := cor if fileira % 2 == 1 else cor.darkened(0.22)
		_caixa(Vector3(0.3, ALTURA_UNIDADE, 0.3), Vector3(x, ALTURA_UNIDADE / 2.0 + 0.02, z), tom, no)
	var anel := _disco(TIPOS[tipo]["raio"], 0.02, Vector3(0.0, 0.03, 0.0), Color(cor, 0.35), no)
	anel.hide()
	# O número faz o papel do porta-estandarte: identifica a tropa sem depender da cor.
	_rotulo(str(indice + 1), Vector3(0.0, ALTURA_UNIDADE + 0.45, 0.0), 44, no)
	_tropas.append({
		"no": no, "tipo": tipo, "unidades": unidades, "cor": cor, "anel": anel,
		# Metade da largura e da profundidade do bloco, e a altura inteira, já no tamanho escolhido.
		"meia": Vector3(colunas * PASSO_UNIDADE / 2.0, ALTURA_UNIDADE, fileiras * PASSO_UNIDADE / 2.0) * fator,
	})


# ---------- montagem dos painéis ----------

func _montar_hud() -> void:
	_topo = PanelContainer.new()
	_topo.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	add_child(_topo)
	var coluna := _coluna_com_margem(_topo, 72, 20)
	_instrucao = _texto(coluna, 42)
	_placar = _texto(coluna, 30)
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 20)
	coluna.add_child(linha)
	_botao_teste = _botao(linha, "Iniciar teste de toque", iniciar_teste)
	_botao_teste.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_botao(linha, "Voltar", voltar.emit)

	_barra = PanelContainer.new()
	_barra.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_barra.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	add_child(_barra)
	var base := _coluna_com_margem(_barra, 16, 72)
	var troca := HBoxContainer.new()
	troca.add_theme_constant_override("separation", 16)
	base.add_child(troca)
	_botao(troca, "◀", func() -> void: mudar_variante(variante - 1)).custom_minimum_size.x = 110.0
	_nome_variante = _texto(troca, 34)
	_nome_variante.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_botao(troca, "▶", func() -> void: mudar_variante(variante + 1)).custom_minimum_size.x = 110.0
	_botao_tamanho = _botao(troca, "Tropas M", func() -> void: mudar_tamanho(tamanho + 1))
	_botao_tamanho.custom_minimum_size.x = 190.0
	var areas := _botao(troca, "Áreas", Callable())
	areas.toggle_mode = true
	areas.toggled.connect(_ao_alternar_areas)

	_painel_resultado = PanelContainer.new()
	_painel_resultado.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_painel_resultado.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_painel_resultado.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(_painel_resultado)
	var resultado := _coluna_com_margem(_painel_resultado, 28, 28)
	_texto_resultado = _texto(resultado, 30)
	_texto_resultado.custom_minimum_size = Vector2(900.0, 0.0)
	_texto_resultado.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_texto_resultado.clip_text = false
	var acoes := HBoxContainer.new()
	acoes.add_theme_constant_override("separation", 20)
	resultado.add_child(acoes)
	_botao(acoes, "Copiar", func() -> void: DisplayServer.clipboard_set("\n".join(resultados))
			).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_botao(acoes, "Fechar", _painel_resultado.hide).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_painel_resultado.hide()


func _ao_alternar_areas(ligado: bool) -> void:
	_mostrar_areas = ligado
	queue_redraw()


func _coluna_com_margem(pai: Control, cima: int, baixo: int) -> VBoxContainer:
	var margem := MarginContainer.new()
	margem.add_theme_constant_override("margin_left", 28)
	margem.add_theme_constant_override("margin_right", 28)
	margem.add_theme_constant_override("margin_top", cima)
	margem.add_theme_constant_override("margin_bottom", baixo)
	pai.add_child(margem)
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 12)
	margem.add_child(coluna)
	return coluna


func _texto(pai: Control, tamanho: int) -> Label:
	var rotulo := Label.new()
	rotulo.add_theme_font_size_override("font_size", tamanho)
	rotulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rotulo.clip_text = true
	pai.add_child(rotulo)
	return rotulo


func _botao(pai: Control, texto: String, ao_tocar: Callable) -> Button:
	var botao := Button.new()
	botao.text = texto
	botao.custom_minimum_size = Vector2(130.0, 120.0)
	botao.add_theme_font_size_override("font_size", 34)
	if ao_tocar.is_valid():
		botao.pressed.connect(ao_tocar)
	pai.add_child(botao)
	return botao
