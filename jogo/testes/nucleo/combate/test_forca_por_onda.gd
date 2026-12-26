extends GutTest
# Inimigos mais fortes a cada onda (#264, pedido do John em 12/12/2026: "5% por onda acumulativo.
# Ataque, defesa e vida dos inimigos", somado): o inimigo da onda n nasce com vida, ataque e defesa da
# ficha vezes 1 + `aumento_por_onda` × (n − 1). A onda 1 (e o inimigo fora de onda) é a ficha; na praia,
# 5% por onda, a onda 10 com +45%. Comida e Ouro do abate não mudam.

const Fabrica := preload("res://testes/apoio/fabrica.gd")
const Ajuda := preload("res://testes/apoio/ajuda.gd")


func _partida(aumento: float) -> Partida:
	var fase := Fabrica.fase_de_teste()
	fase.aumento_por_onda = aumento
	return Partida.new(fase)


func test_o_fator_soma_o_aumento_a_cada_onda_depois_da_primeira() -> void:
	var p := _partida(0.05)
	var ficha := Fabrica.inimigo()
	ficha.defesa = 5.0
	var esperados := { 0: 1.0, 1: 1.0, 2: 1.05, 3: 1.10, 10: 1.45 }
	for onda: int in esperados:
		var inimigo := p.criar_inimigo(ficha, 0, onda)
		var fator: float = esperados[onda]
		assert_almost_eq(inimigo.vida, ficha.vida * fator, 0.0001, "vida na onda %d" % onda)
		assert_almost_eq(inimigo.vida_maxima, ficha.vida * fator, 0.0001, "vida máxima na onda %d" % onda)
		assert_almost_eq(inimigo.ataque, ficha.ataque * fator, 0.0001, "ataque na onda %d" % onda)
		assert_almost_eq(inimigo.defesa, ficha.defesa * fator, 0.0001, "defesa na onda %d" % onda)


func test_sem_aumento_na_fase_o_inimigo_e_a_ficha() -> void:
	var p := _partida(0.0)
	var ficha := Fabrica.inimigo()
	var inimigo := p.criar_inimigo(ficha, 0, 7)
	assert_eq(inimigo.vida, ficha.vida)
	assert_eq(inimigo.ataque, ficha.ataque)
	assert_eq(inimigo.defesa, ficha.defesa)


## Mudou em 12/12/2026, pedido do John (#264, a partida ficou dura demais): antes 5% por onda, depois 3%
## (onda 10 com +27%).
## Mudou em 14/12/2026, pedido do John (#264: "o percentual de aumento de status dos inimigos deve ser
## reduzido para 2% por onda"): antes 3%, depois 2% (onda 10 com +18%).
## Mudou em 18/12/2026, decisão do Claude a pedido do John ("pense na melhor decisão e execute, o jogo
## não pode ficar muito difícil"), junto com 1,5× de inimigos da 4ª onda em diante: antes 2% por onda
## (onda 10 com +18%), depois 0% (os inimigos de toda onda com a força da ficha). A regra continua no
## jogo; só a praia deixa de usar. Antes `test_a_praia_aumenta_2_por_cento_por_onda`.
## Mudou em 20/12/2026, pedido do John (vitória com 3 estrelas e 0 vidas perdidas evoluindo as tropas;
## "um aumento de inimigos por ondas para trazer mais dificuldade"): antes 0%, depois 2% (onda 10 com
## +18%, o valor do GDD §10.2). Antes `test_a_praia_nao_aumenta_a_forca_por_onda`.
## Mudou em 22/12/2026, pedido do John ("a partida está bem difícil"; avaliação de balanceamento): antes 2%,
## depois 0% (os inimigos de toda onda com a força da ficha). Antes `test_a_praia_aumenta_2_por_cento_por_onda`.
func test_a_praia_nao_aumenta_a_forca_por_onda() -> void:
	assert_almost_eq(Catalogo.fase(&"praia_de_troia").aumento_por_onda, 0.0, 0.0001)


## O golpe do inimigo usa o ataque dele (com o aumento), e o golpe na tropa, a defesa dele.
func test_o_golpe_usa_o_ataque_e_a_defesa_do_inimigo_da_onda() -> void:
	var fracos := _partida(0.0)
	var fortes := _partida(0.5)
	var perdas: Array[float] = []
	var vidas_do_inimigo: Array[float] = []
	var ficha := Fabrica.inimigo()
	ficha.defesa = 5.0
	for p: Partida in [fracos, fortes]:
		var tropa := Fabrica.tropa_parada_na_rota_0(p, 10.0)
		var inimigo := p.criar_inimigo(ficha, 0, 2)
		inimigo.s = 9.0
		var vida_da_tropa := 0.0
		for unidade in tropa.unidades:
			vida_da_tropa += unidade.vida
		var vida_inicial := inimigo.vida
		Ajuda.rodar(p, 60)
		var depois := 0.0
		for unidade in tropa.unidades:
			depois += unidade.vida
		perdas.append(vida_da_tropa - depois)
		vidas_do_inimigo.append(vida_inicial - inimigo.vida)
	assert_gt(perdas[1], perdas[0], "o inimigo mais forte tira mais vida")
	assert_lt(vidas_do_inimigo[1], vidas_do_inimigo[0], "e perde menos (mais defesa)")


## A flecha do arqueiro inimigo sai com o ataque dele.
func test_a_flecha_do_inimigo_sai_com_o_ataque_da_onda() -> void:
	var p := _partida(0.5)
	var arqueiro := Fabrica.inimigo()
	arqueiro.a_distancia = true
	arqueiro.raio = 6.0
	var tropa := Fabrica.tropa_parada_na_rota_0(p, 10.0)
	var inimigo := p.criar_inimigo(arqueiro, 0, 3)
	inimigo.s = 5.0
	for _i in 40:
		p.avancar_passo()
		if not p.projeteis.em_voo.is_empty():
			break
	assert_false(p.projeteis.em_voo.is_empty(), "atirou")
	if not p.projeteis.em_voo.is_empty():
		assert_almost_eq(p.projeteis.em_voo[0].ataque, arqueiro.ataque * 2.0, 0.0001, "1 + 0,5 × 2")
	assert_not_null(tropa)
