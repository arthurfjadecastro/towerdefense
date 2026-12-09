extends "res://testes/apoio/base_de_tela.gd"
# Um painel aberto de cada vez: castelo, card da torre, painel da onda e modo bandeira (GDD §13).

const Fabrica := preload("res://testes/apoio/fabrica.gd")
const CENA := preload("res://telas/partida/tela_partida.tscn")
const Painel := DonoDosPaineis.PainelAberto
const PONTO_DE_TORRE := Vector2(-10, -10)

var _vp: SubViewport
## Cada toque no sinalizador longe do anterior, para nunca virar toque duplo.
var _agora_ms := 0


func _fase() -> FichaFase:
	var grupos: Array[FichaGrupoDeOnda] = []
	for rota in 3:
		grupos.append(Fabrica.grupo(Fabrica.inimigo(), 2, rota, 0.0, 1.0))
	var ondas: Array[FichaOnda] = [Fabrica.onda(grupos)]
	return Fabrica.fase_com_ondas(ondas, 10.0)


func _montar() -> TelaPartida:
	_vp = SubViewport.new()
	_vp.size = Vector2i(1080, 1920)
	add_child_autofree(_vp)
	var tela: TelaPartida = CENA.instantiate()
	tela.configurar_fase(_fase())
	tela.configurar_cartas(Fabrica.lista([Fabrica.infantaria(), Fabrica.arqueiro(), Fabrica.cavalaria()]))
	_vp.add_child(tela)
	tela.set_process(false)
	await wait_process_frames(2)
	return tela


## Abre `qual` do jeito que o jogador abre.
func _abrir(tela: TelaPartida, qual: Painel) -> void:
	match qual:
		Painel.CASTELO:
			tela.get_node("%BotaoCastelo").pressed.emit()
		Painel.CARD_DA_TORRE:
			# Direto na ligação das torres: no modo bandeira o roteador manda o toque para a bandeira.
			tela._torres.tocar(tela.vista.na_tela(PONTO_DE_TORRE))
		Painel.ONDA:
			_agora_ms += 5000
			tela.tocar_sinalizador(0, _agora_ms)
		Painel.BANDEIRA:
			tela.get_node("%BotaoBandeira").pressed.emit()


## Os quatro painéis, na ordem do enum, como estão na tela agora.
func _visiveis(tela: TelaPartida) -> Array[bool]:
	return [
		tela.get_node("%PainelDoCastelo").visible,
		tela.get_node("%CardDaTorre").visible,
		tela.get_node("%PainelDaOnda").visible,
		tela.get_node("%FaixaDoModo").visible and tela.modo == TelaPartida.Modo.BANDEIRA,
	]


func _so(qual: Painel) -> Array[bool]:
	var esperado: Array[bool] = [false, false, false, false]
	esperado[Painel.values().find(qual) - 1] = true
	return esperado


func test_abrir_cada_painel_com_cada_outro_aberto_fecha_o_outro() -> void:
	var tela := await _montar()
	for primeiro in DonoDosPaineis.PAINEIS:
		for segundo in DonoDosPaineis.PAINEIS:
			_abrir(tela, primeiro)
			assert_eq(_visiveis(tela), _so(primeiro), "só o %s aberto" % Painel.find_key(primeiro))
			_abrir(tela, segundo)
			var nome := "%s depois de %s" % [Painel.find_key(segundo), Painel.find_key(primeiro)]
			assert_eq(_visiveis(tela), _so(segundo), "só o segundo aberto: " + nome)
			assert_eq(tela._paineis.aberto(), segundo, "aberto() diz qual: " + nome)
			assert_eq(tela.modo == TelaPartida.Modo.BANDEIRA, segundo == Painel.BANDEIRA, "modo: " + nome)
	assert_eq(DonoDosPaineis.PAINEIS.size(), 4, "a matriz cobre os quatro painéis")


func test_a_barra_de_acoes_some_com_o_castelo_o_card_ou_a_onda_abertos_e_nao_com_a_bandeira() -> void:
	var tela := await _montar()
	for qual in DonoDosPaineis.PAINEIS:
		_abrir(tela, qual)
		var cobre := qual != Painel.BANDEIRA
		assert_eq(tela.get_node("%BarraDeAcoes").visible, not cobre, "barra com %s aberto" % Painel.find_key(qual))


func test_fechar_sem_argumento_fecha_todos_e_devolve_a_barra() -> void:
	var tela := await _montar()
	for qual in DonoDosPaineis.PAINEIS:
		_abrir(tela, qual)
		tela._paineis.fechar()
		assert_eq(_visiveis(tela), [false, false, false, false] as Array[bool], Painel.find_key(qual))
		assert_eq(tela._paineis.aberto(), Painel.NENHUM)
		assert_eq(tela.modo, TelaPartida.Modo.NORMAL)
		assert_true(tela.get_node("%BarraDeAcoes").visible)


func test_fechar_um_painel_deixa_os_outros_como_estao() -> void:
	var tela := await _montar()
	_abrir(tela, Painel.CARD_DA_TORRE)
	tela._paineis.fechar(Painel.ONDA)
	assert_true(tela.get_node("%CardDaTorre").visible)
	tela._paineis.fechar(Painel.CARD_DA_TORRE)
	assert_false(tela.get_node("%CardDaTorre").visible)


