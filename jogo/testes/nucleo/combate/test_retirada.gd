extends GutTest
# A retirada sempre funciona (GDD §11.5): "O inimigo solto ignora a tropa que está recuando e segue
# para o castelo, a não ser que outra unidade entre no raio dele." A ordem de mover põe em
# `recuando_de` os inimigos que tinham vínculo com a tropa (os que alguma unidade dela bloqueava ou
# ajudava a bater, os que tinham unidade dela como presa, os arqueiros inimigos com unidade dela ao
# alcance e os inimigos em que os arqueiros dela atiravam), e a tropa e eles se ignoram até ela
# chegar ao ponto de defesa novo. O arqueiro inimigo também para de atirar nela (decisão #66, opção
# A), e ela não é atacada por eles (#129, opção A). Sem lentidão, ataque de oportunidade, custo ou
# recarga na retirada; flechas já lançadas seguem o voo (GDD §11.7).
#
# Contas usadas abaixo. Rota 0 reta de (0,-25) a (0,-5), o ponto em s é (0; −25 + s), depois a
# travessia até o portão (0,0): o inimigo chega ao portão em s = 25. Infantaria e inimigo de teste:
# vida 100, ataque 10, intervalo 1 s (20 passos), raio 3, contato 1 u; 0,05 u por passo (o
# "rápido" desta folha, velocidade 2, anda 0,1). Tropa de 2 infantarias parada em rota 0, s = 10:
# ponto (0,-15), unidades em (0,5;-15) (a 1ª) e (-0,5;-15). A tropa anda 0,05 u por passo, e a
# fase de teste tem fator de reagrupamento 1: quem ficou atrás do bloco não o alcança enquanto ele
# anda.
#
# Inimigo posto em s = 7, (0,-18): na decisão da chamada 1 ele está a 3 u a pé do ponto e é
# bloqueado pela 1ª (empate de distância, √9,25 ≈ 3,041, menor id); a 2ª o ajuda. As duas andam
# 2,041 u até o contato, 41 passos: contato e primeiros golpes na chamada 41 (ele fica com 80 e a
# 1ª com 90). Uma ordem dada depois da chamada N: a tropa anda a partir da N + 1, e quem foi solto
# também; ao fim da chamada N + j o rápido está em s = 7 + 0,1 × j.

const Fabrica := preload("res://testes/apoio/fabrica.gd")
const Ajuda := preload("res://testes/apoio/ajuda.gd")

var partida: Partida


func before_each() -> void:
	partida = Partida.new(Fabrica.fase_de_teste())


func _ate_a_chamada(chamada: int) -> void:
	Ajuda.rodar(partida, chamada - partida.relogio.passo)


func _rapido_em(s: float, vida: float = 100.0) -> Inimigo:
	var ficha := Fabrica.inimigo(2.0)
	ficha.vida = vida
	var inimigo := partida.criar_inimigo(ficha, 0)
	inimigo.s = s
	return inimigo


func _parado_em(s: float, ficha: FichaUnidade = null) -> Inimigo:
	var inimigo := partida.criar_inimigo(ficha if ficha != null else Fabrica.inimigo(0.0), 0)
	inimigo.s = s
	return inimigo


## O arqueiro inimigo de test_arqueiro_inimigo.gd: raio 7, intervalo 1,2 s (24 passos), flecha de
## 1 u por passo.
func _ficha_do_arqueiro_inimigo(velocidade: float = 1.0) -> FichaUnidade:
	var ficha := Fabrica.inimigo(velocidade)
	ficha.id = &"arqueiro_inimigo_de_teste"
	ficha.linha = FichaUnidade.Linha.ARQUEIRO
	ficha.a_distancia = true
	ficha.bloqueio = 0
	ficha.raio = 7.0
	ficha.intervalo = 1.2
	ficha.velocidade_do_projetil = 20.0
	return ficha


func _arqueiros(raio: float = 3.0) -> Array[FichaUnidade]:
	var ficha := Fabrica.arqueiro()
	ficha.raio = raio
	return Fabrica.lista([ficha, ficha])


func _vidas(tropa: Tropa) -> Array[float]:
	var vidas: Array[float] = []
	for unidade in tropa.unidades:
		vidas.append(unidade.vida)
	return vidas


func _ids(inimigos: Array) -> Array[int]:
	var ids: Array[int] = []
	for inimigo: Inimigo in inimigos:
		ids.append(inimigo.id)
	return ids


# --- Quem entra em `recuando_de` ---


