extends "res://testes/apoio/base_de_tela.gd"

const Fabrica := preload("res://testes/apoio/fabrica.gd")
const CENA := preload("res://telas/partida/tela_partida.tscn")
const ArteDeTeste := preload("res://testes/apoio/arte_de_teste.gd")
const FaseDeEnsaio := preload("res://testes/apoio/fase_de_ensaio.gd")
const ALTURAS := [1920, 2340, 2520, 1440]

var _vp: SubViewport


func _fase_de_uma_onda(vidas := 20) -> FichaFase:
	var grupos: Array[FichaGrupoDeOnda] = [Fabrica.grupo(Fabrica.inimigo(), 2, 0)]
	var ondas: Array[FichaOnda] = [Fabrica.onda(grupos)]
	var fase := Fabrica.fase_com_ondas(ondas, 10.0)
	fase.vidas = vidas
	return fase


## Por padrão desliga o `_process` automático: os testes chamam `tela._process(delta)` com
## delta fixo, e o resultado não depende da velocidade da máquina.
func _montar(altura := 1920, fase: FichaFase = null, carga := 0, automatico := false) -> TelaPartida:
	_vp = SubViewport.new()
	_vp.size = Vector2i(1080, altura)
	add_child_autofree(_vp)
	var tela: TelaPartida = CENA.instantiate()
	if fase != null:
		tela.configurar_fase(fase)
	tela.carga = carga
	_vp.add_child(tela)
	tela.set_process(automatico)
	await wait_process_frames(1)
	return tela


func _avancar_ate_o_fim(tela: TelaPartida, limite := 5000) -> void:
	tela.partida.chamar_primeira_onda()
	var n := 0
	while tela.partida.estado == Partida.Estado.EM_CURSO and n < limite:
		tela.partida.avancar_passo()
		n += 1


func test_ao_entrar_a_partida_espera_o_jogador_chamar_a_primeira_onda() -> void:
	var tela := await _montar(1920, _fase_de_uma_onda())
	assert_eq(tela.get_node("%Vidas").text, "20")
	assert_false(tela.get_node("%TelaDeResultado").visible)
	assert_eq(tela.partida.estado, Partida.Estado.EM_CURSO)
	assert_false(tela.partida.ondas.ja_comecou())


## Mudou em 26/12/2026, pedido do John (barra do topo num quadro só, com ícone e número): antes "Comida 1000",
## "Vidas 20" e "Onda 1 de 2 · próxima em 10 s"; depois "1.000", "20" e "Onda 1/2" com "10 s" à parte.
func test_ao_entrar_a_barra_mostra_recursos_vidas_e_onda() -> void:
	var tela := await _montar(1920, _fase_de_uma_onda())
	assert_eq(tela.get_node("%Comida").text, "1.000")
	assert_eq(tela.get_node("%Ouro").text, "1.000")
	assert_eq(tela.get_node("%Vidas").text, "20")
	assert_eq(tela.get_node("%Onda").text, "Toque no sinalizador para começar")


func test_a_comida_sobe_com_a_renda_do_tempo() -> void:
	var tela := await _montar(1920, _fase_de_uma_onda())
	tela.partida.chamar_primeira_onda()
	for _i in 20:
		tela._process(0.05)
	assert_eq(tela.get_node("%Comida").text, "1.001")
	assert_eq(tela.get_node("%Ouro").text, "1.001")


func test_o_texto_da_onda_acompanha_a_contagem() -> void:
	var grupos: Array[FichaGrupoDeOnda] = [Fabrica.grupo(Fabrica.inimigo(), 1, 0)]
	var ondas: Array[FichaOnda] = [Fabrica.onda(grupos), Fabrica.onda(grupos)]
	var tela := await _montar(1920, Fabrica.fase_com_ondas(ondas, 10.0))
	tela.partida.chamar_primeira_onda()
	tela._process(0.0)
	assert_eq(tela.get_node("%Onda").text, "Onda 1/2")
	assert_eq(tela.get_node("%TempoDaOnda").text, "10 s")
	for _i in 30:
		tela._process(0.05)
	assert_eq(tela.get_node("%Onda").text, "Onda 1/2")
	assert_eq(tela.get_node("%TempoDaOnda").text, "9 s")
	for _i in 175:
		tela._process(0.05)
	assert_eq(tela.partida.ondas.iniciadas, 2)
	assert_eq(tela.get_node("%Onda").text, "Onda 2/2")
	assert_false(tela.get_node("%TempoDaOnda").is_visible_in_tree(), "sem próxima, sem contagem")


