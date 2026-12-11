extends GutTest
# A tropa sai do portão e anda até o ponto de defesa, em bloco (GDD §5.2 e §5.3, D5).

const Fabrica := preload("res://testes/apoio/fabrica.gd")
const Ajuda := preload("res://testes/apoio/ajuda.gd")
const TropaNoPonto := preload("res://testes/apoio/tropa_no_ponto.gd")

var partida: Partida


func before_each() -> void:
	partida = Partida.new(Fabrica.fase_de_teste())


## Roda até `maximo` passos e devolve o número (a partir de 1) do passo em que saiu o
## TROPA_CHEGOU da tropa, ou 0 se não saiu. Os eventos de outros tipos são descartados.
func _passos_ate_chegar(id_da_tropa: int, maximo: int) -> int:
	for n in maximo:
		partida.avancar_passo()
		for evento in partida.recolher_eventos():
			if evento.tipo == Evento.Tipo.TROPA_CHEGOU and evento.valor == id_da_tropa:
				return n + 1
	return 0


func test_com_a_bandeira_no_portao_a_tropa_nao_anda() -> void:
	partida.comprar_tropa(Fabrica.duas_infantarias())
	partida.recolher_eventos()
	var eventos: Array[Evento] = []
	for _i in 100:
		partida.avancar_passo()
		eventos.append_array(partida.recolher_eventos())
	assert_eq(partida.mapa.ponto_de(partida.tropas.em_campo[0].posicao), partida.mapa.portao)
	for evento in eventos:
		assert_ne(evento.tipo, Evento.Tipo.TROPA_CHEGOU)


func test_comprada_e_mandada_anda_ate_o_ponto_na_rota_e_chega_no_passo_300() -> void:
	assert_eq(TropaNoPonto.comprar_e_mandar(partida, Fabrica.duas_infantarias(), Vector2(0, -15)), Recusa.NENHUMA)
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
	assert_eq(TropaNoPonto.comprar_e_mandar(partida, Fabrica.duas_infantarias(), Vector2(0, -15)), Recusa.NENHUMA)
	var tropa := partida.tropas.em_campo[0]
	_passos_ate_chegar(tropa.id, 400)
	for _i in 100:
		partida.avancar_passo()
		for evento in partida.recolher_eventos():
			assert_ne(evento.tipo, Evento.Tipo.TROPA_CHEGOU)
	assert_eq(tropa.posicao.rota, 0)
	assert_eq(tropa.posicao.s, 10.0)


func test_o_evento_leva_o_id_da_tropa() -> void:
	assert_eq(TropaNoPonto.comprar_e_mandar(partida, Fabrica.duas_infantarias(), Vector2(0, -15)), Recusa.NENHUMA)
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
	assert_eq(TropaNoPonto.comprar_e_mandar(partida, Fabrica.lista([Fabrica.cavalaria_rapida(), Fabrica.cavalaria_rapida()]), Vector2(0, -15)), Recusa.NENHUMA)
	assert_eq(_passos_ate_chegar(1, 400), 188)


func test_tropa_mista_anda_na_velocidade_da_mais_lenta() -> void:
	assert_eq(TropaNoPonto.comprar_e_mandar(partida, Fabrica.lista([Fabrica.infantaria(), Fabrica.cavalaria_rapida()]), Vector2(0, -15)), Recusa.NENHUMA)
	assert_eq(_passos_ate_chegar(1, 400), 300)


func test_mover_a_bandeira_depois_da_compra_nao_muda_a_tropa_que_ja_existe() -> void:
	partida.mover_bandeira(Vector2(0, -15))
	partida.comprar_tropa(Fabrica.duas_infantarias())
	partida.mover_bandeira(Vector2(-15, 0))
	partida.comprar_tropa(Fabrica.duas_infantarias())
	var primeira := partida.tropas.em_campo[0]
	var segunda := partida.tropas.em_campo[1]
	assert_eq(primeira.ponto_de_defesa.rota, 0)
	assert_eq(segunda.ponto_de_defesa.rota, 1)
	assert_almost_eq(segunda.ponto_de_defesa.s, 10.0, 0.0001)


func test_passa_do_castelo_para_a_rota() -> void:
	assert_eq(TropaNoPonto.comprar_e_mandar(partida, Fabrica.duas_infantarias(), Vector2(0, -15)), Recusa.NENHUMA)
	var tropa := partida.tropas.em_campo[0]
	Ajuda.rodar(partida, 60)
	assert_true(tropa.posicao.esta_no_castelo())
	Ajuda.rodar(partida, 60)
	assert_eq(tropa.posicao.rota, 0)


