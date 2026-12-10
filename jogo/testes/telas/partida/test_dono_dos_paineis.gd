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


## Abre `qual`. O castelo e a bandeira, pelo dono: no modo bandeira, o toque do jogador no castelo
## põe a bandeira no portão em vez de abrir o painel (test_roteador_do_toque.gd); o que se confere aqui é a
## exclusão entre os painéis. O card e a onda, como o jogador abre.
func _abrir(tela: TelaPartida, qual: Painel) -> void:
	match qual:
		Painel.CASTELO, Painel.BANDEIRA:
			assert_true(tela._paineis.abrir(qual), "abre %s" % Painel.find_key(qual))
		Painel.CARD_DA_TORRE:
			# Direto na ligação das torres: no modo bandeira o roteador manda o toque para a bandeira.
			tela._torres.tocar(tela.vista.na_tela(PONTO_DE_TORRE))
		Painel.ONDA:
			_agora_ms += 5000
			tela.tocar_sinalizador(0, _agora_ms)


## Os quatro painéis, na ordem do enum, como estão na tela agora (o modo bandeira, pelo aviso na linha
## da onda).
func _visiveis(tela: TelaPartida) -> Array[bool]:
	var barra: BarraDoTopo = tela.get_node("%BarraDoTopo")
	return [
		tela.get_node("%PainelDoCastelo").visible,
		tela.get_node("%CardDaTorre").visible,
		tela.get_node("%PainelDaOnda").visible,
		barra.aviso_a_vista() == BarraDoTopo.Aviso.MODO_BANDEIRA and tela.modo == TelaPartida.Modo.BANDEIRA,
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


func test_fechar_sem_argumento_fecha_todos() -> void:
	var tela := await _montar()
	for qual in DonoDosPaineis.PAINEIS:
		_abrir(tela, qual)
		tela._paineis.fechar()
		assert_eq(_visiveis(tela), [false, false, false, false] as Array[bool], Painel.find_key(qual))
		assert_eq(tela._paineis.aberto(), Painel.NENHUM)
		assert_eq(tela.modo, TelaPartida.Modo.NORMAL)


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
	tela.partida.tropas.mover_bandeira(Vector2(0, -15))
	assert_eq(tela.partida.comprar_preset(0), Recusa.NENHUMA)
	tela._selecao.tropa = tela.partida.tropas.em_campo.back().id
	tela._paineis.fechar_o_que_esta_aberto()
	assert_eq(tela.tropa_selecionada, 0)


## #200: o modo bandeira avisa quem o mostra (a linha da onda e o realce da bandeira) em toda entrada e
## saída, uma vez por mudança.
func test_o_dono_avisa_cada_entrada_e_saida_do_modo_bandeira() -> void:
	var tela := await _montar()
	var avisos: Array[bool] = []
	tela._paineis.modo_bandeira_mudou.connect(func(ligado: bool) -> void: avisos.append(ligado))
	_abrir(tela, Painel.BANDEIRA)
	_abrir(tela, Painel.BANDEIRA)
	_abrir(tela, Painel.ONDA)
	tela._paineis.fechar()
	_abrir(tela, Painel.BANDEIRA)
	tela._paineis.fechar_o_que_esta_aberto()
	_abrir(tela, Painel.BANDEIRA)
	tela.partida.relogio.pausar_tatica()
	tela._paineis.fechar_o_que_da_ordem()
	assert_eq(avisos, [true, false, true, false, true, false] as Array[bool])


## O que sobrou dos testes da barra de ações (#200): o painel da onda fecha pelo botão Fechar e ao pedir
## a onda por ele.
func test_o_painel_da_onda_fecha_pelo_botao_fechar_e_ao_pedir_a_onda() -> void:
	var tela := await _montar()
	_abrir(tela, Painel.ONDA)
	tela.get_node("%BotaoFecharOnda").pressed.emit()
	assert_eq(tela._paineis.aberto(), Painel.NENHUM, "pelo botão Fechar")
	_abrir(tela, Painel.ONDA)
	tela.get_node("%BotaoDaOnda").pressed.emit()
	assert_false(tela.get_node("%PainelDaOnda").visible, "o painel fecha ao pedir a onda")
