extends "res://testes/apoio/base_de_tela.gd"
# O registro da partida na tela (T7, #117; P0-08): as medidas de relógio de parede, o texto, o painel
# selecionável e o arquivo em `user://`.

const Fabrica := preload("res://testes/apoio/fabrica.gd")
const CENA := preload("res://telas/partida/tela_partida.tscn")
const ARQUIVO := "user://teste_t7_registro_da_partida.txt"

var partida: Partida
var medidas: MedidasDaTela


## Uma fase com duas ondas: a medida dos quadros só começa quando a primeira onda começa.
func _fase() -> FichaFase:
	var ondas: Array[FichaOnda] = []
	for _i in 2:
		var grupos: Array[FichaGrupoDeOnda] = [Fabrica.grupo(Fabrica.inimigo(), 1, 0)]
		ondas.append(Fabrica.onda(grupos))
	return Fabrica.fase_com_ondas(ondas)


func before_each() -> void:
	partida = Partida.new(_fase())
	medidas = MedidasDaTela.new()
	assert_eq(partida.chamar_primeira_onda(), Recusa.NENHUMA, "a primeira onda começa: só então os quadros contam")
	_apagar_o_arquivo()


func after_each() -> void:
	_apagar_o_arquivo()


func _apagar_o_arquivo() -> void:
	if FileAccess.file_exists(ARQUIVO):
		DirAccess.remove_absolute(ARQUIVO)


# As medidas

func test_tres_pausas_taticas_de_2_s_valem_3_e_6() -> void:
	medidas.medir(partida, 0.016)
	for _i in 3:
		partida.relogio.pausar_tatica()
		medidas.medir(partida, 1.0)
		medidas.medir(partida, 1.0)
		partida.relogio.retomar()
		medidas.medir(partida, 0.016)
	assert_eq(medidas.pausas_taticas, 3)
	assert_almost_eq(medidas.segundos_em_pausa_tatica, 6.0, 0.0001)
	assert_eq(medidas.pausas_de_menu, 0)
	assert_eq(medidas.segundos_em_2x, 0.0)


func test_a_pausa_de_menu_conta_a_parte_e_voltar_do_menu_para_a_tatica_nao_e_pausa_nova() -> void:
	medidas.medir(partida, 0.016)
	partida.relogio.pausar_tatica()
	medidas.medir(partida, 1.0)
	partida.relogio.pausar_menu()
	for _i in 3:
		medidas.medir(partida, 1.0)
	partida.relogio.retomar()
	assert_eq(partida.relogio.pausa, Relogio.Pausa.TATICA, "o menu devolve à pausa tática")
	medidas.medir(partida, 2.0)
	assert_eq(medidas.pausas_taticas, 1)
	assert_eq(medidas.pausas_de_menu, 1)
	assert_almost_eq(medidas.segundos_em_pausa_tatica, 3.0, 0.0001)
	assert_almost_eq(medidas.segundos_em_pausa_de_menu, 3.0, 0.0001)


func test_um_segundo_em_2x_vale_1_e_em_pausa_ou_em_1x_nao_conta() -> void:
	partida.relogio.definir_velocidade(2)
	medidas.medir(partida, 1.0)
	assert_almost_eq(medidas.segundos_em_2x, 1.0, 0.0001)
	partida.relogio.pausar_tatica()
	medidas.medir(partida, 5.0)
	assert_almost_eq(medidas.segundos_em_2x, 1.0, 0.0001, "pausado em 2x não é 2x")
	partida.relogio.retomar()
	partida.relogio.definir_velocidade(1)
	medidas.medir(partida, 5.0)
	assert_almost_eq(medidas.segundos_em_2x, 1.0, 0.0001)


func test_nada_conta_com_a_partida_encerrada() -> void:
	partida.desistir()
	partida.relogio.definir_velocidade(2)
	medidas.medir(partida, 5.0)
	partida.relogio.pausar_tatica()
	medidas.medir(partida, 5.0)
	assert_eq(medidas.segundos_em_2x, 0.0)
	assert_eq(medidas.pausas_taticas, 0)
	assert_eq(medidas.segundos_em_pausa_tatica, 0.0)


