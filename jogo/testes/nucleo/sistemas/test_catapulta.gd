extends GutTest
# A catapulta (#275, GDD §9): o segundo tipo de torre. Escolhida ao construir no ponto vazio; trava o
# alvo como a torre de flechas, mas não mira quem está dentro do raio interno; a pedra cai 1 s depois
# de lançada, no ponto onde o alvo estava no lançamento, e acerta todos os inimigos na área, com o
# dano inteiro e a fórmula de defesa de sempre. Não fere as tropas do jogador.
#
# Fase da `Fabrica.fase_com_catapulta`: catapulta de 450 (dano 10, área 1,5, um disparo a cada 2,5 s
# = 50 passos, raio 10,5, raio interno 3,5; voo de 20 passos; 0,3 s = 6 passos entre as pedras de um
# disparo). Ponto 1 em (10,-10), a 10 u de (0,-10) = s 15 da rota 0; ponto 2 em (2,-10), a 2 u dela.
# A pedra lançada no passo T voa nos passos T a T + 19 e cai no passo T + 19, com o dano aplicado
# nesse mesmo passo.

const Fabrica := preload("res://testes/apoio/fabrica.gd")

const CATAPULTA := 1
const PASSOS_DE_VOO := 20

var partida: Partida


func before_each() -> void:
	partida = Partida.new(Fabrica.fase_com_catapulta())
	partida.economia.ouro = 5000


func _inimigo(s: float, velocidade: float = 0.0, defesa: float = 0.0) -> Inimigo:
	var ficha := Fabrica.inimigo(velocidade)
	ficha.defesa = defesa
	var inimigo := partida.criar_inimigo(ficha, 0)
	inimigo.s = s
	return inimigo


func _rodar(passos: int) -> void:
	for _i in passos:
		partida.avancar_passo()


## Roda `passos` passos e devolve o passo em que cada pedra foi lançada, na ordem.
func _lancamentos(passos: int) -> Array[int]:
	var vistas: Dictionary = {}
	var lancamentos: Array[int] = []
	for _i in passos:
		var passo := partida.relogio.passo
		partida.avancar_passo()
		for pedra in partida.pedras.em_voo:
			if not vistas.has(pedra.id):
				vistas[pedra.id] = true
				lancamentos.append(passo)
	return lancamentos


# --- Construir: a escolha do tipo ---


func test_a_fase_tem_dois_tipos_de_torre_a_de_flechas_primeiro() -> void:
	var tipos := partida.fase.tipos_de_torre()
	assert_eq(tipos.size(), 2)
	assert_eq(tipos[0], partida.fase.torre)
	assert_eq(tipos[1].id, &"catapulta_de_teste")


func test_fase_sem_outras_torres_tem_so_a_de_flechas() -> void:
	var tipos := Fabrica.fase_de_teste().tipos_de_torre()
	assert_eq(tipos.size(), 1)


func test_construir_a_catapulta_custa_450_e_a_torre_guarda_a_ficha() -> void:
	assert_eq(partida.construir_torre(1, CATAPULTA), Recusa.NENHUMA)
	assert_eq(partida.economia.ouro, 4550)
	var torre := partida.torres.no_ponto(1)
	assert_eq(torre.ficha, partida.fase.outras_torres[0])
	assert_eq(partida.comandos.back().dados, { "ponto": 1, "tipo": 1 })
	assert_eq(partida.registro.valor_de("ouro gasto em torres"), "450")


func test_construir_sem_tipo_e_a_torre_de_flechas_e_o_comando_fica_como_antes() -> void:
	assert_eq(partida.construir_torre(0), Recusa.NENHUMA)
	assert_eq(partida.economia.ouro, 4700)
	assert_eq(partida.torres.no_ponto(0).ficha, partida.fase.torre)
	assert_eq(partida.comandos.back().dados, { "ponto": 0 })


func test_tipo_que_a_fase_nao_tem_e_ponto_invalido() -> void:
	assert_eq(partida.recusa_de_construir_torre(1, 2), Recusa.PONTO_INVALIDO)
	assert_eq(partida.recusa_de_construir_torre(1, -1), Recusa.PONTO_INVALIDO)
	assert_eq(partida.construir_torre(1, 2), Recusa.PONTO_INVALIDO)
	assert_eq(partida.economia.ouro, 5000)


