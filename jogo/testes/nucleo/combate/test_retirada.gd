extends GutTest
# A retirada sempre funciona (GDD §11.5): "O inimigo solto ignora a tropa que está recuando e segue
# para o castelo, a não ser que outra unidade entre no raio dele." A ordem de mover põe em
# `recuando_de` os inimigos que tinham vínculo com a tropa (os que alguma unidade dela bloqueava ou
# ajudava a bater, os que tinham unidade dela como presa, os arqueiros inimigos com unidade dela ao
# alcance e, decisão do controlador depois da 1ª entrega [C], todos os que estavam ao alcance de
# alguma unidade viva dela, em linha reta para quem atira, a pé para o corpo a corpo, de onde a
# tropa está, e todos que tinham unidade dela no raio deles), e a tropa e eles se ignoram. Decisão
# do controlador depois da revisão [C]: chegar não apaga a lista. Enquanto a tropa anda, ninguém
# sai dela por distância; parada no ponto, cada um continua ignorado enquanto continua ao alcance
# (a mesma medida da ordem) e sai quando sai do alcance. Quem morre ou chega ao portão sai sempre. O arqueiro inimigo também para de atirar nela (decisão #66, opção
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


func _ids_das_unidades(tropa: Tropa) -> Array[int]:
	var ids: Array[int] = []
	for unidade in tropa.unidades:
		ids.append(unidade.id)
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


func test_a_ordem_poe_em_recuando_de_todo_inimigo_ao_alcance_dos_arqueiros_dela() -> void:
	# Mudou depois da 1ª entrega da N9c (decisão do controlador): antes entrava só o alvo do último
	# disparo. Arqueiros de raio 7 em s = 10. Parados em s = 5 (a 5 u do ponto), s = 4 (a 6 u) e
	# s = 2 (a 8 u): os arqueiros atiram no de s = 5 na chamada 1; o de s = 4 não levou flecha, mas
	# estava ao alcance e entra também; o de s = 2 não.
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0, _arqueiros(7.0))
	var alvo := _parado_em(5.0)
	var outro := _parado_em(4.0)
	_parado_em(2.0)
	_ate_a_chamada(1)
	assert_eq(partida.projeteis.em_voo.size(), 2)
	partida.mover_tropa(tropa.id, Vector2(0, -6))
	assert_eq(tropa.recuando_de, _ids([alvo, outro]))


func test_a_ordem_poe_em_recuando_de_todo_inimigo_ao_alcance_a_pe_do_corpo_a_corpo() -> void:
	# Infantarias (raio 3) em s = 10, as duas ocupadas: os mais avançados, postos em s = 13 e 12,9
	# (a 3 e 2,9 u a pé), são bloqueados primeiro. O 3º, de raio 1, posto em s = 7,5 (a 2,5 u a pé
	# e a √(0,25 + 6,25) ≈ 2,55 u das unidades), não é bloqueado (ninguém livre) nem as alcança: sem
	# vínculo nenhum, mas ao alcance da tropa. O 4º, em s = 6,5, a 3,5 u, fica de fora.
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0)
	var primeiro := _parado_em(13.0)
	var segundo := _parado_em(12.9)
	var curto := Fabrica.inimigo(0.0)
	curto.raio = 1.0
	var terceiro := _parado_em(7.5, curto)
	_parado_em(6.5, curto)
	_ate_a_chamada(1)
	assert_ne(primeiro.bloqueador, 0)
	assert_ne(segundo.bloqueador, 0)
	assert_eq(terceiro.bloqueador, 0)
	assert_eq(terceiro.presa, 0)
	partida.mover_tropa(tropa.id, Vector2(0, -24))
	assert_eq(tropa.recuando_de, _ids([primeiro, segundo, terceiro]))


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
		assert_eq(tropa.recuando_de, _ids([inimigo]), "chamada %d" % n)
		if n < 170:
			assert_almost_eq(tropa.posicao.s, 10.0 + 0.05 * (n - 50), 0.0001, "a tropa anda sem lentidão")
	# Mudou na revisão: chegar não apaga a lista; ele está em s = 19, a 3 u a pé: ao alcance.
	assert_true(partida.tropas.esta_no_ponto(tropa), "chega na 170")
	assert_eq(inimigo.vida, 80.0, "ninguém bateu nele")
	assert_eq(_vidas(tropa), [90.0, 100.0] as Array[float], "nem nela: sem ataque de oportunidade")


