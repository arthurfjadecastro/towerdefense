extends GutTest
# Ordem de ataque (#238; desenho confirmado pelo John no chat em 12/12/2026): com a tropa escolhida,
# o jogador aponta um inimigo. A tropa vai pelas rotas até o ponto de encontro, calculado uma vez, na
# hora da ordem (opção A): o corpo a corpo, onde ela e o inimigo chegam juntos; a tropa que só atira,
# onde o inimigo entra no raio dela. Lá ela luta como sempre, com preferência pelo alvo, e fica onde a
# luta terminou.
#
# Fase de teste: rota 0 desce de (0, -25) a (0, -5), 20 u; a travessia até o portão (0, 0), mais 5 u.
# Velocidade base 1 u/s; a infantaria e o inimigo de teste andam 1 u/s.

const Fabrica := preload("res://testes/apoio/fabrica.gd")
const Ajuda := preload("res://testes/apoio/ajuda.gd")
const Roteiro := preload("res://testes/apoio/roteiro.gd")

## A procura do ponto anda de 0,05 u em 0,05 u (um passo do inimigo de velocidade 1).
const PRECISAO := 0.05

var partida: Partida


func before_each() -> void:
	partida = Partida.new(Fabrica.fase_de_teste())


func _tropa_no_portao(unidades: Array[FichaUnidade] = Fabrica.duas_infantarias()) -> Tropa:
	return Fabrica.tropa_parada(partida, unidades, Posicao.no_castelo(partida.mapa.portao))


func _inimigo_na_rota(rota: int, s: float, velocidade: float = 1.0) -> Inimigo:
	var inimigo := partida.criar_inimigo(Fabrica.inimigo(velocidade), rota)
	inimigo.s = s
	return inimigo


func _arqueiros() -> Array[FichaUnidade]:
	return Fabrica.lista([Fabrica.arqueiro(), Fabrica.arqueiro()])


# O ponto de encontro

func test_corpo_a_corpo_vai_ate_onde_os_dois_chegam_juntos() -> void:
	var tropa := _tropa_no_portao()
	var inimigo := _inimigo_na_rota(0, 0.0)
	assert_eq(partida.atacar_inimigo(tropa.id, inimigo.id), Recusa.NENHUMA)
	# A tropa anda 5 u de travessia e 20 - s na rota; o inimigo, s. Juntos em s = 12,5.
	assert_eq(tropa.ponto_de_defesa.rota, 0)
	assert_almost_eq(tropa.ponto_de_defesa.s, 12.5, PRECISAO)


func test_inimigo_bloqueado_e_esperado_onde_esta() -> void:
	var tropa := _tropa_no_portao()
	var inimigo := _inimigo_na_rota(0, 6.0)
	inimigo.bloqueador = 999
	partida.atacar_inimigo(tropa.id, inimigo.id)
	assert_eq(tropa.ponto_de_defesa.rota, 0)
	assert_almost_eq(tropa.ponto_de_defesa.s, 6.0, PRECISAO)


func test_tropa_que_so_atira_para_onde_o_inimigo_entra_no_raio() -> void:
	var tropa := _tropa_no_portao(_arqueiros())
	var inimigo := _inimigo_na_rota(0, 0.0)
	partida.atacar_inimigo(tropa.id, inimigo.id)
	# Raio 3: a tropa para em s quando o inimigo chega a s - 3. 25 - s = s - 3 dá s = 14.
	assert_eq(tropa.ponto_de_defesa.rota, 0)
	assert_almost_eq(tropa.ponto_de_defesa.s, 14.0, PRECISAO)


func test_tropa_que_so_atira_e_ja_tem_o_inimigo_no_raio_fica_onde_esta() -> void:
	# Mais lenta que o inimigo e já com ele a 2 u (raio 3): não sai andando, nem para o portão.
	var lentos := _arqueiros()
	for ficha in lentos:
		ficha.velocidade = 0.5
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0, lentos)
	var inimigo := _inimigo_na_rota(0, 8.0)
	partida.atacar_inimigo(tropa.id, inimigo.id)
	assert_eq(tropa.ponto_de_defesa.rota, 0)
	assert_almost_eq(tropa.ponto_de_defesa.s, 10.0, 0.0001)


func test_tropa_mista_usa_a_regra_do_corpo_a_corpo() -> void:
	var tropa := _tropa_no_portao(Fabrica.lista([Fabrica.infantaria(), Fabrica.arqueiro()]))
	var inimigo := _inimigo_na_rota(0, 0.0)
	partida.atacar_inimigo(tropa.id, inimigo.id)
	assert_almost_eq(tropa.ponto_de_defesa.s, 12.5, PRECISAO)


