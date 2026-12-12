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


func test_o_caminho_vira_uma_faixa_de_0_4_entre_os_pontos() -> void:
	var pontos := PackedVector2Array([Vector2(0, -7), Vector2(0, -5), Vector2(-5, 0)])
	desenho.mostrar_caminho(pontos)
	assert_true(desenho.caminho_visivel())
	assert_eq(desenho.pontos_do_caminho(), pontos)
	var faixas: Array[MeshInstance3D] = []
	for filho in desenho.get_node("Caminho").get_children():
		if filho.visible and filho.name.begins_with("Faixa"):
			faixas.append(filho)
	assert_eq(faixas.size(), 2)
	# A malha tem 1 u de comprimento (e o contorno dos lados, #255); a faixa a estica pela escala.
	var caixa := faixas[0].mesh.get_aabb()
	assert_almost_eq(caixa.size.x, 0.4 + 2.0 * ContornoEscuro.LARGURA, 0.001, "0,4 e o contorno dos dois lados")
	assert_almost_eq(caixa.size.y, 0.02, 0.001)
	assert_almost_eq(caixa.size.z * faixas[0].scale.z, 2.0, 0.001)
	assert_almost_eq(faixas[0].position.x, 0.0, 0.001)
	assert_almost_eq(faixas[0].position.z, -6.0, 0.001)
	assert_true(ContornoEscuro.cor_do_miolo(faixas[0].mesh).is_equal_approx(ContornoEscuro.em_8_bits(Color(1, 0.9, 0.2, 0.8))),
			"o amarelo translúcido de sempre")


func test_esconder_o_caminho_e_mostrar_outro_menor_reaproveita_as_pecas() -> void:
	desenho.mostrar_caminho(PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(2, 0), Vector2(3, 0)]))
	desenho.mostrar_caminho(PackedVector2Array([Vector2(0, 0), Vector2(5, 0)]))
	var visiveis := 0
	for filho in desenho.get_node("Caminho").get_children():
		if filho.visible and filho.name.begins_with("Faixa"):
			visiveis += 1
	assert_eq(visiveis, 1)
	desenho.esconder_caminho()
	assert_false(desenho.caminho_visivel())
	assert_eq(desenho.pontos_do_caminho().size(), 0)
	for filho in desenho.get_node("Caminho").get_children():
		assert_false(filho.visible)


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
