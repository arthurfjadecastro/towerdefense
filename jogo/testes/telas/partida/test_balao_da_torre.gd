extends "res://testes/apoio/base_de_tela.gd"
# O balão da torre construída (pedido do John em 20/12/2026): ao lado da torre, o nível, o que a
# evolução dá, o "Evoluir · 150 de Ouro" e as "Melhorias · Em breve", trancadas.

var _vp: SubViewport
var _balao: BalaoDaTorre
var _evoluidas := 0

const _LINHAS := ["Ataque por flecha: 15,75 para 19,95", "Raio: 10,5 para 11,25"]


func _montar(largura := 1080, altura := 1920) -> void:
	_evoluidas = 0
	_vp = SubViewport.new()
	_vp.size = Vector2i(largura, altura)
	add_child_autofree(_vp)
	_balao = BalaoDaTorre.new()
	_vp.add_child(_balao)
	_balao.montar()
	_balao.evoluir.connect(func() -> void: _evoluidas += 1)
	await wait_process_frames(2)


func _no(nome: String) -> Control:
	return _balao.get_node("%" + nome)


func _evoluir(pode := true, motivo := "", sem_ouro := false) -> void:
	_balao.mostrar("Torre de flechas · Nível 1", PackedStringArray(_LINHAS), 150, pode, motivo, sem_ouro)


func test_nasce_escondido() -> void:
	await _montar()
	assert_false(_balao.visible)


func test_mostra_o_nivel_o_ganho_e_o_evoluir_com_o_preco() -> void:
	await _montar()
	_evoluir()
	assert_true(_balao.visible)
	assert_eq(_no("TituloDoBalao").text, "Torre de flechas · Nível 1")
	assert_eq(_no("TextoDoBalao").text, "Ataque por flecha: 15,75 para 19,95\nRaio: 10,5 para 11,25")
	var botao := _no("BotaoEvoluirTorre") as Button
	assert_true(botao.visible)
	assert_eq(botao.text, "Evoluir · 150 de Ouro")
	assert_false(botao.disabled)
	assert_eq(_no("MotivoDoBalao").text, "")


func test_o_evoluir_e_dourado_e_fica_vermelho_sem_ouro() -> void:
	await _montar()
	_evoluir()
	var botao := _no("BotaoEvoluirTorre") as Button
	assert_eq((botao.get_theme_stylebox(&"normal") as StyleBoxFlat).bg_color, BalaoDaTorre.COR_DO_EVOLUIR)
	_evoluir(false, "Falta Ouro", true)
	assert_true(botao.disabled)
	assert_eq((botao.get_theme_stylebox(&"disabled") as StyleBoxFlat).bg_color, BalaoDaTorre.COR_SEM_OURO)
	assert_eq(_no("MotivoDoBalao").text, "Falta Ouro")


func test_exige_a_era_desliga_sem_ficar_vermelho() -> void:
	await _montar()
	_evoluir(false, "Exige Fortificação")
	var botao := _no("BotaoEvoluirTorre") as Button
	assert_true(botao.disabled)
	assert_ne((botao.get_theme_stylebox(&"disabled") as StyleBoxFlat).bg_color, BalaoDaTorre.COR_SEM_OURO)
	assert_eq(_no("MotivoDoBalao").text, "Exige Fortificação")


func test_no_nivel_maximo_nao_ha_evoluir() -> void:
	await _montar()
	_balao.mostrar("Torre de flechas · Nível 3", PackedStringArray(["Ataque 19,95 por flecha"]), -1, false)
	assert_false(_no("BotaoEvoluirTorre").visible)
	assert_eq(_no("MotivoDoBalao").text, "Nível máximo")
	_evoluir()
	assert_true(_no("BotaoEvoluirTorre").visible, "volta quando há o que evoluir")


func test_as_melhorias_ficam_trancadas_em_breve() -> void:
	await _montar()
	_evoluir()
	var melhorias := _no("BotaoMelhoriasDaTorre") as Button
	assert_true(melhorias.visible)
	assert_eq(melhorias.text, "Melhorias · Em breve")
	assert_true(melhorias.disabled)
	assert_not_null(melhorias.icon, "o cadeado")


func test_tocar_no_evoluir_avisa() -> void:
	await _montar()
	_evoluir()
	_no("BotaoEvoluirTorre").pressed.emit()
	assert_eq(_evoluidas, 1)


func test_letra_legivel_e_botoes_de_toque() -> void:
	await _montar()
	_evoluir()
	await wait_process_frames(2)
	for nome in ["TituloDoBalao", "TextoDoBalao", "MotivoDoBalao", "BotaoEvoluirTorre", "BotaoMelhoriasDaTorre"]:
		assert_gte(_no(nome).get_theme_font_size("font_size"), 28, nome)
	for nome in ["BotaoEvoluirTorre", "BotaoMelhoriasDaTorre"]:
		assert_gte(_no(nome).get_global_rect().size.y, 96.0, nome)


func test_fica_a_direita_da_torre_quando_cabe() -> void:
	await _montar()
	_evoluir()
	var torre := Rect2(200, 900, 120, 200)
	_balao.posicionar(torre, Rect2(0, 300, 1080, 1500))
	await wait_process_frames(2)
	var rect := _balao.get_global_rect()
	assert_gt(rect.position.x, torre.end.x - 0.5, "à direita (%s)" % rect)
	assert_false(rect.intersects(torre), "não cobre a torre")
	assert_true(Rect2(0, 300, 1080, 1500).encloses(rect))


func test_fica_a_esquerda_quando_a_torre_esta_na_direita() -> void:
	await _montar()
	_evoluir()
	var torre := Rect2(820, 900, 120, 200)
	_balao.posicionar(torre, Rect2(0, 300, 1080, 1500))
	await wait_process_frames(2)
	var rect := _balao.get_global_rect()
	assert_lt(rect.end.x, torre.position.x + 0.5, "à esquerda (%s)" % rect)
	assert_true(Rect2(0, 300, 1080, 1500).encloses(rect))


func test_perto_do_alto_ou_de_baixo_fica_dentro_da_area() -> void:
	await _montar()
	_evoluir()
	var area := Rect2(0, 300, 1080, 1500)
	for torre in [Rect2(200, 280, 120, 120), Rect2(200, 1700, 120, 150)]:
		_balao.posicionar(torre, area)
		await wait_process_frames(2)
		assert_true(area.encloses(_balao.get_global_rect()), "%s -> %s" % [torre, _balao.get_global_rect()])
