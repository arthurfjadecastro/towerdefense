extends GutTest
# Contra-ataque (#237, pedido do John, entrou na execução em 12/12/2026): o arqueiro inimigo que acerta
# uma unidade de longe é revidado pelo jogo, sem ordem do jogador. Só quem tem corpo a corpo (infantaria,
# cavalaria e o herói); nunca sai da própria rota; tropa em marcha não reage; quem já luta corpo a corpo
# não larga quem bloqueia; uma ordem nova do jogador interrompe.
# Mudou em 15/12/2026, pedido do John (#280; GDD v0.11, §11.4 e §11.2: "Depois do contra-ataque, a tropa
# volta ao ponto de defesa"): antes, morto o atacante, a tropa ficava onde a luta terminou; depois voltava
# ao ponto de defesa de antes (`Tropa.ponto_de_volta`).
# Mudou em 16/12/2026, pedido do John (#280; decisões #290 e #292): contra-ataque só da unidade atingida e
# mira distribuída do arqueiro inimigo. Antes, a tropa inteira marchava até o arqueiro (a ordem de ataque
# dada pelo jogo, com `alvo_do_contra_ataque` e `ponto_de_volta`) e voltava ao ponto de defesa; depois, só a
# unidade corpo a corpo atingida sai do bloco, vai até ele pela rota, luta e volta pela rota ao lugar dela
# (`Unidade.contra_ataque` e `Unidade.voltando`), e a tropa fica parada no ponto de defesa o tempo todo.
# A ordem de ataque do jogador na tropa não impede a unidade de ir. A tropa em marcha não contra-ataca.
#
# Rota 0 reta de (0,-25) a (0,-5); rota 1 de (-25,0) a (-5,0). Arqueiro inimigo: raio 7, flecha de
# 1 u por passo. Tropa parada na rota 0, s = 10 (ponto (0,-15)). O arqueiro que nasce em s = 0 para
# em s = 3,05 e atira na chamada 62; a flecha chega na 68 (contas em test_arqueiro_inimigo.gd).

const Fabrica := preload("res://testes/apoio/fabrica.gd")
const Ajuda := preload("res://testes/apoio/ajuda.gd")

var partida: Partida


func before_each() -> void:
	partida = Partida.new(Fabrica.fase_de_teste())


func _ficha_do_arqueiro(vida := 100.0) -> FichaUnidade:
	var ficha := Fabrica.inimigo()
	ficha.id = &"arqueiro_inimigo_de_teste"
	ficha.linha = FichaUnidade.Linha.ARQUEIRO
	ficha.a_distancia = true
	ficha.bloqueio = 0
	ficha.raio = 7.0
	ficha.intervalo = 1.2
	ficha.velocidade_do_projetil = 20.0
	ficha.vida = vida
	return ficha


func _arqueiro_inimigo(rota := 0) -> Inimigo:
	return partida.criar_inimigo(_ficha_do_arqueiro(), rota)


## Infantaria de vida 1000: aguenta as flechas e os golpes da cena sem morrer.
func _duas_infantarias_fortes() -> Array[FichaUnidade]:
	var forte := Fabrica.infantaria()
	forte.vida = 1000.0
	return Fabrica.lista([forte, forte])


## Uma tropa de infantaria forte parada na rota 0, em `s`.
func _tropa_forte(s := 10.0) -> Tropa:
	return Fabrica.tropa_parada_na_rota_0(partida, s, _duas_infantarias_fortes())


## Roda até o inimigo sair de campo (morto ou chegado ao portão); falso se não saiu em `maximo` passos.
func _ate_sair(inimigo: Inimigo, maximo := 3000) -> bool:
	for _i in maximo:
		partida.avancar_passo()
		if not partida.inimigos.has(inimigo):
			return true
	return false


## Roda até a primeira flecha do arqueiro chegar numa unidade (a chamada 68 na cena padrão).
func _ate_a_flechada(maximo := 300) -> bool:
	for _i in maximo:
		partida.avancar_passo()
		for evento in partida.recolher_eventos():
			if evento.tipo == Evento.Tipo.UNIDADE_ATINGIDA_DE_LONGE:
				return true
	return false


## Roda até a unidade ter este inimigo como alvo (o bloqueio ou a ajuda); falso se não teve em `maximo`.
func _ate_lutar_com(unidade: Unidade, inimigo: Inimigo, maximo := 2000) -> bool:
	for _i in maximo:
		partida.avancar_passo()
		if unidade.alvo == inimigo.id:
			return true
	return false


## Roda até a unidade estar no lugar dela no bloco; falso se não chegou em `maximo` passos.
func _ate_o_lugar(tropa: Tropa, unidade: Unidade, maximo := 1000) -> bool:
	var indice := tropa.unidades.find(unidade)
	for _i in maximo:
		if unidade.pos == partida.tropas.lugares(tropa)[indice]:
			return true
		partida.avancar_passo()
	return unidade.pos == partida.tropas.lugares(tropa)[indice]


