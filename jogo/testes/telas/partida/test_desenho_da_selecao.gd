extends GutTest

var desenho: DesenhoDaSelecao


func before_each() -> void:
	desenho = add_child_autofree(DesenhoDaSelecao.new())


func test_comeca_sem_nada_visivel() -> void:
	assert_false(desenho.raio_visivel())
	assert_false(desenho.caminho_visivel())
	assert_eq(desenho.pontos_do_caminho().size(), 0)


func test_mostrar_e_esconder_o_raio() -> void:
	desenho.mostrar_raio(Vector2(3, -4), 7.0)
	assert_true(desenho.raio_visivel())
	assert_eq(desenho.raio_mostrado(), 7.0)
	assert_eq(desenho.centro_do_raio(), Vector2(3, -4))
	desenho.esconder_raio()
	assert_false(desenho.raio_visivel())


func test_o_raio_e_um_disco_translucido_no_chao() -> void:
	desenho.mostrar_raio(Vector2(3, -4), 7.0)
	var disco: MeshInstance3D = desenho.get_node("Raio")
	assert_eq(disco.position.x, 3.0)
	assert_eq(disco.position.z, -4.0)
	assert_gt(disco.position.y, VistaDoMapa.Y_DA_BORDA_DO_CASTELO, "acima da área do castelo e da borda dela")
	var material := disco.material_override as StandardMaterial3D
	# O véu é o miolo da malha (com o aro, #255), a cor por vértice.
	assert_true(ContornoEscuro.cor_do_miolo(disco.mesh).is_equal_approx(ContornoEscuro.em_8_bits(Color(1, 1, 1, 0.22))))
	assert_eq(material.shading_mode, BaseMaterial3D.SHADING_MODE_UNSHADED)
	assert_ne(material.transparency, BaseMaterial3D.TRANSPARENCY_DISABLED)


## Mudou em 12/12/2026, pedido do John (#264): o caminho é tracejado, não uma faixa amarela; antes uma
## faixa amarela translúcida de 0,4 por trecho, depois traços brancos de `TRACO_DO_CAMINHO` com vãos de
## `VAO_DO_CAMINHO`, seguindo os trechos.
func test_o_caminho_e_tracejado_em_branco_ao_longo_dos_pontos() -> void:
	var pontos := PackedVector2Array([Vector2(0, -7), Vector2(0, -5), Vector2(-5, 0)])
	desenho.mostrar_caminho(pontos)
	assert_true(desenho.caminho_visivel())
	assert_eq(desenho.pontos_do_caminho(), pontos)
	var tracos := _tracos_visiveis()
	var comprimento := 2.0 + Vector2(0, -5).distance_to(Vector2(-5, 0))
	var passo := DesenhoDaSelecao.TRACO_DO_CAMINHO + DesenhoDaSelecao.VAO_DO_CAMINHO
	assert_eq(tracos.size(), floori((comprimento + DesenhoDaSelecao.VAO_DO_CAMINHO) / passo), "um traço a cada traço e vão")
	var caixa := tracos[0].mesh.get_aabb()
	assert_almost_eq(caixa.size.z, DesenhoDaSelecao.TRACO_DO_CAMINHO + 2.0 * ContornoEscuro.LARGURA, 0.001, "o traço e o contorno das pontas, sem escala")
	assert_eq(tracos[0].scale, Vector3.ONE)
	assert_almost_eq(tracos[0].position.x, 0.0, 0.001, "o primeiro no primeiro trecho")
	assert_almost_eq(tracos[0].position.z, -7.0 + DesenhoDaSelecao.TRACO_DO_CAMINHO / 2.0, 0.001)
	var miolo := ContornoEscuro.cor_do_miolo(tracos[0].mesh)
	assert_true(miolo.is_equal_approx(ContornoEscuro.em_8_bits(DesenhoDaSelecao.COR_DO_CAMINHO)), "o branco do traço")
	assert_gt(miolo.b, 0.9, "não é amarelo")
	for traco in tracos:
		var no_mapa := Vector2(traco.position.x, traco.position.z)
		var perto := minf(Geometry2D.get_closest_point_to_segment(no_mapa, pontos[0], pontos[1]).distance_to(no_mapa),
				Geometry2D.get_closest_point_to_segment(no_mapa, pontos[1], pontos[2]).distance_to(no_mapa))
		assert_lt(perto, 0.001, "cada traço em cima do caminho")


func test_esconder_o_caminho_e_mostrar_outro_menor_reaproveita_as_pecas() -> void:
	desenho.mostrar_caminho(PackedVector2Array([Vector2(0, 0), Vector2(10, 0)]))
	var antes := desenho.get_node("Caminho").get_child_count()
	desenho.mostrar_caminho(PackedVector2Array([Vector2(0, 0), Vector2(3, 0)]))
	assert_eq(desenho.get_node("Caminho").get_child_count(), antes, "nenhuma peça nova")
	assert_lt(_tracos_visiveis().size(), antes)
	desenho.esconder_caminho()
	assert_false(desenho.caminho_visivel())
	assert_eq(desenho.pontos_do_caminho().size(), 0)
	for filho in desenho.get_node("Caminho").get_children():
		assert_false(filho.visible)


func _tracos_visiveis() -> Array[MeshInstance3D]:
	var tracos: Array[MeshInstance3D] = []
	for filho in desenho.get_node("Caminho").get_children():
		if filho.visible and filho.name.begins_with("Faixa"):
			tracos.append(filho)
	return tracos


func test_caminho_de_um_ponto_so_nao_aparece() -> void:
	desenho.mostrar_caminho(PackedVector2Array([Vector2(1, 1)]))
	assert_false(desenho.caminho_visivel())


func test_o_mesmo_raio_e_centro_nao_regeram_a_malha_nem_movem_o_disco() -> void:
	desenho.mostrar_raio(Vector2(3, -4), 7.0)
	var malhas := desenho.regeracoes_do_raio()
	var posicoes := desenho.reposicionamentos_do_raio()
	for _i in 10:
		desenho.mostrar_raio(Vector2(3, -4), 7.0)
	assert_eq(desenho.regeracoes_do_raio(), malhas, "nada mudou: malha intacta")
	assert_eq(desenho.reposicionamentos_do_raio(), posicoes, "nada mudou: disco parado")
	assert_true(desenho.raio_visivel())


func test_raio_novo_regera_so_a_malha_e_centro_novo_move_so_o_disco() -> void:
	desenho.mostrar_raio(Vector2(3, -4), 7.0)
	var malhas := desenho.regeracoes_do_raio()
	var posicoes := desenho.reposicionamentos_do_raio()
	desenho.mostrar_raio(Vector2(3, -4), 9.0)
	assert_eq(desenho.regeracoes_do_raio(), malhas + 1)
	assert_eq(desenho.reposicionamentos_do_raio(), posicoes)
	assert_eq(desenho.raio_mostrado(), 9.0)
	desenho.mostrar_raio(Vector2(5, 6), 9.0)
	assert_eq(desenho.regeracoes_do_raio(), malhas + 1)
	assert_eq(desenho.reposicionamentos_do_raio(), posicoes + 1)
	assert_eq(desenho.centro_do_raio(), Vector2(5, 6))


func test_esconder_e_mostrar_de_novo_o_mesmo_raio_volta_a_aparecer() -> void:
	desenho.mostrar_raio(Vector2(3, -4), 7.0)
	desenho.esconder_raio()
	desenho.mostrar_raio(Vector2(3, -4), 7.0)
	assert_true(desenho.raio_visivel())
