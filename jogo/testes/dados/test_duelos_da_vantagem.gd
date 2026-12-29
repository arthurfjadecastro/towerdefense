extends GutTest
# Os duelos de 1 contra 1 com as fichas do jogo (pedido do John em 23/12/2026: "esse balanceamento tem que funcionar em
# um teste de 1 para 1"), a tropa de cada evolução contra o inimigo do nível dela. O arqueiro inimigo contra a
# infantaria só vencia no nível 1 (desenho confirmado pelo John em 26/12/2026); desde 29/12/2026, em nenhum.

const Fabrica := preload("res://testes/apoio/fabrica.gd")
const PASSOS := 4000


## A unidade da `linha`, evoluída `nivel` vezes, parada na rota contra um inimigo da `outra`: ela vence?
func _vence(linha: StringName, outra: StringName, nivel: int) -> bool:
	var fase := Catalogo.fase(&"praia_de_troia")
	var partida := Partida.new(fase)
	partida.tropas.em_campo.erase(partida.heroi.tropa())
	partida.economia.ouro = 10000
	partida.era = 3
	var base := Catalogo.unidade(linha)
	for _i in nivel:
		assert_eq(partida.evoluir_tropa(base), Recusa.NENHUMA)
	var s := partida.mapa.rotas[0].comprimento * 0.6
	var tropa := Fabrica.tropa_parada(partida, Fabrica.lista([partida.ficha_atual(base)]), Posicao.na_rota(0, s))
	var inimigo := partida.criar_inimigo(Catalogo.unidade(StringName("fraco_%s_%d" % [outra, nivel + 1])), 0, 1)
	inimigo.s = s * 0.4
	for _i in PASSOS:
		partida.avancar_passo()
		if tropa.unidades.is_empty():
			return false
		if not partida.inimigos.has(inimigo):
			return true
	fail_test("%s contra %s não terminou" % [linha, outra])
	return false


func test_os_numeros_do_jogo() -> void:
	var fase := Catalogo.fase(&"praia_de_troia")
	assert_almost_eq(fase.dano_com_vantagem, 1.5, 0.0001)
	assert_almost_eq(fase.dano_com_desvantagem, 0.6, 0.0001)


func test_a_tropa_em_vantagem_vence_nos_tres_niveis() -> void:
	for nivel in 3:
		for duelo: Array in [[&"infantaria", &"cavalaria"], [&"cavalaria", &"arqueiro"], [&"arqueiro", &"infantaria"]]:
			assert_true(_vence(duelo[0], duelo[1], nivel), "%s x %s, nível %d" % [duelo[0], duelo[1], nivel + 1])


func test_a_tropa_em_desvantagem_perde() -> void:
	for nivel in 3:
		for duelo: Array in [[&"cavalaria", &"infantaria"], [&"arqueiro", &"cavalaria"]]:
			assert_false(_vence(duelo[0], duelo[1], nivel), "%s x %s, nível %d" % [duelo[0], duelo[1], nivel + 1])
	# Mudou em 29/12/2026, pedido do John (lutas longas, opção B: vida dos dois lados e ataque das torres x 4, metade dos inimigos): com a luta
	# mais longa, as flechas da aproximação pesam menos, e a infantaria passa a vencer o arqueiro também no nível 1 (antes perdia).
	assert_true(_vence(&"infantaria", &"arqueiro", 0), "infantaria x arqueiro, nível 1")
