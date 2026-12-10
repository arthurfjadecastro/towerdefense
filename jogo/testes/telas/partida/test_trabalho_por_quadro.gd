extends "res://testes/apoio/base_de_tela.gd"
# Nada é refeito por quadro sem necessidade (revisão do Marco 1): com o jogo parado, dez quadros não
# refazem texto nenhum e uma mudança refaz uma vez só. O molde é o `regeracoes()` do DesenhoDeTorres.

const Fabrica := preload("res://testes/apoio/fabrica.gd")
const ToqueDireto := preload("res://testes/apoio/toque_direto.gd")
const MontagemPelaTela := preload("res://testes/apoio/montagem_pela_tela.gd")
const BandeiraDoNucleo := preload("res://testes/apoio/bandeira_do_nucleo.gd")
const CENA := preload("res://telas/partida/tela_partida.tscn")


func _fase() -> FichaFase:
	var grupos: Array[FichaGrupoDeOnda] = []
	for rota in 3:
		grupos.append(Fabrica.grupo(Fabrica.inimigo(), 2, rota, 0.0, 1.0))
	var ondas: Array[FichaOnda] = [Fabrica.onda(grupos), Fabrica.onda(grupos)]
	return Fabrica.fase_com_ondas(ondas, 10.0)


## Quadros de duração zero: o relógio não anda, então nada muda sozinho.
func _montar() -> TelaPartida:
	var vp := SubViewport.new()
	vp.size = Vector2i(1080, 1920)
	add_child_autofree(vp)
	var tela: TelaPartida = CENA.instantiate()
	tela.configurar_fase(_fase())
	tela.configurar_cartas(Fabrica.lista([Fabrica.infantaria(), Fabrica.arqueiro(), Fabrica.cavalaria()]))
	vp.add_child(tela)
	tela.set_process(false)
	await wait_process_frames(2)
	tela.partida.chamar_primeira_onda()
	tela._process(0.0)
	return tela


func _quadros(tela: TelaPartida, quantos := 10) -> void:
	for _i in quantos:
		tela._process(0.0)


## Um segundo a mais no relógio da partida: muda os segundos de toda contagem.
func _passar_um_segundo(tela: TelaPartida) -> void:
	tela.partida.relogio.passo += Relogio.PASSOS_POR_SEGUNDO


func test_a_barra_do_topo_nao_refaz_o_texto_da_onda_parada_e_refaz_uma_vez_ao_mudar() -> void:
	var tela := await _montar()
	var barra: BarraDoTopo = tela.get_node("%BarraDoTopo")
	var antes := barra.refeitos
	_quadros(tela)
	assert_eq(barra.refeitos, antes)
	_passar_um_segundo(tela)
	_quadros(tela)
	assert_eq(barra.refeitos, antes + 1)


func test_os_sinalizadores_so_refazem_o_texto_quando_os_segundos_mudam() -> void:
	var tela := await _montar()
	var sinalizadores: Sinalizadores = tela.get_node("%Sinalizadores")
	# A 1ª onda já foi chamada; a contagem da próxima só aparece nos últimos 15 s.
	tela.partida.relogio.passo = tela.partida.ondas.inicio_da_primeira() + 3 * Relogio.PASSOS_POR_SEGUNDO
	_quadros(tela, 2)
	assert_true(sinalizadores.a_vista, "dentro da janela de 15 s (a espera do teste tem 10 s)")
	var antes := sinalizadores.textos_refeitos
	_quadros(tela)
	assert_eq(sinalizadores.textos_refeitos, antes)
	_passar_um_segundo(tela)
	_quadros(tela)
	assert_eq(sinalizadores.textos_refeitos, antes + 1)


func test_o_rotulo_do_botao_da_onda_nao_cria_premio_por_quadro() -> void:
	var tela := await _montar()
	tela.partida.relogio.passo = tela.partida.ondas.inicio_da_primeira() + 3 * Relogio.PASSOS_POR_SEGUNDO
	_quadros(tela, 2)
	tela.tocar_sinalizador(0, 1000)
	assert_true(tela.get_node("%PainelDaOnda").visible)
	var antes := tela.rotulos_do_botao_refeitos
	_quadros(tela)
	assert_eq(tela.rotulos_do_botao_refeitos, antes, "o mesmo passo: o mesmo rótulo")
	_passar_um_segundo(tela)
	_quadros(tela)
	assert_eq(tela.rotulos_do_botao_refeitos, antes + 1, "outro passo: o prêmio é refeito uma vez")


## #206: com o painel da onda aberto e a rota tracejada, quadros iguais não refazem nem movem traço.
func test_o_tracejado_nao_e_refeito_por_quadro() -> void:
	var tela := await _montar()
	tela.partida.relogio.passo = tela.partida.ondas.inicio_da_primeira() + 3 * Relogio.PASSOS_POR_SEGUNDO
	_quadros(tela, 2)
	tela.tocar_sinalizador(1, 1000)
	assert_true(tela.get_node("%PainelDaOnda").visible)
	var tracejado := tela.desenho_da_rota_da_onda
	assert_eq(tracejado.rota_mostrada(), 1)
	var antes := tracejado.tracos_refeitos
	var centros := tracejado.centros_dos_tracos()
	_quadros(tela)
	assert_eq(tracejado.tracos_refeitos, antes, "dez quadros iguais")
	assert_eq(tracejado.centros_dos_tracos(), centros)
	_passar_um_segundo(tela)
	_quadros(tela)
	assert_eq(tracejado.tracos_refeitos, antes, "a contagem anda, a rota é a mesma: nada refeito")
	assert_eq(tracejado.rota_mostrada(), 1)


