extends "res://testes/apoio/base_de_tela.gd"
# A barra do topo num quadro só (pedido do John em 26/12/2026): quatro caixas iguais em cima (Comida, Ouro,
# Favor e população); embaixo as vidas, a onda com a contagem e os três botões do mesmo tamanho.

const Fabrica := preload("res://testes/apoio/fabrica.gd")
const CENA := preload("res://telas/partida/tela_partida.tscn")


func _montar(fase: FichaFase) -> TelaPartida:
	var vp := SubViewport.new()
	vp.size = Vector2i(1080, 1920)
	add_child_autofree(vp)
	var tela: TelaPartida = CENA.instantiate()
	tela.configurar_fase(fase)
	vp.add_child(tela)
	tela.set_process(false)
	await wait_process_frames(2)
	return tela


func _caixa(tela: TelaPartida, nome: String) -> Rect2:
	return (tela.get_node("%" + nome).get_parent().get_parent() as Control).get_global_rect()


func test_os_quatro_recursos_ficam_em_caixas_iguais_na_mesma_linha() -> void:
	var tela := await _montar(Catalogo.fase(&"praia_de_troia"))
	tela.partida.economia.comida = 13779
	tela.partida.economia.ouro = 15246
	tela._process(0.0)
	await wait_process_frames(2)
	var primeira := _caixa(tela, "Comida")
	var antes := primeira
	for nome in ["Ouro", "Favor", "Tropas"]:
		var caixa := _caixa(tela, nome)
		assert_almost_eq(caixa.size.x, primeira.size.x, 1.0, "%s da mesma largura" % nome)
		assert_eq(caixa.position.y, primeira.position.y, "%s na mesma linha" % nome)
		assert_eq(caixa.size.y, primeira.size.y, "%s da mesma altura" % nome)
		assert_gt(caixa.position.x, antes.end.x, "%s depois da anterior" % nome)
		antes = caixa
	for nome in ["Comida", "Ouro", "Favor", "Tropas"]:
		assert_true(_caixa(tela, nome).encloses((tela.get_node("%" + nome) as Control).get_global_rect()), "%s cabe na caixa" % nome)


func test_os_tres_botoes_sao_quadrados_do_mesmo_tamanho() -> void:
	var tela := await _montar(Catalogo.fase(&"praia_de_troia"))
	for nome in ["BotaoPausaTatica", "BotaoVelocidade", "BotaoMenu"]:
		assert_eq((tela.get_node("%" + nome) as Control).size, Vector2(120, 120), nome)


func test_a_barra_da_contagem_enche_ate_a_proxima_onda() -> void:
	var grupos: Array[FichaGrupoDeOnda] = [Fabrica.grupo(Fabrica.inimigo(), 1, 0)]
	var ondas: Array[FichaOnda] = [Fabrica.onda(grupos), Fabrica.onda(grupos)]
	var tela := await _montar(Fabrica.fase_com_ondas(ondas, 10.0))
	var contagem := tela.get_node("%ContagemDaOnda") as BarraDeContagem
	assert_false(contagem.is_visible_in_tree(), "antes da primeira onda não há contagem")
	tela.partida.chamar_primeira_onda()
	tela._process(0.0)
	assert_true(contagem.is_visible_in_tree())
	assert_almost_eq(contagem.fracao, 0.0, 0.01)
	for _i in 5 * Relogio.PASSOS_POR_SEGUNDO:
		tela.partida.avancar_passo()
	tela._process(0.0)
	assert_almost_eq(contagem.fracao, 0.5, 0.02)


func test_sem_heroi_o_favor_some() -> void:
	var tela := await _montar(Fabrica.fase_de_teste())
	assert_false((tela.get_node("%Favor") as Control).is_visible_in_tree())


## Pedido do John em 27/12/2026: no começo da onda 3, quem ainda não evoluiu nenhuma tropa recebe a dica.
func _na_onda(numero: int) -> TelaPartida:
	var tela := await _montar(Catalogo.fase(&"praia_de_troia"))
	tela.partida.vidas = 1000
	tela.partida.chamar_primeira_onda()
	while tela.partida.em_curso() and tela.partida.ondas.iniciadas < numero:
		tela.partida.avancar_passo()
	tela._process(0.0)
	return tela