func test_os_textos_da_barra_do_topo_so_sao_refeitos_quando_o_valor_muda() -> void:
	var tela := await _montar(1920, _fase_de_uma_onda())
	tela._process(0.0)
	var barra: BarraDoTopo = tela.get_node("%BarraDoTopo")
	var antes := barra.refeitos
	for _i in 30:
		tela._process(0.05)
	assert_eq(barra.refeitos, antes, "antes da 1ª onda só a renda não corre: nada muda")
	tela.partida.vidas = 7
	tela._process(0.0)
	assert_eq(barra.refeitos, antes + 1)
	assert_eq(tela.get_node("%Vidas").text, "7")


func test_o_desenho_mostra_o_inimigo_que_entrou() -> void:
	var tela := await _montar(1920, _fase_de_uma_onda())
	tela.partida.chamar_primeira_onda()
	for _i in 5:
		tela.partida.avancar_passo()
	tela._process(0.0)
	# Mudou no #207: os dois inimigos da onda entram num bloco, no mesmo passo; antes 1 visível
	# (o segundo entrava 1 s depois), depois 2.
	assert_eq(tela.desenho.instancias_visiveis(FichaUnidade.Linha.INFANTARIA), 2)


func test_derrota_mostra_o_painel_e_zera_as_vidas() -> void:
	var tela := await _montar(1920, _fase_de_uma_onda())
	tela.partida.vidas = 1
	_avancar_ate_o_fim(tela)
	tela._process(0.0)
	assert_true(tela.get_node("%TelaDeResultado").visible)
	assert_eq(tela.get_node("%TituloDoResultado").text, "Derrota")
	assert_eq(tela.get_node("%Vidas").text, "0")


func test_vitoria_mostra_o_painel() -> void:
	var tela := await _montar(1920, _fase_de_uma_onda(20))
	_avancar_ate_o_fim(tela)
	tela._process(0.0)
	assert_eq(tela.partida.estado, Partida.Estado.VITORIA)
	assert_true(tela.get_node("%TelaDeResultado").visible)
	assert_eq(tela.get_node("%TituloDoResultado").text, "Vitória")
	assert_eq(tela.get_node("%Vidas").text, "18")


func test_depois_do_fim_a_tela_para_de_avancar() -> void:
	var tela := await _montar(1920, _fase_de_uma_onda())
	_avancar_ate_o_fim(tela)
	tela._process(0.0)
	var passo := tela.partida.relogio.passo
	tela._process(0.4)
	assert_eq(tela.partida.relogio.passo, passo)
	assert_false(tela.is_processing())


func test_o_processamento_automatico_para_sozinho_no_fim() -> void:
	var tela := await _montar(1920, _fase_de_uma_onda(), 0, true)
	assert_true(tela.is_processing())
	_avancar_ate_o_fim(tela)
	await wait_process_frames(2)
	assert_false(tela.is_processing())


func test_so_o_botao_do_fim_emite_voltar_e_o_menu_nao() -> void:
	var tela := await _montar(1920, _fase_de_uma_onda())
	watch_signals(tela)
	tela.get_node("%BotaoMenu").pressed.emit()
	tela.get_node("%BotaoContinuar").pressed.emit()
	assert_signal_not_emitted(tela, "voltar")
	tela.get_node("%BotaoMenu").pressed.emit()
	tela.get_node("%BotaoDesistir").pressed.emit()
	tela.get_node("%BotaoConfirmarDesistir").pressed.emit()
	assert_signal_not_emitted(tela, "voltar")
	tela.get_node("%BotaoVoltarDoResultado").pressed.emit()
	assert_signal_emit_count(tela, "voltar", 1)


func test_o_menu_nao_desiste_da_partida() -> void:
	var tela := await _montar(1920, _fase_de_uma_onda())
	tela.get_node("%BotaoMenu").pressed.emit()
	assert_eq(tela.partida.estado, Partida.Estado.EM_CURSO)