func test_chegando_com_o_solto_ao_alcance_ele_continua_ignorado_e_sai_da_lista_ao_sair_do_alcance() -> void:
	# Mudou na revisão da N9c (decisão do controlador [C]): antes ela esquecia a lista na chegada e
	# o bloqueava na 151. Ordem depois da 50 para s = 15, (0,-10): 5 u, chega na 150. O rápido está
	# em s = 17 ao fim da 150, a 2 u a pé do ponto novo: continua ignorado e segue. A decisão da
	# chamada n o vê em s = 7 + 0,1 × (n − 51): a 3 u na 161 (ainda na lista) e a 3,1 na 162, quando
	# sai da lista (ninguém dela o alcança: a pé 3,1; ele, de (0;-6,9), está a mais de 3 u das
	# unidades, que ficam em s ≤ 15).
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0)
	var inimigo := _rapido_em(7.0)
	_ate_a_chamada(50)
	partida.mover_tropa(tropa.id, Vector2(0, -10))
	_ate_a_chamada(149)
	assert_eq(tropa.recuando_de, _ids([inimigo]))
	assert_false(partida.tropas.esta_no_ponto(tropa), "ainda andando na 149")
	_ate_a_chamada(150)
	assert_true(partida.tropas.esta_no_ponto(tropa))
	assert_almost_eq(inimigo.s, 17.0, 0.0001)
	for n in range(151, 162):
		_ate_a_chamada(n)
		assert_eq(tropa.recuando_de, _ids([inimigo]), "ao alcance, continua na lista (chamada %d)" % n)
		assert_eq(inimigo.bloqueador, 0, "chamada %d" % n)
		assert_almost_eq(inimigo.s, 7.0 + 0.1 * (n - 50), 0.0001, "segue (chamada %d)" % n)
	_ate_a_chamada(162)
	assert_eq(tropa.recuando_de, [] as Array[int], "saiu do alcance na 162")
	_ate_a_chamada(200)
	assert_eq(inimigo.bloqueador, 0)
	assert_almost_eq(inimigo.s, 22.0, 0.0001)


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


func test_o_arqueiro_inimigo_para_de_atirar_na_tropa_que_recua_e_nao_volta_enquanto_ela_esta_no_raio_dele() -> void:
	# A cena de test_arqueiro_inimigo.gd: ele para em s = 3,05 e atira na 62 na 1ª unidade, a
	# 6,968 u. Ordem depois da 64, com a flecha no ar, para s = 14, (0,-11): a tropa anda de 65 a
	# 144. A flecha segue o voo (GDD §11.7): ao fim da 64 faltam 3,968 u, e a unidade se afasta
	# 0,05 por passo: faltam 3,02, 2,07 e 1,12 depois das 65, 66 e 67, e 1,17 > 1 antes do voo da
	# 68: ela chega na 69. Ele não mira mais ninguém dela (#66): anda desde a 65, ao fim da 64 + j em
	# s = 3,05 + 0,05j, sempre a 6,968 u da unidade (os dois andam 0,05), dentro do raio 7. Mudou na
	# revisão (decisão do controlador [C]): na chegada, na 144, ele continua na lista, porque ainda
	# tem unidade dela no raio dele; não para, passa por ela e segue. Na 500 está em s = 24,85, a
	# mais de 7 u: já saiu da lista. Nenhuma flecha nova.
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
	for n in range(70, 501):
		_ate_a_chamada(n)
		assert_eq(partida.projeteis.em_voo.size(), 0, "não atira (chamada %d)" % n)
		assert_almost_eq(arqueiro.s, 3.05 + 0.05 * (n - 64), 0.0001, "segue a rota (chamada %d)" % n)
		if n < 144:
			assert_lt(alvo.pos.distance_to(partida.mapa.ponto_do(arqueiro)), 7.0, "mesmo com ela ao alcance (chamada %d)" % n)
		if n == 144:
			assert_true(partida.tropas.esta_no_ponto(tropa))
			assert_eq(tropa.recuando_de, _ids([arqueiro]), "chegou com ele no raio: continua na lista")
	assert_eq(tropa.recuando_de, [] as Array[int])
	assert_eq(_vidas(tropa), [90.0, 100.0] as Array[float])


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


