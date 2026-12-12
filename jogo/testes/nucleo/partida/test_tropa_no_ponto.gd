extends GutTest
# O ajudante `TropaNoPonto` (#252): comprar e mandar no mesmo passo leva a tropa ao ponto pedido, na
# vaga certa, e as unidades ficam no lugar do bloco depois da chegada; parar no ponto põe uma tropa que
# já existe parada no ponto, sem ordem nem comando. Os passos e as posições abaixo são os que a tropa
# levava até o #252, quando os testes compravam a tropa para o ponto pela regra que escolhia antes o
# ponto das próximas compras (os dois caminhos foram comparados lado a lado, passo a passo, antes de a
# regra sair; ver o desenho do #252).

const Fabrica := preload("res://testes/apoio/fabrica.gd")
const TropaNoPonto := preload("res://testes/apoio/tropa_no_ponto.gd")

## Rota 0, s = 10.
const PONTO := Vector2(0, -15)
## Passos depois da chegada em que as unidades já têm de estar no lugar do bloco (a segunda tropa
## mandada ao mesmo ponto nasce no meio do portão e ainda se reagrupa 40 passos depois de chegar).
const DEPOIS_DA_CHEGADA := 80


## Onde a tropa e cada unidade estão.
func _retrato(partida: Partida, tropa: Tropa) -> String:
	var partes: Array[String] = ["tropa em %s, defende %s, vaga %d" % [
			partida.mapa.ponto_de(tropa.posicao), partida.mapa.ponto_de(tropa.ponto_de_defesa), tropa.vaga]]
	for unidade in tropa.unidades:
		partes.append("unidade %d em %s" % [unidade.id, unidade.pos])
	return "; ".join(partes)


## Roda até a chegada (ou `maximo` passos) e devolve o retrato de cada passo, o da compra primeiro, e
## no fim o passo da chegada.
func _caminho(partida: Partida, tropa: Tropa, maximo: int) -> Array[String]:
	var retratos: Array[String] = [_retrato(partida, tropa)]
	for n in maximo:
		partida.avancar_passo()
		retratos.append(_retrato(partida, tropa))
		if partida.tropas.esta_no_ponto(tropa):
			retratos.append("chegou no passo %d" % partida.relogio.passo)
			break
	return retratos


func _rodar(partida: Partida, passos: int) -> void:
	for _i in passos:
		partida.avancar_passo()


## As posições das unidades, na ordem da tropa.
func _posicoes(tropa: Tropa) -> Array[Vector2]:
	var lista: Array[Vector2] = []
	for unidade in tropa.unidades:
		lista.append(unidade.pos)
	return lista


func test_comprar_e_mandar_leva_a_tropa_ao_ponto_no_passo_300_na_vaga_0() -> void:
	var partida := Partida.new(Fabrica.fase_de_teste())
	assert_eq(TropaNoPonto.comprar_e_mandar(partida, Fabrica.duas_infantarias(), PONTO), Recusa.NENHUMA)
	var tropa := partida.tropas.em_campo[0]
	assert_eq(_posicoes(tropa), [Vector2(0.5, 0), Vector2(-0.5, 0)] as Array[Vector2], "nasce no meio do portão")
	assert_eq(tropa.ponto_de_defesa.rota, 0)
	assert_almost_eq(tropa.ponto_de_defesa.s, 10.0, 0.0001)
	assert_eq(tropa.vaga, 0)
	var caminho := _caminho(partida, tropa, 400)
	assert_eq(caminho.back(), "chegou no passo 300")
	assert_eq(partida.mapa.ponto_de(tropa.posicao), PONTO)
	_rodar(partida, DEPOIS_DA_CHEGADA)
	assert_eq(partida.mapa.ponto_de(tropa.posicao), PONTO, "fica no ponto")
	assert_eq(_posicoes(tropa), [Vector2(0.5, -15), Vector2(-0.5, -15)] as Array[Vector2], "as unidades no lugar do bloco")


## Comprar por preset e mandar a comprada faz o mesmo caminho, passo a passo, que comprar a mesma
## composição e mandar.
func test_mandar_a_comprada_depois_de_um_preset_faz_o_mesmo_caminho_que_comprar_e_mandar() -> void:
	var pelo_preset := Partida.new(Fabrica.fase_de_teste())
	assert_eq(pelo_preset.comprar_preset(1), Recusa.NENHUMA)
	assert_eq(TropaNoPonto.mandar_a_comprada(pelo_preset, PONTO), Recusa.NENHUMA)
	var montada := Partida.new(Fabrica.fase_de_teste())
	assert_eq(TropaNoPonto.comprar_e_mandar(montada, montada.tropas.composicao_do_preset(1), PONTO), Recusa.NENHUMA)
	var a := _caminho(pelo_preset, pelo_preset.tropas.em_campo[0], 400)
	var b := _caminho(montada, montada.tropas.em_campo[0], 400)
	assert_eq(a, b)
	assert_eq(a.back(), "chegou no passo 300")