# Os quadros (T11, #169)

func _quadros(quantos: int, delta: float) -> void:
	for _i in quantos:
		medidas.medir(partida, delta)


func test_cem_quadros_de_20_ms_em_1x_dao_50_por_segundo_sem_lentos() -> void:
	_quadros(100, 0.02)
	assert_eq(medidas.texto_dos_quadros(1), "50 (pior quadro 20 ms; 0 lentos de 100)")


func test_um_quadro_de_50_ms_no_meio_e_o_pior_e_conta_como_lento() -> void:
	_quadros(50, 0.02)
	medidas.medir(partida, 0.05)
	_quadros(49, 0.02)
	assert_eq(medidas.texto_dos_quadros(1), "49 (pior quadro 50 ms; 1 lentos de 100)")


func test_quadros_de_2x_vao_para_a_linha_de_2x_e_nao_para_a_de_1x() -> void:
	_quadros(10, 0.02)
	partida.relogio.definir_velocidade(2)
	_quadros(10, 0.04)
	assert_eq(medidas.texto_dos_quadros(2), "25 (pior quadro 40 ms; 10 lentos de 10)")
	assert_eq(medidas.texto_dos_quadros(1), "50 (pior quadro 20 ms; 0 lentos de 10)")


func test_quadros_em_pausa_tatica_ou_de_menu_nao_contam() -> void:
	partida.relogio.pausar_tatica()
	_quadros(10, 0.02)
	partida.relogio.pausar_menu()
	_quadros(10, 0.02)
	assert_eq(medidas.texto_dos_quadros(1), "sem medida")
	assert_eq(medidas.texto_dos_quadros(2), "sem medida")
	partida.relogio.retomar()
	partida.relogio.retomar()
	_quadros(5, 0.02)
	assert_eq(medidas.quadros[0], 5)


func test_quadro_de_2_s_e_travada_e_nao_estraga_media_nem_pior_quadro() -> void:
	_quadros(10, 0.02)
	medidas.medir(partida, 2.0)
	_quadros(10, 0.02)
	assert_eq(medidas.travadas, 1)
	assert_eq(medidas.texto_dos_quadros(1), "50 (pior quadro 20 ms; 0 lentos de 20)")
	partida.relogio.definir_velocidade(2)
	medidas.medir(partida, 3.0)
	assert_eq(medidas.travadas, 2)
	assert_eq(medidas.texto_dos_quadros(2), "sem medida", "a travada em 2x também fica fora")


func test_quadros_antes_da_primeira_onda_nao_contam_nem_lentos_nem_pior_nem_travadas() -> void:
	var sem_onda := Partida.new(_fase())
	for _i in 5:
		medidas.medir(sem_onda, 0.02)
	medidas.medir(sem_onda, 0.2)
	medidas.medir(sem_onda, 2.0)
	assert_eq(medidas.texto_dos_quadros(1), "sem medida")
	assert_eq(medidas.travadas, 0)
	assert_eq(medidas.quadros_lentos[0], 0)
	assert_eq(medidas.pior_quadro[0], 0.0)
	sem_onda.chamar_primeira_onda()
	medidas.medir(sem_onda, 0.02)
	assert_eq(medidas.texto_dos_quadros(1), "50 (pior quadro 20 ms; 0 lentos de 1)", "a partir do começo da primeira onda conta")


func test_limite_da_travada_um_segundo_entra_e_um_segundo_e_um_pouco_e_travada() -> void:
	medidas.medir(partida, 1.0)
	assert_eq(medidas.travadas, 0)
	assert_eq(medidas.quadros[0], 1)
	medidas.medir(partida, 1.0001)
	assert_eq(medidas.travadas, 1)
	assert_eq(medidas.quadros[0], 1)