func test_partida_encerrada_as_tropas_param() -> void:
	assert_eq(TropaNoPonto.comprar_e_mandar(partida, Fabrica.duas_infantarias(), Vector2(0, -15)), Recusa.NENHUMA)
	var tropa := partida.tropas.em_campo[0]
	Ajuda.rodar(partida, 10)
	partida.desistir()
	var antes := partida.mapa.ponto_de(tropa.posicao)
	Ajuda.rodar(partida, 50)
	assert_eq(partida.mapa.ponto_de(tropa.posicao), antes)


# Mandar a tropa para outro ponto (GDD §5.3)

func _comprar_e_levar_a_rota_0() -> Tropa:
	assert_eq(TropaNoPonto.comprar_e_mandar(partida, Fabrica.duas_infantarias(), Vector2(0, -15)), Recusa.NENHUMA)
	var tropa := partida.tropas.em_campo[partida.tropas.em_campo.size() - 1]
	_passos_ate_chegar(tropa.id, 400)
	return tropa


func test_mandar_a_tropa_parada_no_portao_para_a_rota_1() -> void:
	partida.comprar_tropa(Fabrica.duas_infantarias())
	assert_eq(partida.mover_tropa(1, Vector2(-15, 0)), Recusa.NENHUMA)
	var tropa := partida.tropas.em_campo[0]
	assert_eq(tropa.ponto_de_defesa.rota, 1)
	assert_almost_eq(tropa.ponto_de_defesa.s, 10.0, 0.0001)
	partida.recolher_eventos()
	assert_eq(_passos_ate_chegar(1, 400), 300)
	assert_eq(tropa.posicao.rota, 1)


func test_de_uma_rota_para_outra() -> void:
	var tropa := _comprar_e_levar_a_rota_0()
	assert_eq(partida.mover_tropa(tropa.id, Vector2(-15, 0)), Recusa.NENHUMA)
	assert_almost_eq(partida.mapa.distancia_a_pe(tropa.posicao, tropa.ponto_de_defesa), 27.0711, 0.0001)
	Ajuda.rodar(partida, 200)
	var noPonto := partida.mapa.ponto_de(tropa.posicao)
	# 10 u andados: está no fim da rota 0 (na borda do castelo).
	assert_almost_eq(noPonto.distance_to(Vector2(0, -5)), 0.0, 0.0001)
	assert_almost_eq(partida.mapa.distancia_a_pe(tropa.posicao, tropa.ponto_de_defesa), 17.0711, 0.0001)
	partida.recolher_eventos()
	assert_eq(200 + _passos_ate_chegar(tropa.id, 600), 542)
	assert_eq(tropa.posicao.rota, 1)
	assert_eq(tropa.posicao.s, 10.0)


func test_nova_ordem_no_meio_do_caminho_parte_de_onde_esta() -> void:
	assert_eq(TropaNoPonto.comprar_e_mandar(partida, Fabrica.duas_infantarias(), Vector2(0, -15)), Recusa.NENHUMA)
	var tropa := partida.tropas.em_campo[0]
	Ajuda.rodar(partida, 100)
	# Na borda do castelo: com a soma de 100 passos de 0,05 a posição pode ser a do castelo
	# ou o fim da rota 0, que é o mesmo ponto.
	assert_almost_eq(partida.mapa.ponto_de(tropa.posicao).distance_to(Vector2(0, -5)), 0.0, 0.0001)
	assert_eq(partida.mover_tropa(tropa.id, Vector2(0, 0)), Recusa.NENHUMA)
	partida.recolher_eventos()
	var passos := 0
	var chegou := false
	while not chegou and passos < 300:
		partida.avancar_passo()
		passos += 1
		var longe := partida.mapa.ponto_de(tropa.posicao).distance_to(partida.mapa.portao)
		assert_lte(longe, 5.0 + 0.0001, "não passa pelo ponto antigo")
		for evento in partida.recolher_eventos():
			if evento.tipo == Evento.Tipo.TROPA_CHEGOU:
				chegou = true
	assert_eq(passos, 100)
	assert_eq(tropa.posicao.ponto, Vector2.ZERO)


func test_ordem_para_onde_a_tropa_ja_esta() -> void:
	partida.comprar_tropa(Fabrica.duas_infantarias())
	partida.recolher_eventos()
	assert_eq(partida.mover_tropa(1, Vector2(0, 0)), Recusa.NENHUMA)
	for _i in 50:
		partida.avancar_passo()
		for evento in partida.recolher_eventos():
			assert_ne(evento.tipo, Evento.Tipo.TROPA_CHEGOU)
	assert_eq(partida.tropas.em_campo[0].posicao.ponto, Vector2.ZERO)
	assert_eq(partida.registro.ordens_de_movimento, 1)


