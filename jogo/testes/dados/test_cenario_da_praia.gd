extends GutTest
# A trava do cenário pintado da praia (#255): a pintura do chão foi feita sobre a geometria da fase
# (rotas, portão, limites, centro e raio do castelo, largura da rota). O cenário guarda uma cópia dela, e
# este teste a compara com a ficha de verdade: mudou a ficha, a pintura fica errada e o teste avisa. Os
# pontos de torre não entram: os discos são desenhados por cima, no lugar que a ficha disser.

const MENSAGEM := "A pintura do cenário foi feita para outra geometria: refaça a pintura (veja jogo/arte/cenarios/praia_de_troia/LEIAME.md) ou atualize o cenário."


## O que difere entre a geometria gravada no cenário e a da ficha; vazio se nada.
static func diferencas(cenario: CenarioPintado, fase: FichaFase) -> Array[String]:
	var lista: Array[String] = []
	if cenario.rotas.size() != fase.rotas.size():
		lista.append("rotas: %d no cenário, %d na fase" % [cenario.rotas.size(), fase.rotas.size()])
	else:
		for i in fase.rotas.size():
			var pintada := cenario.rotas[i]
			var da_fase := fase.rotas[i]
			if pintada.size() != da_fase.size():
				lista.append("rota %d: %d pontos no cenário, %d na fase" % [i, pintada.size(), da_fase.size()])
				continue
			for j in da_fase.size():
				if pintada[j] != da_fase[j]:
					lista.append("rota %d, ponto %d: %s no cenário, %s na fase" % [i, j, pintada[j], da_fase[j]])
	if cenario.portao != fase.portao:
		lista.append("portão: %s no cenário, %s na fase" % [cenario.portao, fase.portao])
	if cenario.limites != fase.limites:
		lista.append("limites: %s no cenário, %s na fase" % [cenario.limites, fase.limites])
	if cenario.centro_do_castelo != fase.centro_do_castelo:
		lista.append("centro do castelo: %s no cenário, %s na fase" % [cenario.centro_do_castelo, fase.centro_do_castelo])
	if cenario.raio_do_castelo != fase.raio_do_castelo:
		lista.append("raio do castelo: %s no cenário, %s na fase" % [cenario.raio_do_castelo, fase.raio_do_castelo])
	if cenario.largura_da_rota != fase.largura_da_rota:
		lista.append("largura da rota: %s no cenário, %s na fase" % [cenario.largura_da_rota, fase.largura_da_rota])
	return lista


func _cenario() -> CenarioPintado:
	return CenarioPintado.da_fase(&"praia_de_troia")


## Uma cópia do cenário com outra lista de rotas (o cenário carregado fica intacto).
func _copia(cenario: CenarioPintado) -> CenarioPintado:
	var copia := cenario.duplicate() as CenarioPintado
	var rotas: Array[PackedVector2Array] = []
	for rota in cenario.rotas:
		rotas.append(PackedVector2Array(rota))
	copia.rotas = rotas
	return copia


func test_a_praia_tem_cenario_e_ele_carrega() -> void:
	var cenario := _cenario()
	assert_not_null(cenario, "res://arte/cenarios/praia_de_troia/cenario.tres")
	if cenario == null:
		return
	assert_not_null(cenario.textura_do_chao)
	assert_eq(cenario.textura_do_chao.get_size(), Vector2(760, 2040))
	assert_eq(cenario.cor_da_reserva, Color8(90, 122, 5))


func test_a_geometria_da_pintura_e_a_da_fase_de_verdade() -> void:
	var cenario := _cenario()
	assert_not_null(cenario)
	if cenario == null:
		return
	var fase := Catalogo.fase(&"praia_de_troia")
	assert_eq(cenario.rotas.size(), 3, "o cenário guarda as três rotas")
	assert_eq(diferencas(cenario, fase), [] as Array[String], MENSAGEM)


## A trava acusa de verdade: numa cópia em memória, um ponto de rota deslocado (e cada outro campo
## mudado) aparece na comparação.
func test_a_trava_acusa_um_ponto_de_rota_deslocado() -> void:
	var fase := Catalogo.fase(&"praia_de_troia")
	var copia := _copia(_cenario())
	var rota := copia.rotas[1]
	rota[2] += Vector2(0.5, 0)
	copia.rotas[1] = rota
	var achadas := diferencas(copia, fase)
	assert_eq(achadas.size(), 1, str(achadas))
	if achadas.size() == 1:
		assert_string_contains(achadas[0], "rota 1, ponto 2")
	assert_eq(diferencas(_cenario(), fase), [] as Array[String], "o cenário carregado não mudou")


func test_a_trava_acusa_cada_campo_da_geometria() -> void:
	var fase := Catalogo.fase(&"praia_de_troia")
	var mudancas := {
		"rotas": func(c: CenarioPintado) -> void: c.rotas.pop_back(),
		"pontos": func(c: CenarioPintado) -> void: c.rotas[0] = c.rotas[0] + PackedVector2Array([Vector2(0, 0)]),
		"portão": func(c: CenarioPintado) -> void: c.portao += Vector2(0, 1),
		"limites": func(c: CenarioPintado) -> void: c.limites = c.limites.grow(1.0),
		"centro do castelo": func(c: CenarioPintado) -> void: c.centro_do_castelo += Vector2(1, 0),
		"raio do castelo": func(c: CenarioPintado) -> void: c.raio_do_castelo += 1.0,
		"largura da rota": func(c: CenarioPintado) -> void: c.largura_da_rota += 1.0,
	}
	for nome: String in mudancas:
		var copia := _copia(_cenario())
		(mudancas[nome] as Callable).call(copia)
		assert_eq(diferencas(copia, fase).size(), 1, "a trava acusa: %s" % nome)


## Os pontos de torre ficam fora da trava: mudar um não pede pintura nova.
func test_mudar_um_ponto_de_torre_nao_dispara_a_trava() -> void:
	var fase := Catalogo.fase(&"praia_de_troia").duplicate() as FichaFase
	var pontos := PackedVector2Array(fase.pontos_de_torre)
	pontos[0] += Vector2(2, 0)
	fase.pontos_de_torre = pontos
	assert_eq(diferencas(_cenario(), fase), [] as Array[String])