func test_barra_e_resultado_cabem_na_tela_em_todos_os_formatos() -> void:
	for altura in ALTURAS:
		var tela := await _montar(altura, _fase_de_uma_onda())
		_avancar_ate_o_fim(tela)
		tela._process(0.0)
		await wait_process_frames(2)
		var visivel := Rect2(0, 0, 1080, altura)
		for no in [tela.get_node("%BarraDoTopo"), tela.get_node("%TelaDeResultado"), tela.get_node("%BotaoVoltarDoResultado")]:
			assert_true(visivel.encloses(no.get_global_rect()), "%s cabe em %d (%s)" % [no.name, altura, no.get_global_rect()])
		assert_gte(tela.get_node("%BotaoMenu").get_global_rect().size.y, 120.0)
		assert_gte(tela.get_node("%BotaoVoltarDoResultado").get_global_rect().size.y, 120.0)
		assert_gte(tela.get_node("%Vidas").get_global_rect().position.y, 72.0, "margem do recorte em %d" % altura)
		var barra: Rect2 = tela.get_node("%BarraDoTopo").get_global_rect()
		for nome in ["%Vidas", "%Comida", "%Ouro", "%Onda", "%BotaoMenu", "%BotaoPausaTatica", "%BotaoVelocidade"]:
			var rect: Rect2 = tela.get_node(nome).get_global_rect()
			assert_true(barra.grow(1.0).encloses(rect), "%s dentro da barra em %d (%s)" % [nome, altura, rect])
		# Mudou em 26/12/2026, pedido do John: antes Vidas, Comida, Ouro e Menu na mesma linha.
		for nomes: Array in [["%Comida", "%Ouro"], ["%Vidas", "%Onda", "%BotaoMenu"]]:
			var linha: Array[Rect2] = []
			for nome: String in nomes:
				linha.append(tela.get_node(nome).get_global_rect())
			for i in linha.size() - 1:
				assert_lte(linha[i].end.x, linha[i + 1].position.x + 1.0, "sem sobreposição na linha em %d" % altura)


## #199: a margem de baixo saiu da área do mapa, que vai até a borda da tela.
func test_o_mapa_inteiro_aparece_abaixo_da_barra_e_dentro_da_tela() -> void:
	for altura in ALTURAS:
		var tela := await _montar(altura, _fase_de_uma_onda())
		await wait_process_frames(2)
		var barra: Rect2 = tela.get_node("%BarraDoTopo").get_global_rect()
		var area := Rect2(0, barra.end.y, 1080, altura - barra.end.y)
		for p in tela.vista.pontos_de_enquadramento():
			assert_true(area.grow(1.0).has_point(tela.vista.camera.unproject_position(p)), "%s na área em %d" % [p, altura])


func test_tela_nova_com_fase_do_catalogo_por_padrao() -> void:
	var tela := await _montar(1920)
	assert_eq(tela.partida.fase.id, &"praia_de_troia")
	assert_eq(tela.get_node("%Vidas").text, str(tela.partida.fase.vidas))


