extends GutTest
# Disparo da torre e as flechas na partida (GDD §9, §11.6 e §11.7).
#
# Torre no ponto 1 da fase de teste, (10,-10): base com 2 flechas de 10 por disparo, um disparo por
# segundo (20 passos), 0,15 s entre as flechas (3 passos), raio 12; flecha a 20 u/s, 1 u por
# passo. Ordem do passo: alvos das torres, movimento, disparos, voo das flechas, golpes e
# aplicação do dano, mortes. A flecha lançada no passo T já anda no passo T.
#
# Inimigo parado em s = 15 da rota 0, (0,-10): a 10 u da torre. Antes do voo do passo T + k a
# flecha lançada em T andou k u e faltam 10 − k; ela chega quando falta 1 ou menos, em T + 9, e o
# dano sai da vida nesse mesmo passo. Disparos em 0, 20, 40…; flechas em 0, 3, 20, 23, 40, 43…;
# chegadas em 9, 12, 29, 32, 49, 52, 69, 72, 89, 92.

const Fabrica := preload("res://testes/apoio/fabrica.gd")
const Ajuda := preload("res://testes/apoio/ajuda.gd")

var partida: Partida


func before_each() -> void:
	partida = Partida.new(Fabrica.fase_de_teste())


func _ficha(vida: float = 100.0, velocidade: float = 0.0, defesa: float = 0.0) -> FichaUnidade:
	var ficha := Fabrica.inimigo(velocidade)
	ficha.vida = vida
	ficha.defesa = defesa
	return ficha


func _na_rota_0(s: float, ficha: FichaUnidade = _ficha()) -> Inimigo:
	var inimigo := partida.criar_inimigo(ficha, 0)
	inimigo.s = s
	return inimigo


## Roda `passos` passos e devolve, na ordem dos ids, o passo em que cada flecha foi lançada (o
## primeiro passo em que ela aparece em voo; nenhuma chega no passo em que sai).
func _passos_de_lancamento(passos: int) -> Array[int]:
	var vistos: Dictionary = {}
	var lancamentos: Array[int] = []
	for _i in passos:
		var passo := partida.relogio.passo
		partida.avancar_passo()
		for projetil in partida.projeteis.em_voo:
			if not vistos.has(projetil.id):
				vistos[projetil.id] = true
				lancamentos.append(passo)
	return lancamentos


func test_sem_alvo_nenhuma_flecha() -> void:
	partida.construir_torre(1)
	# Em s = 0, (0,-25): a √(10² + 15²) = 18 da torre.
	_na_rota_0(0.0)
	for _i in 100:
		partida.avancar_passo()
		assert_eq(partida.projeteis.em_voo.size(), 0)
	assert_eq(partida.torres.no_ponto(1).alvo, 0)


func test_lanca_no_passo_em_que_trava_a_segunda_3_passos_depois_e_o_disparo_seguinte_20_depois() -> void:
	partida.construir_torre(1)
	# Andando desde s = 0, entra no raio no passo 168 (conta em test_trava_da_torre.gd).
	partida.criar_inimigo(_ficha(1000000.0, 1.0), 0)
	assert_eq(_passos_de_lancamento(212), [168, 171, 188, 191, 208, 211] as Array[int])


func test_cada_flecha_tira_10_e_o_inimigo_morre_com_a_decima() -> void:
	partida.construir_torre(1)
	var inimigo := _na_rota_0(15.0)
	Ajuda.rodar(partida, 9)
	assert_eq(inimigo.vida, 100.0)
	Ajuda.rodar(partida, 1)
	assert_eq(inimigo.vida, 90.0, "1ª flecha no passo 9")
	Ajuda.rodar(partida, 3)
	assert_eq(inimigo.vida, 80.0, "2ª no passo 12")
	# A 10ª flecha (a 2ª do 5º disparo, lançada em 83) chega no passo 92.
	Ajuda.rodar(partida, 92 - 13)
	assert_eq(inimigo.vida, 10.0)
	assert_true(partida.inimigos.has(inimigo))
	var eventos: Array[Evento] = []
	Ajuda.rodar_recolhendo(partida, 1, eventos)
	assert_false(partida.inimigos.has(inimigo))
	var mortes := Ajuda.eventos_do_tipo(eventos, Evento.Tipo.INIMIGO_MORREU)
	assert_eq(mortes.size(), 1)
	assert_eq(mortes[0].passo, 92)
	assert_eq(partida.economia.ouro, 1000 - 300 + 8)
	assert_eq(partida.economia.comida, 1000 + 15)
	assert_eq(partida.registro.abates, 1)
	assert_eq(partida.registro.abates_por_fonte, [0, 0, 0, 1] as Array[int])
	assert_eq(partida.registro.dano_por_fonte, [0.0, 0.0, 0.0, 100.0] as Array[float])
	assert_eq(partida.registro.valor_de("abates por fonte"), "0, 0, 0, 1")