## Duas tropas compradas e mandadas ao mesmo ponto, uma de cada vez: a segunda nasce no meio do portão
## (a primeira já saiu de lá), pega a vaga 1 no ponto e chega no mesmo passo. Depois da chegada, as
## unidades das duas ficam cada uma no seu lugar, uma atrás da outra na rota, e não saem dele.
## Mudou em 12/12/2026, pedido do John (#264; decisão #232): a rota não tem largura para vagas lado a
## lado; a vaga 1 fica logo atrás, na rota. Antes (6;−15) e (5;−15), depois (0,5;−12,5) e (−0,5;−12,5).
func test_a_segunda_para_o_mesmo_ponto_fica_na_vaga_1_logo_atras_da_primeira() -> void:
	var partida := Partida.new(Fabrica.fase_de_teste())
	assert_eq(TropaNoPonto.comprar_e_mandar(partida, Fabrica.duas_infantarias(), PONTO), Recusa.NENHUMA)
	assert_eq(TropaNoPonto.comprar_e_mandar(partida, Fabrica.duas_infantarias(), PONTO), Recusa.NENHUMA)
	var primeira := partida.tropas.em_campo[0]
	var segunda := partida.tropas.em_campo[1]
	assert_eq(primeira.vaga, 0)
	assert_eq(segunda.vaga, 1)
	assert_eq(_posicoes(segunda), [Vector2(0.5, 0), Vector2(-0.5, 0)] as Array[Vector2], "nasce no meio do portão")
	assert_eq(_caminho(partida, segunda, 400).back(), "chegou no passo 300")
	assert_true(partida.tropas.esta_no_ponto(primeira), "a primeira também chegou")
	var esperadas_da_primeira: Array[Vector2] = [Vector2(0.5, -15), Vector2(-0.5, -15)]
	var esperadas_da_segunda: Array[Vector2] = [Vector2(0.5, -12.5), Vector2(-0.5, -12.5)]
	for depois in [DEPOIS_DA_CHEGADA, DEPOIS_DA_CHEGADA * 2]:
		_rodar(partida, DEPOIS_DA_CHEGADA)
		assert_eq(_posicoes(primeira), esperadas_da_primeira, "a primeira, %d passos depois" % depois)
		assert_eq(_posicoes(segunda), esperadas_da_segunda, "a segunda, %d passos depois" % depois)


## O registro conta a ordem, e a lista de comandos leva a compra e a ordem, no mesmo passo.
func test_conta_uma_ordem_de_movimento_e_grava_a_compra_e_a_ordem() -> void:
	var partida := Partida.new(Fabrica.fase_de_teste())
	assert_eq(TropaNoPonto.comprar_e_mandar(partida, Fabrica.duas_infantarias(), PONTO), Recusa.NENHUMA)
	assert_eq(partida.registro.ordens_de_movimento, 1)
	assert_eq(partida.comandos_como_texto(), "0 comprar_tropa origem=montagem unidades=infantaria_de_teste,infantaria_de_teste\n0 mover_tropa tropa=1 x=0.0 y=-15.0")


func test_compra_recusada_nao_manda_ninguem() -> void:
	var partida := Partida.new(Fabrica.fase_de_teste())
	partida.economia.comida = 0
	assert_eq(TropaNoPonto.comprar_e_mandar(partida, Fabrica.duas_infantarias(), PONTO), Recusa.SEM_COMIDA)
	assert_eq(partida.tropas.em_campo.size(), 0)
	assert_eq(partida.registro.ordens_de_movimento, 0)
	assert_eq(partida.comandos.size(), 0)


func test_sem_tropa_em_campo_nao_ha_quem_mandar() -> void:
	var partida := Partida.new(Fabrica.fase_de_teste())
	assert_eq(TropaNoPonto.mandar_a_comprada(partida, PONTO), Recusa.TROPA_INEXISTENTE)
	assert_eq(partida.registro.ordens_de_movimento, 0)


## Parar no ponto: três tropas compradas por preset e paradas no mesmo ponto ficam nele, nas vagas 0, 1
## e 2, com as unidades no lugar do bloco, sem ordem nem comando a mais, e não saem de lá.
func test_parar_no_ponto_poe_as_tropas_paradas_no_ponto_nas_vagas_0_1_e_2() -> void:
	var partida := Partida.new(Fabrica.fase_de_teste())
	var destino := partida.mapa.posicao_mais_proxima(PONTO)
	for i in 3:
		assert_eq(partida.comprar_preset(0), Recusa.NENHUMA)
		var tropa := TropaNoPonto.parar_no_ponto(partida, partida.tropas.em_campo.back(), PONTO)
		assert_eq(tropa, partida.tropas.em_campo.back(), "devolve a tropa")
	var retratos: Array[String] = []
	for i in 3:
		var tropa := partida.tropas.em_campo[i]
		assert_eq(tropa.vaga, i)
		assert_eq(tropa.ponto_de_defesa.rota, destino.rota)
		assert_eq(tropa.ponto_de_defesa.s, destino.s)
		assert_true(partida.tropas.esta_no_ponto(tropa), "tropa %d no ponto" % (i + 1))
		assert_eq(PackedVector2Array(_posicoes(tropa)), partida.tropas.lugares(tropa), "tropa %d no lugar do bloco" % (i + 1))
		retratos.append(_retrato(partida, tropa))
	# Mudou em 12/12/2026, pedido do John (#264; decisão #232): antes (6;−15) e (5;−15), ao lado; depois
	# logo atrás, na rota.
	assert_eq(_posicoes(partida.tropas.em_campo[1]), [Vector2(0.5, -12.5), Vector2(-0.5, -12.5)] as Array[Vector2], "a vaga 1 logo atrás")
	assert_eq(partida.registro.ordens_de_movimento, 0)
	assert_eq(partida.comandos.size(), 3, "só as três compras")
	_rodar(partida, DEPOIS_DA_CHEGADA)
	for i in 3:
		assert_eq(_retrato(partida, partida.tropas.em_campo[i]), retratos[i], "tropa %d parada" % (i + 1))
