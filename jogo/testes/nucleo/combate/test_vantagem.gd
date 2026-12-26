extends GutTest
# A vantagem entre tropas (pedido do John em 23 e 26/12/2026, #284; GDD §7.5 e §11.6): infantaria vence cavalaria,
# cavalaria vence arqueiro e arqueiro vence infantaria. O golpe ou a flecha contra quem se vence vale mais, e contra
# quem vence, menos, dos dois lados. Herói, chefe e torre ficam de fora. Na fase de teste, 1,5 e 0,6.

const Fabrica := preload("res://testes/apoio/fabrica.gd")
const INF := FichaUnidade.Linha.INFANTARIA
const ARQ := FichaUnidade.Linha.ARQUEIRO
const CAV := FichaUnidade.Linha.CAVALARIA

var fase: FichaFase


func before_each() -> void:
	fase = Fabrica.fase_de_teste()
	fase.dano_com_vantagem = 1.5
	fase.dano_com_desvantagem = 0.6


func _inimigo_da(linha: FichaUnidade.Linha) -> FichaUnidade:
	var ficha := Fabrica.inimigo()
	ficha.linha = linha
	ficha.vida = 100000.0
	ficha.ataque = 10.0
	if linha == ARQ:
		ficha.a_distancia = true
		ficha.raio = 7.0
		ficha.velocidade_do_projetil = 20.0
	return ficha


func _tropa_da(linha: FichaUnidade.Linha) -> FichaUnidade:
	var ficha := Fabrica.tropa_de(linha, 50)
	ficha.vida = 100000.0
	ficha.ataque = 10.0
	return ficha


func test_o_triangulo() -> void:
	for caso: Array in [[INF, CAV], [CAV, ARQ], [ARQ, INF]]:
		assert_eq(Vantagem.vence(caso[0]), caso[1])
		assert_eq(Vantagem.perde_de(caso[1]), caso[0])
		assert_eq(Vantagem.no_dano(fase, _tropa_da(caso[0]), _inimigo_da(caso[1])), 1.5)
		assert_eq(Vantagem.no_dano(fase, _inimigo_da(caso[0]), _tropa_da(caso[1])), 1.5, "vale para o inimigo")
		assert_eq(Vantagem.no_dano(fase, _tropa_da(caso[1]), _inimigo_da(caso[0])), 0.6)
		assert_eq(Vantagem.no_dano(fase, _tropa_da(caso[0]), _inimigo_da(caso[0])), 1.0, "mesmo tipo")


func test_heroi_e_chefe_ficam_de_fora_batendo_e_apanhando() -> void:
	for linha: FichaUnidade.Linha in [INF, ARQ, CAV]:
		assert_eq(Vantagem.no_dano(fase, Fabrica.heroi(), _inimigo_da(linha)), 1.0)
		assert_eq(Vantagem.no_dano(fase, _inimigo_da(linha), Fabrica.heroi()), 1.0)
		assert_eq(Vantagem.no_dano(fase, Fabrica.chefe(), _tropa_da(linha)), 1.0)
		assert_eq(Vantagem.no_dano(fase, _tropa_da(linha), Fabrica.chefe()), 1.0)


func test_sem_os_numeros_na_fase_nada_muda() -> void:
	assert_eq(Vantagem.no_dano(Fabrica.fase_de_teste(), _tropa_da(INF), _inimigo_da(CAV)), 1.0)


## Uma unidade parada contra um inimigo que chega nela: o primeiro dano que cada um leva.
func _primeiros_danos(da_tropa: FichaUnidade.Linha, do_inimigo: FichaUnidade.Linha) -> Array[float]:
	var partida := Partida.new(fase)
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0, Fabrica.lista([_tropa_da(da_tropa)]))
	var inimigo := partida.criar_inimigo(_inimigo_da(do_inimigo), 0)
	inimigo.s = 5.0
	var danos: Array[float] = [0.0, 0.0]
	for _i in 600:
		partida.avancar_passo()
		if danos[0] == 0.0:
			danos[0] = 100000.0 - inimigo.vida
		if danos[1] == 0.0:
			danos[1] = 100000.0 - tropa.unidades[0].vida
	return danos


func test_no_jogo_os_golpes_e_as_flechas_dos_dois_lados_levam_a_vantagem() -> void:
	for caso: Array in [[INF, CAV, 15.0, 6.0], [CAV, INF, 6.0, 15.0], [ARQ, INF, 15.0, 6.0], [INF, ARQ, 6.0, 15.0],
			[CAV, ARQ, 15.0, 6.0], [ARQ, CAV, 6.0, 15.0], [INF, INF, 10.0, 10.0]]:
		var danos := _primeiros_danos(caso[0], caso[1])
		assert_almost_eq(danos[0], caso[2], 0.05, "tropa %d no inimigo %d" % [caso[0], caso[1]])
		assert_almost_eq(danos[1], caso[3], 0.05, "inimigo %d na tropa %d" % [caso[1], caso[0]])


func test_a_flecha_da_torre_nao_tem_vantagem() -> void:
	for linha: FichaUnidade.Linha in [INF, ARQ, CAV]:
		var partida := Partida.new(fase)
		assert_eq(partida.construir_torre(1), Recusa.NENHUMA)
		var inimigo := partida.criar_inimigo(_inimigo_da(linha), 0)
		inimigo.s = 12.0
		for _i in 60:
			partida.avancar_passo()
			if inimigo.vida < 100000.0:
				break
		assert_almost_eq(fmod(100000.0 - inimigo.vida, 10.0), 0.0, 0.05, "flechas de 10")
		assert_lt(inimigo.vida, 100000.0)