func test_flechas_no_ar_quando_o_alvo_morre_somem_sem_ferir_outro() -> void:
	partida.construir_torre(1)
	# O alvo tem 10 de vida e morre com a 1ª flecha, no passo 9; a 2ª (lançada em 3) está no ar. O
	# outro, em s = 13, (0,-12), também está no raio desde o passo 0, mas entrou depois (id maior).
	# Mudou em 18/12/2026, pedido de John (a torre de flechas caça o de mais vida máxima): antes o alvo
	# nascia com 10 de vida e a torre, agora, iria no outro (100); depois nasce igual ao outro (100 de vida
	# máxima) e fica com 10 de vida, para a trava continuar nele. O resto não muda.
	var alvo := _na_rota_0(15.0)
	alvo.vida = 10.0
	var outro := _na_rota_0(13.0)
	Ajuda.rodar(partida, 10)
	assert_false(partida.inimigos.has(alvo))
	assert_eq(partida.projeteis.em_voo.size(), 1)
	assert_eq(partida.projeteis.em_voo[0].alvo, alvo.id)
	Ajuda.rodar(partida, 1)
	assert_eq(partida.projeteis.em_voo.size(), 0, "sumiu no passo 10")
	assert_eq(partida.torres.no_ponto(1).alvo, outro.id)
	# O disparo seguinte só sai no passo 20; a flecha dele está a √104 = 10,2 u e chega no 30.
	Ajuda.rodar(partida, 30 - 11)
	assert_eq(outro.vida, 100.0)
	assert_eq(partida.registro.abates, 1)
	assert_eq(partida.registro.abates_por_fonte, [0, 0, 0, 1] as Array[int])
	assert_eq(partida.registro.dano_por_fonte, [0.0, 0.0, 0.0, 10.0] as Array[float])
	Ajuda.rodar(partida, 1)
	assert_eq(outro.vida, 90.0)


func test_flecha_no_ar_quando_o_alvo_chega_ao_castelo_some_e_a_seguinte_e_perdida() -> void:
	# Mudou na N12 (#83): o inimigo chega ao portão (s = 25), a 14,1 u da torre do ponto 1, fora do
	# raio de 12; o teste dá à torre o raio de 20 para a flecha ainda estar no ar na chegada.
	var fase := Fabrica.fase_de_teste()
	fase.torre.niveis[0].raio = 20.0
	partida = Partida.new(fase)
	partida.construir_torre(1)
	# Em s = 24,9, (0;-0,1), a √(10² + 9,9²) = 14,07 da torre. Anda 0,05 por passo e chega ao
	# portão (s = 25) no movimento do passo 1, quando a 1ª flecha (lançada em 0) ainda está no ar.
	var inimigo := _na_rota_0(24.9, _ficha(100.0, 1.0))
	Ajuda.rodar(partida, 2)
	assert_false(partida.inimigos.has(inimigo))
	assert_eq(partida.registro.chegadas_por_rota[0], 1)
	assert_eq(partida.projeteis.em_voo.size(), 1)
	Ajuda.rodar(partida, 1)
	assert_eq(partida.projeteis.em_voo.size(), 0, "sumiu no passo 2")
	# A 2ª flecha do disparo sairia no passo 3, mas a torre está sem alvo: ela é perdida.
	Ajuda.rodar(partida, 20)
	assert_eq(partida.projeteis.em_voo.size(), 0)
	assert_eq(partida.registro.dano_por_fonte[Fonte.Tipo.TORRE], 0.0)


