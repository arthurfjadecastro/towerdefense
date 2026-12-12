extends GutTest
# Bloqueio (GDD §5.6, §11.1, §11.2 e §11.3): a tropa parada no ponto de defesa segura, uma
# unidade por inimigo, quem entra no raio dela. O que acontece com o excedente (decisão #64: ele
# para e ataca) está em test_excedente_ataca.gd.
#
# Contas usadas abaixo. Rota 0 reta de (0,-25) a (0,-5), 20 u. Inimigo e infantaria de teste:
# raio 3 e 0,05 u por passo. O inimigo nasce em s = 0 antes da 1ª chamada e anda depois da
# etapa de bloqueio, então na chamada k o bloqueio vê s = 0,05 × (k − 1). Tropa parada em rota
# 0, s = 10, ponto (0,-15): a distância a pé é |10 − s| e fica ≤ 3 com s ≥ 7, isto é,
# k − 1 = 140: o bloqueio acontece na chamada 141, com o inimigo em s = 7, ponto (0,-18).
#
# Na N12 (#130, decisão #83) o inimigo só tira a vida no portão: depois da rota ele ainda anda
# 5 u pelo castelo, então a chegada, que era na chamada 400, passou para a 500 (25 u ÷ 0,05).

const Fabrica := preload("res://testes/apoio/fabrica.gd")
const TropaNoPonto := preload("res://testes/apoio/tropa_no_ponto.gd")
const Ajuda := preload("res://testes/apoio/ajuda.gd")

var partida: Partida


func before_each() -> void:
	partida = Partida.new(Fabrica.fase_de_teste())


func _arqueiros() -> Array[FichaUnidade]:
	var lista: Array[FichaUnidade] = [Fabrica.arqueiro(), Fabrica.arqueiro()]
	return lista


func _inimigo() -> Inimigo:
	return partida.criar_inimigo(Fabrica.inimigo(), 0)


## Quantas unidades em campo têm este inimigo como alvo.
func _unidades_com_alvo(inimigo: Inimigo) -> int:
	var total := 0
	for tropa in partida.tropas.em_campo:
		for unidade in tropa.unidades:
			if unidade.alvo == inimigo.id:
				total += 1
	return total


func test_sem_tropa_o_inimigo_chega_ao_castelo_no_passo_de_sempre() -> void:
	_inimigo()
	# Mudou na N12 (#83): 20 u de rota + 5 u de travessia = 25 u a 0,05 u por passo: 500 passos.
	Ajuda.rodar(partida, 499)
	assert_eq(partida.vidas, 20)
	Ajuda.rodar(partida, 1)
	assert_eq(partida.vidas, 19)
	assert_true(partida.inimigos.is_empty())


func test_inimigo_anda_livre_ate_o_raio_e_fica_bloqueado() -> void:
	Fabrica.tropa_parada_na_rota_0(partida, 10.0)
	var inimigo := _inimigo()
	Ajuda.rodar(partida, 140)
	assert_eq(inimigo.bloqueador, 0, "livre até a chamada 140")
	assert_almost_eq(inimigo.s, 7.0, 0.0001)
	var s_no_bloqueio := inimigo.s
	Ajuda.rodar(partida, 1)
	assert_ne(inimigo.bloqueador, 0, "bloqueado na chamada 141")
	assert_eq(inimigo.s, s_no_bloqueio, "parou no mesmo passo do bloqueio")
	for n in 50:
		partida.avancar_passo()
		assert_eq(inimigo.s, s_no_bloqueio, "%d passos depois do bloqueio" % (n + 1))
	assert_eq(partida.vidas, 20)


func test_bloqueio_liga_a_unidade_e_o_inimigo() -> void:
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0)
	var inimigo := _inimigo()
	Ajuda.rodar(partida, 141)
	var bloqueador := tropa.unidades[0]
	assert_eq(inimigo.bloqueador, bloqueador.id)
	assert_eq(bloqueador.alvo, inimigo.id)
	# Mudou na N9a: a outra, livre, ajuda; tem o inimigo como alvo sem ser a bloqueadora.
	assert_eq(tropa.unidades[1].alvo, inimigo.id)