## #208: na praia a barra começa com 700 de Comida e 500 de Ouro e, sem abate, não muda com o tempo
## (sem renda por segundo), nem depois da primeira onda.
## Mudou no #250: o início subiu 50%; antes 700 de Comida e 500 de Ouro, depois 1050 e 750.
## Mudou em 13/12/2026, pedido do John (#264: "deixar 30% mais fácil", "aumentar a comida já resolveria"):
## a Comida do começo, antes 1050, depois 1365.
## Mudou em 13/12/2026, pedido do John (#264: "reduzir um pouco a comida 10%", depois da vitória com 3,3 mil de Comida sobrando):
## a Comida do começo, antes 1365, depois 1229.
## Mudou em 16/12/2026, pedido de John (balanceamento depois da derrota na 5ª onda): antes 1229 e 750, depois 1500 e 900.
## Mudou em 17/12/2026, pedido de John (herói fraco e recurso escasso na 0c55077): antes 1500 e 900, depois 2000 e 1200.
## Mudou em 18/12/2026, pedido de John (defesa das tropas +20%, 2000 de Ouro no começo, dano das torres +20%): Ouro antes 1200, depois 2000.
## Antes `test_na_praia_a_barra_comeca_com_2000_e_1200_e_nao_muda_com_o_tempo`.
## Mudou em 20/12/2026, pedido do John (vitória comprando tudo com Ouro sobrando na 333c135: Ouro do abate −20%, 1,0 → 0,8; 1300 de Ouro no começo): Ouro antes 2000, depois 1300. Antes `test_na_praia_a_barra_comeca_com_2000_e_2000_e_nao_muda_com_o_tempo`.
## Mudou em 21/12/2026, pedido do John ("quero que volte o ouro inicial para o padrão anterior"): Ouro inicial de volta a 2000 (antes 1300); o Ouro do abate continua 0,8. Antes `test_na_praia_a_barra_comeca_com_2000_e_1300_e_nao_muda_com_o_tempo`.
## Mudou em 22/12/2026, pedido do John ("a partida está bem difícil"; avaliação de balanceamento): sem os 2% por onda (antes 2%) e 2500 de Comida no começo (antes 2000). Antes `test_na_praia_a_barra_comeca_com_2000_e_2000_e_nao_muda_com_o_tempo`.
## Mudou em 26/12/2026, pedido do John (a sobra de Comida deixava a quantidade decidir a partida): Comida do começo antes 2500, depois 1000. Antes `test_na_praia_a_barra_comeca_com_2500_e_2000_e_nao_muda_com_o_tempo`.
func test_na_praia_a_barra_comeca_com_1000_e_2000_e_nao_muda_com_o_tempo() -> void:
	var tela := await _montar(1920)
	assert_eq(tela.get_node("%Comida").text, "1.000")
	assert_eq(tela.get_node("%Ouro").text, "2.000")
	tela.partida.chamar_primeira_onda()
	for _i in 400:
		tela._process(0.05)
	assert_eq(tela.partida.relogio.passo, 400, "20 s de partida depois da primeira onda")
	assert_eq(tela.get_node("%Comida").text, "1.000")
	assert_eq(tela.get_node("%Ouro").text, "2.000")


## #208: na praia, sem renda, o botão de antecipar a onda 2 no primeiro passo da janela mostra só o
## extra (10% dos 624 de Comida e 312 de Ouro que a onda rende em abates), e a partida paga isso.
## Mudou no #250: o abate rende o dobro; antes "+31 Comida, +16 Ouro", depois "+62 Comida, +31 Ouro".
## Mudou em 12/12/2026, pedido do John (#264): o abate rende 50% mais; antes "+62 Comida, +31 Ouro",
## depois 10% de 936 = 93,6 → 94 e 10% de 468 = 46,8 → 47.
## Mudou de novo em 12/12/2026, pedido do John (#264): o abate rende a metade; antes "+94 Comida, +47
## Ouro", depois 10% de 468 = 46,8 → 47 e 10% de 234 = 23,4 → 23.
## Mudou de novo em 12/12/2026, pedido do John (#264): o abate rende 18 e 9; antes "+47 Comida, +23
## Ouro", depois 10% de 702 = 70,2 → 70 e 10% de 351 = 35,1 → 35.
func test_na_praia_o_botao_de_antecipar_mostra_so_o_extra_e_a_partida_paga_o_mesmo() -> void:
	var tela := await _montar(1920)
	var p := tela.partida
	p.chamar_primeira_onda()
	while p.em_curso() and p.recusa_de_pedir_onda() != Recusa.NENHUMA:
		p.avancar_passo()
	assert_true(p.em_curso(), "a partida ainda corre no primeiro passo da janela (acabou no passo %d com %d vidas)" % [p.relogio.passo, p.vidas])
	tela._process(0.0)
	tela.tocar_sinalizador(0, 5000)
	assert_true(tela.get_node("%PainelDaOnda").visible)
	# Mudou em 13/12/2026, pedido do John (#264: "deixar 30% mais fácil", "aumentar a comida já resolveria"):
	# antes +70 de Comida, depois +94 (a Comida do abate, 18 → 24); o Ouro não muda.
	# Mudou em 13/12/2026, pedido do John (#264: "reduzir um pouco a comida 10%", depois da vitória com 3,3 mil de Comida sobrando):
	# antes +94 de Comida, depois +86.
	# Mudou em 14/12/2026, pedido do John (#264: "cheguei ao final com mais de 6k de comida", opção A): Comida do abate −20% (0,8775 → 0,702):
	# antes +86 de Comida, depois +66.
	# Mudou em 16/12/2026, pedido de John (balanceamento depois da derrota na 5ª onda: Heitor com vida 1200 e defesa 60, abate a 100% da ficha, 1500 de Comida e 900 de Ouro no começo, retorno de 25%):
	# antes +66 de Comida e +35 de Ouro, depois +94 e +47 (10% de 39 x 24 e de 39 x 12).
	# Mudou em 17/12/2026, pedido de John (abate 25% maior): antes +94 de Comida e +47 de Ouro, depois +117
	# e +59 (10% de 39 x 30 e de 39 x 15, 58,5 para cima).
	# Mudou em 18/12/2026, pedido de John (abate −40%, 1,25 → 0,75): antes +117 e +59, depois +70 e +35
	# (10% de 39 x 18 = 702 e de 39 x 9 = 351).
	# Mudou de novo em 18/12/2026, pedido de John ("tomei uma surra": abate de volta a 1,25 e pelotões de 10 a 15): antes +70 e +35, depois +117 e +59.
	# Mudou de novo em 18/12/2026, pedido de John (vitória com 20 vidas e muita sobra na 093d184; "avalie se é necessário os 3 e executar"; decisão do Claude: abate −20% e pelotões de até 12, sem força por onda): antes +117 e +59, depois +94 e +47 (10% de 39 x 24 e de 39 x 12).
	# Mudou em 20/12/2026, pedido do John (vitória comprando tudo com Ouro sobrando na 333c135: Ouro do abate −20%, 1,0 → 0,8; 1300 de Ouro no começo): antes +47 de Ouro, depois +39 (10% de 39 x 10).
	# Mudou em 23/12/2026, pedido do John (vitória perfeita na b01870a comprando tudo, com 4.565 de Ouro sobrando): Ouro do abate, 0,8 → 0,5; o prêmio, antes 39, depois 23 (10% de 234).
	# Mudou em 29/12/2026, pedido do John (lutas longas, opção B: vida dos dois lados e ataque das torres x 4, metade dos inimigos): antes +94 e +23.
	# Mudou em 30/12/2026, pedido do John ("a vinda deve ser constante", mais pressão e pelotão maior: 65% mais inimigos, pelotões de até 12): antes +64 Comida, +24 Ouro.
	assert_eq(tela.get_node("%BotaoDaOnda").text, "Antecipar (+84 Comida, +25 Ouro)")
	var comida := p.economia.comida
	var ouro := p.economia.ouro
	tela.get_node("%BotaoDaOnda").pressed.emit()
	assert_eq(p.ondas.iniciadas, 2)
	# Mudou em 30/12/2026, pedido do John ("a vinda deve ser constante", mais pressão e pelotão maior: 65% mais inimigos, pelotões de até 12): antes 64.
	assert_eq(p.economia.comida, comida + 84)
	# Mudou em 30/12/2026, pedido do John ("a vinda deve ser constante", mais pressão e pelotão maior: 65% mais inimigos, pelotões de até 12): antes 24.
	assert_eq(p.economia.ouro, ouro + 25)


