extends GutTest
# Defesa do castelo (pedido do John, 18/12/2026): a tropa parada no castelo que leva flechada de um arqueiro
# inimigo que invadiu a área do castelo, ou que está na borda da rota (a até `Tropas.BORDA_DA_ROTA` u do
# fim dela; desde 22/12/2026, pedido do John, em qualquer ponto da rota), sai inteira para neutralizá-lo, na hora: vai até onde ele está (ele para para atirar), luta e, com ele morto ou fora de campo, volta ao ponto dela no castelo. Não é
# comando do jogador. O arqueiro mais longe, na rota, não tira a tropa do castelo: a defesa vem primeiro
# (`test_contra_ataque.gd`, `test_tropa_no_castelo_nao_sai_contra_o_arqueiro_longe_na_rota`). Desde 21/12/2026
# (pedido do John), na rota o contra-ataque também é da tropa inteira (`Tropas.contra_atacar`).
#
# Cena: a fase de teste (rota 0 reta de (0,-25) a (0,-5), 20 u; castelo de raio 5 em volta do portão
# (0,0)). Arqueiro inimigo de raio 7.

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


func _arqueiro_inimigo(s: float, rota := 0) -> Inimigo:
	var arqueiro := partida.criar_inimigo(_ficha_do_arqueiro(), rota)
	arqueiro.s = s
	return arqueiro


func _infantarias_fortes() -> Array[FichaUnidade]:
	var forte := Fabrica.infantaria()
	forte.vida = 1000.0
	return Fabrica.lista([forte, forte])


func _tropa_no_castelo(ponto: Vector2, unidades: Array[FichaUnidade] = []) -> Tropa:
	var lista := unidades if not unidades.is_empty() else _infantarias_fortes()
	return Fabrica.tropa_parada(partida, lista, Posicao.no_castelo(ponto))


func _ate_a_flechada(maximo := 400) -> bool:
	for _i in maximo:
		partida.avancar_passo()
		for evento in partida.recolher_eventos():
			if evento.tipo == Evento.Tipo.UNIDADE_ATINGIDA_DE_LONGE:
				return true
	return false


func _ate_sair(inimigo: Inimigo, maximo := 3000) -> bool:
	for _i in maximo:
		partida.avancar_passo()
		if not partida.inimigos.has(inimigo):
			return true
	return false


func _ate_voltar(tropa: Tropa, ponto: Vector2, maximo := 2000) -> bool:
	for _i in maximo:
		partida.avancar_passo()
		if (tropa.ponto_de_defesa.esta_no_castelo() and tropa.ponto_de_defesa.ponto.distance_to(ponto) < 0.001
				and tropa.esta_no_ponto(partida.mapa)):
			return true
	return false


func test_o_arqueiro_que_invadiu_o_castelo_tira_a_tropa_inteira_e_ela_volta_ao_ponto_dela() -> void:
	var casa := Vector2(3, 2)
	var tropa := _tropa_no_castelo(casa)
	var arqueiro := _arqueiro_inimigo(16.0)
	assert_true(_ate_a_flechada())
	assert_gt(arqueiro.s, partida.mapa.rotas[0].comprimento, "a flechada vem de dentro da área do castelo")
	assert_eq(tropa.alvo_da_ordem, arqueiro.id, "a tropa inteira vai atrás dele")
	assert_not_null(tropa.ponto_de_volta, "e guarda para onde volta")
	Ajuda.assert_vetor(self, tropa.ponto_de_volta.ponto, casa)
	assert_true(partida.comandos.is_empty(), "não é comando do jogador")
	assert_eq(partida.registro.ordens_de_movimento, 0, "nem ordem de movimento")
	assert_true(_ate_sair(arqueiro), "o arqueiro morreu")
	assert_eq(partida.vidas, 20, "morto, não chegou ao portão")
	assert_true(_ate_voltar(tropa, casa), "e a tropa volta ao ponto dela no castelo")
	assert_null(tropa.ponto_de_volta)
	assert_eq(tropa.alvo_da_ordem, 0)
	assert_true(partida.comandos.is_empty())


