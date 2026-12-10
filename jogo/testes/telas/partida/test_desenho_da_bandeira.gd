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


## #200: um disco amarelo na base (no molde do marco do portão), um mastro e um pano. O mastro e o pano
## ficam virados para a câmera, como os sprites: na tela, a altura deles não encolhe com a inclinação da
## câmera. #225: a bandeira deixou de ser alvo de toque e o pano volta a cerca de metade do tamanho que
## o toque pedia (3,4 x 2,5 u): cerca de 1,7 x 1,25 u.
func test_a_bandeira_e_um_disco_um_mastro_e_um_pano_amarelos() -> void:
	assert_almost_eq(DesenhoDaBandeira.PANO.x, 1.7, 0.1, "a largura do pano, cerca de metade dos 3,4 u do #200")
	assert_almost_eq(DesenhoDaBandeira.PANO.y, 1.25, 0.1, "a altura do pano, cerca de metade dos 2,5 u do #200")
	var desenho: DesenhoDaBandeira = add_child_autofree(DesenhoDaBandeira.new())
	assert_eq(desenho.get_child_count(), 3)
	for peca: MeshInstance3D in [desenho.disco, desenho.mastro, desenho.pano]:
		assert_true(desenho.is_ancestor_of(peca))
		assert_eq(_cor_sem_alfa(peca), DesenhoDaBandeira.COR, peca.name)
	for peca: MeshInstance3D in [desenho.mastro, desenho.pano]:
		assert_eq((peca.material_override as StandardMaterial3D).billboard_mode, BaseMaterial3D.BILLBOARD_ENABLED)
		assert_eq(peca.position, Vector3.ZERO, "a peça fica no pé do mastro; o desenho vem na malha")
	assert_eq((desenho.mastro.mesh as QuadMesh).size, Vector2(DesenhoDaBandeira.LARGURA_DO_MASTRO, DesenhoDaBandeira.ALTURA_DO_MASTRO))
	assert_eq((desenho.pano.mesh as QuadMesh).size, DesenhoDaBandeira.PANO)
	assert_almost_eq((desenho.disco.mesh as CylinderMesh).top_radius, DesenhoDaBandeira.RAIO_DO_DISCO, 0.0001)
	assert_gt(desenho.disco.position.y, VistaDoMapa.Y_DO_MARCO_DO_PORTAO, "o disco fica por cima do marco do portão")
	assert_gt(DesenhoDaBandeira.ALTURA_DO_MASTRO, 2.0 * DesenhoDaBandeira.PANO.y, "o pano no alto do mastro")


## O realce fica para a prévia do arrasto (#225, Tarefa 2): nesta tela nada o liga ainda.
func test_realcar_aumenta_o_disco_clareia_a_bandeira_e_desfazer_volta() -> void:
	var desenho: DesenhoDaBandeira = add_child_autofree(DesenhoDaBandeira.new())
	desenho.realcar(true)
	assert_true(desenho.realcada())
	assert_almost_eq(desenho.raio_do_disco(), DesenhoDaBandeira.RAIO_DO_DISCO * DesenhoDaBandeira.FATOR_DO_REALCE, 0.0001)
	for peca: MeshInstance3D in [desenho.disco, desenho.mastro, desenho.pano]:
		assert_eq(_cor_sem_alfa(peca), DesenhoDaBandeira.COR_REALCADA, peca.name)
	desenho.realcar(false)
	assert_false(desenho.realcada())
	assert_almost_eq(desenho.raio_do_disco(), DesenhoDaBandeira.RAIO_DO_DISCO, 0.0001)
	for peca: MeshInstance3D in [desenho.disco, desenho.mastro, desenho.pano]:
		assert_eq(_cor_sem_alfa(peca), DesenhoDaBandeira.COR, peca.name)


## O pano na tela é o retângulo que o desenho ocupa: o canto de baixo à esquerda dele fica ao lado do
## mastro, a meia largura do mastro à direita do pé e a `ALTURA_DO_MASTRO - PANO.y` acima, ao longo dos
## eixos da câmera.
func test_a_area_do_pano_na_tela_segue_os_eixos_da_camera() -> void:
	var tela := await _montar()
	var camera := tela.vista.camera
	var ponto := Vector2(2, -15)
	var base := Vector3(ponto.x, 0, ponto.y)
	var direita := camera.global_basis.x
	var cima := camera.global_basis.y
	var de := camera.unproject_position(base + direita * DesenhoDaBandeira.LARGURA_DO_MASTRO / 2.0
			+ cima * (DesenhoDaBandeira.ALTURA_DO_MASTRO - DesenhoDaBandeira.PANO.y))
	var ate := camera.unproject_position(base + direita * (DesenhoDaBandeira.LARGURA_DO_MASTRO / 2.0 + DesenhoDaBandeira.PANO.x)
			+ cima * DesenhoDaBandeira.ALTURA_DO_MASTRO)
	var area := DesenhoDaBandeira.area_do_pano_na_tela(ponto, camera)
	assert_true(area.grow(0.5).has_point(de))
	assert_true(area.grow(0.5).has_point(ate))
	assert_almost_eq(area.size.x, absf(ate.x - de.x), 1.0)
	assert_almost_eq(area.size.y, absf(ate.y - de.y), 1.0)
	assert_lt(area.end.y, tela.vista.na_tela(ponto).y, "o pano fica acima do pé")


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


func _cor_sem_alfa(peca: MeshInstance3D) -> Color:
	var cor := (peca.material_override as StandardMaterial3D).albedo_color
	return Color(cor.r, cor.g, cor.b)


## O pano cobre o fim da rota do meio, logo acima do portão: semitransparente, para o que está atrás
## (inimigos chegando ao portão) continuar à vista. Um material só, sem uniforme por instância. O alfa
## fica no realce também; o mastro e o disco seguem opacos.
func test_o_pano_e_semitransparente_com_e_sem_realce() -> void:
	var desenho: DesenhoDaBandeira = add_child_autofree(DesenhoDaBandeira.new())
	for realce in [false, true, false]:
		desenho.realcar(realce)
		var material := desenho.pano.material_override as StandardMaterial3D
		assert_eq(material.transparency, BaseMaterial3D.TRANSPARENCY_ALPHA, "realce %s" % realce)
		assert_almost_eq(material.albedo_color.a, DesenhoDaBandeira.ALFA_DO_PANO, 0.001, "realce %s" % realce)
		assert_lt(material.albedo_color.a, 1.0)
		for peca: MeshInstance3D in [desenho.disco, desenho.mastro]:
			assert_eq((peca.material_override as StandardMaterial3D).albedo_color.a, 1.0, peca.name)
