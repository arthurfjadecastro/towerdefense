extends GutTest
# Arqueiros do jogador (GDD §11.4 e §5.5): atiram de longe sem sair do lugar. O arqueiro de tropa
# parada no ponto escolhe, a cada disparo, entre os que estão a até o raio dele em linha reta do
# ponto de defesa da tropa, o com menos flechas já miradas no passo (combate distribuído, #264; antes,
# sempre o mais avançado) e, no empate, o mais avançado (menor falta até o portão; empate, menor id)
# (decisões #65 e #128: quem atira mede em linha reta). A flecha sai da posição dele e o dano entra
# na chegada, com a fonte arqueiro.
#
# Contas usadas abaixo. Rota 0 reta de (0,-25) a (0,-5). O arqueiro da `Fabrica` com o raio 7 do
# plano: ataque 10, intervalo 1 s (20 passos), bloqueio 0, flecha a 20 u/s (1 u por passo). Inimigo
# de teste: vida 100, defesa 0, raio 3. Tropa de 2 arqueiros parada em rota 0, s = 10: ponto
# (0,-15), arqueiros em (0,5;-15) e (-0,5;-15). A mira é decidida na etapa de bloqueios, com as
# posições do começo do passo, e o disparo sai depois do movimento, junto com o das torres; a flecha
# lançada na chamada T já anda na chamada T e chega quando falta 1 u ou menos.
#
# Flecha contra alvo parado a d u: depois do voo da chamada T + k faltam d − (k + 1); ela chega na
# chamada em que falta no máximo 1 antes do voo, T + ceil(d − 1) (com d − 1 inteiro ou quase, a
# folga de 0,0001 decide). Inimigo parado em s = 5, (0,-20), a √(0,25 + 25) = 5,0249 u dos dois
# arqueiros: faltam 4,0249, 3,0249, 2,0249, 1,0249 depois das chamadas T a T + 3; na T + 4 ainda
# falta mais que 1 e ela anda (0,0249); chega na T + 5.

const Fabrica := preload("res://testes/apoio/fabrica.gd")
const Ajuda := preload("res://testes/apoio/ajuda.gd")

var partida: Partida


func before_each() -> void:
	partida = Partida.new(Fabrica.fase_de_teste())


func _arqueiro() -> FichaUnidade:
	var ficha := Fabrica.arqueiro()
	ficha.raio = 7.0
	return ficha


func _dois_arqueiros(s: float = 10.0) -> Tropa:
	return Fabrica.tropa_parada_na_rota_0(partida, s, [_arqueiro(), _arqueiro()])


func _parado(s: float, rota: int = 0) -> Inimigo:
	var inimigo := partida.criar_inimigo(Fabrica.inimigo(0.0), rota)
	inimigo.s = s
	return inimigo


func _ate_a_chamada(chamada: int) -> void:
	Ajuda.rodar(partida, chamada - partida.relogio.passo)


## Roda até a chamada `ultima` e devolve, na ordem dos ids, a chamada em que cada flecha foi
## lançada (a primeira em que ela aparece em voo: a esta distância nenhuma chega na chamada em que
## sai) e o alvo dela.
func _lancamentos_ate(ultima: int) -> Array:
	var vistos: Dictionary = {}
	var lancamentos: Array = []
	while partida.relogio.passo < ultima:
		partida.avancar_passo()
		for projetil in partida.projeteis.em_voo:
			if not vistos.has(projetil.id):
				vistos[projetil.id] = true
				lancamentos.append([partida.relogio.passo, projetil.alvo])
	return lancamentos


func test_fora_do_raio_nenhuma_flecha_e_ao_entrar_os_dois_atiram_a_cada_20_passos() -> void:
	# O inimigo nasce em s = 0 antes da chamada 1 e anda: a decisão da chamada k o vê em
	# s = 0,05 × (k − 1), a 10 − s u do ponto. Entra no raio 7 com s = 3: chamada 61 (na 60, a
	# 7,05 u). Vida 1000, para não morrer no teste.
	var tropa := _dois_arqueiros()
	var ficha := Fabrica.inimigo()
	ficha.vida = 1000.0
	var inimigo := partida.criar_inimigo(ficha, 0)
	var id := inimigo.id
	var esperado: Array = []
	for chamada in [61, 81, 101, 121, 141]:
		esperado.append([chamada, id])
		esperado.append([chamada, id])
	assert_eq(_lancamentos_ate(141), esperado)
	assert_eq(tropa.unidades[0].espera, 19, "o intervalo voltou a 20 na 141 e já contou um passo")


func test_os_arqueiros_nao_saem_do_lugar() -> void:
	var tropa := _dois_arqueiros()
	_parado(5.0)
	for n in range(1, 90):
		_ate_a_chamada(n)
		Ajuda.assert_vetor(self, tropa.unidades[0].pos, Vector2(0.5, -15))
		Ajuda.assert_vetor(self, tropa.unidades[1].pos, Vector2(-0.5, -15))


