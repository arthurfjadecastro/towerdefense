extends GutTest

const Fabrica := preload("res://testes/apoio/fabrica.gd")

var desenho: DesenhoDeTorres


func before_each() -> void:
	desenho = add_child_autofree(DesenhoDeTorres.new())


func _torre(ponto: int, nivel: int, pos: Vector2) -> Torre:
	var torre := Torre.new()
	torre.ponto = ponto
	torre.nivel = nivel
	torre.pos = pos
	return torre


func _lista(torres: Array) -> Array[Torre]:
	var lista: Array[Torre] = []
	for torre in torres:
		lista.append(torre)
	return lista


func test_sem_torres_nao_ha_peca() -> void:
	desenho.atualizar(_lista([]))
	assert_eq(desenho.pecas_visiveis(), 0)


func test_a_torre_do_nivel_base_tem_4_8_u_de_altura_e_a_cor_do_nivel() -> void:
	desenho.atualizar(_lista([_torre(0, 0, Vector2(-10, -10))]))
	assert_eq(desenho.pecas_visiveis(), 1)
	assert_eq(desenho.posicao_da_peca(0), Vector2(-10, -10))
	# Mudou em 13/12/2026, pedido do John (#264: a torre parecia pequena perto dos arqueiros do topo): a
	# torre desenhada 1,6 vez maior (`DesenhoDeTorres.ESCALA_DA_TORRE`); alturas antes 3, 4 e 5, depois 4,8, 6,4 e 8.
	assert_almost_eq(desenho.altura_da_peca(0), 4.8, 0.001)
	assert_eq(desenho.cor_da_peca(0), Color(0.36, 0.3, 0.24))
	assert_almost_eq(desenho.raio_da_peca(0), 1.2, 0.001)


## Mudou em 13/12/2026, pedido do John (#264: a torre parecia pequena perto dos arqueiros do topo): a
## torre desenhada 1,6 vez maior (`DesenhoDeTorres.ESCALA_DA_TORRE`); alturas antes 3, 4 e 5, depois 4,8,
## 6,4 e 8.
func test_cada_nivel_tem_a_sua_altura_e_a_sua_cor() -> void:
	var esperado := [
		[0, 4.8, Color(0.36, 0.3, 0.24)],
		[1, 6.4, Color(0.52, 0.36, 0.16)],
		[2, 8.0, Color(0.8, 0.6, 0.14)],
	]
	for linha in esperado:
		desenho.atualizar(_lista([_torre(0, linha[0], Vector2(10, -10))]))
		assert_eq(desenho.pecas_visiveis(), 1, "nível %d" % linha[0])
		assert_almost_eq(desenho.altura_da_peca(0), linha[1], 0.001, "altura do nível %d" % linha[0])
		assert_eq(desenho.cor_da_peca(0), linha[2], "cor do nível %d" % linha[0])
		assert_eq(desenho.posicao_da_peca(0), Vector2(10, -10))


func test_a_peca_apoia_a_base_no_chao() -> void:
	desenho.atualizar(_lista([_torre(0, 2, Vector2(3, 4))]))
	var peca: MeshInstance3D = desenho.get_node("Torre0")
	assert_almost_eq(peca.position.y - desenho.altura_da_peca(0) / 2.0, 0.0, 0.001)


func test_duas_torres_sao_duas_pecas_cada_uma_no_seu_ponto() -> void:
	desenho.atualizar(_lista([_torre(0, 1, Vector2(-10, -10)), _torre(1, 2, Vector2(10, -10))]))
	assert_eq(desenho.pecas_visiveis(), 2)
	assert_eq(desenho.posicao_da_peca(0), Vector2(-10, -10))
	# Mudou em 13/12/2026, pedido do John (#264: a torre parecia pequena perto dos arqueiros do topo): a
	# torre desenhada 1,6 vez maior (`DesenhoDeTorres.ESCALA_DA_TORRE`); alturas antes 3, 4 e 5, depois 4,8, 6,4 e 8.
	assert_almost_eq(desenho.altura_da_peca(0), 6.4, 0.001)
	assert_eq(desenho.posicao_da_peca(1), Vector2(10, -10))
	assert_almost_eq(desenho.altura_da_peca(1), 8.0, 0.001)


