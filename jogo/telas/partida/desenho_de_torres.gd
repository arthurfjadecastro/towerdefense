class_name DesenhoDeTorres
extends Node3D
## Mostra as torres construídas (GDD §9) e o raio da que está com o card aberto. A altura e a cor
## da torre mostram o nível: é a "mudança visual" que o GDD §13 pede a cada evolução. Mesmo molde
## do `DesenhoDeTropas`: uma peça por torre, reaproveitada; as que sobram ficam escondidas. Sem
## MultiMesh (ver `DesenhoDeInimigos`); materiais sem luz.
##
## Sobre o mapa pintado (#255) o véu do raio sozinho some: a borda de cada véu ganha um aro opaco, na cor
## dele, como o raio da tropa (`DesenhoDaSelecao`).

const RAIO_DA_TORRE := 1.2
## Altura e cor por nível (base, 1ª e 2ª evolução). Nível acima do último usa o último.
const ALTURAS := [3.0, 4.0, 5.0]
const CORES := [Color(0.36, 0.3, 0.24), Color(0.52, 0.36, 0.16), Color(0.8, 0.6, 0.14)]
const COR_DO_RAIO := Color(1, 1, 1, 0.18)
## O raio do próximo nível é um disco mais claro e levemente quente, sob o do nível atual.
const COR_DO_RAIO_DO_PROXIMO := Color(1, 0.97, 0.75, 0.16)
const ESPESSURA := 0.02
## Acima das rotas (0,01), da área do castelo e da borda dela (0,022 e 0,026) e do raio da tropa (0,04); abaixo do caminho (0,06).
const Y_DO_RAIO_DO_PROXIMO := 0.045
const Y_DO_RAIO := 0.05
const SEGMENTOS_DO_DISCO := 48
const COR_DO_ARO := Color(COR_DO_RAIO, 1.0)
const COR_DO_ARO_DO_PROXIMO := Color(COR_DO_RAIO_DO_PROXIMO, 1.0)

var _pecas: Array[MeshInstance3D] = []
var _alturas: Array[float] = []
## O nível e o ponto em que cada peça foi pintada, para só mexer no que mudou.
var _niveis: Array[int] = []
var _pontos: Array[Vector2] = []
## Quantas vezes uma malha foi alterada (cada alteração a regera): os testes conferem que não
## sobe quando nada mudou.
var _regeracoes := 0
var _raio_pintado := 0.0
var _raio_do_proximo_pintado := 0.0
var _materiais: Array[StandardMaterial3D] = []
var _raio: MeshInstance3D
var _malha_do_raio: CylinderMesh
var _raio_do_proximo: MeshInstance3D
var _malha_do_raio_do_proximo: CylinderMesh
var _material_do_raio: StandardMaterial3D
var _material_do_raio_do_proximo: StandardMaterial3D


func _init() -> void:
	for nivel in ALTURAS.size():
		_materiais.append(_material(CORES[nivel]))
	_material_do_raio = _material(COR_DO_RAIO, true)
	_material_do_raio_do_proximo = _material(COR_DO_RAIO_DO_PROXIMO, true)
	_malha_do_raio = _novo_disco()
	_raio = _nova_peca("Raio", _malha_do_raio, _material_do_raio)
	_malha_do_raio_do_proximo = _novo_disco()
	_raio_do_proximo = _nova_peca("RaioDoProximo", _malha_do_raio_do_proximo, _material_do_raio_do_proximo)
	for par in [[_raio, COR_DO_ARO], [_raio_do_proximo, COR_DO_ARO_DO_PROXIMO]]:
		var aro := ContornoEscuro.em(par[0], null, ContornoEscuro.material(par[1]),
				ESPESSURA / 2.0 + DesenhoDaSelecao.FOLGA_DO_ARO)
		aro.name = "Aro"


## Altura da torre no nível; acima do último, a do último.
static func altura_do_nivel(nivel: int) -> float:
	return ALTURAS[clampi(nivel, 0, ALTURAS.size() - 1)]


## Só mexe na peça (e na malha dela) quando a torre mudou de nível ou de ponto.
func atualizar(torres: Array[Torre]) -> void:
	for i in torres.size():
		var torre := torres[i]
		var nivel := clampi(torre.nivel, 0, ALTURAS.size() - 1)
		var peca := _peca(i)
		if _niveis[i] != nivel:
			_niveis[i] = nivel
			_alturas[i] = ALTURAS[nivel]
			(peca.mesh as CylinderMesh).height = _alturas[i]
			_regeracoes += 1
			peca.material_override = _materiais[nivel]
		if _pontos[i] != torre.pos:
			_pontos[i] = torre.pos
			peca.position = Vector3(torre.pos.x, _alturas[i] / 2.0, torre.pos.y)
		elif not is_equal_approx(peca.position.y, _alturas[i] / 2.0):
			peca.position.y = _alturas[i] / 2.0
		if not peca.visible:
			peca.visible = true
	for i in range(torres.size(), _pecas.size()):
		if _pecas[i].visible:
			_pecas[i].visible = false