## #208 (pendência da revisão, feita no #209): no último passo da janela o extra já caiu a zero, e o
## botão mostra o que a partida paga também aí: "+0 Comida, +0 Ouro"; antecipando, o saldo não muda.
## Mudou no #250: com os inimigos 40% mais rápidos, sem defesa a onda 1 tira as 20 vidas no passo 1479,
## 21 passos antes do último passo da janela da onda 2 (antes chegava viva até lá, e o laço não tinha
## saída). Antes a praia do catálogo; depois a praia de ensaio (`FaseDeEnsaio`: as mesmas ondas, a
## mesma economia e vidas que não acabam), e o laço para se a partida acabar. Antes
## `test_na_praia_no_fim_da_janela_o_botao_mostra_zero_e_a_partida_paga_zero`.
func test_na_praia_de_ensaio_no_fim_da_janela_o_botao_mostra_zero_e_a_partida_paga_zero() -> void:
	var tela := await _montar(1920, FaseDeEnsaio.praia())
	var p := tela.partida
	p.chamar_primeira_onda()
	while p.em_curso() and (p.recusa_de_pedir_onda() != Recusa.NENHUMA or p.ondas.passos_para_a_proxima(p.relogio.passo) > 1):
		p.avancar_passo()
	assert_true(p.em_curso(), "a partida ainda corre no último passo da janela (acabou no passo %d com %d vidas)" % [p.relogio.passo, p.vidas])
	assert_eq(p.ondas.passos_para_a_proxima(p.relogio.passo), 1, "último passo da janela")
	tela._process(0.0)
	tela.tocar_sinalizador(0, 5000)
	assert_true(tela.get_node("%PainelDaOnda").visible)
	var premio := p.premio_de_antecipar_agora()
	assert_eq([premio.comida, premio.ouro], [0, 0])
	assert_eq(tela.get_node("%BotaoDaOnda").text, "Antecipar (+0 Comida, +0 Ouro)")
	var comida := p.economia.comida
	var ouro := p.economia.ouro
	tela.get_node("%BotaoDaOnda").pressed.emit()
	assert_eq(p.ondas.iniciadas, 2)
	assert_eq(p.economia.comida, comida)
	assert_eq(p.economia.ouro, ouro)