## A unidade da tropa que persegue um arqueiro; nula se nenhuma.
func _quem_foi(tropa: Tropa) -> Unidade:
	for unidade in tropa.unidades:
		if unidade.contra_ataque != 0:
			return unidade
	return null


## Quantas unidades da tropa perseguem algum arqueiro.
func _quantas_foram(tropa: Tropa) -> int:
	var total := 0
	for unidade in tropa.unidades:
		if unidade.contra_ataque != 0:
			total += 1
	return total


func _distancia_da_linha(rota: int, ponto: Vector2) -> float:
	var r := partida.mapa.rotas[rota]
	return ponto.distance_to(r.ponto_em(r.s_mais_proximo(ponto)))


## A tropa não saiu do ponto de defesa: ponto, posição e ordem de ataque iguais ao de antes.
func _assert_tropa_parada_em(tropa: Tropa, s: float) -> void:
	assert_true(tropa.esta_no_ponto(partida.mapa), "a tropa continua parada no ponto")
	assert_eq(tropa.ponto_de_defesa.rota, 0)
	assert_almost_eq(tropa.ponto_de_defesa.s, s, 0.0001, "o ponto de defesa não muda")
	assert_almost_eq(tropa.posicao.s, s, 0.0001, "a posição não muda")


func test_so_a_unidade_atingida_sai_do_bloco_e_a_tropa_fica_parada_no_ponto() -> void:
	var tropa := _tropa_forte()
	var lugares := partida.tropas.lugares(tropa)
	var arqueiro := _arqueiro_inimigo()
	assert_eq(tropa.unidades[0].contra_ataque, 0, "sem flechada, ninguém persegue")
	assert_true(_ate_a_flechada())
	assert_eq(tropa.unidades[0].contra_ataque, arqueiro.id, "a atingida, a de menor id, persegue")
	assert_eq(tropa.unidades[1].contra_ataque, 0, "a outra fica")
	Ajuda.rodar(partida, 30)
	assert_gt(tropa.unidades[0].pos.distance_to(lugares[0]), 0.5, "a atingida saiu do lugar")
	Ajuda.assert_vetor(self, tropa.unidades[1].pos, lugares[1])
	_assert_tropa_parada_em(tropa, 10.0)
	assert_eq(tropa.alvo_da_ordem, 0)
	var depois := partida.tropas.lugares(tropa)
	Ajuda.assert_vetor(self, depois[0], lugares[0])
	Ajuda.assert_vetor(self, depois[1], lugares[1])
	assert_true(partida.comandos.is_empty(), "não é comando do jogador")
	assert_eq(partida.registro.ordens_de_movimento, 0, "nem ordem de movimento")


## Mudou em 13/12/2026, pedido do John (#264): antes a tropa seguia o arqueiro que continua atirando.
## Mudou em 15/12/2026, pedido do John (#280): antes, morto o arqueiro, a tropa ficava onde a luta
## terminou; depois voltava ao ponto de defesa de antes.
## Mudou em 16/12/2026, pedido do John (#280; decisões #290 e #292): depois, só a unidade atingida vai
## (pela rota), bloqueia, mata e volta exatamente ao lugar dela no bloco, com a tropa parada o tempo todo.
func test_a_unidade_vai_bloqueia_mata_e_volta_ao_lugar_dela() -> void:
	var tropa := _tropa_forte()
	var arqueiro := _arqueiro_inimigo()
	assert_true(_ate_a_flechada())
	var atingida := _quem_foi(tropa)
	assert_not_null(atingida)
	var indice := tropa.unidades.find(atingida)
	var lugar := partida.tropas.lugares(tropa)[indice]
	assert_true(_ate_lutar_com(atingida, arqueiro), "chegou ao arqueiro")
	assert_eq(arqueiro.bloqueador, atingida.id, "e o bloqueia")
	_assert_tropa_parada_em(tropa, 10.0)
	assert_true(_ate_sair(arqueiro), "o arqueiro morreu")
	assert_eq(partida.vidas, 20, "morto, não chegou ao portão")
	_assert_tropa_parada_em(tropa, 10.0)
	assert_gt(atingida.pos.distance_to(lugar), 1.0, "ela está longe do lugar quando ele morre")
	partida.avancar_passo()
	assert_true(atingida.voltando, "acabada a luta, ela volta")
	assert_eq(atingida.contra_ataque, 0)
	assert_true(_ate_o_lugar(tropa, atingida), "e chega exatamente ao lugar dela")
	Ajuda.rodar(partida, 2)
	assert_false(atingida.voltando, "chegando, a volta acaba")
	Ajuda.rodar(partida, 100)
	Ajuda.assert_vetor(self, atingida.pos, lugar)
	_assert_tropa_parada_em(tropa, 10.0)
	assert_true(partida.comandos.is_empty(), "nenhum comando do jogador")
	assert_eq(partida.registro.ordens_de_movimento, 0, "nem ordem de movimento")


