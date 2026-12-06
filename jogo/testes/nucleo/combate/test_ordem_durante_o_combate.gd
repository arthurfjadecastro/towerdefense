extends GutTest
# A ordem do jogador encerra o combate da tropa (GDD §11.2 e §11.5).
#
# Contas usadas abaixo (as mesmas de test_bloqueio.gd). Tropa de 2 infantarias parada em rota
# 0, s = 10, unidades em (0,5;-15) e (-0,5;-15). O inimigo nasce em s = 0 antes da chamada 1 e é
# bloqueado na 141, em s = 7, pela 1ª unidade. Ela chega ao contato e bate na chamada 181; o
# intervalo de 1 s são 20 passos. Todos andam 0,05 u por passo. Depois de uma ordem na chamada N,
# a chamada N + j vê o inimigo livre em s = 7 + 0,05 × (j − 1), porque o bloqueio é decidido antes
# de o inimigo andar.

const Fabrica := preload("res://testes/apoio/fabrica.gd")
const Ajuda := preload("res://testes/apoio/ajuda.gd")

const BLOQUEIO := 141
const CONTATO := 181

var partida: Partida


func before_each() -> void:
	partida = Partida.new(Fabrica.fase_de_teste())


func _ate_a_chamada(chamada: int) -> void:
	Ajuda.rodar(partida, chamada - partida.relogio.passo)


func _ninguem_com_alvo(tropa: Tropa) -> bool:
	for unidade in tropa.unidades:
		if unidade.alvo != 0:
			return false
	return true


func test_a_ordem_solta_a_unidade_e_o_inimigo_e_ele_volta_a_andar() -> void:
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0)
	var inimigo := partida.criar_inimigo(Fabrica.inimigo(), 0)
	_ate_a_chamada(CONTATO)
	assert_ne(inimigo.bloqueador, 0, "em combate antes da ordem")
	assert_eq(partida.mover_tropa(tropa.id, Vector2(0, 0)), Recusa.NENHUMA)
	assert_true(_ninguem_com_alvo(tropa), "nenhuma unidade com alvo no mesmo instante")
	assert_eq(inimigo.bloqueador, 0)
	assert_almost_eq(inimigo.s, 7.0, 0.0001)
	Ajuda.rodar(partida, 1)
	# Chamada 182: a tropa já saiu do ponto e não bloqueia; o inimigo anda 0,05 u.
	assert_eq(inimigo.bloqueador, 0)
	assert_almost_eq(inimigo.s, 7.05, 0.0001)


func test_as_unidades_andam_com_o_bloco() -> void:
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0)
	partida.criar_inimigo(Fabrica.inimigo(), 0)
	_ate_a_chamada(BLOQUEIO)
	# Na chamada 141 a unidade acabou de dar o primeiro passo rumo ao inimigo: está a 0,05 u do
	# lugar. Ordem para o portão: o bloco anda 10 u de rota (200 passos) e a unidade, na mesma
	# velocidade, acompanha com essa folga de 0,05 u.
	assert_eq(partida.mover_tropa(tropa.id, Vector2(0, 0)), Recusa.NENHUMA)
	Ajuda.rodar(partida, 200)
	var lugares := partida.tropas.lugares(tropa)
	for i in tropa.unidades.size():
		assert_lt(tropa.unidades[i].pos.distance_to(lugares[i]), 1.5, "unidade %d perto do lugar" % i)
		assert_gt(tropa.unidades[i].pos.distance_to(Vector2(0, -15)), 9.0, "unidade %d longe do ponto antigo" % i)


func test_o_inimigo_solto_chega_ao_portao() -> void:
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0)
	var inimigo := partida.criar_inimigo(Fabrica.inimigo(), 0)
	_ate_a_chamada(BLOQUEIO)
	# Mudou na N12 (#83): a tropa vai para (-4,0), a 4 u do caminho do inimigo até o portão. No
	# portão (0,0) ela chegaria justo quando o inimigo cruza o raio de 3 u e o seguraria.
	partida.mover_tropa(tropa.id, Vector2(-4, 0))
	# Parado em s = 7, faltam 13 u de rota e 5 u de travessia: 360 passos de 0,05, a chamada 501,
	# como no inimigo sem tropa.
	Ajuda.rodar(partida, 359)
	assert_eq(partida.vidas, 20)
	assert_true(partida.inimigos.has(inimigo))
	Ajuda.rodar(partida, 1)
	assert_eq(partida.vidas, 19)
	assert_false(partida.inimigos.has(inimigo))


