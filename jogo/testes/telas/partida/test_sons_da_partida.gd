extends "res://testes/apoio/base_de_tela.gd"
# A música de base e os efeitos da batalha (pedido do John em 26/12/2026: "uma canção base para a fase e os sons
# apartados que acontecem de acordo com a mecânica"), com um botão para cada um no menu de pausa.

const Fabrica := preload("res://testes/apoio/fabrica.gd")
const CENA := preload("res://telas/partida/tela_partida.tscn")
const CAMINHO := "user://teste_do_som.json"

var partida: Partida
var guarda: GuardaDoSom
var sons: SonsDaPartida
var ouvidos: Array[StringName] = []
var agora := 0


func before_each() -> void:
	partida = Partida.new(Fabrica.fase_com_ondas([Fabrica.onda([Fabrica.grupo(Fabrica.inimigo(), 2, 0)] as Array[FichaGrupoDeOnda])] as Array[FichaOnda]))
	guarda = GuardaDoSom.new()
	sons = SonsDaPartida.new()
	add_child_autofree(sons)
	sons.montar(guarda)
	ouvidos = []
	agora = 0
	sons.tocou.connect(func(nome: StringName) -> void: ouvidos.append(nome))


func after_each() -> void:
	DirAccess.remove_absolute(CAMINHO)


func _rodar(passos: int) -> void:
	for _i in passos:
		partida.avancar_passo()
		agora += 50
		sons.receber(partida.recolher_eventos(), partida, agora)


func _evento(tipo: Evento.Tipo, valor := 0, inimigo := 0) -> Array[Evento]:
	var evento := Evento.new()
	evento.tipo = tipo
	evento.valor = valor
	evento.inimigo = inimigo
	return [evento] as Array[Evento]


func test_a_musica_toca_em_volta_e_os_arquivos_existem() -> void:
	assert_true(sons.musica.playing)
	assert_true((sons.musica.stream as AudioStreamOggVorbis).loop)
	for efeito: Dictionary in SonsDaPartida.EFEITOS.values():
		for arquivo: String in efeito["arquivos"]:
			assert_true(ResourceLoader.exists("res://arte/sons/%s.wav" % arquivo), arquivo)
			assert_true(SonsDaPartida.ARQUIVOS.has(arquivo), arquivo)
			if efeito["grupo"] == SonsDaPartida.Grupo.AVISO:
				assert_gt(float(efeito["intervalo"]) / 1000.0, (SonsDaPartida.ARQUIVOS[arquivo] as AudioStream).get_length(), "não repete por cima de si")


func test_os_avisos_onda_vida_perdida_heroi_e_chefe() -> void:
	assert_eq(partida.chamar_primeira_onda(), Recusa.NENHUMA)
	_rodar(1)
	assert_true(ouvidos.has(&"onda"))
	ouvidos.clear()
	sons.receber(_evento(Evento.Tipo.INIMIGO_CHEGOU, 0), partida, 10000)
	assert_eq(ouvidos, [] as Array[StringName], "chegou sem tirar vida: calado")
	sons.receber(_evento(Evento.Tipo.INIMIGO_CHEGOU, 1), partida, 10000)
	sons.receber(_evento(Evento.Tipo.HEROI_CAIU), partida, 10000)
	var comum := partida.criar_inimigo(Fabrica.inimigo(), 0)
	sons.receber(_evento(Evento.Tipo.INIMIGO_ENTROU, 0, comum.id), partida, 10000)
	var chefe := partida.criar_inimigo(Fabrica.chefe(), 0)
	sons.receber(_evento(Evento.Tipo.INIMIGO_ENTROU, 0, chefe.id), partida, 10000)
	assert_eq(ouvidos, [&"vida_perdida", &"heroi_caiu", &"chefe"] as Array[StringName])
	# Sem som, os anteriores não terminam de soar: libera as vozes dos avisos.
	for voz: AudioStreamPlayer in sons._vozes[SonsDaPartida.Grupo.AVISO]:
		voz.stop()
	sons.receber(_evento(Evento.Tipo.CHEFE_EM_FURIA, 0, chefe.id), partida, 60000)
	assert_eq(ouvidos.back(), &"chefe", "a fúria soa como a chegada")
	assert_eq(ouvidos.size(), 4)


