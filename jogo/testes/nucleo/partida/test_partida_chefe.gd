extends GutTest
# O chefe (#278, GDD v0.11 §4.4 e §10.3; desenho confirmado pelo John em 16/12/2026): Aquiles, sem
# poderes, entra sozinho no último bloco da rota dele na última onda, com força fixa (os 2% por onda
# não valem para ele) e abate fixo. Se chega ao castelo, a fase termina em derrota na hora, mesmo com
# vidas sobrando. A onda dele é avisada antes (`FichaOnda.chefe`).

const Fabrica := preload("res://testes/apoio/fabrica.gd")
const Ajuda := preload("res://testes/apoio/ajuda.gd")

var partida: Partida


func before_each() -> void:
	partida = Partida.new(Fabrica.fase_de_teste())


func test_a_forca_do_chefe_nao_cresce_com_a_onda() -> void:
	var fase := Fabrica.fase_de_teste()
	fase.aumento_por_onda = 0.1
	var p := Partida.new(fase)
	var chefe := p.criar_inimigo(Fabrica.chefe(), 0, 10)
	assert_eq(chefe.vida_maxima, 2400.0)
	assert_eq(chefe.ataque, 60.0)
	assert_eq(chefe.defesa, 50.0)
	var comum := p.criar_inimigo(Fabrica.inimigo(), 0, 10)
	assert_almost_eq(comum.vida_maxima, 190.0, 0.001, "o comum cresce: 100 × 1,9")


func test_o_abate_do_chefe_nao_cresce_com_a_onda() -> void:
	var fase := Fabrica.fase_de_teste()
	fase.primeira_onda_do_aumento_de_comida = 3
	fase.aumento_de_comida_por_onda = 0.5
	assert_eq(Inimigos.comida_do_abate(fase, Fabrica.chefe(), 10), 72)
	assert_eq(Inimigos.comida_do_abate(fase, Fabrica.inimigo(), 10), 15 * 5, "o comum cresce: 15 × (1 + 0,5 × 8)")


func test_o_chefe_que_chega_ao_castelo_e_derrota_na_hora_com_vidas_sobrando() -> void:
	var vidas := partida.vidas
	var chefe := partida.criar_inimigo(Fabrica.chefe(), 0)
	var eventos: Array[Evento] = []
	Ajuda.rodar_recolhendo(partida, 5000, eventos)
	assert_eq(partida.estado, Partida.Estado.DERROTA)
	assert_eq(partida.vidas, vidas - 1, "tira só a vida dele")
	assert_gt(partida.vidas, 0)
	assert_true(partida.castelo.chefe_chegou)
	assert_eq(partida.registro.resultado, Partida.Estado.DERROTA)
	assert_eq(partida.estrelas(), 0)
	var fim := Ajuda.eventos_do_tipo(eventos, Evento.Tipo.FIM_DE_FASE)
	assert_eq(fim.size(), 1)
	var chegou := Ajuda.eventos_do_tipo(eventos, Evento.Tipo.INIMIGO_CHEGOU)
	assert_eq(chegou.size(), 1)
	assert_eq(chegou[0].inimigo, chefe.id)
	assert_eq(fim[0].passo, chegou[0].passo, "no mesmo passo da chegada")


func test_o_inimigo_comum_que_chega_so_tira_a_vida() -> void:
	partida.criar_inimigo(Fabrica.inimigo(), 0)
	Ajuda.rodar(partida, 5000)
	assert_true(partida.em_curso())
	assert_false(partida.castelo.chefe_chegou)


func test_o_chefe_entra_no_ultimo_bloco_da_rota_dele() -> void:
	var grupos: Array[FichaGrupoDeOnda] = [Fabrica.grupo(Fabrica.chefe(), 1, 1), Fabrica.grupo(Fabrica.inimigo(), 12, 1),
			Fabrica.grupo(Fabrica.inimigo(), 3, 0)]
	var blocos := BlocosDaOnda.calcular(Fabrica.onda(grupos), 5, 60.0)
	var da_rota_1: Array[BlocoDaOnda] = []
	for bloco in blocos:
		if bloco.rota == 1:
			da_rota_1.append(bloco)
	assert_eq(da_rota_1.size(), 3, "13 inimigos em blocos de até 5")
	for j in da_rota_1.size():
		var tem_chefe := false
		for parte in da_rota_1[j].partes:
			if parte.grupo == 0:
				tem_chefe = true
				assert_eq(parte.quantidade, 1)
		assert_eq(tem_chefe, j == da_rota_1.size() - 1, "bloco %d" % j)