func test_segunda_evolucao_lanca_tres_flechas_com_3_passos_entre_elas() -> void:
	partida.construir_torre(1)
	partida.evoluir_torre(1)
	partida.evoluir_torre(1)
	_na_rota_0(15.0, _ficha(1000000.0))
	assert_eq(_passos_de_lancamento(45), [0, 3, 6, 20, 23, 26, 40, 43] as Array[int])


func test_pausa_zero_entre_flechas_e_uma_flecha_por_passo() -> void:
	# O passo é a menor unidade de tempo: com pausa 0 as flechas do disparo saem uma por passo. Na
	# 2ª evolução (3 flechas): 0, 1, 2; o disparo seguinte, 20 passos depois: 20, 21, 22.
	var fase := Fabrica.fase_de_teste()
	fase.torre.pausa_entre_flechas = 0.0
	partida = Partida.new(fase)
	partida.construir_torre(1)
	partida.evoluir_torre(1)
	partida.evoluir_torre(1)
	_na_rota_0(15.0, _ficha(1000000.0))
	assert_eq(_passos_de_lancamento(25), [0, 1, 2, 20, 21, 22] as Array[int])


func test_flecha_lancada_antes_da_evolucao_chega_com_o_ataque_antigo() -> void:
	partida.construir_torre(1)
	var inimigo := _na_rota_0(15.0)
	Ajuda.rodar(partida, 1)
	assert_eq(partida.evoluir_torre(1), Recusa.NENHUMA)
	# A 1ª flecha saiu no passo 0 com ataque 10 e chega em 9; a 2ª sai em 3, já com 15, e chega em 12.
	Ajuda.rodar(partida, 9)
	assert_eq(inimigo.vida, 90.0)
	Ajuda.rodar(partida, 3)
	assert_eq(inimigo.vida, 75.0)


func test_defesa_100_leva_5_por_flecha() -> void:
	partida.construir_torre(1)
	# GDD §11.6: 10 × 100 ÷ (100 + 100) = 5.
	var inimigo := _na_rota_0(15.0, _ficha(100.0, 0.0, 100.0))
	Ajuda.rodar(partida, 13)
	assert_eq(inimigo.vida, 90.0)


func test_flecha_continua_no_alvo_antigo_depois_da_troca() -> void:
	# Como em test_trava_da_torre.gd: com raio 10,5 o que anda sai do raio no passo 24 e a torre
	# passa ao mais próximo. As flechas lançadas nele em 20 e 23 seguem e o acertam fora do raio;
	# o novo alvo só leva flechas a partir do disparo do passo 40.
	var fase := Fabrica.fase_de_teste()
	fase.torre.niveis[0].raio = 10.5
	partida = Partida.new(fase)
	partida.construir_torre(1)
	var andando := _na_rota_0(17.03, _ficha(1000.0, 1.0))
	_na_rota_0(17.5, _ficha(1000.0))
	var novo := _na_rota_0(13.0, _ficha(1000.0))
	Ajuda.rodar(partida, 25)
	assert_eq(partida.torres.no_ponto(1).alvo, novo.id)
	assert_eq(partida.projeteis.em_voo.size(), 2)
	for projetil in partida.projeteis.em_voo:
		assert_eq(projetil.alvo, andando.id)
	Ajuda.rodar(partida, 40 - 25)
	assert_eq(partida.projeteis.em_voo.size(), 0)
	assert_eq(andando.vida, 960.0, "as quatro flechas lançadas nele")
	assert_eq(novo.vida, 1000.0)


