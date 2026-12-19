extends GutTest
# Trava de alvo da torre (GDD §9, ao pé da letra): fica no primeiro inimigo que entrou no raio até
# ele morrer, mesmo bloqueado; morto, passa ao que entrou depois; se ele sai vivo do raio, passa ao
# mais próximo. O raio é medido em linha reta do ponto da torre [P, #65].
#
# Torre no ponto 1 da fase de teste, (10,-10), raio 12 na base. A rota 0 é a reta x = 0 de y = -25
# (s = 0) a y = -5 (s = 20): a torre a alcança onde 10² + (y + 10)² ≤ 12², ou seja |y + 10| ≤ √44
# = 6,633. O inimigo da `Fabrica` anda 1 × 1 × 0,05 = 0,05 u por passo. A torre escolhe o alvo antes
# do movimento: no passo n (contado a partir de 0) o inimigo criado antes do passo 0 está em
# s = 0,05 × n.
#
# A torre também atira (a vida dos inimigos daqui é alta para nenhuma flecha matar): a única morte
# de cada teste é a feita à mão.

const Fabrica := preload("res://testes/apoio/fabrica.gd")
const Ajuda := preload("res://testes/apoio/ajuda.gd")
const Roteiro := preload("res://testes/apoio/roteiro.gd")

var partida: Partida


func before_each() -> void:
	partida = Partida.new(Fabrica.fase_de_teste())


func _duro(velocidade: float = 1.0) -> FichaUnidade:
	var ficha := Fabrica.inimigo(velocidade)
	ficha.vida = 1000000.0
	return ficha


## Inimigo parado (velocidade 0) na rota `rota`, em `s`.
func _parado(rota: int, s: float) -> Inimigo:
	var inimigo := partida.criar_inimigo(_duro(0.0), rota)
	inimigo.s = s
	return inimigo


func _torre() -> Torre:
	return partida.torres.no_ponto(1)


func test_sem_inimigo_no_raio_sem_alvo_e_trava_no_passo_em_que_ele_entra() -> void:
	partida.construir_torre(1)
	var inimigo := partida.criar_inimigo(_duro(), 0)
	# Entra quando -25 + s ≥ -10 - 6,633, ou seja s ≥ 25 - 16,633 = 8,367: 0,05 × n ≥ 8,367 dá
	# n ≥ 167,3, então o passo 168. Rodados 168 passos (0 a 167), ainda fora.
	Ajuda.rodar(partida, 168)
	assert_eq(_torre().alvo, 0)
	assert_eq(_torre().na_mira, [] as Array[int])
	Ajuda.rodar(partida, 1)
	assert_eq(_torre().alvo, inimigo.id)
	assert_eq(_torre().na_mira, [inimigo.id] as Array[int])


func test_fica_no_primeiro_mesmo_com_o_segundo_no_raio_e_passa_ao_segundo_quando_ele_morre() -> void:
	partida.construir_torre(1)
	var primeiro: Inimigo = partida.criar_inimigo(_duro(), 0)
	var segundo: Array[Inimigo] = []
	var acoes: Array[Dictionary] = [
		{ "passo": 20, "fazer": func(p: Partida) -> void: segundo.append(p.criar_inimigo(_duro(), 0)) },
	]
	# O primeiro entra no passo 168 e o segundo, criado antes do passo 20, no 188.
	Roteiro.rodar(partida, 300, acoes)
	assert_eq(_torre().na_mira, [primeiro.id, segundo[0].id] as Array[int])
	assert_eq(_torre().alvo, primeiro.id)
	primeiro.vida = 0.0
	Ajuda.rodar(partida, 1)
	assert_eq(_torre().alvo, segundo[0].id, "o que entrou no raio depois dele")
	assert_eq(_torre().na_mira, [segundo[0].id] as Array[int])


func test_alvo_que_chega_ao_castelo_da_lugar_ao_seguinte() -> void:
	# Mudou na N12 (#83): a chegada é no portão, a 14,1 u da torre do ponto 1, fora do raio de 12;
	# o teste dá à torre o raio de 20 para o alvo estar no raio até chegar.
	var fase := Fabrica.fase_de_teste()
	fase.torre.niveis[0].raio = 20.0
	partida = Partida.new(fase)
	partida.construir_torre(1)
	var primeiro: Inimigo = partida.criar_inimigo(_duro(), 0)
	var segundo: Array[Inimigo] = []
	var acoes: Array[Dictionary] = [
		{ "passo": 20, "fazer": func(p: Partida) -> void: segundo.append(p.criar_inimigo(_duro(), 0)) },
	]
	# O primeiro chega ao portão (s = 25) com o movimento do passo 499 e sai no castelo desse
	# passo; no passo 500 a torre já não o encontra. O portão fica dentro do raio de 20 (14,1 u).
	Roteiro.rodar(partida, 500, acoes)
	assert_eq(_torre().alvo, primeiro.id)
	assert_eq(partida.registro.chegadas_por_rota[0], 1)
	Ajuda.rodar(partida, 1)
	assert_eq(_torre().alvo, segundo[0].id)
	assert_eq(_torre().na_mira, [segundo[0].id] as Array[int])


