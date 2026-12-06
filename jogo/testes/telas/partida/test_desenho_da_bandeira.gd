extends "res://testes/apoio/base_de_tela.gd"

const Fabrica := preload("res://testes/apoio/fabrica.gd")
const CENA := preload("res://telas/partida/tela_partida.tscn")


func _montar() -> TelaPartida:
	var vp := SubViewport.new()
	vp.size = Vector2i(1080, 1920)
	add_child_autofree(vp)
	var tela: TelaPartida = CENA.instantiate()
	tela.configurar_fase(Fabrica.fase_de_teste())
	vp.add_child(tela)
	tela.set_process(false)
	await wait_process_frames(1)
	return tela


func test_a_bandeira_fica_no_ponto_dado() -> void:
	var desenho: DesenhoDaBandeira = add_child_autofree(DesenhoDaBandeira.new())
	desenho.atualizar(Vector2(3, -4))
	assert_eq(desenho.posicao(), Vector3(3, 0, -4))


func test_a_bandeira_e_um_mastro_e_um_pano_amarelos() -> void:
	var desenho: DesenhoDaBandeira = add_child_autofree(DesenhoDaBandeira.new())
	assert_eq(desenho.get_child_count(), 2)
	for peca: MeshInstance3D in desenho.get_children():
		assert_eq((peca.material_override as StandardMaterial3D).albedo_color, Color(0.95, 0.85, 0.2))
	assert_eq(((desenho.get_child(0) as MeshInstance3D).mesh as BoxMesh).size, Vector3(0.15, 3, 0.15))
	assert_eq(((desenho.get_child(1) as MeshInstance3D).mesh as BoxMesh).size, Vector3(1.2, 0.8, 0.1))


func test_na_tela_a_bandeira_comeca_no_portao() -> void:
	var tela := await _montar()
	assert_eq(tela.desenho_da_bandeira.posicao(), Vector3(0, 0, 0))


func test_na_tela_mover_a_bandeira_muda_o_desenho_no_proximo_quadro() -> void:
	var tela := await _montar()
	tela.partida.mover_bandeira(Vector2(2, -15))
	tela._process(0.0)
	var posicao := tela.desenho_da_bandeira.posicao()
	assert_almost_eq(posicao.x, 0.0, 0.001)
	assert_almost_eq(posicao.z, -15.0, 0.001)


func test_so_grava_a_posicao_quando_a_bandeira_se_move() -> void:
	var desenho: DesenhoDaBandeira = add_child_autofree(DesenhoDaBandeira.new())
	desenho.atualizar(Vector2(4, -6))
	var antes := desenho.posicoes_gravadas()
	for _i in 10:
		desenho.atualizar(Vector2(4, -6))
	assert_eq(desenho.posicoes_gravadas(), antes)
	desenho.atualizar(Vector2(5, -6))
	assert_eq(desenho.posicoes_gravadas(), antes + 1)
	assert_eq(desenho.posicao(), Vector3(5, 0, -6))
