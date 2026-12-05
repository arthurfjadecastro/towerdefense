extends GutTest
# Arqueiro inimigo (GDD §11.4): livre, com alguma unidade do jogador a até o raio dele em linha
# reta (da posição dele até a unidade; decisão #128), para de andar e atira na mais próxima (empate,
# menor id), escolhida a cada disparo, andando ou não, menos na tropa que recua dele (decisão #66,
# em test_retirada.gd).
# Sem ninguém ao alcance, volta a seguir a rota. Só ataca unidades: nunca a torre nem o castelo.
# Bloqueado, bate no bloqueador em contato. Não há perseguição automática: a tropa não sai do ponto
# atrás dele.
#
# Contas usadas abaixo. Rota 0 reta de (0,-25) a (0,-5). Arqueiro inimigo de teste: raio 7, ataque
# 10, intervalo 1,2 s (24 passos), flecha de 1 u por passo, vida 100, 0,05 u por passo. Ele nasce em
# s = 0 antes da chamada 1 e a decisão da chamada k o vê em s = 0,05 × (k − 1). Tropa de 2
# infantarias parada em rota 0, s = 10: ponto (0,-15), unidades em (0,5;-15) e (-0,5;-15), raio 3,
# defesa 0, vida 100.
#
# Ele para quando a unidade mais próxima fica a 7 u: 0,25 + (10 − s)² ≤ 49 pede s ≥ 3,0178. Na
# decisão da 61 (s = 3) ela está a 7,018 u; na da 62 (s = 3,05), a √(0,25 + 6,95²) = 6,968 u: ele
# para em s = 3,05 e atira na 62. Empate de distância: a de menor id, a de (0,5;-15). A flecha a
# 6,968 u: faltam 5,97, 4,97, 3,97, 2,97, 1,97 depois das chamadas T a T + 4; na T + 5 ainda falta
# mais que 1 (0,97 depois); chega na T + 6.

const Fabrica := preload("res://testes/apoio/fabrica.gd")
const Ajuda := preload("res://testes/apoio/ajuda.gd")

var partida: Partida


func before_each() -> void:
	partida = Partida.new(Fabrica.fase_de_teste())


func _ficha_do_arqueiro() -> FichaUnidade:
	var ficha := Fabrica.inimigo()
	ficha.id = &"arqueiro_inimigo_de_teste"
	ficha.linha = FichaUnidade.Linha.ARQUEIRO
	ficha.a_distancia = true
	ficha.bloqueio = 0
	ficha.raio = 7.0
	ficha.intervalo = 1.2
	ficha.velocidade_do_projetil = 20.0
	return ficha


func _arqueiro_inimigo(vida: float = 100.0) -> Inimigo:
	var ficha := _ficha_do_arqueiro()
	ficha.vida = vida
	return partida.criar_inimigo(ficha, 0)


func _ate_a_chamada(chamada: int) -> void:
	Ajuda.rodar(partida, chamada - partida.relogio.passo)


## As flechas em voo contra unidades do jogador.
func _flechas_em_unidades() -> Array[Projetil]:
	var lista: Array[Projetil] = []
	for projetil in partida.projeteis.em_voo:
		if projetil.lado_do_alvo == FichaUnidade.Lado.JOGADOR:
			lista.append(projetil)
	return lista


func test_para_a_7_u_da_unidade_mais_proxima_e_atira_e_a_tropa_nao_sai_do_ponto() -> void:
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0)
	var arqueiro := _arqueiro_inimigo()
	_ate_a_chamada(61)
	assert_almost_eq(arqueiro.s, 3.05, 0.0001, "na 61 ele ainda anda")
	assert_eq(_flechas_em_unidades().size(), 0)
	_ate_a_chamada(62)
	assert_almost_eq(arqueiro.s, 3.05, 0.0001, "parou na 62")
	var flechas := _flechas_em_unidades()
	assert_eq(flechas.size(), 1)
	assert_eq(flechas[0].alvo, tropa.unidades[0].id, "empate: a de menor id")
	assert_eq(flechas[0].linha_do_inimigo, FichaUnidade.Linha.ARQUEIRO)
	_ate_a_chamada(67)
	assert_eq(tropa.unidades[0].vida, 100.0)
	_ate_a_chamada(68)
	assert_eq(tropa.unidades[0].vida, 90.0, "a flecha da 62 chega na 68")
	for n in range(69, 200):
		_ate_a_chamada(n)
		assert_almost_eq(arqueiro.s, 3.05, 0.0001, "parado (chamada %d)" % n)
		assert_eq(arqueiro.bloqueador, 0, "a 6,95 u a pé do ponto, fora do raio 3 da tropa")
		Ajuda.assert_vetor(self, tropa.unidades[0].pos, Vector2(0.5, -15))
		Ajuda.assert_vetor(self, tropa.unidades[1].pos, Vector2(-0.5, -15))