# --- A retirada da tropa de arqueiros (decisão do controlador depois da 1ª entrega) ---


func test_arqueiros_com_tres_ao_alcance_recuam_sem_atirar_e_chegam() -> void:
	# Arqueiros de raio 7 em s = 10; três inimigos andando, nascidos em s = 5, 4 e 3 (a 5, 6 e 7 u):
	# na chamada 1 os arqueiros atiram no de s = 5. Ordem depois da 1 para s = 1, (0,-24), rota
	# acima, de encontro a eles: 9 u, 180 passos (2 a 181). Os três estavam ao alcance: ela sai
	# andando na 2, não atira mais (a última flecha, a 5,05 u, chega na 6) e chega na 181. Eles
	# seguem a rota, 0,05 por passo, sem presa (ela passa por eles por volta da 2 + 20).
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0, _arqueiros(7.0))
	var tres: Array[Inimigo] = []
	for s in [5.0, 4.0, 3.0]:
		var inimigo := partida.criar_inimigo(Fabrica.inimigo(), 0)
		inimigo.s = s
		tres.append(inimigo)
	_ate_a_chamada(1)
	partida.mover_tropa(tropa.id, Vector2(0, -24))
	assert_eq(tropa.recuando_de, _ids(tres))
	_ate_a_chamada(2)
	assert_almost_eq(tropa.posicao.s, 9.95, 0.0001, "sai andando no passo seguinte")
	_ate_a_chamada(6)
	assert_eq(tres[0].vida, 80.0, "só as flechas da chamada 1")
	for n in range(7, 182):
		_ate_a_chamada(n)
		assert_eq(partida.projeteis.em_voo.size(), 0, "não atira em nenhum dos três (chamada %d)" % n)
		for k in 3:
			assert_almost_eq(tres[k].s, [5.0, 4.0, 3.0][k] + 0.05 * n, 0.0001, "segue a rota (chamada %d)" % n)
			assert_eq(tres[k].presa, 0, "chamada %d" % n)
		if n < 181:
			assert_false(partida.tropas.esta_no_ponto(tropa), "chamada %d" % n)
	assert_true(partida.tropas.esta_no_ponto(tropa), "chega na 181")
	assert_eq(tres[0].vida, 80.0)
	assert_eq(tres[1].vida, 100.0)
	assert_eq(tres[2].vida, 100.0)


func test_arqueiros_que_recuam_param_pelo_quarto_que_nao_estava_ao_alcance() -> void:
	# A cena acima com um 4º parado em s = 0, (0,-25), vida 30, a 10 u na hora da ordem: fora do
	# alcance, ele é "um inimigo no trajeto" (GDD §5.3). A decisão da chamada k ≥ 2 vê a tropa em
	# s = 10 − 0,05 × (k − 2), a essa distância dele em linha reta: 7 na 62. Ela para em s = 7 e os
	# dois atiram, de (±0,5;-18), a 7,018 u: chegam na 69 (vida 10); as da 82 chegam na 89 e o
	# matam. Na 90 ela segue: 6 u, 120 passos, chega na 209.
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0, _arqueiros(7.0))
	for s in [5.0, 4.0, 3.0]:
		var inimigo := partida.criar_inimigo(Fabrica.inimigo(), 0)
		inimigo.s = s
	var fraco := Fabrica.inimigo(0.0)
	fraco.vida = 30.0
	var quarto := _parado_em(0.0, fraco)
	_ate_a_chamada(1)
	partida.mover_tropa(tropa.id, Vector2(0, -24))
	assert_false(tropa.recuando_de.has(quarto.id))
	_ate_a_chamada(61)
	assert_eq(partida.projeteis.em_voo.size(), 0)
	_ate_a_chamada(62)
	assert_eq(partida.projeteis.em_voo.size(), 2, "atira no 4º na 62")
	for n in range(62, 90):
		_ate_a_chamada(n)
		assert_almost_eq(tropa.posicao.s, 7.0, 0.0001, "parada (chamada %d)" % n)
	assert_false(partida.inimigos.has(quarto), "morre na 89")
	_ate_a_chamada(90)
	assert_almost_eq(tropa.posicao.s, 6.95, 0.0001, "segue na 90")
	_ate_a_chamada(208)
	assert_false(partida.tropas.esta_no_ponto(tropa))
	_ate_a_chamada(209)
	assert_true(partida.tropas.esta_no_ponto(tropa))


