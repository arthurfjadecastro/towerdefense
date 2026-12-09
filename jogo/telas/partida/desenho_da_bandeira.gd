class_name DesenhoDaBandeira
extends Node3D
## A bandeira de reunião (GDD §5.2): um disco amarelo no chão, no molde do marco do portão, e um mastro
## com o pano no alto. Provisório no visual. A origem do nó fica no chão, no pé do mastro.
##
## Desde o #200 ela é tocada no mapa (entra no modo bandeira) e por isso é maior: o mastro e o pano ficam
## virados para a câmera, como os sprites, para a altura deles na tela não encolher com a inclinação da
## câmera. Com uma tropa de 10 parada no ponto dela, o pano fica acima das cabeças e do número da tropa, e
## é ele que pega o toque (`area_do_pano_na_tela`, com a folga e o lado mínimo do `AlvoDoToque`). As peças
## viradas ficam no pé do mastro e o desenho vem na malha (`center_offset`): virar para a câmera gira em
## volta da origem da peça, então o deslocamento também segue os eixos dela.

const COR := Color(0.95, 0.85, 0.2)
## No modo bandeira o disco fica maior e a bandeira inteira mais clara, enquanto o próximo toque no
## chão põe a bandeira (com tropas paradas em cima, o disco quase não aparece; o pano, sim).
const COR_REALCADA := Color(1.0, 0.97, 0.72)
const FATOR_DO_REALCE := 1.5
const RAIO_DO_DISCO := 1.2
const ESPESSURA_DO_DISCO := 0.02
## Por cima do marco do portão (`VistaDoMapa.Y_DO_MARCO_DO_PORTAO`), onde a bandeira começa.
const Y_DO_DISCO := 0.09
## Em u, ao longo dos eixos da câmera. O pano começa 3,2 u acima do pé: o número da tropa parada ali
## termina uns 74 px acima do pé (cerca de 2,8 u na escala do portão).
const LARGURA_DO_MASTRO := 0.2
const ALTURA_DO_MASTRO := 5.7
const PANO := Vector2(3.4, 2.5)

var disco: MeshInstance3D
var mastro: MeshInstance3D
var pano: MeshInstance3D

var _posicoes_gravadas := 0
var _realcada := false
## Um por peça (disco, mastro e pano), para o realce clarear os três.
var _materiais: Array[StandardMaterial3D] = []


func _init() -> void:
	var cilindro := CylinderMesh.new()
	cilindro.top_radius = RAIO_DO_DISCO
	cilindro.bottom_radius = RAIO_DO_DISCO
	cilindro.height = ESPESSURA_DO_DISCO
	cilindro.radial_segments = 32
	cilindro.rings = 1
	disco = _peca("Disco", cilindro, _material(false))
	disco.position.y = Y_DO_DISCO
	mastro = _peca("Mastro", _quadro(Vector2(LARGURA_DO_MASTRO, ALTURA_DO_MASTRO),
			Vector3(0, ALTURA_DO_MASTRO / 2.0, 0)), _material(true))
	var material_do_pano := _material(true)
	# O pano é o alvo do toque: fica sempre à vista, como o número das tropas, mesmo com um inimigo atrás.
	material_do_pano.no_depth_test = true
	pano = _peca("Pano", _quadro(PANO, Vector3(LARGURA_DO_MASTRO / 2.0 + PANO.x / 2.0, ALTURA_DO_MASTRO - PANO.y / 2.0, 0)),
			material_do_pano)


## Só grava a posição quando a bandeira se moveu.
func atualizar(ponto_do_mapa: Vector2) -> void:
	var nova := Vector3(ponto_do_mapa.x, 0.0, ponto_do_mapa.y)
	if position != nova:
		position = nova
		_posicoes_gravadas += 1


## No modo bandeira o disco cresce e a bandeira clareia; fora dele volta. Só mexe quando muda.
func realcar(ligado: bool) -> void:
	if ligado == _realcada:
		return
	_realcada = ligado
	disco.scale = Vector3(FATOR_DO_REALCE, 1.0, FATOR_DO_REALCE) if ligado else Vector3.ONE
	for material in _materiais:
		material.albedo_color = COR_REALCADA if ligado else COR


