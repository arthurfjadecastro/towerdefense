extends GutTest
# O herói e o Favor (#277, GDD v0.11; desenho confirmado pelo John em 16/12/2026). O herói (Heitor) entra
# no começo da partida, sozinho numa tropa parada no portão, e se comanda como uma tropa; não se junta
# com outra nem evolui com a linha. Ao cair, espera `segundos_para_reviver` e então volta sozinho ao portão
# pagando `favor_para_reviver` de Favor. O Favor começa em `favor_inicial` e rende
# `renda_de_favor_por_segundo` a partir do começo da primeira onda, como a Comida e o Ouro.
# Fase de teste com o herói da `Fabrica`: vida 600, ataque 45, defesa 35, bloqueia 1; Favor 100, +1 por
# segundo, reviver a 150 depois de 60 s (1200 passos).

const Fabrica := preload("res://testes/apoio/fabrica.gd")
const Ajuda := preload("res://testes/apoio/ajuda.gd")

var partida: Partida


func before_each() -> void:
	partida = Partida.new(Fabrica.fase_com_heroi())


func _tropa_do_heroi() -> Tropa:
	return partida.heroi.tropa()


## O herói já parado na rota 0, em `s`, sem a caminhada desde o portão.
func _heroi_parado_na_rota_0(s: float) -> Tropa:
	var tropa := _tropa_do_heroi()
	var ponto := Posicao.na_rota(0, s)
	tropa.posicao = ponto.copia()
	partida.tropas.definir_ponto(tropa, ponto)
	partida.tropas.colocar_no_lugar(tropa)
	return tropa


## Derruba o herói e roda o passo em que ele cai.
func _derrubar() -> void:
	_tropa_do_heroi().unidades[0].vida = 0.0
	Ajuda.rodar(partida, 1)


func test_o_heroi_comeca_parado_no_portao_sozinho_na_tropa() -> void:
	assert_eq(partida.tropas.em_campo.size(), 1)
	var tropa := _tropa_do_heroi()
	assert_not_null(tropa)
	assert_eq(tropa.unidades.size(), 1)
	assert_true(tropa.e_heroi())
	assert_eq(tropa.unidades[0].ficha.nome, "Heitor")
	assert_eq(tropa.unidades[0].vida, 600.0)
	assert_eq(partida.mapa.ponto_de(tropa.posicao), partida.mapa.portao)
	assert_true(partida.tropas.esta_no_ponto(tropa))
	assert_eq(partida.heroi.estado, Heroi.Estado.EM_CAMPO)


func test_o_heroi_nao_vira_a_ultima_tropa_nem_entra_nos_comandos() -> void:
	assert_false(partida.tropas.tem_ultima(), "Repetir não carrega o herói")
	assert_eq(partida.comandos.size(), 0)
	assert_eq(partida.registro.tropas_compradas, 0)
	assert_eq(partida.economia.comida, 1000)


func test_a_entrada_do_heroi_avisa_a_tela() -> void:
	var eventos := partida.recolher_eventos()
	assert_eq(eventos.size(), 1)
	assert_eq(eventos[0].tipo, Evento.Tipo.TROPA_CRIADA)
	assert_eq(eventos[0].valor, _tropa_do_heroi().id)


func test_fase_sem_heroi_nao_tem_heroi() -> void:
	var sem := Partida.new(Fabrica.fase_de_teste())
	assert_eq(sem.tropas.em_campo.size(), 0)
	assert_eq(sem.heroi.estado, Heroi.Estado.SEM_HEROI)
	assert_null(sem.heroi.tropa())
	assert_eq(sem.heroi.recusa_de_reviver(), Recusa.SEM_HEROI)


func test_o_heroi_se_move_como_tropa() -> void:
	var tropa := _tropa_do_heroi()
	var destino := partida.mapa.ponto_de(Posicao.na_rota(0, 13.0))
	assert_eq(partida.mover_tropa(tropa.id, destino), Recusa.NENHUMA)
	Ajuda.rodar(partida, 2000)
	assert_true(partida.tropas.esta_no_ponto(tropa))
	Ajuda.assert_vetor(self, partida.mapa.ponto_de(tropa.posicao), destino)


