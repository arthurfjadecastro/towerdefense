extends "res://testes/apoio/base_de_tela.gd"
# #199: o mapa vai até a borda de baixo da tela e não aparece fundo vazio (a "faixa preta") em
# nenhuma altura de 1440 a 3000. Nas telas mais altas que 1920 o mapa fica preso embaixo, com a largura
# que tem em 1920, e a sobra fica no alto, coberta pelo mar. Antes (T10, #168) o mapa encostava no
# alto e a sobra ficava embaixo, vazia. Os testes afirmam propriedades, não caixas exatas: o ajuste do
# castelo maior vai mexer no enquadramento de novo.

const Fabrica := preload("res://testes/apoio/fabrica.gd")
const TropaNoPonto := preload("res://testes/apoio/tropa_no_ponto.gd")
const CENA := preload("res://telas/partida/tela_partida.tscn")
const ChaoNaTela := preload("res://testes/apoio/chao_na_tela.gd")
const ToqueDireto := preload("res://testes/apoio/toque_direto.gd")
const PONTO_DE_TORRE := Vector2(-10, -10)
## A altura de tela que os limites do mapa ocupavam em 1920 antes do #199 (de 311 a 1773).
const ALTURA_DO_MAPA_EM_1920_ANTES := 1461.965
## A mesma altura no começo do #201 (castelo maior), medida antes de mexer no castelo.
const ALTURA_DO_MAPA_EM_1920_ANTES_DO_201 := 1482.419
const PASSO_DA_VARREDURA := 20
## A distância entre pontos conferidos ao longo de cada borda.
const PASSO_DA_BORDA := 60
const ALTURAS_ALTAS := [1921, 2000, 2160, 2340, 2400, 2520, 2600, 2800, 2900, 3000]

var _vp: SubViewport


func _fase() -> FichaFase:
	var grupos: Array[FichaGrupoDeOnda] = []
	for rota in 3:
		grupos.append(Fabrica.grupo(Fabrica.inimigo(), 2, rota))
	var ondas: Array[FichaOnda] = [Fabrica.onda(grupos)]
	return Fabrica.fase_com_ondas(ondas, 10.0)


func _montar(altura: int, fase: FichaFase = null, carga := 0) -> TelaPartida:
	_vp = SubViewport.new()
	_vp.size = Vector2i(1080, altura)
	add_child_autofree(_vp)
	var tela: TelaPartida = CENA.instantiate()
	tela.configurar_fase(fase if fase != null else Catalogo.fase(&"praia_de_troia"))
	tela.carga = carga
	_vp.add_child(tela)
	tela.set_process(false)
	await wait_process_frames(2)
	return tela


## A caixa na tela dos 4 cantos dos limites do mapa.
func _limites(tela: TelaPartida) -> Rect2:
	var pontos := tela.vista.pontos_de_enquadramento()
	var caixa := Rect2(tela.vista.camera.unproject_position(pontos[0]), Vector2.ZERO)
	for i in 4:
		caixa = caixa.expand(tela.vista.camera.unproject_position(pontos[i]))
	return caixa


func _fim_da_barra(tela: TelaPartida) -> float:
	return tela.get_node("%BarraDoTopo").get_global_rect().end.y


## Os 4 cantos da tela, a borda de cima da tela e pontos a cada `PASSO_DA_BORDA` px ao longo das 4
## bordas da área abaixo da barra do topo (as pontas entram).
func _pontos_das_bordas(tela: TelaPartida, altura: int) -> Array[Vector2]:
	var topo := _fim_da_barra(tela)
	var pontos: Array[Vector2] = [Vector2(0, 0), Vector2(1080, 0), Vector2(0, altura), Vector2(1080, altura)]
	var xs: Array[float] = []
	for x in range(0, 1081, PASSO_DA_BORDA):
		xs.append(float(x))
	if xs.back() != 1080.0:
		xs.append(1080.0)
	var ys: Array[float] = []
	var y := topo
	while y < altura:
		ys.append(y)
		y += PASSO_DA_BORDA
	ys.append(float(altura))
	for x in xs:
		for borda in [0.0, topo, float(altura)]:
			pontos.append(Vector2(x, borda))
	for y_da_borda in ys:
		pontos.append(Vector2(0, y_da_borda))
		pontos.append(Vector2(1080, y_da_borda))
	return pontos


