extends GutTest
# A praia de Troia como dado (GDD §2.2, §9, §10). Números [P]: proposta aguardando o John.

var ficha: FichaFase
var mapa: Mapa


func before_each() -> void:
	ficha = Catalogo.fase(&"praia_de_troia")
	mapa = Mapa.new(ficha)


func test_catalogo_de_fases() -> void:
	assert_eq(Catalogo.FASES, [&"praia_de_troia"])
	assert_not_null(ficha)
	assert_eq(ficha.id, &"praia_de_troia")
	assert_null(Catalogo.fase(&"nao_existe"))


func test_tres_rotas_de_50_a_65_u() -> void:
	assert_eq(mapa.rotas.size(), 3)
	for i in mapa.rotas.size():
		assert_between(mapa.rotas[i].comprimento, 50.0, 65.0, "comprimento da rota %d" % i)


func test_mapa_sem_problemas() -> void:
	assert_eq(mapa.problemas(), PackedStringArray())


func test_todo_fim_de_rota_fica_no_arco_da_meia_lua() -> void:
	# #201: as rotas terminam onde cruzam o arco de raio 20 em volta do centro (0, 36).
	var fins := [Vector2(-8.8244, 18.052), Vector2(0, 16), Vector2(8.3105, 17.8084)]
	for i in mapa.rotas.size():
		assert_almost_eq(mapa.rotas[i].fim().distance_to(ficha.centro_do_castelo), ficha.raio_do_castelo, Mapa.TOLERANCIA_DA_BORDA, "fim da rota %d" % i)
		assert_almost_eq(mapa.rotas[i].fim().distance_to(fins[i]), 0.0, 0.001, "fim da rota %d em %s" % [i, fins[i]])


func test_o_caminho_do_inimigo_e_a_rota_mais_a_reta_ate_o_portao() -> void:
	# N12 (#130, decisão #83): o inimigo cruza o castelo do fim da rota até o portão, em reta. Com a
	# meia-lua (#201), a travessia passa de 7 u para estas.
	var travessias := [12.5673, 11.0, 12.3916]
	for i in mapa.rotas.size():
		var reta := mapa.rotas[i].fim().distance_to(ficha.portao)
		assert_almost_eq(reta, travessias[i], 0.001, "travessia da rota %d" % i)
		assert_almost_eq(mapa.comprimento_ate_o_portao(i), mapa.rotas[i].comprimento + reta, 0.0001, "caminho da rota %d" % i)


func test_fins_de_rota_espacados() -> void:
	for i in mapa.rotas.size():
		for j in range(i + 1, mapa.rotas.size()):
			assert_gte(mapa.rotas[i].fim().distance_to(mapa.rotas[j].fim()), 5.0, "fins %d e %d" % [i, j])


## Mudou em 13/12/2026, pedido do John (#264: sobrava Ouro; "adicionar mais pontos de torres ao longo
## das rotas no mínimo umas 3"): antes 4 pontos, depois 7, um novo em cada rota (posições aprovadas pelo
## John na imagem do chat).
func test_sete_pontos_de_torre_em_terreno_livre() -> void:
	assert_eq(ficha.pontos_de_torre.size(), 7)
	var folga := ficha.largura_da_rota / 2.0 + 1.0
	for p in ficha.pontos_de_torre:
		assert_true(ficha.limites.has_point(p), "%s dentro dos limites" % p)
		assert_false(mapa.dentro_do_castelo(p), "%s fora do castelo" % p)
		assert_gt(p.distance_to(ficha.centro_do_castelo), ficha.raio_do_castelo, "%s fora do raio" % p)
		for i in mapa.rotas.size():
			var r := mapa.rotas[i]
			var perto := p.distance_to(r.ponto_em(r.s_mais_proximo(p)))
			assert_gte(perto, folga, "%s longe da rota %d" % [p, i])


