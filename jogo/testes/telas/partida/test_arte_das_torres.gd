extends GutTest
# A arte provisória das torres e da flecha (#264, pedido do John): um sprite por nível, cada um mais
# robusto (mais alto e mais largo); um arqueiro no topo, atrás do parapeito da frente, que faz o
# `atacar` a cada disparo virado para o alvo; e a flecha desenhada no lugar da caixa.

var desenho: DesenhoDeTorres


func before_each() -> void:
	desenho = add_child_autofree(DesenhoDeTorres.new())
	desenho.arte = ArteDasTorres.carregar()
	desenho.folhas = FolhasDasUnidades.padrao()
	desenho.folhas.carregar_todas()


func _torre(id: int, nivel: int, pos: Vector2) -> Torre:
	var torre := Torre.new()
	torre.id = id
	torre.nivel = nivel
	torre.pos = pos
	return torre


func _lista(torres: Array) -> Array[Torre]:
	var lista: Array[Torre] = []
	lista.assign(torres)
	return lista


func test_a_arte_tem_os_tres_niveis_cada_um_mais_alto_e_mais_largo() -> void:
	var arte := ArteDasTorres.carregar()
	assert_not_null(arte)
	assert_eq(arte.niveis(), 3)
	for nivel in range(1, 3):
		assert_gt(arte.corpos[nivel].get_height(), arte.corpos[nivel - 1].get_height(), "mais alta")
		assert_gt(arte.corpos[nivel].get_width(), arte.corpos[nivel - 1].get_width(), "mais larga")


func test_a_altura_desenhada_e_a_do_nivel() -> void:
	var arte := ArteDasTorres.carregar()
	var tamanho := desenho.folhas.tamanho_do_pixel_da_arte()
	for nivel in 3:
		assert_almost_eq(arte.alturas[nivel] * tamanho, DesenhoDeTorres.altura_do_nivel(nivel), 0.05)


func test_cada_torre_tem_corpo_arqueiro_e_parapeito_e_o_nivel_troca_a_arte() -> void:
	var torre := _torre(1, 0, Vector2(-10, -10))
	desenho.atualizar(_lista([torre]), 0.0)
	assert_eq(desenho.pecas_visiveis(), 1)
	assert_eq(desenho.posicao_da_peca(0), Vector2(-10, -10))
	assert_true(desenho.corpo_da_peca(0).visible)
	assert_true(desenho.arqueiro_da_peca(0).visible)
	assert_true(desenho.frente_da_peca(0).visible)
	assert_eq(desenho.corpo_da_peca(0).texture, desenho.arte.corpos[0])
	var topo_no_1 := desenho.arqueiro_da_peca(0).position.y
	assert_gt(topo_no_1, 2.0, "o arqueiro fica no alto da torre")
	torre.nivel = 2
	desenho.atualizar(_lista([torre]), 0.1)
	assert_eq(desenho.corpo_da_peca(0).texture, desenho.arte.corpos[2])
	assert_eq(desenho.frente_da_peca(0).texture, desenho.arte.frentes[2])
	assert_gt(desenho.arqueiro_da_peca(0).position.y, topo_no_1, "mais alto na torre maior")
	assert_almost_eq(desenho.altura_da_peca(0), 5.0, 0.001)


func test_o_arqueiro_faz_o_atacar_quando_a_torre_dispara() -> void:
	var torre := _torre(1, 0, Vector2.ZERO)
	desenho.atualizar(_lista([torre]), 0.0)
	var animacao := desenho.animacao_do_arqueiro(1)
	assert_eq(animacao.estado, AnimacaoDaUnidade.Estado.PARADO)
	torre.espera = 20
	desenho.atualizar(_lista([torre]), 0.05)
	assert_eq(animacao.estado, AnimacaoDaUnidade.Estado.ATACAR, "a espera subiu: disparou")
	torre.espera = 19
	desenho.atualizar(_lista([torre]), 2.0)
	assert_eq(animacao.estado, AnimacaoDaUnidade.Estado.PARADO, "e volta a ficar parado")