## A praia com outro id: a mesma geometria, sem cenário pintado (o chão e o mar lisos).
func _praia_sem_cenario() -> FichaFase:
	var fase: FichaFase = Catalogo.fase(&"praia_de_troia").duplicate()
	fase.id = &"praia_sem_cenario"
	return fase


## As propriedades do enquadramento numa tela já montada; devolve o que falhou. Sem cenário, cada ponto
## das bordas mostra o chão ou o mar lisos; com cenário (#255), o chão e o mar ficam escondidos, o fundo é
## a cor da reserva e cada ponto mostra a pintura ou a reserva.
func _falhas_do_enquadramento(tela: TelaPartida, altura: int) -> Array[String]:
	var falhas: Array[String] = []
	var vista := tela.vista
	if vista.cenario != null:
		if ChaoNaTela.cor_do_fundo(vista) != vista.cenario.cor_da_reserva:
			falhas.append("%d: o fundo não é a reserva" % altura)
		for nome in ["Chao", "Mar"]:
			if (vista.get_node(nome) as Node3D).visible:
				falhas.append("%d: %s liso à vista com o cenário" % [altura, nome])
	var esperado := [ChaoNaTela.CHAO] if vista.cenario == null else [ChaoNaTela.PINTURA, ChaoNaTela.RESERVA]
	for ponto in _pontos_das_bordas(tela, altura):
		var mostra := ChaoNaTela.o_que_mostra(vista, ponto)
		if not mostra in esperado:
			falhas.append("%d: %s em %s" % [altura, mostra, ponto])
	var area := Rect2(0, _fim_da_barra(tela), 1080, altura - _fim_da_barra(tela))
	for p in tela.vista.pontos_de_enquadramento():
		var na_tela := tela.vista.camera.unproject_position(p)
		if not area.grow(0.5).has_point(na_tela):
			falhas.append("%d: %s fora da área abaixo da barra (%s)" % [altura, p, na_tela])
	return falhas


# --- Sem fundo vazio e o mapa inteiro na área ---

## Em toda altura de 1440 a 3000, na praia sem cenário e com ele: os cantos e as bordas da tela caem em
## chão ou mar desenhado (sem cenário) ou na pintura ou na reserva (com cenário), e os 4 cantos dos
## limites e o topo da caixa do castelo caem entre a base da barra do topo e a borda de baixo (nenhum sob
## a barra). Se o ajuste da câmera ficasse sem candidato ele avisaria com `push_warning`, e o GUT falha o
## teste por isso.
func test_de_1440_a_3000_nao_ha_fundo_vazio_e_o_mapa_inteiro_fica_abaixo_da_barra() -> void:
	var falhas: Array[String] = []
	for fase in [_praia_sem_cenario(), null]:
		for altura in range(1440, 3001, PASSO_DA_VARREDURA):
			var tela := await _montar(altura, fase)
			assert_eq(tela.vista.cenario == null, fase != null, "com cenário só a praia de verdade (%d)" % altura)
			falhas.append_array(_falhas_do_enquadramento(tela, altura))
	assert_eq(falhas, [] as Array[String], "alturas com fundo vazio ou mapa fora da área")


func test_a_conferencia_do_chao_ve_o_fundo_vazio_longe_do_desenho() -> void:
	var tela := await _montar(1920, _praia_sem_cenario())
	assert_null(tela.vista.cenario)
	assert_false(ChaoNaTela.tem_chao_em(tela.vista, Vector2(540, -100000)), "acima do horizonte")
	var longe := tela.vista.na_tela(Vector2(5000, 0))
	assert_false(ChaoNaTela.tem_chao_em(tela.vista, longe), "chão muito além do desenho")
	assert_eq(ChaoNaTela.o_que_mostra(tela.vista, longe), ChaoNaTela.VAZIO)
	assert_true(ChaoNaTela.tem_chao_em(tela.vista, tela.vista.na_tela(Vector2(0, 0))), "o meio do mapa")
	assert_eq(ChaoNaTela.o_que_mostra(tela.vista, tela.vista.na_tela(Vector2(0, 0))), ChaoNaTela.CHAO)