func test_outra_tropa_parada_adiante_bloqueia_o_inimigo_solto() -> void:
	var primeira := Fabrica.tropa_parada_na_rota_0(partida, 10.0)
	var segunda := Fabrica.tropa_parada_na_rota_0(partida, 15.0)
	var inimigo := partida.criar_inimigo(Fabrica.inimigo(), 0)
	_ate_a_chamada(BLOQUEIO)
	partida.mover_tropa(primeira.id, Vector2(0, 0))
	# A segunda tropa (ponto em s = 15, raio 3) alcança o inimigo com s ≥ 12. Solto em s = 7, a
	# chamada 141 + j vê s = 7 + 0,05 × (j − 1): s = 12 em j = 101.
	Ajuda.rodar(partida, 100)
	assert_eq(inimigo.bloqueador, 0, "ainda livre na chamada 241")
	assert_almost_eq(inimigo.s, 12.0, 0.0001)
	Ajuda.rodar(partida, 1)
	var das_unidades_da_segunda: Array[int] = []
	for unidade in segunda.unidades:
		das_unidades_da_segunda.append(unidade.id)
	assert_true(das_unidades_da_segunda.has(inimigo.bloqueador), "bloqueado pela segunda tropa na chamada 242")
	assert_almost_eq(inimigo.s, 12.0, 0.0001)


func test_a_espera_de_quem_lutava_continua_contando() -> void:
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0)
	partida.criar_inimigo(Fabrica.inimigo(), 0)
	_ate_a_chamada(CONTATO)
	var unidade := tropa.unidades[0]
	Ajuda.rodar(partida, 5)
	# Bateu na 181 com espera 20; as chamadas 182 a 186 tiram 5.
	assert_eq(unidade.espera, 15)
	partida.mover_tropa(tropa.id, Vector2(0, 0))
	Ajuda.rodar(partida, 10)
	# A ordem não zera nem dá golpe: mais 10 passos tiram 10.
	assert_eq(unidade.espera, 5)


func test_ordem_em_pausa_e_recusada_e_os_vinculos_continuam() -> void:
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0)
	var inimigo := partida.criar_inimigo(Fabrica.inimigo(), 0)
	_ate_a_chamada(CONTATO)
	partida.relogio.pausar_tatica()
	assert_eq(partida.mover_tropa(tropa.id, Vector2(0, 0)), Recusa.PAUSA)
	assert_eq(tropa.unidades[0].alvo, inimigo.id)
	assert_eq(inimigo.bloqueador, tropa.unidades[0].id)


func test_ordem_para_tropa_inexistente_nao_solta_ninguem() -> void:
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0)
	var inimigo := partida.criar_inimigo(Fabrica.inimigo(), 0)
	_ate_a_chamada(CONTATO)
	assert_eq(partida.mover_tropa(99, Vector2(0, 0)), Recusa.TROPA_INEXISTENTE)
	assert_eq(tropa.unidades[0].alvo, inimigo.id)
	assert_eq(inimigo.bloqueador, tropa.unidades[0].id)


func test_ordem_para_o_proprio_ponto_encerra_o_combate_que_volta_na_decisao_seguinte() -> void:
	# Mudou no #157 (decisão #143, opção B: "Chegando ao destino, a tropa ataca quem estiver dentro
	# do seu raio"): a ordem encerra o combate na hora e, como ela já está no ponto, a decisão de
	# bloqueios da 182 o bloqueia de novo, pela mesma unidade (a mais próxima), e ele não anda. Antes
	# ele entrava na lista de quem ela ignorava e andava desde a 182.
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0)
	var inimigo := partida.criar_inimigo(Fabrica.inimigo(), 0)
	_ate_a_chamada(CONTATO)
	assert_eq(inimigo.bloqueador, tropa.unidades[0].id)
	assert_eq(partida.mover_tropa(tropa.id, Vector2(0, -15)), Recusa.NENHUMA)
	assert_true(_ninguem_com_alvo(tropa), "os vínculos foram soltos")
	assert_eq(inimigo.bloqueador, 0)
	Ajuda.rodar(partida, 1)
	assert_eq(inimigo.bloqueador, tropa.unidades[0].id, "bloqueado de novo na 182")
	assert_almost_eq(inimigo.s, 7.0, 0.0001, "e não anda")