## Tropa de 2 infantarias parada em s = 13, unidades em (±0,5;-12), e o inimigo da `Fabrica` (ataque
## 10, defesa 0) já em s = 10, (0,-15): a 3 u a pé do ponto de defesa, é bloqueado no passo 0 e
## não anda mais. Corpo a corpo: as duas unidades (a bloqueadora e a ajudante, desde a N9a) andam
## √9,25 − 1 = 2,041 u a 0,05 por passo, 41 passos (0 a 40), e batem 10 cada uma no contato, passo
## 40, e depois em 60, 80… (20 por passo de golpe). Torre: o inimigo está a √125 =
## 11,18 u; antes do voo de T + k faltam 11,18 − k, então a flecha chega em T + 11. Flechas em 0, 3,
## 20, 23, 40, 43, 60, 63: chegadas de 10 em 11, 14, 31, 34, 51, 54, 71, 74.
func _torre_e_tropa(vida: float) -> Inimigo:
	partida.construir_torre(1)
	Fabrica.tropa_parada_na_rota_0(partida, 13.0)
	var ficha := Fabrica.inimigo()
	ficha.vida = vida
	var inimigo := partida.criar_inimigo(ficha, 0)
	inimigo.s = 10.0
	return inimigo


func test_torre_e_tropa_no_mesmo_inimigo_a_flecha_da_o_ultimo_dano() -> void:
	# Mudou na N9a (a ajudante também bate): vida 120: 110 (11), 100 (14), 90 (31), 80 (34), 60
	# (dois golpes, 40), 50 (51), 40 (54), 20 (dois golpes, 60), 10 (71) e 0 com a flecha do passo
	# 74: o abate é da torre. Corpo a corpo tirou 4 × 10; a torre, 8 × 10.
	var inimigo := _torre_e_tropa(120.0)
	Ajuda.rodar(partida, 74)
	assert_eq(inimigo.vida, 10.0)
	assert_ne(inimigo.bloqueador, 0)
	Ajuda.rodar(partida, 1)
	assert_false(partida.inimigos.has(inimigo))
	assert_eq(inimigo.fonte_do_ultimo_dano, Fonte.Tipo.TORRE)
	assert_eq(partida.registro.abates, 1)
	assert_eq(partida.registro.abates_por_fonte, [0, 0, 0, 1] as Array[int])
	assert_eq(partida.registro.dano_por_fonte, [40.0, 0.0, 0.0, 80.0] as Array[float])


func test_torre_e_tropa_no_mesmo_inimigo_o_golpe_da_o_ultimo_dano() -> void:
	# Mudou na N9a (a ajudante também bate): vida 100: 90 (11), 80 (14), 70 (31), 60 (34), 40 (dois
	# golpes, 40), 30 (51), 20 (54) e 0 com os dois golpes do passo 60: o abate é da infantaria,
	# a fonte do último golpe na ordem do acúmulo. Corpo a corpo tirou 4 × 10; a torre, 6 × 10.
	var inimigo := _torre_e_tropa(100.0)
	Ajuda.rodar(partida, 60)
	assert_eq(inimigo.vida, 20.0)
	Ajuda.rodar(partida, 1)
	assert_false(partida.inimigos.has(inimigo))
	assert_eq(inimigo.fonte_do_ultimo_dano, Fonte.Tipo.INFANTARIA)
	assert_eq(partida.registro.abates, 1)
	assert_eq(partida.registro.abates_por_fonte, [1, 0, 0, 0] as Array[int])
	assert_eq(partida.registro.dano_por_fonte, [40.0, 0.0, 0.0, 60.0] as Array[float])


func test_duas_torres_no_mesmo_inimigo_matam_mais_cedo_e_o_abate_conta_uma_vez() -> void:
	partida.construir_torre(0)
	partida.construir_torre(1)
	# As duas a 10 u, (-10,-10) e (10,-10): 20 de dano em 9, 12, 29, 32 e 49. Com uma torre ele
	# morre no passo 92; com duas, no 49.
	var inimigo := _na_rota_0(15.0)
	Ajuda.rodar(partida, 10)
	assert_eq(inimigo.vida, 80.0, "as duas flechas do passo 9 entram juntas")
	Ajuda.rodar(partida, 49 - 10)
	assert_eq(inimigo.vida, 20.0)
	Ajuda.rodar(partida, 1)
	assert_false(partida.inimigos.has(inimigo))
	assert_eq(partida.registro.abates, 1)
	assert_eq(partida.registro.abates_por_fonte, [0, 0, 0, 1] as Array[int])
	assert_eq(partida.registro.dano_por_fonte, [0.0, 0.0, 0.0, 100.0] as Array[float])
	assert_eq(partida.economia.ouro, 1000 - 600 + 8)