func test_tropa_so_de_arqueiros_nao_sai_do_ponto() -> void:
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0, [Fabrica.arqueiro(), Fabrica.arqueiro()])
	_arqueiro_inimigo()
	assert_true(_ate_a_flechada())
	assert_eq(_quantas_foram(tropa), 0, "o arqueiro do jogador atingido não sai do lugar")
	assert_eq(tropa.alvo_da_ordem, 0)
	_assert_tropa_parada_em(tropa, 10.0)


func test_o_arqueiro_do_jogador_atingido_nao_contra_ataca_nem_na_tropa_mista() -> void:
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0, [Fabrica.infantaria(), Fabrica.arqueiro()])
	var atirador := _arqueiro_inimigo()
	atirador.s = 3.0
	assert_false(partida.tropas.contra_atacar(tropa.unidades[1], atirador, partida.inimigos), "o arqueiro fica")
	assert_eq(tropa.unidades[1].contra_ataque, 0)
	assert_true(partida.tropas.contra_atacar(tropa.unidades[0], atirador, partida.inimigos), "a infantaria vai")
	assert_eq(tropa.unidades[0].contra_ataque, atirador.id)


func test_atacante_de_outra_rota_nao_tira_a_unidade_da_rota() -> void:
	# A tropa perto do fim da rota 0 e o arqueiro no fim da rota 1: os dois fins ficam a 7,07 u.
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 19.0)
	var arqueiro := _arqueiro_inimigo(1)
	arqueiro.s = 16.0
	assert_true(_ate_a_flechada())
	assert_eq(_quantas_foram(tropa), 0)
	_assert_tropa_parada_em(tropa, 19.0)


## Mudou em 18/12/2026, pedido de John (defesa do castelo): o arqueiro que invadiu a área do castelo ou
## está na borda da rota tira a tropa inteira do castelo (`test_defesa_do_castelo.gd`); este, parado longe
## na rota (s perto de 15, a borda começa em 17), continua não tirando. O teste não muda; antes
## `test_tropa_no_castelo_nao_contra_ataca`.
func test_tropa_no_castelo_nao_contra_ataca_o_arqueiro_longe_na_rota() -> void:
	var tropa := Fabrica.tropa_parada(partida, Fabrica.duas_infantarias(), Posicao.no_castelo(Vector2(0, -3)))
	var arqueiro := _arqueiro_inimigo()
	arqueiro.s = 13.0
	assert_true(_ate_a_flechada())
	assert_eq(_quantas_foram(tropa), 0)
	assert_true(tropa.ponto_de_defesa.esta_no_castelo())


func test_unidade_em_luta_corpo_a_corpo_nao_larga_quem_bloqueia() -> void:
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0)
	var preso := partida.criar_inimigo(Fabrica.inimigo(0.0), 0)
	preso.s = 9.5
	preso.vida = 100000.0
	_arqueiro_inimigo()
	assert_true(_ate_a_flechada())
	assert_ne(preso.bloqueador, 0, "a luta continua")
	assert_eq(_quantas_foram(tropa), 0, "quem bloqueia ou ajuda não larga a luta")
	_assert_tropa_parada_em(tropa, 10.0)


func test_unidade_que_persegue_nao_entra_na_distribuicao_de_bloqueios() -> void:
	var tropa := _tropa_forte()
	_arqueiro_inimigo()
	assert_true(_ate_a_flechada())
	var atingida := _quem_foi(tropa)
	var outra := tropa.unidades[1] if atingida == tropa.unidades[0] else tropa.unidades[0]
	var ficha := Fabrica.inimigo(0.0)
	ficha.vida = 100000.0
	var livre := partida.criar_inimigo(ficha, 0)
	livre.s = 9.0
	partida.avancar_passo()
	assert_eq(livre.bloqueador, outra.id, "quem está no bloco o bloqueia, não a que persegue o arqueiro")
	assert_eq(atingida.contra_ataque != 0, true, "ela segue dedicada ao arqueiro")


func test_atingida_com_a_tropa_em_marcha_nao_persegue() -> void:
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 14.0, _duas_infantarias_fortes())
	assert_eq(partida.mover_tropa(tropa.id, Vector2(0, -17)), Recusa.NENHUMA, "a caminho de s = 8")
	_arqueiro_inimigo()
	assert_true(_ate_a_flechada())
	assert_false(partida.tropas.esta_no_ponto(tropa), "ainda em marcha quando a flecha chega")
	assert_eq(_quantas_foram(tropa), 0, "tropa em marcha não contra-ataca")


