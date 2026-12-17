class_name DesenhoDeCatapultas
extends Node3D
## A catapulta no alto das torres de pedras (#275). A torre da catapulta é a de flechas sem os arqueiros
## (o corpo é o do `DesenhoDeTorres`); no lugar deles, um sprite da catapulta do nível da torre (pedido do
## John no #291: um desenho por nível, e a era do castelo não muda o visual), atrás do parapeito da frente,
## em duas poses: parada (a pedra no copo) e solta (logo depois do lançamento). A arte arremessa para a
## esquerda da tela; com o alvo à direita da torre, o sprite se espelha. A pedra, uma rocha irregular,
## voa em arco, rolando, da torre ao ponto da queda, e na queda levanta poeira em toda a área. Sem a arte (ou sem torre desenhada), a
## reserva: uma base de madeira com duas colunas e o braço com a concha, tudo em caixas sem luz, que gira no
## lançamento e cresce um pouco a cada evolução. Mesmo molde do `DesenhoDeTorres`: peças reaproveitadas, as
## que sobram ficam escondidas.

## Largura, altura e profundidade da base; altura das colunas e do eixo do braço; comprimento do braço.
const BASE := Vector3(2.4, 0.6, 1.6)
const COLUNA := Vector3(0.3, 1.6, 0.3)
const ALTURA_DO_EIXO := 1.9
const BRACO := Vector3(0.28, 0.28, 3.0)
const CONCHA := Vector3(0.7, 0.35, 0.7)
## Escala por nível (base, 1ª e 2ª evolução): perto do tamanho da torre de flechas desenhada.
const ESCALAS := [1.0, 1.12, 1.25]
## Ângulo do braço em repouso (a concha embaixo, atrás) e no fim do arremesso (passou do alto, à frente), em graus.
const BRACO_EM_REPOUSO := -30.0
const BRACO_NO_ARREMESSO := 100.0
## O arremesso: sobe em `SUBIDA_DO_BRACO` s e volta em `VOLTA_DO_BRACO` s.
const SUBIDA_DO_BRACO := 0.15
const VOLTA_DO_BRACO := 0.6
## As cores da reserva de caixas: a madeira da base, a do braço (mais clara, para o braço se destacar da
## base) e as peças de reforço (colunas e concha).
const COR_DA_MADEIRA := Color(0.42, 0.28, 0.16)
const COR_DO_BRACO := Color(0.72, 0.53, 0.32)
const COR_DO_REFORCO := Color(0.24, 0.16, 0.1)
## A pedra (pedido do John em 17/12/2026: uma rocha, não uma bola): um icosaedro com os cantos puxados
## para fora ou para dentro (`CANTOS_DA_ROCHA`, fixos, para a rocha ser sempre a mesma), de faces
## lisas, claras em cima, médias dos lados e escuras embaixo. Raio, altura de saída acima do alto da
## torre (ou do chão, sem torre desenhada) e quanto o arco sobe (no meio do voo, além da linha reta).
const RAIO_DA_PEDRA := 0.9
const CANTOS_DA_ROCHA := [1.12, 0.78, 1.0, 0.86, 1.18, 0.92, 0.8, 1.08, 0.95, 1.15, 0.82, 1.02]
const COR_DA_PEDRA_CLARA := Color(0.64, 0.6, 0.54)
const COR_DA_PEDRA := Color(0.45, 0.42, 0.38)
const COR_DA_PEDRA_ESCURA := Color(0.27, 0.25, 0.23)
## Quantas voltas a rocha dá no voo (em x; em y, um pouco menos), para rolar no ar.
const VOLTAS_NO_VOO := 1.5
## A sombra no chão, embaixo da pedra: pequena com a pedra no alto, do tamanho dela na queda. Mostra
## onde a pedra vai cair e quando.
const COR_DA_SOMBRA := Color(0, 0, 0, 0.4)
const Y_DA_SOMBRA := 0.06
const ALTURA_DE_SAIDA := 1.5
const ALTURA_DO_ARCO := 8.0
## A queda: uma marca de poeira no chão que cresce de `INICIO_DO_IMPACTO` do raio da área até ele inteiro
## e some em `DURACAO_DO_IMPACTO` s, com o miolo mais escuro; e `NUVENS_DA_QUEDA` nuvens de poeira que
## saem do ponto da queda para os lados, até a beira da área, sobem, crescem e somem junto.
const DURACAO_DO_IMPACTO := 0.8
const NUVENS_DA_QUEDA := 6
const COR_DA_NUVEM := Color(0.84, 0.74, 0.58, 0.85)
## A nuvem: raio (em fração da área) ao sair e no fim, e a altura no fim.
const NUVEM_AO_SAIR := 0.25
const NUVEM_NO_FIM := 0.55
const SUBIDA_DA_NUVEM := 1.8
const INICIO_DO_IMPACTO := 0.3
const COR_DO_IMPACTO := Color(0.78, 0.66, 0.48, 0.75)
const COR_DO_MIOLO := Color(0.3, 0.22, 0.14, 0.75)
const Y_DO_IMPACTO := 0.07