func test_sem_ouro_para_a_catapulta_mas_com_ouro_para_a_de_flechas() -> void:
	partida.economia.ouro = 400
	assert_eq(partida.recusa_de_construir_torre(1, CATAPULTA), Recusa.SEM_OURO)
	assert_eq(partida.recusa_de_construir_torre(1), Recusa.NENHUMA)


func test_evoluir_a_catapulta_usa_os_custos_dela_e_a_segunda_exige_a_fortificacao() -> void:
	partida.construir_torre(1, CATAPULTA)
	assert_eq(partida.evoluir_torre(1), Recusa.NENHUMA)
	assert_eq(partida.economia.ouro, 4325)
	assert_eq(partida.recusa_de_evoluir_torre(1), Recusa.ERA_INSUFICIENTE)
	partida.era = 2
	assert_eq(partida.evoluir_torre(1), Recusa.NENHUMA)
	assert_eq(partida.economia.ouro, 3925)
	assert_eq(partida.recusa_de_evoluir_torre(1), Recusa.NIVEL_MAXIMO)


# --- Mira: o raio interno ---


func test_nao_mira_quem_esta_dentro_do_raio_interno() -> void:
	partida.construir_torre(2, CATAPULTA)
	# s 15 = (0,-10): a 2 u do ponto 2, dentro do raio interno de 3,5.
	_inimigo(15.0)
	assert_eq(_lancamentos(100), [] as Array[int])
	assert_eq(partida.torres.no_ponto(2).alvo, 0)


func test_mira_quem_esta_entre_o_raio_interno_e_o_raio() -> void:
	partida.construir_torre(2, CATAPULTA)
	_inimigo(15.0)
	# s 9 = (0,-16): a √40 ≈ 6,3 u do ponto 2.
	var fora := _inimigo(9.0)
	partida.avancar_passo()
	assert_eq(partida.torres.no_ponto(2).alvo, fora.id)


func test_o_alvo_que_entra_no_raio_interno_e_trocado() -> void:
	partida.construir_torre(2, CATAPULTA)
	# Anda 1 u/s a partir de s 9; a 3,5 u do ponto 2 em y = -10 - √(3,5² - 2²) ≈ -12,87, s ≈ 12,13.
	var andando := _inimigo(9.0, 1.0)
	var parado := _inimigo(7.0)
	partida.avancar_passo()
	assert_eq(partida.torres.no_ponto(2).alvo, andando.id)
	_rodar(80)
	assert_eq(partida.torres.no_ponto(2).alvo, parado.id)


func test_trava_no_primeiro_que_entra_como_a_torre_de_flechas() -> void:
	partida.construir_torre(1, CATAPULTA)
	var primeiro := _inimigo(15.0)
	_inimigo(14.0)
	partida.avancar_passo()
	assert_eq(partida.torres.no_ponto(1).alvo, primeiro.id)


# --- A pedra ---


func test_a_pedra_sai_da_torre_rumo_ao_ponto_do_alvo_e_cai_20_passos_depois() -> void:
	partida.construir_torre(1, CATAPULTA)
	_inimigo(15.0)
	partida.avancar_passo()
	assert_eq(partida.pedras.em_voo.size(), 1)
	var pedra: Pedra = partida.pedras.em_voo[0]
	assert_eq(pedra.origem, Vector2(10, -10))
	assert_almost_eq(pedra.destino.x, 0.0, 0.0001)
	assert_almost_eq(pedra.destino.y, -10.0, 0.0001)
	assert_eq(pedra.passos_do_voo, PASSOS_DE_VOO)
	_rodar(PASSOS_DE_VOO - 2)
	assert_eq(partida.pedras.em_voo.size(), 1, "ainda no ar no passo 18")
	partida.avancar_passo()
	assert_eq(partida.pedras.em_voo.size(), 0, "caiu no passo 19")


func test_acerta_todos_na_area_com_o_dano_inteiro_e_poupa_quem_esta_fora() -> void:
	partida.construir_torre(1, CATAPULTA)
	var alvo := _inimigo(15.0)
	# s 14 e 16: a 1 u do ponto da queda (área 1,5); s 12: a 3 u, no raio da catapulta mas fora da área.
	var antes := _inimigo(14.0)
	var depois := _inimigo(16.0)
	var longe := _inimigo(12.0)
	_rodar(PASSOS_DE_VOO - 1)
	for inimigo in [alvo, antes, depois, longe]:
		assert_eq(inimigo.vida, 100.0, "nada antes da queda")
	partida.avancar_passo()
	assert_eq(alvo.vida, 90.0)
	assert_eq(antes.vida, 90.0)
	assert_eq(depois.vida, 90.0)
	assert_eq(longe.vida, 100.0)