func test_tropa_mista_em_combate_recua_sem_ficar_presa_aos_inimigos_do_raio_dos_arqueiros() -> void:
	# 2 infantarias e 2 arqueiros (raio 7) em s = 10: lugares em x = 1,5, 0,5, −0,5 e −1,5. O 1º,
	# posto em s = 7, (0,-18), é bloqueado na chamada 1 pela 2ª infantaria (a 3,04 u; a 1ª está a
	# 3,35) e a 1ª ajuda; os arqueiros atiram nele, o mais avançado. Dois parados em s = 5 e s = 4,
	# a 5 e 6 u do ponto, a mais de 3 u a pé: só os arqueiros os alcançam. Ordem depois da 1 para
	# s = 19, (0,-6): 9 u, 180 passos. Ela anda desde a 2, ninguém atira e chega na 181.
	var arqueiro := Fabrica.arqueiro()
	arqueiro.raio = 7.0
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0, [Fabrica.infantaria(), Fabrica.infantaria(), arqueiro, arqueiro])
	var bloqueado := _parado_em(7.0, Fabrica.inimigo())
	var a := _parado_em(5.0)
	var b := _parado_em(4.0)
	_ate_a_chamada(1)
	assert_eq(bloqueado.bloqueador, tropa.unidades[1].id)
	partida.mover_tropa(tropa.id, Vector2(0, -6))
	assert_eq(tropa.recuando_de, _ids([bloqueado, a, b]))
	# As flechas da chamada 1, ainda no ar, seguem o voo (GDD §11.7); nenhuma nova até a chegada.
	var no_ar: Dictionary = {}
	for projetil in partida.projeteis.em_voo:
		no_ar[projetil.id] = true
	_ate_a_chamada(2)
	assert_almost_eq(tropa.posicao.s, 10.05, 0.0001, "sai andando no passo seguinte")
	for n in range(2, 182):
		_ate_a_chamada(n)
		assert_false(tropa.lutando_no_caminho, "chamada %d" % n)
		for projetil in partida.projeteis.em_voo:
			assert_true(no_ar.has(projetil.id), "flecha nova na chamada %d" % n)
	assert_true(partida.tropas.esta_no_ponto(tropa), "chega na 181")


func test_chegando_os_que_ainda_estao_ao_alcance_continuam_ignorados_e_um_novo_e_alvo() -> void:
	# Mudou na revisão (decisão do controlador [C]): antes, chegando, ela atirava de novo nos da
	# lista na 42. Arqueiros de raio 7 em s = 10; parado em s = 6 (a 4 u), vida 1000. Os arqueiros
	# atiram nele na 1. Ordem depois da 1 para s = 12, (0,-13): 2 u, chega na 41; do ponto novo ele
	# está a 6 u: continua ignorado. Um novo, nascido em s = 0 depois da 41, é visto pela decisão da
	# chamada n em s = 0,05 × (n − 42): a 7 u do ponto (s = 5) na 142, quando os arqueiros atiram
	# nele (o da lista, mais avançado, é pulado).
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0, _arqueiros(7.0))
	var duro := Fabrica.inimigo(0.0)
	duro.vida = 1000.0
	var ignorado := _parado_em(6.0, duro)
	_ate_a_chamada(1)
	partida.mover_tropa(tropa.id, Vector2(0, -13))
	assert_eq(tropa.recuando_de, _ids([ignorado]))
	_ate_a_chamada(41)
	assert_true(partida.tropas.esta_no_ponto(tropa))
	var novo_ficha := Fabrica.inimigo()
	novo_ficha.vida = 1000.0
	var novo := partida.criar_inimigo(novo_ficha, 0)
	var lancamentos: Array = []
	var vistos: Dictionary = {}
	for projetil in partida.projeteis.em_voo:
		vistos[projetil.id] = true
	while partida.relogio.passo < 142:
		partida.avancar_passo()
		for projetil in partida.projeteis.em_voo:
			if not vistos.has(projetil.id):
				vistos[projetil.id] = true
				lancamentos.append([partida.relogio.passo, projetil.alvo])
	assert_eq(tropa.recuando_de, _ids([ignorado]), "ao alcance, continua na lista")
	assert_eq(lancamentos, [[142, novo.id], [142, novo.id]], "nenhuma flecha nele; o novo é alvo na 142")


