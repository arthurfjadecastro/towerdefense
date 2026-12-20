extends "res://testes/apoio/base_de_tela.gd"
# T9 (#163): quando o dedo cai ao mesmo tempo na área de uma tropa e na de uma torre (ou de um ponto
# de torre), ganha quem tem o centro mais perto do dedo; empate, a tropa (GDD §5.4, §9 e §13).

const Fabrica := preload("res://testes/apoio/fabrica.gd")
const CENA := preload("res://telas/partida/tela_partida.tscn")
const ALTURAS := [1920, 2340, 2520, 1440]
## Os pontos de torre da fase de teste.
const PONTO_0 := Vector2(-10, -10)
const PONTO_1 := Vector2(10, -10)
## Quanto a tropa fica ao lado da torre, no chão: as duas áreas se sobrepõem e os centros diferem.
const AO_LADO := Vector2(0.8, 0.0)

var _vp: SubViewport


func _fase() -> FichaFase:
	var grupos: Array[FichaGrupoDeOnda] = []
	for rota in 3:
		grupos.append(Fabrica.grupo(Fabrica.inimigo(), 2, rota))
	var ondas: Array[FichaOnda] = [Fabrica.onda(grupos)]
	return Fabrica.fase_com_ondas(ondas, 10.0)


## `altura` e a fase de teste; sem `real`, a praia de Troia do catálogo.
func _montar(altura := 1920, real := false) -> TelaPartida:
	_vp = SubViewport.new()
	_vp.size = Vector2i(1080, altura)
	add_child_autofree(_vp)
	var tela: TelaPartida = CENA.instantiate()
	if not real:
		tela.configurar_fase(_fase())
	_vp.add_child(tela)
	tela.set_process(false)
	await wait_process_frames(2)
	return tela


## Uma tropa parada, com as unidades em volta de `posicao` (no chão do mapa).
func _tropa_em(tela: TelaPartida, posicao: Vector2) -> Tropa:
	var tropa := Fabrica.tropa_parada(tela.partida, Fabrica.duas_infantarias(), Posicao.na_rota(0, 10.0))
	for i in tropa.unidades.size():
		tropa.unidades[i].pos = posicao + Vector2(0.9 * i, 0.0)
	return tropa


func _centro_da_tropa(tela: TelaPartida, tropa: Tropa) -> Vector2:
	return tela.desenho_de_tropas.area_na_tela(tropa, tela.vista.camera).get_center()


## O centro do corpo da torre construída no ponto, visto da câmera (base e topo).
func _centro_da_torre(tela: TelaPartida, ponto: int) -> Vector2:
	var torre := tela.partida.torres.no_ponto(ponto)
	var area := Rect2()
	var primeiro := true
	for altura in [0.0, DesenhoDeTorres.altura_do_nivel(torre.nivel)]:
		for lado in [-1.0, 1.0]:
			for fundo in [-1.0, 1.0]:
				var canto := tela.vista.camera.unproject_position(Vector3(torre.pos.x + lado * DesenhoDeTorres.RAIO_DA_TORRE,
						altura, torre.pos.y + fundo * DesenhoDeTorres.RAIO_DA_TORRE))
				area = Rect2(canto, Vector2.ZERO) if primeiro else area.expand(canto)
				primeiro = false
	# Mudou em 12/12/2026, pedido do John (#264): o corpo da torre desenhada também conta, um sprite
	# que sobe no "para cima" da câmera com o arqueiro acima do topo e a largura do desenho do nível.
	# Antes, só a caixa do cilindro.
	var camera := tela.vista.camera
	var chao := Vector3(torre.pos.x, 0.0, torre.pos.y)
	var cima := camera.global_basis.y * (DesenhoDeTorres.altura_do_nivel(torre.nivel) + DesenhoDeTorres.ARQUEIRO_ACIMA_DO_TOPO)
	var lado := camera.global_basis.x * DesenhoDeTorres.meia_largura_desenhada(torre.nivel)
	for canto in [chao - lado, chao + lado, chao - lado + cima, chao + lado + cima]:
		area = area.expand(camera.unproject_position(canto))
	return area.get_center()


func _tropa_pega(tela: TelaPartida, tropa: Tropa, ponto: Vector2) -> bool:
	var area := tela.desenho_de_tropas.area_na_tela(tropa, tela.vista.camera)
	return AlvoDoToque.escolher(ponto, [area] as Array[Rect2], [tropa.id] as Array[int]) == tropa.id


## Se o toque pega a torre construída (ou o ponto vazio) `ponto`, como o roteador testa sozinho.
func _torre_pega(tela: TelaPartida, ponto: int, toque: Vector2) -> bool:
	if tela.partida.torres.no_ponto(ponto) != null:
		return tela.vista.torre_na_tela(toque, tela.partida.torres.construidas) == ponto
	return tela.vista.ponto_de_torre_em(tela.vista.no_mapa(toque)) == ponto


