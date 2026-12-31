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
# Mudou em 21/12/2026, pedido do John ("se uma unidade é acionada no contra-ataque, todos devem ir juntos e
# depois voltar"): antes, só a unidade atingida saía; depois, a tropa inteira sai junto, pela rota, até o
# arqueiro (como a defesa do castelo, `Tropa.ponto_de_volta`), luta e volta junta ao ponto de defesa. Não sai
# enquanto alguma unidade dela está em luta corpo a corpo, nem sem corpo a corpo vivo que bloqueie.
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
func _distancia_da_linha(rota: int, ponto: Vector2) -> float:
	var r := partida.mapa.rotas[rota]
	return ponto.distance_to(r.ponto_em(r.s_mais_proximo(ponto)))


## A tropa não saiu do ponto de defesa: ponto, posição e ordem de ataque iguais ao de antes.
func _assert_tropa_parada_em(tropa: Tropa, s: float) -> void:
	assert_true(tropa.esta_no_ponto(partida.mapa), "a tropa continua parada no ponto")
	assert_eq(tropa.ponto_de_defesa.rota, 0)
	assert_almost_eq(tropa.ponto_de_defesa.s, s, 0.0001, "o ponto de defesa não muda")
	assert_almost_eq(tropa.posicao.s, s, 0.0001, "a posição não muda")


## Saiu atrás de um arqueiro: o ponto de defesa é o dele e o de antes ficou guardado.
func _saiu(tropa: Tropa) -> bool:
	return tropa.ponto_de_volta != null


## Roda até a tropa estar parada de volta no ponto de antes, sem volta pendente.
func _ate_voltar(tropa: Tropa, s: float, maximo := 3000) -> bool:
	for _i in maximo:
		partida.avancar_passo()
		if tropa.ponto_de_volta == null and tropa.esta_no_ponto(partida.mapa) and absf(tropa.ponto_de_defesa.s - s) < 0.0001:
			return true
	return false


func test_a_tropa_inteira_sai_junto_contra_o_arqueiro() -> void:
	var tropa := _tropa_forte()
	var arqueiro := _arqueiro_inimigo()
	assert_false(_saiu(tropa), "sem flechada, ninguém sai")
	assert_true(_ate_a_flechada())
	assert_true(_saiu(tropa), "a tropa sai")
	assert_eq(tropa.ponto_de_volta.rota, 0)
	assert_almost_eq(tropa.ponto_de_volta.s, 10.0, 0.0001, "guarda o ponto de defesa de antes")
	assert_eq(tropa.ponto_de_defesa.rota, 0, "pela própria rota")
	assert_almost_eq(tropa.ponto_de_defesa.s, arqueiro.s, 0.0001, "até onde ele está")
	assert_eq(tropa.alvo_da_ordem, arqueiro.id)
	Ajuda.rodar(partida, 40)
	assert_lt(tropa.posicao.s, 9.0, "a tropa inteira anda até ele")
	for unidade in tropa.unidades:
		assert_lt(_distancia_da_linha(0, unidade.pos), partida.fase.largura_da_rota / 2.0, "todas juntas, na rota")
	assert_true(partida.comandos.is_empty(), "não é comando do jogador")
	assert_eq(partida.registro.ordens_de_movimento, 0, "nem ordem de movimento")


func test_a_tropa_mata_o_arqueiro_e_volta_junta_ao_ponto() -> void:
	var tropa := _tropa_forte()
	var arqueiro := _arqueiro_inimigo()
	assert_true(_ate_a_flechada())
	assert_true(_ate_lutar_com(tropa.unidades[0], arqueiro) or _ate_lutar_com(tropa.unidades[1], arqueiro), "chega e luta")
	assert_true(_ate_sair(arqueiro), "o arqueiro morreu")
	assert_eq(partida.vidas, 20, "morto, não chegou ao portão")
	assert_true(_ate_voltar(tropa, 10.0), "a tropa volta junta ao ponto de defesa")
	assert_eq(tropa.alvo_da_ordem, 0)
	Ajuda.rodar(partida, 200)
	var lugares := partida.tropas.lugares(tropa)
	for i in tropa.unidades.size():
		Ajuda.assert_vetor(self, tropa.unidades[i].pos, lugares[i])
	assert_true(partida.comandos.is_empty())
	assert_eq(partida.registro.ordens_de_movimento, 0)