var desenho_de_inimigos: DesenhoDeInimigos
## Onde fica o alto de cada torre (`DesenhoDeTorres.topo_da_torre`); sem ele, a catapulta fica no chão.
var desenho_de_torres: DesenhoDeTorres
## A arte da catapulta; nula, a reserva de caixas.
var arte: ArteDasCatapultas

## Por catapulta desenhada: a raiz (no alto da torre; a reserva vira para o alvo), as caixas da reserva, o
## pivô do braço delas, o sprite da arte e se está solta e espelhada.
var _raizes: Array[Node3D] = []
var _maquinas: Array[Node3D] = []
var _pivos: Array[Node3D] = []
var _reforcos: Array[StandardMaterial3D] = []
var _sprites: Array[Sprite3D] = []
var _soltas: Array[bool] = []
var _espelhadas: Array[bool] = []
var _angulos: Array[float] = []
var _pontos: Array[Vector2] = []
## Por id de torre: a espera vista no último quadro e o tempo de jogo do último lançamento.
var _esperas: Dictionary = {}
var _lancamentos: Dictionary = {}
var _pedras: Array[MeshInstance3D] = []
## As pedras em voo no último quadro: a que sumiu caiu (uma pedra só sai do voo caindo), mesmo que
## vários passos tenham rodado no quadro.
var _no_ar_antes: Array[Pedra] = []
var _sombras: Array[MeshInstance3D] = []
var _impactos: Array[MeshInstance3D] = []
var _inicio_dos_impactos: Array[float] = []
## Por queda: as nuvens de poeira (uma lista de `NUVENS_DA_QUEDA`), o material delas e a área.
var _nuvens: Array[Array] = []
var _materiais_das_nuvens: Array[StandardMaterial3D] = []
var _areas_dos_impactos: Array[float] = []
var _material_da_sombra: StandardMaterial3D
var _material_da_pedra: StandardMaterial3D
var _malha_da_rocha: ArrayMesh


func _init() -> void:
	_material_da_pedra = _material(Color.WHITE)
	_material_da_pedra.vertex_color_use_as_albedo = true
	_malha_da_rocha = _rocha()
	_material_da_sombra = _material(COR_DA_SOMBRA)
	_material_da_sombra.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA


## Chamar a cada quadro. `agora`, o tempo de jogo (`AnimacaoDaUnidade.tempo_de_jogo`).
func atualizar(torres: Array[Torre], pedras: Pedras, agora: float) -> void:
	var n := 0
	for torre in torres:
		if torre.ficha == null or not torre.ficha.lanca_pedras():
			continue
		_pintar_catapulta(n, torre, agora)
		n += 1
	for i in range(n, _raizes.size()):
		if _raizes[i].visible:
			_raizes[i].visible = false
		if _sprites[i].visible:
			_sprites[i].visible = false
	if pedras != null:
		_pintar_pedras(pedras, agora)


func catapultas_visiveis() -> int:
	return _raizes.filter(func(raiz: Node3D) -> bool: return raiz.visible).size()