func test_o_da_lista_que_saiu_do_alcance_e_volta_a_ele_por_outra_ordem_e_alvo_de_novo() -> void:
	# Parado em s = 6, vida 1000; arqueiros de raio 7 em s = 10 atiram nele na 1. Ordem depois da 1
	# para s = 19, (0,-6): 9 u, chega na 181 sem atirar. Na decisão da 182 ele está a 13 u: sai da
	# lista. Ordem depois da 182 de volta para s = 12, (0,-13): na hora ele está fora do alcance e
	# não entra. A decisão da chamada n vê a tropa em s = 19 − 0,05 × (n − 183): a 7 u dele na 303
	# (s = 13), quando ela para e atira nele.
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0, _arqueiros(7.0))
	var duro := Fabrica.inimigo(0.0)
	duro.vida = 1000.0
	var inimigo := _parado_em(6.0, duro)
	_ate_a_chamada(1)
	partida.mover_tropa(tropa.id, Vector2(0, -6))
	_ate_a_chamada(181)
	assert_true(partida.tropas.esta_no_ponto(tropa))
	assert_eq(tropa.recuando_de, _ids([inimigo]), "andando ninguém sai por distância")
	_ate_a_chamada(182)
	assert_eq(tropa.recuando_de, [] as Array[int], "parada, ele fora do alcance: sai")
	partida.mover_tropa(tropa.id, Vector2(0, -13))
	assert_eq(tropa.recuando_de, [] as Array[int])
	var vida := inimigo.vida
	_ate_a_chamada(302)
	assert_eq(partida.projeteis.em_voo.size(), 0)
	_ate_a_chamada(303)
	assert_eq(partida.projeteis.em_voo.size(), 2, "atira de novo nele na 303")
	assert_almost_eq(tropa.posicao.s, 13.0, 0.0001, "e para")
	assert_eq(inimigo.vida, vida)


func test_a_tropa_de_arqueiros_mandada_embora_sai_do_lugar() -> void:
	# O caso da 1ª entrega (preocupação 1): parados em s = 5 (o alvo) e s = 4, ordem depois da 1
	# para s = 19, (0,-6). Antes ela ficava em s = 10 atirando no de s = 4; agora anda: 60 passos
	# depois está em s = 13, sem lutar, e o de s = 4 não levou flecha.
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0, _arqueiros(7.0))
	_parado_em(5.0)
	var outro := _parado_em(4.0)
	_ate_a_chamada(1)
	partida.mover_tropa(tropa.id, Vector2(0, -6))
	_ate_a_chamada(61)
	assert_almost_eq(tropa.posicao.s, 13.0, 0.0001)
	assert_false(tropa.lutando_no_caminho)
	assert_eq(outro.vida, 100.0)


# --- Quando outra tropa o pega (segunda rodada da revisão, decisão do controlador [C]) ---


## Lançamentos novos (chamada, alvo) até a chamada `ultima`, sem contar as flechas já no ar.
func _lancamentos_novos_ate(ultima: int) -> Array:
	var vistos: Dictionary = {}
	for projetil in partida.projeteis.em_voo:
		vistos[projetil.id] = true
	var lancamentos: Array = []
	while partida.relogio.passo < ultima:
		partida.avancar_passo()
		for projetil in partida.projeteis.em_voo:
			if not vistos.has(projetil.id):
				vistos[projetil.id] = true
				lancamentos.append([partida.relogio.passo, projetil.alvo])
	return lancamentos