func test_a_onda_diz_o_chefe_dela() -> void:
	var grupos: Array[FichaGrupoDeOnda] = [Fabrica.grupo(Fabrica.inimigo(), 3, 0), Fabrica.grupo(Fabrica.chefe(), 1, 1)]
	assert_eq(Fabrica.onda(grupos).chefe().nome, "Aquiles")
	var sem: Array[FichaGrupoDeOnda] = [Fabrica.grupo(Fabrica.inimigo(), 3, 0)]
	assert_null(Fabrica.onda(sem).chefe())


## Mudou em 21/12/2026, pedido do John ("Aquiles deve ter regeneração também"): o chefe ferido recupera a
## `regeneracao_por_segundo` da ficha a cada passo da partida, até a vida máxima.
func test_o_chefe_ferido_regenera_a_cada_passo() -> void:
	var ficha := Fabrica.chefe()
	ficha.regeneracao_por_segundo = 20.0
	var chefe := partida.criar_inimigo(ficha, 0)
	chefe.vida = 1000.0
	partida.avancar_passo()
	assert_almost_eq(chefe.vida, 1001.0, 0.0001, "20 por segundo, 1 por passo")


# --- A fúria do chefe (pedido do John em 27/12/2026: Aquiles "realmente ser um desafio") ---


func _furioso() -> FichaUnidade:
	var ficha := Fabrica.chefe()
	ficha.regeneracao_por_segundo = 20.0
	ficha.furia_abaixo_de = 0.5
	ficha.ataque_em_furia = 1.5
	ficha.intervalo_em_furia = 0.5
	ficha.regeneracao_em_furia = 60.0
	return ficha


func test_o_chefe_entra_em_furia_com_metade_da_vida() -> void:
	var chefe := partida.criar_inimigo(_furioso(), 0)
	chefe.vida = 1201.0
	partida.avancar_passo()
	assert_false(chefe.em_furia, "acima da metade")
	assert_eq(chefe.ataque, 60.0)
	assert_eq(chefe.intervalo(), chefe.ficha.intervalo)
	assert_almost_eq(chefe.vida, 1202.0, 0.001, "20 por segundo")
	chefe.vida = 1200.0
	partida.recolher_eventos()
	partida.avancar_passo()
	assert_true(chefe.em_furia)
	assert_eq(chefe.ataque, 90.0, "60 x 1,5")
	assert_eq(chefe.intervalo(), 0.5)
	assert_almost_eq(chefe.vida, 1203.0, 0.001, "60 por segundo")
	var furias := Ajuda.eventos_do_tipo(partida.recolher_eventos(), Evento.Tipo.CHEFE_EM_FURIA)
	assert_eq(furias.size(), 1)
	assert_eq(furias[0].inimigo, chefe.id)


func test_a_furia_comeca_uma_vez_e_nao_passa() -> void:
	var chefe := partida.criar_inimigo(_furioso(), 0)
	chefe.vida = 1000.0
	partida.avancar_passo()
	chefe.vida = 2400.0
	partida.avancar_passo()
	chefe.vida = 900.0
	partida.recolher_eventos()
	partida.avancar_passo()
	assert_true(chefe.em_furia)
	assert_eq(chefe.ataque, 90.0, "não soma de novo")
	assert_eq(Ajuda.eventos_do_tipo(partida.recolher_eventos(), Evento.Tipo.CHEFE_EM_FURIA).size(), 0)


func test_sem_furia_na_ficha_nada_muda() -> void:
	var chefe := partida.criar_inimigo(Fabrica.chefe(), 0)
	chefe.vida = 10.0
	partida.avancar_passo()
	assert_false(chefe.em_furia)
	assert_eq(chefe.ataque, 60.0)


func test_em_furia_o_chefe_bate_no_intervalo_dela() -> void:
	var ficha := _furioso()
	ficha.regeneracao_em_furia = 0.0
	var chefe := partida.criar_inimigo(ficha, 0)
	chefe.vida = 1000.0
	partida.avancar_passo()
	var unidade := Fabrica.infantaria()
	unidade.vida = 100000.0
	unidade.defesa = 0.0
	unidade.ataque = 0.0
	var fichas: Array[FichaUnidade] = [unidade]
	var posto := Posicao.na_rota(0, chefe.s + 3.0)
	var tropa := partida.tropas.criar(fichas, posto)
	partida.tropas.definir_ponto(tropa, posto)
	partida.tropas.colocar_no_lugar(tropa)
	Ajuda.rodar(partida, 40)
	var antes := tropa.unidades[0].vida
	Ajuda.rodar(partida, 100)
	assert_almost_eq(antes - tropa.unidades[0].vida, 90.0 * 10, 0.01, "em 5 s, 10 golpes de 90")