## #202: cada ponto de torre vai para junto da borda da rota mais próxima dele antes: a 3,5 u do eixo
## (1 u fora da faixa de 5 u). A rota A tem um ponto, a B um e a C dois.
## Mudou em 13/12/2026, pedido do John (#264): mais um ponto em cada rota (o 4 na A, o 5 na B, o 6 na C),
## pela mesma regra; antes [0, 2, 1, 2], depois [0, 2, 1, 2, 0, 1, 2].
const ROTA_ALVO_DE_CADA_PONTO := [0, 2, 1, 2, 0, 1, 2]
## A distância do centro do ponto ao eixo da rota alvo: 3,5 u, com a folga do arredondamento das
## coordenadas a duas casas.
const MENOR_DISTANCIA_A_ROTA_ALVO := 3.45
const MAIOR_DISTANCIA_A_ROTA_ALVO := 3.55
## As posições de antes do #202.
const PONTOS_DE_TORRE_ANTES := [Vector2(-7.5, -21), Vector2(8.4, -11), Vector2(-6.8, -1), Vector2(4.7, 15)]


## A menor distância de `p` ao eixo da rota (só a linha da rota, sem a travessia).
func _ao_eixo(p: Vector2, rota: int) -> float:
	var r := mapa.rotas[rota]
	return p.distance_to(r.ponto_em(r.s_mais_proximo(p)))


func test_cada_ponto_de_torre_fica_junto_a_borda_da_rota_alvo() -> void:
	assert_eq(ficha.pontos_de_torre.size(), ROTA_ALVO_DE_CADA_PONTO.size())
	for k in ficha.pontos_de_torre.size():
		var p := ficha.pontos_de_torre[k]
		assert_between(_ao_eixo(p, ROTA_ALVO_DE_CADA_PONTO[k]), MENOR_DISTANCIA_A_ROTA_ALVO, MAIOR_DISTANCIA_A_ROTA_ALVO, "ponto %d %s junto à borda da rota %d" % [k, p, ROTA_ALVO_DE_CADA_PONTO[k]])


## De que lado do trecho mais próximo da rota `rota` o ponto `p` fica: 1 ou -1.
func _lado(p: Vector2, rota: int) -> float:
	var r := mapa.rotas[rota]
	var s := r.s_mais_proximo(p)
	return signf(r.direcao_em(s).cross(p - r.ponto_em(s)))


func test_cada_ponto_de_torre_ficou_do_mesmo_lado_da_rota_alvo_em_que_estava() -> void:
	# Os pontos que existiam antes do #202; os novos (#264) já nasceram no lugar.
	for k in PONTOS_DE_TORRE_ANTES.size():
		var alvo: int = ROTA_ALVO_DE_CADA_PONTO[k]
		var antes: Vector2 = PONTOS_DE_TORRE_ANTES[k]
		assert_ne(_lado(antes, alvo), 0.0, "o ponto %d de antes não está sobre o eixo" % k)
		assert_eq(_lado(ficha.pontos_de_torre[k], alvo), _lado(antes, alvo), "ponto %d do mesmo lado da rota %d" % [k, alvo])


## Mudou em 12/12/2026, pedido do John (#264): o raio da torre cresceu 50% (4,5 para 6,75) e o John
## decidiu no chat que a torre pode alcançar 2 rotas. Antes "alcança a rota alvo e só ela"; depois só
## "alcança a rota alvo".
func test_a_torre_base_alcanca_a_rota_alvo() -> void:
	# O núcleo mede o alcance em linha reta, do ponto da torre ao inimigo, com o raio do nível.
	var raio := ficha.torre.niveis[0].raio
	for k in ficha.pontos_de_torre.size():
		var p := ficha.pontos_de_torre[k]
		var alvo: int = ROTA_ALVO_DE_CADA_PONTO[k]
		assert_lte(_ao_eixo(p, alvo), raio, "ponto %d alcança o eixo da rota %d" % [k, alvo])