func test_o_heroi_nao_se_junta_com_outra_tropa() -> void:
	partida.comprar_tropa(Fabrica.duas_infantarias())
	var outra := partida.tropas.em_campo[1]
	var heroi := _tropa_do_heroi()
	Ajuda.rodar(partida, 1)
	assert_eq(partida.juntar_tropas(outra.id, heroi.id), Recusa.HEROI_NAO_JUNTA)
	assert_eq(partida.juntar_tropas(heroi.id, outra.id), Recusa.HEROI_NAO_JUNTA)
	assert_eq(partida.comandos.size(), 1, "só a compra")


func test_a_evolucao_da_infantaria_nao_muda_o_heroi() -> void:
	partida.era = 2
	assert_eq(partida.evoluir_tropa(Fabrica.infantaria()), Recusa.NENHUMA)
	var unidade := _tropa_do_heroi().unidades[0]
	assert_eq(unidade.ficha.vida, 600.0)
	assert_eq(unidade.vida, 600.0)
	assert_eq(unidade.ficha.ataque, 45.0)


## Mudou em 16/12/2026, pedido do John: o herói bloqueia 1 (antes o teste pedia 2, do GDD §7.6, e
## ficava pendente porque o combate segura um inimigo por unidade); depois confere 1.
func test_o_heroi_bloqueia_um_inimigo() -> void:
	var tropa := _heroi_parado_na_rota_0(13.0)
	for _i in 3:
		partida.criar_inimigo(Fabrica.inimigo(), 0).s = 10.0
	Ajuda.rodar(partida, 20)
	var id := tropa.unidades[0].id
	var bloqueados := 0
	for inimigo in partida.inimigos:
		if inimigo.bloqueador == id:
			bloqueados += 1
	assert_eq(bloqueados, 1)
	assert_eq(tropa.unidades[0].ficha.bloqueio, 1)


func test_o_abate_do_heroi_conta_na_fonte_do_heroi() -> void:
	var tropa := _heroi_parado_na_rota_0(13.0)
	var ficha := Fabrica.inimigo()
	ficha.vida = 40.0
	partida.criar_inimigo(ficha, 0).s = 10.0
	Ajuda.rodar(partida, 100)
	assert_eq(partida.registro.abates, 1)
	assert_eq(partida.registro.abates_do_heroi, 1)
	assert_eq(partida.registro.dano_do_heroi, 40.0)
	assert_eq(partida.registro.abates_por_fonte, [0, 0, 0, 0] as Array[int], "o herói tem a linha dele")


func test_o_favor_comeca_no_inicial_e_so_rende_depois_da_primeira_onda() -> void:
	var fase := Fabrica.fase_com_ondas([Fabrica.onda_a(Fabrica.inimigo()), Fabrica.onda_b(Fabrica.inimigo())])
	fase.heroi = Fabrica.heroi()
	fase.favor_inicial = 100
	fase.renda_de_favor_por_segundo = 1
	var com_ondas := Partida.new(fase)
	assert_eq(com_ondas.economia.favor, 100)
	Ajuda.rodar(com_ondas, 100)
	assert_eq(com_ondas.economia.favor, 100, "sem onda, sem renda")
	com_ondas.chamar_primeira_onda()
	Ajuda.rodar(com_ondas, 19)
	assert_eq(com_ondas.economia.favor, 100)
	Ajuda.rodar(com_ondas, 1)
	assert_eq(com_ondas.economia.favor, 101)
	Ajuda.rodar(com_ondas, 180)
	assert_eq(com_ondas.economia.favor, 110)
	assert_eq(com_ondas.registro.favor_por_tempo, 10)


func test_ao_cair_o_heroi_sai_de_campo_sem_retorno_de_comida() -> void:
	partida.recolher_eventos()
	_derrubar()
	assert_eq(partida.heroi.estado, Heroi.Estado.CAIDO)
	assert_null(partida.heroi.tropa())
	assert_eq(partida.tropas.em_campo.size(), 0)
	assert_eq(partida.economia.comida, 1000)
	assert_eq(partida.registro.comida_por_retorno, 0)
	assert_eq(partida.registro.unidades_perdidas_por_linha, [0, 0, 0] as Array[int], "o herói não é unidade da linha")
	assert_eq(partida.registro.quedas_do_heroi, 1)
	var caiu := Ajuda.eventos_do_tipo(partida.recolher_eventos(), Evento.Tipo.HEROI_CAIU)
	assert_eq(caiu.size(), 1)