func test_com_a_ordem_de_mover_a_unidade_larga_a_perseguicao_e_acompanha_a_tropa() -> void:
	var tropa := _tropa_forte()
	var arqueiro := _arqueiro_inimigo()
	assert_true(_ate_a_flechada())
	var atingida := _quem_foi(tropa)
	Ajuda.rodar(partida, 40)
	assert_eq(partida.mover_tropa(tropa.id, Vector2(0, -20)), Recusa.NENHUMA)
	assert_eq(atingida.contra_ataque, 0, "a ordem do jogador vale mais")
	assert_false(atingida.voltando)
	arqueiro.vida = 0.0
	Ajuda.rodar(partida, 400)
	assert_false(partida.inimigos.has(arqueiro))
	assert_true(tropa.esta_no_ponto(partida.mapa))
	assert_almost_eq(tropa.ponto_de_defesa.s, 5.0, 0.0001, "fica onde o jogador mandou")
	var lugares := partida.tropas.lugares(tropa)
	for i in tropa.unidades.size():
		Ajuda.assert_vetor(self, tropa.unidades[i].pos, lugares[i])


func test_a_ordem_de_ataque_do_jogador_apaga_a_perseguicao() -> void:
	var tropa := _tropa_forte()
	var arqueiro := _arqueiro_inimigo()
	assert_true(_ate_a_flechada())
	var atingida := _quem_foi(tropa)
	assert_eq(partida.atacar_inimigo(tropa.id, arqueiro.id), Recusa.NENHUMA)
	assert_eq(atingida.contra_ataque, 0)
	assert_false(atingida.voltando)


func test_a_juncao_apaga_a_perseguicao() -> void:
	var tropa := _tropa_forte()
	var outra := Fabrica.tropa_parada_na_rota_0(partida, 14.0)
	_arqueiro_inimigo()
	assert_true(_ate_a_flechada())
	var atingida := _quem_foi(tropa)
	assert_eq(partida.juntar_tropas(tropa.id, outra.id), Recusa.NENHUMA)
	assert_eq(atingida.contra_ataque, 0, "a ordem do jogador apaga a perseguição")
	assert_false(atingida.voltando)


func test_a_volta_pela_rota_tambem_acaba_com_a_ordem_do_jogador() -> void:
	var tropa := _tropa_forte()
	var arqueiro := _arqueiro_inimigo()
	assert_true(_ate_a_flechada())
	var atingida := _quem_foi(tropa)
	assert_true(_ate_sair(arqueiro))
	partida.avancar_passo()
	assert_true(atingida.voltando)
	assert_eq(partida.mover_tropa(tropa.id, Vector2(0, -20)), Recusa.NENHUMA)
	assert_false(atingida.voltando, "a ordem do jogador apaga a volta")


## Ordem de ataque do jogador viva na tropa (alvo noutra rota): ela não impede a unidade de ir, e a ordem
## continua onde estava.
func test_ordem_de_ataque_do_jogador_nao_impede_a_unidade_de_ir() -> void:
	var tropa := _tropa_forte()
	var alvo := partida.criar_inimigo(Fabrica.inimigo(0.0), 1)
	tropa.alvo_da_ordem = alvo.id
	var arqueiro := _arqueiro_inimigo()
	assert_true(_ate_a_flechada())
	assert_eq(_quem_foi(tropa).contra_ataque, arqueiro.id, "a unidade vai")
	assert_eq(tropa.alvo_da_ordem, alvo.id, "a ordem do jogador fica como estava")
	_assert_tropa_parada_em(tropa, 10.0)


## O alvo da ordem atira de longe: a tropa parada no ponto de encontro não anda; a unidade atingida vai.
func test_o_alvo_da_ordem_atirando_de_longe_atrai_so_a_unidade_atingida() -> void:
	var tropa := _tropa_forte()
	var arqueiro := _arqueiro_inimigo()
	tropa.alvo_da_ordem = arqueiro.id
	assert_true(_ate_a_flechada())
	assert_eq(tropa.alvo_da_ordem, arqueiro.id)
	assert_eq(_quantas_foram(tropa), 1, "só uma sai")
	_assert_tropa_parada_em(tropa, 10.0)


## Da revisão: o arqueiro morto no mesmo passo em que a flecha dele chega não puxa ninguém. Depois da
## chamada 67, uma flecha de 1000 lançada do lugar dele chega nele na 68, junto com a dele na tropa.
func test_atirador_morto_no_passo_da_flecha_nao_puxa_a_unidade() -> void:
	var tropa := _tropa_forte()
	var arqueiro := _arqueiro_inimigo()
	Ajuda.rodar(partida, 67)
	partida.projeteis.lancar(partida.mapa.ponto_do(arqueiro), arqueiro.id, 1000.0, Fonte.Tipo.TORRE, 20.0)
	assert_true(_ate_a_flechada(1))
	assert_false(partida.inimigos.has(arqueiro), "morreu na 68")
	assert_eq(_quantas_foram(tropa), 0)


func test_a_partida_com_contra_ataque_se_repete_igual() -> void:
	var tropa := _tropa_forte()
	_arqueiro_inimigo()
	Ajuda.rodar(partida, 600)
	var de_novo := Partida.new(Fabrica.fase_de_teste())
	var tropa_de_novo := Fabrica.tropa_parada_na_rota_0(de_novo, 10.0, _duas_infantarias_fortes())
	de_novo.criar_inimigo(_ficha_do_arqueiro(), 0)
	Ajuda.rodar(de_novo, 600)
	assert_eq(de_novo.inimigos.size(), partida.inimigos.size())
	for i in tropa.unidades.size():
		Ajuda.assert_vetor(self, tropa_de_novo.unidades[i].pos, tropa.unidades[i].pos)
		assert_eq(tropa_de_novo.unidades[i].vida, tropa.unidades[i].vida)