## O card do ponto vazio ou, desde 20/12/2026 (pedido do John), o balão da torre construída.
func _card_aberto(tela: TelaPartida) -> bool:
	return (tela.get_node("%CardDaTorre") as Control).visible or (tela.get_node("%BalaoDaTorre") as Control).visible


## O card fecha pelo Fechar; o balão, que não tem botão de fechar, pelo mesmo caminho do toque fora dele.
func _fechar_o_card(tela: TelaPartida) -> void:
	if (tela.get_node("%CardDaTorre") as Control).visible:
		tela.get_node("%BotaoFecharCard").pressed.emit()
	else:
		tela._torres.fechar()


func _ordens(tela: TelaPartida) -> int:
	var total := 0
	for comando in tela.partida.comandos:
		if comando.nome == &"mover_tropa":
			total += 1
	return total


## Uma torre construída no ponto 1 e uma tropa parada ao lado dela; as duas áreas contêm os dois centros.
func _torre_com_tropa_ao_lado(tela: TelaPartida) -> Tropa:
	assert_eq(tela.partida.construir_torre(1), Recusa.NENHUMA)
	var tropa := _tropa_em(tela, PONTO_1 + AO_LADO)
	_conferir_a_cena(tela, tropa, 1)
	return tropa


## A cena só vale se as duas áreas se cobrem e os centros ficam em lugares diferentes.
func _conferir_a_cena(tela: TelaPartida, tropa: Tropa, ponto: int) -> void:
	var da_tropa := _centro_da_tropa(tela, tropa)
	var da_torre := _centro_da_torre(tela, ponto) if tela.partida.torres.no_ponto(ponto) != null \
			else tela.vista.na_tela(tela.partida.fase.pontos_de_torre[ponto])
	assert_true(_torre_pega(tela, ponto, da_tropa), "o centro da tropa cai na torre")
	assert_true(_tropa_pega(tela, tropa, da_torre), "o centro da torre cai na área da tropa")
	assert_gt(da_tropa.distance_to(da_torre), 1.0, "os centros são diferentes")


func test_torre_com_tropa_ao_lado_o_centro_da_torre_abre_o_card_e_o_da_tropa_seleciona() -> void:
	var tela := await _montar()
	var tropa := _torre_com_tropa_ao_lado(tela)
	tela.tocar_no_mapa(_centro_da_torre(tela, 1))
	assert_true(_card_aberto(tela), "o centro da torre abre o card")
	assert_eq(tela.tropa_selecionada, 0, "e a seleção não muda")
	_fechar_o_card(tela)
	tela.tocar_no_mapa(_centro_da_tropa(tela, tropa))
	assert_eq(tela.tropa_selecionada, tropa.id, "o centro da tropa seleciona")
	assert_false(_card_aberto(tela), "e o card não abre")


func test_ponto_vazio_com_tropa_ao_lado_o_centro_do_ponto_abre_o_card_e_o_da_tropa_seleciona() -> void:
	var tela := await _montar()
	var tropa := _tropa_em(tela, PONTO_0 + AO_LADO)
	_conferir_a_cena(tela, tropa, 0)
	tela.tocar_no_mapa(tela.vista.na_tela(PONTO_0))
	assert_true(_card_aberto(tela))
	assert_eq(tela.tropa_selecionada, 0)
	_fechar_o_card(tela)
	tela.tocar_no_mapa(_centro_da_tropa(tela, tropa))
	assert_eq(tela.tropa_selecionada, tropa.id)
	assert_false(_card_aberto(tela))


func test_tropa_em_cima_do_ponto_vazio_o_centro_dela_seleciona_e_o_lado_oposto_abre_o_ponto() -> void:
	var tela := await _montar()
	var tropa := _tropa_em(tela, PONTO_0)
	var centro_do_ponto := tela.vista.na_tela(PONTO_0)
	var centro_da_tropa := _centro_da_tropa(tela, tropa)
	assert_lt(centro_da_tropa.y, centro_do_ponto.y, "o corpo da tropa aparece acima do chão do ponto")
	tela.tocar_no_mapa(centro_da_tropa)
	assert_eq(tela.tropa_selecionada, tropa.id, "o centro da tropa seleciona")
	assert_false(_card_aberto(tela))
	tela.tocar_no_mapa(centro_da_tropa)
	assert_eq(tela.tropa_selecionada, 0, "tocar de novo tira a seleção, como sempre")
	# Do lado do chão, longe da tropa: a área da tropa ainda cobre, mas o centro do ponto é o mais perto.
	var oposto := centro_do_ponto + Vector2(0, 20)
	assert_true(_tropa_pega(tela, tropa, oposto), "a área da tropa cobre o ponto")
	assert_true(_torre_pega(tela, 0, oposto))
	assert_lt(oposto.distance_to(centro_do_ponto), oposto.distance_to(centro_da_tropa))
	tela.tocar_no_mapa(oposto)
	assert_true(_card_aberto(tela), "o ponto abre o card")
	assert_eq(tela.tropa_selecionada, 0)