func test_limite_do_quadro_lento_0_0334_nao_e_lento_e_0_0335_e() -> void:
	medidas.medir(partida, 0.0334)
	assert_eq(medidas.quadros_lentos[0], 0)
	medidas.medir(partida, 0.0335)
	assert_eq(medidas.quadros_lentos[0], 1)


func test_o_pior_quadro_em_ms_arredonda_para_cima_sem_erro_de_ponto_flutuante() -> void:
	medidas.medir(partida, 0.05)
	assert_eq(medidas.texto_dos_quadros(1), "20 (pior quadro 50 ms; 1 lentos de 1)")
	var outra := MedidasDaTela.new()
	outra.medir(partida, 0.0334)
	assert_eq(outra.texto_dos_quadros(1), "30 (pior quadro 34 ms; 0 lentos de 1)")


func test_sem_nenhum_quadro_em_2x_diz_sem_medida() -> void:
	_quadros(10, 0.02)
	assert_eq(medidas.texto_dos_quadros(2), "sem medida")


func test_depois_do_fim_da_partida_nenhum_quadro_conta() -> void:
	_quadros(5, 0.02)
	partida.desistir()
	_quadros(10, 0.02)
	medidas.medir(partida, 3.0)
	assert_eq(medidas.quadros[0], 5)
	assert_eq(medidas.travadas, 0)


func test_medir_mil_quadros_nao_cria_objeto() -> void:
	_quadros(10, 0.02)
	var antes := Performance.get_monitor(Performance.OBJECT_COUNT)
	_quadros(1000, 0.02)
	assert_eq(Performance.get_monitor(Performance.OBJECT_COUNT), antes)
	assert_eq(medidas.quadros[0], 1010)


# O texto

func test_o_texto_e_o_registro_da_partida_e_as_dez_linhas_da_tela() -> void:
	medidas.pausas_taticas = 3
	medidas.segundos_em_pausa_tatica = 40.6
	medidas.pausas_de_menu = 1
	medidas.segundos_em_pausa_de_menu = 12.2
	medidas.segundos_em_2x = 95.0
	medidas.quadros = [20431, 0]
	medidas.segundos_dos_quadros = [352.2, 0.0]
	medidas.pior_quadro = [0.0405, 0.0]
	medidas.quadros_lentos = [12, 0]
	medidas.travadas = 2
	var texto := RegistroNaTela.texto(partida, medidas, "v0.1.0 · a1b2c3d", "2026-12-05 14:32")
	var esperado := partida.registro.como_texto() + "\n\n" + "\n".join([
		"versão: v0.1.0 · a1b2c3d",
		"data: 2026-12-05 14:32",
		"pausas táticas: 3",
		"tempo em pausa tática em segundos: 41",
		"pausas de menu: 1",
		"tempo em pausa de menu em segundos: 12",
		"tempo em 2x em segundos: 95",
		"quadros por segundo em 1x: 58 (pior quadro 41 ms; 12 lentos de 20431)",
		"quadros por segundo em 2x: sem medida",
		"travadas de mais de 1 segundo: 2",
	])
	assert_eq(texto, esperado)


func test_o_texto_das_vidas_por_rota_usa_as_letras() -> void:
	assert_eq(RegistroNaTela.texto_das_vidas_por_rota([3, 0, 4] as Array[int]), "esquerda 3, meio 0, direita 4")


func test_a_data_de_agora_tem_o_formato_de_data_e_hora_sem_segundos() -> void:
	var data := RegistroNaTela.data_de_agora()
	assert_eq(data.length(), 16)
	assert_eq(data[10], " ")
	assert_eq(data[4], "-")
	assert_eq(data[13], ":")


