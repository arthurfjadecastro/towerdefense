extends "res://testes/apoio/base_de_tela.gd"
# Avisos do combate (T7, #117): flechada de longe (H-06, GDD §11.4) e vida perdida (H-02, GDD §3.4).
# A lógica (`AvisosDoCombate`) é testada com eventos feitos à mão; os desenhos e a tela, por baixo.

const Fabrica := preload("res://testes/apoio/fabrica.gd")
const CENA := preload("res://telas/partida/tela_partida.tscn")

var partida: Partida
var avisos: AvisosDoCombate


func before_each() -> void:
	partida = Partida.new(Fabrica.fase_de_teste())
	avisos = AvisosDoCombate.new(3)


func _evento(tipo: Evento.Tipo, inimigo := 0, rota := -1, valor := 0, tropa := 0) -> Evento:
	var evento := Evento.new()
	evento.tipo = tipo
	evento.inimigo = inimigo
	evento.rota = rota
	evento.valor = valor
	evento.tropa = tropa
	return evento


func _flechada(tropa: Tropa, atirador := 0, rota := 0) -> Array[Evento]:
	return [_evento(Evento.Tipo.UNIDADE_ATINGIDA_DE_LONGE, atirador, rota, tropa.unidades[1].id, tropa.id)]


func _chegada(rota: int, vidas := 1) -> Evento:
	return _evento(Evento.Tipo.INIMIGO_CHEGOU, 1, rota, vidas)


func _tropa() -> Tropa:
	return Fabrica.tropa_parada_na_rota_0(partida, 10.0)


func _atirador(s := 3.0) -> Inimigo:
	var inimigo := partida.criar_inimigo(Fabrica.inimigo(0.0), 0)
	inimigo.s = s
	return inimigo


func test_flechada_na_unidade_marca_a_tropa_dela() -> void:
	var tropa := _tropa()
	avisos.receber(_flechada(tropa), partida)
	assert_eq(avisos.tropas_sob_flechas(), [tropa.id] as Array[int])
	assert_true(avisos.esta_sob_flechas(tropa.id))


func test_o_aviso_dura_2_segundos_de_tempo_real_e_some_sozinho() -> void:
	var tropa := _tropa()
	avisos.receber(_flechada(tropa), partida)
	for _i in 3:
		avisos.avancar(0.5)
	assert_true(avisos.esta_sob_flechas(tropa.id), "1,5 s")
	avisos.avancar(0.4)
	assert_true(avisos.esta_sob_flechas(tropa.id), "1,9 s")
	avisos.avancar(0.1)
	assert_false(avisos.esta_sob_flechas(tropa.id), "2,0 s")


func test_nova_flechada_com_1_5_s_recomeca_o_tempo() -> void:
	var tropa := _tropa()
	avisos.receber(_flechada(tropa), partida)
	for _i in 3:
		avisos.avancar(0.5)
	avisos.receber(_flechada(tropa), partida)
	for _i in 3:
		avisos.avancar(0.5)
	assert_true(avisos.esta_sob_flechas(tropa.id), "3,0 s da primeira, 1,5 s da segunda")
	avisos.avancar(0.5)
	assert_false(avisos.esta_sob_flechas(tropa.id))


func test_flechada_em_tropa_que_ja_nao_existe_nao_marca() -> void:
	var tropa := _tropa()
	partida.tropas.em_campo.erase(tropa)
	avisos.receber(_flechada(tropa), partida)
	assert_eq(avisos.tropas_sob_flechas().size(), 0)


func test_a_linha_liga_o_centro_da_tropa_ao_atirador() -> void:
	var tropa := _tropa()
	var atirador := _atirador()
	avisos.receber(_flechada(tropa, atirador.id), partida)
	var linhas := avisos.linhas(partida)
	assert_eq(linhas.size(), 2)
	assert_almost_eq(linhas[0], Vector2(0, -15), Vector2.ONE * 0.001)
	assert_almost_eq(linhas[1], partida.mapa.ponto_do(atirador), Vector2.ONE * 0.001)


func test_com_o_desenho_a_linha_vai_ate_a_peca_desenhada_do_atirador() -> void:
	var desenho: DesenhoDeInimigos = add_child_autofree(DesenhoDeInimigos.new())
	desenho.montar(partida.mapa, 2.0)
	var tropa := _tropa()
	var atirador := _atirador()
	atirador.id = 4
	desenho.atualizar(partida.inimigos, 0.0, 0.0)
	avisos.receber(_flechada(tropa, atirador.id), partida)
	var desenhado := desenho.ponto_desenhado(atirador.id)
	var linhas := avisos.linhas(partida, desenho)
	assert_almost_eq(linhas[1], Vector2(desenhado.x, desenhado.z), Vector2.ONE * 0.0001)
	assert_ne(linhas[1], partida.mapa.ponto_do(atirador), "a peça tem a faixa da rota")