## Mudou em 27/12/2026, pedido do John ("deixar o ressurgimento do herói automático desde que tenha passado o tempo e
## tenha o favor necessário"): antes o jogador tocava no retrato para pagar; depois ele volta sozinho.
func test_caido_volta_sozinho_depois_da_espera_pagando_o_favor() -> void:
	var tropa := _tropa_do_heroi()
	partida.tropas.definir_ponto(tropa, Posicao.na_rota(0, 13.0))
	_derrubar()
	partida.economia.favor = 200
	assert_eq(partida.heroi.passos_para_reviver(), 1200)
	assert_eq(partida.heroi.recusa_de_reviver(), Recusa.HEROI_EM_ESPERA)
	Ajuda.rodar(partida, 1200)
	assert_eq(partida.heroi.estado, Heroi.Estado.CAIDO, "a espera inteira")
	assert_eq(partida.economia.favor, 200)
	partida.recolher_eventos()
	Ajuda.rodar(partida, 1)
	assert_eq(partida.economia.favor, 50)
	assert_eq(partida.heroi.estado, Heroi.Estado.EM_CAMPO)
	var nova := _tropa_do_heroi()
	assert_not_null(nova)
	assert_eq(nova.unidades[0].vida, 600.0)
	assert_eq(partida.mapa.ponto_de(nova.posicao), partida.mapa.portao)
	assert_eq(partida.mapa.ponto_de(nova.ponto_de_defesa), partida.mapa.portao)
	assert_eq(partida.registro.revividas_do_heroi, 1)
	assert_eq(partida.registro.favor_gasto, 150)
	assert_eq(partida.comandos.size(), 0, "não é comando do jogador")
	var eventos := partida.recolher_eventos()
	assert_eq(Ajuda.eventos_do_tipo(eventos, Evento.Tipo.TROPA_CRIADA).size(), 1)
	assert_eq(Ajuda.eventos_do_tipo(eventos, Evento.Tipo.HEROI_VOLTOU).size(), 1)


func test_sem_o_favor_espera_ate_ele_chegar() -> void:
	_derrubar()
	Ajuda.rodar(partida, 1300)
	assert_eq(partida.heroi.recusa_de_reviver(), Recusa.SEM_FAVOR, "100 de Favor não paga 150")
	assert_eq(partida.heroi.estado, Heroi.Estado.CAIDO)
	partida.economia.favor = 150
	Ajuda.rodar(partida, 1)
	assert_eq(partida.heroi.estado, Heroi.Estado.EM_CAMPO)
	assert_eq(partida.economia.favor, 0)


func test_em_campo_o_favor_nao_se_gasta() -> void:
	partida.economia.favor = 500
	Ajuda.rodar(partida, 40)
	assert_eq(partida.economia.favor, 500)


func test_na_pausa_ele_nao_volta() -> void:
	_derrubar()
	Ajuda.rodar(partida, 1200)
	partida.economia.favor = 500
	partida.relogio.pausar_tatica()
	partida.avancar(1.0)
	assert_eq(partida.heroi.estado, Heroi.Estado.CAIDO)
	assert_eq(partida.economia.favor, 500)


func test_cair_de_novo_conta_de_novo() -> void:
	_derrubar()
	partida.economia.favor = 150
	Ajuda.rodar(partida, 1201)
	_derrubar()
	assert_eq(partida.registro.quedas_do_heroi, 2)
	assert_eq(partida.heroi.passos_para_reviver(), 1200)


# A regeneração (pedido do John em 17/12/2026, regra nova): o herói em campo recupera
# `regeneracao_por_segundo` de vida por segundo, também lutando, até a vida cheia; caído, não.
func _com_regeneracao(por_segundo: float) -> void:
	var fase := Fabrica.fase_com_heroi()
	fase.heroi.regeneracao_por_segundo = por_segundo
	partida = Partida.new(fase)


func test_o_heroi_ferido_regenera_a_cada_segundo() -> void:
	_com_regeneracao(10.0)
	var unidade := _tropa_do_heroi().unidades[0]
	unidade.vida = 300.0
	Ajuda.rodar(partida, Relogio.PASSOS_POR_SEGUNDO)
	assert_almost_eq(unidade.vida, 310.0, 0.001, "10 de vida em 1 s")
	Ajuda.rodar(partida, Relogio.PASSOS_POR_SEGUNDO * 2)
	assert_almost_eq(unidade.vida, 330.0, 0.001, "mais 20 em 2 s")