func test_parada_ela_atira_no_solto_que_outra_tropa_bloqueia_ao_alcance_dela() -> void:
	# Arqueiros (raio 7) da tropa A em s = 10; o inimigo (vida 1000) nasce em s = 3,5, a 6,5 u: os
	# arqueiros atiram nele na 1. Ordem depois da 1 para s = 15, (0,-10): 5 u, A chega na 101. A
	# tropa B, de infantaria, parada em s = 12. A decisão da chamada n o vê em s = 3,5 + 0,05 ×
	# (n − 1): A, parada desde a 101, o tem ao alcance e o ignora enquanto ele só passa (não está
	# engajado com ninguém); B o bloqueia na 111 (s = 9, a 3 u a pé). Na 112 ele sai da lista de A
	# (engajado com outra tropa) e os arqueiros dela atiram nele, a 6 u.
	var a := Fabrica.tropa_parada_na_rota_0(partida, 10.0, _arqueiros(7.0))
	var b := Fabrica.tropa_parada_na_rota_0(partida, 12.0)
	var ficha := Fabrica.inimigo()
	ficha.vida = 1000.0
	var inimigo := partida.criar_inimigo(ficha, 0)
	inimigo.s = 3.5
	_ate_a_chamada(1)
	partida.mover_tropa(a.id, Vector2(0, -10))
	assert_eq(a.recuando_de, _ids([inimigo]))
	_ate_a_chamada(101)
	assert_true(partida.tropas.esta_no_ponto(a))
	var lancamentos := _lancamentos_novos_ate(110)
	assert_eq(lancamentos, [], "ao alcance e só passando: continua ignorado")
	assert_eq(a.recuando_de, _ids([inimigo]))
	_ate_a_chamada(111)
	assert_true(_ids_das_unidades(b).has(inimigo.bloqueador), "B o bloqueia na 111")
	assert_eq(a.recuando_de, _ids([inimigo]))
	lancamentos = _lancamentos_novos_ate(112)
	assert_eq(a.recuando_de, [] as Array[int], "engajado com B: sai da lista na 112")
	assert_eq(lancamentos, [[112, inimigo.id], [112, inimigo.id]], "e os arqueiros de A atiram nele")


func test_parada_ela_ajuda_a_bater_no_solto_que_outra_tropa_bloqueia() -> void:
	# A, de 2 infantarias em s = 10, bloqueia o inimigo posto em s = 7 na 1 e recebe ordem para o
	# próprio ponto: as duas ficam livres e ele, na lista, anda desde a 2; a decisão da chamada n o
	# vê em s = 7 + 0,05 × (n − 2). B, de 1 infantaria em s = 14, o bloqueia na 82 (s = 11, a 3 u a
	# pé), ao alcance de A (1 u a pé). Na 83 ele sai da lista de A e as duas passam a ajudar.
	var a := Fabrica.tropa_parada_na_rota_0(partida, 10.0)
	var b := Fabrica.tropa_parada_na_rota_0(partida, 14.0, [Fabrica.infantaria()])
	var inimigo := _parado_em(7.0, Fabrica.inimigo())
	_ate_a_chamada(1)
	assert_eq(inimigo.bloqueador, a.unidades[0].id)
	partida.mover_tropa(a.id, Vector2(0, -15))
	_ate_a_chamada(81)
	assert_eq(inimigo.bloqueador, 0)
	assert_eq(a.recuando_de, _ids([inimigo]))
	_ate_a_chamada(82)
	assert_eq(inimigo.bloqueador, b.unidades[0].id, "B o bloqueia na 82")
	for unidade in a.unidades:
		assert_eq(unidade.alvo, 0, "na 82 ainda na lista de A")
	_ate_a_chamada(83)
	assert_eq(a.recuando_de, [] as Array[int])
	for unidade in a.unidades:
		assert_eq(unidade.alvo, inimigo.id, "na 83 A ajuda")


func test_andando_ela_continua_ignorando_o_solto_que_outra_tropa_bloqueia() -> void:
	# A cena do primeiro teste desta parte, com A mandada para s = 19, (0,-6): 9 u, chega na 181.
	# B bloqueia o inimigo na 111, quando A ainda anda (s = 15,5, a 6,5 u dele): ele continua na
	# lista, ela não atira nem para. Chegando, ela está a 10 u dele: sai da lista na 182 por estar
	# fora do alcance.
	var a := Fabrica.tropa_parada_na_rota_0(partida, 10.0, _arqueiros(7.0))
	var b := Fabrica.tropa_parada_na_rota_0(partida, 12.0)
	var ficha := Fabrica.inimigo()
	ficha.vida = 1000.0
	var inimigo := partida.criar_inimigo(ficha, 0)
	inimigo.s = 3.5
	_ate_a_chamada(1)
	partida.mover_tropa(a.id, Vector2(0, -6))
	var lancamentos := _lancamentos_novos_ate(181)
	assert_true(_ids_das_unidades(b).has(inimigo.bloqueador))
	assert_eq(lancamentos, [], "andando, não atira nele")
	assert_eq(a.recuando_de, _ids([inimigo]), "andando, ele continua na lista")
	assert_true(partida.tropas.esta_no_ponto(a), "chega na 181, sem parar")
	_ate_a_chamada(182)
	assert_eq(a.recuando_de, [] as Array[int])