func test_atirador_morto_apaga_a_linha_mas_o_aviso_dura_ate_o_fim_do_tempo() -> void:
	var tropa := _tropa()
	var atirador := _atirador()
	avisos.receber(_flechada(tropa, atirador.id), partida)
	partida.inimigos.erase(atirador)
	assert_eq(avisos.linhas(partida).size(), 0, "sem atirador, sem linha")
	avisos.avancar(1.9)
	assert_true(avisos.esta_sob_flechas(tropa.id), "o aviso continua")
	avisos.avancar(0.1)
	assert_false(avisos.esta_sob_flechas(tropa.id))


func test_flechada_de_atirador_ja_morto_sem_id_marca_a_tropa_sem_linha() -> void:
	var tropa := _tropa()
	avisos.receber(_flechada(tropa, 0), partida)
	assert_true(avisos.esta_sob_flechas(tropa.id))
	assert_eq(avisos.linhas(partida).size(), 0)


func test_varias_flechadas_no_mesmo_quadro_nao_perdem_nenhuma_tropa() -> void:
	var primeira := _tropa()
	var segunda := Fabrica.tropa_parada(partida, Fabrica.duas_infantarias(), Posicao.na_rota(1, 10.0))
	var eventos: Array[Evento] = []
	eventos.append_array(_flechada(primeira))
	eventos.append_array(_flechada(segunda))
	eventos.append_array(_flechada(primeira))
	avisos.receber(eventos, partida)
	assert_eq(avisos.tropas_sob_flechas(), [primeira.id, segunda.id] as Array[int])


func test_chegada_na_rota_2_com_1_vida_acende_as_vidas_o_marcador_e_a_travessia_da_rota() -> void:
	avisos.receber([_chegada(2)] as Array[Evento], partida)
	assert_true(avisos.vidas_em_vermelho())
	assert_true(avisos.marcador_no_portao())
	assert_eq(avisos.texto_do_marcador(), "-1")
	assert_eq(avisos.rotas_marcadas(), [2] as Array[int])


func test_as_vidas_ficam_1_s_em_vermelho_e_o_marcador_e_a_travessia_1_5_s() -> void:
	avisos.receber([_chegada(2)] as Array[Evento], partida)
	avisos.avancar(0.9)
	assert_true(avisos.vidas_em_vermelho())
	avisos.avancar(0.1)
	assert_false(avisos.vidas_em_vermelho(), "1,0 s")
	assert_true(avisos.marcador_no_portao())
	assert_true(avisos.rota_marcada(2))
	avisos.avancar(0.4)
	assert_true(avisos.marcador_no_portao(), "1,4 s")
	avisos.avancar(0.1)
	assert_false(avisos.marcador_no_portao(), "1,5 s")
	assert_false(avisos.rota_marcada(2))


func test_chegada_sem_vida_tirada_nao_marca_nada() -> void:
	avisos.receber([_chegada(1, 0)] as Array[Evento], partida)
	assert_false(avisos.vidas_em_vermelho())
	assert_false(avisos.marcador_no_portao())
	assert_eq(avisos.rotas_marcadas().size(), 0)


func test_tres_chegadas_no_mesmo_quadro_contam_tres() -> void:
	avisos.receber([_chegada(0), _chegada(2), _chegada(2)] as Array[Evento], partida)
	assert_eq(avisos.texto_do_marcador(), "-3")
	assert_eq(avisos.rotas_marcadas(), [0, 2] as Array[int])


func test_a_versao_so_sobe_quando_um_aviso_nasce_ou_some() -> void:
	var tropa := _tropa()
	var inicial := avisos.versao
	avisos.avancar(0.5)
	assert_eq(avisos.versao, inicial)
	avisos.receber(_flechada(tropa), partida)
	assert_gt(avisos.versao, inicial)
	var depois := avisos.versao
	avisos.avancar(0.5)
	avisos.receber(_flechada(tropa), partida)
	assert_eq(avisos.versao, depois, "renovar não é nascer")
	avisos.avancar(2.0)
	assert_gt(avisos.versao, depois)