func posicao_da_catapulta(indice: int) -> Vector2:
	return _pontos[indice]


func raiz_da_catapulta(indice: int) -> Node3D:
	return _raizes[indice]


func angulo_do_braco(indice: int) -> float:
	return _angulos[indice]


## O sprite da catapulta `indice` (com a arte).
func sprite_da_catapulta(indice: int) -> Sprite3D:
	return _sprites[indice]


## Com a arte: a pose solta (logo depois do lançamento) e o sprite virado para a direita da tela.
func esta_solta(indice: int) -> bool:
	return _soltas[indice]


func esta_espelhada(indice: int) -> bool:
	return _espelhadas[indice]


## A reserva de caixas: se está à mostra, e a cor do reforço dela (a mesma em qualquer era).
func caixas_visiveis(indice: int) -> bool:
	return _raizes[indice].visible and _maquinas[indice].visible


func cor_da_reserva(indice: int) -> Color:
	return _reforcos[indice].albedo_color


func pedras_visiveis() -> int:
	return _pedras.filter(func(pedra: MeshInstance3D) -> bool: return pedra.visible).size()


func posicao_da_pedra(indice: int) -> Vector3:
	return _pedras[indice].position


func rotacao_da_pedra(indice: int) -> Vector3:
	return _pedras[indice].rotation


func malha_da_pedra(indice: int) -> Mesh:
	return _pedras[indice].mesh


## As nuvens de poeira à mostra, de todas as quedas.
func nuvens_visiveis() -> int:
	var n := 0
	for nuvens in _nuvens:
		for nuvem: MeshInstance3D in nuvens:
			if nuvem.visible:
				n += 1
	return n


## A nuvem `nuvem` da queda `impacto`: quanto se afastou do ponto da queda, no chão, e a altura.
func afastamento_da_nuvem(impacto: int, nuvem: int) -> float:
	var posicao := (_nuvens[impacto][nuvem] as MeshInstance3D).position
	var centro := _impactos[impacto].position
	return Vector2(posicao.x - centro.x, posicao.z - centro.z).length()


func altura_da_nuvem(impacto: int, nuvem: int) -> float:
	return (_nuvens[impacto][nuvem] as MeshInstance3D).position.y


func sombras_visiveis() -> int:
	return _sombras.filter(func(sombra: MeshInstance3D) -> bool: return sombra.visible).size()


func posicao_da_sombra(indice: int) -> Vector3:
	return _sombras[indice].position


func escala_da_sombra(indice: int) -> float:
	return _sombras[indice].scale.x


## O tamanho da poeira da queda `indice`, em fração do raio da área, e a opacidade dela.
func escala_do_impacto(indice: int) -> float:
	return _impactos[indice].scale.x


func alfa_do_impacto(indice: int) -> float:
	return (_impactos[indice].material_override as StandardMaterial3D).albedo_color.a


func impactos_visiveis() -> int:
	return _impactos.filter(func(impacto: MeshInstance3D) -> bool: return impacto.visible).size()


func _pintar_catapulta(i: int, torre: Torre, agora: float) -> void:
	_garantir_catapulta(i)
	var raiz := _raizes[i]
	_pontos[i] = torre.pos
	var topo := _topo(torre.pos)
	if raiz.position != topo:
		raiz.position = topo
	var pixel := desenho_de_torres.pixel_da_torre(torre.pos) if desenho_de_torres != null else 0.0
	var com_arte := arte != null and pixel > 0.0 and desenho_de_torres.topo_da_torre(torre.pos) != Vector3.INF
	# O lançamento: a espera da torre sobe. O tempo dele é o de agora menos o que a espera já desceu.
	var espera_vista: int = _esperas.get(torre.id, 0)
	if torre.espera > espera_vista:
		var total := Relogio.passos_de(torre.ficha.niveis[torre.nivel].intervalo)
		_lancamentos[torre.id] = agora - (total - torre.espera) * Relogio.DURACAO_DO_PASSO
	_esperas[torre.id] = torre.espera
	var desde: float = agora - _lancamentos.get(torre.id, -INF)
	# Para onde a torre mira: o x do alvo desenhado, ou nada, sem alvo.
	var para := Vector2.ZERO
	var com_alvo := false
	if torre.alvo != 0 and desenho_de_inimigos != null:
		var alvo := desenho_de_inimigos.ponto_desenhado(torre.alvo)
		if alvo != Vector3.INF:
			para = Vector2(alvo.x, alvo.z) - torre.pos
			com_alvo = true
	if com_arte:
		_pintar_sprite(i, torre, topo, pixel, desde, para.x > 0.0 if com_alvo else null)
	else:
		_esconder_sprite(i)
	if _maquinas[i].visible == com_arte:
		_maquinas[i].visible = not com_arte
	if not com_arte:
		_pintar_reserva(i, torre, desde, para)
	if not raiz.visible:
		raiz.visible = true


