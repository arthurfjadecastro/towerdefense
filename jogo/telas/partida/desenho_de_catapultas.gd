class_name DesenhoDeCatapultas
extends Node3D
## Desenho provisório da catapulta (#275), até a arte dela chegar: uma base de madeira com duas
## colunas e o braço com a concha, tudo em caixas sem luz, no alto de uma torre (pedido do John: a torre
## da catapulta é como a de flechas, com a catapulta no lugar dos arqueiros; o corpo é o do
## `DesenhoDeTorres`). A catapulta vira para o alvo; no lançamento
## o braço gira para a frente e volta. A pedra voa em arco, da torre ao ponto da queda, e deixa uma
## marca no chão por um instante. A cor muda com a era do castelo (madeira crua, reforço de ferro,
## acabamento dourado) e o tamanho cresce um pouco a cada evolução. Mesmo molde do `DesenhoDeTorres`:
## peças reaproveitadas, as que sobram ficam escondidas.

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
## Por era: a madeira da base, a do braço (mais clara, para o braço se destacar da base) e as peças de
## reforço (colunas e concha): madeira escura na Fundação, ferro na Fortificação, ouro na Conquista.
const CORES_DA_MADEIRA := [Color(0.42, 0.28, 0.16), Color(0.36, 0.25, 0.17), Color(0.3, 0.19, 0.12)]
const CORES_DO_BRACO := [Color(0.72, 0.53, 0.32), Color(0.66, 0.5, 0.34), Color(0.6, 0.42, 0.26)]
const CORES_DO_REFORCO := [Color(0.24, 0.16, 0.1), Color(0.55, 0.58, 0.63), Color(0.88, 0.7, 0.22)]
## A pedra: raio, cor, altura de saída acima do alto da torre (ou do chão, sem torre desenhada) e quanto
## o arco sobe (no meio do voo, além da linha reta).
const RAIO_DA_PEDRA := 0.9
const COR_DA_PEDRA := Color(0.36, 0.34, 0.32)
## O brilho da pedra (uma esfera menor, mais clara, para cima e para a frente), para ela ter volume.
const COR_DO_BRILHO := Color(0.66, 0.63, 0.58)
## A sombra no chão, embaixo da pedra: pequena com a pedra no alto, do tamanho dela na queda. Mostra
## onde a pedra vai cair e quando.
const COR_DA_SOMBRA := Color(0, 0, 0, 0.4)
const Y_DA_SOMBRA := 0.06
const ALTURA_DE_SAIDA := 1.5
const ALTURA_DO_ARCO := 8.0
## A queda: uma nuvem de poeira que cresce de `INICIO_DO_IMPACTO` do raio da área até ele inteiro e some
## em `DURACAO_DO_IMPACTO` s, com o miolo mais escuro.
const DURACAO_DO_IMPACTO := 0.5
const INICIO_DO_IMPACTO := 0.3
const COR_DO_IMPACTO := Color(0.78, 0.66, 0.48, 0.75)
const COR_DO_MIOLO := Color(0.3, 0.22, 0.14, 0.75)
const Y_DO_IMPACTO := 0.07

var desenho_de_inimigos: DesenhoDeInimigos
## Onde fica o alto de cada torre (`DesenhoDeTorres.topo_da_torre`); sem ele, a catapulta fica no chão.
var desenho_de_torres: DesenhoDeTorres

## Por catapulta desenhada: a raiz (no ponto, virada para o alvo), o pivô do braço, as caixas a pintar.
var _raizes: Array[Node3D] = []
var _pivos: Array[Node3D] = []
var _madeiras: Array[StandardMaterial3D] = []
var _bracos: Array[StandardMaterial3D] = []
var _reforcos: Array[StandardMaterial3D] = []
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
var _material_do_brilho: StandardMaterial3D
var _material_da_sombra: StandardMaterial3D
var _material_da_pedra: StandardMaterial3D


func _init() -> void:
	_material_da_pedra = _material(COR_DA_PEDRA)
	_material_do_brilho = _material(COR_DO_BRILHO)
	_material_da_sombra = _material(COR_DA_SOMBRA)
	_material_da_sombra.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA


## Chamar a cada quadro. `era` é a do castelo; `agora`, o tempo de jogo (`AnimacaoDaUnidade.tempo_de_jogo`).
func atualizar(torres: Array[Torre], pedras: Pedras, era: int, agora: float) -> void:
	var n := 0
	for torre in torres:
		if torre.ficha == null or not torre.ficha.lanca_pedras():
			continue
		_pintar_catapulta(n, torre, era, agora)
		n += 1
	for i in range(n, _raizes.size()):
		if _raizes[i].visible:
			_raizes[i].visible = false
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


func cor_da_catapulta(indice: int) -> Color:
	return _reforcos[indice].albedo_color


func pedras_visiveis() -> int:
	return _pedras.filter(func(pedra: MeshInstance3D) -> bool: return pedra.visible).size()


func posicao_da_pedra(indice: int) -> Vector3:
	return _pedras[indice].position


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