func test_a_ordem_poe_em_recuando_de_quem_ela_bloqueava() -> void:
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0)
	var inimigo := _rapido_em(7.0)
	# Em s = 0,1 ao fim da chamada 1, a 9,9 u: sem vínculo.
	_rapido_em(0.0)
	_ate_a_chamada(1)
	assert_eq(inimigo.bloqueador, tropa.unidades[0].id)
	assert_eq(tropa.recuando_de, [] as Array[int], "parada, sem ordem, a lista é vazia")
	assert_eq(partida.mover_tropa(tropa.id, Vector2(0, -9)), Recusa.NENHUMA)
	assert_eq(tropa.recuando_de, _ids([inimigo]), "o de longe não tinha vínculo com ela")
	assert_eq(inimigo.bloqueador, 0)


func test_a_ordem_poe_em_recuando_de_quem_ela_so_ajudava_a_bater() -> void:
	# A outra tropa, de 1 infantaria, parada em s = 7, em cima do inimigo: ela o bloqueia (a 0 u) e
	# a tropa de s = 10, a 3 u a pé, o ajuda.
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0)
	var outra := Fabrica.tropa_parada_na_rota_0(partida, 7.0, [Fabrica.infantaria()])
	var inimigo := _parado_em(7.0)
	_ate_a_chamada(1)
	assert_eq(inimigo.bloqueador, outra.unidades[0].id)
	assert_eq(tropa.unidades[0].alvo, inimigo.id, "ajudante")
	partida.mover_tropa(tropa.id, Vector2(0, -9))
	assert_eq(tropa.recuando_de, _ids([inimigo]))
	assert_eq(inimigo.bloqueador, outra.unidades[0].id, "a outra tropa continua a bloqueá-lo")
	assert_eq(outra.recuando_de, [] as Array[int])


func test_a_ordem_poe_em_recuando_de_quem_tinha_unidade_dela_como_presa_e_ele_a_esquece() -> void:
	# Arqueiros (bloqueio 0) em s = 10; o inimigo em s = 7,5, (0,-17,5), a √(0,25 + 6,25) ≈ 2,55 u
	# deles: na chamada 1 toma o 1º como presa.
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0, _arqueiros())
	var inimigo := _rapido_em(7.5, 1000.0)
	_ate_a_chamada(1)
	assert_eq(inimigo.presa, tropa.unidades[0].id)
	partida.mover_tropa(tropa.id, Vector2(0, -6))
	assert_eq(tropa.recuando_de, _ids([inimigo]))
	assert_eq(inimigo.presa, 0, "a ordem já o solta")


func test_a_ordem_poe_em_recuando_de_o_arqueiro_inimigo_que_tinha_unidade_dela_ao_alcance() -> void:
	# Parados: o de s = 4, (0,-21), a √(0,25 + 36) ≈ 6,02 u das unidades, alcança (raio 7); o de
	# s = 0, a √(0,25 + 100) ≈ 10,01 u, não.
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0)
	var perto := _parado_em(4.0, _ficha_do_arqueiro_inimigo(0.0))
	_parado_em(0.0, _ficha_do_arqueiro_inimigo(0.0))
	partida.mover_tropa(tropa.id, Vector2(0, -9))
	assert_eq(tropa.recuando_de, _ids([perto]))


func test_a_ordem_poe_em_recuando_de_o_inimigo_em_que_os_arqueiros_dela_atiravam() -> void:
	# Arqueiros de raio 7 em s = 10. Parados em s = 5 (a 5 u do ponto) e s = 4 (a 6 u): os dois
	# ao alcance, e os arqueiros atiram no mais avançado, o de s = 5, já na chamada 1. O de s = 4
	# não levou flecha: não tinha vínculo.
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0, _arqueiros(7.0))
	var alvo := _parado_em(5.0)
	_parado_em(4.0)
	_ate_a_chamada(1)
	assert_eq(partida.projeteis.em_voo.size(), 2)
	partida.mover_tropa(tropa.id, Vector2(0, -6))
	assert_eq(tropa.recuando_de, _ids([alvo]))


# --- Os soltos e a tropa se ignoram até ela chegar ---