func test_castelo_e_bandeira_dao_ordem_e_nao_abrem_em_pausa_nem_com_a_partida_encerrada() -> void:
	var tela := await _montar()
	_abrir(tela, Painel.ONDA)
	tela.partida.relogio.pausar_tatica()
	for qual in [Painel.CASTELO, Painel.BANDEIRA]:
		assert_false(tela._paineis.abrir(qual), "recusa em pausa: %s" % Painel.find_key(qual))
		assert_eq(tela._paineis.aberto(), Painel.ONDA, "o que estava aberto fica")
	tela.partida.relogio.retomar()
	tela.partida.desistir()
	for qual in [Painel.CASTELO, Painel.BANDEIRA]:
		assert_false(tela._paineis.abrir(qual), "recusa com a partida encerrada: %s" % Painel.find_key(qual))


## #200, uma seleção por vez: qualquer painel aberto tira a seleção de tropa (antes o card e a onda
## conviviam com ela).
func test_abrir_qualquer_painel_tira_a_selecao_de_tropa() -> void:
	var tela := await _montar()
	tela.partida.tropas.mover_bandeira(Vector2(0, -15))
	assert_eq(tela.partida.comprar_preset(0), Recusa.NENHUMA)
	var tropa: Tropa = tela.partida.tropas.em_campo.back()
	tropa.posicao = tropa.ponto_de_defesa.copia()
	tela.partida.tropas.colocar_no_lugar(tropa)
	var centro := tela.desenho_de_tropas.area_na_tela(tropa, tela.vista.camera).get_center()
	for qual in DonoDosPaineis.PAINEIS:
		tela.tocar_no_mapa(centro)
		assert_eq(tela.tropa_selecionada, tropa.id, "selecionada antes de abrir")
		_abrir(tela, qual)
		assert_eq(tela.tropa_selecionada, 0, "seleção com %s aberto" % Painel.find_key(qual))
		tela._paineis.fechar()
		tela._selecao.limpar()


## #200: o toque no vazio pede ao dono que feche o que estiver aberto, painel ou seleção de tropa.
func test_fechar_o_que_esta_aberto_fecha_cada_painel_e_a_selecao() -> void:
	var tela := await _montar()
	for qual in DonoDosPaineis.PAINEIS:
		_abrir(tela, qual)
		tela._paineis.fechar_o_que_esta_aberto()
		assert_eq(_visiveis(tela), [false, false, false, false] as Array[bool], Painel.find_key(qual))
		assert_eq(tela._paineis.aberto(), Painel.NENHUM)
		assert_true(tela.get_node("%BarraDeAcoes").visible, "a barra volta: %s" % Painel.find_key(qual))
	tela.partida.tropas.mover_bandeira(Vector2(0, -15))
	assert_eq(tela.partida.comprar_preset(0), Recusa.NENHUMA)
	tela._selecao.tropa = tela.partida.tropas.em_campo.back().id
	tela._paineis.fechar_o_que_esta_aberto()
	assert_eq(tela.tropa_selecionada, 0)


func test_fechar_o_painel_da_onda_devolve_a_barra_pelo_botao_fechar_e_pelo_dono() -> void:
	var tela := await _montar()
	_abrir(tela, Painel.ONDA)
	assert_false(tela.get_node("%BarraDeAcoes").visible)
	tela.get_node("%BotaoFecharOnda").pressed.emit()
	assert_true(tela.get_node("%BarraDeAcoes").visible, "pelo botão Fechar")
	_abrir(tela, Painel.ONDA)
	tela._paineis.fechar(Painel.ONDA)
	assert_true(tela.get_node("%BarraDeAcoes").visible, "pelo dono dos painéis")


func test_a_barra_volta_depois_de_antecipar_e_com_a_onda_trocando_de_painel() -> void:
	var tela := await _montar()
	_abrir(tela, Painel.ONDA)
	tela.get_node("%BotaoDaOnda").pressed.emit()
	assert_false(tela.get_node("%PainelDaOnda").visible, "o painel fecha ao pedir a onda")
	assert_true(tela.get_node("%BarraDeAcoes").visible, "e a barra volta")
	_abrir(tela, Painel.ONDA)
	_abrir(tela, Painel.CASTELO)
	assert_false(tela.get_node("%BarraDeAcoes").visible, "castelo no lugar da onda: barra continua escondida")
	_abrir(tela, Painel.ONDA)
	assert_false(tela.get_node("%BarraDeAcoes").visible)


func test_a_pausa_tatica_fecha_a_onda_e_a_barra_volta_com_os_botoes_de_ordem_desligados() -> void:
	var tela := await _montar()
	_abrir(tela, Painel.ONDA)
	tela.partida.relogio.pausar_tatica()
	tela._paineis.fechar_o_que_da_ordem()
	assert_true(tela.get_node("%BarraDeAcoes").visible)
	tela.partida.relogio.retomar()
	_abrir(tela, Painel.ONDA)
	assert_false(tela.get_node("%BarraDeAcoes").visible)
	tela._paineis.fechar()
	assert_true(tela.get_node("%BarraDeAcoes").visible)


func test_a_onda_aberta_depois_do_modo_bandeira_tira_o_modo_e_esconde_a_barra() -> void:
	var tela := await _montar()
	_abrir(tela, Painel.BANDEIRA)
	assert_true(tela.get_node("%BarraDeAcoes").visible, "no modo bandeira a barra fica")
	_abrir(tela, Painel.ONDA)
	assert_eq(tela.modo, TelaPartida.Modo.NORMAL)
	assert_false(tela.get_node("%BarraDeAcoes").visible)
	tela._paineis.fechar()
	assert_true(tela.get_node("%BarraDeAcoes").visible)