func test_distancias_iguais_a_tropa_ganha() -> void:
	var tela := await _montar()
	var tropa := _torre_com_tropa_ao_lado(tela)
	var meio := (_centro_da_torre(tela, 1) + _centro_da_tropa(tela, tropa)) / 2.0
	assert_true(_tropa_pega(tela, tropa, meio) and _torre_pega(tela, 1, meio), "o meio é dos dois")
	assert_almost_eq(meio.distance_to(_centro_da_torre(tela, 1)), meio.distance_to(_centro_da_tropa(tela, tropa)), 0.001)
	tela.tocar_no_mapa(meio)
	assert_eq(tela.tropa_selecionada, tropa.id, "empate: a tropa")
	assert_false(_card_aberto(tela))


func test_so_a_tropa_ou_so_a_torre_no_toque_funciona_como_antes() -> void:
	var tela := await _montar()
	var tropa := _torre_com_tropa_ao_lado(tela)
	var sozinha := _tropa_em(tela, Vector2(0, -15))
	tela.tocar_no_mapa(_centro_da_tropa(tela, sozinha))
	assert_eq(tela.tropa_selecionada, sozinha.id, "só tropa: seleciona")
	assert_false(_card_aberto(tela))
	tela.tocar_no_mapa(_centro_da_tropa(tela, sozinha))
	# Longe da tropa ao lado, na ponta de cima do corpo da torre: só a torre pega.
	var alto := tela.vista.camera.unproject_position(Vector3(PONTO_1.x, DesenhoDeTorres.altura_do_nivel(0) - 0.2, PONTO_1.y))
	assert_false(_tropa_pega(tela, tropa, alto + Vector2(0, -150)), "preparo: tropa longe do alto")
	tela.tocar_no_mapa(alto)
	assert_true(_card_aberto(tela), "só torre: abre o card")
	assert_eq(tela.tropa_selecionada, 0)


func test_com_tropa_selecionada_o_toque_na_torre_com_outra_tropa_ao_lado_abre_o_card_e_nao_manda() -> void:
	var tela := await _montar()
	var ao_lado := _torre_com_tropa_ao_lado(tela)
	var selecionada := _tropa_em(tela, Vector2(0, -15))
	tela.tocar_no_mapa(_centro_da_tropa(tela, selecionada))
	assert_eq(tela.tropa_selecionada, selecionada.id)
	tela.tocar_no_mapa(_centro_da_torre(tela, 1))
	assert_true(_card_aberto(tela), "abre o card da torre")
	assert_eq(_ordens(tela), 0, "a ordem não é dada")
	assert_eq(tela.tropa_selecionada, 0, "#200: o card tira a seleção")
	assert_ne(ao_lado.id, selecionada.id)


func test_em_pausa_tatica_o_toque_na_torre_abre_o_card_e_o_toque_na_tropa_ainda_seleciona() -> void:
	var tela := await _montar()
	var tropa := _torre_com_tropa_ao_lado(tela)
	var comandos := tela.partida.comandos.size()
	tela.partida.relogio.pausar_tatica()
	tela.tocar_no_mapa(_centro_da_torre(tela, 1))
	assert_true(_card_aberto(tela), "o card abre para olhar")
	assert_eq(tela.tropa_selecionada, 0)
	assert_eq(tela.partida.comandos.size(), comandos, "nenhuma ordem")
	_fechar_o_card(tela)
	tela.tocar_no_mapa(_centro_da_tropa(tela, tropa))
	assert_eq(tela.tropa_selecionada, tropa.id, "a seleção por toque continua valendo")
	assert_eq(tela.partida.comandos.size(), comandos)


## Uma grade de toques em volta da torre e da tropa: cada um tem no máximo um efeito, e onde as duas
## áreas pegam o efeito é exatamente um (nunca os dois, nunca o vazio).
func test_cada_toque_tem_no_maximo_um_efeito_e_onde_os_dois_pegam_tem_um() -> void:
	var tela := await _montar()
	var tropa := _torre_com_tropa_ao_lado(tela)
	var centro := _centro_da_torre(tela, 1)
	var dos_dois := 0
	for dx in range(-100, 101, 10):
		for dy in range(-160, 61, 10):
			var ponto := centro + Vector2(dx, dy)
			var pegam_os_dois := _tropa_pega(tela, tropa, ponto) and _torre_pega(tela, 1, ponto)
			tela._selecao.limpar()
			_fechar_o_card(tela)
			tela.tocar_no_mapa(ponto)
			var efeitos := (1 if tela.tropa_selecionada != 0 else 0) + (1 if _card_aberto(tela) else 0)
			assert_lte(efeitos, 1, "toque em %s: um efeito no máximo" % ponto)
			if pegam_os_dois:
				dos_dois += 1
				assert_eq(efeitos, 1, "toque em %s, que as duas áreas pegam: exatamente um efeito" % ponto)
			assert_eq(_ordens(tela), 0)
	assert_gt(dos_dois, 10, "a grade tem toques que as duas áreas pegam")