func test_o_arqueiro_na_borda_da_rota_tambem_tira_a_tropa() -> void:
	var tropa := _tropa_no_castelo(Vector2(0, -1))
	var arqueiro := _arqueiro_inimigo(14.0)
	assert_true(_ate_a_flechada())
	var comprimento := partida.mapa.rotas[0].comprimento
	assert_lte(arqueiro.s, comprimento, "ele ainda está na rota")
	assert_gte(arqueiro.s, comprimento - Tropas.BORDA_DA_ROTA, "na borda dela")
	assert_eq(tropa.alvo_da_ordem, arqueiro.id)


## Mudou em 22/12/2026, pedido do John ("o contra-ataque quando o arqueiro está na borda da rota não está funcionando; se ele estiver na rota e uma tropa no raio do castelo, a tropa fica tomando dano sem reagir"): antes, o arqueiro longe do fim da rota não tirava a tropa do castelo; depois, o que está em qualquer ponto
## da rota tira. Antes `test_o_arqueiro_longe_na_rota_nao_tira_a_tropa_do_castelo`.
func test_o_arqueiro_em_qualquer_ponto_da_rota_tira_a_tropa_do_castelo() -> void:
	var tropa := _tropa_no_castelo(Vector2(0, -1))
	var arqueiro := _arqueiro_inimigo(3.0)
	assert_true(partida.tropas.contra_atacar(tropa.unidades[0], arqueiro), "longe da borda, também sai")
	assert_eq(tropa.alvo_da_ordem, arqueiro.id)
	assert_not_null(tropa.ponto_de_volta)


## Mudou em 26/12/2026, pedido do John ("melhore tudo", sobre quem leva flechas sem reagir): antes, o herói no castelo
## ficava parado levando as flechas; depois, sai como qualquer tropa, luta e volta ao lugar dele.
func test_o_heroi_no_castelo_sai_contra_o_arqueiro_da_rota_e_volta() -> void:
	var tropa := _tropa_no_castelo(Vector2(0, -1), Fabrica.lista([Fabrica.heroi()]))
	assert_true(tropa.e_heroi())
	var arqueiro := _arqueiro_inimigo(14.0)
	assert_true(_ate_a_flechada())
	assert_not_null(tropa.ponto_de_volta, "o herói vai")
	assert_true(_ate_sair(arqueiro), "mata")
	assert_eq(partida.vidas, 20)
	assert_true(_ate_voltar(tropa, Vector2(0, -1)), "e volta")


func test_quem_esta_em_luta_corpo_a_corpo_nao_sai_do_castelo() -> void:
	var tropa := _tropa_no_castelo(Vector2(0, -1))
	var arqueiro := _arqueiro_inimigo(19.0)
	tropa.unidades[1].alvo = 77
	assert_false(partida.tropas.contra_atacar(tropa.unidades[0], arqueiro), "a defesa vem primeiro")
	tropa.unidades[1].alvo = 0
	tropa.juntar_com = 99
	assert_false(partida.tropas.contra_atacar(tropa.unidades[0], arqueiro), "junção pendente")
	tropa.juntar_com = 0
	assert_true(partida.tropas.contra_atacar(tropa.unidades[0], arqueiro))


func test_tropa_so_de_arqueiros_fica_no_castelo() -> void:
	var tropa := _tropa_no_castelo(Vector2(0, -1), Fabrica.lista([Fabrica.arqueiro(), Fabrica.arqueiro()]))
	var arqueiro := _arqueiro_inimigo(19.0)
	assert_false(partida.tropas.contra_atacar(tropa.unidades[0], arqueiro))