func test_sem_torre_as_pecas_somem() -> void:
	desenho.atualizar(_lista([_torre(1, 0, Vector2.ZERO)]), 0.0)
	desenho.atualizar(_lista([]), 0.1)
	assert_eq(desenho.pecas_visiveis(), 0)
	assert_false(desenho.arqueiro_da_peca(0).visible)
	assert_false(desenho.frente_da_peca(0).visible)


func test_a_flecha_desenhada_aponta_para_o_alvo() -> void:
	var flechas: DesenhoDeFlechas = add_child_autofree(DesenhoDeFlechas.new())
	flechas.textura = load(DesenhoDeFlechas.ARTE_DA_FLECHA)
	flechas.montar()
	var projetil := Projetil.new()
	projetil.pos = Vector2(0, 0)
	projetil.ponto_do_alvo = Vector2(5, 0)
	var em_voo: Array[Projetil] = [projetil]
	flechas.atualizar(em_voo)
	assert_eq(flechas.pecas_visiveis(), 1)
	assert_almost_eq(flechas.frente_da_peca(0), Vector3(1, 0, 0), Vector3.ONE * 0.001)


## Correção pedida pelo John (#264): a flecha da torre sai do arqueiro do topo, não do meio da torre.
## No começo do voo ela está na altura do arco dele e desce até a altura de sempre no alvo.
func test_a_flecha_da_torre_sai_do_arqueiro_no_topo() -> void:
	var torre := _torre(1, 2, Vector2.ZERO)
	desenho.atualizar(_lista([torre]), 0.0)
	var flechas: DesenhoDeFlechas = add_child_autofree(DesenhoDeFlechas.new())
	flechas.textura = load(DesenhoDeFlechas.ARTE_DA_FLECHA)
	flechas.desenho_de_torres = desenho
	flechas.montar()
	var projetil := Projetil.new()
	projetil.fonte = Fonte.Tipo.TORRE
	projetil.origem = Vector2.ZERO
	projetil.pos = Vector2(0, -0.1)
	projetil.ponto_do_alvo = Vector2(0, -10)
	var em_voo: Array[Projetil] = [projetil]
	flechas.atualizar(em_voo)
	var saida: Vector3 = desenho.ponto_de_saida_da_flecha(Vector2.ZERO)
	assert_ne(saida, Vector3.INF)
	assert_gt(saida.y, desenho.arqueiro_da_peca(0).position.y, "na altura do arco, acima dos pés")
	assert_almost_eq(flechas.posicao_da_peca(0).y, saida.y, 0.2, "no começo, no arqueiro")
	projetil.pos = Vector2(0, -9.9)
	flechas.atualizar(em_voo)
	assert_almost_eq(flechas.posicao_da_peca(0).y, DesenhoDeFlechas.ALTURA, 0.2, "no fim, na altura de sempre")


## Pedido do John (#264): um arqueiro no topo por flecha do disparo: 2 no nível 1 e no 2, 3 no nível 3
## (as flechas da ficha da praia). As flechas de um disparo saem cada uma de um arqueiro.
func test_um_arqueiro_por_flecha_do_disparo_e_cada_flecha_sai_de_um() -> void:
	desenho.ficha = Catalogo.fase(&"praia_de_troia").torre
	var torre := _torre(1, 0, Vector2.ZERO)
	for nivel in 3:
		torre.nivel = nivel
		desenho.atualizar(_lista([torre]), nivel * 0.1)
		var esperado: int = desenho.ficha.niveis[nivel].flechas_por_disparo
		assert_eq(desenho.arqueiros_da_peca(0), esperado, "nível %d" % (nivel + 1))
		for k in DesenhoDeTorres.MAXIMO_DE_ARQUEIROS:
			assert_eq(desenho.arqueiro_da_peca(0, k).visible, k < esperado)
	assert_eq([2, 2, 3], [desenho.ficha.niveis[0].flechas_por_disparo, desenho.ficha.niveis[1].flechas_por_disparo,
			desenho.ficha.niveis[2].flechas_por_disparo], "o que o John pediu: 2, 2 e 3")
	var saidas := {}
	for id in 3:
		saidas[desenho.ponto_de_saida_da_flecha(Vector2.ZERO, id)] = true
	assert_eq(saidas.size(), 3, "três flechas, três arqueiros")
