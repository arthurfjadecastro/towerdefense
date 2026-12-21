extends GutTest
# Arqueiro inimigo (GDD §11.4): livre, com alguma unidade do jogador a até o raio dele em linha
# reta (da posição dele até a unidade; decisão #128), para de andar e atira na mais próxima (empate,
# menor id), escolhida a cada disparo. Em tropa parada no ponto e, desde 12/12/2026 (#264; GDD v0.11,
# §7.3), nas unidades de tropa em marcha no raio dele (a que recua dele é uma delas; em
# test_tropa_em_marcha.gd). Os arqueiros dela, em marcha, não respondem (#280).
# Sem ninguém ao alcance, volta a seguir a rota. Só ataca unidades: nunca a torre nem o castelo.
# Bloqueado, bate no bloqueador em contato. Mudou em 12/12/2026, pedido do John (#264; contra-ataque
# #237): antes não havia perseguição automática (a tropa não saía do ponto atrás dele); depois a tropa
# de corpo a corpo parada e atingida vai até ele (test_contra_ataque.gd).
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


## Mudou em 12/12/2026, pedido do John (#264; contra-ataque #237): antes a tropa ficava no ponto de 69 a
## 199, com ele parado em s = 3,05; depois, atingida na 68, ela contra-ataca: sai do ponto rumo a ele e,
## em marcha, deixa de ser alvo, então ele volta a andar na 69.
## Mudou em 16/12/2026, pedido do John (#280; decisões #290 e #292): depois, atingida na 68, só a unidade
## atingida sai do bloco rumo a ele (`Unidade.contra_ataque`); a tropa fica parada no ponto, sem ordem de
## ataque, e as outras unidades continuam alvo possível: ele segue parado atirando (s = 3,05).
## Mudou em 21/12/2026, pedido do John: atingida na 68, a tropa inteira sai rumo a ele (`Tropa.ponto_de_volta`
## guarda o ponto de antes); em marcha ela continua alvo dele, que segue parado atirando.
func test_para_a_7_u_da_unidade_mais_proxima_e_atira_e_a_tropa_vai_ate_ele() -> void:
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
	assert_null(tropa.ponto_de_volta)
	_ate_a_chamada(68)
	assert_eq(tropa.unidades[0].vida, 90.0, "a flecha da 62 chega na 68")
	assert_not_null(tropa.ponto_de_volta, "a tropa inteira contra-ataca")
	assert_eq(tropa.alvo_da_ordem, arqueiro.id)
	_ate_a_chamada(69)
	assert_almost_eq(arqueiro.s, 3.05, 0.0001, "a tropa que vem segue alvo no raio: ele fica parado")
	assert_false(partida.tropas.esta_no_ponto(tropa), "a tropa sai do ponto de defesa")
	assert_almost_eq(tropa.ponto_de_defesa.s, 3.05, 0.0001, "rumo a onde ele está")
	assert_almost_eq(tropa.ponto_de_volta.s, 10.0, 0.0001, "e guarda o ponto de antes")


## Mudou em 12/12/2026, pedido do John (#264; contra-ataque #237): infantaria atingida agora vai até ele;
## para a cena continuar a mesma, o alvo é uma tropa de 2 arqueiros (raio 3: ele, a 6,95 u, fica fora do
## raio deles), que não contra-atacam. Mesma vida, defesa e lugares. Antes perda na linha infantaria,
## [1, 0, 0], retorno de 15% de 70 = 10,5 → 11 e Comida 1011; depois linha arqueiro, [0, 1, 0], 15% de
## 50 = 7,5 → 8 (meio para cima) e Comida 1008.
func test_mata_a_unidade_conta_a_perda_na_linha_arqueiro_passa_a_outra_e_sem_ninguem_volta_a_andar() -> void:
	# Disparos na 62, 86, 110, …: a 10ª flecha, lançada na 62 + 9 × 24 = 278, chega na 284 e mata a
	# 1ª. A 2ª se reagrupa no lugar de uma só, (0,-15), de 285 a 294, ainda a 6,95 u dele. O disparo
	# seguinte, na 302, já vai nela; a 6,95 u a flecha chega na 308 (falta 0,95 depois da 307). A
	# 10ª, lançada na 302 + 216 = 518, chega na 524 e a mata: a tropa sai. Na 525 ele volta a andar.
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0, [Fabrica.arqueiro(), Fabrica.arqueiro()])
	var primeira := tropa.unidades[0]
	var segunda := tropa.unidades[1]
	var arqueiro := _arqueiro_inimigo()
	_ate_a_chamada(283)
	assert_eq(primeira.vida, 10.0)
	_ate_a_chamada(284)
	assert_false(tropa.unidades.has(primeira), "a 10ª flecha a mata na 284")
	assert_eq(partida.registro.unidades_perdidas_por_linha, [0, 1, 0] as Array[int])
	assert_eq(partida.registro.unidades_perdidas_por_linha_do_inimigo, [0, 1, 0] as Array[int])
	assert_eq(partida.registro.valor_de("unidades perdidas por linha do inimigo"), "0, 1, 0")
	# 15% de 50 = 7,5, meio para cima: 8.
	assert_eq(partida.registro.comida_por_retorno, 8)
	assert_eq(partida.economia.comida, 1008)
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



