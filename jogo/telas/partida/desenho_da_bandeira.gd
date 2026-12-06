class_name DesenhoDaBandeira
extends Node3D
## A bandeira de reunião (GDD §5.2): um mastro e um pano no topo, no ponto dela. Provisório
## no visual. A origem do nó fica no chão, no pé do mastro.

const COR := Color(0.95, 0.85, 0.2)
const MASTRO := Vector3(0.15, 3.0, 0.15)
const PANO := Vector3(1.2, 0.8, 0.1)

var _posicoes_gravadas := 0


func _init() -> void:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = COR
	_caixa(MASTRO, Vector3(0, MASTRO.y / 2.0, 0), material)
	_caixa(PANO, Vector3(MASTRO.x / 2.0 + PANO.x / 2.0, MASTRO.y - PANO.y / 2.0, 0), material)


## Só grava a posição quando a bandeira se moveu.
func atualizar(ponto_do_mapa: Vector2) -> void:
	var nova := Vector3(ponto_do_mapa.x, 0.0, ponto_do_mapa.y)
	if position != nova:
		position = nova
		_posicoes_gravadas += 1


## Quantas vezes a posição foi gravada (os testes conferem).
func posicoes_gravadas() -> int:
	return _posicoes_gravadas


func posicao() -> Vector3:
	return position


func _caixa(tamanho: Vector3, onde: Vector3, material: StandardMaterial3D) -> void:
	var malha := BoxMesh.new()
	malha.size = tamanho
	var peca := MeshInstance3D.new()
	peca.mesh = malha
	peca.material_override = material
	peca.position = onde
	add_child(peca)