func test_tropa_so_de_arqueiros_nao_sai_do_ponto() -> void:
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0, [Fabrica.arqueiro(), Fabrica.arqueiro()])
	_arqueiro_inimigo()
	assert_true(_ate_a_flechada())
	assert_false(_saiu(tropa), "sem corpo a corpo que bloqueie, fica")
	_assert_tropa_parada_em(tropa, 10.0)


func test_na_tropa_mista_o_arqueiro_atingido_tambem_faz_a_tropa_sair() -> void:
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0, [Fabrica.infantaria(), Fabrica.arqueiro()])
	var atirador := _arqueiro_inimigo()
	atirador.s = 3.0
	assert_true(partida.tropas.contra_atacar(tropa.unidades[1], atirador), "o arqueiro atingido aciona a tropa")
	assert_true(_saiu(tropa))


## Mudou em 26/12/2026, pedido do John ("fazer bastantes testes no contra-ataque", "melhore tudo"): antes, a tropa na
## ponta da rota só levava as flechas do arqueiro da rota vizinha; depois, ela sai contra ele se ele está a até
## `Tropas.ALCANCE_FORA_DA_ROTA` u dela, a pé (aqui, 1 + 7,07 + 4 = 12,07), e volta. Antes `_nao_tira_a_tropa_da_rota`.
func test_atacante_perto_na_rota_vizinha_tira_a_tropa_e_ela_volta() -> void:
	# A tropa perto do fim da rota 0 e o arqueiro no fim da rota 1: os dois fins ficam a 7,07 u.
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 19.0)
	var arqueiro := _arqueiro_inimigo(1)
	arqueiro.s = 16.0
	assert_true(_ate_a_flechada())
	assert_true(_saiu(tropa))
	assert_true(_ate_sair(arqueiro), "mata o arqueiro")
	assert_eq(partida.vidas, 20)
	assert_true(_ate_voltar(tropa, 19.0), "e volta ao ponto dela")


func test_atacante_longe_na_rota_vizinha_nao_tira_a_tropa_da_rota() -> void:
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 15.0)
	var arqueiro := _arqueiro_inimigo(1)
	arqueiro.s = 16.0
	assert_false(partida.tropas.contra_atacar(tropa.unidades[0], arqueiro), "a 16,07 u a pé")
	_assert_tropa_parada_em(tropa, 15.0)


## Mudou em 22/12/2026, pedido do John ("o contra-ataque quando o arqueiro está na borda da rota não está funcionando; se ele estiver na rota e uma tropa no raio do castelo, a tropa fica tomando dano sem reagir"): antes, a tropa no castelo só saía contra o arqueiro a até `Tropas.BORDA_DA_ROTA` u do fim da rota, e
## este, em s = 13 (7 u antes do fim), a acertava sem resposta; depois, ela sai contra o que a acerta de qualquer
## ponto da rota. Antes `test_tropa_no_castelo_nao_sai_contra_o_arqueiro_longe_na_rota`.
func test_tropa_no_castelo_sai_contra_o_arqueiro_que_a_acerta_de_dentro_da_rota() -> void:
	var tropa := Fabrica.tropa_parada(partida, Fabrica.duas_infantarias(), Posicao.no_castelo(Vector2(0, -3)))
	var arqueiro := _arqueiro_inimigo()
	arqueiro.s = 13.0
	assert_true(_ate_a_flechada())
	assert_lt(arqueiro.s, partida.mapa.rotas[0].comprimento - Tropas.BORDA_DA_ROTA, "longe do fim da rota")
	assert_true(_saiu(tropa), "a tropa reage")
	assert_eq(tropa.alvo_da_ordem, arqueiro.id)
	assert_true(tropa.ponto_de_volta.esta_no_castelo(), "e volta ao castelo depois")


func test_tropa_em_luta_corpo_a_corpo_nao_sai() -> void:
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0)
	var preso := partida.criar_inimigo(Fabrica.inimigo(0.0), 0)
	preso.s = 9.5
	preso.vida = 100000.0
	_arqueiro_inimigo()
	assert_true(_ate_a_flechada())
	assert_ne(preso.bloqueador, 0, "a luta continua")
	assert_false(_saiu(tropa), "bloquear vem primeiro")
	_assert_tropa_parada_em(tropa, 10.0)


