extends GutTest
# Arqueiros atrás da linha (pedido do John, 12/12/2026, #264), parte 1:
# - no bloco da tropa, a cavalaria fica nas fileiras da frente, a infantaria no meio e os arqueiros
#   atrás, cada linha nas suas fileiras;
# - o arqueiro alcançado só bloqueia quando a tropa não tem mais corpo a corpo vivo (opção B): com
#   corpo a corpo vivo, quem o alcança bate nele sem ficar bloqueado, e ele segue atirando;
# - o arqueiro inimigo atira em unidade de tropa em marcha no raio dele.
# Saiu em 15/12/2026, pedido do John (#280; GDD v0.11, §7.3 e §11.5): o arqueiro da tropa em marcha
# parava e atirava assim que um inimigo entrava no raio dele; agora a tropa segue inteira até o destino
# sem atirar, e os arqueiros só atacam ao chegar.
#
# Rota 0 reta de (0,-25) a (0,-5), s cresce rumo ao castelo; espaço entre unidades 1 u.

const Fabrica := preload("res://testes/apoio/fabrica.gd")
const Ajuda := preload("res://testes/apoio/ajuda.gd")

var partida: Partida


func before_each() -> void:
	partida = Partida.new(Fabrica.fase_de_teste())


func _posicoes(tropa: Tropa) -> Array[Vector2]:
	var lista: Array[Vector2] = []
	for unidade in tropa.unidades:
		lista.append(unidade.pos)
	return lista


func test_cavalaria_na_frente_infantaria_no_meio_arqueiro_atras() -> void:
	# A frente (y local 0) olha para os inimigos; cada fileira seguinte fica 1 u mais perto do castelo.
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0, Fabrica.lista([Fabrica.arqueiro(), Fabrica.infantaria(), Fabrica.cavalaria()]))
	Ajuda.assert_pontos(self, partida.tropas.lugares(tropa), [Vector2(0, -13), Vector2(0, -14), Vector2(0, -15)])


func test_cada_linha_nas_suas_fileiras() -> void:
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0, Fabrica.lista([Fabrica.arqueiro(), Fabrica.infantaria(), Fabrica.infantaria()]))
	Ajuda.assert_pontos(self, partida.tropas.lugares(tropa), [Vector2(0, -14), Vector2(0.5, -15), Vector2(-0.5, -15)])


func _duro() -> FichaUnidade:
	var ficha := Fabrica.inimigo()
	ficha.vida = 1000.0
	return ficha


func _parado(s: float) -> Inimigo:
	var ficha := Fabrica.inimigo(0.0)
	ficha.vida = 100000.0
	ficha.ataque = 1.0
	var inimigo := partida.criar_inimigo(ficha, 0)
	inimigo.s = s
	return inimigo


## A infantaria, na frente em (0,-15), fica com X, parado em s = 11,8 (o mais avançado). A, em s = 11
## (0,-14), em cima do arqueiro (atrás, em (0,-14)), fica livre e toma o arqueiro como presa: com a
## infantaria viva, o arqueiro não o bloqueia, apanha e segue atirando nele.
func test_com_corpo_a_corpo_vivo_o_arqueiro_alcancado_nao_bloqueia() -> void:
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0, Fabrica.lista([Fabrica.infantaria(), Fabrica.arqueiro()]))
	var infantaria := tropa.unidades[0]
	var arqueiro := tropa.unidades[1]
	var x := _parado(11.8)
	var a := partida.criar_inimigo(_duro(), 0)
	a.s = 11.0
	for _i in 60:
		partida.avancar_passo()
		assert_ne(a.bloqueador, arqueiro.id, "o arqueiro não bloqueia com a infantaria viva")
	assert_eq(x.bloqueador, infantaria.id, "a infantaria segue com X")
	assert_eq(a.presa, arqueiro.id, "A ataca o arqueiro")
	assert_lt(arqueiro.vida, 100.0, "A bate no arqueiro")
	assert_lt(a.vida, 1000.0, "o arqueiro atira em A")