# Evento da flechada (T7, #117): sai uma vez por flecha de arqueiro inimigo que chega numa
# unidade do jogador, para a tela avisar de onde vem. Nenhuma regra muda.

func _flechadas(eventos: Array[Evento]) -> Array[Evento]:
	return Ajuda.eventos_do_tipo(eventos, Evento.Tipo.UNIDADE_ATINGIDA_DE_LONGE)


func test_flecha_do_arqueiro_inimigo_que_chega_emite_o_evento_com_unidade_atirador_e_rota() -> void:
	# A flecha lançada na 62 chega na 68 (conta do primeiro teste).
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0)
	var arqueiro := _arqueiro_inimigo()
	var eventos: Array[Evento] = []
	Ajuda.rodar_recolhendo(partida, 67, eventos)
	assert_eq(_flechadas(eventos).size(), 0, "ainda em voo")
	Ajuda.rodar_recolhendo(partida, 1, eventos)
	var achados := _flechadas(eventos)
	assert_eq(achados.size(), 1, "uma flecha, um evento")
	assert_eq(achados[0].valor, tropa.unidades[0].id, "a unidade atingida")
	assert_eq(achados[0].inimigo, arqueiro.id, "o atirador")
	assert_eq(achados[0].rota, 0, "a rota do atirador")
	assert_eq(achados[0].tropa, tropa.id, "a tropa da unidade, para a tela achar mesmo se ela morrer")


func test_atirador_morto_antes_da_chegada_leva_inimigo_zero_e_a_rota_dele() -> void:
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0)
	var arqueiro := _arqueiro_inimigo()
	var eventos: Array[Evento] = []
	Ajuda.rodar_recolhendo(partida, 62, eventos)
	assert_eq(_flechas_em_unidades().size(), 1)
	arqueiro.vida = 0.0
	Ajuda.rodar_recolhendo(partida, 1, eventos)
	assert_false(partida.inimigos.has(arqueiro), "morreu com a flecha no ar")
	Ajuda.rodar_recolhendo(partida, 10, eventos)
	var achados := _flechadas(eventos)
	assert_eq(achados.size(), 1, "a flecha continua e chega")
	assert_eq(achados[0].inimigo, 0, "ele já não existe")
	assert_eq(achados[0].rota, 0, "a rota ele deixou na flecha")
	assert_eq(achados[0].valor, tropa.unidades[0].id)


func test_flecha_que_some_no_ar_nao_emite() -> void:
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0)
	_arqueiro_inimigo()
	var eventos: Array[Evento] = []
	Ajuda.rodar_recolhendo(partida, 62, eventos)
	assert_eq(_flechas_em_unidades().size(), 1)
	for unidade in tropa.unidades:
		unidade.vida = 0.0
	Ajuda.rodar_recolhendo(partida, 30, eventos)
	assert_false(partida.tropas.em_campo.has(tropa), "a tropa morreu com a flecha no ar")
	assert_eq(_flechadas(eventos).size(), 0)


func test_golpe_corpo_a_corpo_nao_emite() -> void:
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0)
	partida.criar_inimigo(Fabrica.inimigo(), 0)
	var eventos: Array[Evento] = []
	Ajuda.rodar_recolhendo(partida, 300, eventos)
	assert_lt(tropa.unidades[0].vida, 100.0, "houve golpe")
	assert_eq(_flechadas(eventos).size(), 0)


func test_flecha_da_torre_e_do_arqueiro_do_jogador_nao_emitem() -> void:
	assert_eq(partida.construir_torre(1), Recusa.NENHUMA)
	var ficha := Fabrica.arqueiro()
	ficha.raio = 7.0
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0, [ficha, ficha])
	var inimigo := partida.criar_inimigo(Fabrica.inimigo(0.0), 0)
	inimigo.s = 5.0
	inimigo.vida = 1000.0
	var eventos: Array[Evento] = []
	Ajuda.rodar_recolhendo(partida, 120, eventos)
	assert_lt(inimigo.vida, 1000.0, "torre e arqueiros atiraram")
	assert_eq(tropa.unidades[0].vida, 100.0)
	assert_eq(_flechadas(eventos).size(), 0)
