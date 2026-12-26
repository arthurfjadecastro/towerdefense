extends GutTest
# O castelo: vidas, chegada dos inimigos ao portão e estrelas (GDD §3.4 e §10).
# Fase de teste: 20 vidas; rota 0 de 20 u mais 5 u de travessia até o portão (25 u); rota 2 de 30 u
# mais 5 (35 u); 3 estrelas com 17 vidas ou mais, 2 com 10 ou mais.
# Na N12 (#130, decisão #83) a chegada passou do fim da rota para o portão.

const Fabrica := preload("res://testes/apoio/fabrica.gd")

var fase: FichaFase
var mapa: Mapa
var relogio: Relogio
var registro: Registro
var eventos: Eventos
var castelo: Castelo


func before_each() -> void:
	fase = Fabrica.fase_de_teste()
	mapa = Mapa.new(fase)
	relogio = Relogio.new()
	registro = Registro.new(mapa.rotas.size())
	eventos = Eventos.new(relogio)
	castelo = Castelo.new(fase, mapa, registro, eventos)


## Inimigo de teste na rota, já em `s`.
func _inimigo(id: int, rota: int, s: float, vidas_que_tira: int = 1, onda: int = 0) -> Inimigo:
	var inimigo := Inimigo.new()
	inimigo.id = id
	inimigo.ficha = Fabrica.inimigo(1.0, vidas_que_tira)
	inimigo.rota = rota
	inimigo.s = s
	inimigo.vida = inimigo.ficha.vida
	inimigo.onda = onda
	return inimigo


func _lista(inimigos: Array) -> Array[Inimigo]:
	var lista: Array[Inimigo] = []
	lista.assign(inimigos)
	return lista


func test_comeca_com_as_vidas_da_fase() -> void:
	assert_eq(castelo.vidas, 20)
	assert_false(castelo.caiu())


func test_quem_nao_chegou_ao_portao_fica() -> void:
	var inimigos := _lista([_inimigo(1, 0, 24.9)])
	castelo.receber_chegadas(inimigos)
	assert_eq(inimigos.size(), 1)
	assert_eq(castelo.vidas, 20)
	assert_eq(eventos.recolher().size(), 0)


func test_o_fim_da_rota_nao_tira_vida() -> void:
	# Na N12 a vida passou do fim da rota (s = 20) para o portão (s = 25).
	var inimigos := _lista([_inimigo(1, 0, 20.0), _inimigo(2, 2, 30.0), _inimigo(3, 0, 22.0)])
	castelo.receber_chegadas(inimigos)
	assert_eq(inimigos.size(), 3)
	assert_eq(castelo.vidas, 20)
	assert_eq(eventos.recolher().size(), 0)


func test_chegada_tira_vidas_sai_da_lista_conta_e_avisa() -> void:
	relogio.passo = 399
	var chegou := _inimigo(1, 0, 25.0, 2, 3)
	var longe := _inimigo(2, 1, 5.0)
	var inimigos := _lista([chegou, longe])
	castelo.receber_chegadas(inimigos)
	assert_eq(castelo.vidas, 18)
	assert_eq(inimigos, _lista([longe]))
	assert_eq(registro.chegadas_por_rota, [1, 0, 0] as Array[int])
	assert_eq(registro.vidas_perdidas_por_rota, [2, 0, 0] as Array[int])
	assert_eq(registro.vidas_perdidas_por_onda, [0, 0, 0, 2] as Array[int])
	var recolhidos := eventos.recolher()
	assert_eq(recolhidos.size(), 1)
	assert_eq(recolhidos[0].tipo, Evento.Tipo.INIMIGO_CHEGOU)
	assert_eq(recolhidos[0].passo, 399)
	assert_eq(recolhidos[0].inimigo, 1)
	assert_eq(recolhidos[0].rota, 0)
	assert_eq(recolhidos[0].valor, 2)


func test_vidas_nunca_ficam_negativas() -> void:
	castelo.vidas = 1
	castelo.receber_chegadas(_lista([_inimigo(1, 0, 25.0, 2)]))
	assert_eq(castelo.vidas, 0)
	assert_true(castelo.caiu())
	assert_eq(eventos.recolher()[0].valor, 1, "só a vida que existia")
	assert_eq(registro.vidas_perdidas_por_rota, [1, 0, 0] as Array[int])