## O primeiro arqueiro vale até morrer ou sair: a flechada de outro não troca a perseguição.
func test_o_primeiro_arqueiro_vale_ate_morrer_ou_sair_de_campo() -> void:
	var tropa := _tropa_forte()
	var primeiro := _arqueiro_inimigo()
	primeiro.s = 3.0
	var segundo := _arqueiro_inimigo()
	segundo.s = 2.0
	var atingida := tropa.unidades[0]
	assert_true(partida.tropas.contra_atacar(atingida, primeiro, partida.inimigos))
	assert_false(partida.tropas.contra_atacar(atingida, segundo, partida.inimigos), "o primeiro continua valendo")
	assert_eq(atingida.contra_ataque, primeiro.id)
	partida.inimigos.erase(primeiro)
	assert_true(partida.tropas.contra_atacar(atingida, segundo, partida.inimigos), "morto o primeiro, vale o segundo")
	assert_eq(atingida.contra_ataque, segundo.id)


func test_a_que_volta_pela_rota_e_atingida_de_novo_e_sai_outra_vez() -> void:
	var tropa := _tropa_forte()
	var atirador := _arqueiro_inimigo()
	atirador.s = 3.0
	var atingida := tropa.unidades[0]
	atingida.voltando = true
	assert_true(partida.tropas.contra_atacar(atingida, atirador, partida.inimigos))
	assert_false(atingida.voltando, "sai de novo")
	assert_eq(atingida.contra_ataque, atirador.id)


func test_quem_vai_juntar_nao_contra_ataca_nem_quem_ja_esta_em_luta() -> void:
	var tropa := _tropa_forte()
	var atirador := _arqueiro_inimigo()
	atirador.s = 3.0
	tropa.juntar_com = 99
	assert_false(partida.tropas.contra_atacar(tropa.unidades[0], atirador, partida.inimigos), "junção pendente")
	tropa.juntar_com = 0
	tropa.unidades[0].alvo = 77
	assert_false(partida.tropas.contra_atacar(tropa.unidades[0], atirador, partida.inimigos), "em luta")
	tropa.unidades[0].alvo = 0
	tropa.unidades[0].vida = 0.0
	assert_false(partida.tropas.contra_atacar(tropa.unidades[0], atirador, partida.inimigos), "morta")


func test_o_heroi_numa_rota_tambem_contra_ataca() -> void:
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0, [Fabrica.heroi()])
	assert_true(tropa.e_heroi())
	var arqueiro := _arqueiro_inimigo()
	assert_true(_ate_a_flechada())
	var heroi := tropa.unidades[0]
	assert_eq(heroi.contra_ataque, arqueiro.id, "o herói vai")
	_assert_tropa_parada_em(tropa, 10.0)
	var lugar := partida.tropas.lugares(tropa)[0]
	assert_true(_ate_lutar_com(heroi, arqueiro), "chega e bloqueia")
	assert_true(_ate_sair(arqueiro), "mata")
	assert_true(_ate_o_lugar(tropa, heroi), "e volta ao lugar")
	Ajuda.assert_vetor(self, heroi.pos, lugar)


## Morto o alvo (por outra fonte) com a unidade ainda a caminho: ela dá meia-volta pela rota.
func test_alvo_morto_antes_de_ela_chegar_ela_da_meia_volta() -> void:
	var tropa := _tropa_forte()
	var arqueiro := _arqueiro_inimigo()
	assert_true(_ate_a_flechada())
	var atingida := _quem_foi(tropa)
	var lugar := partida.tropas.lugares(tropa)[tropa.unidades.find(atingida)]
	Ajuda.rodar(partida, 20)
	assert_gt(atingida.pos.distance_to(lugar), 0.5, "a caminho dele")
	arqueiro.vida = 0.0
	partida.avancar_passo()
	assert_false(partida.inimigos.has(arqueiro))
	partida.avancar_passo()
	assert_true(atingida.voltando, "meia-volta")
	assert_eq(atingida.contra_ataque, 0)
	assert_true(_ate_o_lugar(tropa, atingida))
	_assert_tropa_parada_em(tropa, 10.0)