func test_modo_de_carga_mantem_os_inimigos_em_campo() -> void:
	var tela := await _montar(1920, Fabrica.fase_de_teste(), 50)
	for _i in 3:
		tela._process(0.016)
	assert_eq(tela.partida.inimigos.size(), 50)
	assert_true(tela.get_node("%Medidas").visible)
	assert_string_contains(tela.get_node("%Medidas").text, "50 inimigos")
	for _i in 2000:
		tela.partida.avancar_passo()
	assert_eq(tela.partida.estado, Partida.Estado.EM_CURSO)


func test_modo_de_carga_repoe_quem_chegou_ao_castelo() -> void:
	var tela := await _montar(1920, Fabrica.fase_de_teste(), 30)
	for _i in 3:
		tela._process(0.016)
	for _i in 1500:
		tela.partida.avancar_passo()
	for _i in 3:
		tela._process(0.016)
	assert_eq(tela.partida.inimigos.size(), 30)


func test_modo_de_carga_nao_mexe_na_fase_original() -> void:
	var fase := Fabrica.fase_de_teste()
	await _montar(1920, fase, 10)
	assert_eq(fase.vidas, 20)


func test_sem_carga_a_linha_de_medidas_fica_escondida() -> void:
	var tela := await _montar(1920, _fase_de_uma_onda())
	assert_false(tela.get_node("%Medidas").visible)


func test_desempenho_com_300_inimigos() -> void:
	var tela := await _montar(1920, Fabrica.fase_de_teste())
	var ficha := Fabrica.inimigo()
	for k in 300:
		tela.partida.criar_inimigo(ficha, k % 3)
	var inicio := Time.get_ticks_msec()
	for _i in 200:
		tela.partida.avancar_passo()
		tela.desenho.atualizar(tela.partida.inimigos, 0.5, AnimacaoDaUnidade.tempo_de_jogo(tela.partida.relogio))
	var gasto := Time.get_ticks_msec() - inicio
	assert_lt(gasto, 3000, "200 passos com 300 inimigos levaram %d ms" % gasto)


## Rede de segurança do pior caso da praia com os blocos e o triplo (#207): a onda 9 chamada e a 10
## antecipada assim que a janela abre (a espera menos a janela), sem tropas e com uma vida para cada
## inimigo das duas ondas, para a partida não acabar. Mede uma espera inteira de passos depois da
## antecipação (a onda 10 toda entrando com os restos da 9), com o desenho atualizado a cada passo
## (PC, sem render; limite folgado).
func test_desempenho_com_as_ondas_9_e_10_da_praia() -> void:
	## O quanto cada inimigo de velocidade 1 já andou desde o último passo, como no teste de 300.
	const AVANCO_DO_DESENHO := 0.5
	const LIMITE_EM_MS := 6000
	var praia := Catalogo.fase(&"praia_de_troia")
	var fase: FichaFase = praia.duplicate()
	fase.ondas = [praia.ondas[8], praia.ondas[9]] as Array[FichaOnda]
	# Mudou em 30/12/2026, pedido do John (de 1 a 3 inimigos avulsos entre os pelotões, até o Aquiles cair): antes sem avulsos; aqui, nas duas ondas.
	fase.primeira_onda_com_avulsos = 1
	var inimigos := 0
	var vidas_que_tiram := 0
	for onda in fase.ondas:
		inimigos += onda.quantidade_total()
		for grupo in onda.grupos:
			vidas_que_tiram += grupo.quantidade * grupo.inimigo.vidas_que_tira
	fase.vidas = vidas_que_tiram + 1
	var ate_a_janela := Relogio.passos_de(fase.espera_entre_ondas - fase.janela_de_antecipacao)
	var medidos := Relogio.passos_de(fase.espera_entre_ondas)
	var tela := await _montar(1920, fase)
	var partida := tela.partida
	assert_eq(partida.chamar_primeira_onda(), Recusa.NENHUMA)
	var pico := 0
	for _i in ate_a_janela:
		partida.avancar_passo()
		tela.desenho.atualizar(partida.inimigos, AVANCO_DO_DESENHO, AnimacaoDaUnidade.tempo_de_jogo(partida.relogio))
		pico = maxi(pico, partida.inimigos.size())
	assert_eq(partida.antecipar_onda(), Recusa.NENHUMA)
	var pico_medido := 0
	var inicio := Time.get_ticks_msec()
	for _i in medidos:
		partida.avancar_passo()
		tela.desenho.atualizar(partida.inimigos, AVANCO_DO_DESENHO, AnimacaoDaUnidade.tempo_de_jogo(partida.relogio))
		pico_medido = maxi(pico_medido, partida.inimigos.size())
	var gasto := Time.get_ticks_msec() - inicio
	pico = maxi(pico, pico_medido)
	gut.p("ondas 9 e 10: pico de %d inimigos em campo (%d nos passos medidos); %d ms em %d passos, %.2f ms por passo" % [pico, pico_medido, gasto, medidos, gasto / float(medidos)])
	assert_gt(partida.registro.inimigos_criados, inimigos, "as duas ondas entraram inteiras, com os avulsos")
	assert_true(partida.em_curso())
	assert_lt(gasto, LIMITE_EM_MS, "%d passos com as ondas 9 e 10 levaram %d ms" % [medidos, gasto])