func test_atingida_com_a_tropa_em_marcha_nao_sai() -> void:
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 14.0, _duas_infantarias_fortes())
	assert_eq(partida.mover_tropa(tropa.id, Vector2(0, -17)), Recusa.NENHUMA, "a caminho de s = 8")
	_arqueiro_inimigo()
	assert_true(_ate_a_flechada())
	assert_false(partida.tropas.esta_no_ponto(tropa), "ainda em marcha quando a flecha chega")
	assert_false(_saiu(tropa), "tropa em marcha não contra-ataca")


func test_a_ordem_do_jogador_cancela_a_volta() -> void:
	var tropa := _tropa_forte()
	_arqueiro_inimigo()
	assert_true(_ate_a_flechada())
	assert_true(_saiu(tropa))
	assert_eq(partida.mover_tropa(tropa.id, Vector2(0, -20)), Recusa.NENHUMA)
	assert_false(_saiu(tropa), "a ordem do jogador vale mais")
	assert_eq(tropa.alvo_da_ordem, 0)


func test_atirador_morto_no_passo_da_flecha_nao_puxa_a_tropa() -> void:
	var tropa := _tropa_forte()
	var arqueiro := _arqueiro_inimigo()
	Ajuda.rodar(partida, 67)
	partida.projeteis.lancar(partida.mapa.ponto_do(arqueiro), arqueiro.id, 1000.0, Fonte.Tipo.TORRE, 20.0)
	assert_true(_ate_a_flechada(1))
	assert_false(partida.inimigos.has(arqueiro), "morreu na 68")
	assert_false(_saiu(tropa))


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


## Já fora atrás de um arqueiro, a flechada de outro não troca o alvo: o primeiro vale até acabar.
func test_o_primeiro_arqueiro_vale_ate_acabar() -> void:
	var tropa := _tropa_forte()
	var primeiro := _arqueiro_inimigo()
	primeiro.s = 3.0
	var segundo := _arqueiro_inimigo()
	segundo.s = 2.0
	assert_true(partida.tropas.contra_atacar(tropa.unidades[0], primeiro))
	assert_false(partida.tropas.contra_atacar(tropa.unidades[1], segundo), "o primeiro continua valendo")
	assert_eq(tropa.alvo_da_ordem, primeiro.id)


func test_quem_vai_juntar_nao_sai_nem_a_unidade_morta_aciona() -> void:
	var tropa := _tropa_forte()
	var atirador := _arqueiro_inimigo()
	atirador.s = 3.0
	tropa.juntar_com = 99
	assert_false(partida.tropas.contra_atacar(tropa.unidades[0], atirador), "junção pendente")
	tropa.juntar_com = 0
	tropa.unidades[0].vida = 0.0
	assert_false(partida.tropas.contra_atacar(tropa.unidades[0], atirador), "morta")


func test_o_heroi_numa_rota_tambem_contra_ataca_e_volta() -> void:
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0, [Fabrica.heroi()])
	assert_true(tropa.e_heroi())
	var arqueiro := _arqueiro_inimigo()
	assert_true(_ate_a_flechada())
	assert_true(_saiu(tropa), "o herói vai")
	assert_true(_ate_lutar_com(tropa.unidades[0], arqueiro), "chega e bloqueia")
	assert_true(_ate_sair(arqueiro), "mata")
	assert_true(_ate_voltar(tropa, 10.0), "e volta ao ponto")


## Morto o alvo (por outra fonte) com a tropa ainda a caminho: ela dá meia-volta.
func test_alvo_morto_antes_de_chegar_a_tropa_da_meia_volta() -> void:
	var tropa := _tropa_forte()
	var arqueiro := _arqueiro_inimigo()
	assert_true(_ate_a_flechada())
	Ajuda.rodar(partida, 10)
	arqueiro.vida = 0.0
	partida.avancar_passo()
	assert_false(partida.inimigos.has(arqueiro))
	assert_true(_ate_voltar(tropa, 10.0), "volta ao ponto de defesa")


## O arqueiro que sai de campo sem morrer (chega ao portão) também encerra: a tropa volta.
func test_alvo_que_chega_ao_portao_tambem_faz_a_tropa_voltar() -> void:
	var tropa := _tropa_forte()
	var arqueiro := _arqueiro_inimigo()
	assert_true(_ate_a_flechada())
	Ajuda.rodar(partida, 10)
	arqueiro.s = partida.mapa.comprimento_ate_o_portao(0)
	partida.avancar_passo()
	assert_false(partida.inimigos.has(arqueiro))
	assert_true(_ate_voltar(tropa, 10.0))