func test_mata_a_unidade_conta_a_perda_na_linha_arqueiro_passa_a_outra_e_sem_ninguem_volta_a_andar() -> void:
	# Disparos na 62, 86, 110, …: a 10ª flecha, lançada na 62 + 9 × 24 = 278, chega na 284 e mata a
	# 1ª. A 2ª se reagrupa no lugar de uma só, (0,-15), de 285 a 294, ainda a 6,95 u dele. O disparo
	# seguinte, na 302, já vai nela; a 6,95 u a flecha chega na 308 (falta 0,95 depois da 307). A
	# 10ª, lançada na 302 + 216 = 518, chega na 524 e a mata: a tropa sai. Na 525 ele volta a andar.
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0)
	var primeira := tropa.unidades[0]
	var segunda := tropa.unidades[1]
	var arqueiro := _arqueiro_inimigo()
	_ate_a_chamada(283)
	assert_eq(primeira.vida, 10.0)
	_ate_a_chamada(284)
	assert_false(tropa.unidades.has(primeira), "a 10ª flecha a mata na 284")
	assert_eq(partida.registro.unidades_perdidas_por_linha, [1, 0, 0] as Array[int])
	assert_eq(partida.registro.unidades_perdidas_por_linha_do_inimigo, [0, 1, 0] as Array[int])
	assert_eq(partida.registro.valor_de("unidades perdidas por linha do inimigo"), "0, 1, 0")
	# 15% de 70 = 10,5, meio para cima: 11.
	assert_eq(partida.registro.comida_por_retorno, 11)
	assert_eq(partida.economia.comida, 1011)
	_ate_a_chamada(302)
	var flechas := _flechas_em_unidades()
	assert_eq(flechas.size(), 1)
	assert_eq(flechas[0].alvo, segunda.id, "passa à outra ao alcance")
	_ate_a_chamada(308)
	assert_eq(segunda.vida, 90.0)
	_ate_a_chamada(524)
	assert_false(partida.tropas.em_campo.has(tropa), "a 2ª morre na 524")
	assert_almost_eq(arqueiro.s, 3.05, 0.0001)
	_ate_a_chamada(525)
	assert_almost_eq(arqueiro.s, 3.1, 0.0001, "sem ninguém ao alcance, volta a andar")
	assert_eq(partida.registro.valor_de("unidades perdidas por linha do inimigo"), "0, 2, 0")


func test_com_uma_torre_ao_alcance_e_nenhuma_unidade_nao_para_nem_atira() -> void:
	# Torre no ponto 1, (10,-10), raio 12: ele entra no raio dela em s ≥ 8,37 e ela atira nele. Vida
	# 1000, para aguentar as flechas. Ele nunca para e chega ao portão (25 u) na chamada 500.
	assert_eq(partida.construir_torre(1), Recusa.NENHUMA)
	var arqueiro := _arqueiro_inimigo(1000.0)
	for n in range(1, 500):
		_ate_a_chamada(n)
		assert_almost_eq(arqueiro.s, 0.05 * n, 0.0001, "anda (chamada %d)" % n)
		assert_eq(_flechas_em_unidades().size(), 0)
	assert_gt(partida.registro.dano_por_fonte[Fonte.Tipo.TORRE], 0.0, "a torre atirou nele")
	_ate_a_chamada(500)
	assert_eq(partida.vidas, 19, "tira a vida no portão como qualquer inimigo")


func test_duelo_de_arqueiros_os_dois_lados_atiram() -> void:
	# Tropa de 2 arqueiros do jogador (raio 7, do ponto (0,-15)) em s = 10. Eles atiram nele na 61
	# (s = 3, a 7 u do ponto) e ele, que ainda anda na 61, para na 62 e atira no 1º. As flechas deles,
	# lançadas com ele em s = 3,05 (o disparo sai depois do movimento), a 6,968 u, chegam na 67: 80.
	# A dele chega no 1º na 68: 90.
	var arqueiro_do_jogador := Fabrica.arqueiro()
	arqueiro_do_jogador.raio = 7.0
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0, [arqueiro_do_jogador, arqueiro_do_jogador])
	var arqueiro := _arqueiro_inimigo()
	_ate_a_chamada(61)
	assert_eq(partida.projeteis.em_voo.size(), 2)
	_ate_a_chamada(62)
	assert_eq(_flechas_em_unidades().size(), 1, "ele atira")
	assert_eq(partida.projeteis.em_voo.size(), 3)
	_ate_a_chamada(66)
	assert_eq(arqueiro.vida, 100.0)
	_ate_a_chamada(67)
	assert_eq(arqueiro.vida, 80.0, "as flechas dos arqueiros do jogador chegam na 67")
	assert_eq(tropa.unidades[0].vida, 100.0)
	_ate_a_chamada(68)
	assert_eq(tropa.unidades[0].vida, 90.0, "a dele chega na 68")
	assert_eq(partida.registro.dano_por_fonte[Fonte.Tipo.ARQUEIRO], 20.0)