## A catapulta de caixas: do tamanho do nível, virada para o alvo, com o braço girando no lançamento.
func _pintar_reserva(i: int, torre: Torre, desde: float, para: Vector2) -> void:
	var raiz := _raizes[i]
	var escala: float = ESCALAS[clampi(torre.nivel, 0, ESCALAS.size() - 1)]
	if not is_equal_approx(raiz.scale.x, escala):
		raiz.scale = Vector3.ONE * escala
	if para.length_squared() > 0.0001:
		raiz.rotation.y = atan2(para.x, para.y)
	var angulo := _angulo_do_braco(desde)
	_angulos[i] = angulo
	_pivos[i].rotation.x = deg_to_rad(angulo)


## A catapulta da arte: a textura do nível na pose do momento, com os pés da máquina no alto da torre
## (`assento` px abaixo dos pés do arqueiro), um pouco para a câmera, como os arqueiros. `espelhar` é nulo
## sem alvo (fica como estava).
func _pintar_sprite(i: int, torre: Torre, topo: Vector3, pixel: float, desde: float, espelhar: Variant) -> void:
	var sprite := _sprites[i]
	var nivel := clampi(torre.nivel, 0, arte.niveis() - 1)
	var solta := desde >= 0.0 and desde < SUBIDA_DO_BRACO + VOLTA_DO_BRACO
	_soltas[i] = solta
	if espelhar != null:
		_espelhadas[i] = espelhar
	var textura := arte.soltas[nivel] if solta else arte.paradas[nivel]
	if sprite.texture != textura:
		sprite.texture = textura
	if sprite.flip_h != _espelhadas[i]:
		sprite.flip_h = _espelhadas[i]
	# Com a arte virada, o meio dos pés passa a ser a largura menos o `base_x`.
	var base_x := arte.larguras[nivel] - arte.base_x[nivel] if _espelhadas[i] else arte.base_x[nivel]
	var deslocamento := Vector2(-base_x, 0.0)
	if sprite.offset != deslocamento:
		sprite.offset = deslocamento
	if not is_equal_approx(sprite.pixel_size, pixel):
		sprite.pixel_size = pixel
	var posicao := topo - desenho_de_torres.para_cima() * arte.assentos[nivel] * pixel \
			+ desenho_de_torres.para_a_camera() * DesenhoDeTorres.AVANCO_DO_ARQUEIRO
	if sprite.position != posicao:
		sprite.position = posicao
	if not sprite.visible:
		sprite.visible = true


func _esconder_sprite(i: int) -> void:
	_soltas[i] = false
	if _sprites[i].visible:
		_sprites[i].visible = false


## O alto da torre em `pos`, ou o chão se ela não foi desenhada.
func _topo(pos: Vector2) -> Vector3:
	var topo := desenho_de_torres.topo_da_torre(pos) if desenho_de_torres != null else Vector3.INF
	return Vector3(pos.x, 0.0, pos.y) if topo == Vector3.INF else topo