## O arqueiro que anda depois de a tropa chegar onde ele estava: ela vai atrás dele, pela rota, e o bloqueia.
## Mudou em 22/12/2026, pedido do John (a tropa para no inimigo ao alcance): antes, o arqueiro era levado para
## longe logo depois da flechada e o ponto da tropa ia até onde ele estava; depois, ele é levado depois de a
## tropa chegar, e ela para ao alcançá-lo e o bloqueia.
func test_o_arqueiro_que_anda_e_seguido_pela_tropa() -> void:
	var tropa := _tropa_forte()
	var arqueiro := _arqueiro_inimigo()
	assert_true(_ate_a_flechada())
	for _i in 400:
		partida.avancar_passo()
		if tropa.esta_no_ponto(partida.mapa):
			break
	assert_true(tropa.esta_no_ponto(partida.mapa), "chegou onde ele estava")
	for unidade in tropa.unidades:
		unidade.alvo = 0
	arqueiro.bloqueador = 0
	# Leva o arqueiro para mais perto do portão, fora do alcance de onde a tropa está.
	arqueiro.s = tropa.ponto_de_defesa.s + 4.0
	var ids := tropa.unidades.map(func(u: Unidade) -> int: return u.id)
	for _i in 400:
		partida.avancar_passo()
		if ids.has(arqueiro.bloqueador):
			break
	assert_true(partida.inimigos.has(arqueiro))
	assert_true(ids.has(arqueiro.bloqueador), "a tropa vai atrás dele e o bloqueia")
	assert_gt(tropa.ponto_de_defesa.s, arqueiro.s - 4.0, "o ponto acompanhou o arqueiro")


## Desde 22/12/2026, pedido do John ("toda a minha tropa foi para cima e passou entre a infantaria; deve
## acontecer a distribuição uniforme entre os inimigos"): a tropa que sai atrás do arqueiro não atravessa os
## inimigos do caminho. Com um inimigo ao alcance dela (o raio do corpo a corpo, a pé), ela para ali e luta,
## dividida entre eles; acabada a luta, segue atrás do arqueiro. Cena: uma infantaria inimiga parada
## (velocidade 0, vida alta) em s = 6,5, entre a tropa (s = 10) e o arqueiro (s = 3,05).
func _infantaria_no_caminho(s: float) -> Inimigo:
	var ficha := Fabrica.inimigo(0.0)
	ficha.vida = 100000.0
	var inimigo := partida.criar_inimigo(ficha, 0)
	inimigo.s = s
	return inimigo


func test_a_tropa_que_sai_para_no_inimigo_do_caminho_e_luta() -> void:
	var tropa := _tropa_forte()
	var arqueiro := _arqueiro_inimigo()
	var no_caminho := _infantaria_no_caminho(6.5)
	assert_true(_ate_a_flechada())
	assert_true(_saiu(tropa))
	Ajuda.rodar(partida, 120)
	var ids := tropa.unidades.map(func(u: Unidade) -> int: return u.id)
	assert_true(ids.has(no_caminho.bloqueador), "a tropa bloqueia quem está no caminho")
	assert_gt(tropa.posicao.s, 6.5, "e não passa por ele")
	for unidade in tropa.unidades:
		assert_eq(unidade.alvo, no_caminho.id, "a tropa inteira luta com ele")
	assert_eq(tropa.alvo_da_ordem, arqueiro.id, "o arqueiro continua o alvo do contra-ataque")
	assert_not_null(tropa.ponto_de_volta)


func test_com_dois_no_caminho_a_tropa_se_divide() -> void:
	var forte := Fabrica.infantaria()
	forte.vida = 1000.0
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0, Fabrica.lista([forte, forte, forte, forte]))
	_arqueiro_inimigo()
	var um := _infantaria_no_caminho(6.5)
	var outro := _infantaria_no_caminho(6.4)
	assert_true(_ate_a_flechada())
	Ajuda.rodar(partida, 160)
	var em_cima := {um.id: 0, outro.id: 0}
	for unidade in tropa.unidades:
		if em_cima.has(unidade.alvo):
			em_cima[unidade.alvo] += 1
	assert_eq(em_cima[um.id], 2, "duas em cada um")
	assert_eq(em_cima[outro.id], 2, "duas em cada um")