func test_cada_flecha_tira_10_na_chegada_e_ele_morre_com_a_decima() -> void:
	# Parado em s = 5: disparos nas chamadas 1, 21, 41, 61 e 81, as duas flechas chegam juntas
	# 5 chamadas depois: 6, 26, 46, 66 e 86. A 10ª o mata na 86.
	_dois_arqueiros()
	var inimigo := _parado(5.0)
	_ate_a_chamada(5)
	assert_eq(inimigo.vida, 100.0)
	_ate_a_chamada(6)
	assert_eq(inimigo.vida, 80.0, "as duas primeiras chegam na 6")
	_ate_a_chamada(85)
	assert_eq(inimigo.vida, 20.0)
	assert_true(partida.inimigos.has(inimigo))
	_ate_a_chamada(86)
	assert_false(partida.inimigos.has(inimigo), "morre com a 10ª, na 86")
	assert_eq(partida.registro.abates_por_fonte, [0, 1, 0, 0] as Array[int])
	assert_eq(partida.registro.dano_por_fonte, [0.0, 100.0, 0.0, 0.0] as Array[float])
	assert_eq(partida.registro.valor_de("abates por fonte"), "0, 1, 0, 0")


## Mudou em 14/12/2026, pedido do John (#264, combate distribuído): cada arqueiro mira o ao alcance com
## menos flechas miradas (empate, o mais avançado). Antes, os dois atiravam em B, o mais avançado, até
## ele morrer na 85, e só depois em A.
func test_dois_ao_alcance_cada_arqueiro_atira_num() -> void:
	# A em s = 5 (id menor) e B em s = 6, (0,-19), a √(0,25 + 16) = 4,0311 u: B é o mais avançado.
	# A cada disparo o 1º atira em B e o 2º em A. As flechas a B chegam 4 chamadas depois de sair e as
	# a A, 5. Até a 101 chegaram 5 flechas em cada (disparos 1 a 81): os dois com 50.
	_dois_arqueiros()
	var a := _parado(5.0)
	var b := _parado(6.0)
	var esperado: Array = []
	for chamada in [1, 21, 41, 61, 81, 101]:
		esperado.append([chamada, b.id])
		esperado.append([chamada, a.id])
	assert_eq(_lancamentos_ate(101), esperado)
	assert_eq(b.vida, 50.0)
	assert_eq(a.vida, 50.0)


func test_inimigos_de_rotas_diferentes_vale_a_menor_falta_ate_o_portao() -> void:
	# Tropa no castelo, ponto (0,-4); arqueiros em (0,5;-4) e (-0,5;-4). A na rota 0 em s = 15,
	# (0,-10), a 6 u, falta 25 − 15 = 10. B na rota 1 em s = 16, (-9,0), a √(81 + 16) = 9,85: fora.
	# C na rota 1 em s = 19, (-6,0), a √(36 + 16) = 7,21: fora. D na rota 2 em s = 26, (9,0), a
	# √(81 + 16) = 9,85: fora. E na rota 1 em s = 19,5, (-5,5;0), a √(30,25 + 16) = 6,80: dentro, falta
	# 25 − 19,5 = 5,5: é o mais avançado.
	Fabrica.tropa_parada(partida, Fabrica.lista([_arqueiro(), _arqueiro()]), Posicao.no_castelo(Vector2(0, -4)))
	var a := _parado(15.0, 0)
	_parado(16.0, 1)
	_parado(19.0, 1)
	_parado(26.0, 2)
	var e := _parado(19.5, 1)
	# Mudou em 14/12/2026, pedido do John (#264, combate distribuído): o 1º atira em E, o mais avançado,
	# e o 2º em A, o outro ao alcance, com menos flechas miradas (antes, os dois em E).
	assert_eq(_lancamentos_ate(1), [[1, e.id], [1, a.id]])


func test_atira_em_outra_rota_pela_linha_reta_mesmo_com_o_caminho_a_pe_maior_que_o_raio() -> void:
	# Fase com a rota 1 paralela à rota 0, a 2 u (a de test_excedente_ataca.gd): de (-2,-25) a
	# (-2;-4,5826), 20,4174 u. Tropa de arqueiros no castelo, ponto (0,-4), perto do fim da rota 0.
	# Inimigo parado na rota 1 em s = 15, (-2,-10): em linha reta, √(4 + 36) = 6,32 u, dentro do
	# raio 7; a pé, do ponto ao fim da rota 1, √(4 + 0,3394) = 2,083, mais 20,4174 − 15: 7,50 u.
	var fase := Fabrica.fase_de_teste()
	fase.rotas = [
		PackedVector2Array([Vector2(0, -25), Vector2(0, -5)]),
		PackedVector2Array([Vector2(-2, -25), Vector2(-2, -sqrt(21.0))]),
	]
	partida = Partida.new(fase)
	var tropa := Fabrica.tropa_parada(partida, Fabrica.lista([_arqueiro(), _arqueiro()]), Posicao.no_castelo(Vector2(0, -4)))
	var inimigo := _parado(15.0, 1)
	assert_gt(partida.mapa.distancia_a_pe(tropa.ponto_de_defesa, partida.mapa.posicao_do(inimigo)), 7.0)
	assert_eq(_lancamentos_ate(1), [[1, inimigo.id], [1, inimigo.id]])