## O ângulo do braço `desde` segundos depois do lançamento: sobe rápido, volta devagar.
static func _angulo_do_braco(desde: float) -> float:
	if desde < 0.0 or desde >= SUBIDA_DO_BRACO + VOLTA_DO_BRACO:
		return BRACO_EM_REPOUSO
	if desde < SUBIDA_DO_BRACO:
		return lerpf(BRACO_EM_REPOUSO, BRACO_NO_ARREMESSO, desde / SUBIDA_DO_BRACO)
	return lerpf(BRACO_NO_ARREMESSO, BRACO_EM_REPOUSO, (desde - SUBIDA_DO_BRACO) / VOLTA_DO_BRACO)


func _pintar_pedras(pedras: Pedras, agora: float) -> void:
	for k in pedras.em_voo.size():
		var pedra := pedras.em_voo[k]
		var peca := _pedra(k)
		var f := pedra.fracao_do_voo()
		var saida := _topo(pedra.origem) + Vector3.UP * ALTURA_DE_SAIDA
		var queda := Vector3(pedra.destino.x, 0.0, pedra.destino.y)
		var posicao := saida.lerp(queda, f) + Vector3.UP * (4.0 * ALTURA_DO_ARCO * f * (1.0 - f))
		if peca.position != posicao:
			peca.position = posicao
		# Cada pedra começa virada de um jeito (pelo id), para duas no ar não rolarem iguais.
		var giro := (f * VOLTAS_NO_VOO + pedra.id * 0.37) * TAU
		peca.rotation = Vector3(giro, giro * 0.6, giro * 0.25)
		if not peca.visible:
			peca.visible = true
		# A sombra anda no chão, da torre ao ponto da queda, e cresce com a pedra descendo.
		var sombra := _sombras[k]
		var no_chao := pedra.origem.lerp(pedra.destino, f)
		sombra.position = Vector3(no_chao.x, Y_DA_SOMBRA, no_chao.y)
		var altura_maxima := saida.y + ALTURA_DO_ARCO
		var escala := lerpf(1.0, 0.4, clampf(posicao.y / maxf(altura_maxima, 0.001), 0.0, 1.0))
		sombra.scale = Vector3(escala, 1.0, escala)
		if not sombra.visible:
			sombra.visible = true
	for k in range(pedras.em_voo.size(), _pedras.size()):
		if _pedras[k].visible:
			_pedras[k].visible = false
			_sombras[k].visible = false
	for pedra in _no_ar_antes:
		if not pedras.em_voo.has(pedra):
			_marcar_impacto(pedra, agora)
	_no_ar_antes.assign(pedras.em_voo)
	for k in _impactos.size():
		if _impactos[k].visible:
			_pintar_impacto(k, agora)


## A poeira cresce depressa no começo e vai sumindo até o fim.
func _pintar_impacto(k: int, agora: float) -> void:
	var impacto := _impactos[k]
	var t := (agora - _inicio_dos_impactos[k]) / DURACAO_DO_IMPACTO
	if t >= 1.0 or t < 0.0:
		impacto.visible = false
		for nuvem: MeshInstance3D in _nuvens[k]:
			nuvem.visible = false
		return
	var saida := 1.0 - pow(1.0 - t, 2.0)
	var escala := lerpf(INICIO_DO_IMPACTO, 1.0, saida)
	impacto.scale = Vector3(escala, 1.0, escala)
	var alfa := 1.0 - t
	(impacto.material_override as StandardMaterial3D).albedo_color.a = COR_DO_IMPACTO.a * alfa
	var miolo := impacto.get_child(0) as MeshInstance3D
	(miolo.material_override as StandardMaterial3D).albedo_color.a = COR_DO_MIOLO.a * alfa
	_materiais_das_nuvens[k].albedo_color.a = COR_DA_NUVEM.a * alfa
	var area := _areas_dos_impactos[k]
	var raio := area * lerpf(NUVEM_AO_SAIR, NUVEM_NO_FIM, saida)
	for j in NUVENS_DA_QUEDA:
		var nuvem := _nuvens[k][j] as MeshInstance3D
		var rumo := Vector2.RIGHT.rotated(TAU * (j + 0.5 * (j % 2)) / NUVENS_DA_QUEDA)
		var longe := area * lerpf(0.15, 0.85, saida)
		nuvem.position = impacto.position + Vector3(rumo.x * longe, raio * 0.6 + SUBIDA_DA_NUVEM * saida, rumo.y * longe)
		nuvem.scale = Vector3.ONE * raio
		nuvem.visible = true