func test_alvo_que_sai_vivo_do_raio_passa_ao_mais_proximo_e_nao_ao_que_entrou_antes() -> void:
	# Com raio 12 a rota 0 acaba dentro do raio. Com 10,5 o trecho coberto é |y + 10| ≤ √(10,5² −
	# 10²) = 3,2016, de s = 11,798 a s = 18,2016, e o inimigo sai antes do fim da rota.
	var fase := Fabrica.fase_de_teste()
	fase.torre.niveis[0].raio = 10.5
	partida = Partida.new(fase)
	partida.construir_torre(1)
	var andando := partida.criar_inimigo(_duro(), 0)
	andando.s = 17.03
	var entrou_antes := _parado(0, 17.5)
	var mais_perto := _parado(0, 13.0)
	# Os três entram no passo 0, na ordem dos ids. Quem sobra: o de s = 17,5 está a |−7,5 + 10| =
	# 2,5 da reta da torre e o de s = 13 a |−12 + 10| = 2; o mais próximo é o de s = 13.
	# O que anda sai quando 17,03 + 0,05 × n > 18,2016, ou seja n > 23,4: no passo 24.
	Ajuda.rodar(partida, 24)
	assert_eq(_torre().alvo, andando.id)
	assert_eq(_torre().na_mira, [andando.id, entrou_antes.id, mais_perto.id] as Array[int])
	Ajuda.rodar(partida, 1)
	assert_eq(_torre().alvo, mais_perto.id)
	assert_eq(_torre().na_mira, [entrou_antes.id, mais_perto.id] as Array[int])


func test_inimigo_bloqueado_continua_alvo_mesmo_com_outro_mais_perto_e_mais_avancado() -> void:
	partida.construir_torre(1)
	var forte := Fabrica.infantaria()
	forte.vida = 1000000.0
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 13.0, [forte])
	var bloqueado: Inimigo = partida.criar_inimigo(_duro(), 0)
	var outro: Array[Inimigo] = []
	# Mudou na N9a: o outro é um arqueiro inimigo, que não toma presa (a regra do excedente, decisão
	# #64, é só do corpo a corpo); um corpo a corpo pararia para atacar. Mudou na N9b: o arqueiro
	# inimigo para para atirar em quem está no raio dele; com raio 0 ele não para por ninguém e
	# passa, como antes.
	var arqueiro := _duro()
	arqueiro.a_distancia = true
	arqueiro.raio = 0.0
	var acoes: Array[Dictionary] = [
		{ "passo": 40, "fazer": func(p: Partida) -> void: outro.append(p.criar_inimigo(arqueiro, 0)) },
	]
	# O primeiro entra no raio da torre no passo 168 e é bloqueado no passo 200 (s = 10, a 3 u a pé
	# do ponto de defesa em s = 13). A única unidade fica com ele, então o outro passa. No passo 420
	# o outro está em s = 0,05 × 380 = 19: mais avançado e mais perto da torre.
	Roteiro.rodar(partida, 420, acoes)
	assert_eq(bloqueado.bloqueador, tropa.unidades[0].id)
	assert_eq(outro[0].bloqueador, 0)
	assert_gt(outro[0].s, bloqueado.s)
	var torre_pos := _torre().pos
	assert_lt(torre_pos.distance_to(Ajuda.ponto_do(partida, outro[0])), torre_pos.distance_to(Ajuda.ponto_do(partida, bloqueado)))
	assert_eq(_torre().na_mira, [bloqueado.id, outro[0].id] as Array[int])
	assert_eq(_torre().alvo, bloqueado.id)


func test_com_rotas_diferentes_fica_no_primeiro_que_entrou() -> void:
	partida.construir_torre(1)
	# Rota 2: (25,-10) → (25,0) → (5,0). No trecho y = 0, x = 25 − (s − 10), e a torre alcança
	# |x − 10| ≤ 6,633: entra em s = 35 − 16,633 = 18,367, no passo 368. O da rota 0, criado antes
	# do passo 250, entra no passo 250 + 168 = 418.
	var da_rota_2: Inimigo = partida.criar_inimigo(_duro(), 2)
	var da_rota_0: Array[Inimigo] = []
	var acoes: Array[Dictionary] = [
		{ "passo": 250, "fazer": func(p: Partida) -> void: da_rota_0.append(p.criar_inimigo(_duro(), 0)) },
	]
	Roteiro.rodar(partida, 368, acoes)
	assert_eq(_torre().alvo, 0)
	Ajuda.rodar(partida, 1)
	assert_eq(_torre().alvo, da_rota_2.id)
	Ajuda.rodar(partida, 131)
	assert_eq(_torre().na_mira, [da_rota_2.id, da_rota_0[0].id] as Array[int])
	assert_eq(_torre().alvo, da_rota_2.id)
	da_rota_2.vida = 0.0
	Ajuda.rodar(partida, 1)
	assert_eq(_torre().alvo, da_rota_0[0].id)


