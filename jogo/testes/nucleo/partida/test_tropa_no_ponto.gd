extends GutTest
# O ajudante `TropaNoPonto` (#252): comprar e mandar no mesmo passo leva a tropa ao mesmo lugar, no
# mesmo passo de chegada, que "mover a bandeira e comprar" levava. Os testes deixaram de usar a
# bandeira como atalho para pôr uma tropa num ponto; enquanto a regra da bandeira existe, este arquivo
# compara os dois caminhos lado a lado (a metade da bandeira sai junto com a regra).

const Fabrica := preload("res://testes/apoio/fabrica.gd")
const TropaNoPonto := preload("res://testes/apoio/tropa_no_ponto.gd")

## Rota 0, s = 10.
const PONTO := Vector2(0, -15)


## Onde a tropa e cada unidade estão: o retrato que os dois caminhos têm de dar igual.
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


func test_comprar_e_mandar_faz_o_mesmo_caminho_que_mover_a_bandeira_e_comprar() -> void:
	var pela_bandeira := Partida.new(Fabrica.fase_de_teste())
	assert_eq(pela_bandeira.mover_bandeira(PONTO), Recusa.NENHUMA)
	assert_eq(pela_bandeira.comprar_tropa(Fabrica.duas_infantarias()), Recusa.NENHUMA)
	var mandada := Partida.new(Fabrica.fase_de_teste())
	assert_eq(TropaNoPonto.comprar_e_mandar(mandada, Fabrica.duas_infantarias(), PONTO), Recusa.NENHUMA)
	var a := _caminho(pela_bandeira, pela_bandeira.tropas.em_campo[0], 400)
	var b := _caminho(mandada, mandada.tropas.em_campo[0], 400)
	assert_eq(b, a)
	assert_eq(b.back(), "chegou no passo 300")


func test_mandar_a_comprada_depois_de_um_preset_faz_o_mesmo_caminho() -> void:
	var pela_bandeira := Partida.new(Fabrica.fase_de_teste())
	assert_eq(pela_bandeira.mover_bandeira(PONTO), Recusa.NENHUMA)
	assert_eq(pela_bandeira.comprar_preset(1), Recusa.NENHUMA)
	var mandada := Partida.new(Fabrica.fase_de_teste())
	assert_eq(mandada.comprar_preset(1), Recusa.NENHUMA)
	assert_eq(TropaNoPonto.mandar_a_comprada(mandada, PONTO), Recusa.NENHUMA)
	var a := _caminho(pela_bandeira, pela_bandeira.tropas.em_campo[0], 400)
	var b := _caminho(mandada, mandada.tropas.em_campo[0], 400)
	assert_eq(b, a)


## Duas tropas para o mesmo ponto, compradas e mandadas uma de cada vez: a segunda pega a vaga 1 no
## ponto e a tropa faz o mesmo caminho e chega no mesmo passo. As unidades, não: pela bandeira ela
## nascia já na vaga 1 (ao lado do portão); comprada e mandada, nasce na vaga 0 do portão (a primeira
## já saiu de lá) e as unidades vão para a vaga 1 andando. Por isso os testes com mais de uma tropa
## para o mesmo ponto conferem os números deles depois da troca.
func test_a_segunda_para_o_mesmo_ponto_faz_o_mesmo_caminho_mas_as_unidades_nascem_no_meio_do_portao() -> void:
	var pela_bandeira := Partida.new(Fabrica.fase_de_teste())
	assert_eq(pela_bandeira.mover_bandeira(PONTO), Recusa.NENHUMA)
	assert_eq(pela_bandeira.comprar_tropa(Fabrica.duas_infantarias()), Recusa.NENHUMA)
	assert_eq(pela_bandeira.comprar_tropa(Fabrica.duas_infantarias()), Recusa.NENHUMA)
	var mandada := Partida.new(Fabrica.fase_de_teste())
	assert_eq(TropaNoPonto.comprar_e_mandar(mandada, Fabrica.duas_infantarias(), PONTO), Recusa.NENHUMA)
	assert_eq(TropaNoPonto.comprar_e_mandar(mandada, Fabrica.duas_infantarias(), PONTO), Recusa.NENHUMA)
	var a := pela_bandeira.tropas.em_campo[1]
	var b := mandada.tropas.em_campo[1]
	assert_eq(b.vaga, 1)
	assert_eq(b.vaga, a.vaga)
	assert_eq(b.unidades[0].pos, Vector2(0.5, 0), "no meio do portão")
	assert_eq(a.unidades[0].pos, Vector2(6.0, 0), "pela bandeira, na vaga do lado")
	for n in 400:
		pela_bandeira.avancar_passo()
		mandada.avancar_passo()
		assert_eq(mandada.mapa.ponto_de(b.posicao), pela_bandeira.mapa.ponto_de(a.posicao), "passo %d" % (n + 1))
		assert_eq(mandada.tropas.esta_no_ponto(b), pela_bandeira.tropas.esta_no_ponto(a), "passo %d" % (n + 1))


## O registro conta a ordem no lugar do movimento da bandeira, e a lista de comandos leva a compra e a
## ordem, no mesmo passo.
func test_conta_uma_ordem_de_movimento_e_grava_a_compra_e_a_ordem() -> void:
	var partida := Partida.new(Fabrica.fase_de_teste())
	assert_eq(TropaNoPonto.comprar_e_mandar(partida, Fabrica.duas_infantarias(), PONTO), Recusa.NENHUMA)
	assert_eq(partida.registro.ordens_de_movimento, 1)
	assert_eq(partida.registro.movimentos_da_bandeira, 0)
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


## Os testes da tela punham a tropa comprada parada no ponto da bandeira (posição = ponto de defesa e
## unidades no lugar). Parar no ponto dá o mesmo lugar, o mesmo ponto e as mesmas vagas, também com três
## tropas no mesmo ponto, sem ordem nem comando a mais.
func test_parar_no_ponto_da_o_mesmo_que_comprar_com_a_bandeira_e_por_no_ponto() -> void:
	var pela_bandeira := Partida.new(Fabrica.fase_de_teste())
	assert_eq(pela_bandeira.mover_bandeira(PONTO), Recusa.NENHUMA)
	var parada := Partida.new(Fabrica.fase_de_teste())
	for i in 3:
		assert_eq(pela_bandeira.comprar_preset(0), Recusa.NENHUMA)
		var a: Tropa = pela_bandeira.tropas.em_campo.back()
		a.posicao = a.ponto_de_defesa.copia()
		pela_bandeira.tropas.colocar_no_lugar(a)
		assert_eq(parada.comprar_preset(0), Recusa.NENHUMA)
		var b := TropaNoPonto.parar_no_ponto(parada, parada.tropas.em_campo.back(), PONTO)
		assert_eq(b, parada.tropas.em_campo.back(), "devolve a tropa")
	for i in 3:
		assert_eq(_retrato(parada, parada.tropas.em_campo[i]), _retrato(pela_bandeira, pela_bandeira.tropas.em_campo[i]), "tropa %d" % (i + 1))
	assert_true(parada.tropas.esta_no_ponto(parada.tropas.em_campo[2]))
	assert_eq(parada.tropas.em_campo[2].vaga, 2)
	assert_eq(parada.registro.ordens_de_movimento, 0)
	assert_eq(parada.comandos.size(), 3, "só as três compras")