# O desenho das tropas

func test_o_numero_da_tropa_sob_flechas_fica_vermelho_com_o_texto_e_volta_ao_normal() -> void:
	var tropa := _tropa()
	var desenho: DesenhoDeTropas = add_child_autofree(DesenhoDeTropas.new())
	desenho.atualizar(partida.tropas.em_campo, 0.0)
	assert_eq(desenho.numeros_visiveis(), PackedStringArray(["1"]))
	desenho.marcar_sob_flechas([tropa.id] as Array[int])
	desenho.atualizar(partida.tropas.em_campo, 0.0)
	assert_eq(desenho.numeros_visiveis(), PackedStringArray(["1 Flechas!"]))
	assert_eq(desenho.cor_do_numero(0), Color(1, 0.3, 0.25))
	desenho.marcar_sob_flechas([] as Array[int])
	desenho.atualizar(partida.tropas.em_campo, 0.0)
	assert_eq(desenho.numeros_visiveis(), PackedStringArray(["1"]))
	assert_eq(desenho.cor_do_numero(0), Color.WHITE)


func test_sob_flechas_vale_mais_que_o_destaque_da_selecao() -> void:
	var tropa := _tropa()
	var desenho: DesenhoDeTropas = add_child_autofree(DesenhoDeTropas.new())
	desenho.destacar(tropa.id)
	desenho.marcar_sob_flechas([tropa.id] as Array[int])
	desenho.atualizar(partida.tropas.em_campo, 0.0)
	assert_eq(desenho.cor_do_numero(0), Color(1, 0.3, 0.25))


# O desenho dos avisos no chão

func _desenho_dos_avisos() -> DesenhoDosAvisos:
	var desenho: DesenhoDosAvisos = add_child_autofree(DesenhoDosAvisos.new())
	desenho.montar(partida.fase)
	return desenho


func test_o_marcador_o_texto_e_a_travessia_aparecem_e_somem_com_o_aviso() -> void:
	var desenho := _desenho_dos_avisos()
	desenho.atualizar(avisos, partida)
	assert_false(desenho.marcador_visivel())
	avisos.receber([_chegada(2)] as Array[Evento], partida)
	desenho.atualizar(avisos, partida)
	assert_true(desenho.marcador_visivel())
	assert_eq(desenho.texto_do_marcador(), "-1")
	assert_true(desenho.travessia_visivel(2))
	assert_false(desenho.travessia_visivel(0))
	avisos.avancar(1.5)
	desenho.atualizar(avisos, partida)
	assert_false(desenho.marcador_visivel())
	assert_false(desenho.travessia_visivel(2))


func test_o_texto_do_marcador_acompanha_uma_segunda_chegada_em_outro_quadro() -> void:
	var desenho := _desenho_dos_avisos()
	avisos.receber([_chegada(0)] as Array[Evento], partida)
	desenho.atualizar(avisos, partida)
	assert_eq(desenho.texto_do_marcador(), "-1")
	avisos.avancar(0.5)
	avisos.receber([_chegada(0)] as Array[Evento], partida)
	desenho.atualizar(avisos, partida)
	assert_eq(desenho.texto_do_marcador(), "-2", "o desenho relê o texto")


func test_a_travessia_pisca_acesa_apagada_a_cada_0_25_s_gravando_so_nas_trocas() -> void:
	var desenho := _desenho_dos_avisos()
	avisos.receber([_chegada(2)] as Array[Evento], partida)
	var fases: Array[bool] = []
	for passo in 24:
		desenho.atualizar(avisos, partida)
		fases.append(desenho.travessia_visivel(2))
		avisos.avancar(0.0625)
	desenho.atualizar(avisos, partida)
	assert_true(fases[0], "começa acesa")
	assert_true(fases[3] and not fases[4], "apaga em 0,25 s")
	assert_true(not fases[7] and fases[8], "acende em 0,5 s")
	assert_true(fases[11] and not fases[12])
	assert_true(not fases[15] and fases[16])
	assert_true(fases[19] and not fases[20])
	assert_true(not fases[23])
	assert_false(desenho.travessia_visivel(2), "acabou")
	assert_eq(desenho.visibilidades_gravadas, 6, "acende, e 5 trocas; nenhuma gravação fora delas")
	assert_true(desenho.marcador_visivel() == false, "o marcador sumiu no fim (1,5 s)")


