extends GutTest

const ALTURAS := [1920, 2340, 2520, 1440]
const INCLINACAO := 58.0
const FOV := 30.0


func _pontos_da_praia() -> PackedVector3Array:
	var pontos := PackedVector3Array()
	for canto in [Vector2(-20, -36), Vector2(20, -36), Vector2(-20, 36), Vector2(20, 36)]:
		pontos.append(Vector3(canto.x, 0, canto.y))
	for p in [Vector2(-7, 27), Vector2(7, 27), Vector2(-7, 34), Vector2(7, 34)]:
		pontos.append(Vector3(p.x, 5, p.y))
	return pontos


func _montar(altura: int) -> Camera3D:
	var vp := SubViewport.new()
	vp.size = Vector2i(1080, altura)
	add_child_autofree(vp)
	var camera := Camera3D.new()
	vp.add_child(camera)
	return camera


func _caixa_na_tela(camera: Camera3D, pontos: PackedVector3Array) -> Rect2:
	var caixa := Rect2(camera.unproject_position(pontos[0]), Vector2.ZERO)
	for p in pontos:
		caixa = caixa.expand(camera.unproject_position(p))
	return caixa


func test_todos_os_pontos_cabem_na_area_em_todos_os_formatos() -> void:
	for altura in ALTURAS:
		var camera := _montar(altura)
		var area := Rect2(0, 200, 1080, altura - 320)
		var pontos := _pontos_da_praia()
		Enquadramento.ajustar(camera, pontos, area, INCLINACAO, FOV)
		assert_true(Enquadramento.cabe(camera, pontos, area), "cabe em %d" % altura)
		for p in pontos:
			assert_true(area.has_point(camera.unproject_position(p)), "%s dentro da área em %d" % [p, altura])


func test_o_mapa_nao_fica_minusculo() -> void:
	for altura in ALTURAS:
		var camera := _montar(altura)
		var area := Rect2(0, 200, 1080, altura - 320)
		var pontos := _pontos_da_praia()
		Enquadramento.ajustar(camera, pontos, area, INCLINACAO, FOV)
		var caixa := _caixa_na_tela(camera, pontos)
		var ocupa_largura := caixa.size.x >= area.size.x * 0.8
		var ocupa_altura := caixa.size.y >= area.size.y * 0.8
		assert_true(ocupa_largura or ocupa_altura, "ocupa 80%% da largura ou da altura em %d (caixa %s)" % [altura, caixa])


func test_cabe_recusa_ponto_fora_da_area() -> void:
	var camera := _montar(1920)
	var area := Rect2(0, 200, 1080, 1600)
	var pontos := _pontos_da_praia()
	Enquadramento.ajustar(camera, pontos, area, INCLINACAO, FOV)
	pontos.append(Vector3(500, 0, 0))
	assert_false(Enquadramento.cabe(camera, pontos, area))


func test_a_camera_fica_inclinada_como_pedido() -> void:
	var camera := _montar(1920)
	Enquadramento.ajustar(camera, _pontos_da_praia(), Rect2(0, 200, 1080, 1600), INCLINACAO, FOV)
	assert_almost_eq(camera.rotation_degrees.x, -INCLINACAO, 0.001)
	assert_almost_eq(camera.fov, FOV, 0.001)


func test_area_degenerada_nao_mexe_na_camera() -> void:
	var camera := _montar(1920)
	camera.global_position = Vector3(1, 2, 3)
	camera.global_rotation_degrees = Vector3(-10, 0, 0)
	camera.fov = 70.0
	Enquadramento.ajustar(camera, _pontos_da_praia(), Rect2(0, 200, 1080, 0), INCLINACAO, FOV)
	assert_push_warning("nenhuma posição da câmera")
	assert_eq(camera.global_position, Vector3(1, 2, 3))
	assert_almost_eq(camera.global_rotation_degrees.x, -10.0, 0.001)
	assert_almost_eq(camera.fov, 70.0, 0.001)