func test_tropa_sem_combate_so_muda_o_ponto_de_defesa() -> void:
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0)
	var posicoes: Array[Vector2] = []
	for unidade in tropa.unidades:
		posicoes.append(unidade.pos)
	assert_eq(partida.mover_tropa(tropa.id, Vector2(0, -8)), Recusa.NENHUMA)
	assert_true(_ninguem_com_alvo(tropa))
	for i in tropa.unidades.size():
		assert_eq(tropa.unidades[i].pos, posicoes[i])
	assert_almost_eq(tropa.ponto_de_defesa.s, 17.0, 0.0001)


func test_a_ordem_a_uma_tropa_nao_solta_o_combate_de_outra() -> void:
	var primeira := Fabrica.tropa_parada_na_rota_0(partida, 10.0)
	var segunda := Fabrica.tropa_parada(partida, Fabrica.duas_infantarias(), Posicao.na_rota(1, 10.0))
	var inimigo := partida.criar_inimigo(Fabrica.inimigo(), 0)
	_ate_a_chamada(CONTATO)
	assert_eq(partida.mover_tropa(segunda.id, Vector2(-15, 0)), Recusa.NENHUMA)
	assert_eq(primeira.unidades[0].alvo, inimigo.id)
	assert_eq(inimigo.bloqueador, primeira.unidades[0].id)


func test_a_ordem_solta_todas_as_unidades_e_todos_os_inimigos_da_tropa() -> void:
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0)
	var atras := partida.criar_inimigo(Fabrica.inimigo(), 0)
	var na_frente := partida.criar_inimigo(Fabrica.inimigo(), 0)
	atras.s = 7.5
	na_frente.s = 8.0
	Ajuda.rodar(partida, 1)
	# Os dois estão ao alcance (|10 − s| ≤ 3) e cada um prende uma das duas unidades.
	assert_eq(na_frente.bloqueador, tropa.unidades[0].id)
	assert_eq(atras.bloqueador, tropa.unidades[1].id)
	assert_eq(partida.mover_tropa(tropa.id, Vector2(0, 0)), Recusa.NENHUMA)
	for unidade in tropa.unidades:
		assert_eq(unidade.alvo, 0)
	assert_eq(atras.bloqueador, 0)
	assert_eq(na_frente.bloqueador, 0)


func test_ordem_a_uma_tropa_mantem_presa_a_outra_na_mesma_rota() -> void:
	var a := Fabrica.tropa_parada_na_rota_0(partida, 10.0)
	var b := Fabrica.tropa_parada_na_rota_0(partida, 15.0)
	var do_a := partida.criar_inimigo(Fabrica.inimigo(), 0)
	var do_b := partida.criar_inimigo(Fabrica.inimigo(), 0)
	do_a.s = 8.0
	do_b.s = 13.0
	Ajuda.rodar(partida, 1)
	# Em s = 8 só A alcança (|15 − 8| = 7 > 3). Em s = 13 as duas alcançam; a unidade livre mais
	# próxima de (0,-12) é uma de B, que está em torno de (0,-10).
	var unidades_de_b: Array[int] = []
	for unidade in b.unidades:
		unidades_de_b.append(unidade.id)
	assert_true(unidades_de_b.has(do_b.bloqueador), "o inimigo de s = 13 está preso a B")
	assert_ne(do_a.bloqueador, 0)
	var presa_de_b := b.unidades[unidades_de_b.find(do_b.bloqueador)]
	assert_eq(partida.mover_tropa(a.id, Vector2(0, 0)), Recusa.NENHUMA)
	assert_eq(do_a.bloqueador, 0)
	assert_eq(do_b.bloqueador, presa_de_b.id)
	assert_eq(presa_de_b.alvo, do_b.id)


func test_ordem_com_a_partida_encerrada_e_recusada_e_os_vinculos_continuam() -> void:
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0)
	var inimigo := partida.criar_inimigo(Fabrica.inimigo(), 0)
	_ate_a_chamada(CONTATO)
	partida.desistir()
	assert_eq(partida.mover_tropa(tropa.id, Vector2(0, 0)), Recusa.PARTIDA_ENCERRADA)
	assert_eq(tropa.unidades[0].alvo, inimigo.id)
	assert_eq(inimigo.bloqueador, tropa.unidades[0].id)