func test_o_marcador_fica_fixo_enquanto_a_travessia_pisca() -> void:
	var desenho := _desenho_dos_avisos()
	avisos.receber([_chegada(2)] as Array[Evento], partida)
	desenho.atualizar(avisos, partida)
	avisos.avancar(0.3125)
	desenho.atualizar(avisos, partida)
	assert_false(desenho.travessia_visivel(2), "fase apagada")
	assert_true(desenho.marcador_visivel(), "o marcador não pisca")


func test_o_marcador_fica_no_portao_e_a_travessia_vai_do_fim_da_rota_ao_portao() -> void:
	var desenho := _desenho_dos_avisos()
	var marcador: MeshInstance3D = desenho.get_node("MarcadorDeVida")
	assert_eq(Vector2(marcador.position.x, marcador.position.z), partida.fase.portao)
	# O disco de raio 2 e a borda escura por fora dele, na mesma malha (#255).
	assert_almost_eq(marcador.mesh.get_aabb().size.x / 2.0, 2.0 + ContornoEscuro.LARGURA, 0.001)
	var travessia: MeshInstance3D = desenho.get_node("TravessiaVermelha2")
	# Rota 2 acaba em (5, 0); o portão é (0, 0).
	assert_almost_eq(travessia.position.x, 2.5, 0.001)
	assert_almost_eq(travessia.mesh.get_aabb().size.z, 5.0, 0.001, "a borda dos lados não tem tampas")


func test_a_linha_aparece_com_a_tropa_sob_flechas_e_nao_cria_no_por_quadro() -> void:
	var desenho := _desenho_dos_avisos()
	var tropa := _tropa()
	var atirador := _atirador()
	avisos.receber(_flechada(tropa, atirador.id), partida)
	desenho.atualizar(avisos, partida)
	assert_eq(desenho.linhas_visiveis(), 1)
	var filhos := desenho.get_child_count()
	var gravadas := desenho.posicoes_gravadas()
	for _i in 10:
		desenho.atualizar(avisos, partida)
	assert_eq(desenho.get_child_count(), filhos, "nenhum nó novo")
	assert_eq(desenho.posicoes_gravadas(), gravadas, "ninguém se mexeu: nada regravado")
	atirador.s = 4.0
	desenho.atualizar(avisos, partida)
	assert_eq(desenho.posicoes_gravadas(), gravadas + 1, "o atirador andou: uma regravação")
	avisos.avancar(2.0)
	desenho.atualizar(avisos, partida)
	assert_eq(desenho.linhas_visiveis(), 0)


# A barra do topo e a tela de resultado

func test_a_barra_do_topo_pinta_as_vidas_de_vermelho_e_devolve_a_cor() -> void:
	var tela := await _tela()
	var barra: BarraDoTopo = tela.get_node("%BarraDoTopo")
	var normal := barra.cor_das_vidas()
	barra.destacar_vidas(true)
	assert_eq(barra.cor_das_vidas(), Color(1, 0.3, 0.25))
	barra.destacar_vidas(false)
	assert_eq(barra.cor_das_vidas(), normal)


func test_a_tela_de_resultado_mostra_a_linha_das_vidas_por_rota() -> void:
	var raiz := Control.new()
	add_child_autofree(raiz)
	var resultado := TelaDeResultado.new()
	raiz.add_child(resultado)
	resultado.montar(raiz)
	resultado.mostrar(false, 0, 13, 20, 4, 10, 50, 120, [3, 0, 4] as Array[int])
	var linhas: PackedStringArray = (raiz.get_node("%ResumoDoResultado") as Label).text.split("\n")
	assert_eq(linhas[linhas.size() - 1], "Vidas perdidas por rota: A 3, B 0, C 4")


# Pela tela

func _tela() -> TelaPartida:
	var vp := SubViewport.new()
	vp.size = Vector2i(1080, 1920)
	add_child_autofree(vp)
	var tela: TelaPartida = CENA.instantiate()
	tela.configurar_fase(Fabrica.fase_de_teste())
	vp.add_child(tela)
	tela.set_process(false)
	await wait_process_frames(2)
	return tela