func realcada() -> bool:
	return _realcada


func raio_do_disco() -> float:
	return RAIO_DO_DISCO * disco.scale.x


## Quantas vezes a posição foi gravada (os testes conferem).
func posicoes_gravadas() -> int:
	return _posicoes_gravadas


func posicao() -> Vector3:
	return position


## O retângulo, na tela, do pano da bandeira em `ponto_do_mapa`, visto por `camera`. É a área do toque
## na bandeira (o roteador soma a folga e o lado mínimo do `AlvoDoToque`).
static func area_do_pano_na_tela(ponto_do_mapa: Vector2, camera: Camera3D) -> Rect2:
	return _virado_na_tela(ponto_do_mapa, camera, Vector2(LARGURA_DO_MASTRO / 2.0, ALTURA_DO_MASTRO - PANO.y),
			Vector2(LARGURA_DO_MASTRO / 2.0 + PANO.x, ALTURA_DO_MASTRO))


static func area_do_mastro_na_tela(ponto_do_mapa: Vector2, camera: Camera3D) -> Rect2:
	return _virado_na_tela(ponto_do_mapa, camera, Vector2(-LARGURA_DO_MASTRO / 2.0, 0.0),
			Vector2(LARGURA_DO_MASTRO / 2.0, ALTURA_DO_MASTRO))


## O retângulo, na tela, que envolve o disco no chão (o realçado, se `realcado`).
static func area_do_disco_na_tela(ponto_do_mapa: Vector2, camera: Camera3D, realcado := false) -> Rect2:
	var raio := RAIO_DO_DISCO * (FATOR_DO_REALCE if realcado else 1.0)
	var area := Rect2()
	for passo in VistaDoMapa.LADOS_DO_DISCO:
		var angulo := TAU * passo / VistaDoMapa.LADOS_DO_DISCO
		var borda := ponto_do_mapa + Vector2(cos(angulo), sin(angulo)) * raio * VistaDoMapa.FATOR_DO_DISCO_CIRCUNSCRITO
		var na_tela := camera.unproject_position(Vector3(borda.x, Y_DO_DISCO, borda.y))
		area = Rect2(na_tela, Vector2.ZERO) if passo == 0 else area.expand(na_tela)
	return area


## Um retângulo virado para a câmera, com os cantos `de` e `ate` em u ao longo dos eixos dela (x para a
## direita, y para cima), a partir do pé do mastro: o mesmo que o desenho faz.
static func _virado_na_tela(ponto_do_mapa: Vector2, camera: Camera3D, de: Vector2, ate: Vector2) -> Rect2:
	var pe := Vector3(ponto_do_mapa.x, 0.0, ponto_do_mapa.y)
	var direita := camera.global_basis.x
	var cima := camera.global_basis.y
	var area := Rect2(camera.unproject_position(pe + direita * de.x + cima * de.y), Vector2.ZERO)
	for canto in [Vector2(ate.x, de.y), Vector2(de.x, ate.y), ate]:
		area = area.expand(camera.unproject_position(pe + direita * canto.x + cima * canto.y))
	return area


func _peca(nome: String, malha: PrimitiveMesh, material: StandardMaterial3D) -> MeshInstance3D:
	var peca := MeshInstance3D.new()
	peca.name = nome
	peca.mesh = malha
	peca.material_override = material
	# A caixa de corte é a da malha sem virar; virada, a peça se inclina para longe da câmera.
	peca.extra_cull_margin = ALTURA_DO_MASTRO
	add_child(peca)
	return peca


static func _quadro(tamanho: Vector2, centro: Vector3) -> QuadMesh:
	var quadro := QuadMesh.new()
	quadro.size = tamanho
	quadro.center_offset = centro
	return quadro


func _material(virado_para_a_camera: bool) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = COR
	if virado_para_a_camera:
		material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_materiais.append(material)
	return material