## Mudou em 21/12/2026, pedido do John (contra-ataque em bloco): antes, a tropa parada numa rota não usava a
## defesa do castelo e só a unidade atingida saía; depois, ela também sai inteira, e volta ao ponto da rota.
func test_a_tropa_na_rota_tambem_sai_inteira_e_guarda_o_ponto_da_rota() -> void:
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 15.0, _infantarias_fortes())
	var arqueiro := _arqueiro_inimigo(19.0)
	assert_true(partida.tropas.contra_atacar(tropa.unidades[0], arqueiro))
	assert_almost_eq(tropa.ponto_de_volta.s, 15.0, 0.0001)
	assert_false(tropa.ponto_de_volta.esta_no_castelo())


func test_ja_saindo_contra_um_arqueiro_outro_nao_troca_o_alvo() -> void:
	var tropa := _tropa_no_castelo(Vector2(0, -1))
	var primeiro := _arqueiro_inimigo(19.0)
	var segundo := _arqueiro_inimigo(19.5)
	assert_true(partida.tropas.contra_atacar(tropa.unidades[0], primeiro))
	assert_false(partida.tropas.contra_atacar(tropa.unidades[1], segundo))
	assert_eq(tropa.alvo_da_ordem, primeiro.id)


func test_a_ordem_do_jogador_apaga_a_volta() -> void:
	var tropa := _tropa_no_castelo(Vector2(3, 2))
	var arqueiro := _arqueiro_inimigo(16.0)
	assert_true(_ate_a_flechada())
	assert_not_null(tropa.ponto_de_volta)
	assert_eq(partida.mover_tropa(tropa.id, Vector2(-3, 2)), Recusa.NENHUMA)
	assert_null(tropa.ponto_de_volta, "a ordem do jogador vale mais")
	assert_eq(tropa.alvo_da_ordem, 0)
	Ajuda.assert_vetor(self, partida.mapa.ponto_de(tropa.ponto_de_defesa), partida.mapa.ponto_de(partida.mapa.posicao_mais_proxima(Vector2(-3, 2))))


func test_a_partida_com_a_defesa_do_castelo_se_repete_igual() -> void:
	var registros: Array[String] = []
	for _vez in 2:
		partida = Partida.new(Fabrica.fase_de_teste())
		_tropa_no_castelo(Vector2(3, 2))
		_arqueiro_inimigo(16.0)
		Ajuda.rodar(partida, 1500)
		registros.append(partida.registro.como_texto())
	assert_eq(registros[0], registros[1])


## Desde 22/12/2026, pedido do John: a tropa que sai do castelo também para nos inimigos do caminho e, acabada a
## luta, segue até o arqueiro. Cena: o arqueiro na borda (s = 19) e uma infantaria inimiga em s = 19,5, entre
## ele e a tropa, que morre na mão dela; depois a tropa chega a ele e o bloqueia.
func test_a_tropa_que_sai_do_castelo_luta_no_caminho_e_depois_segue_ate_o_arqueiro() -> void:
	var tropa := _tropa_no_castelo(Vector2(0, -1))
	var arqueiro := _arqueiro_inimigo(17.0)
	var parado := Fabrica.inimigo(0.0)
	var no_caminho := partida.criar_inimigo(parado, 0)
	no_caminho.s = 19.5
	assert_true(partida.tropas.contra_atacar(tropa.unidades[0], arqueiro))
	var ids := tropa.unidades.map(func(u: Unidade) -> int: return u.id)
	var lutou := false
	for _i in 1500:
		partida.avancar_passo()
		if ids.has(no_caminho.bloqueador):
			lutou = true
		if ids.has(arqueiro.bloqueador) or not partida.inimigos.has(arqueiro):
			break
	assert_true(lutou, "lutou com quem estava no caminho")
	assert_false(partida.inimigos.has(no_caminho), "e o matou")
	assert_true(ids.has(arqueiro.bloqueador) or not partida.inimigos.has(arqueiro), "depois foi até o arqueiro")
