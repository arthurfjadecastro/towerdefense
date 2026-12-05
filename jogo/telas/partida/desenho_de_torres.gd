class_name DesenhoDeTorres
extends Node3D
## Mostra as torres construídas (GDD §9) e o raio da que está com o card aberto. A altura e a cor
## da torre mostram o nível: é a "mudança visual" que o GDD §13 pede a cada evolução. Mesmo molde
## do `DesenhoDeTropas`: uma peça por torre, reaproveitada; as que sobram ficam escondidas. Sem
## MultiMesh (ver `DesenhoDeInimigos`); materiais sem luz.

const RAIO_DA_TORRE := 1.2
## Altura e cor por nível (base, 1ª e 2ª evolução). Nível acima do último usa o último.
const ALTURAS := [3.0, 4.0, 5.0]
const CORES := [Color(0.55, 0.5, 0.42), Color(0.6, 0.52, 0.36), Color(0.68, 0.55, 0.28)]
const COR_DO_RAIO := Color(1, 1, 1, 0.18)
## O raio do próximo nível é um disco mais claro e levemente quente, sob o do nível atual.
const COR_DO_RAIO_DO_PROXIMO := Color(1, 0.97, 0.75, 0.16)
const ESPESSURA := 0.02
## Acima das rotas (0,01), do círculo do castelo (0,012) e do raio da tropa (0,04); abaixo do caminho (0,06).
const Y_DO_RAIO_DO_PROXIMO := 0.045
const Y_DO_RAIO := 0.05
const SEGMENTOS_DO_DISCO := 48

var _pecas: Array[MeshInstance3D] = []
var _alturas: Array[float] = []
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


func atualizar(torres: Array[Torre]) -> void:
	for i in torres.size():
		var torre := torres[i]
		var nivel := mini(torre.nivel, ALTURAS.size() - 1)
		var peca := _peca(i)
		var altura: float = ALTURAS[nivel]
		(peca.mesh as CylinderMesh).height = altura
		_alturas[i] = altura
		peca.position = Vector3(torre.pos.x, altura / 2.0, torre.pos.y)
		peca.material_override = _materiais[nivel]
		peca.visible = true
	for i in range(torres.size(), _pecas.size()):
		_pecas[i].visible = false


## Mostra o raio da torre e, se houver, o do próximo nível (`raio_do_proximo` 0 = não há).
func mostrar_raio(centro_no_mapa: Vector2, raio: float, raio_do_proximo: float = 0.0) -> void:
	_pintar_disco(_raio, _malha_do_raio, centro_no_mapa, raio, Y_DO_RAIO)
	if raio_do_proximo > 0.0:
		_pintar_disco(_raio_do_proximo, _malha_do_raio_do_proximo, centro_no_mapa, raio_do_proximo, Y_DO_RAIO_DO_PROXIMO)
	else:
		_raio_do_proximo.visible = false


func esconder_raio() -> void:
	_raio.visible = false
	_raio_do_proximo.visible = false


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


func _pintar_disco(peca: MeshInstance3D, malha: CylinderMesh, centro: Vector2, raio: float, y: float) -> void:
	malha.top_radius = raio
	malha.bottom_radius = raio
	peca.position = Vector3(centro.x, y, centro.y)
	peca.visible = true


func _material(cor: Color, translucido := false) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if translucido:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = cor
	return material