func test_pontos_das_rotas_dentro_dos_limites() -> void:
	for pontos in ficha.rotas:
		for p in pontos:
			assert_true(ficha.limites.has_point(p), "%s dentro dos limites" % p)


## Mudou no #250 (pedido do John): tropas e inimigos 40% mais rápidos pela base da fase; antes 1,2,
## depois 1,68 unidade de mapa por segundo.
func test_numeros_da_fase() -> void:
	# Mudou em 17/12/2026, pedido de John (velocidade geral +20%, ataque das tropas −20%, vida do Heitor −30%): a base,
	# antes 1,68, depois 2,016 (1,68 x 1,2), para tropas, herói e inimigos.
	assert_almost_eq(ficha.velocidade_base, 2.016, 0.001)
	assert_almost_eq(ficha.raio_do_castelo, 20.0, 0.001)
	assert_true(ficha.tem_centro_do_castelo)
	assert_eq(ficha.centro_do_castelo, Vector2(0, 36))
	assert_eq(ficha.portao, Vector2(0, 27))
	assert_true(mapa.dentro_do_castelo(ficha.portao), "o portão fica no castelo")
	assert_almost_eq(ficha.largura_da_rota, 5.0, 0.001)


## A porta do castelo, onde o inimigo entra e tira a vida (pedido do John, 21/12/2026: "ao entrar no castelo").
## Mudou em 22/12/2026, pedido do John ("pode mover o ponto para a muralha"), com o castelo em arco do Arthur (#301):
## antes (0, 31), na muralha do castelo antigo; depois (0, 32,5), na muralha nova, colada na base da tela. Mudou em
## 26/12/2026, pedido do John (sem a grama embaixo do castelo: a muralha desceu até a borda): depois (0, 33,5).
func test_a_porta_do_castelo_fica_na_muralha() -> void:
	assert_true(ficha.tem_porta_do_castelo)
	assert_eq(ficha.porta_do_castelo, Vector2(0, 33.5))


## Mudou no #250: a base da fase ficou 40% mais rápida; antes a faixa era de 40 a 55 s (de 41,8 a
## 43,2 s na prática), depois de 28 a 40 s (cerca de 30 s).
## Mudou em 17/12/2026, pedido de John (velocidade geral +20%, ataque das tropas −20%, vida do Heitor −30%): a base 20%
## mais rápida; a faixa, antes de 28 a 40 s (cerca de 30 s), depois de 23 a 34 s (cerca de 25 s).
func test_infantaria_atravessa_cada_rota_em_23_a_34_s() -> void:
	for i in mapa.rotas.size():
		var tempo := mapa.rotas[i].comprimento / ficha.velocidade_base
		assert_between(tempo, 23.0, 34.0, "tempo da rota %d" % i)


## Mudou no #250: a base da fase ficou 40% mais rápida; antes a faixa era de 40 a 55 s (de 51,0 a
## 53,7 s na prática), depois de 28 a 40 s (de 36 a 38 s).
## Mudou em 17/12/2026, pedido de John (velocidade geral +20%, ataque das tropas −20%, vida do Heitor −30%): a base 20%
## mais rápida; a faixa, antes de 28 a 40 s (de 36 a 38 s), depois de 23 a 34 s (de 30 a 32 s).
func test_infantaria_chega_ao_portao_em_23_a_34_s() -> void:
	# Rota mais a travessia do castelo (#201: a meia-lua não pode tirar o tempo da faixa).
	for i in mapa.rotas.size():
		var tempo := mapa.comprimento_ate_o_portao(i) / ficha.velocidade_base
		assert_between(tempo, 23.0, 34.0, "tempo até o portão da rota %d" % i)