func test_com_as_duas_a_mesma_distancia_bloqueia_a_de_menor_id() -> void:
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0)
	var inimigo := _inimigo()
	# Inimigo em (0,-18); unidades em (0,5;-15) e (−0,5;-15): a mesma distância.
	Ajuda.rodar(partida, 141)
	assert_eq(inimigo.bloqueador, tropa.unidades[0].id)


func test_bloqueia_a_unidade_mais_proxima() -> void:
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0)
	var inimigo := _inimigo()
	Ajuda.rodar(partida, 140)
	# A de id maior fica mais perto do ponto (0,-18) do inimigo: √4,25 contra √9,25.
	tropa.unidades[1].pos = Vector2(-0.5, -16)
	Ajuda.rodar(partida, 1)
	assert_eq(inimigo.bloqueador, tropa.unidades[1].id)
	# Mudou na N9a: a outra ajuda.
	assert_eq(tropa.unidades[0].alvo, inimigo.id)


func test_tropa_de_arqueiros_nao_bloqueia_quem_nao_a_alcancou() -> void:
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0, _arqueiros())
	var inimigo := _inimigo()
	# Mudou na N12 (#83): chega ao portão na chamada 500, não na 400.
	# Mudou na N9a (decisão #64): ele não chega mais ao castelo, porque para e ataca os arqueiros
	# (veja test_excedente_ataca.gd); aqui fica só que eles não o bloqueiam.
	# Mudou na N17 (#146, opção B): o arqueiro alcançado bloqueia quem o alcançou. Os arqueiros
	# não o bloqueiam pelo alcance da tropa: até a 180, enquanto ele anda até a presa, ninguém o
	# bloqueia; na 181 ele encosta nela, e ela passa a bloqueá-lo (test_arqueiro_atacado.gd).
	for n in 180:
		partida.avancar_passo()
		assert_eq(inimigo.bloqueador, 0, "chamada %d" % (n + 1))
	for unidade in tropa.unidades:
		assert_eq(unidade.alvo, 0)
	var presa := inimigo.presa
	assert_ne(presa, 0)
	partida.avancar_passo()
	assert_eq(inimigo.bloqueador, presa, "chamada 181: a presa, alcançada, o bloqueia")


func test_tropa_andando_nao_bloqueia_quem_cruza_com_ela_e_ele_chega_ao_portao() -> void:
	# Mudou no #157 (decisão #142, opção C: "Se o movimento do jogador não for feito de forma a barrar
	# um inimigo, esse inimigo não será bloqueado e continuará avançando até o castelo"). Antes, desde
	# a N9c, ela o bloqueava na 221, parava e lutava. A tropa comprada anda do portão (0,0) até rota
	# 0, s = 10, (0,-15): 15 u, chega na 300. O inimigo nasce em s = 0 e desce: os dois se cruzam
	# perto da 250, em (0;-12,5), e ninguém para. Na chegada ele está em s = 15, a 5 u a pé do ponto
	# (raio 3): passa, chega ao portão (s = 25) na 500 e tira a vida. Quem passou por ela enquanto ela
	# andava não conta em "passaram sem bloqueio".
	assert_eq(TropaNoPonto.comprar_e_mandar(partida, Fabrica.duas_infantarias(), Vector2(0, -15)), Recusa.NENHUMA)
	var tropa := partida.tropas.em_campo[0]
	var inimigo := _inimigo()
	for n in range(1, 500):
		partida.avancar_passo()
		assert_eq(inimigo.bloqueador, 0, "chamada %d" % n)
		assert_almost_eq(inimigo.s, 0.05 * n, 0.0001, "chamada %d" % n)
		assert_eq(partida.tropas.esta_no_ponto(tropa), n >= 300, "chega na 300 (chamada %d)" % n)
	assert_eq(partida.vidas, 20)
	Ajuda.rodar(partida, 1)
	assert_eq(partida.vidas, 19, "ele chega ao portão na 500")
	assert_eq(partida.registro.valor_de("passaram sem bloqueio por onda"), "")