func test_a_evolucao_aumenta_o_raio_da_mira() -> void:
	partida.construir_torre(1)
	# Em s = 6 o inimigo está em (0,-19): a √(10² + 9²) = 13,45 da torre, fora do raio 12 e dentro
	# do 14.
	var inimigo := _parado(0, 6.0)
	Ajuda.rodar(partida, 1)
	assert_eq(_torre().alvo, 0)
	assert_eq(partida.evoluir_torre(1), Recusa.NENHUMA)
	Ajuda.rodar(partida, 1)
	assert_eq(_torre().alvo, inimigo.id)


func test_dois_entrando_no_mesmo_passo_trava_no_de_menor_id() -> void:
	partida.construir_torre(1)
	# O de menor id está mais longe: (0,-16), a √136 = 11,66; o outro em (0,-10), a 10.
	var longe := _parado(0, 9.0)
	var perto := _parado(0, 15.0)
	Ajuda.rodar(partida, 1)
	assert_eq(_torre().na_mira, [longe.id, perto.id] as Array[int])
	assert_eq(_torre().alvo, longe.id)


func test_sem_inimigos_sem_alvo() -> void:
	partida.construir_torre(1)
	Ajuda.rodar(partida, 10)
	assert_eq(_torre().alvo, 0)
	assert_eq(_torre().na_mira, [] as Array[int])


func test_partida_sem_torres_roda_com_inimigos() -> void:
	partida.criar_inimigo(Fabrica.inimigo(), 0)
	Ajuda.rodar(partida, 50)
	assert_eq(partida.torres.construidas.size(), 0)
	assert_eq(partida.inimigos.size(), 1)


func test_a_torre_escolhe_o_alvo_pela_posicao_real_dentro_do_circulo() -> void:
	# Torre do ponto 1, (10,-10), raio 12 (o real da fase). Inimigo parado na rota 0 em s = 23, 3 u
	# depois do fim da rota: ponto real (0,-2), a √(10² + 8²) = 12,81 da torre: fora. O fim da
	# rota, (0,-5), onde o ponto ficava preso antes da N12, está a √(10² + 5²) = 11,18: dentro.
	partida.construir_torre(1)
	var inimigo := _parado(0, 23.0)
	Ajuda.rodar(partida, 1)
	assert_eq(_torre().alvo, 0, "fora do raio pela posição real")
	assert_true(_torre().na_mira.is_empty())
	# Em s = 21 o ponto real é (0,-4), a √(10² + 6²) = 11,66: dentro, e a torre o escolhe.
	inimigo.s = 21.0
	Ajuda.rodar(partida, 1)
	assert_eq(_torre().alvo, inimigo.id, "dentro do raio pela posição real")
	# O caso espelhado (dentro pela posição real e fora pelo fim da rota) não existe nesta fase: a
	# travessia vai para o portão, que fica mais longe das torres do que o fim de cada rota.



## Pedido de John (18/12/2026): a torre de flechas caça o mais forte. No raio, ela mira o inimigo de mais
## vida máxima e troca para um mais forte que entre; entre iguais, vale a trava de sempre (os testes
## acima, todos com inimigos iguais).
func test_a_torre_de_flechas_troca_para_o_mais_forte_que_entra_no_raio() -> void:
	partida.construir_torre(1)
	var fraco := _parado(0, 15.0)
	Ajuda.rodar(partida, 1)
	assert_eq(_torre().alvo, fraco.id)
	var ficha := _duro(0.0)
	ficha.vida = 2000000.0
	var forte := partida.criar_inimigo(ficha, 0)
	forte.s = 16.0
	Ajuda.rodar(partida, 1)
	assert_eq(_torre().alvo, forte.id, "o de mais vida máxima, mesmo tendo entrado depois")
	forte.vida = 0.0
	Ajuda.rodar(partida, 1)
	assert_eq(_torre().alvo, fraco.id, "morto o forte, volta ao que restou")


## O mais forte é o de mais vida máxima, não o de mais vida agora: o ferido continua sendo caçado.
func test_a_torre_de_flechas_nao_larga_o_forte_ferido() -> void:
	partida.construir_torre(1)
	var ficha := _duro(0.0)
	ficha.vida = 2000000.0
	var forte := partida.criar_inimigo(ficha, 0)
	forte.s = 15.0
	Ajuda.rodar(partida, 1)
	assert_eq(_torre().alvo, forte.id)
	forte.vida = 10.0
	_parado(0, 16.0)
	Ajuda.rodar(partida, 1)
	assert_eq(_torre().alvo, forte.id)


## A catapulta não caça: continua na trava de sempre (o primeiro que entrou).
func test_a_catapulta_continua_no_primeiro_que_entrou() -> void:
	var fase := Fabrica.fase_com_catapulta()
	fase.ouro_inicial = 100000
	partida = Partida.new(fase)
	assert_eq(partida.construir_torre(1, 1), Recusa.NENHUMA)
	var fraco := _parado(0, 15.0)
	Ajuda.rodar(partida, 1)
	assert_eq(_torre().alvo, fraco.id)
	var ficha := _duro(0.0)
	ficha.vida = 2000000.0
	var forte := partida.criar_inimigo(ficha, 0)
	forte.s = 16.0
	Ajuda.rodar(partida, 1)
	assert_eq(_torre().alvo, fraco.id)
