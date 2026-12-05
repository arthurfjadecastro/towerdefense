extends GutTest
# A tropa sai do portão e anda até o ponto de defesa, em bloco (GDD §5.2 e §5.3, D5).

const Fabrica := preload("res://testes/apoio/fabrica.gd")

var partida: Partida


func before_each() -> void:
	partida = Partida.new(Fabrica.fase_de_teste())


func _lista(fichas: Array) -> Array[FichaUnidade]:
	var lista: Array[FichaUnidade] = []
	for f in fichas:
		lista.append(f)
	return lista


func _infantarias() -> Array[FichaUnidade]:
	return _lista([Fabrica.infantaria(), Fabrica.infantaria()])


func _cavalaria_rapida() -> FichaUnidade:
	var ficha := Fabrica.cavalaria()
	ficha.velocidade = 1.6
	return ficha


## Roda até `maximo` passos e devolve o número (a partir de 1) do passo em que saiu o
## TROPA_CHEGOU da tropa, ou 0 se não saiu. Os eventos de outros tipos são descartados.
func _passos_ate_chegar(id_da_tropa: int, maximo: int) -> int:
	for n in maximo:
		partida.avancar_passo()
		for evento in partida.recolher_eventos():
			if evento.tipo == Evento.Tipo.TROPA_CHEGOU and evento.valor == id_da_tropa:
				return n + 1
	return 0


func _rodar(passos: int) -> void:
	for _i in passos:
		partida.avancar_passo()


func test_com_a_bandeira_no_portao_a_tropa_nao_anda() -> void:
	partida.comprar_tropa(_infantarias())
	partida.recolher_eventos()
	var eventos: Array[Evento] = []
	for _i in 100:
		partida.avancar_passo()
		eventos.append_array(partida.recolher_eventos())
	assert_eq(partida.mapa.ponto_de(partida.tropas.em_campo[0].posicao), partida.mapa.portao)
	for evento in eventos:
		assert_ne(evento.tipo, Evento.Tipo.TROPA_CHEGOU)


func test_anda_ate_a_bandeira_na_rota_e_chega_no_passo_300() -> void:
	partida.mover_bandeira(Vector2(0, -15))
	partida.comprar_tropa(_infantarias())
	partida.recolher_eventos()
	var tropa := partida.tropas.em_campo[0]
	assert_eq(tropa.ponto_de_defesa.rota, 0)
	assert_almost_eq(tropa.ponto_de_defesa.s, 10.0, 0.0001)
	partida.avancar_passo()
	assert_almost_eq(partida.mapa.distancia_a_pe(tropa.posicao, tropa.ponto_de_defesa), 14.95, 0.0001)
	partida.recolher_eventos()
	var passo_da_chegada := 1 + _passos_ate_chegar(tropa.id, 400)
	assert_eq(passo_da_chegada, 300)
	assert_eq(tropa.posicao.rota, 0)
	assert_eq(tropa.posicao.s, 10.0)


func test_depois_de_chegar_nao_anda_nem_emite_outro_evento() -> void:
	partida.mover_bandeira(Vector2(0, -15))
	partida.comprar_tropa(_infantarias())
	var tropa := partida.tropas.em_campo[0]
	_passos_ate_chegar(tropa.id, 400)
	for _i in 100:
		partida.avancar_passo()
		for evento in partida.recolher_eventos():
			assert_ne(evento.tipo, Evento.Tipo.TROPA_CHEGOU)
	assert_eq(tropa.posicao.rota, 0)
	assert_eq(tropa.posicao.s, 10.0)


func test_o_evento_leva_o_id_da_tropa() -> void:
	partida.mover_bandeira(Vector2(0, -15))
	partida.comprar_tropa(_infantarias())
	partida.recolher_eventos()
	var achado: Evento = null
	for _i in 400:
		partida.avancar_passo()
		for evento in partida.recolher_eventos():
			if evento.tipo == Evento.Tipo.TROPA_CHEGOU:
				achado = evento
	assert_not_null(achado)
	assert_eq(achado.valor, 1)
	assert_eq(achado.inimigo, 0)
	assert_eq(achado.rota, -1)


func test_cavalaria_chega_no_passo_188() -> void:
	partida.mover_bandeira(Vector2(0, -15))
	partida.comprar_tropa(_lista([_cavalaria_rapida(), _cavalaria_rapida()]))
	assert_eq(_passos_ate_chegar(1, 400), 188)


func test_tropa_mista_anda_na_velocidade_da_mais_lenta() -> void:
	partida.mover_bandeira(Vector2(0, -15))
	partida.comprar_tropa(_lista([Fabrica.infantaria(), _cavalaria_rapida()]))
	assert_eq(_passos_ate_chegar(1, 400), 300)


func test_mover_a_bandeira_depois_da_compra_nao_muda_a_tropa_que_ja_existe() -> void:
	partida.mover_bandeira(Vector2(0, -15))
	partida.comprar_tropa(_infantarias())
	partida.mover_bandeira(Vector2(-15, 0))
	partida.comprar_tropa(_infantarias())
	var primeira := partida.tropas.em_campo[0]
	var segunda := partida.tropas.em_campo[1]
	assert_eq(primeira.ponto_de_defesa.rota, 0)
	assert_eq(segunda.ponto_de_defesa.rota, 1)
	assert_almost_eq(segunda.ponto_de_defesa.s, 10.0, 0.0001)


func test_passa_do_castelo_para_a_rota() -> void:
	partida.mover_bandeira(Vector2(0, -15))
	partida.comprar_tropa(_infantarias())
	var tropa := partida.tropas.em_campo[0]
	_rodar(60)
	assert_true(tropa.posicao.esta_no_castelo())
	_rodar(60)
	assert_eq(tropa.posicao.rota, 0)


func test_partida_encerrada_as_tropas_param() -> void:
	partida.mover_bandeira(Vector2(0, -15))
	partida.comprar_tropa(_infantarias())
	var tropa := partida.tropas.em_campo[0]
	_rodar(10)
	partida.desistir()
	var antes := partida.mapa.ponto_de(tropa.posicao)
	_rodar(50)
	assert_eq(partida.mapa.ponto_de(tropa.posicao), antes)