func test_duas_chegadas_no_mesmo_passo_com_a_ultima_vida() -> void:
	castelo.vidas = 1
	var inimigos := _lista([_inimigo(1, 0, 25.0), _inimigo(2, 2, 35.0)])
	castelo.receber_chegadas(inimigos)
	assert_eq(castelo.vidas, 0)
	assert_true(inimigos.is_empty())
	var recolhidos := eventos.recolher()
	assert_eq(recolhidos.size(), 2)
	assert_eq(recolhidos[0].inimigo, 1)
	assert_eq(recolhidos[0].valor, 1, "o primeiro tira a última vida")
	assert_eq(recolhidos[1].inimigo, 2)
	assert_eq(recolhidos[1].valor, 0, "o segundo chega com as vidas já em zero e ainda conta")
	assert_eq(registro.chegadas_por_rota, [1, 0, 1] as Array[int])
	assert_eq(registro.vidas_perdidas_por_rota, [1, 0, 0] as Array[int])


func test_estrelas_nos_limites() -> void:
	var casos := {20: 3, 17: 3, 16: 2, 10: 2, 9: 1, 1: 1, 0: 1}
	for vidas in casos:
		castelo.vidas = vidas
		assert_eq(castelo.estrelas(), casos[vidas], "estrelas com %d vidas" % vidas)


func test_os_limites_das_estrelas_vem_da_fase() -> void:
	fase.estrelas_3_a_partir_de = 20
	fase.estrelas_2_a_partir_de = 19
	castelo.vidas = 19
	assert_eq(castelo.estrelas(), 2)
	castelo.vidas = 18
	assert_eq(castelo.estrelas(), 1)


## Desde 21/12/2026, pedido do John ("antes dele efetivamente entrar no castelo, ele já está contabilizando"):
## com a porta do castelo na fase (`FichaFase.porta_do_castelo`), o inimigo passa pelo portão, segue em linha
## reta até a porta e só lá tira vidas. Fase de teste com a porta em (0,4): rota 0 de 20 u, 5 u até o portão
## e mais 4 u até a porta (29 u).
func _com_porta() -> void:
	fase.porta_do_castelo = Vector2(0, 4)
	mapa = Mapa.new(fase)
	castelo = Castelo.new(fase, mapa, registro, eventos)


func test_com_a_porta_no_portao_ainda_nao_tira_vida() -> void:
	_com_porta()
	var inimigos := _lista([_inimigo(1, 0, 25.0)])
	assert_eq(castelo.receber_chegadas(inimigos).size(), 0, "no portão, ainda fora do castelo")
	assert_eq(castelo.vidas, 20)
	assert_eq(inimigos.size(), 1)


func test_com_a_porta_tira_vida_ao_chegar_nela() -> void:
	_com_porta()
	var inimigos := _lista([_inimigo(1, 0, 29.0)])
	assert_eq(castelo.receber_chegadas(inimigos).size(), 1)
	assert_eq(castelo.vidas, 19)


func test_depois_do_portao_o_caminho_vai_reto_ate_a_porta() -> void:
	_com_porta()
	_assert_vetor(mapa.ponto_no_caminho(0, 25.0), Vector2(0, 0))
	_assert_vetor(mapa.ponto_no_caminho(0, 27.0), Vector2(0, 2))
	_assert_vetor(mapa.ponto_no_caminho(0, 29.0), Vector2(0, 4))
	assert_almost_eq(mapa.comprimento_ate_a_porta(0), 29.0, 0.0001)
	assert_almost_eq(mapa.comprimento_ate_o_portao(0), 25.0, 0.0001, "o portão continua onde estava")


func test_sem_porta_na_fase_a_porta_e_o_portao() -> void:
	assert_almost_eq(mapa.comprimento_ate_a_porta(0), 25.0, 0.0001)


func _assert_vetor(obtido: Vector2, esperado: Vector2) -> void:
	assert_almost_eq(obtido.x, esperado.x, 0.0001, "x de %s" % obtido)
	assert_almost_eq(obtido.y, esperado.y, 0.0001, "y de %s" % obtido)