func test_sem_corpo_a_corpo_o_arqueiro_alcancado_bloqueia_como_antes() -> void:
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0, Fabrica.lista([Fabrica.arqueiro(), Fabrica.arqueiro()]))
	var a := partida.criar_inimigo(_duro(), 0)
	var bloqueado := false
	for _i in 400:
		partida.avancar_passo()
		if a.bloqueador != 0:
			bloqueado = true
			break
	assert_true(bloqueado)
	assert_true(tropa.unidades.any(func(u: Unidade) -> bool: return u.id == a.bloqueador))


## Mudou em 15/12/2026, pedido do John (#280; GDD v0.11, §7.3 e §11.5): antes (12/12/2026, #264) o
## arqueiro parava assim que X entrava no raio dele e atirava, enquanto a tropa seguia; depois a tropa
## inteira segue até o destino sem atirar, e o arqueiro só ataca ao chegar.
## Tropa de infantaria e arqueiro (raio 6) mandada de s = 18 para s = 3, passando por X, parado em s = 8:
## 15 u, 300 passos. Na marcha inteira, X no raio do arqueiro ou não, nenhuma flecha sai, X não perde
## vida e o arqueiro anda todo passo com a tropa. No ponto, com X a 5 u, no raio dele (e fora do raio 3
## da infantaria), ele atira.
func test_o_arqueiro_da_tropa_em_marcha_nao_para_nem_atira_e_so_ataca_ao_chegar() -> void:
	var arqueiro_de_longe := Fabrica.arqueiro()
	arqueiro_de_longe.raio = 6.0
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 18.0, Fabrica.lista([Fabrica.infantaria(), arqueiro_de_longe]))
	var arqueiro := tropa.unidades[1]
	var x := _parado(8.0)
	assert_eq(partida.mover_tropa(tropa.id, partida.mapa.ponto_de(Posicao.na_rota(0, 3.0))), Recusa.NENHUMA)
	var passos := 0
	var no_raio := 0
	while not partida.tropas.esta_no_ponto(tropa) and passos < 400:
		var antes := arqueiro.pos
		if antes.distance_to(partida.mapa.ponto_do(x)) <= 6.0:
			no_raio += 1
		partida.avancar_passo()
		passos += 1
		assert_eq(partida.projeteis.em_voo.size(), 0, "nenhuma flecha em marcha (passo %d)" % passos)
		assert_almost_eq(arqueiro.pos.distance_to(antes), 0.05, 0.0001, "o arqueiro anda todo passo (passo %d)" % passos)
	assert_eq(passos, 300, "a tropa chega quando chegaria sem X")
	assert_gt(no_raio, 100, "X esteve no raio do arqueiro durante a marcha")
	assert_eq(x.vida, 100000.0, "em marcha, nenhuma flecha em X")
	Ajuda.rodar(partida, 30)
	assert_lt(x.vida, 100000.0, "chegando, o arqueiro atira em X")


## Arqueiro inimigo parado em s = 3 (raio 7) e a tropa mandada de s = 18 a s = 1, passando por ele: ele
## atira na unidade da tropa em marcha.
func test_o_arqueiro_inimigo_atira_em_tropa_em_marcha_no_raio() -> void:
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 18.0)
	var ficha := Fabrica.inimigo(0.0)
	ficha.linha = FichaUnidade.Linha.ARQUEIRO
	ficha.a_distancia = true
	ficha.bloqueio = 0
	ficha.raio = 7.0
	ficha.intervalo = 1.2
	ficha.velocidade_do_projetil = 20.0
	ficha.vida = 100000.0
	var arqueiro := partida.criar_inimigo(ficha, 0)
	arqueiro.s = 3.0
	assert_eq(partida.mover_tropa(tropa.id, partida.mapa.ponto_de(Posicao.na_rota(0, 1.0))), Recusa.NENHUMA)
	var atingida_em_marcha := false
	for _i in 400:
		partida.avancar_passo()
		for evento in partida.recolher_eventos():
			if evento.tipo == Evento.Tipo.UNIDADE_ATINGIDA_DE_LONGE and not partida.tropas.esta_no_ponto(tropa):
				atingida_em_marcha = true
		if atingida_em_marcha or partida.tropas.esta_no_ponto(tropa):
			break
	assert_true(atingida_em_marcha)