func _pintar_catapulta(i: int, torre: Torre, era: int, agora: float) -> void:
	_garantir_catapulta(i)
	var raiz := _raizes[i]
	_pontos[i] = torre.pos
	var posicao := _topo(torre.pos)
	if raiz.position != posicao:
		raiz.position = posicao
	var escala: float = ESCALAS[clampi(torre.nivel, 0, ESCALAS.size() - 1)]
	if not is_equal_approx(raiz.scale.x, escala):
		raiz.scale = Vector3.ONE * escala
	var cor := clampi(era - 1, 0, CORES_DA_MADEIRA.size() - 1)
	if _madeiras[i].albedo_color != CORES_DA_MADEIRA[cor]:
		_madeiras[i].albedo_color = CORES_DA_MADEIRA[cor]
		_bracos[i].albedo_color = CORES_DO_BRACO[cor]
		_reforcos[i].albedo_color = CORES_DO_REFORCO[cor]
	# Vira para o alvo desenhado; sem alvo, fica como estava.
	if torre.alvo != 0 and desenho_de_inimigos != null:
		var alvo := desenho_de_inimigos.ponto_desenhado(torre.alvo)
		if alvo != Vector3.INF:
			var para := Vector2(alvo.x, alvo.z) - torre.pos
			if para.length_squared() > 0.0001:
				raiz.rotation.y = atan2(para.x, para.y)
	# O lançamento: a espera da torre sobe. O tempo dele é o de agora menos o que a espera já desceu.
	var espera_vista: int = _esperas.get(torre.id, 0)
	if torre.espera > espera_vista:
		var total := Relogio.passos_de(torre.ficha.niveis[torre.nivel].intervalo)
		_lancamentos[torre.id] = agora - (total - torre.espera) * Relogio.DURACAO_DO_PASSO
	_esperas[torre.id] = torre.espera
	var angulo := _angulo_do_braco(agora - _lancamentos.get(torre.id, -INF))
	_angulos[i] = angulo
	_pivos[i].rotation.x = deg_to_rad(angulo)
	if not raiz.visible:
		raiz.visible = true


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
		return
	var escala := lerpf(INICIO_DO_IMPACTO, 1.0, 1.0 - pow(1.0 - t, 2.0))
	impacto.scale = Vector3(escala, 1.0, escala)
	var alfa := 1.0 - t
	(impacto.material_override as StandardMaterial3D).albedo_color.a = COR_DO_IMPACTO.a * alfa
	var miolo := impacto.get_child(0) as MeshInstance3D
	(miolo.material_override as StandardMaterial3D).albedo_color.a = COR_DO_MIOLO.a * alfa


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
		var malha := SphereMesh.new()
		malha.radius = RAIO_DA_PEDRA
		malha.height = RAIO_DA_PEDRA * 2.0
		malha.radial_segments = 12
		malha.rings = 6
		var pedra := _nova_peca("Pedra%d" % _pedras.size(), malha, _material_da_pedra, self)
		var malha_do_brilho := SphereMesh.new()
		malha_do_brilho.radius = RAIO_DA_PEDRA * 0.45
		malha_do_brilho.height = RAIO_DA_PEDRA * 0.9
		malha_do_brilho.radial_segments = 8
		malha_do_brilho.rings = 4
		var brilho := _nova_peca("Brilho", malha_do_brilho, _material_do_brilho, pedra)
		brilho.position = Vector3(-0.3, 0.35, 0.4) * RAIO_DA_PEDRA
		brilho.visible = true
		_pedras.append(pedra)
		_sombras.append(_nova_peca("SombraDaPedra%d" % _sombras.size(), _disco(RAIO_DA_PEDRA), _material_da_sombra, self))
	return _pedras[indice]


func _garantir_catapulta(indice: int) -> void:
	while _raizes.size() <= indice:
		var n := _raizes.size()
		var raiz := Node3D.new()
		raiz.name = "Catapulta%d" % n
		raiz.visible = false
		add_child(raiz)
		var madeira := _material(CORES_DA_MADEIRA[0])
		var reforco := _material(CORES_DO_REFORCO[0])
		var madeira_do_braco := _material(CORES_DO_BRACO[0])
		_caixa("Base", BASE, Vector3(0, BASE.y / 2.0, 0), madeira, raiz)
		for lado in [-1.0, 1.0]:
			_caixa("Coluna", COLUNA, Vector3(lado * (BASE.x / 2.0 - COLUNA.x), BASE.y + COLUNA.y / 2.0, 0), reforco, raiz)
		var pivo := Node3D.new()
		pivo.name = "Braco"
		pivo.position = Vector3(0, ALTURA_DO_EIXO, 0)
		raiz.add_child(pivo)
		# O braço sai do eixo para trás (−z), com a concha na ponta; girar em x o leva à frente.
		_caixa("Haste", BRACO, Vector3(0, 0, -BRACO.z / 2.0), madeira_do_braco, pivo)
		_caixa("Concha", CONCHA, Vector3(0, CONCHA.y / 2.0, -BRACO.z), reforco, pivo)
		_raizes.append(raiz)
		_pivos.append(pivo)
		_madeiras.append(madeira)
		_bracos.append(madeira_do_braco)
		_reforcos.append(reforco)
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