func test_sem_ninguem_no_caminho_a_tropa_vai_direto_ao_arqueiro() -> void:
	var tropa := _tropa_forte()
	var arqueiro := _arqueiro_inimigo()
	assert_true(_ate_a_flechada())
	assert_almost_eq(tropa.ponto_de_defesa.s, arqueiro.s, 0.0001)


## Desde 22/12/2026, pedido do John ("se tem inimigo tem que matar antes de avançar, mesmo que seja todos no mesmo
## indivíduo; a mesma situação se aplica ao jogador, exceto se houver uma ordem prioritária"; print da rota da
## esquerda, com a onda passando por dentro da tropa): na volta do contra-ataque a tropa também para nos inimigos do
## caminho e luta; antes, voltando, ela não parava e os inimigos a atravessavam. Acabada a luta, continua a volta.
## Cena: o arqueiro morre em s ≈ 3; depois uma infantaria inimiga parada aparece em s = 6,5, entre ele e o ponto.
func test_na_volta_a_tropa_para_no_inimigo_do_caminho_e_luta() -> void:
	var tropa := _tropa_forte()
	var arqueiro := _arqueiro_inimigo()
	assert_true(_ate_a_flechada())
	assert_true(_ate_sair(arqueiro), "o arqueiro morreu")
	var no_caminho := _infantaria_no_caminho(6.5)
	Ajuda.rodar(partida, 200)
	var ids := tropa.unidades.map(func(u: Unidade) -> int: return u.id)
	assert_true(ids.has(no_caminho.bloqueador), "na volta, a tropa bloqueia quem está no caminho")
	assert_lt(tropa.posicao.s, 6.5, "e não passa por ele")
	for unidade in tropa.unidades:
		assert_eq(unidade.alvo, no_caminho.id, "a tropa inteira luta com ele")
	assert_not_null(tropa.ponto_de_volta, "a volta continua guardada")
	no_caminho.vida = 1.0
	assert_true(_ate_sair(no_caminho), "morto o do caminho")
	assert_true(_ate_voltar(tropa, 10.0), "a tropa termina a volta ao ponto de antes")


## Desde 22/12/2026, pedido do John (a mesma print): a tropa a caminho para quando o inimigo está ao alcance de
## qualquer unidade dela, não só do centro da tropa; antes, quem passava ao lado da formação, longe do centro,
## atravessava. Cena: na ida, uma unidade fica para trás, a 1 u de uma infantaria inimiga parada, que está a mais
## de 4 u do centro da tropa.
func test_a_tropa_para_quando_o_inimigo_esta_ao_alcance_de_qualquer_unidade() -> void:
	var tropa := _tropa_forte()
	_arqueiro_inimigo()
	assert_true(_ate_a_flechada())
	assert_true(_saiu(tropa))
	Ajuda.rodar(partida, 40)
	assert_false(tropa.esta_no_ponto(partida.mapa), "a caminho")
	var atras := tropa.posicao.s + 6.0
	var no_caminho := _infantaria_no_caminho(atras)
	tropa.unidades[1].pos = partida.mapa.ponto_no_caminho(0, atras) + Vector2(1.0, 0.0)
	partida.avancar_passo()
	assert_true(tropa.esta_no_ponto(partida.mapa), "a tropa para")
	Ajuda.rodar(partida, 120)
	var ids := tropa.unidades.map(func(u: Unidade) -> int: return u.id)
	assert_true(ids.has(no_caminho.bloqueador), "e luta com ele")


