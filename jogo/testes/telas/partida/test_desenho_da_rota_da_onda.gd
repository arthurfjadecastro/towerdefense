extends GutTest
## O tracejado da rota de um sinalizador (#206): do começo da rota até o portão, no eixo dela, com
## traços de 1,5 u e vãos de 1,0 u, parado, opaco e sem luz. Medido no mapa da fase real (a praia).

var fase: FichaFase
var desenho: DesenhoDaRotaDaOnda


func before_each() -> void:
	fase = Catalogo.fase(&"praia_de_troia")
	desenho = add_child_autofree(DesenhoDaRotaDaOnda.new())
	desenho.montar(Mapa.new(fase))


## A linha quebrada que o inimigo da rota percorre: os pontos dela e o portão.
func _linha(rota: int) -> PackedVector2Array:
	var pontos: PackedVector2Array = fase.rotas[rota].duplicate()
	pontos.append(fase.portao)
	return pontos


## O trecho da linha mais perto de `ponto` (no chão) e a distância até ele.
func _trecho_mais_perto(linha: PackedVector2Array, ponto: Vector2) -> Array:
	var melhor := -1
	var menor := INF
	for i in range(linha.size() - 1):
		var perto := Geometry2D.get_closest_point_to_segment(ponto, linha[i], linha[i + 1])
		var distancia := ponto.distance_to(perto)
		if distancia < menor:
			menor = distancia
			melhor = i
	return [melhor, menor]


func _no_chao(centro: Vector3) -> Vector2:
	return Vector2(centro.x, centro.z)


## A rota com mais traços (todos os testes de reaproveitar partem dela).
func _rota_mais_longa() -> int:
	var escolhida := 0
	var mais := -1
	for rota in fase.rotas.size():
		desenho.mostrar(rota)
		if desenho.tracos_visiveis() > mais:
			mais = desenho.tracos_visiveis()
			escolhida = rota
	desenho.esconder()
	return escolhida


func _tracos() -> Array[MeshInstance3D]:
	var tracos: Array[MeshInstance3D] = []
	for filho in desenho.get_children():
		if filho is MeshInstance3D:
			tracos.append(filho)
	return tracos


func test_escondido_no_comeco() -> void:
	assert_eq(desenho.rota_mostrada(), -1)
	assert_eq(desenho.tracos_visiveis(), 0)
	assert_eq(desenho.centros_dos_tracos().size(), 0)


func test_mostrar_traceja_do_comeco_da_rota_ate_o_portao() -> void:
	var folga := DesenhoDaRotaDaOnda.TRACO + DesenhoDaRotaDaOnda.VAO
	for rota in fase.rotas.size():
		desenho.mostrar(rota)
		assert_eq(desenho.rota_mostrada(), rota)
		var centros := desenho.centros_dos_tracos()
		assert_gt(centros.size(), 10, "rota %d tracejada" % rota)
		assert_eq(centros.size(), desenho.tracos_visiveis())
		assert_lte(_no_chao(centros[0]).distance_to(fase.rotas[rota][0]), folga, "rota %d: o primeiro traço no começo" % rota)
		assert_lte(_no_chao(centros[centros.size() - 1]).distance_to(fase.portao), folga, "rota %d: o último traço no portão" % rota)
		for centro in centros:
			assert_almost_eq(centro.y, DesenhoDaRotaDaOnda.ALTURA, 0.000001, "rota %d: %s na altura do tracejado" % [rota, centro])


func test_os_tracos_ficam_no_eixo_da_rota() -> void:
	for rota in fase.rotas.size():
		desenho.mostrar(rota)
		var linha := _linha(rota)
		for centro in desenho.centros_dos_tracos():
			assert_lt(_trecho_mais_perto(linha, _no_chao(centro))[1], 0.01, "rota %d: %s no eixo" % [rota, centro])


## Cada traço é uma caixa de 1,5 u ao longo do trecho dele, 0,6 u de largura: a ponta e a lateral
## não saem da meia largura da rota.
func test_cada_traco_segue_a_direcao_do_trecho_e_cabe_na_faixa_da_rota() -> void:
	for rota in fase.rotas.size():
		desenho.mostrar(rota)
		var linha := _linha(rota)
		var tracos := _tracos()
		for k in desenho.tracos_visiveis():
			var traco := tracos[k]
			var trecho: int = _trecho_mais_perto(linha, _no_chao(traco.position))[0]
			var direcao := linha[trecho].direction_to(linha[trecho + 1])
			var ao_longo := traco.global_basis.z
			assert_almost_eq(absf(Vector2(ao_longo.x, ao_longo.z).normalized().dot(direcao)), 1.0, 0.0001, "rota %d, traço %d alinhado" % [rota, k])
			var tamanho := (traco.mesh as BoxMesh).size
			for canto in [Vector3(-1, 0, -1), Vector3(1, 0, -1), Vector3(-1, 0, 1), Vector3(1, 0, 1)]:
				var no_mundo: Vector3 = traco.global_transform * (canto * tamanho / 2.0)
				var ponto := Vector2(no_mundo.x, no_mundo.z)
				assert_lte(_trecho_mais_perto(linha, ponto)[1], fase.largura_da_rota / 2.0, "rota %d, traço %d na faixa" % [rota, k])