func test_o_arqueiro_inimigo_com_outra_tropa_no_raio_dele_sai_da_lista() -> void:
	# A, de arqueiros (raio 7) em s = 10; o arqueiro inimigo (raio 7) nasce em s = 4, a 6 u: os dois
	# lados atiram na 1. Ordem para o próprio ponto depois da 1: ele entra na lista e anda desde a 2;
	# a decisão da chamada n o vê em s = 4 + 0,05 × (n − 2). B, de infantaria em s = 15, unidades em
	# (±0,5;-10): ele as tem no raio quando 0,25 + (15 − s)² ≤ 49, s ≥ 8,018: na 83 (s = 8,05). A
	# poda olha as posições do começo do passo: na 83 ele já tem unidade de B no raio, sai da lista
	# de A, e na mesma decisão mira a unidade viva mais próxima, que é de A (a 1,96 u; empate, a de
	# menor id). Os arqueiros de A atiram nele, ele atira em A e para.
	var a := Fabrica.tropa_parada_na_rota_0(partida, 10.0, _arqueiros(7.0))
	Fabrica.tropa_parada_na_rota_0(partida, 15.0)
	var arqueiro := partida.criar_inimigo(_ficha_do_arqueiro_inimigo(), 0)
	arqueiro.s = 4.0
	_ate_a_chamada(1)
	partida.mover_tropa(a.id, Vector2(0, -15))
	assert_eq(a.recuando_de, _ids([arqueiro]))
	var vistos: Dictionary = {}
	for projetil in partida.projeteis.em_voo:
		vistos[projetil.id] = true
	for n in range(2, 84):
		_ate_a_chamada(n)
		var novos: Array = []
		for projetil in partida.projeteis.em_voo:
			if not vistos.has(projetil.id):
				vistos[projetil.id] = true
				novos.append([projetil.lado_do_alvo, projetil.alvo])
		if n < 83:
			assert_eq(novos, [], "chamada %d" % n)
			assert_eq(a.recuando_de, _ids([arqueiro]), "chamada %d" % n)
		else:
			assert_eq(a.recuando_de, [] as Array[int], "sai da lista de A na 83")
			var inimigo := FichaUnidade.Lado.INIMIGO
			assert_eq(novos, [[inimigo, arqueiro.id], [inimigo, arqueiro.id], [FichaUnidade.Lado.JOGADOR, a.unidades[0].id]], "A atira nele e ele em A")
	assert_almost_eq(arqueiro.s, 8.05, 0.0001, "parou para atirar")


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


func test_ordem_para_o_proprio_ponto_encerra_a_luta_e_ele_passa() -> void:
	# Mudou na revisão (decisão do controlador [C]): antes a lista esvaziava e a luta seguia no
	# mesmo ritmo. Bloqueado na 1, golpes na 41 (ele com 80, a 1ª com 90). Ordem para o próprio
	# ponto depois da 41: ela "chega" na hora, mas ele continua ignorado enquanto ao alcance e anda
	# desde a 42: ao fim da chamada n em s = 7 + 0,05 × (n − 41). A decisão da chamada n o vê em
	# s = 7 + 0,05 × (n − 42): a 3,05 u a pé (e a mais de 3 u das unidades, de volta aos lugares) na
	# 163, quando sai da lista. Ninguém bate mais.
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0)
	var inimigo := _parado_em(7.0, Fabrica.inimigo())
	_ate_a_chamada(41)
	assert_eq(inimigo.vida, 80.0)
	partida.mover_tropa(tropa.id, Vector2(0, -15))
	assert_eq(tropa.recuando_de, _ids([inimigo]))
	for n in range(42, 163):
		_ate_a_chamada(n)
		assert_eq(inimigo.bloqueador, 0, "chamada %d" % n)
		assert_almost_eq(inimigo.s, 7.0 + 0.05 * (n - 41), 0.0001, "chamada %d" % n)
		assert_eq(tropa.recuando_de, _ids([inimigo]), "chamada %d" % n)
	_ate_a_chamada(163)
	assert_eq(tropa.recuando_de, [] as Array[int])
	_ate_a_chamada(200)
	assert_eq(inimigo.vida, 80.0)
	assert_eq(_vidas(tropa), [90.0, 100.0] as Array[float])
	assert_almost_eq(inimigo.s, 14.95, 0.0001)