## Com cenário (#255): o chão e o mar lisos ficam escondidos (a conferência do chão liso não os vê) e o
## fundo é a reserva; o meio do mapa é pintura, e longe do desenho aparece a reserva, não o fundo vazio.
func test_com_cenario_a_conferencia_ve_a_pintura_e_a_reserva() -> void:
	var tela := await _montar(1920)
	assert_not_null(tela.vista.cenario)
	var meio := tela.vista.na_tela(Vector2(0, 0))
	assert_false(ChaoNaTela.tem_chao_em(tela.vista, meio), "o chão liso escondido")
	assert_eq(ChaoNaTela.o_que_mostra(tela.vista, meio), ChaoNaTela.PINTURA, "o meio do mapa")
	assert_eq(ChaoNaTela.o_que_mostra(tela.vista, tela.vista.na_tela(Vector2(5000, 0))), ChaoNaTela.RESERVA, "longe")
	assert_eq(ChaoNaTela.o_que_mostra(tela.vista, Vector2(540, -100000)), ChaoNaTela.RESERVA, "acima do horizonte")
	assert_eq(ChaoNaTela.cor_do_fundo(tela.vista), tela.vista.cenario.cor_da_reserva)


# --- O mapa maior e preso embaixo ---

## O campo quase não cresce (o mapa já ocupa a largura toda, e é a largura que limita), mas não pode
## diminuir.
func test_em_1920_o_mapa_ocupa_pelo_menos_a_altura_de_tela_que_ocupava() -> void:
	var limites := _limites(await _montar(1920))
	assert_gte(limites.size.y, ALTURA_DO_MAPA_EM_1920_ANTES, "a altura dos limites na tela (%s)" % limites)
	assert_gte(limites.size.y, ALTURA_DO_MAPA_EM_1920_ANTES_DO_201 - 0.01, "o castelo maior não encolhe o mapa (%s)" % limites)


## Acima de 1920 o ponto mais baixo dos limites fica à mesma distância da borda de baixo que em 1920,
## com a largura de 1920, e a sobra fica no alto. O mapa fica um pouco mais alto que em 1920 (a câmera
## sobe para levá-lo para baixo: até uns 10% em 3000) e muda pouco de uma altura para a seguinte (sem
## tremor quando a barra do navegador do celular aparece e some).
func test_nas_telas_altas_o_mapa_fica_preso_embaixo_com_a_largura_de_1920_e_a_sobra_fica_no_alto() -> void:
	var tela_de_1920 := await _montar(1920)
	var de_1920 := _limites(tela_de_1920)
	var folga_de_baixo := 1920.0 - de_1920.end.y
	var folga_de_cima := de_1920.position.y - _fim_da_barra(tela_de_1920)
	var anterior := de_1920
	var altura_anterior := 1920
	for altura in ALTURAS_ALTAS:
		var tela := await _montar(altura)
		var limites := _limites(tela)
		assert_almost_eq(altura - limites.end.y, folga_de_baixo, 1.0, "preso embaixo em %d" % altura)
		assert_almost_eq(limites.position.x, de_1920.position.x, 1.0, "esquerda como em 1920 em %d" % altura)
		assert_almost_eq(limites.end.x, de_1920.end.x, 1.0, "direita como em 1920 em %d" % altura)
		assert_between(limites.size.y, de_1920.size.y - 0.5, de_1920.size.y * 1.10, "altura em %d" % altura)
		assert_gte(limites.position.y - _fim_da_barra(tela), folga_de_cima + (altura - 1920) * 0.8,
				"a sobra fica no alto em %d" % altura)
		assert_between(limites.size.y - anterior.size.y, -0.5, (altura - altura_anterior) * 0.2,
				"muda pouco de %d para %d" % [altura_anterior, altura])
		anterior = limites
		altura_anterior = altura


## A folga de baixo das telas altas vem do enquadramento na altura de referência com a barra que existe
## agora: no modo de carga a barra ganha a linha das medidas e a base do mapa não salta de 1920 para 1921.
func test_com_a_barra_mais_alta_do_modo_de_carga_a_base_do_mapa_nao_salta_de_1920_para_1921() -> void:
	var tela_de_1920 := await _montar(1920, null, 20)
	var tela_de_1921 := await _montar(1921, null, 20)
	assert_gt(_fim_da_barra(tela_de_1920), _fim_da_barra(await _montar(1920)), "a barra do modo de carga é mais alta")
	var folga_de_1920 := 1920.0 - _limites(tela_de_1920).end.y
	var folga_de_1921 := 1921.0 - _limites(tela_de_1921).end.y
	assert_almost_eq(folga_de_1921, folga_de_1920, 1.0, "a base fica no mesmo lugar em relação à borda de baixo")