func test_o_inimigo_solto_passa_pela_tropa_que_recua_e_ninguem_bate_ate_ela_chegar() -> void:
	# Ordem depois da chamada 50 para s = 16, (0,-9), 6 u adiante, na direção do castelo: a tropa
	# anda de 51 a 170 (120 passos de 0,05) e chega na 170, na mesma velocidade de sempre (sem
	# lentidão). O rápido, solto em s = 7, está ao fim da 50 + j em s = 7 + 0,1j e a tropa em
	# 10 + 0,05j: ele a alcança na 110 (s = 13) e passa à frente. Ninguém bate, ninguém prende,
	# ninguém toma presa, e a ordem não custa nada.
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0)
	var inimigo := _rapido_em(7.0)
	_ate_a_chamada(50)
	assert_eq(inimigo.vida, 80.0)
	assert_eq(_vidas(tropa), [90.0, 100.0] as Array[float])
	var comida := partida.economia.comida
	partida.mover_tropa(tropa.id, Vector2(0, -9))
	assert_eq(partida.economia.comida, comida, "sem custo")
	for n in range(51, 171):
		_ate_a_chamada(n)
		assert_eq(inimigo.bloqueador, 0, "chamada %d" % n)
		assert_eq(inimigo.presa, 0, "chamada %d" % n)
		assert_false(inimigo.fora_da_rota, "chamada %d" % n)
		assert_almost_eq(inimigo.s, 7.0 + 0.1 * (n - 50), 0.0001, "segue a rota (chamada %d)" % n)
		for unidade in tropa.unidades:
			assert_eq(unidade.alvo, 0, "chamada %d" % n)
		if n == 120:
			assert_gt(inimigo.s, tropa.posicao.s, "na 120 ele já passou por ela")
		if n < 170:
			assert_eq(tropa.recuando_de, _ids([inimigo]), "chamada %d" % n)
			assert_almost_eq(tropa.posicao.s, 10.0 + 0.05 * (n - 50), 0.0001, "a tropa anda sem lentidão")
	assert_true(partida.tropas.esta_no_ponto(tropa), "chega na 170")
	assert_eq(tropa.recuando_de, [] as Array[int])
	assert_eq(inimigo.vida, 80.0, "ninguém bateu nele")
	assert_eq(_vidas(tropa), [90.0, 100.0] as Array[float], "nem nela: sem ataque de oportunidade")


func test_chegando_com_o_solto_ao_alcance_ela_esquece_a_lista_e_o_bloqueia_no_passo_seguinte() -> void:
	# Ordem depois da 50 para s = 15, (0,-10): 5 u, chega na 150. O rápido está em s = 17 ao fim
	# da 150, a 2 u a pé do ponto novo: na decisão da 151 ela o bloqueia.
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0)
	var inimigo := _rapido_em(7.0)
	_ate_a_chamada(50)
	partida.mover_tropa(tropa.id, Vector2(0, -10))
	_ate_a_chamada(149)
	assert_eq(tropa.recuando_de, _ids([inimigo]))
	assert_false(partida.tropas.esta_no_ponto(tropa))
	_ate_a_chamada(150)
	assert_true(partida.tropas.esta_no_ponto(tropa))
	assert_eq(tropa.recuando_de, [] as Array[int], "chegou: esquece de quem recuava")
	assert_eq(inimigo.bloqueador, 0)
	assert_almost_eq(inimigo.s, 17.0, 0.0001)
	_ate_a_chamada(151)
	var ids_da_tropa: Array[int] = []
	for unidade in tropa.unidades:
		ids_da_tropa.append(unidade.id)
	assert_true(ids_da_tropa.has(inimigo.bloqueador), "bloqueado de novo na 151")
	assert_almost_eq(inimigo.s, 17.0, 0.0001)


func test_outra_tropa_bloqueia_o_solto_e_a_que_recua_passa_sem_ajudar() -> void:
	# A primeira (s = 10) bloqueia o rápido na chamada 1 e é mandada para s = 18, (0,-7). A segunda,
	# em s = 15, o alcança com s ≥ 12: a decisão da chamada n o vê em s = 7 + 0,1 × (n − 2), s = 12
	# na 52, quando ela o bloqueia. A primeira, nessa hora em s = 12,5, a 0,5 u dele, não ajuda.
	var primeira := Fabrica.tropa_parada_na_rota_0(partida, 10.0)
	var segunda := Fabrica.tropa_parada_na_rota_0(partida, 15.0)
	var inimigo := _rapido_em(7.0)
	_ate_a_chamada(1)
	partida.mover_tropa(primeira.id, Vector2(0, -7))
	_ate_a_chamada(51)
	assert_eq(inimigo.bloqueador, 0)
	_ate_a_chamada(52)
	assert_eq(inimigo.bloqueador, segunda.unidades[0].id, "a outra tropa o bloqueia na 52")
	for n in range(52, 120):
		_ate_a_chamada(n)
		for unidade in primeira.unidades:
			assert_eq(unidade.alvo, 0, "a que recua não ajuda (chamada %d)" % n)
	assert_almost_eq(primeira.posicao.s, 10.0 + 0.05 * 118, 0.0001, "e segue andando")