func test_arqueiros_recuando_aos_poucos_nao_tiram_vida_do_inimigo() -> void:
	# Abuso (a) da revisão. Arqueiros de raio 7 em s = 10; o inimigo (vida 1000) nasce em s = 0 e
	# entra no raio na 61 (s = 3), quando levam a 1ª rajada (chega na 67). Depois da 70, sem flecha
	# no ar, uma ordem a cada 20 passos para 0,4 u atrás, rumo ao castelo (s = 10,4, 10,8, …, 18),
	# 20 ordens, até a 470. Na 1ª ordem ele está ao alcance e entra na lista; a tropa fica a no
	# máximo 7 u dele (a distância entre os dois é a diferença dos s; na 470, 23,5 − 18 = 5,5), então
	# ele nunca sai da lista: nenhum dano depois da 1ª ordem. Ele anda todos os passos, 0,05 por
	# passo: s = 23,5 na 470, à frente dela.
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0, _arqueiros(7.0))
	var ficha := Fabrica.inimigo()
	ficha.vida = 1000.0
	var inimigo := partida.criar_inimigo(ficha, 0)
	_ate_a_chamada(70)
	assert_eq(partida.projeteis.em_voo.size(), 0)
	var vida := inimigo.vida
	assert_lt(vida, 1000.0, "levou a rajada da 61")
	for k in range(1, 21):
		partida.mover_tropa(tropa.id, Vector2(0, -15 + 0.4 * k))
		_ate_a_chamada(70 + 20 * k)
	assert_eq(inimigo.vida, vida, "nenhum dano depois da 1ª ordem")
	assert_almost_eq(inimigo.s, 23.5, 0.0001, "andou todos os passos")
	assert_gt(inimigo.s, tropa.posicao.s, "passou pela tropa")


func test_ordens_alternadas_nao_seguram_o_inimigo_sem_lutar() -> void:
	# Abuso (b) da revisão. Infantarias em s = 10, o inimigo posto em s = 7, bloqueado na 1. Antes de
	# cada chamada par, de 2 a 200, uma ordem, alternando s = 10,05 e s = 10: 100 ordens, 200 passos
	# (2 a 201). Ele entra na lista na 1ª e anda todos os passos: s = 7 + 0,05 × 200 = 17 na 201.
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0)
	var inimigo := _parado_em(7.0, Fabrica.inimigo())
	_ate_a_chamada(1)
	assert_ne(inimigo.bloqueador, 0)
	for n in range(2, 202):
		if n % 2 == 0:
			partida.mover_tropa(tropa.id, Vector2(0, -14.95) if n % 4 == 2 else Vector2(0, -15))
		_ate_a_chamada(n)
		assert_almost_eq(inimigo.s, 7.0 + 0.05 * (n - 1), 0.0001, "anda (chamada %d)" % n)
	assert_almost_eq(inimigo.s, 17.0, 0.0001)


func test_a_ordem_poe_em_recuando_de_o_corpo_a_corpo_que_tem_unidade_dela_no_raio_dele() -> void:
	# Simetria [C], decisão da revisão. Inimigo de raio 6 parado em s = 5, (0,-20), bloqueado por
	# outra tropa, de 1 infantaria, em cima dele. A tropa em s = 10 não o alcança (5 u a pé, raio 3)
	# e não o ajuda, mas as unidades dela, em (±0,5;-15), estão a 5,02 u dele: no raio dele.
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0)
	var outra := Fabrica.tropa_parada_na_rota_0(partida, 5.0, [Fabrica.infantaria()])
	var ficha := Fabrica.inimigo(0.0)
	ficha.raio = 6.0
	var inimigo := _parado_em(5.0, ficha)
	_ate_a_chamada(1)
	assert_eq(inimigo.bloqueador, outra.unidades[0].id)
	for unidade in tropa.unidades:
		assert_eq(unidade.alvo, 0)
	partida.mover_tropa(tropa.id, Vector2(0, -6))
	assert_eq(tropa.recuando_de, _ids([inimigo]))