## O arqueiro sai de campo sem morrer (chega ao portão): a perseguição também acabou. Posto à mão no fim
## do caminho, ele chega no passo seguinte e tira uma vida.
func test_alvo_que_chega_ao_portao_tambem_encerra_a_perseguicao() -> void:
	var tropa := _tropa_forte()
	var arqueiro := _arqueiro_inimigo()
	assert_true(_ate_a_flechada())
	var atingida := _quem_foi(tropa)
	Ajuda.rodar(partida, 10)
	arqueiro.s = partida.mapa.comprimento_ate_o_portao(0)
	partida.avancar_passo()
	assert_false(partida.inimigos.has(arqueiro))
	assert_eq(partida.vidas, 19, "chegou ao portão, não morreu")
	assert_eq(atingida.contra_ataque, 0)
	assert_true(atingida.voltando or atingida.pos == partida.tropas.lugares(tropa)[tropa.unidades.find(atingida)])
	assert_true(_ate_o_lugar(tropa, atingida), "ela volta ao lugar")
	_assert_tropa_parada_em(tropa, 10.0)


## Passou do fim da rota (s > comprimento), ainda em campo: não vale mais perseguir.
func test_arqueiro_alem_do_fim_da_rota_encerra_a_perseguicao() -> void:
	var tropa := _tropa_forte()
	var arqueiro := _arqueiro_inimigo()
	assert_true(_ate_a_flechada())
	var atingida := _quem_foi(tropa)
	Ajuda.rodar(partida, 30)
	arqueiro.s = partida.mapa.rotas[0].comprimento + 1.0
	partida.avancar_passo()
	assert_true(partida.inimigos.has(arqueiro), "ainda em campo")
	assert_eq(atingida.contra_ataque, 0)
	assert_true(atingida.voltando)


func test_arqueiro_fora_do_caminho_encerra_a_perseguicao() -> void:
	var tropa := _tropa_forte()
	var arqueiro := _arqueiro_inimigo()
	assert_true(_ate_a_flechada())
	var atingida := _quem_foi(tropa)
	Ajuda.rodar(partida, 30)
	arqueiro.fora_da_rota = true
	arqueiro.pos = partida.mapa.ponto_no_caminho(0, arqueiro.s)
	partida.avancar_passo()
	assert_eq(atingida.contra_ataque, 0)
	assert_true(atingida.voltando)


## Um inimigo corpo a corpo que encosta nela no caminho é bloqueado por ela (o revide de sempre); morto
## ele, ela retoma a perseguição e bloqueia o arqueiro. O inimigo, parado em s = 6,5, está fora do
## alcance da tropa (3,5 u do ponto de defesa) e passa a ter a unidade como presa quando ela chega a 3 u.
func test_um_inimigo_que_encosta_nela_no_caminho_e_bloqueado_e_depois_ela_retoma_a_perseguicao() -> void:
	var tropa := _tropa_forte()
	var arqueiro := _arqueiro_inimigo()
	var ficha := Fabrica.inimigo(0.0)
	ficha.vida = 30.0
	var no_caminho := partida.criar_inimigo(ficha, 0)
	no_caminho.s = 6.5
	assert_true(_ate_a_flechada())
	var atingida := _quem_foi(tropa)
	assert_not_null(atingida)
	assert_true(_ate_lutar_com(atingida, no_caminho), "o revide: ela o bloqueia")
	assert_eq(no_caminho.bloqueador, atingida.id)
	assert_eq(atingida.contra_ataque, arqueiro.id, "e continua com o arqueiro em mente")
	assert_true(_ate_sair(no_caminho), "o inimigo morreu")
	assert_true(partida.inimigos.has(arqueiro))
	assert_eq(atingida.alvo, 0)
	assert_true(_ate_lutar_com(atingida, arqueiro), "retoma a perseguição e bloqueia o arqueiro")
	assert_eq(arqueiro.bloqueador, atingida.id)
	_assert_tropa_parada_em(tropa, 10.0)


## Chegando depois de outra unidade, ela ajuda: o arqueiro já tem bloqueador.
func test_chegando_depois_de_outra_ela_ajuda_o_arqueiro_que_ja_tem_bloqueador() -> void:
	var tropa := _tropa_forte()
	var arqueiro := _arqueiro_inimigo()
	arqueiro.s = 3.0
	var primeira := tropa.unidades[0]
	var segunda := tropa.unidades[1]
	assert_true(partida.tropas.contra_atacar(primeira, arqueiro, partida.inimigos))
	assert_true(partida.tropas.contra_atacar(segunda, arqueiro, partida.inimigos))
	assert_true(_ate_lutar_com(primeira, arqueiro), "a primeira bloqueia")
	assert_eq(arqueiro.bloqueador, primeira.id)
	assert_true(_ate_lutar_com(segunda, arqueiro), "a segunda ajuda")
	assert_eq(arqueiro.bloqueador, primeira.id, "sem tomar o bloqueio")
	assert_true(_ate_sair(arqueiro))
	assert_true(_ate_o_lugar(tropa, primeira))
	assert_true(_ate_o_lugar(tropa, segunda))