## As seis folhas são carregadas ao montar a partida, antes do primeiro quadro: carregar no meio do
## jogo, quando a primeira unidade de uma linha aparece, dava um quadro lento.
func test_as_folhas_das_unidades_carregam_ao_montar_a_partida() -> void:
	_vp = SubViewport.new()
	_vp.size = Vector2i(1080, 1920)
	add_child_autofree(_vp)
	var tela: TelaPartida = CENA.instantiate()
	var folhas := FolhasDasUnidades.new()
	tela.folhas = folhas
	_vp.add_child(tela)
	tela.set_process(false)
	# Mudou em 16/12/2026, pedido do John (#277): a folha do herói também; antes 6, depois 7. E a do
	# chefe (#278); antes 7, depois 8. Mudou em 22/12/2026, pedido do John (#302): a de elite do
	# arqueiro; antes 8, depois 9.
	assert_eq(folhas.procuradas(), 9)
	assert_same(tela.desenho.folhas, folhas)
	assert_same(tela.desenho_de_tropas.folhas, folhas)


## Os materiais transparentes que só aparecem no meio da luta são desenhados, invisíveis, no
## portão logo ao montar: compilar o shader na primeira morte dava um quadro de 60 a 70 ms na web.
func test_ao_montar_aquece_os_materiais_transparentes_no_portao() -> void:
	_vp = SubViewport.new()
	_vp.size = Vector2i(1080, 1920)
	add_child_autofree(_vp)
	var tela: TelaPartida = CENA.instantiate()
	var folhas := ArteDeTeste.folhas()
	tela.folhas = folhas
	_vp.add_child(tela)
	tela.set_process(false)
	var aquecimento := tela.get_node_or_null("AquecimentoDosMateriais") as AquecimentoDosMateriais
	assert_not_null(aquecimento)
	if aquecimento == null:
		return
	var corpo: Sprite3D = null
	for filho in aquecimento.get_children():
		if filho is Sprite3D:
			corpo = filho
	assert_not_null(corpo)
	assert_eq(corpo.texture, folhas.arte(FolhasDasUnidades.LADO_DO_INIMIGO, FichaUnidade.Linha.INFANTARIA)
			.textura(AnimacaoDaUnidade.Estado.MORRER, DirecaoDaArte.SUL))
	var portao := tela.partida.fase.portao
	assert_eq(corpo.global_position, Vector3(portao.x, 0, portao.y))