func test_ha_vao_entre_tracos_seguidos_no_mesmo_trecho() -> void:
	var passo := DesenhoDaRotaDaOnda.TRACO + DesenhoDaRotaDaOnda.VAO
	var pares := 0
	for rota in fase.rotas.size():
		desenho.mostrar(rota)
		var linha := _linha(rota)
		var centros := desenho.centros_dos_tracos()
		for k in range(centros.size() - 1):
			var de := _no_chao(centros[k])
			var ate := _no_chao(centros[k + 1])
			if _trecho_mais_perto(linha, de)[0] != _trecho_mais_perto(linha, ate)[0]:
				continue
			assert_almost_eq(de.distance_to(ate), passo, 0.01, "rota %d, traços %d e %d" % [rota, k, k + 1])
			pares += 1
	assert_gt(pares, 30, "houve pares no mesmo trecho para conferir")


func test_mostrar_outra_rota_reaproveita_os_nos() -> void:
	var longa := _rota_mais_longa()
	desenho.mostrar(longa)
	var filhos := desenho.get_child_count()
	for rota in fase.rotas.size():
		desenho.mostrar(rota)
		assert_eq(desenho.get_child_count(), filhos, "mostrar a rota %d não cria nó" % rota)
	desenho.mostrar(longa)
	assert_eq(desenho.get_child_count(), filhos)


func test_mostrar_a_mesma_rota_de_novo_nao_refaz() -> void:
	desenho.mostrar(1)
	var antes := desenho.tracos_refeitos
	var centros := desenho.centros_dos_tracos()
	desenho.mostrar(1)
	assert_eq(desenho.tracos_refeitos, antes)
	assert_eq(desenho.centros_dos_tracos(), centros)
	desenho.mostrar(2)
	assert_eq(desenho.tracos_refeitos, antes + 1, "outra rota: refeito uma vez")


func test_esconder_esconde_tudo() -> void:
	desenho.mostrar(0)
	desenho.esconder()
	assert_eq(desenho.rota_mostrada(), -1)
	assert_eq(desenho.tracos_visiveis(), 0)
	assert_eq(desenho.centros_dos_tracos().size(), 0)
	for traco in _tracos():
		assert_false(traco.visible, "%s escondido" % traco.name)


func test_rota_inexistente_nao_mostra_nem_da_erro() -> void:
	for rota in [-1, fase.rotas.size(), 7]:
		desenho.mostrar(rota)
		assert_eq(desenho.rota_mostrada(), -1, "rota %d" % rota)
		assert_eq(desenho.tracos_visiveis(), 0)
	desenho.mostrar(0)
	desenho.mostrar(9)
	assert_eq(desenho.rota_mostrada(), -1, "a rota que estava à vista some")
	for traco in _tracos():
		assert_false(traco.visible)


func test_material_e_malha_sao_compartilhados() -> void:
	desenho.mostrar(_rota_mais_longa())
	var tracos := _tracos()
	assert_gt(tracos.size(), 10)
	var malha := tracos[0].mesh as BoxMesh
	var material := tracos[0].material_override as StandardMaterial3D
	assert_eq(malha.size, Vector3(DesenhoDaRotaDaOnda.LARGURA, DesenhoDaRotaDaOnda.ESPESSURA, DesenhoDaRotaDaOnda.TRACO))
	assert_eq(material.albedo_color, DesenhoDaRotaDaOnda.COR)
	assert_eq(material.shading_mode, BaseMaterial3D.SHADING_MODE_UNSHADED)
	assert_eq(material.transparency, BaseMaterial3D.TRANSPARENCY_DISABLED)
	for traco in tracos:
		assert_same(traco.mesh, malha)
		assert_same(traco.material_override, material)


func test_os_valores_do_tracejado() -> void:
	assert_eq(DesenhoDaRotaDaOnda.TRACO, 1.5)
	assert_eq(DesenhoDaRotaDaOnda.VAO, 1.0)
	assert_eq(DesenhoDaRotaDaOnda.LARGURA, 0.6)
	assert_eq(DesenhoDaRotaDaOnda.ESPESSURA, 0.02)
	assert_eq(DesenhoDaRotaDaOnda.ALTURA, 0.045)
	assert_eq(DesenhoDaRotaDaOnda.COR, Color(0.93, 0.89, 0.72))
	# Acima do alto das rotas e das travessias (a mais alta em 0,028, com face de cima em 0,038), abaixo
	# do caminho da seleção e do marco do portão.
	var alto_da_travessia := VistaDoMapa.Y_DA_TRAVESSIA + 2 * VistaDoMapa.DEGRAU_DA_TRAVESSIA + VistaDoMapa.ESPESSURA / 2.0
	assert_gt(DesenhoDaRotaDaOnda.ALTURA, alto_da_travessia)
	assert_lt(DesenhoDaRotaDaOnda.ALTURA, DesenhoDaSelecao.Y_DO_CAMINHO)
	assert_lt(DesenhoDaRotaDaOnda.ALTURA, VistaDoMapa.Y_DO_MARCO_DO_PORTAO)
