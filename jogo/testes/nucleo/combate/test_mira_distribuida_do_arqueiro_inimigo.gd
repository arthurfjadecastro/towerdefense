extends GutTest
# Mira distribuída do arqueiro inimigo (#280; decisões do John #290 e #292, GDD v0.11, §11.4): cada arqueiro
# inimigo livre mira, entre as unidades vivas do jogador a até o raio dele em linha reta (das tropas
# paradas e das em marcha), a que tem menos arqueiros inimigos já mirando neste passo; empate, a mais
# próxima; empate, menor id. Com unidade livre no raio, dois arqueiros nunca miram a mesma; sem unidade
# livre, atira numa já mirada, a de menos miras (3 arqueiros e 2 unidades: 2 e 1, nunca 3 e 0). A
# distribuição se refaz a cada passo: morta uma unidade ou entrando outra no raio, as miras se redividem.
# Um arqueiro sozinho continua mirando a mais próxima.
# Mudou em 16/12/2026, pedido do John (#280; decisões #290 e #292): antes, cada arqueiro mirava a unidade
# mais próxima e vários miravam a mesma.
#
# Arqueiros inimigos parados (velocidade 0) em s = 4 da rota 0, o ponto (0,-21); as unidades do jogador
# são arqueiros de vida enorme (não contra-atacam) com a posição posta à mão, para as distâncias serem
# exatas: (0,-16) a 5 u, (3,-16) a 5,83 u, (0,-15) a 6 u e (0,-10) a 11 u (fora do raio de 7).
# Cada salva zera a espera dos arqueiros inimigos e roda um passo: as flechas novas no ar dizem as miras.

const Fabrica := preload("res://testes/apoio/fabrica.gd")
const Ajuda := preload("res://testes/apoio/ajuda.gd")

const A_5 := Vector2(0, -16)
const A_5_83 := Vector2(3, -16)
const A_6 := Vector2(0, -15)
const LONGE := Vector2(0, -10)

var partida: Partida


func before_each() -> void:
	partida = Partida.new(Fabrica.fase_de_teste())


func _ficha_do_arqueiro() -> FichaUnidade:
	var ficha := Fabrica.inimigo(0.0)
	ficha.id = &"arqueiro_inimigo_de_teste"
	ficha.linha = FichaUnidade.Linha.ARQUEIRO
	ficha.a_distancia = true
	ficha.bloqueio = 0
	ficha.raio = 7.0
	ficha.intervalo = 1.2
	ficha.velocidade_do_projetil = 20.0
	ficha.vida = 100000.0
	return ficha


func _arqueiros_inimigos(quantos: int) -> Array[Inimigo]:
	var lista: Array[Inimigo] = []
	for _i in quantos:
		var inimigo := partida.criar_inimigo(_ficha_do_arqueiro(), 0)
		inimigo.s = 4.0
		lista.append(inimigo)
	return lista


## Uma tropa de arqueiros do jogador, parada na rota 0, com as unidades nas posições dadas.
func _unidades_em(posicoes: Array) -> Tropa:
	var ficha := Fabrica.arqueiro()
	ficha.vida = 100000.0
	var fichas: Array[FichaUnidade] = []
	for _i in posicoes.size():
		fichas.append(ficha)
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0, fichas)
	_posicionar(tropa, posicoes)
	return tropa


func _posicionar(tropa: Tropa, posicoes: Array) -> void:
	for i in tropa.unidades.size():
		tropa.unidades[i].pos = posicoes[i]


## Um passo com todos os arqueiros inimigos prontos; devolve em quem cada flecha nova foi mirada.
func _salva() -> Array[int]:
	for inimigo in partida.inimigos:
		inimigo.espera = 0
	var antes := partida.projeteis.em_voo.duplicate()
	partida.avancar_passo()
	var alvos: Array[int] = []
	for projetil in partida.projeteis.em_voo:
		if not antes.has(projetil) and projetil.lado_do_alvo == FichaUnidade.Lado.JOGADOR:
			alvos.append(projetil.alvo)
	alvos.sort()
	return alvos


func _quantas_miras(alvos: Array[int], unidade: Unidade) -> int:
	return alvos.count(unidade.id)


func test_um_arqueiro_sozinho_mira_a_mais_proxima() -> void:
	var tropa := _unidades_em([A_6, A_5])
	_arqueiros_inimigos(1)
	var alvos := _salva()
	assert_eq(alvos, [tropa.unidades[1].id] as Array[int], "a de 5 u, não a de 6 u")