## Desde 23/12/2026, pedido do John ("cavalaria inimiga avançou mesmo estando com parte em combate", print da rota
## da esquerda): morto o último corpo a corpo da tropa no contra-ataque, os arqueiros dela não seguem atrás do
## arqueiro inimigo (GDD §11.4: a tropa sem infantaria nem cavalaria viva não persegue, e não atravessa inimigos);
## antes seguiam, em marcha, e os inimigos com quem ela lutava a ignoravam e passavam.
## Cena: uma infantaria e dois arqueiros saem contra o arqueiro inimigo e param em dois inimigos que andam; a
## infantaria morre.
func test_morto_o_ultimo_corpo_a_corpo_os_arqueiros_ficam_e_ninguem_passa() -> void:
	var tropa := _tropa_mista_em_contra_ataque()
	var um := _infantaria_no_caminho(6.5)
	var outro := _infantaria_no_caminho(6.4)
	for inimigo: Inimigo in [um, outro]:
		inimigo.ficha.velocidade = 1.0
		inimigo.vida = 100000.0
	Ajuda.rodar(partida, 120)
	assert_ne(um.bloqueador + outro.bloqueador, 0, "a tropa parou e luta")
	var onde := tropa.posicao.s
	tropa.unidades[0].vida = 0.0
	partida.avancar_passo()
	assert_eq(tropa.unidades.size(), 2, "sobram os dois arqueiros")
	# Os inimigos ficam a mais de 3 u dos arqueiros por um instante: a tropa recua até o posto (s = 10), nunca vai para
	# cima deles, e eles param ao alcançar os arqueiros.
	Ajuda.rodar(partida, 200)
	assert_eq(tropa.unidades.size(), 2, "ainda vivos")
	assert_between(tropa.posicao.s, onde, 10.0, "os arqueiros não saem atrás do arqueiro inimigo")
	for inimigo: Inimigo in [um, outro]:
		assert_lt(inimigo.s, tropa.posicao.s, "o inimigo não passa pela tropa")
		assert_true(inimigo.bloqueador != 0 or inimigo.presa != 0, "ele luta com ela")


## A mesma regra sem inimigo por perto: só com arqueiros vivos, a tropa desiste do arqueiro inimigo e volta.
func test_morto_o_ultimo_corpo_a_corpo_sem_inimigo_perto_a_tropa_volta_ao_ponto() -> void:
	var tropa := _tropa_mista_em_contra_ataque()
	Ajuda.rodar(partida, 20)
	assert_lt(tropa.posicao.s, 10.0, "a caminho")
	tropa.unidades[0].vida = 0.0
	Ajuda.rodar(partida, 2)
	assert_almost_eq(tropa.ponto_de_defesa.s, 10.0, 0.0001, "o destino volta a ser o ponto de antes")
	assert_true(_ate_voltar(tropa, 10.0), "e ela chega")


## A tropa só de arqueiros que volta para diante do corpo a corpo inimigo que saiu da rota e está em cima de uma
## unidade dela: vale a posição real dele, como na escolha da presa, e não o ponto da rota de onde ele saiu. Cena: o
## arqueiro a 1,5 u do centro; o inimigo a 1 u do arqueiro, saído da rota a 3,8 u dele.
func test_so_arqueiros_param_para_o_inimigo_fora_da_rota_pela_posicao_real() -> void:
	var tropa := _so_arqueiros_voltando()
	var arqueiro := tropa.unidades[0]
	arqueiro.pos = partida.mapa.ponto_de(tropa.posicao) + Vector2(1.5, 0.0)
	var inimigo := _infantaria_no_caminho(tropa.posicao.s - 3.5)
	inimigo.fora_da_rota = true
	inimigo.pos = arqueiro.pos + Vector2(1.0, 0.0)
	partida.tropas.parar_diante_de_inimigos(partida.inimigos)
	assert_true(tropa.esta_no_ponto(partida.mapa), "a tropa para")


## A tropa só de arqueiros não para por causa do inimigo que ataca outra tropa: ele não a tomaria como presa, e ela
## ficaria parada sem lutar.
func test_so_arqueiros_nao_param_para_o_inimigo_que_ataca_outra_tropa() -> void:
	var tropa := _so_arqueiros_voltando()
	var outra := Fabrica.tropa_parada_na_rota_0(partida, tropa.posicao.s, _duas_infantarias_fortes())
	var inimigo := _infantaria_no_caminho(tropa.posicao.s - 1.0)
	inimigo.presa = outra.unidades[0].id
	partida.tropas.parar_diante_de_inimigos(partida.inimigos)
	assert_false(tropa.esta_no_ponto(partida.mapa), "a tropa segue a volta")
	inimigo.presa = 0
	partida.tropas.parar_diante_de_inimigos(partida.inimigos)
	assert_true(tropa.esta_no_ponto(partida.mapa), "livre, o mesmo inimigo a faz parar")