func test_a_regeneracao_para_na_vida_cheia() -> void:
	_com_regeneracao(10.0)
	var unidade := _tropa_do_heroi().unidades[0]
	unidade.vida = 598.0
	Ajuda.rodar(partida, Relogio.PASSOS_POR_SEGUNDO)
	assert_eq(unidade.vida, 600.0)


func test_sem_regeneracao_na_ficha_a_vida_nao_volta() -> void:
	var unidade := _tropa_do_heroi().unidades[0]
	unidade.vida = 300.0
	Ajuda.rodar(partida, Relogio.PASSOS_POR_SEGUNDO)
	assert_eq(unidade.vida, 300.0)


func test_caido_nao_regenera_e_volta_com_a_vida_cheia() -> void:
	_com_regeneracao(10.0)
	_derrubar()
	assert_eq(partida.heroi.estado, Heroi.Estado.CAIDO)
	assert_null(_tropa_do_heroi())
	partida.economia.favor = 150
	Ajuda.rodar(partida, Relogio.passos_de(60.0) + 1)
	assert_eq(_tropa_do_heroi().unidades[0].vida, 600.0)


# A cura no castelo (pedido do John em 23/12/2026, #295, regra nova): parado num ponto do castelo, o herói
# recupera `regeneracao_no_castelo` por segundo no lugar da `regeneracao_por_segundo`; andando ou parado numa
# rota, vale a de sempre. Sem o valor na ficha (0), o castelo não muda nada.
func _com_cura_no_castelo(por_segundo: float, no_castelo: float) -> Unidade:
	var fase := Fabrica.fase_com_heroi()
	fase.heroi.regeneracao_por_segundo = por_segundo
	fase.heroi.regeneracao_no_castelo = no_castelo
	partida = Partida.new(fase)
	var unidade := _tropa_do_heroi().unidades[0]
	unidade.vida = 300.0
	return unidade


func test_parado_no_castelo_o_heroi_recupera_a_cura_do_castelo() -> void:
	var unidade := _com_cura_no_castelo(4.0, 20.0)
	Ajuda.rodar(partida, Relogio.PASSOS_POR_SEGUNDO)
	assert_almost_eq(unidade.vida, 320.0, 0.001, "20 em 1 s, e não 24: uma no lugar da outra")


func test_a_cura_do_castelo_para_na_vida_cheia() -> void:
	var unidade := _com_cura_no_castelo(4.0, 20.0)
	unidade.vida = 595.0
	Ajuda.rodar(partida, Relogio.PASSOS_POR_SEGUNDO)
	assert_eq(unidade.vida, 600.0)


func test_parado_numa_rota_o_heroi_recupera_so_a_de_sempre() -> void:
	var unidade := _com_cura_no_castelo(4.0, 20.0)
	_heroi_parado_na_rota_0(13.0)
	Ajuda.rodar(partida, Relogio.PASSOS_POR_SEGUNDO)
	assert_almost_eq(unidade.vida, 304.0, 0.001)


func test_andando_o_heroi_recupera_so_a_de_sempre_mesmo_a_caminho_do_castelo() -> void:
	var unidade := _com_cura_no_castelo(4.0, 20.0)
	var tropa := _heroi_parado_na_rota_0(13.0)
	assert_eq(partida.mover_tropa(tropa.id, partida.mapa.portao), Recusa.NENHUMA)
	Ajuda.rodar(partida, Relogio.PASSOS_POR_SEGUNDO)
	assert_false(partida.tropas.esta_no_ponto(tropa), "ainda a caminho")
	assert_almost_eq(unidade.vida, 304.0, 0.001)


func test_sem_a_cura_do_castelo_na_ficha_vale_a_de_sempre_no_castelo() -> void:
	var unidade := _com_cura_no_castelo(4.0, 0.0)
	Ajuda.rodar(partida, Relogio.PASSOS_POR_SEGUNDO)
	assert_almost_eq(unidade.vida, 304.0, 0.001)


func test_ao_chegar_ao_castelo_a_cura_passa_a_ser_a_do_castelo() -> void:
	var unidade := _com_cura_no_castelo(4.0, 20.0)
	var tropa := _heroi_parado_na_rota_0(13.0)
	partida.mover_tropa(tropa.id, partida.mapa.portao)
	Ajuda.rodar(partida, 2000)
	assert_true(partida.tropas.esta_no_ponto(tropa), "chegou")
	unidade.vida = 300.0
	Ajuda.rodar(partida, Relogio.PASSOS_POR_SEGUNDO)
	assert_almost_eq(unidade.vida, 320.0, 0.001)