func test_inimigo_em_outra_rota_a_tropa_vai_pelas_rotas() -> void:
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0)
	var inimigo := _inimigo_na_rota(1, 0.0)
	partida.atacar_inimigo(tropa.id, inimigo.id)
	# A pé: 10 até o fim da rota 0, a travessia de (0, -5) a (-5, 0) e 20 - s subindo a rota 1.
	var travessia := Vector2(0, -5).distance_to(Vector2(-5, 0))
	var esperado := (10.0 + travessia + 20.0) / 2.0
	assert_eq(tropa.ponto_de_defesa.rota, 1)
	assert_almost_eq(tropa.ponto_de_defesa.s, esperado, PRECISAO)
	# E o caminho é o das rotas: passa pelo fim das duas.
	var caminho := partida.mapa.caminho(tropa.posicao, tropa.ponto_de_defesa)
	assert_true(caminho.has(Vector2(0, -5)))
	assert_true(caminho.has(Vector2(-5, 0)))


func test_sem_encontro_antes_do_portao_a_tropa_vai_para_o_portao() -> void:
	var tropa := Fabrica.tropa_parada(partida, Fabrica.duas_infantarias(), Posicao.na_rota(1, 0.0))
	var inimigo := _inimigo_na_rota(0, 19.0)
	partida.atacar_inimigo(tropa.id, inimigo.id)
	assert_true(tropa.ponto_de_defesa.esta_no_castelo())
	Ajuda.assert_vetor(self, tropa.ponto_de_defesa.ponto, partida.mapa.portao)


func test_inimigo_ja_na_travessia_e_alcancado_no_castelo() -> void:
	var tropa := _tropa_no_portao()
	var inimigo := _inimigo_na_rota(0, 21.0)
	partida.atacar_inimigo(tropa.id, inimigo.id)
	# Na travessia (s de 20 a 25, em linha reta até o portão): a tropa sai do portão e o inimigo
	# desce; os dois se encontram no meio do que falta, em s = 23.
	assert_true(tropa.ponto_de_defesa.esta_no_castelo())
	Ajuda.assert_vetor(self, tropa.ponto_de_defesa.ponto.snapped(Vector2(PRECISAO, PRECISAO)), Vector2(0, -2))


# O comando

func test_o_comando_e_registrado_com_a_tropa_e_o_inimigo() -> void:
	var tropa := _tropa_no_portao()
	var inimigo := _inimigo_na_rota(0, 0.0)
	partida.atacar_inimigo(tropa.id, inimigo.id)
	assert_eq(partida.comandos.size(), 1)
	assert_eq(partida.comandos[0].como_texto(), "0 atacar_inimigo inimigo=%d tropa=%d" % [inimigo.id, tropa.id])


func test_a_partida_com_ordem_de_ataque_se_repete_igual() -> void:
	var tropa := _tropa_no_portao()
	var inimigo := _inimigo_na_rota(0, 0.0)
	Ajuda.rodar(partida, 10)
	partida.atacar_inimigo(tropa.id, inimigo.id)
	Ajuda.rodar(partida, 600)
	var de_novo := Partida.new(Fabrica.fase_de_teste())
	Fabrica.tropa_parada(de_novo, Fabrica.duas_infantarias(), Posicao.no_castelo(de_novo.mapa.portao))
	de_novo.criar_inimigo(Fabrica.inimigo(), 0)
	Roteiro.repetir_comandos(self, de_novo, partida.comandos, 610, func(_id: String) -> FichaUnidade: return null)
	assert_eq(de_novo.comandos_como_texto(), partida.comandos_como_texto())
	assert_eq(de_novo.inimigos.size(), partida.inimigos.size())
	assert_almost_eq(de_novo.tropas.em_campo[0].ponto_de_defesa.s, tropa.ponto_de_defesa.s, 0.0001)


func test_inimigo_que_nao_existe_e_recusado() -> void:
	var tropa := _tropa_no_portao()
	assert_eq(partida.atacar_inimigo(tropa.id, 77), Recusa.INIMIGO_INEXISTENTE)
	assert_true(partida.comandos.is_empty())
	assert_true(tropa.ponto_de_defesa.esta_no_castelo())


func test_tropa_que_nao_existe_e_recusada() -> void:
	var inimigo := _inimigo_na_rota(0, 0.0)
	assert_eq(partida.atacar_inimigo(77, inimigo.id), Recusa.TROPA_INEXISTENTE)
	assert_true(partida.comandos.is_empty())