func test_gravar_sobrescreve_e_falhar_devolve_falso_sem_erro() -> void:
	assert_true(RegistroNaTela.gravar("um", ARQUIVO))
	assert_true(RegistroNaTela.gravar("dois", ARQUIVO))
	assert_eq(FileAccess.get_file_as_string(ARQUIVO), "dois")
	assert_false(RegistroNaTela.gravar("x", "user://pasta_que_nao_existe_t7/arquivo.txt"))
	assert_false(RegistroNaTela.gravar("x", "user://"), "um diretório não abre para escrita")
	assert_false(RegistroNaTela.gravar("x", ""), "caminho vazio")


# O painel

func _resultado() -> TelaDeResultado:
	var raiz := Control.new()
	raiz.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child_autofree(raiz)
	var resultado := TelaDeResultado.new()
	raiz.add_child(resultado)
	resultado.montar(raiz)
	resultado.mostrar(false, 0, 10, 20, 3, 10, 5, 90)
	resultado.definir_o_registro("linha um\nlinha dois")
	return resultado


func test_o_botao_registro_abre_o_painel_com_o_texto_so_de_leitura_e_fechar_esconde() -> void:
	var resultado := _resultado()
	var raiz := resultado.owner
	var painel: Control = raiz.get_node("%PainelDoRegistro")
	assert_false(painel.visible)
	assert_eq((raiz.get_node("%BotaoRegistro") as Button).text, "Registro da partida")
	raiz.get_node("%BotaoRegistro").pressed.emit()
	assert_true(painel.visible)
	var campo: TextEdit = raiz.get_node("%TextoDoRegistro")
	assert_eq(campo.text, "linha um\nlinha dois")
	assert_false(campo.editable, "só leitura")
	assert_true(campo.selecting_enabled, "dá para selecionar")
	raiz.get_node("%BotaoFecharRegistro").pressed.emit()
	assert_false(painel.visible)


func test_o_texto_so_de_leitura_e_claro_sobre_o_fundo_escuro() -> void:
	var resultado := _resultado()
	var campo: TextEdit = resultado.owner.get_node("%TextoDoRegistro")
	var cor := campo.get_theme_color("font_readonly_color")
	assert_gt(cor.get_luminance(), 0.7)
	assert_eq(cor.a, 1.0, "o padrão do tema é meio transparente e fica cinza e apagado")


func test_copiar_entrega_o_texto_ao_copiador_e_avisa() -> void:
	var resultado := _resultado()
	var painel: PainelDoRegistro = resultado.owner.get_node("%PainelDoRegistro")
	var recebidos: Array[String] = []
	painel.copiador = func(texto: String) -> bool:
		recebidos.append(texto)
		return true
	resultado.owner.get_node("%BotaoRegistro").pressed.emit()
	resultado.owner.get_node("%BotaoCopiarRegistro").pressed.emit()
	assert_eq(recebidos, ["linha um\nlinha dois"] as Array[String])
	assert_eq(resultado.owner.get_node("%AvisoDoRegistro").text, PainelDoRegistro.AVISO_COPIADO)


func test_copiar_que_falha_avisa_e_nao_quebra_nem_perde_o_texto() -> void:
	var resultado := _resultado()
	var painel: PainelDoRegistro = resultado.owner.get_node("%PainelDoRegistro")
	painel.copiador = func(_texto: String) -> bool: return false
	resultado.owner.get_node("%BotaoRegistro").pressed.emit()
	resultado.owner.get_node("%BotaoCopiarRegistro").pressed.emit()
	assert_eq(resultado.owner.get_node("%AvisoDoRegistro").text, PainelDoRegistro.AVISO_NAO_COPIOU)
	assert_true(painel.visible, "a tela segue de pé")
	assert_eq(resultado.owner.get_node("%TextoDoRegistro").text, "linha um\nlinha dois")


func test_copiar_sem_copiador_valido_tambem_nao_quebra() -> void:
	var resultado := _resultado()
	var painel: PainelDoRegistro = resultado.owner.get_node("%PainelDoRegistro")
	painel.copiador = Callable()
	resultado.owner.get_node("%BotaoCopiarRegistro").pressed.emit()
	assert_eq(resultado.owner.get_node("%AvisoDoRegistro").text, PainelDoRegistro.AVISO_NAO_COPIOU)


