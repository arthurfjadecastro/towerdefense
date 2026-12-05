class_name Enquadramento
extends RefCounted
## Posiciona a câmera da partida para o mapa inteiro caber na área livre da tela.

const PASSO_DO_ALVO := 0.5
const ALCANCE_DO_ALVO := 24.0
const DISTANCIA_MINIMA := 2.0
const DISTANCIA_MAXIMA := 600.0
const VOLTAS_DA_BUSCA := 24
## Entre posições quase tão próximas (até 4% mais longe), vale a mais centralizada.
const TOLERANCIA_DE_DISTANCIA := 1.04


## Posiciona a câmera, inclinada `inclinacao_graus` para baixo, o mais perto possível
## com todos os `pontos` do mundo dentro de `area` (em pixels da tela). Entre posições
## quase tão próximas (até 4% mais longe), fica a que centraliza melhor na vertical.
## A câmera precisa estar na árvore.
static func ajustar(camera: Camera3D, pontos: PackedVector3Array, area: Rect2,
		inclinacao_graus: float, fov_graus: float) -> void:
	if pontos.is_empty():
		return
	var transformacao_original := camera.global_transform
	var fov_original := camera.fov
	camera.fov = fov_graus
	camera.global_rotation_degrees = Vector3(-inclinacao_graus, 0.0, 0.0)
	var z_min := pontos[0].z
	var z_max := pontos[0].z
	for p in pontos:
		z_min = minf(z_min, p.z)
		z_max = maxf(z_max, p.z)
	var centro_z := (z_min + z_max) / 2.0

	var candidatos: Array[Vector3] = []  # (z, distância, desvio vertical do centro)
	var menor := INF
	var voltas := int(ALCANCE_DO_ALVO / PASSO_DO_ALVO)
	for k in range(-voltas, voltas + 1):
		var z := centro_z + k * PASSO_DO_ALVO
		if not _cabe_a(camera, pontos, area, z, DISTANCIA_MAXIMA):
			continue
		var perto := DISTANCIA_MINIMA
		var longe := DISTANCIA_MAXIMA
		if _cabe_a(camera, pontos, area, z, perto):
			longe = perto
		else:
			for _v in VOLTAS_DA_BUSCA:
				var meio := (perto + longe) / 2.0
				if _cabe_a(camera, pontos, area, z, meio):
					longe = meio
				else:
					perto = meio
		_posicionar(camera, z, longe)
		candidatos.append(Vector3(z, longe, _desvio_vertical(camera, pontos, area)))
		menor = minf(menor, longe)
	if candidatos.is_empty():
		camera.global_transform = transformacao_original
		camera.fov = fov_original
		push_warning("Enquadramento: nenhuma posição da câmera põe os pontos dentro da área %s." % area)
		return
	var melhor := Vector3(0.0, 0.0, INF)
	for c in candidatos:
		if c.y <= menor * TOLERANCIA_DE_DISTANCIA and c.z < melhor.z:
			melhor = c
	_posicionar(camera, melhor.x, melhor.y)


## Todos os pontos estão à frente da câmera e dentro da `area`.
static func cabe(camera: Camera3D, pontos: PackedVector3Array, area: Rect2) -> bool:
	for p in pontos:
		if camera.is_position_behind(p):
			return false
		if not area.has_point(camera.unproject_position(p)):
			return false
	return true


static func _posicionar(camera: Camera3D, z: float, distancia: float) -> void:
	camera.global_position = Vector3(0.0, 0.0, z) + camera.global_basis.z * distancia


static func _cabe_a(camera: Camera3D, pontos: PackedVector3Array, area: Rect2, z: float, distancia: float) -> bool:
	_posicionar(camera, z, distancia)
	return cabe(camera, pontos, area)


static func _desvio_vertical(camera: Camera3D, pontos: PackedVector3Array, area: Rect2) -> float:
	var topo := INF
	var base := -INF
	for p in pontos:
		var y := camera.unproject_position(p).y
		topo = minf(topo, y)
		base = maxf(base, y)
	return absf((topo + base) / 2.0 - (area.position.y + area.size.y / 2.0))