func test_bloqueado_por_infantaria_luta_em_contato_com_o_bloqueador_e_nao_atira() -> void:
	# Posto à mão em s = 8, (0,-17), a 2 u a pé do ponto: no alcance da tropa. Na chamada 1 ele é
	# bloqueado pela 1ª (a √(0,25 + 4) = 2,062 u; empate, menor id) antes de mirar: bloqueado, não
	# atira. Ela anda 1,062 u até o contato: 22 passos (21 × 0,05 = 1,05 não basta); os dois batem
	# na 22, ele com o ataque dele, 10.
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0)
	var primeira := tropa.unidades[0]
	var arqueiro := _arqueiro_inimigo()
	arqueiro.s = 8.0
	for n in range(1, 60):
		_ate_a_chamada(n)
		assert_eq(arqueiro.bloqueador, primeira.id, "chamada %d" % n)
		assert_eq(_flechas_em_unidades().size(), 0, "chamada %d" % n)
		assert_almost_eq(arqueiro.s, 8.0, 0.0001)
		if n < 22:
			assert_eq(primeira.vida, 100.0, "chamada %d" % n)
			assert_eq(arqueiro.vida, 100.0, "chamada %d" % n)
		elif n < 42:
			assert_eq(primeira.vida, 90.0, "ele bate no bloqueador no contato, na 22 (chamada %d)" % n)
			assert_eq(arqueiro.vida, 80.0, "e leva os golpes dela e da ajudante (chamada %d)" % n)


func test_atira_na_unidade_de_tropa_andando_e_volta_a_andar_quando_ela_sai_do_alcance() -> void:
	# Tropa de 2 infantarias parada em s = 5, unidades em (±0,5;-20), mandada antes da chamada 1 para
	# s = 19: anda 0,05 por chamada rumo ao castelo, e as unidades a acompanham no lugar, em
	# (±0,5; −20 + 0,05k) depois da chamada k. O arqueiro nasce em s = 0, (0,-25). Na decisão da
	# chamada k a unidade está a √(0,25 + (5 + 0,05(k − 1))²): 5,02 na 1 (ele para e atira na de menor
	# id), 6,968 na 40 e 7,018 na 41 (fora do raio: ele volta a andar na 41). Disparos na 1 e na 25
	# (intervalo de 24 passos); na 49 ela já saiu. Flecha da 1: de (0,-25) até a unidade em
	# (0,5;-19,95), a 5,07 u, que se afasta 0,05 por chamada: depois das chamadas 1 a 5 faltam 4,07,
	# 3,12, 2,17, 1,22 e 0,27 (na 5 ainda faltava mais que 1); chega na 6. Flecha da 25: a 6,27 u,
	# chega na 31 (conta passo a passo fora do jogo, com a mesma regra).
	# Mudou na N9c: a ordem vem antes de ele existir. Com ele já em campo, a 5,02 u das unidades, a
	# ordem o poria em `recuando_de` e ele não atiraria nela (decisão #66). Os números são os mesmos.
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 5.0)
	var alvo := tropa.unidades[0]
	assert_eq(partida.mover_tropa(tropa.id, Vector2(0, -6)), Recusa.NENHUMA)
	var arqueiro := _arqueiro_inimigo()
	_ate_a_chamada(1)
	assert_false(partida.tropas.esta_no_ponto(tropa), "a tropa anda")
	assert_eq(arqueiro.s, 0.0, "parou na 1")
	var alvos: Array[int] = []
	for flecha in _flechas_em_unidades():
		alvos.append(flecha.alvo)
	assert_eq(alvos, [alvo.id] as Array[int], "atira na unidade que anda")
	_ate_a_chamada(5)
	assert_eq(alvo.vida, 100.0)
	_ate_a_chamada(6)
	assert_eq(alvo.vida, 90.0, "a flecha da 1 chega na 6")
	_ate_a_chamada(30)
	assert_eq(alvo.vida, 90.0)
	_ate_a_chamada(31)
	assert_eq(alvo.vida, 80.0, "a da 25 chega na 31")
	_ate_a_chamada(40)
	assert_eq(arqueiro.s, 0.0, "parado enquanto ela está a 7 u ou menos")
	_ate_a_chamada(41)
	assert_almost_eq(arqueiro.s, 0.05, 0.0001, "ela saiu do alcance: ele volta a andar na 41")
	_ate_a_chamada(60)
	assert_eq(alvo.vida, 80.0, "não atira mais")