func _marcar_impacto(pedra: Pedra, agora: float) -> void:
	var k := 0
	while k < _impactos.size() and _impactos[k].visible:
		k += 1
	if k == _impactos.size():
		var poeira := _material(COR_DO_IMPACTO)
		poeira.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		var impacto_novo := _nova_peca("ImpactoDaPedra%d" % k, _disco(1.0), poeira, self)
		var escuro := _material(COR_DO_MIOLO)
		escuro.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		var miolo := _nova_peca("Miolo", _disco(0.5), escuro, impacto_novo)
		miolo.position.y = 0.01
		miolo.visible = true
		_impactos.append(impacto_novo)
		_inicio_dos_impactos.append(0.0)
		_areas_dos_impactos.append(0.0)
		var material_da_nuvem := _material(COR_DA_NUVEM)
		material_da_nuvem.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_materiais_das_nuvens.append(material_da_nuvem)
		var nuvens: Array[MeshInstance3D] = []
		for j in NUVENS_DA_QUEDA:
			var bola := SphereMesh.new()
			bola.radius = 1.0
			bola.height = 2.0
			bola.radial_segments = 10
			bola.rings = 5
			nuvens.append(_nova_peca("NuvemDaQueda%d_%d" % [k, j], bola, material_da_nuvem, self))
		_nuvens.append(nuvens)
	var impacto := _impactos[k]
	var malha_do_impacto := impacto.mesh as CylinderMesh
	malha_do_impacto.top_radius = pedra.area
	malha_do_impacto.bottom_radius = pedra.area
	var malha_do_miolo := (impacto.get_child(0) as MeshInstance3D).mesh as CylinderMesh
	malha_do_miolo.top_radius = pedra.area * 0.5
	malha_do_miolo.bottom_radius = pedra.area * 0.5
	impacto.position = Vector3(pedra.destino.x, Y_DO_IMPACTO, pedra.destino.y)
	impacto.visible = true
	_inicio_dos_impactos[k] = agora
	_areas_dos_impactos[k] = pedra.area
	_pintar_impacto(k, agora)


func _disco(raio: float) -> CylinderMesh:
	var malha := CylinderMesh.new()
	malha.height = 0.02
	malha.top_radius = raio
	malha.bottom_radius = raio
	malha.radial_segments = 32
	malha.rings = 1
	return malha


func _pedra(indice: int) -> MeshInstance3D:
	while _pedras.size() <= indice:
		var pedra := _nova_peca("Pedra%d" % _pedras.size(), _malha_da_rocha, _material_da_pedra, self)
		_pedras.append(pedra)
		_sombras.append(_nova_peca("SombraDaPedra%d" % _sombras.size(), _disco(RAIO_DA_PEDRA), _material_da_sombra, self))
	return _pedras[indice]