## Dois arqueiros inimigos miram unidades diferentes (mira distribuída, #292) e cada unidade vai atrás do
## que a atingiu.
func test_dois_arqueiros_atraem_duas_unidades_diferentes() -> void:
	var tropa := _tropa_forte()
	var a := _arqueiro_inimigo()
	var b := _arqueiro_inimigo()
	assert_true(_ate_a_flechada())
	Ajuda.rodar(partida, 20)
	assert_eq(_quantas_foram(tropa), 2, "uma unidade para cada arqueiro")
	assert_ne(tropa.unidades[0].contra_ataque, tropa.unidades[1].contra_ataque)
	var perseguidos := [tropa.unidades[0].contra_ataque, tropa.unidades[1].contra_ataque]
	assert_true(perseguidos.has(a.id))
	assert_true(perseguidos.has(b.id))


## Rota em L: de (-20,-20) a (0,-20) e daí a (0,-5). A tropa de s = 25, na parte vertical (0,-15); o
## arqueiro para na parte horizontal, a uns 5 u do canto. Em linha reta o caminho corta o canto; pela
## rota a unidade sobe à linha e a segue, e a distância dela à linha nunca cresce (folga de 0,001 u).
func test_na_curva_a_unidade_que_persegue_e_a_que_volta_nao_cortam_caminho() -> void:
	var fase := Fabrica.fase_de_teste()
	fase.rotas[0] = PackedVector2Array([Vector2(-20, -20), Vector2(0, -20), Vector2(0, -5)])
	partida = Partida.new(fase)
	var tropa := _tropa_forte(25.0)
	var arqueiro := _arqueiro_inimigo()
	assert_true(_ate_a_flechada(600))
	var atingida := _quem_foi(tropa)
	assert_not_null(atingida)
	var lugar := partida.tropas.lugares(tropa)[tropa.unidades.find(atingida)]
	var no_comeco := _distancia_da_linha(0, atingida.pos)
	assert_gt(no_comeco, 0.1, "ela sai do bloco, ao lado da linha")
	var pior_na_ida := 0.0
	var passou_pelo_canto := false
	for _i in 3000:
		partida.avancar_passo()
		pior_na_ida = maxf(pior_na_ida, _distancia_da_linha(0, atingida.pos))
		if atingida.pos.y < -19.5 and atingida.pos.x < -0.5:
			passou_pelo_canto = true
		if arqueiro.bloqueador != 0:
			break
	assert_eq(arqueiro.bloqueador, atingida.id, "chegou ao arqueiro")
	assert_true(passou_pelo_canto, "pela parte horizontal da rota")
	assert_lte(pior_na_ida, no_comeco + 0.001, "na ida nunca ficou mais longe da linha do que no começo")
	assert_true(_ate_sair(arqueiro))
	# Na volta, o teto é o maior entre o começo dela (na linha, junto ao arqueiro) e o lugar dela no bloco.
	var teto := maxf(_distancia_da_linha(0, atingida.pos), _distancia_da_linha(0, lugar))
	var pior_na_volta := 0.0
	for _i in 3000:
		partida.avancar_passo()
		pior_na_volta = maxf(pior_na_volta, _distancia_da_linha(0, atingida.pos))
		if atingida.pos == lugar:
			break
	Ajuda.assert_vetor(self, atingida.pos, lugar)
	assert_lte(pior_na_volta, teto + 0.001, "na volta nunca ficou mais longe da linha que o teto")


## A rota em L dos testes de curva: de (-20,-20) a (0,-20) e daí a (0,-5).
func _partida_com_rota_em_l() -> Partida:
	var fase := Fabrica.fase_de_teste()
	fase.rotas[0] = PackedVector2Array([Vector2(-20, -20), Vector2(0, -20), Vector2(0, -5)])
	return Partida.new(fase)


## Revisão (#280): a volta pela rota não some quando o revide dá alvo à unidade. Na rota em L, um inimigo
## corpo a corpo parado em s = 18 encosta nela no caminho e ela o bloqueia; o arqueiro morre durante essa
## luta (a volta fica pendente, com alvo vivo); morto o inimigo, ela volta pela rota, sem cortar o canto, e
## termina exatamente no lugar.
func test_a_volta_pendente_durante_o_revide_continua_pela_rota_e_nao_corta_a_curva() -> void:
	partida = _partida_com_rota_em_l()
	var tropa := _tropa_forte(25.0)
	var arqueiro := _arqueiro_inimigo()
	var ficha := Fabrica.inimigo(0.0)
	ficha.vida = 100.0
	var do_revide := partida.criar_inimigo(ficha, 0)
	do_revide.s = 18.0
	assert_true(_ate_a_flechada(600))
	var atingida := _quem_foi(tropa)
	var lugar := partida.tropas.lugares(tropa)[tropa.unidades.find(atingida)]
	assert_true(_ate_lutar_com(atingida, do_revide, 3000), "o revide: ela bloqueia o inimigo no caminho")
	assert_eq(atingida.contra_ataque, arqueiro.id)
	arqueiro.vida = 0.0
	Ajuda.rodar(partida, 2)
	assert_false(partida.inimigos.has(arqueiro), "o arqueiro morreu durante a luta do revide")
	assert_eq(atingida.contra_ataque, 0)
	assert_true(atingida.voltando, "a volta fica pendente enquanto ela luta")
	assert_eq(atingida.alvo, do_revide.id)
	assert_true(_ate_sair(do_revide), "o inimigo do revide morreu")
	assert_true(atingida.voltando, "e a volta continua pela rota")
	var teto := maxf(_distancia_da_linha(0, atingida.pos), _distancia_da_linha(0, lugar))
	var pior := 0.0
	for _i in 3000:
		partida.avancar_passo()
		pior = maxf(pior, _distancia_da_linha(0, atingida.pos))
		if atingida.pos == lugar:
			break
	Ajuda.assert_vetor(self, atingida.pos, lugar)
	assert_lte(pior, teto + 0.001, "na volta nunca ficou mais longe da linha que o teto")
	assert_false(atingida.voltando)