func test_dois_arqueiros_e_duas_unidades_miram_uma_cada() -> void:
	var tropa := _unidades_em([A_5, A_6])
	_arqueiros_inimigos(2)
	var alvos := _salva()
	assert_eq(_quantas_miras(alvos, tropa.unidades[0]), 1)
	assert_eq(_quantas_miras(alvos, tropa.unidades[1]), 1, "o segundo troca para a que está livre")


func test_tres_arqueiros_e_tres_unidades_miram_uma_cada() -> void:
	var tropa := _unidades_em([A_5, A_5_83, A_6])
	_arqueiros_inimigos(3)
	var alvos := _salva()
	for unidade in tropa.unidades:
		assert_eq(_quantas_miras(alvos, unidade), 1, "nunca dois na mesma com unidade livre")


func test_tres_arqueiros_e_duas_unidades_dividem_em_dois_e_um() -> void:
	var tropa := _unidades_em([A_5, A_6])
	_arqueiros_inimigos(3)
	var alvos := _salva()
	assert_eq(alvos.size(), 3)
	assert_eq(_quantas_miras(alvos, tropa.unidades[0]), 2, "a mais próxima fica com a mira a mais")
	assert_eq(_quantas_miras(alvos, tropa.unidades[1]), 1, "nunca 3 e 0")


func test_quatro_arqueiros_e_duas_unidades_dividem_em_dois_e_dois() -> void:
	var tropa := _unidades_em([A_5, A_6])
	_arqueiros_inimigos(4)
	var alvos := _salva()
	assert_eq(_quantas_miras(alvos, tropa.unidades[0]), 2)
	assert_eq(_quantas_miras(alvos, tropa.unidades[1]), 2)


## A unidade fora do raio de 7 u não entra na conta: os dois miram a única ao alcance.
func test_a_unidade_fora_do_raio_nao_entra_na_distribuicao() -> void:
	var tropa := _unidades_em([A_5, LONGE])
	_arqueiros_inimigos(2)
	var alvos := _salva()
	assert_eq(_quantas_miras(alvos, tropa.unidades[0]), 2)
	assert_eq(_quantas_miras(alvos, tropa.unidades[1]), 0)


## A distribuição se refaz a cada passo: morta uma unidade, as miras vão para a que sobrou.
func test_morta_uma_unidade_as_miras_se_redividem_no_passo_seguinte() -> void:
	var tropa := _unidades_em([A_5, A_6])
	_arqueiros_inimigos(2)
	var primeira := _salva()
	assert_eq(_quantas_miras(primeira, tropa.unidades[0]), 1)
	assert_eq(_quantas_miras(primeira, tropa.unidades[1]), 1)
	var viva := tropa.unidades[0]
	tropa.unidades[1].vida = 0.0
	_posicionar(tropa, [A_5, A_6])
	var segunda := _salva()
	assert_eq(segunda.size(), 2)
	assert_eq(_quantas_miras(segunda, viva), 2, "só sobrou ela")


## Entrando outra unidade no raio, as miras se redividem no passo seguinte.
func test_entrando_outra_unidade_no_raio_as_miras_se_redividem() -> void:
	var tropa := _unidades_em([A_5, LONGE])
	_arqueiros_inimigos(2)
	var primeira := _salva()
	assert_eq(_quantas_miras(primeira, tropa.unidades[0]), 2)
	_posicionar(tropa, [A_5, A_5_83])
	var segunda := _salva()
	assert_eq(_quantas_miras(segunda, tropa.unidades[0]), 1)
	assert_eq(_quantas_miras(segunda, tropa.unidades[1]), 1, "a que entrou no raio recebe uma mira")


## A unidade de tropa em marcha no raio entra na conta, como a das paradas.
func test_a_unidade_em_marcha_entra_na_conta() -> void:
	var parada := _unidades_em([A_5])
	var ficha := Fabrica.arqueiro()
	ficha.vida = 100000.0
	var em_marcha := Fabrica.tropa_parada(partida, Fabrica.lista([ficha]), Posicao.na_rota(0, 11.0))
	partida.tropas.definir_ponto(em_marcha, Posicao.na_rota(0, 18.0))
	em_marcha.unidades[0].pos = A_5_83
	assert_false(partida.tropas.esta_no_ponto(em_marcha), "em marcha")
	_arqueiros_inimigos(2)
	var alvos := _salva()
	assert_eq(_quantas_miras(alvos, parada.unidades[0]), 1)
	assert_eq(_quantas_miras(alvos, em_marcha.unidades[0]), 1, "a em marcha recebe a outra mira")


## Só unidades: nunca a torre nem o castelo; sem unidade no raio, o arqueiro nem para nem atira.
func test_sem_unidade_no_raio_ninguem_mira() -> void:
	_unidades_em([LONGE, LONGE])
	_arqueiros_inimigos(2)
	assert_eq(_salva().size(), 0)