func test_em_pausa_e_recusada() -> void:
	var tropa := _tropa_no_portao()
	var inimigo := _inimigo_na_rota(0, 0.0)
	partida.relogio.pausar_tatica()
	assert_eq(partida.atacar_inimigo(tropa.id, inimigo.id), Recusa.PAUSA)
	assert_eq(tropa.alvo_da_ordem, 0)


func test_a_ordem_encerra_o_combate_da_tropa_como_a_de_mover() -> void:
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0)
	var preso := _inimigo_na_rota(0, 9.0)
	preso.bloqueador = tropa.unidades[0].id
	tropa.unidades[0].alvo = preso.id
	var outro := _inimigo_na_rota(1, 0.0)
	partida.atacar_inimigo(tropa.id, outro.id)
	assert_eq(preso.bloqueador, 0)
	assert_eq(tropa.unidades[0].alvo, 0)
	assert_eq(tropa.alvo_da_ordem, outro.id)


func test_ordem_de_mover_depois_tira_o_alvo() -> void:
	var tropa := _tropa_no_portao()
	var inimigo := _inimigo_na_rota(0, 0.0)
	partida.atacar_inimigo(tropa.id, inimigo.id)
	partida.mover_tropa(tropa.id, Vector2(-15, 0))
	assert_eq(tropa.alvo_da_ordem, 0)


# Na partida

func test_a_tropa_luta_com_o_alvo_e_fica_onde_a_luta_terminou() -> void:
	var tropa := _tropa_no_portao()
	var inimigo := _inimigo_na_rota(0, 0.0)
	partida.atacar_inimigo(tropa.id, inimigo.id)
	var ponto := tropa.ponto_de_defesa.copia()
	var bloqueado := false
	for _i in 2000:
		partida.avancar_passo()
		if inimigo.bloqueador != 0:
			bloqueado = true
		if not partida.inimigos.has(inimigo):
			break
	assert_true(bloqueado, "a tropa bloqueou o alvo")
	assert_false(partida.inimigos.has(inimigo), "o alvo morreu")
	assert_eq(partida.vidas, 20, "o alvo não chegou ao portão")
	Ajuda.rodar(partida, 100)
	assert_eq(tropa.ponto_de_defesa.rota, ponto.rota)
	assert_almost_eq(tropa.ponto_de_defesa.s, ponto.s, 0.0001)
	assert_true(tropa.esta_no_ponto(partida.mapa))
	assert_eq(tropa.alvo_da_ordem, 0, "o alvo morto sai da ordem")


func test_com_dois_inimigos_ao_alcance_a_tropa_bloqueia_o_alvo() -> void:
	# Uma infantaria só (bloqueia um): o alvo é o menos avançado dos dois.
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0, Fabrica.lista([Fabrica.infantaria(), Fabrica.arqueiro()]))
	var na_frente := _inimigo_na_rota(0, 9.0)
	var alvo := _inimigo_na_rota(0, 8.5)
	partida.atacar_inimigo(tropa.id, alvo.id)
	# O encontro é logo à frente (s = 9,25): a tropa anda uns passos, fora do combate, e luta no
	# passo seguinte à chegada, com os dois ainda ao alcance.
	for _i in 100:
		partida.avancar_passo()
		if tropa.esta_no_ponto(partida.mapa):
			break
	assert_true(tropa.esta_no_ponto(partida.mapa))
	assert_eq(alvo.bloqueador, 0, "em marcha ela não bloqueia")
	partida.avancar_passo()
	assert_eq(alvo.bloqueador, tropa.unidades[0].id)
	assert_eq(na_frente.bloqueador, 0)


func test_sem_ordem_de_ataque_bloqueia_o_mais_avancado() -> void:
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0, Fabrica.lista([Fabrica.infantaria(), Fabrica.arqueiro()]))
	var na_frente := _inimigo_na_rota(0, 9.0)
	var outro := _inimigo_na_rota(0, 8.5)
	partida.avancar_passo()
	assert_eq(na_frente.bloqueador, tropa.unidades[0].id)
	assert_eq(outro.bloqueador, 0)


func test_alvo_morto_antes_da_chegada_a_tropa_segue_para_o_ponto() -> void:
	var tropa := _tropa_no_portao()
	var inimigo := _inimigo_na_rota(0, 0.0)
	partida.atacar_inimigo(tropa.id, inimigo.id)
	var ponto := tropa.ponto_de_defesa.copia()
	inimigo.vida = 0.0
	Ajuda.rodar(partida, 1000)
	assert_eq(tropa.alvo_da_ordem, 0)
	assert_eq(tropa.ponto_de_defesa.rota, ponto.rota)
	assert_almost_eq(tropa.posicao.s, ponto.s, 0.0001)