func _lutar(ficha: FichaUnidade) -> void:
	Fabrica.tropa_parada_na_rota_0(partida, 10.0, Fabrica.lista([ficha, ficha]))
	var inimigo := partida.criar_inimigo(Fabrica.inimigo(), 0)
	inimigo.vida = 10000.0
	inimigo.s = 6.0
	_rodar(300)


func test_infantaria_cavalaria_e_arqueiro_tem_cada_um_o_seu_som() -> void:
	_lutar(Fabrica.infantaria())
	assert_true(ouvidos.has(&"golpe"))
	assert_false(ouvidos.has(&"flecha") or ouvidos.has(&"golpe_da_cavalaria"))


func test_o_som_da_cavalaria() -> void:
	_lutar(Fabrica.cavalaria())
	assert_true(ouvidos.has(&"golpe_da_cavalaria"))
	assert_false(ouvidos.has(&"golpe"))


func test_o_som_da_flecha() -> void:
	_lutar(Fabrica.arqueiro())
	assert_true(ouvidos.has(&"flecha"))
	assert_false(ouvidos.has(&"flecha_da_torre"))


func test_a_torre_e_a_catapulta() -> void:
	partida.projeteis.lancar(Vector2.ZERO, 1, 1.0, Fonte.Tipo.TORRE, 20.0)
	sons.receber([] as Array[Evento], partida, 1000)
	assert_eq(ouvidos, [&"flecha_da_torre"] as Array[StringName])
	ouvidos.clear()
	partida.pedras.lancar(Vector2.ZERO, Vector2(5, 0), 1.0, 1.0, 2)
	sons.receber([] as Array[Evento], partida, 2000)
	assert_eq(ouvidos, [&"catapulta"] as Array[StringName], "o disparo")
	partida.pedras.em_voo.clear()
	sons.receber([] as Array[Evento], partida, 3000)
	assert_eq(ouvidos, [&"catapulta", &"pedra"] as Array[StringName], "e a queda")
	sons.receber([] as Array[Evento], partida, 4000)
	assert_eq(ouvidos.size(), 2, "uma vez só")


func test_o_arqueiro_que_atira_encostado_no_inimigo_tambem_soa() -> void:
	var inimigo := partida.criar_inimigo(Fabrica.inimigo(), 0)
	partida.projeteis.lancar(partida.mapa.ponto_do(inimigo), inimigo.id, 1.0, Fonte.Tipo.ARQUEIRO, 20.0)
	_rodar(1)
	assert_eq(partida.projeteis.em_voo.size(), 0, "chegou no passo em que saiu")
	assert_true(ouvidos.has(&"flecha"))


func test_um_aviso_nao_corta_o_outro() -> void:
	sons.tocar(&"chefe", 0)
	for quando in [100, 1500, 3000]:
		sons.tocar(&"vida_perdida", quando)
	sons.tocar(&"onda", 3000)
	assert_true(sons._vozes[SonsDaPartida.Grupo.AVISO].any(func(voz: AudioStreamPlayer) -> bool: return voz.playing and voz.stream == SonsDaPartida.ARQUIVOS["chefe"]))


func test_mexer_nos_efeitos_com_o_menu_aberto_nao_recomeca_a_musica() -> void:
	await wait_seconds(0.4)
	var antes := sons.musica.get_playback_position()
	assert_gt(antes, 0.1)
	sons.pausar_a_musica()
	guarda.efeitos = false
	sons.aplicar_a_guarda()
	assert_true(sons.musica.stream_paused)
	sons.musica.stream_paused = false
	assert_gt(sons.musica.get_playback_position(), 0.1, "segue de onde estava")
	sons.pausar_a_musica()
	guarda.musica = false
	sons.aplicar_a_guarda()
	guarda.musica = true
	sons.aplicar_a_guarda()
	assert_false(sons.musica.playing, "ligada no menu, espera o jogo voltar")
	sons.receber([] as Array[Evento], partida, 5000)
	assert_true(sons.musica.playing and not sons.musica.stream_paused)


