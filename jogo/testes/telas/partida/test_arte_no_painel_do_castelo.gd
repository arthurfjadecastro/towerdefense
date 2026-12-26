extends GutTest
## A arte do painel do castelo (pedido do John, #300) ligada à tela, sem mudar a arrumação: o retrato de
## cada unidade na carta, os emblemas e o castelo do cabeçalho desenhados pela arte e a moldura dourada em
## volta do painel. A arte entra sempre em múltiplo inteiro do tamanho dela, para o pixel não
## borrar; o ícone que não cabe sem reduzir continua desenhado por código.

const Fabrica := preload("res://testes/apoio/fabrica.gd")

const PASTA := "res://arte/painel/"

var _painel: PainelDoCastelo


func _montar() -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(1080, 1920)
	add_child_autofree(vp)
	_painel = PainelDoCastelo.new()
	_painel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_painel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	vp.add_child(_painel)
	_painel.montar(Fabrica.lista([Fabrica.infantaria(), Fabrica.arqueiro(), Fabrica.cavalaria()]))
	_painel.visible = true


func _carta(indice: int) -> Button:
	return _painel.get_node("%%Carta%d" % indice) as Button


# --- Os ícones ---

func test_o_emblema_de_cada_linha_usa_a_arte() -> void:
	var artes := {
		IconeDaCarta.Forma.ESCUDO: "icone_emblema_infantaria.png",
		IconeDaCarta.Forma.ARCO: "icone_emblema_arqueiro.png",
		IconeDaCarta.Forma.FERRADURA: "icone_emblema_cavalaria.png",
	}
	for forma in artes:
		var icone := IconeDaCarta.new(forma, PainelDoCastelo.TAMANHO_DO_EMBLEMA, Color.DIM_GRAY)
		autofree(icone)
		assert_not_null(icone.arte(), "forma %d" % forma)
		if icone.arte() != null:
			assert_eq(icone.arte().resource_path, PASTA + artes[forma])
		assert_eq(icone.escala_da_arte(), 1, "32 px num círculo de 38: uma vez")


func test_o_castelo_do_cabecalho_usa_a_arte_no_dobro() -> void:
	var icone := IconeDaCarta.new(IconeDaCarta.Forma.CASTELO, PainelDoCastelo.TAMANHO_DO_ICONE_DO_CASTELO)
	autofree(icone)
	assert_not_null(icone.arte())
	if icone.arte() != null:
		assert_eq(icone.arte().resource_path, PASTA + "icone_castelo.png")
	assert_eq(icone.escala_da_arte(), 2)


func test_a_arte_entra_so_em_multiplo_inteiro() -> void:
	for caso in [[32.0, 1], [38.0, 1], [63.0, 1], [64.0, 2], [70.0, 2], [96.0, 3]]:
		var icone := IconeDaCarta.new(IconeDaCarta.Forma.CASTELO, caso[0])
		autofree(icone)
		assert_eq(icone.escala_da_arte(), caso[1], "lado %s" % caso[0])


func test_o_icone_que_nao_cabe_sem_reduzir_continua_desenhado_por_codigo() -> void:
	# Um ícone de 24 px com arte de 32: reduzir borraria o pixel, então fica o desenho. (Os status da carta e do
	# resumo passaram a 32 px em 19/12/2026, pedido do John, e usam a arte: ver os testes do fim do arquivo.)
	var pequeno := IconeDaCarta.new(IconeDaCarta.Forma.CORACAO, 24.0)
	autofree(pequeno)
	assert_null(pequeno.arte())
	var do_tamanho := IconeDaCarta.new(IconeDaCarta.Forma.CORACAO, 32.0)
	autofree(do_tamanho)
	assert_not_null(do_tamanho.arte())
	if do_tamanho.arte() != null:
		assert_eq(do_tamanho.arte().resource_path, PASTA + "icone_vida.png")


func test_a_arte_carregada_fica_guardada_para_nao_ser_solta_antes_de_pintar() -> void:
	# O desenho só manda o identificador da textura: sem ninguém segurando a arte, o Godot a solta e o
	# ícone sai como um quadrado branco (visto na primeira captura do painel, em 18/12/2026).
	var icone := IconeDaCarta.new(IconeDaCarta.Forma.CASTELO, 64.0)
	autofree(icone)
	var textura := icone.arte()
	assert_not_null(textura)
	assert_true(IconeDaCarta._texturas.has("icone_castelo.png"))
	assert_same(IconeDaCarta._texturas.get("icone_castelo.png"), textura)