func test_o_arqueiro_inimigo_para_de_atirar_na_tropa_que_recua_e_volta_quando_ela_chega() -> void:
	# A cena de test_arqueiro_inimigo.gd: ele para em s = 3,05 e atira na 62 na 1ª unidade, a
	# 6,968 u. Ordem depois da 64, com a flecha no ar, para s = 14, (0,-11): a tropa anda de 65 a
	# 144. A flecha segue o voo (GDD §11.7): ao fim da 64 faltam 3,968 u, e a unidade se afasta
	# 0,05 por passo: faltam 3,02, 2,07 e 1,12 depois das 65, 66 e 67, e 1,17 > 1 antes do voo da
	# 68: ela chega na 69. Ele não mira mais ninguém dela (#66): anda desde a 65, ao fim da 64 + j em
	# s = 3,05 + 0,05j, sempre a 6,968 u da unidade (os dois andam 0,05), dentro do raio 7. Na 144
	# ela chega em s = 14, ele está em s = 7,05: a 6,968 u. Na 145 ele para e atira de novo (a
	# espera acabou na 86); a flecha, com o alvo parado, chega na 151.
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0)
	var alvo := tropa.unidades[0]
	var arqueiro := partida.criar_inimigo(_ficha_do_arqueiro_inimigo(), 0)
	_ate_a_chamada(64)
	assert_almost_eq(arqueiro.s, 3.05, 0.0001)
	assert_eq(partida.projeteis.em_voo.size(), 1)
	partida.mover_tropa(tropa.id, Vector2(0, -11))
	assert_eq(tropa.recuando_de, _ids([arqueiro]))
	_ate_a_chamada(68)
	assert_eq(alvo.vida, 100.0)
	_ate_a_chamada(69)
	assert_eq(alvo.vida, 90.0, "a flecha lançada antes da ordem chega na 69")
	for n in range(70, 145):
		_ate_a_chamada(n)
		assert_eq(partida.projeteis.em_voo.size(), 0, "não atira em quem recua (chamada %d)" % n)
		assert_almost_eq(arqueiro.s, 3.05 + 0.05 * (n - 64), 0.0001, "segue a rota (chamada %d)" % n)
		assert_lt(alvo.pos.distance_to(partida.mapa.ponto_do(arqueiro)), 7.0, "mesmo com ela ao alcance (chamada %d)" % n)
	assert_true(partida.tropas.esta_no_ponto(tropa))
	assert_eq(_vidas(tropa), [90.0, 100.0] as Array[float])
	_ate_a_chamada(145)
	assert_almost_eq(arqueiro.s, 7.05, 0.0001, "parou na 145")
	assert_eq(partida.projeteis.em_voo.size(), 1, "e atira de novo")
	_ate_a_chamada(150)
	assert_eq(alvo.vida, 90.0)
	_ate_a_chamada(151)
	assert_eq(alvo.vida, 80.0)


func test_quem_tinha_presa_na_tropa_volta_a_rota_passa_por_ela_sem_perseguir_e_sai_da_lista_no_portao() -> void:
	# A cena da presa acima: o rápido (vida 1000) toma o 1º arqueiro como presa na chamada 1 e anda
	# 0,1 u rumo a ele; os dois arqueiros atiram nele. Ordem depois da 1 para s = 19, (0,-6): a
	# tropa anda de 2 a 181. Na 2 ele fica sem presa e volta os 0,1 u ao caminho: de volta na 2. Ao
	# fim da 2 + j ele está em s = 7,5 + 0,1j; passa pelos arqueiros (s = 10 + 0,05 × (j + 1)) na
	# 57 e chega ao portão (s = 25) na 177: sai da lista.
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0, _arqueiros())
	var inimigo := _rapido_em(7.5, 1000.0)
	_ate_a_chamada(1)
	assert_eq(inimigo.presa, tropa.unidades[0].id)
	partida.mover_tropa(tropa.id, Vector2(0, -6))
	_ate_a_chamada(2)
	assert_eq(inimigo.presa, 0)
	assert_false(inimigo.fora_da_rota, "de volta ao caminho na 2")
	var vida_depois_das_flechas := 0.0
	for n in range(3, 177):
		_ate_a_chamada(n)
		assert_eq(inimigo.presa, 0, "não persegue de novo (chamada %d)" % n)
		assert_false(inimigo.fora_da_rota, "chamada %d" % n)
		assert_almost_eq(inimigo.s, 7.5 + 0.1 * (n - 2), 0.0001, "chamada %d" % n)
		assert_eq(tropa.recuando_de, _ids([inimigo]), "chamada %d" % n)
		if n == 10:
			vida_depois_das_flechas = inimigo.vida
	assert_eq(inimigo.vida, vida_depois_das_flechas, "os arqueiros dela não atiram nele")
	assert_eq(_vidas(tropa), [100.0, 100.0] as Array[float])
	_ate_a_chamada(177)
	assert_eq(partida.vidas, 19)
	assert_eq(tropa.recuando_de, [] as Array[int], "chegou ao castelo: sai da lista")
	assert_false(partida.tropas.esta_no_ponto(tropa), "a tropa ainda anda")