func test_tropa_mista_as_infantarias_bloqueiam_os_arqueiros_atiram_e_ele_morre_mais_cedo() -> void:
	# Mudou em 12/12/2026, pedido do John (#264): no bloco as infantarias ficam na frente e os
	# arqueiros atrás. 2 infantarias em (±0,5;-15) e 2 arqueiros em (±0,5;-14), em rota 0, s = 10.
	# Inimigo parado em s = 7, (0,-18): as infantarias empatam a 3,0414 u; bloqueia a de menor id e a
	# outra ajuda; as duas encostam na 41 (2,0414 − 0,05 × 40 ≤ 0,05). Os arqueiros, a √16,25 ≈ 4,03 u,
	# atiram na 1, 21, 41…, e as flechas chegam na T + 4. Vida: 80 (5), 60 (25), 40 (41, infantarias),
	# 20 (45, flechas), 0 (61, infantarias): morre na 61, abatido pela infantaria, não na 128. Dano
	# que saiu da vida: 40 das infantarias e 60 das flechas. Antes, com os quatro lado a lado: 80 (4),
	# 60 (24), 50, 30, 20, 10, e morria na 64 pelos arqueiros (30 e 70 de dano).
	var mista := Fabrica.lista([Fabrica.infantaria(), Fabrica.infantaria(), _arqueiro(), _arqueiro()])
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0, mista)
	var inimigo := _parado(7.0)
	_ate_a_chamada(1)
	assert_eq(inimigo.bloqueador, tropa.unidades[0].id)
	assert_eq(tropa.unidades[1].alvo, inimigo.id, "a outra ajuda")
	assert_eq(tropa.unidades[2].alvo, 0, "arqueiro não bloqueia nem ajuda")
	_ate_a_chamada(5)
	assert_eq(inimigo.vida, 80.0)
	_ate_a_chamada(41)
	assert_eq(inimigo.vida, 40.0)
	_ate_a_chamada(60)
	assert_eq(inimigo.vida, 20.0)
	_ate_a_chamada(61)
	assert_false(partida.inimigos.has(inimigo), "morre na 61, não na 128")
	assert_eq(partida.registro.abates_por_fonte, [1, 0, 0, 0] as Array[int])
	assert_eq(partida.registro.dano_por_fonte, [40.0, 60.0, 0.0, 0.0] as Array[float])


func test_tropa_andando_nao_atira_e_atira_na_chamada_seguinte_a_chegada() -> void:
	# Mudou em 15/12/2026, pedido do John (#280; GDD v0.11, §7.3 e §11.5): a tropa em marcha segue
	# inteira até o destino sem atirar, e os arqueiros só atacam ao chegar. Antes (12/12/2026, #264),
	# eles paravam em (±0,5;-16,05), a 7 u do inimigo, e atiravam na 22 e na 42, com a tropa ainda
	# andando. Agora: o inimigo parado em s = 2, (0,-23), está a 8 u da tropa em s = 10 quando ela é
	# mandada para s = 7, (0,-18), rumo a ele: 3 u, chega na 60. Desde a 21 ele está a 7 u ou menos
	# dela, e ela não atira nem para: os arqueiros andam com ela. Na 61, parada no ponto, a 5 u dele,
	# os dois atiram.
	var tropa := _dois_arqueiros()
	var inimigo := _parado(2.0)
	assert_eq(partida.mover_tropa(tropa.id, Vector2(0, -18)), Recusa.NENHUMA)
	assert_eq(_lancamentos_ate(42), [], "não para nem atira andando")
	assert_almost_eq(tropa.unidades[0].pos.y, -17.1, 0.001, "o arqueiro anda com a tropa")
	assert_eq(_lancamentos_ate(59), [])
	assert_false(partida.tropas.esta_no_ponto(tropa))
	assert_eq(_lancamentos_ate(60), [])
	assert_true(partida.tropas.esta_no_ponto(tropa), "chega na 60")
	assert_eq(_lancamentos_ate(61), [[61, inimigo.id], [61, inimigo.id]], "e atira na 61")


func test_flecha_no_ar_quando_o_alvo_morre_por_outra_causa_some() -> void:
	# Parado em s = 5: as flechas da chamada 1 chegariam na 6. Ele é zerado à mão depois da 3 e sai
	# na 4; na 5 as flechas somem.
	_dois_arqueiros()
	var inimigo := _parado(5.0)
	_ate_a_chamada(3)
	assert_eq(partida.projeteis.em_voo.size(), 2)
	inimigo.vida = 0.0
	_ate_a_chamada(4)
	assert_false(partida.inimigos.has(inimigo))
	assert_eq(partida.projeteis.em_voo.size(), 2, "ainda no ar na 4")
	_ate_a_chamada(5)
	assert_eq(partida.projeteis.em_voo.size(), 0, "somem na 5, sem buscar outro")
	assert_eq(partida.registro.dano_por_fonte, [0.0, 0.0, 0.0, 0.0] as Array[float])
	assert_eq(partida.registro.abates_por_fonte, [0, 0, 0, 0] as Array[int])