func test_na_tela_a_flechada_pinta_o_numero_da_tropa_e_some_em_2_s_de_quadros() -> void:
	var tela := await _tela()
	var tropa := Fabrica.tropa_parada_na_rota_0(tela.partida, 10.0)
	tela.partida.eventos.emitir(Evento.Tipo.UNIDADE_ATINGIDA_DE_LONGE, 0, 0, tropa.unidades[0].id, tropa.id)
	tela._process(0.016)
	assert_eq(tela.desenho_de_tropas.numeros_visiveis(), PackedStringArray(["1 Flechas!"]))
	for _i in 100:
		tela._process(0.016)
	assert_eq(tela.desenho_de_tropas.numeros_visiveis(), PackedStringArray(["1 Flechas!"]), "1,6 s")
	for _i in 30:
		tela._process(0.016)
	assert_eq(tela.desenho_de_tropas.numeros_visiveis(), PackedStringArray(["1"]), "passou de 2 s")


func test_na_tela_o_aviso_nao_corre_em_pausa() -> void:
	var tela := await _tela()
	var tropa := Fabrica.tropa_parada_na_rota_0(tela.partida, 10.0)
	tela.partida.eventos.emitir(Evento.Tipo.UNIDADE_ATINGIDA_DE_LONGE, 0, 0, tropa.unidades[0].id, tropa.id)
	tela._process(0.016)
	tela.partida.relogio.pausar_tatica()
	for _i in 10:
		tela._process(1.0)
	assert_eq(tela.desenho_de_tropas.numeros_visiveis(), PackedStringArray(["1 Flechas!"]), "10 s de pausa")
	tela.partida.relogio.retomar()
	tela._process(2.5)
	assert_eq(tela.desenho_de_tropas.numeros_visiveis(), PackedStringArray(["1"]))


func test_na_tela_varios_passos_num_quadro_nao_engolem_o_aviso_de_vida_perdida() -> void:
	var tela := await _tela()
	tela.partida.relogio.definir_velocidade(2)
	var barra: BarraDoTopo = tela.get_node("%BarraDoTopo")
	var normal := barra.cor_das_vidas()
	# Três chegadas em passos diferentes do mesmo quadro: os eventos acumulam até a tela recolher.
	for rota in [0, 2, 2]:
		tela.partida.eventos.emitir(Evento.Tipo.INIMIGO_CHEGOU, 1, rota, 1)
		tela.partida.relogio.contar_passo()
	tela._process(0.016)
	assert_ne(barra.cor_das_vidas(), normal, "as vidas ficam vermelhas")
	assert_true(tela._leituras.desenho_dos_avisos.marcador_visivel())
	assert_eq(tela._leituras.desenho_dos_avisos.texto_do_marcador(), "-3")
	for _i in 70:
		tela._process(0.016)
	assert_eq(barra.cor_das_vidas(), normal, "depois de 1 s")


func test_na_tela_a_derrota_mostra_a_linha_das_vidas_por_rota() -> void:
	var tela := await _tela()
	# Quem conta as vidas por rota é o núcleo; a tela só lê o registro dele.
	tela.partida.registro.registrar_chegada(1, 0, 2)
	tela.partida.desistir()
	tela._process(0.016)
	var texto: String = tela.get_node("%ResumoDoResultado").text
	assert_true(texto.ends_with("Vidas perdidas por rota: A 0, B 2, C 0"), texto)
	assert_eq(texto.count("Vidas perdidas por rota"), 1)


func test_na_tela_a_travessia_que_pisca_nao_muda_de_fase_em_pausa_tatica_nem_de_menu() -> void:
	var tela := await _tela()
	tela.partida.eventos.emitir(Evento.Tipo.INIMIGO_CHEGOU, 1, 2, 1)
	tela._process(0.0625)
	var avisos_no_chao: DesenhoDosAvisos = tela._leituras.desenho_dos_avisos
	assert_true(avisos_no_chao.travessia_visivel(2), "acesa")
	var gravadas := avisos_no_chao.visibilidades_gravadas
	for pausa in [Relogio.Pausa.TATICA, Relogio.Pausa.MENU]:
		if pausa == Relogio.Pausa.TATICA:
			tela.partida.relogio.pausar_tatica()
		else:
			tela.partida.relogio.pausar_menu()
		for _i in 8:
			tela._process(0.5)
		assert_true(avisos_no_chao.travessia_visivel(2), "continua acesa na pausa %d" % pausa)
		assert_eq(avisos_no_chao.visibilidades_gravadas, gravadas, "nenhuma gravação na pausa %d" % pausa)
		tela.partida.relogio.retomar()
		tela.partida.relogio.retomar()
	tela._process(0.3125)
	assert_false(avisos_no_chao.travessia_visivel(2), "solta a pausa: volta a alternar")
	assert_eq(avisos_no_chao.visibilidades_gravadas, gravadas + 1)