# --- A lista cresce e encolhe ---


func test_duas_ordens_seguidas_a_lista_tem_os_soltos_das_duas() -> void:
	# O rápido é bloqueado na chamada 1 e solto pela 1ª ordem, para s = 19, (0,-6). Um arqueiro
	# inimigo parado no fim da rota, s = 20, (0,-5), alcança as unidades quando a tropa passa de
	# s ≈ 13 (na chamada 61) e atira nelas (não tinha vínculo); na 100 ela está em s = 14,95, a
	# 5,07 u dele. A 2ª ordem, para s = 16, o solta também: a lista fica com os dois, sem perder o
	# primeiro.
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0)
	var rapido := _rapido_em(7.0)
	_ate_a_chamada(1)
	partida.mover_tropa(tropa.id, Vector2(0, -6))
	assert_eq(tropa.recuando_de, _ids([rapido]))
	var arqueiro := _parado_em(20.0, _ficha_do_arqueiro_inimigo(0.0))
	_ate_a_chamada(100)
	assert_lt(tropa.unidades[0].vida, 100.0, "ele atira na tropa que recua de outro")
	partida.mover_tropa(tropa.id, Vector2(0, -9))
	assert_eq(tropa.recuando_de, _ids([rapido, arqueiro]))
	partida.mover_tropa(tropa.id, Vector2(0, -9))
	assert_eq(tropa.recuando_de, _ids([rapido, arqueiro]), "sem repetir")


func test_o_inimigo_da_lista_que_morre_sai_dela() -> void:
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0)
	var inimigo := _rapido_em(7.0)
	_ate_a_chamada(1)
	partida.mover_tropa(tropa.id, Vector2(0, -6))
	_ate_a_chamada(10)
	assert_eq(tropa.recuando_de, _ids([inimigo]))
	inimigo.vida = 0.0
	_ate_a_chamada(11)
	assert_false(partida.inimigos.has(inimigo))
	assert_eq(tropa.recuando_de, [] as Array[int])


# --- Sem retirada gratuita ---


func test_ordens_repetidas_para_longe_nao_prendem_nem_dao_golpe() -> void:
	# O inimigo comum (0,05 por passo) em s = 7, bloqueado na 1, golpes na 41. De 50 a 99, uma
	# ordem antes de cada chamada para s = 16: ele anda 0,05 por passo, ninguém bate.
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0)
	var inimigo := _parado_em(7.0, Fabrica.inimigo())
	_ate_a_chamada(49)
	for n in range(50, 100):
		partida.mover_tropa(tropa.id, Vector2(0, -9))
		_ate_a_chamada(n)
		assert_almost_eq(inimigo.s, 7.0 + 0.05 * (n - 49), 0.0001, "chamada %d" % n)
	assert_eq(inimigo.vida, 80.0)
	assert_eq(_vidas(tropa), [90.0, 100.0] as Array[float])
	assert_eq(tropa.recuando_de, _ids([inimigo]))


func test_ordens_repetidas_para_o_proprio_ponto_mantem_a_luta_no_mesmo_ritmo() -> void:
	# A tropa já está no ponto: cada ordem a faz "chegar" na hora, a lista esvazia e o bloqueio é
	# decidido de novo no passo seguinte. A espera continua: golpes na 41, 61 e 81, os dois lados,
	# como sem ordem nenhuma (ele com 40 na 81, a 1ª com 70), e ele não anda.
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0)
	var inimigo := _parado_em(7.0, Fabrica.inimigo())
	for n in range(1, 82):
		partida.mover_tropa(tropa.id, Vector2(0, -15))
		assert_eq(tropa.recuando_de, [] as Array[int])
		_ate_a_chamada(n)
		assert_almost_eq(inimigo.s, 7.0, 0.0001, "chamada %d" % n)
	assert_eq(inimigo.vida, 40.0)
	assert_eq(_vidas(tropa), [70.0, 100.0] as Array[float])