func test_o_dano_passa_pela_defesa_de_cada_inimigo() -> void:
	partida.construir_torre(1, CATAPULTA)
	var alvo := _inimigo(15.0, 0.0, 25.0)
	_rodar(PASSOS_DE_VOO)
	assert_almost_eq(alvo.vida, 100.0 - Dano.por_golpe(10.0, 25.0), 0.0001)
	assert_almost_eq(alvo.vida, 92.0, 0.0001)


func test_cai_onde_o_alvo_estava_no_lancamento_e_erra_quem_saiu_dali() -> void:
	partida.construir_torre(1, CATAPULTA)
	# Anda 4 u/s: no lançamento (passo 0, depois do movimento) está em s 13,2; na queda, em s 17.
	var correndo := _inimigo(13.0, 4.0)
	var parado := _inimigo(13.2)
	_rodar(PASSOS_DE_VOO)
	assert_eq(correndo.vida, 100.0)
	assert_eq(parado.vida, 90.0)


func test_cai_mesmo_se_o_alvo_morreu_no_caminho() -> void:
	partida.construir_torre(1, CATAPULTA)
	var alvo := _inimigo(15.0)
	var vizinho := _inimigo(14.0)
	partida.avancar_passo()
	alvo.vida = 0.0
	_rodar(PASSOS_DE_VOO)
	assert_eq(vizinho.vida, 90.0)


func test_a_pedra_conta_como_dano_da_torre_no_registro() -> void:
	partida.construir_torre(1, CATAPULTA)
	var alvo := _inimigo(15.0)
	alvo.vida = 10.0
	_rodar(PASSOS_DE_VOO)
	assert_false(partida.inimigos.has(alvo), "morreu")
	assert_eq(partida.registro.abates_por_fonte[Fonte.Tipo.TORRE], 1)


func test_nao_fere_as_tropas_do_jogador() -> void:
	# A mesma cena com e sem catapulta: a vida das unidades é a mesma.
	var vidas_sem := _vidas_das_unidades_com(false)
	var vidas_com := _vidas_das_unidades_com(true)
	assert_eq(vidas_com, vidas_sem)


func _vidas_das_unidades_com(catapulta: bool) -> Array[float]:
	partida = Partida.new(Fabrica.fase_com_catapulta())
	partida.economia.ouro = 5000
	if catapulta:
		partida.construir_torre(1, CATAPULTA)
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 15.0)
	_inimigo(15.0)
	_rodar(PASSOS_DE_VOO + 1)
	var vidas: Array[float] = []
	for unidade in tropa.unidades:
		assert_true(unidade.pos.distance_to(Vector2(0, -10)) <= 1.5, "a unidade está na área da queda")
		vidas.append(unidade.vida)
	return vidas


func test_um_disparo_a_cada_2_5_segundos() -> void:
	partida.construir_torre(1, CATAPULTA)
	_inimigo(15.0)
	assert_eq(_lancamentos(120), [0, 50, 100] as Array[int])


func test_na_segunda_evolucao_duas_pedras_a_0_3_s_cada_uma_no_alvo_do_momento() -> void:
	partida.construir_torre(1, CATAPULTA)
	partida.evoluir_torre(1)
	partida.era = 2
	partida.evoluir_torre(1)
	var alvo := _inimigo(15.0)
	# 2,1 s = 42 passos entre os disparos; 0,3 s = 6 passos entre as pedras.
	assert_eq(_lancamentos(50), [0, 6, 42, 48] as Array[int])
	# As duas primeiras caíram nos passos 19 e 25: 14 cada.
	assert_eq(alvo.vida, 100.0 - 14.0 * 2)


func test_sem_alvo_quando_sai_a_segunda_pedra_ela_e_perdida() -> void:
	partida.construir_torre(1, CATAPULTA)
	partida.evoluir_torre(1)
	partida.era = 2
	partida.evoluir_torre(1)
	var alvo := _inimigo(15.0)
	partida.avancar_passo()
	partida.inimigos.erase(alvo)
	for _i in 10:
		partida.avancar_passo()
		for pedra in partida.pedras.em_voo:
			assert_eq(pedra.id, 1, "só a primeira pedra, lançada no passo 0")