## Mostra o raio da torre e, se houver, o do próximo nível (`raio_do_proximo` 0 = não há).
## Só mexe na malha quando o raio mudou.
func mostrar_raio(centro_no_mapa: Vector2, raio: float, raio_do_proximo: float = 0.0) -> void:
	_raio_pintado = _pintar_disco(_raio, _malha_do_raio, centro_no_mapa, raio, Y_DO_RAIO, _raio_pintado)
	if raio_do_proximo > 0.0:
		_raio_do_proximo_pintado = _pintar_disco(_raio_do_proximo, _malha_do_raio_do_proximo, centro_no_mapa,
				raio_do_proximo, Y_DO_RAIO_DO_PROXIMO, _raio_do_proximo_pintado)
	elif _raio_do_proximo.visible:
		_raio_do_proximo.visible = false


func esconder_raio() -> void:
	_raio.visible = false
	_raio_do_proximo.visible = false


func regeracoes() -> int:
	return _regeracoes


func pecas_visiveis() -> int:
	var total := 0
	for peca in _pecas:
		if peca.visible:
			total += 1
	return total


func posicao_da_peca(indice: int) -> Vector2:
	return Vector2(_pecas[indice].position.x, _pecas[indice].position.z)


func altura_da_peca(indice: int) -> float:
	return _alturas[indice]


func cor_da_peca(indice: int) -> Color:
	return (_pecas[indice].material_override as StandardMaterial3D).albedo_color


func raio_da_peca(indice: int) -> float:
	return (_pecas[indice].mesh as CylinderMesh).top_radius


func raio_visivel() -> bool:
	return _raio.visible


func raio_mostrado() -> float:
	return _malha_do_raio.top_radius


func raio_do_proximo_visivel() -> bool:
	return _raio_do_proximo.visible


func raio_do_proximo_mostrado() -> float:
	return _malha_do_raio_do_proximo.top_radius


func centro_do_raio() -> Vector2:
	return Vector2(_raio.position.x, _raio.position.z)


func cor_do_raio() -> Color:
	return _material_do_raio.albedo_color


func cor_do_raio_do_proximo() -> Color:
	return _material_do_raio_do_proximo.albedo_color


func _peca(indice: int) -> MeshInstance3D:
	while _pecas.size() <= indice:
		var malha := CylinderMesh.new()
		malha.top_radius = RAIO_DA_TORRE
		malha.bottom_radius = RAIO_DA_TORRE
		malha.radial_segments = 24
		malha.rings = 1
		var peca := _nova_peca("Torre%d" % _pecas.size(), malha, _materiais[0])
		peca.visible = true
		_pecas.append(peca)
		_alturas.append(0.0)
		_niveis.append(-1)
		_pontos.append(Vector2.INF)
	return _pecas[indice]


func _nova_peca(nome: String, malha: Mesh, material: Material) -> MeshInstance3D:
	var peca := MeshInstance3D.new()
	peca.name = nome
	peca.mesh = malha
	peca.material_override = material
	peca.visible = false
	add_child(peca)
	return peca


func _novo_disco() -> CylinderMesh:
	var malha := CylinderMesh.new()
	malha.height = ESPESSURA
	malha.radial_segments = SEGMENTOS_DO_DISCO
	malha.rings = 1
	return malha


## Devolve o raio pintado.
func _pintar_disco(peca: MeshInstance3D, malha: CylinderMesh, centro: Vector2, raio: float, y: float,
		raio_pintado: float) -> float:
	if not is_equal_approx(raio_pintado, raio):
		malha.top_radius = raio
		malha.bottom_radius = raio
		(peca.get_node("Aro") as MeshInstance3D).mesh = ContornoEscuro.anel(
				maxf(raio - DesenhoDaSelecao.LARGURA_DO_ARO, 0.0), raio)
		_regeracoes += 1
	var posicao := Vector3(centro.x, y, centro.y)
	if peca.position != posicao:
		peca.position = posicao
	if not peca.visible:
		peca.visible = true
	return raio


func _material(cor: Color, translucido := false) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if translucido:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = cor
	return material