## #250 (pedido do John): todos 40% mais rápidos. A velocidade em campo é o multiplicador da ficha vezes
## a base da fase; as fichas não mudam (1,0 é a infantaria), só a base.
func test_velocidades_em_campo_na_praia() -> void:
	# Mudou em 17/12/2026, pedido de John (herói fraco e recurso escasso na 0c55077: Heitor 1800/60/80, 50% mais rápido e regenerando 10 por segundo, tropas 30% mais rápidas, abate 25% maior, 2000 de Comida e 1200 de Ouro no começo): as tropas do
	# jogador 30% mais rápidas; antes 1,68, 1,68 e 2,688; depois 2,184 (1,3 x 1,68), 2,184 e 3,528 (2,1 x 1,68).
	var esperado := {
		# Mudou em 17/12/2026, pedido de John (Heitor com dano e regeneração altos na 10e3a41; mais velocidade): antes 2,184,
		# 2,184 e 3,528; depois 2,8392 (1,69 x 1,68), 2,8392 e 4,5864 (2,73 x 1,68).
		# Mudou em 17/12/2026, pedido de John (velocidade geral +20%, ataque das tropas −20%, vida do Heitor −30%): tudo 20%
		# mais rápido pela base (2,016); tropas antes 2,8392, 2,8392 e 4,5864, depois 3,40704 (1,69 x 2,016),
		# 3,40704 e 5,50368 (2,73 x 2,016); inimigos antes 1,68, 1,68 e 2,52, depois 2,016, 2,016 e 3,024.
		&"infantaria": 3.40704, &"arqueiro": 3.40704, &"cavalaria": 5.50368,
		&"fraco_infantaria_1": 2.016, &"fraco_arqueiro_1": 2.016, &"fraco_cavalaria_1": 3.024,
	}
	for id: StringName in esperado:
		var em_campo := Catalogo.unidade(id).velocidade * ficha.velocidade_base
		assert_almost_eq(em_campo, esperado[id], 0.001, "velocidade em campo de %s" % id)


func test_vidas_e_estrelas_do_gdd() -> void:
	# GDD §3.4: de 20 a 17 vidas, três estrelas; de 16 a 10, duas; de 9 a 1, uma.
	assert_eq(ficha.vidas, 20)
	assert_eq(ficha.estrelas_3_a_partir_de, 17)
	assert_eq(ficha.estrelas_2_a_partir_de, 10)


## Mudou no #208 (pedido do John): a partida começa com 700 de Comida e 500 de Ouro e não rende nada
## por segundo; antes 1000 e 1000, com 1 de cada por segundo depois da primeira onda. A renda continua
## no núcleo (pode voltar pelos dados); com 0, nada entra.
## Mudou no #250 (pedido do John): o início sobe 50%; antes 700 de Comida e 500 de Ouro, depois 1050 e
## 750. A renda por segundo continua 0.
func test_economia_da_praia() -> void:
	# Mudou em 13/12/2026, pedido do John (#264: comida 30% a mais): antes 1050, depois 1365.
	# Mudou em 13/12/2026, pedido do John (#264: "reduzir um pouco a comida 10%", depois da vitória com 3,3 mil de Comida sobrando): antes 1365,
	# depois 1229 (1365 x 0,9 = 1228,5, para cima).
	# Mudou em 16/12/2026, pedido de John (balanceamento depois da derrota na 5ª onda): Comida e Ouro
	# difíceis de juntar; Comida do começo antes 1229, depois 1500; Ouro antes 750, depois 900; retorno por
	# unidade morta antes 15%, depois 25%.
	# Mudou em 17/12/2026, pedido de John (herói fraco e recurso escasso na 0c55077): Comida do começo antes 1500,
	# depois 2000; Ouro antes 900, depois 1200.
	# Mudou em 22/12/2026, pedido do John ("a partida está bem difícil"; avaliação de balanceamento): Comida do
	# começo antes 2000, depois 2500.
	# Mudou em 26/12/2026, pedido do John (a sobra de Comida deixava a quantidade decidir a partida): Comida do começo antes 2500, depois 1000.
	assert_eq(ficha.comida_inicial, 1000)
	# Mudou em 18/12/2026, pedido de John (o jogo ficou rápido e difícil: defesa das tropas +20%, 2000 de Ouro no começo, dano das torres +20%): Ouro do começo antes 1200,
	# depois 2000, para dar para construir torres.
	# Mudou em 20/12/2026, pedido do John (vitória com 3 estrelas comprando tudo e ~3.274 de Ouro sobrando na 333c135): antes 2000, depois 1300.
	# Mudou em 21/12/2026, pedido do John ("quero que volte o ouro inicial para o padrão anterior"): Ouro inicial de volta a 2000 (antes 1300); o Ouro do abate continua 0,8.
	assert_eq(ficha.ouro_inicial, 2000)
	assert_eq(ficha.renda_de_comida_por_segundo, 0)
	assert_eq(ficha.renda_de_ouro_por_segundo, 0)
	assert_eq(ficha.retorno_por_unidade_morta, 0.25)
	assert_eq(ficha.fator_de_reagrupamento, 1.5)
	assert_eq(ficha.extra_da_antecipacao, 0.10)