func test_toque_fora_do_mapa_vai_para_o_ponto_valido_mais_proximo() -> void:
	partida.comprar_tropa(Fabrica.duas_infantarias())
	assert_eq(partida.mover_tropa(1, Vector2(40, -40)), Recusa.NENHUMA)
	var esperado := partida.mapa.posicao_mais_proxima(Vector2(40, -40))
	var defesa := partida.tropas.em_campo[0].ponto_de_defesa
	assert_eq(defesa.rota, esperado.rota)
	assert_eq(defesa.s, esperado.s)
	assert_eq(defesa.ponto, esperado.ponto)


func test_tropa_inexistente() -> void:
	partida.comprar_tropa(Fabrica.duas_infantarias())
	var comandos := partida.comandos.size()
	assert_eq(partida.mover_tropa(99, Vector2(0, -15)), Recusa.TROPA_INEXISTENTE)
	assert_eq(partida.mover_tropa(0, Vector2(0, -15)), Recusa.TROPA_INEXISTENTE)
	assert_eq(partida.comandos.size(), comandos)
	assert_eq(partida.registro.ordens_de_movimento, 0)
	assert_eq(partida.tropas.em_campo[0].ponto_de_defesa.ponto, Vector2.ZERO)


func test_em_pausa_tatica() -> void:
	partida.comprar_tropa(Fabrica.duas_infantarias())
	var comandos := partida.comandos.size()
	partida.relogio.pausar_tatica()
	assert_eq(partida.mover_tropa(1, Vector2(0, -15)), Recusa.PAUSA)
	assert_eq(partida.mover_tropa(99, Vector2(0, -15)), Recusa.PAUSA)
	assert_eq(partida.comandos.size(), comandos)
	assert_eq(partida.registro.ordens_de_movimento, 0)
	assert_true(partida.tropas.em_campo[0].ponto_de_defesa.esta_no_castelo())


func test_partida_encerrada() -> void:
	partida.comprar_tropa(Fabrica.duas_infantarias())
	partida.relogio.pausar_tatica()
	partida.desistir()
	var comandos := partida.comandos.size()
	assert_eq(partida.mover_tropa(1, Vector2(0, -15)), Recusa.PARTIDA_ENCERRADA)
	assert_eq(partida.mover_tropa(99, Vector2(0, -15)), Recusa.PARTIDA_ENCERRADA)
	assert_eq(partida.comandos.size(), comandos)
	assert_eq(partida.registro.ordens_de_movimento, 0)


func test_o_comando_guarda_a_tropa_e_o_ponto_pedido() -> void:
	partida.comprar_tropa(Fabrica.duas_infantarias())
	partida.mover_tropa(1, Vector2(40, -40))
	var comando := partida.comandos[1]
	assert_eq(comando.nome, &"mover_tropa")
	assert_eq(comando.dados["tropa"], 1)
	assert_eq(comando.dados["x"], 40.0)
	assert_eq(comando.dados["y"], -40.0)


func test_o_registro_conta_as_ordens_aceitas() -> void:
	partida.comprar_tropa(Fabrica.duas_infantarias())
	partida.mover_tropa(1, Vector2(0, -15))
	partida.mover_tropa(1, Vector2(-15, 0))
	partida.mover_tropa(7, Vector2(-15, 0))
	assert_eq(partida.registro.ordens_de_movimento, 2)
	assert_eq(partida.registro.movimentos_da_bandeira, 0)


func test_duas_tropas_para_o_mesmo_ponto_chegam_as_duas() -> void:
	partida.comprar_tropa(Fabrica.duas_infantarias())
	partida.comprar_tropa(Fabrica.duas_infantarias())
	partida.mover_tropa(1, Vector2(0, -15))
	partida.mover_tropa(2, Vector2(0, -15))
	partida.recolher_eventos()
	var chegaram: Array[int] = []
	for _i in 400:
		partida.avancar_passo()
		for evento in partida.recolher_eventos():
			if evento.tipo == Evento.Tipo.TROPA_CHEGOU:
				chegaram.append(evento.valor)
	assert_eq(chegaram, [1, 2] as Array[int])
	assert_eq(partida.tropas.em_campo[0].posicao.s, 10.0)
	assert_eq(partida.tropas.em_campo[1].posicao.s, 10.0)