## As consultas do roteador não têm efeito: nem selecionam, nem abrem o card, nem dão ordem.
func test_as_consultas_dizem_a_distancia_ao_centro_e_nao_mudam_nada() -> void:
	var tela := await _montar()
	var tropa := _torre_com_tropa_ao_lado(tela)
	var comandos := tela.partida.comandos.size()
	var da_tropa := _centro_da_tropa(tela, tropa)
	var da_torre := _centro_da_torre(tela, 1)
	var perto_da_tropa := da_tropa + Vector2(7, 3)
	var perto_da_torre := da_torre + Vector2(7, 3)
	assert_almost_eq(tela._selecao.distancia_ate_a_tropa_tocada(perto_da_tropa), perto_da_tropa.distance_to(da_tropa), 0.001)
	assert_almost_eq(tela._torres.distancia_ate_a_torre_tocada(perto_da_torre), perto_da_torre.distance_to(da_torre), 0.001)
	var ponto_vazio := tela.vista.na_tela(PONTO_0) + Vector2(4, 4)
	assert_almost_eq(tela._torres.distancia_ate_a_torre_tocada(ponto_vazio), ponto_vazio.distance_to(tela.vista.na_tela(PONTO_0)), 0.001)
	var longe := Vector2(540, 1700)
	assert_eq(tela._selecao.distancia_ate_a_tropa_tocada(longe), INF)
	assert_eq(tela._torres.distancia_ate_a_torre_tocada(longe), INF)
	assert_eq(tela.tropa_selecionada, 0)
	assert_false(_card_aberto(tela))
	assert_eq(tela.partida.comandos.size(), comandos)
	tela.partida.desistir()
	assert_eq(tela._selecao.distancia_ate_a_tropa_tocada(da_tropa), INF, "partida encerrada: nada")
	assert_eq(tela._torres.distancia_ate_a_torre_tocada(da_torre), INF, "partida encerrada: nada")


## A cena que a conferência achou, na praia de Troia: as tropas em fileira nas rotas A e B, no ponto
## de defesa mais perto da torre do ponto 2 (vagas 0, 1 e 2 de cada rota; a vaga 1 da rota A fica em
## cima dela). Em toda altura de tela, um ponto abre o card da torre e o centro de cada tropa a seleciona.
func test_torre_entre_tropas_em_fileira_tem_ponto_para_cada_uma_nas_quatro_alturas() -> void:
	for altura in ALTURAS:
		var tela := await _montar(altura, true)
		assert_eq(tela.partida.construir_torre(2), Recusa.NENHUMA)
		var tropas: Array[Tropa] = []
		for rota in [0, 1]:
			for _vaga in 3:
				tropas.append(Fabrica.tropa_parada(tela.partida, Fabrica.lista([Fabrica.infantaria(), Fabrica.infantaria(), Fabrica.infantaria()]),
						Posicao.na_rota(rota, tela.partida.mapa.rotas[rota].comprimento * 0.55)))
		var centro := _centro_da_torre(tela, 2)
		# As duas varreduras só querem saber se existe um ponto que serve: param no primeiro.
		var cobertas := 0
		for dx in range(-80, 81, 5):
			for dy in range(-200, 81, 5):
				if _torre_pega(tela, 2, centro + Vector2(dx, dy)):
					cobertas += 1
					break
			if cobertas > 0:
				break
		assert_gt(cobertas, 0, "a torre tem área na tela em %d" % altura)
		var abre_o_card := false
		for dx in range(-80, 81, 5):
			for dy in range(-200, 81, 5):
				tela._selecao.limpar()
				_fechar_o_card(tela)
				tela.tocar_no_mapa(centro + Vector2(dx, dy))
				if _card_aberto(tela):
					abre_o_card = true
					break
			if abre_o_card:
				break
		assert_true(abre_o_card, "um ponto abre o card da torre em %d" % altura)
		_fechar_o_card(tela)
		for tropa in tropas:
			tela._selecao.limpar()
			tela.tocar_no_mapa(_centro_da_tropa(tela, tropa))
			assert_eq(tela.tropa_selecionada, tropa.id, "o centro da tropa %d seleciona em %d" % [tropa.id, altura])