func test_a_dica_de_evoluir_aparece_na_onda_3_e_sai_sozinha() -> void:
	var tela := await _na_onda(2)
	var barra := tela.get_node("%BarraDoTopo") as BarraDoTopo
	assert_eq(barra.aviso_a_vista(), BarraDoTopo.Aviso.NENHUM, "na onda 2 ainda não")
	while tela.partida.em_curso() and tela.partida.ondas.iniciadas < 3:
		tela.partida.avancar_passo()
	tela._process(0.0)
	# Mudou em 27/12/2026, pedido do John (a era pede abates): a dica espera a barra de abates encher.
	assert_eq(barra.aviso_a_vista(), BarraDoTopo.Aviso.NENHUM, "faltam abates: não há o que pedir")
	for _i in Relogio.passos_de(BarraDoTopo.SEGUNDOS_DA_DICA):
		tela.partida.avancar_passo()
	tela.partida.registro.abates = 100
	tela._process(0.0)
	assert_eq(barra.aviso_a_vista(), BarraDoTopo.Aviso.EVOLUIR_A_ERA, "na 1ª era nenhuma tropa evolui: a dica é a era")
	assert_eq(barra.onda.text, BarraDoTopo.TEXTO_DA_DICA_DA_ERA)
	tela.partida.economia.ouro = 5000
	assert_eq(tela.partida.evoluir_era(), Recusa.NENHUMA)
	tela._process(0.0)
	assert_eq(barra.aviso_a_vista(), BarraDoTopo.Aviso.NENHUM, "com a obra da era andando")
	while tela.partida.castelo.era < 2:
		tela.partida.castelo.avancar_obra()
	tela._process(0.0)
	assert_eq(barra.aviso_a_vista(), BarraDoTopo.Aviso.EVOLUIR)
	await wait_process_frames(2)
	assert_eq(barra.onda.text, BarraDoTopo.TEXTO_DA_DICA_DE_EVOLUIR)
	assert_true(barra.area_do_quadro().encloses(barra.onda.get_global_rect()), "a dica cabe no quadro")
	assert_true(barra.onda.get_line_count() <= 2)
	tela.partida.relogio.pausar_tatica()
	tela._process(0.0)
	assert_eq(barra.aviso_a_vista(), BarraDoTopo.Aviso.PAUSA_TATICA, "a pausa vale mais")
	tela.partida.relogio.retomar()
	for _i in Relogio.passos_de(BarraDoTopo.SEGUNDOS_DA_DICA):
		tela.partida.avancar_passo()
	tela._process(0.0)
	assert_eq(barra.aviso_a_vista(), BarraDoTopo.Aviso.NENHUM)


func test_quem_ja_evoluiu_uma_tropa_nao_recebe_a_dica() -> void:
	var tela := await _na_onda(3)
	tela.partida.registro.registrar_evolucao_de_tropa(130)
	tela._process(0.0)
	assert_eq((tela.get_node("%BarraDoTopo") as BarraDoTopo).aviso_a_vista(), BarraDoTopo.Aviso.NENHUM)


func test_a_onda_antes_do_ataque_pesado_avisa_a_rota_dele() -> void:
	var tela := await _montar(Catalogo.fase(&"praia_de_troia"))
	var barra := tela.get_node("%BarraDoTopo") as BarraDoTopo
	for caso in [[7, BarraDoTopo.Aviso.PESADO_NA_ESQUERDA], [8, BarraDoTopo.Aviso.PESADO_NA_DIREITA],
			[9, BarraDoTopo.Aviso.PESADO_NO_MEIO], [10, BarraDoTopo.Aviso.NENHUM]]:
		tela.partida.ondas.iniciadas = caso[0] - 1
		tela.partida.ondas.iniciar_proxima(tela.partida.relogio.passo)
		tela._process(0.0)
		assert_eq(barra.aviso_a_vista(), caso[1], "na onda %d" % caso[0])
		if caso[1] == BarraDoTopo.Aviso.NENHUM:
			continue
		await wait_process_frames(2)
		assert_true(barra.area_do_quadro().encloses(barra.onda.get_global_rect()), "cabe no quadro")
		assert_true(barra.onda.get_line_count() <= 2)
	tela.partida.ondas.iniciadas = 6
	tela.partida.ondas.iniciar_proxima(tela.partida.relogio.passo)
	for _i in Relogio.passos_de(BarraDoTopo.SEGUNDOS_DO_ATAQUE_PESADO):
		tela.partida.avancar_passo()
	tela._process(0.0)
	assert_eq(barra.aviso_a_vista(), BarraDoTopo.Aviso.NENHUM, "depois dos primeiros segundos volta a onda")


func test_a_dica_de_evoluir_as_tropas_vem_uma_vez_so() -> void:
	var tela := await _na_onda(3)
	var barra := tela.get_node("%BarraDoTopo") as BarraDoTopo
	tela.partida.castelo.era = 2
	tela._process(0.0)
	assert_eq(barra.aviso_a_vista(), BarraDoTopo.Aviso.EVOLUIR)
	for _i in Relogio.passos_de(BarraDoTopo.SEGUNDOS_DA_DICA):
		tela.partida.avancar_passo()
	tela._process(0.0)
	assert_eq(barra.aviso_a_vista(), BarraDoTopo.Aviso.NENHUM)
	tela.partida.registro.abates = 300
	tela._process(0.0)
	assert_eq(barra.aviso_a_vista(), BarraDoTopo.Aviso.NENHUM, "a barra da 3ª era não a repete")
	tela.partida.castelo.era = 3
	tela._process(0.0)
	assert_eq(barra.aviso_a_vista(), BarraDoTopo.Aviso.NENHUM, "nem a 3ª era")