## Mudar o tamanho da janela no meio da partida (girar, a barra do navegador) refaz o enquadramento:
## sem fundo vazio, o mapa na área e, na volta, o mesmo lugar de uma tela montada com aquela altura.
func test_ao_mudar_o_tamanho_da_janela_as_propriedades_continuam_valendo() -> void:
	var tela := await _montar(1920)
	var janela := _vp
	var de_1920 := _limites(tela)
	for altura in [2340, 1440, 3000, 1920]:
		janela.size = Vector2i(1080, altura)
		await wait_process_frames(3)
		assert_eq(_falhas_do_enquadramento(tela, altura), [] as Array[String], "depois de mudar para %d" % altura)
		var nova := _limites(await _montar(altura))
		var agora := _limites(tela)
		assert_almost_eq(agora.position.y, nova.position.y, 0.5, "topo igual ao de uma tela montada com %d" % altura)
		assert_almost_eq(agora.end.y, nova.end.y, 0.5, "base igual à de uma tela montada com %d" % altura)
	assert_almost_eq(_limites(tela).end.y, de_1920.end.y, 0.5, "de volta a 1920")


# --- Toques ---

## O chão desenhado além dos limites é só desenho: o toque nele não vira ponto do mapa (não manda a
## tropa, não abre o castelo nem o card).
func test_toque_no_chao_desenhado_fora_dos_limites_nao_vira_ponto_do_mapa() -> void:
	for caso in [[1440, "lado"], [3000, "alto"], [1920, "baixo"]]:
		var altura: int = caso[0]
		var tela := await _montar(altura)
		# Um passo além da folga que o toque aceita em volta dos limites.
		var limites := tela.partida.fase.limites.grow(VistaDoMapa.MARGEM_DOS_LIMITES + 1.0)
		var ponto: Vector2
		if caso[1] == "lado":
			ponto = tela.vista.na_tela(Vector2(limites.position.x, limites.get_center().y))
		elif caso[1] == "alto":
			ponto = Vector2(540, _fim_da_barra(tela) + 20)
		else:
			# Nas alturas do jogo a tela mostra no máximo uns 2 u de areia abaixo dos limites (dentro da
			# folga do toque); para ver a areia de baixo, o mapa é enquadrado num pedaço do alto da tela.
			tela.vista.enquadrar(Rect2(0, 400, 1080, 900))
			ponto = tela.vista.na_tela(Vector2(limites.get_center().x, limites.end.y))
		assert_true(Rect2(0, 0, 1080, altura).has_point(ponto), "o ponto %s está na tela em %d" % [ponto, altura])
		assert_ne(ChaoNaTela.o_que_mostra(tela.vista, ponto), ChaoNaTela.VAZIO,
				"o ponto %s mostra a pintura ou a reserva em %d" % [ponto, altura])
		assert_false(tela.vista.toca_o_chao(ponto), "mas não é chão do mapa em %d" % altura)
		# Com uma tropa selecionada: nenhuma ordem.
		var unidades: Array[FichaUnidade] = [Fabrica.infantaria()]
		var tropa := Fabrica.tropa_parada(tela.partida, unidades, Posicao.na_rota(0, 20.0))
		tela.tocar_no_mapa(tela.desenho_de_tropas.area_na_tela(tropa, tela.vista.camera).get_center())
		assert_eq(tela.tropa_selecionada, tropa.id)
		var antes := tela.partida.comandos.size()
		tela.tocar_no_mapa(ponto)
		assert_eq(tela.partida.comandos.size(), antes, "nenhuma ordem para a tropa em %d" % altura)
		# Sem tropa: nem castelo nem card.
		tela._selecao.limpar()
		tela.tocar_no_mapa(ponto)
		assert_false(tela.get_node("%PainelDoCastelo").visible, "o castelo não abre em %d" % altura)
		assert_false(tela.get_node("%CardDaTorre").visible, "o card não abre em %d" % altura)


func test_o_painel_do_castelo_aberto_nas_telas_altas_cobre_do_mapa_o_mesmo_que_em_1920() -> void:
	var cobertos := {}
	for altura in [1920, 2340, 2520]:
		var tela := await _montar(altura)
		ToqueDireto.tocar_no_castelo(tela)
		tela._process(0.05)
		await wait_process_frames(2)
		var painel: Rect2 = tela.get_node("%PainelDoCastelo").get_global_rect()
		var limites := _limites(tela)
		cobertos[altura] = maxf(0.0, limites.end.y - maxf(painel.position.y, limites.position.y))
	for altura in [2340, 2520]:
		assert_almost_eq(cobertos[altura], cobertos[1920], 3.0, "cobre o mesmo que em 1920 em %d" % altura)