func test_tropa_no_castelo_bloqueia_pelo_alcance_a_pe() -> void:
	Fabrica.tropa_parada(partida, Fabrica.duas_infantarias(), Posicao.no_castelo(Vector2(0, -4)))
	var inimigo := _inimigo()
	# A pé: 1 u de castelo de (0,-4) até o fim da rota (0,-5), mais 20 − s de rota.
	# 21 − s ≤ 3 com s ≥ 18: k − 1 = 360, chamada 361.
	Ajuda.rodar(partida, 360)
	assert_eq(inimigo.bloqueador, 0)
	Ajuda.rodar(partida, 1)
	assert_ne(inimigo.bloqueador, 0)
	assert_almost_eq(inimigo.s, 18.0, 0.0001)


func test_tropa_no_castelo_longe_a_pe_nao_bloqueia() -> void:
	Fabrica.tropa_parada(partida, Fabrica.duas_infantarias(), Posicao.no_castelo(Vector2(-4, 0)))
	var inimigo := _inimigo()
	# A pé: |(-4,0) − (0,-5)| = √41 ≈ 6,4 u só de castelo no fim da rota; e na travessia
	# (0,y) com y de -5 a 0 o inimigo passa a 4 u no mínimo: nunca fica ≤ 3.
	# Mudou na N12 (#83): chega ao portão na chamada 500, não na 400.
	for n in 499:
		partida.avancar_passo()
		assert_eq(inimigo.bloqueador, 0, "chamada %d" % (n + 1))
	Ajuda.rodar(partida, 1)
	assert_eq(partida.vidas, 19)


func test_tropa_na_vaga_do_lado_bloqueia_igual() -> void:
	# Mudou em 12/12/2026, pedido do John (#264; decisão #232): numa rota estreita as vagas ficam em fila;
	# a vaga do lado só existe numa rota larga. Antes rota de 2 u, depois 20 u.
	var fase := Fabrica.fase_de_teste()
	fase.largura_da_rota = 20.0
	partida = Partida.new(fase)
	Fabrica.tropa_parada_na_rota_0(partida, 10.0, _arqueiros())
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0)
	assert_eq(tropa.vaga, 1)
	var inimigo := _inimigo()
	# O raio parte do ponto de defesa, não da vaga: a mesma chamada 141 da vaga 0. As unidades
	# estão em (6,-15) e (5,-15); a mais perto de (0,-18) é a segunda.
	Ajuda.rodar(partida, 140)
	assert_eq(inimigo.bloqueador, 0)
	Ajuda.rodar(partida, 1)
	assert_eq(inimigo.bloqueador, tropa.unidades[1].id)


func test_inimigo_ao_alcance_de_duas_tropas_tem_um_bloqueador_so() -> void:
	var primeira := Fabrica.tropa_parada_na_rota_0(partida, 10.0)
	Fabrica.tropa_parada_na_rota_0(partida, 12.0)
	var inimigo := _inimigo()
	# Em s = 9,5 está a 0,5 u do ponto da primeira e a 2,5 u do da segunda: ao alcance das duas.
	# Inimigo em (0,-15,5): as unidades da primeira estão a √0,5, as da segunda a mais de 5 u.
	inimigo.s = 9.5
	# Mudou na N9a: as outras três unidades ajudam (têm o inimigo como alvo), mas o bloqueador é
	# um só e não muda (confere os 60 primeiros passos, em que ele ainda está vivo).
	for n in 60:
		partida.avancar_passo()
		assert_eq(inimigo.bloqueador, primeira.unidades[0].id, "chamada %d" % (n + 1))
		assert_eq(_unidades_com_alvo(inimigo), 4, "chamada %d" % (n + 1))


func test_dois_inimigos_no_mesmo_passo_o_mais_avancado_escolhe_primeiro() -> void:
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0)
	var atras := _inimigo()
	var na_frente := _inimigo()
	atras.s = 7.5
	na_frente.s = 8.0
	# Os dois estão em x = 0: as duas unidades empatam e vale a de menor id para quem escolhe
	# primeiro. O mais avançado tem id maior, então a ordem não é a de criação.
	Ajuda.rodar(partida, 1)
	assert_eq(na_frente.bloqueador, tropa.unidades[0].id)
	assert_eq(atras.bloqueador, tropa.unidades[1].id)