## A tropa de `_tropa_mista_em_contra_ataque`, a caminho de volta só com os dois arqueiros.
func _so_arqueiros_voltando() -> Tropa:
	var tropa := _tropa_mista_em_contra_ataque()
	Ajuda.rodar(partida, 40)
	tropa.unidades[0].vida = 0.0
	Ajuda.rodar(partida, 2)
	assert_eq(tropa.unidades.size(), 2)
	assert_false(tropa.esta_no_ponto(partida.mapa), "a caminho")
	return tropa


## Uma infantaria (a primeira) e dois arqueiros, de vida alta, que acabaram de sair contra um arqueiro inimigo que
## não morre.
func _tropa_mista_em_contra_ataque() -> Tropa:
	var corpo := Fabrica.infantaria()
	corpo.vida = 100000.0
	var arqueiro := Fabrica.arqueiro()
	arqueiro.vida = 100000.0
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0, Fabrica.lista([corpo, arqueiro, arqueiro]))
	_arqueiro_inimigo().vida = 100000.0
	assert_true(_ate_a_flechada())
	assert_true(_saiu(tropa))
	return tropa


## Pedido do John em 26/12/2026 (fotos: a tropa de arqueiros levava flechas sem reagir): o arqueiro inimigo mede até
## cada unidade, e a tropa media só do meio dela; acertada na beirada, ninguém alcançava o atirador. Antes, sem
## resposta; depois, a tropa inteira de arqueiros atira de volta em quem a alcança, sem sair do lugar. Cena: cinco
## arqueiros em s = 10; o atirador parado a 7,4 u do meio deles, com uma unidade da frente a menos de 7 u dele.
func _arqueiros_atingidos_na_beirada(inimigo_a_distancia := true) -> Array:
	var arqueiro_forte := Fabrica.arqueiro()
	arqueiro_forte.vida = 1000.0
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0, Fabrica.lista([arqueiro_forte, arqueiro_forte, arqueiro_forte, arqueiro_forte, arqueiro_forte]))
	tropa.unidades[0].pos.y -= 1.0
	var ficha := _ficha_do_arqueiro() if inimigo_a_distancia else Fabrica.inimigo()
	ficha.velocidade = 0.0
	var inimigo := partida.criar_inimigo(ficha, 0)
	inimigo.s = 10.0 - arqueiro_forte.raio - 0.4
	return [tropa, inimigo]


func test_arqueiros_atingidos_na_beirada_atiram_de_volta_sem_sair_do_ponto() -> void:
	var cena := _arqueiros_atingidos_na_beirada()
	var tropa: Tropa = cena[0]
	var inimigo: Inimigo = cena[1]
	var frente := tropa.unidades[0]
	for _i in 200:
		frente.pos = Vector2(0, -16)
		partida.avancar_passo()
	assert_lt(inimigo.vida, inimigo.vida_maxima, "respondem")
	assert_true(tropa.esta_no_ponto(partida.mapa), "sem sair do ponto")
	assert_false(_saiu(tropa))


func test_o_corpo_a_corpo_fora_do_raio_continua_sem_levar_flecha() -> void:
	var cena := _arqueiros_atingidos_na_beirada(false)
	var inimigo: Inimigo = cena[1]
	for _i in 200:
		partida.avancar_passo()
	assert_eq(inimigo.vida, inimigo.vida_maxima, "o alcance só cresce contra quem está acertando a tropa")


## A infantaria que avançou para lutar não estica o alcance dos arqueiros da tropa: ele vale a partir deles.
func test_a_infantaria_avancada_nao_estica_o_alcance_dos_arqueiros() -> void:
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 15.0, Fabrica.lista([Fabrica.infantaria(), Fabrica.arqueiro(), Fabrica.arqueiro()]))
	var ficha := _ficha_do_arqueiro()
	ficha.velocidade = 0.0
	ficha.ataque = 0.0
	var inimigo := partida.criar_inimigo(ficha, 0)
	inimigo.s = 7.0
	var infantaria: Unidade = tropa.unidades.filter(func(u: Unidade) -> bool: return not u.ficha.a_distancia)[0]
	infantaria.pos = partida.mapa.ponto_do(inimigo) + Vector2(0, 2)
	partida.avancar_passo()
	assert_true(partida.projeteis.em_voo.all(func(f: Projetil) -> bool: return f.lado_do_alvo == FichaUnidade.Lado.JOGADOR), "ele está a 8 u dos arqueiros")