func test_muitos_golpes_juntos_nao_viram_barulho_e_o_aviso_sempre_sai() -> void:
	for i in 50:
		sons.tocar(&"golpe", 1000 + i)
	assert_eq(ouvidos.size(), 1, "espera o intervalo")
	ouvidos.clear()
	for i in 40:
		sons.tocar(&"golpe", 2000 + i * 1000)
	assert_eq(ouvidos.size(), SonsDaPartida.VOZES_DO_COMBATE - 1, "só as vozes livres")
	sons.tocar(&"vida_perdida", 2000)
	assert_eq(ouvidos.back(), &"vida_perdida")


func test_desligar_a_musica_nao_cala_os_efeitos_e_o_contrario() -> void:
	guarda.musica = false
	sons.aplicar_a_guarda()
	assert_false(sons.musica.playing)
	sons.tocar(&"onda", 1000)
	assert_eq(ouvidos.size(), 1)
	guarda.musica = true
	guarda.efeitos = false
	sons.aplicar_a_guarda()
	assert_true(sons.musica.playing)
	assert_false(sons._vozes[SonsDaPartida.Grupo.AVISO].any(func(voz: AudioStreamPlayer) -> bool: return voz.playing), "cala na hora")
	sons.tocar(&"onda", 9000)
	assert_eq(ouvidos.size(), 1)


func test_a_guarda_fica_no_aparelho_e_arquivo_estragado_vale_tudo_ligado() -> void:
	var primeira := GuardaDoSom.new(CAMINHO)
	assert_true(primeira.musica and primeira.efeitos)
	primeira.musica = false
	assert_true(primeira.gravar())
	var segunda := GuardaDoSom.new(CAMINHO)
	assert_false(segunda.musica)
	assert_true(segunda.efeitos)
	for conteudo in ["{", "[]", "{\"versao\": 9, \"musica\": false}"]:
		var arquivo := FileAccess.open(CAMINHO, FileAccess.WRITE)
		arquivo.store_string(conteudo)
		arquivo.close()
		assert_true(GuardaDoSom.new(CAMINHO).musica, conteudo)


func _montar_a_tela(altura := 1920) -> TelaPartida:
	var vp := SubViewport.new()
	vp.size = Vector2i(1080, altura)
	add_child_autofree(vp)
	var tela: TelaPartida = CENA.instantiate()
	tela.caminho_do_som = CAMINHO
	vp.add_child(tela)
	tela.set_process(false)
	await wait_process_frames(2)
	return tela


func test_os_botoes_do_menu_ligam_desligam_e_guardam() -> void:
	for altura in [1440, 2340]:
		DirAccess.remove_absolute(CAMINHO)
		var tela := await _montar_a_tela(altura)
		tela._pausas.abrir_o_menu()
		assert_true(tela._sons.musica.stream_paused, "o menu cala a música sem esperar o quadro")
		await wait_process_frames(2)
		var musica: Button = tela.get_node("%BotaoMusica")
		var efeitos: Button = tela.get_node("%BotaoEfeitos")
		assert_eq([musica.text, efeitos.text], ["Música: ligada", "Efeitos: ligados"])
		for nome in ["%BotaoContinuar", "%BotaoMusica", "%BotaoEfeitos", "%BotaoDesistir"]:
			assert_true(Rect2(0, 0, 1080, altura).encloses((tela.get_node(nome) as Control).get_global_rect()), "%s em %d" % [nome, altura])
		musica.pressed.emit()
		efeitos.pressed.emit()
		assert_eq([musica.text, efeitos.text], ["Música: desligada", "Efeitos: desligados"])
		assert_false(tela._sons.musica.playing)
		assert_false(GuardaDoSom.new(CAMINHO).musica or GuardaDoSom.new(CAMINHO).efeitos)
		musica.pressed.emit()
		tela.partida.relogio.retomar()
		tela._process(0.0)
		assert_true(tela._sons.musica.playing and not tela._sons.musica.stream_paused, "de volta ao jogo, a música volta")


func test_no_fim_da_partida_a_musica_para() -> void:
	var tela := await _montar_a_tela()
	tela._mostrar_fim()
	assert_false(tela._sons.musica.playing)