func test_dois_inimigos_igualmente_avancados_o_de_menor_id_escolhe_primeiro() -> void:
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0)
	var primeiro := _inimigo()
	var segundo := _inimigo()
	primeiro.s = 8.0
	segundo.s = 8.0
	Ajuda.rodar(partida, 1)
	assert_eq(primeiro.bloqueador, tropa.unidades[0].id)
	assert_eq(segundo.bloqueador, tropa.unidades[1].id)


func test_unidade_com_alvo_anda_ate_o_contato_e_para() -> void:
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0)
	var inimigo := _inimigo()
	var unidade := tropa.unidades[0]
	Ajuda.rodar(partida, 141)
	var s_no_bloqueio := inimigo.s
	# De (0,5;-15) até (0,-18): √9,25 ≈ 3,041 u. Para a 1 u: faltam 2,041 u, 41 passos de 0,05
	# (40 × 0,05 = 2,0 não basta). Ela anda nas chamadas 141 a 181: o contato é na 181.
	Ajuda.rodar(partida, 39)
	assert_almost_eq(unidade.pos.distance_to(Ajuda.ponto_do(partida, inimigo)), sqrt(9.25) - 2.0, 0.001, "chamada 180")
	Ajuda.rodar(partida, 1)
	assert_almost_eq(unidade.pos.distance_to(Ajuda.ponto_do(partida, inimigo)), partida.fase.contato_corpo_a_corpo, 0.001, "chamada 181")
	var pos_no_contato := unidade.pos
	# Mudou na N9a: a outra, ajudante, está à mesma distância e encosta no mesmo passo.
	var ajudante := tropa.unidades[1]
	assert_almost_eq(ajudante.pos.distance_to(Ajuda.ponto_do(partida, inimigo)), partida.fase.contato_corpo_a_corpo, 0.001, "ajudante na chamada 181")
	var ajudante_no_contato := ajudante.pos
	Ajuda.rodar(partida, 30)
	assert_eq(unidade.pos, pos_no_contato)
	assert_eq(ajudante.pos, ajudante_no_contato)
	assert_eq(inimigo.s, s_no_bloqueio)


# Guarda contra vínculo pendurado: alvo ou bloqueador que não existe mais é solto no começo do
# bloqueio do passo seguinte.

func test_unidade_com_alvo_que_nao_existe_fica_livre_e_bloqueia() -> void:
	var unidades: Array[FichaUnidade] = [Fabrica.infantaria(), Fabrica.arqueiro()]
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0, unidades)
	var infantaria := tropa.unidades[0]
	var inimigo := _inimigo()
	inimigo.s = 8.0
	infantaria.alvo = 999
	Ajuda.rodar(partida, 1)
	assert_eq(infantaria.alvo, inimigo.id)
	assert_eq(inimigo.bloqueador, infantaria.id)
	assert_eq(inimigo.s, 8.0)


func test_inimigo_com_bloqueador_que_nao_existe_volta_a_andar() -> void:
	var inimigo := _inimigo()
	inimigo.bloqueador = 999
	Ajuda.rodar(partida, 1)
	assert_eq(inimigo.bloqueador, 0)
	assert_almost_eq(inimigo.s, 0.05, 0.0001)


func test_inimigo_com_bloqueador_que_nao_existe_e_bloqueado_por_uma_de_verdade() -> void:
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0)
	var inimigo := _inimigo()
	inimigo.s = 8.0
	inimigo.bloqueador = 999
	Ajuda.rodar(partida, 1)
	assert_eq(inimigo.bloqueador, tropa.unidades[0].id)
	assert_eq(tropa.unidades[0].alvo, inimigo.id)
	assert_eq(inimigo.s, 8.0)


func test_a_distancia_de_contato_vem_da_fase() -> void:
	var fase := Fabrica.fase_de_teste()
	fase.contato_corpo_a_corpo = 2.0
	partida = Partida.new(fase)
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0)
	var inimigo := partida.criar_inimigo(Fabrica.inimigo(), 0)
	# Bloqueado na chamada 141, em s = 7; a unidade para a 2 u dele, não a 1.
	Ajuda.rodar(partida, 200)
	assert_eq(inimigo.bloqueador, tropa.unidades[0].id)
	assert_almost_eq(tropa.unidades[0].pos.distance_to(Ajuda.ponto_do(partida, inimigo)), 2.0, 0.001)