func test_o_i_da_dica_nao_tem_arte() -> void:
	var icone := IconeDaCarta.new(IconeDaCarta.Forma.INFORMACAO, 64.0)
	autofree(icone)
	assert_null(icone.arte())


# --- O retrato na carta ---

func test_cada_linha_tem_o_seu_retrato() -> void:
	var retratos := {
		FichaUnidade.Linha.INFANTARIA: "retrato_troia_infantaria.png",
		FichaUnidade.Linha.ARQUEIRO: "retrato_troia_arqueiro.png",
		FichaUnidade.Linha.CAVALARIA: "retrato_troia_cavalaria.png",
	}
	for linha in retratos:
		var retrato := PainelDoCastelo.retrato_da_linha(linha)
		assert_not_null(retrato, "linha %d" % linha)
		if retrato != null:
			assert_eq(retrato.resource_path, PASTA + retratos[linha])
	assert_null(PainelDoCastelo.retrato_da_linha(-1), "linha sem retrato")


func test_a_carta_mostra_o_retrato_no_tamanho_da_arte_sem_esticar() -> void:
	_montar()
	await wait_process_frames(2)
	for i in 3:
		var imagem := _carta(i).find_child("ImagemDaCarta", true, false) as TextureRect
		var linha: int = [FichaUnidade.Linha.INFANTARIA, FichaUnidade.Linha.ARQUEIRO, FichaUnidade.Linha.CAVALARIA][i]
		assert_eq(_painel.imagem_da_carta(i), PainelDoCastelo.retrato_da_linha(linha), "carta %d" % i)
		assert_eq(imagem.stretch_mode, TextureRect.STRETCH_KEEP_CENTERED, "sem esticar, carta %d" % i)
		assert_true(imagem.clip_contents, "o que sobra do retrato não sai da área da imagem, carta %d" % i)
		assert_eq(imagem.texture_filter, CanvasItem.TEXTURE_FILTER_NEAREST, "carta %d" % i)


## #302, pedido do John em 22/12/2026: a carta do arqueiro mostra o retrato de aço no Arqueiro e no Arqueiro
## Veterano e passa ao de bronze no Arqueiro de Elite. As outras linhas não têm retrato de elite.
func test_a_carta_do_arqueiro_de_elite_mostra_o_retrato_de_elite() -> void:
	_montar()
	var infantaria := Fabrica.infantaria()
	infantaria.nivel = FolhasDasUnidades.NIVEL_DE_ELITE
	var arqueiro := Fabrica.arqueiro()
	arqueiro.nivel = 2
	_painel.trocar_cartas(Fabrica.lista([infantaria, arqueiro, Fabrica.cavalaria()]))
	assert_eq(_painel.imagem_da_carta(1), PainelDoCastelo.retrato_da_linha(FichaUnidade.Linha.ARQUEIRO), "o Veterano segue de aço")
	var de_elite := Fabrica.arqueiro()
	de_elite.nivel = FolhasDasUnidades.NIVEL_DE_ELITE
	_painel.trocar_cartas(Fabrica.lista([infantaria, de_elite, Fabrica.cavalaria()]))
	var imagem := _painel.imagem_da_carta(1)
	assert_not_null(imagem)
	if imagem != null:
		assert_eq(imagem.resource_path, PASTA + "retrato_troia_arqueiro_elite.png")
	assert_eq(_painel.imagem_da_carta(0), PainelDoCastelo.retrato_da_linha(FichaUnidade.Linha.INFANTARIA), "linha sem retrato de elite")