## Revisão (#280): o arqueiro morre (outra fonte) no passo em que ela o alcança: nada fica pendurado.
func test_arqueiro_morto_no_passo_em_que_ela_encosta_nao_deixa_nada_pendurado() -> void:
	var tropa := _tropa_forte()
	var arqueiro := _arqueiro_inimigo()
	assert_true(_ate_a_flechada())
	var atingida := _quem_foi(tropa)
	var lugar := partida.tropas.lugares(tropa)[tropa.unidades.find(atingida)]
	for _i in 2000:
		partida.avancar_passo()
		if atingida.pos.distance_to(partida.mapa.ponto_do(arqueiro)) <= partida.fase.contato_corpo_a_corpo + Mapa.FOLGA_DO_ALCANCE:
			break
	assert_eq(atingida.alvo, 0, "ainda não decidiu o contato")
	arqueiro.vida = 0.0
	partida.avancar_passo()
	assert_false(partida.inimigos.has(arqueiro))
	partida.avancar_passo()
	assert_eq(atingida.alvo, 0)
	assert_eq(atingida.contra_ataque, 0)
	assert_true(_ate_o_lugar(tropa, atingida))
	Ajuda.assert_vetor(self, atingida.pos, lugar)


## Revisão (#280): a unidade que bloqueia o arqueiro morre; ele fica livre, volta a mirar o bloco e a partida
## segue.
func test_a_perseguidora_morre_bloqueando_e_o_arqueiro_volta_a_atirar_no_bloco() -> void:
	var tropa := _tropa_forte()
	var arqueiro := _arqueiro_inimigo()
	assert_true(_ate_a_flechada())
	var atingida := _quem_foi(tropa)
	var outra := tropa.unidades[1] if atingida == tropa.unidades[0] else tropa.unidades[0]
	assert_true(_ate_lutar_com(atingida, arqueiro))
	assert_eq(arqueiro.bloqueador, atingida.id)
	var vida_da_outra := outra.vida
	atingida.vida = 0.0
	partida.avancar_passo()
	assert_false(tropa.unidades.has(atingida), "morreu")
	assert_eq(arqueiro.bloqueador, 0, "ele ficou livre")
	arqueiro.espera = 0
	Ajuda.rodar(partida, 60)
	assert_lt(outra.vida, vida_da_outra, "e voltou a atirar numa unidade do bloco")
	_assert_tropa_parada_em(tropa, 10.0)


## Revisão (#280): a unidade que volta e ganha alvo pelo revide luta e, depois, completa a volta pela rota
## até o lugar exato.
func test_a_unidade_que_volta_e_ganha_alvo_luta_e_completa_a_volta() -> void:
	var tropa := _tropa_forte()
	var arqueiro := _arqueiro_inimigo()
	assert_true(_ate_a_flechada())
	var atingida := _quem_foi(tropa)
	var lugar := partida.tropas.lugares(tropa)[tropa.unidades.find(atingida)]
	assert_true(_ate_lutar_com(atingida, arqueiro))
	arqueiro.vida = 0.0
	partida.avancar_passo()
	var ficha := Fabrica.inimigo(0.0)
	ficha.vida = 30.0
	var no_caminho := partida.criar_inimigo(ficha, 0)
	no_caminho.s = 6.5
	assert_true(_ate_lutar_com(atingida, no_caminho), "voltando, ela bloqueia quem a encosta")
	assert_true(atingida.voltando, "a volta fica pendente")
	assert_true(_ate_sair(no_caminho))
	assert_true(_ate_o_lugar(tropa, atingida))
	Ajuda.assert_vetor(self, atingida.pos, lugar)
	Ajuda.rodar(partida, 2)
	assert_false(atingida.voltando)


## Revisão (#280): quem não bloqueia (bloqueio 0) não sai: não teria como lutar com o arqueiro.
func test_unidade_sem_capacidade_de_bloqueio_nao_contra_ataca() -> void:
	var ficha := Fabrica.infantaria()
	ficha.bloqueio = 0
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0, [ficha, ficha])
	var atirador := _arqueiro_inimigo()
	atirador.s = 3.0
	assert_false(partida.tropas.contra_atacar(tropa.unidades[0], atirador, partida.inimigos))
	assert_eq(tropa.unidades[0].contra_ataque, 0)