func test_tres_presets_da_praia_comecam_vazios() -> void:
	var esperado := ["Pouco recurso", "Médio recurso", "Muito recurso"]
	assert_eq(ficha.presets.size(), 3)
	for i in esperado.size():
		assert_eq(ficha.presets[i].nome, esperado[i])
		assert_eq(ficha.presets[i].unidades.size(), 0, esperado[i])


func test_medidas_de_formacao_e_de_contato() -> void:
	assert_eq(ficha.espaco_entre_unidades, 1.0)
	assert_eq(ficha.unidades_por_fileira, 5)
	assert_eq(ficha.vagas_por_fileira, 3)
	assert_eq(ficha.largura_da_vaga, 5.5)
	assert_eq(ficha.profundidade_da_vaga, 2.5)
	assert_eq(ficha.distancia_do_mesmo_ponto, 2.5)
	assert_eq(ficha.contato_corpo_a_corpo, 1.0)


func test_a_praia_usa_a_torre_do_catalogo() -> void:
	assert_not_null(ficha.torre)
	# Mudou em 13/12/2026, pedido do John (#264: números num arquivo de balanceamento): antes a torre da
	# fase era o próprio arquivo (`resource_path` "res://dados/torres/torre.tres"); depois é a ficha
	# pronta, com o balanceamento, a mesma que o catálogo entrega.
	assert_eq(ficha.torre, Catalogo.torre())
	assert_eq(ficha.torre.custo_ouro, Catalogo.torre().custo_ouro)


func test_janela_de_antecipacao_de_15_s() -> void:
	# Decisão do John no #67: o sinalizador da próxima onda aparece nos últimos 15 s da espera.
	assert_eq(ficha.janela_de_antecipacao, 15.0)


## #201: o canto da meia-lua é castelo, e a tropa mandada para lá para a `Mapa.margem_das_laterais`
## (3 u) da lateral, com o bloco de 5 inteiro dentro dos limites (de 15 a 19).
func test_o_canto_da_meia_lua_e_aceito_e_a_tropa_para_longe_da_lateral() -> void:
	for caso in [[Vector2(19, 35), Vector2(17, 35)], [Vector2(-19, 35), Vector2(-17, 35)]]:
		var toque: Vector2 = caso[0]
		assert_true(mapa.dentro_do_castelo(toque), "%s é castelo" % toque)
		var p := mapa.posicao_mais_proxima(toque)
		assert_true(p.esta_no_castelo())
		assert_almost_eq(p.ponto.x, (caso[1] as Vector2).x, 0.0001, "%s" % toque)
		assert_almost_eq(p.ponto.y, (caso[1] as Vector2).y, 0.0001, "%s" % toque)