func test_linha_sem_retrato_e_sem_a_folha_a_carta_fica_sem_imagem_e_nao_quebra() -> void:
	# O caso "sem arte nenhuma", que o teste do painel conferia antes de o retrato virar a imagem da carta.
	var vp := SubViewport.new()
	vp.size = Vector2i(1080, 1920)
	add_child_autofree(vp)
	_painel = PainelDoCastelo.new()
	vp.add_child(_painel)
	var sem_retrato := Fabrica.infantaria()
	sem_retrato.linha = 99 as FichaUnidade.Linha
	_painel.montar(Fabrica.lista([sem_retrato, Fabrica.arqueiro(), Fabrica.cavalaria()]))
	assert_null(_painel.imagem_da_carta(0))
	assert_not_null(_painel.imagem_da_carta(1))


func test_o_retrato_nao_muda_a_altura_da_carta() -> void:
	_montar()
	await wait_process_frames(2)
	for i in 3:
		assert_eq(_carta(i).get_global_rect().size.y, float(PainelDoCastelo.ALTURA_DA_CARTA), "carta %d" % i)


# --- As molduras ---

func test_a_borda_da_carta_continua_a_do_tema_que_mostra_o_nivel() -> void:
	# A moldura da arte cobriria a borda de bronze, prata e ouro da evolução (#273): não entra na carta.
	_montar()
	await wait_process_frames(2)
	for i in 3:
		assert_null(_carta(i).find_child("MolduraDaCarta", true, false), "carta %d" % i)


func test_a_moldura_do_painel_fica_do_lado_de_fora_e_cabe_na_margem_da_tela() -> void:
	_montar()
	await wait_process_frames(2)
	assert_not_null(_painel.moldura_do_painel())
	if _painel.moldura_do_painel() != null:
		assert_eq(_painel.moldura_do_painel().resource_path, PASTA + "moldura_do_painel.png")
	var area := _painel.area_da_moldura()
	var borda := float(PainelDoCastelo.BORDA_DA_MOLDURA)
	assert_eq(area, Rect2(Vector2.ZERO, _painel.size).grow(borda), "em volta do painel, sem entrar nele")
	assert_eq(PainelDoCastelo.BORDA_DA_MOLDURA, 18, "a borda dourada da arte")
	assert_lte(PainelDoCastelo.BORDA_DA_MOLDURA, PecasDePainel.MARGEM_LATERAL, "cabe entre o painel e a borda da tela")


func test_a_moldura_tem_um_no_so_dela_por_baixo_do_resto_e_nao_muda_o_filtro_dos_textos() -> void:
	_montar()
	await wait_process_frames(2)
	var no := _painel.get_node_or_null("MolduraDoPainel") as Node2D
	assert_not_null(no)
	if no == null:
		return
	assert_eq(no.get_index(), 0, "o primeiro filho: desenhado antes dos outros")
	assert_eq(no.texture_filter, CanvasItem.TEXTURE_FILTER_NEAREST, "a moldura sem borrar")
	assert_eq(_painel.texture_filter, CanvasItem.TEXTURE_FILTER_PARENT_NODE, "os textos e botões do painel com o filtro de sempre")
	assert_eq(no.position, Vector2.ZERO, "na origem do painel: a área da moldura é medida a partir dela")
	assert_true(no.draw.is_connected(_painel._desenhar_a_moldura), "o desenho está ligado")
	assert_true(_painel.resized.is_connected(no.queue_redraw), "refaz o desenho quando o painel muda de tamanho")


func test_a_fatia_da_moldura_deixa_as_volutas_dos_cantos_de_fora_do_trecho_que_repete() -> void:
	# Na arte, a voluta do canto (com a cauda) vai até o px 47; do 48 em diante é só a grega, com 18 px ou
	# menos de fundura. Uma fatia menor repetiria um pedaço da voluta ao longo da borda.
	var imagem := Image.new()
	assert_eq(imagem.load_png_from_buffer(FileAccess.get_file_as_bytes(PASTA + "moldura_do_painel.png")), OK)
	var fatia := PainelDoCastelo.FATIA_DA_MOLDURA
	for x in range(fatia, imagem.get_width() - fatia):
		var fundura := 0
		while fundura < imagem.get_height() and imagem.get_pixel(x, fundura).a > 0.0:
			fundura += 1
		assert_lte(fundura, PainelDoCastelo.BORDA_DA_MOLDURA, "coluna %d" % x)
		if fundura > PainelDoCastelo.BORDA_DA_MOLDURA:
			break