func test_a_descricao_da_selecao_so_e_refeita_quando_a_tropa_ou_as_unidades_mudam() -> void:
	var tela := await _montar()
	tela.partida.tropas.mover_bandeira(Vector2(0, -15))
	assert_eq(tela.partida.comprar_preset(1), Recusa.NENHUMA)
	var tropa: Tropa = tela.partida.tropas.em_campo.back()
	tropa.posicao = tropa.ponto_de_defesa.copia()
	tela.partida.tropas.colocar_no_lugar(tropa)
	tela.tocar_no_mapa(tela.desenho_de_tropas.area_na_tela(tropa, tela.vista.camera).get_center())
	assert_eq(tela.tropa_selecionada, tropa.id)
	_quadros(tela, 2)
	var selecao: SelecaoDeTropa = tela._selecao
	var antes := selecao.descricoes_refeitas
	var texto: String = tela.get_node("%TextoDaSelecao").text
	_quadros(tela)
	assert_eq(selecao.descricoes_refeitas, antes)
	tropa.unidades.pop_back()
	_quadros(tela)
	assert_eq(selecao.descricoes_refeitas, antes + 1)
	assert_ne(tela.get_node("%TextoDaSelecao").text, texto, "a descrição acompanha as unidades vivas")


func test_o_painel_do_castelo_so_refaz_a_conta_quando_algo_muda() -> void:
	var tela := await _montar()
	tela.partida.economia.comida = 1000
	assert_eq(tela.partida.comprar_preset(0), Recusa.NENHUMA)
	ToqueDireto.tocar_no_castelo(tela)
	assert_true(tela.get_node("%PainelDoCastelo").visible)
	_quadros(tela, 2)
	var castelo: LigacaoDoCastelo = tela._castelo
	var antes := castelo.refeitos
	_quadros(tela)
	assert_eq(castelo.refeitos, antes, "dez quadros iguais")
	tela.partida.economia.comida += 7
	_quadros(tela)
	assert_eq(castelo.refeitos, antes + 1, "o saldo mudou: a conta de Repetir é refeita uma vez")
	# #233: o destino é um só ("espera no portão"); a bandeira do núcleo movida por fora (partida
	# gravada) não refaz nada.
	antes = castelo.refeitos
	for ponto in BandeiraDoNucleo.PONTOS + [tela.partida.mapa.portao]:
		BandeiraDoNucleo.mover(self, tela, ponto)
		_quadros(tela)
		assert_eq(castelo.refeitos, antes, "a bandeira do núcleo em %s: nada refeito" % ponto)
	MontagemPelaTela.montar(tela, [0, 0])
	assert_eq(MontagemPelaTela.botao_de_comprar(tela).text, "Comprar tropa · 140 de Comida\nA tropa espera no portão")


## Compras seguidas com o painel aberto: cada uma refaz a conta de Repetir uma vez (lista nova e saldo
## novo); entre elas, quadros iguais não refazem nada.
func test_compras_seguidas_com_o_painel_aberto_refazem_uma_vez_por_compra() -> void:
	var tela := await _montar()
	tela.partida.economia.comida = 1000
	ToqueDireto.tocar_no_castelo(tela)
	_quadros(tela, 2)
	var castelo: LigacaoDoCastelo = tela._castelo
	for vez in 3:
		var antes := castelo.refeitos
		MontagemPelaTela.montar_e_comprar(tela, [0, 0])
		assert_eq(tela.partida.tropas.em_campo.size(), vez + 1, "compra %d aceita" % vez)
		_quadros(tela)
		assert_eq(castelo.refeitos, antes + 1, "compra %d: refeito uma vez só" % vez)
		assert_eq(MontagemPelaTela.botao_de_comprar(tela).find_child("Detalhe", true, false).text,
				LigacaoDoCastelo.AVISO_DA_TROPA_NO_PORTAO, "compra %d: o aviso fica" % vez)


## O prêmio depende da próxima onda: antecipar uma e, no mesmo passo, o rótulo mostra o da seguinte.
func test_o_rotulo_do_botao_da_onda_muda_ao_antecipar_mesmo_no_mesmo_passo() -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(1080, 1920)
	add_child_autofree(vp)
	var grupos: Array[FichaGrupoDeOnda] = []
	for rota in 3:
		grupos.append(Fabrica.grupo(Fabrica.inimigo(), 2, rota, 0.0, 1.0))
	var ondas: Array[FichaOnda] = [Fabrica.onda(grupos), Fabrica.onda(grupos), Fabrica.onda(grupos)]
	var tela: TelaPartida = CENA.instantiate()
	tela.configurar_fase(Fabrica.fase_com_ondas(ondas, 10.0))
	vp.add_child(tela)
	tela.set_process(false)
	await wait_process_frames(2)
	tela.partida.chamar_primeira_onda()
	tela.partida.relogio.passo = tela.partida.ondas.inicio_da_primeira() + 3 * Relogio.PASSOS_POR_SEGUNDO
	tela._process(0.0)
	tela.tocar_sinalizador(0, 1000)
	var botao: Button = tela.get_node("%BotaoDaOnda")
	var antes := botao.text
	var passo := tela.partida.relogio.passo
	assert_eq(tela.partida.antecipar_onda(), Recusa.NENHUMA)
	assert_eq(tela.partida.relogio.passo, passo, "o passo não andou")
	tela.get_node("%PainelDaOnda").visible = true
	tela._process(0.0)
	var premio := tela.partida.premio_de_antecipar_agora()
	var esperado := "Antecipar (+%d Comida, +%d Ouro)" % [premio.comida, premio.ouro]
	assert_ne(esperado, antes, "o prêmio da onda seguinte é outro (pré-condição do teste)")
	assert_eq(botao.text, esperado)