func test_as_pecas_sao_reaproveitadas_e_as_que_sobram_ficam_escondidas() -> void:
	desenho.atualizar(_lista([_torre(0, 0, Vector2(-10, -10)), _torre(1, 0, Vector2(10, -10))]))
	var filhos := desenho.get_child_count()
	desenho.atualizar(_lista([_torre(0, 0, Vector2(-10, -10))]))
	assert_eq(desenho.pecas_visiveis(), 1)
	desenho.atualizar(_lista([_torre(0, 0, Vector2(-10, -10)), _torre(1, 0, Vector2(10, -10))]))
	assert_eq(desenho.pecas_visiveis(), 2)
	assert_eq(desenho.get_child_count(), filhos, "nenhuma peça nova")


func test_o_raio_so_aparece_quando_mandado() -> void:
	assert_false(desenho.raio_visivel())
	assert_false(desenho.raio_do_proximo_visivel())
	desenho.mostrar_raio(Vector2(-10, -10), 12.0)
	assert_true(desenho.raio_visivel())
	assert_false(desenho.raio_do_proximo_visivel(), "sem próximo nível")
	assert_almost_eq(desenho.raio_mostrado(), 12.0, 0.001)
	assert_eq(desenho.centro_do_raio(), Vector2(-10, -10))
	desenho.esconder_raio()
	assert_false(desenho.raio_visivel())


func test_o_raio_do_proximo_nivel_e_um_segundo_disco() -> void:
	desenho.mostrar_raio(Vector2(10, -10), 12.0, 14.0)
	assert_true(desenho.raio_visivel())
	assert_true(desenho.raio_do_proximo_visivel())
	assert_almost_eq(desenho.raio_mostrado(), 12.0, 0.001)
	assert_almost_eq(desenho.raio_do_proximo_mostrado(), 14.0, 0.001)
	desenho.mostrar_raio(Vector2(10, -10), 14.0)
	assert_false(desenho.raio_do_proximo_visivel(), "o segundo some quando não há próximo")
	desenho.mostrar_raio(Vector2(10, -10), 12.0, 14.0)
	desenho.esconder_raio()
	assert_false(desenho.raio_do_proximo_visivel())


func test_o_raio_e_o_translucido_da_especificacao() -> void:
	assert_eq(desenho.cor_do_raio(), Color(1, 1, 1, 0.18))
	assert_gt(desenho.cor_do_raio_do_proximo().get_luminance(), 0.9, "mais claro")


func test_sem_mudanca_nenhuma_malha_e_regerada_por_quadro() -> void:
	var torres := _lista([_torre(0, 1, Vector2(-10, -10)), _torre(1, 2, Vector2(10, -10))])
	desenho.atualizar(torres)
	desenho.mostrar_raio(Vector2(-10, -10), 12.0, 14.0)
	var antes := desenho.regeracoes()
	for _i in 10:
		desenho.atualizar(torres)
		desenho.mostrar_raio(Vector2(-10, -10), 12.0, 14.0)
	assert_eq(desenho.regeracoes(), antes)


func test_so_a_torre_que_mudou_de_nivel_regera_a_malha() -> void:
	var torres := _lista([_torre(0, 0, Vector2(-10, -10)), _torre(1, 0, Vector2(10, -10))])
	desenho.atualizar(torres)
	var antes := desenho.regeracoes()
	torres[0].nivel = 1
	desenho.atualizar(torres)
	assert_eq(desenho.regeracoes(), antes + 1)
	# Mudou em 13/12/2026, pedido do John (#264: a torre parecia pequena perto dos arqueiros do topo): a
	# torre desenhada 1,6 vez maior (`DesenhoDeTorres.ESCALA_DA_TORRE`); alturas antes 3, 4 e 5, depois 4,8, 6,4 e 8.
	assert_almost_eq(desenho.altura_da_peca(0), 6.4, 0.001)
	desenho.mostrar_raio(Vector2(-10, -10), 12.0)
	var com_raio := desenho.regeracoes()
	desenho.mostrar_raio(Vector2(-10, -10), 14.0)
	assert_eq(desenho.regeracoes(), com_raio + 1, "raio novo regera só o disco dele")


func test_a_altura_do_nivel_e_publica_para_a_vista() -> void:
	# Mudou em 13/12/2026, pedido do John (#264: a torre parecia pequena perto dos arqueiros do topo): a
	# torre desenhada 1,6 vez maior (`DesenhoDeTorres.ESCALA_DA_TORRE`); alturas antes 3, 4 e 5, depois 4,8, 6,4 e 8.
	assert_almost_eq(DesenhoDeTorres.altura_do_nivel(0), 4.8, 0.001)
	assert_almost_eq(DesenhoDeTorres.altura_do_nivel(2), 8.0, 0.001)
	assert_almost_eq(DesenhoDeTorres.altura_do_nivel(7), 8.0, 0.001, "acima do último usa o último")