func test_a_moldura_nao_muda_o_tamanho_do_painel() -> void:
	# O painel já cabe na tela com pouca folga (test_painel_do_castelo_arrumacao): a moldura não pode crescê-lo.
	_montar()
	await wait_process_frames(2)
	assert_lte(_painel.size.y, 1440.0 - 316.0 - 96.0, "altura do painel")


# --- O resto do conjunto ligado (pedido do John, 19/12/2026, #300) ---

const ARTES_DOS_STATUS := ["icone_vida.png", "icone_ataque.png", "icone_defesa.png", "icone_velocidade.png"]


func _no(nome: String) -> Node:
	return _painel.get_node("%" + nome)


func test_os_status_da_carta_usam_a_arte_em_tamanho_real() -> void:
	_montar()
	await wait_process_frames(2)
	for i in 3:
		for k in 4:
			var icone := _carta(i).find_child("IconeDoStatus%d" % k, true, false) as IconeDaCarta
			assert_not_null(icone.arte(), "carta %d, status %d" % [i, k])
			if icone.arte() != null:
				assert_eq(icone.arte().resource_path, PASTA + ARTES_DOS_STATUS[k])
			assert_eq(icone.escala_da_arte(), 1, "carta %d, status %d: uma vez" % [i, k])


func test_os_quatro_status_cabem_na_carta() -> void:
	_montar()
	await wait_process_frames(2)
	for i in 3:
		var carta := _carta(i).get_global_rect()
		for k in 4:
			var icone := _carta(i).find_child("IconeDoStatus%d" % k, true, false) as Control
			assert_true(carta.encloses(icone.get_global_rect()), "carta %d, ícone %d" % [i, k])
		var velocidade := _carta(i).find_child("Velocidade", true, false) as Control
		assert_true(carta.encloses(velocidade.get_global_rect()), "carta %d, velocidade" % i)


func test_os_icones_do_resumo_usam_a_arte() -> void:
	_montar()
	var nomes := ["ResumoVida", "ResumoAtaque", "ResumoDefesa", "ResumoVelocidade"]
	for k in 4:
		var icone := (_no(nomes[k]) as Node).get_parent().get_child(0) as IconeDaCarta
		assert_not_null(icone.arte(), nomes[k])
		if icone.arte() != null:
			assert_eq(icone.arte().resource_path, PASTA + ARTES_DOS_STATUS[k])


func test_o_custo_da_carta_tem_o_icone_da_comida() -> void:
	_montar()
	for i in 3:
		var icone := _carta(i).find_child("IconeDaComida", true, false) as IconeDaCarta
		assert_not_null(icone, "carta %d" % i)
		if icone != null:
			assert_not_null(icone.arte())
			if icone.arte() != null:
				assert_eq(icone.arte().resource_path, PASTA + "icone_comida.png")


func test_as_abas_tem_o_icone_de_cada_uma() -> void:
	_montar()
	var tropas := _no("AbaTropas") as Button
	var eras := _no("AbaEvolucoes") as Button
	assert_not_null(tropas.icon)
	assert_not_null(eras.icon)
	if tropas.icon != null and eras.icon != null:
		assert_eq(tropas.icon.resource_path, PASTA + "icone_treinar.png")
		assert_eq(eras.icon.resource_path, PASTA + "icone_evoluir_castelo.png")


func test_o_x_usa_a_arte_no_dobro() -> void:
	_montar()
	await wait_process_frames(2)
	var fechar := _no("BotaoFecharCastelo") as Button
	assert_not_null(fechar.icon)
	if fechar.icon != null:
		assert_eq(fechar.icon.resource_path, PASTA + "icone_fechar.png")
	assert_eq(fechar.text, "", "a arte no lugar da letra")
	assert_true(fechar.expand_icon)
	assert_eq(fechar.get_theme_constant("icon_max_width"), 64, "32 px da arte, duas vezes")
	assert_eq(fechar.texture_filter, CanvasItem.TEXTURE_FILTER_NEAREST, "sem borrar o pixel")


func test_o_painel_continua_cabendo_embaixo_da_barra_do_topo() -> void:
	_montar()
	await wait_process_frames(2)
	assert_lte(_painel.size.y, 1440.0 - 316.0 - 96.0, "altura do painel com os ícones de 32")