## Guarda: os toques usam a mesma câmera que o desenho (`na_tela` e `no_mapa`), então este teste não
## prova a conta de novo; trava que castelo, torre e tropa seguem tocáveis com o mapa preso embaixo, e
## que a ordem para a tropa cai no chão tocado.
func test_toques_nas_telas_altas_caem_no_alvo_certo() -> void:
	for altura in [2340, 2520]:
		# O castelo abre o painel de treinar.
		var tela := await _montar(altura, _fase())
		tela.tocar_no_mapa(tela.vista.na_tela(tela.partida.mapa.portao + Vector2(0, 3)))
		assert_true(tela.get_node("%PainelDoCastelo").visible, "castelo em %d" % altura)
		# Um ponto de torre abre o card.
		var com_torre := await _montar(altura, _fase())
		com_torre.tocar_no_mapa(com_torre.vista.na_tela(PONTO_DE_TORRE))
		assert_true(com_torre.get_node("%CardDaTorre").visible, "ponto de torre em %d" % altura)
		# Uma tropa tocada fica selecionada e vai para o chão tocado, com clique de verdade.
		var com_tropa := await _montar(altura, _fase())
		assert_eq(com_tropa.partida.comprar_preset(0), Recusa.NENHUMA)
		var tropa := TropaNoPonto.parar_no_ponto(com_tropa.partida, com_tropa.partida.tropas.em_campo.back(), Vector2(0, -15))
		com_tropa.tocar_no_mapa(com_tropa.desenho_de_tropas.area_na_tela(tropa, com_tropa.vista.camera).get_center())
		assert_eq(com_tropa.tropa_selecionada, tropa.id, "tropa em %d" % altura)
		await _clicar(com_tropa.vista.na_tela(Vector2(-15, 1.5)))
		assert_eq(tropa.ponto_de_defesa.rota, 1, "a ordem em %d" % altura)
		assert_almost_eq(com_tropa.partida.mapa.ponto_de(tropa.ponto_de_defesa).x, -15.0, 0.5, "no chão tocado em %d" % altura)


## Os quatro cantos do mapa (meio passo para dentro dos limites) e pontos do meio, em várias alturas.
func test_o_toque_devolve_o_ponto_do_mapa_que_a_tela_mostra_em_toda_altura() -> void:
	for altura in [1440, 1876, 1920, 1921, 2340, 2520, 2600, 3000]:
		var tela := await _montar(altura)
		var dentro := tela.partida.fase.limites.grow(-0.5)
		var pontos: Array[Vector2] = [Vector2(0, 0), Vector2(-15, -20), Vector2(12, 25), Vector2(2, -15), dentro.position,
				Vector2(dentro.end.x, dentro.position.y), Vector2(dentro.position.x, dentro.end.y), dentro.end]
		for ponto in pontos:
			var volta := tela.vista.no_mapa(tela.vista.na_tela(ponto))
			assert_almost_eq(volta.x, ponto.x, 0.01, "x de %s em %d" % [ponto, altura])
			assert_almost_eq(volta.y, ponto.y, 0.01, "y de %s em %d" % [ponto, altura])


func _clicar(posicao: Vector2) -> void:
	await wait_process_frames(1)
	for pressionado in [true, false]:
		var evento := InputEventMouseButton.new()
		evento.button_index = MOUSE_BUTTON_LEFT
		evento.pressed = pressionado
		evento.position = posicao
		evento.global_position = posicao
		_vp.push_input(evento)
	await wait_process_frames(1)


## #200, pendência do #199: a tela de medida da folga de baixo (uma `SubViewport` da vista) é solta
## depois de medir, na montagem e em cada mudança de altura.
func test_a_tela_de_medida_da_folga_de_baixo_nao_fica_na_arvore_depois_de_medir() -> void:
	var tela := await _montar(2340)
	var janela := _vp
	assert_eq(tela.vista.find_children("*", "SubViewport", true, false).size(), 0, "depois de montar em 2340")
	for altura in [3000, 1920, 2520]:
		janela.size = Vector2i(1080, altura)
		await wait_process_frames(3)
		assert_eq(tela.vista.find_children("*", "SubViewport", true, false).size(), 0, "depois de mudar para %d" % altura)
		var nova := await _montar(altura)
		assert_eq(tela.vista.camera.global_transform, nova.vista.camera.global_transform,
				"a medida dá o mesmo enquadramento de uma tela montada com %d" % altura)