func test_cada_toque_em_copiar_chama_o_copiador_injetado_e_o_aviso_manda_selecionar_se_nao_colar() -> void:
	# Nenhum teste toca a área de transferência de verdade: o copiador padrão só roda em produção.
	var resultado := _resultado()
	var painel: PainelDoRegistro = resultado.owner.get_node("%PainelDoRegistro")
	var chamadas: Array[String] = []
	painel.copiador = func(texto: String) -> bool:
		chamadas.append(texto)
		return true
	resultado.owner.get_node("%BotaoCopiarRegistro").pressed.emit()
	resultado.owner.get_node("%BotaoCopiarRegistro").pressed.emit()
	assert_eq(chamadas.size(), 2)
	assert_eq(resultado.owner.get_node("%AvisoDoRegistro").text, "Copiado. Se não colar, selecione o texto acima.")


func test_o_aviso_depois_de_copiar_cabe_nas_quatro_larguras() -> void:
	# O projeto estica a tela a partir de 1080 de largura; o título do painel pede uns 515 px, então
	# abaixo de ~620 o painel inteiro (não só o aviso) já não cabe e isso não é um formato real.
	for largura in [1080, 960, 840, 720]:
		var vp := SubViewport.new()
		vp.size = Vector2i(largura, 1920)
		add_child_autofree(vp)
		var raiz := Control.new()
		raiz.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		vp.add_child(raiz)
		var resultado := TelaDeResultado.new()
		raiz.add_child(resultado)
		resultado.montar(raiz)
		resultado.mostrar(false, 0, 10, 20, 3, 10, 5, 90)
		resultado.definir_o_registro("x")
		var painel: PainelDoRegistro = raiz.get_node("%PainelDoRegistro")
		painel.copiador = func(_texto: String) -> bool: return true
		raiz.get_node("%BotaoRegistro").pressed.emit()
		raiz.get_node("%BotaoCopiarRegistro").pressed.emit()
		await wait_process_frames(2)
		var aviso: Label = raiz.get_node("%AvisoDoRegistro")
		assert_eq(aviso.get_visible_line_count(), aviso.get_line_count(), "nenhuma linha cortada em %d" % largura)
		assert_lte(aviso.get_line_count(), 2, "em %d" % largura)
		assert_true(Rect2(0, 0, largura, 1920).encloses(aviso.get_global_rect()), "dentro da tela em %d" % largura)


# Pela tela

func _tela(caminho: String) -> TelaPartida:
	var vp := SubViewport.new()
	vp.size = Vector2i(1080, 1920)
	add_child_autofree(vp)
	var tela: TelaPartida = CENA.instantiate()
	tela.configurar_fase(_fase())
	tela.caminho_do_registro = caminho
	vp.add_child(tela)
	tela.set_process(false)
	await wait_process_frames(2)
	return tela


func test_ao_terminar_a_partida_o_painel_tem_o_registro_e_o_arquivo_tem_a_versao() -> void:
	var tela := await _tela(ARQUIVO)
	tela.partida.desistir()
	tela._process(0.016)
	var texto: String = tela.get_node("%TextoDoRegistro").text
	assert_true(texto.begins_with(tela.partida.registro.como_texto()), "o registro da partida que acabou")
	assert_true(texto.contains("\nversão: %s\n" % Versao.atual()))
	assert_true(texto.contains("\npausas táticas: 0\n"))
	assert_true(texto.ends_with("\nquadros por segundo em 2x: sem medida\ntravadas de mais de 1 segundo: 0"), "dez linhas da tela; a das vidas por rota é a do núcleo")
	assert_true(texto.contains("\ntempo em 2x em segundos: 0\nquadros por segundo em 1x: sem medida\n"))
	assert_eq(texto.count("vidas perdidas por rota"), 1)
	assert_true(FileAccess.file_exists(ARQUIVO))
	assert_eq(FileAccess.get_file_as_string(ARQUIVO), texto)
	assert_true(FileAccess.get_file_as_string(ARQUIVO).contains("versão: %s" % Versao.atual()))


