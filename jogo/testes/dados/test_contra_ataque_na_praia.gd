extends GutTest
# A resposta às flechas no mapa de verdade (pedido do John em 26/12/2026, com fotos: "acredito que estamos com
# bugs no contra-ataque... fazer bastantes testes"). Um arqueiro inimigo sozinho desce uma rota e a tropa parada
# num lugar leva as flechas dele: ela tem de feri-lo antes de levar `LIMITE` flechadas seguidas.

## Com um arqueiro atirando a cada 1,2 s, dá quase 10 s.
const LIMITE := 8
const LUGARES_NO_CASTELO := [Vector2(-14, 22), Vector2(-6, 16), Vector2(-6, 22), Vector2(-2, 16), Vector2(2, 22),
		Vector2(6, 16), Vector2(6, 28), Vector2(14, 22)]
const PASSOS := 1200


func _tropa(partida: Partida, composicao: Dictionary, onde: Posicao) -> Tropa:
	var fichas: Array[FichaUnidade] = []
	for linha: StringName in composicao:
		for _i in composicao[linha]:
			fichas.append(Catalogo.unidade(linha))
	var tropa := partida.tropas.criar(fichas, onde)
	partida.tropas.definir_ponto(tropa, onde)
	tropa.posicao = tropa.ponto_de_defesa.copia()
	partida.tropas.colocar_no_lugar(tropa)
	return tropa


## O maior número de flechadas seguidas na tropa sem ela ferir o arqueiro. Composição vazia: o Heitor.
func _flechadas_sem_resposta(composicao: Dictionary, onde: Vector2, rota: int) -> int:
	var partida := Partida.new(Catalogo.fase(&"praia_de_troia"))
	# Sem o Heitor, que atrairia as flechas.
	partida.tropas.em_campo.erase(partida.heroi.tropa())
	var tropa: Tropa
	if composicao.is_empty():
		tropa = partida.tropas.criar([partida.fase.heroi] as Array[FichaUnidade], partida.mapa.posicao_mais_proxima(onde))
		partida.tropas.definir_ponto(tropa, tropa.posicao.copia())
		partida.tropas.colocar_no_lugar(tropa)
	else:
		tropa = _tropa(partida, composicao, partida.mapa.posicao_mais_proxima(onde))
	var arqueiro := partida.criar_inimigo(load("res://dados/inimigos/fraco_arqueiro_2.tres"), rota, 1)
	arqueiro.s = partida.mapa.rotas[rota].comprimento * 0.4
	var seguidas := 0
	var pior := 0
	var vida := arqueiro.vida
	for _i in PASSOS:
		partida.avancar_passo()
		for evento in partida.recolher_eventos():
			if evento.tipo == Evento.Tipo.UNIDADE_ATINGIDA_DE_LONGE and evento.tropa == tropa.id:
				seguidas += 1
		if arqueiro.vida < vida:
			vida = arqueiro.vida
			seguidas = 0
		pior = maxi(pior, seguidas)
		if not partida.inimigos.has(arqueiro) or tropa.unidades.is_empty() or pior >= LIMITE:
			break
	return pior


func _conferir_no_castelo(composicao: Dictionary) -> void:
	for onde: Vector2 in LUGARES_NO_CASTELO:
		for rota in 3:
			assert_lt(_flechadas_sem_resposta(composicao, onde, rota), LIMITE, "em %s, arqueiro da rota %d" % [onde, rota])


func test_dez_arqueiros_respondem_de_qualquer_lugar_do_castelo() -> void:
	_conferir_no_castelo({&"arqueiro": 10})


func test_cinco_arqueiros_respondem_de_qualquer_lugar_do_castelo() -> void:
	_conferir_no_castelo({&"arqueiro": 5})


func test_a_infantaria_responde_de_qualquer_lugar_do_castelo() -> void:
	_conferir_no_castelo({&"infantaria": 10})


func test_a_cavalaria_responde_de_qualquer_lugar_do_castelo() -> void:
	_conferir_no_castelo({&"cavalaria": 10})


func test_a_tropa_mista_responde_de_qualquer_lugar_do_castelo() -> void:
	_conferir_no_castelo({&"arqueiro": 8, &"infantaria": 2})


func test_na_rota_todas_respondem_ao_arqueiro_da_propria_rota() -> void:
	var mapa := Partida.new(Catalogo.fase(&"praia_de_troia")).mapa
	for composicao: Dictionary in [{&"arqueiro": 10}, {&"infantaria": 10}, {&"cavalaria": 10}, {&"arqueiro": 5, &"cavalaria": 5}]:
		for rota in 3:
			for parte in [0.7, 0.9]:
				var onde := mapa.rotas[rota].ponto_em(mapa.rotas[rota].comprimento * parte)
				assert_lt(_flechadas_sem_resposta(composicao, onde, rota), LIMITE, "%s na rota %d" % [composicao, rota])


func test_o_heitor_responde_de_qualquer_lugar_do_castelo() -> void:
	_conferir_no_castelo({})


func test_na_ponta_da_rota_todas_respondem_ate_ao_arqueiro_da_rota_vizinha() -> void:
	var mapa := Partida.new(Catalogo.fase(&"praia_de_troia")).mapa
	for rota in 3:
		var onde := mapa.rotas[rota].ponto_em(mapa.rotas[rota].comprimento * 0.95)
		for vizinha in 3:
			for composicao: Dictionary in [{&"arqueiro": 10}, {&"infantaria": 10}, {&"cavalaria": 10}]:
				assert_lt(_flechadas_sem_resposta(composicao, onde, vizinha), LIMITE, "%s, rota %d contra a %d" % [composicao, rota, vizinha])