## A rocha: os 12 cantos do icosaedro, cada um a `RAIO_DA_PEDRA` × `CANTOS_DA_ROCHA[i]` do centro, e
## as 20 faces lisas, com a cor pela direção da face (para cima, clara; para baixo, escura).
static func _rocha() -> ArrayMesh:
	var p := (1.0 + sqrt(5.0)) / 2.0
	var cantos: Array[Vector3] = [
		Vector3(-1, p, 0), Vector3(1, p, 0), Vector3(-1, -p, 0), Vector3(1, -p, 0),
		Vector3(0, -1, p), Vector3(0, 1, p), Vector3(0, -1, -p), Vector3(0, 1, -p),
		Vector3(p, 0, -1), Vector3(p, 0, 1), Vector3(-p, 0, -1), Vector3(-p, 0, 1),
	]
	for i in cantos.size():
		cantos[i] = cantos[i].normalized() * RAIO_DA_PEDRA * float(CANTOS_DA_ROCHA[i])
	var faces := [
		[0, 11, 5], [0, 5, 1], [0, 1, 7], [0, 7, 10], [0, 10, 11], [1, 5, 9], [5, 11, 4], [11, 10, 2],
		[10, 7, 6], [7, 1, 8], [3, 9, 4], [3, 4, 2], [3, 2, 6], [3, 6, 8], [3, 8, 9], [4, 9, 5],
		[2, 4, 11], [6, 2, 10], [8, 6, 7], [9, 8, 1],
	]
	var vertices := PackedVector3Array()
	var cores := PackedColorArray()
	for face: Array in faces:
		var a := cantos[face[0]]
		var b := cantos[face[1]]
		var c := cantos[face[2]]
		# Godot desenha a face de frente com os cantos em sentido horário: ordena para a normal
		# (b − a) × (c − a) apontar para dentro, o que deixa a face de fora de frente para a câmera.
		var normal := (b - a).cross(c - a).normalized()
		if normal.dot(a + b + c) > 0.0:
			var troca := b
			b = c
			c = troca
		else:
			normal = -normal
		var cor := COR_DA_PEDRA
		if normal.y > 0.35:
			cor = COR_DA_PEDRA_CLARA
		elif normal.y < -0.35:
			cor = COR_DA_PEDRA_ESCURA
		for v in [a, b, c]:
			vertices.append(v)
			cores.append(cor)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_COLOR] = cores
	var malha := ArrayMesh.new()
	malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return malha


func _garantir_catapulta(indice: int) -> void:
	while _raizes.size() <= indice:
		var n := _raizes.size()
		var raiz := Node3D.new()
		raiz.name = "Catapulta%d" % n
		raiz.visible = false
		add_child(raiz)
		# A reserva de caixas fica numa peça só, para esconder junto quando a arte desenha.
		var maquina := Node3D.new()
		maquina.name = "Caixas"
		raiz.add_child(maquina)
		var madeira := _material(COR_DA_MADEIRA)
		var reforco := _material(COR_DO_REFORCO)
		var madeira_do_braco := _material(COR_DO_BRACO)
		_caixa("Base", BASE, Vector3(0, BASE.y / 2.0, 0), madeira, maquina)
		for lado in [-1.0, 1.0]:
			_caixa("Coluna", COLUNA, Vector3(lado * (BASE.x / 2.0 - COLUNA.x), BASE.y + COLUNA.y / 2.0, 0), reforco, maquina)
		var pivo := Node3D.new()
		pivo.name = "Braco"
		pivo.position = Vector3(0, ALTURA_DO_EIXO, 0)
		maquina.add_child(pivo)
		# O braço sai do eixo para trás (−z), com a concha na ponta; girar em x o leva à frente.
		_caixa("Haste", BRACO, Vector3(0, 0, -BRACO.z / 2.0), madeira_do_braco, pivo)
		_caixa("Concha", CONCHA, Vector3(0, CONCHA.y / 2.0, -BRACO.z), reforco, pivo)
		var sprite := Sprite3D.new()
		sprite.name = "SpriteDaCatapulta%d" % n
		PecaDeArte.configurar(sprite)
		sprite.visible = false
		add_child(sprite)
		_raizes.append(raiz)
		_maquinas.append(maquina)
		_pivos.append(pivo)
		_reforcos.append(reforco)
		_sprites.append(sprite)
		_soltas.append(false)
		_espelhadas.append(false)
		_angulos.append(BRACO_EM_REPOUSO)
		_pontos.append(Vector2.INF)
		pivo.rotation.x = deg_to_rad(BRACO_EM_REPOUSO)


func _caixa(nome: String, tamanho: Vector3, posicao: Vector3, material: Material, pai: Node3D) -> void:
	var malha := BoxMesh.new()
	malha.size = tamanho
	var peca := _nova_peca(nome, malha, material, pai)
	peca.position = posicao
	peca.visible = true


func _nova_peca(nome: String, malha: Mesh, material: Material, pai: Node) -> MeshInstance3D:
	var peca := MeshInstance3D.new()
	peca.name = nome
	peca.mesh = malha
	peca.material_override = material
	peca.visible = false
	pai.add_child(peca)
	return peca


func _material(cor: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = cor
	return material