func test_quadro_sem_passo_nao_muda_o_desenho() -> void:
	var tela := await _montar(1920, _fase_de_uma_onda())
	tela.partida.chamar_primeira_onda()
	for _i in 5:
		tela.partida.avancar_passo()
	tela._process(0.0)
	var antes := tela.desenho.posicao_da_instancia(FichaUnidade.Linha.INFANTARIA, 0)
	var passo := tela.partida.relogio.passo
	tela._process(0.0)
	assert_eq(tela.partida.relogio.passo, passo)
	assert_eq(tela.desenho.posicao_da_instancia(FichaUnidade.Linha.INFANTARIA, 0), antes)
	# Mudou no #207: os dois da onda entram juntos, num bloco; antes 1, depois 2.
	assert_eq(tela.desenho.instancias_visiveis(FichaUnidade.Linha.INFANTARIA), 2)


func test_quadro_de_um_passo_roda_um_passo() -> void:
	var tela := await _montar(1920, _fase_de_uma_onda())
	var passo := tela.partida.relogio.passo
	tela._process(0.05)
	assert_eq(tela.partida.relogio.passo, passo + 1)


func test_quadro_lento_roda_no_maximo_o_teto_de_passos() -> void:
	var tela := await _montar(1920, _fase_de_uma_onda())
	var passo := tela.partida.relogio.passo
	tela._process(0.4)
	assert_eq(tela.partida.relogio.passo, passo + Relogio.MAXIMO_DE_PASSOS_POR_QUADRO)
	assert_eq(tela.partida.estado, Partida.Estado.EM_CURSO)


func test_o_desenho_usa_a_fracao_do_passo() -> void:
	var tela := await _montar(1920, _fase_de_uma_onda())
	tela.partida.chamar_primeira_onda()
	for _i in 5:
		tela.partida.avancar_passo()
	tela._process(0.0)
	var sem_fracao := tela.desenho.posicao_da_instancia(FichaUnidade.Linha.INFANTARIA, 0)
	var passo := tela.partida.relogio.passo
	tela._process(0.025)
	assert_eq(tela.partida.relogio.passo, passo, "meio passo não roda passo nenhum")
	var com_fracao := tela.desenho.posicao_da_instancia(FichaUnidade.Linha.INFANTARIA, 0)
	var meio_passo := Relogio.DURACAO_DO_PASSO * tela.partida.fase.velocidade_base / 2.0
	assert_almost_eq(com_fracao.z - sem_fracao.z, meio_passo, 0.0001)


func test_varios_size_changed_no_mesmo_quadro_reenquadram_uma_vez() -> void:
	var tela := await _montar(1920, _fase_de_uma_onda())
	await wait_process_frames(2)
	var antes := tela.enquadramentos
	for _i in 3:
		_vp.size_changed.emit()
	await wait_process_frames(2)
	assert_eq(tela.enquadramentos, antes + 1)


func test_depois_de_sair_da_arvore_size_changed_nao_faz_nada() -> void:
	var tela := await _montar(1920, _fase_de_uma_onda())
	await wait_process_frames(2)
	var antes := tela.enquadramentos
	_vp.remove_child(tela)
	_vp.size_changed.emit()
	await wait_process_frames(2)
	assert_eq(tela.enquadramentos, antes)
	assert_false(_vp.size_changed.is_connected(tela._ao_mudar_o_tamanho))
	tela.free()


func test_voltar_a_entrar_na_arvore_reconecta() -> void:
	var tela := await _montar(1920, _fase_de_uma_onda())
	_vp.remove_child(tela)
	_vp.add_child(tela)
	tela.set_process(false)
	await wait_process_frames(2)
	var antes := tela.enquadramentos
	_vp.size_changed.emit()
	await wait_process_frames(2)
	assert_eq(tela.enquadramentos, antes + 1)


## #199: a barra ganhou a linha de Pausa e velocidade (mais alta); a área do mapa começa abaixo dela
## e vai até a borda de baixo.
func test_area_do_mapa_comeca_logo_abaixo_da_barra_medida() -> void:
	for altura in [1440, 1920, 3000]:
		for carga in [0, 20]:
			var tela := await _montar(altura, Fabrica.fase_de_teste(), carga)
			await wait_process_frames(2)
			var barra: Rect2 = tela.get_node("%BarraDoTopo").get_global_rect()
			assert_gte(barra.end.y, tela.get_node("%BotaoVelocidade").get_global_rect().end.y, "a barra inclui a linha dos botões")
			assert_almost_eq(tela._area_do_mapa().position.y, barra.end.y + TelaPartida.FOLGA_DO_MAPA, 0.5, "em %d" % altura)
			assert_eq(tela._area_do_mapa().end.y, float(altura), "e vai até a borda de baixo em %d" % altura)