func test_sem_caminho_a_tela_nao_grava_arquivo() -> void:
	var tela := await _tela("")
	tela.partida.desistir()
	tela._process(0.016)
	assert_false(FileAccess.file_exists(ARQUIVO))
	assert_ne(tela.get_node("%TextoDoRegistro").text, "")


func test_falha_ao_gravar_nao_quebra_a_tela_de_resultado() -> void:
	var tela := await _tela("user://pasta_que_nao_existe_t7/registro.txt")
	tela.partida.desistir()
	tela._process(0.016)
	assert_true(tela.get_node("%TelaDeResultado").visible)
	assert_ne(tela.get_node("%TextoDoRegistro").text, "")


func test_a_tela_mede_pausa_e_2x_pelo_process_e_o_registro_mostra() -> void:
	var tela := await _tela("")
	tela.partida.chamar_primeira_onda()
	tela.partida.relogio.definir_velocidade(2)
	tela._process(1.0)
	tela.partida.relogio.pausar_tatica()
	tela._process(2.0)
	tela.partida.relogio.retomar()
	tela.partida.relogio.pausar_menu()
	tela._process(3.0)
	tela.partida.relogio.retomar()
	tela.partida.desistir()
	tela._process(0.016)
	var texto: String = tela.get_node("%TextoDoRegistro").text
	assert_true(texto.contains("\npausas táticas: 1\n"), texto)
	assert_true(texto.contains("\ntempo em pausa tática em segundos: 2\n"), texto)
	assert_true(texto.contains("\npausas de menu: 1\n"), texto)
	assert_true(texto.contains("\ntempo em pausa de menu em segundos: 3\n"), texto)
	assert_true(texto.contains("\ntempo em 2x em segundos: 1\nquadros por segundo em 1x: sem medida\n"), texto)
	assert_true(texto.contains("\nquadros por segundo em 2x: 1 (pior quadro 1000 ms; 1 lentos de 1)\n"), texto)
	assert_true(texto.ends_with("\ntravadas de mais de 1 segundo: 0"), texto)


func test_o_botao_e_o_painel_do_registro_cabem_na_tela_em_todos_os_formatos() -> void:
	for altura in [1920, 2340, 2520, 1440]:
		var vp := SubViewport.new()
		vp.size = Vector2i(1080, altura)
		add_child_autofree(vp)
		var tela: TelaPartida = CENA.instantiate()
		tela.configurar_fase(Fabrica.fase_de_teste())
		vp.add_child(tela)
		tela.set_process(false)
		await wait_process_frames(2)
		tela.partida.desistir()
		tela._process(0.016)
		await wait_process_frames(2)
		var area := Rect2(Vector2.ZERO, Vector2(1080, altura))
		var abrir: Control = tela.get_node("%BotaoRegistro")
		var voltar: Control = tela.get_node("%BotaoVoltarDoResultado")
		assert_true(area.encloses(abrir.get_global_rect()), "botão do registro em %d" % altura)
		assert_lt(abrir.get_global_rect().end.y, voltar.get_global_rect().position.y + 1.0, "um acima do outro em %d" % altura)
		assert_gte(abrir.get_global_rect().size.y, 120.0)
		tela.get_node("%BotaoRegistro").pressed.emit()
		await wait_process_frames(2)
		for nome in ["BotaoCopiarRegistro", "BotaoFecharRegistro", "TextoDoRegistro"]:
			assert_true(area.encloses(tela.get_node("%" + nome).get_global_rect()), "%s em %d" % [nome, altura])
		assert_gt(tela.get_node("%TextoDoRegistro").get_global_rect().size.y, 400.0, "o texto tem espaço para rolar em %d" % altura)
