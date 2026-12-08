extends GutTest

const Fabrica := preload("res://testes/apoio/fabrica.gd")

var partida: Partida
var desenho: DesenhoDeFlechas


func before_each() -> void:
	partida = Partida.new(Fabrica.fase_de_teste())
	desenho = add_child_autofree(DesenhoDeFlechas.new())
	desenho.montar()


## Um inimigo parado na rota 0, em `s`, e uma flecha em `pos` rumo a ele.
func _flecha_para(inimigo: Inimigo, pos: Vector2) -> Projetil:
	var flecha := Projetil.new()
	flecha.alvo = inimigo.id
	flecha.pos = pos
	flecha.ponto_do_alvo = partida.mapa.ponto_do(inimigo)
	partida.projeteis.em_voo.append(flecha)
	return flecha


func _criar(s: float) -> Inimigo:
	var inimigo := partida.criar_inimigo(Fabrica.inimigo(), 0)
	inimigo.s = s
	return inimigo


func test_sem_flechas_nao_ha_peca() -> void:
	desenho.atualizar(partida.projeteis.em_voo)
	assert_eq(desenho.pecas_visiveis(), 0)


func test_uma_peca_por_flecha_na_posicao_dela_a_1_5_u_do_chao() -> void:
	var inimigo := _criar(10.0)
	_flecha_para(inimigo, Vector2(-5, -15))
	_flecha_para(inimigo, Vector2(5, -12))
	_flecha_para(inimigo, Vector2(0, -20))
	desenho.atualizar(partida.projeteis.em_voo)
	assert_eq(desenho.pecas_visiveis(), 3)
	assert_eq(desenho.posicao_da_peca(0), Vector3(-5, 1.5, -15))
	assert_eq(desenho.posicao_da_peca(1), Vector3(5, 1.5, -12))
	assert_eq(desenho.posicao_da_peca(2), Vector3(0, 1.5, -20))


func test_a_peca_e_uma_caixa_fina_na_cor_da_flecha() -> void:
	var inimigo := _criar(10.0)
	_flecha_para(inimigo, Vector2(-5, -15))
	desenho.atualizar(partida.projeteis.em_voo)
	assert_eq(desenho.tamanho_da_peca(0), Vector3(0.3, 0.3, 1.8))
	assert_eq(desenho.cor_da_peca(0), Color(1, 0.95, 0.6))


func test_a_flecha_aponta_para_o_alvo() -> void:
	var inimigo := _criar(20.0)
	var alvo := partida.mapa.ponto_do(inimigo)
	var flecha := _flecha_para(inimigo, alvo + Vector2(-8, 0))
	desenho.atualizar(partida.projeteis.em_voo)
	# O comprimento da caixa fica no eixo z da peça: a frente dela aponta para o alvo.
	var frente := desenho.frente_da_peca(0)
	assert_almost_eq(frente.x, 1.0, 0.001, "alvo à direita (+x)")
	assert_almost_eq(frente.z, 0.0, 0.001)
	flecha.pos = alvo + Vector2(0, -8)
	desenho.atualizar(partida.projeteis.em_voo)
	assert_almost_eq(desenho.frente_da_peca(0).z, 1.0, 0.001, "alvo mais para baixo na tela (+z)")


func test_a_flecha_sobre_o_alvo_nao_quebra() -> void:
	var inimigo := _criar(20.0)
	var flecha := _flecha_para(inimigo, partida.mapa.ponto_do(inimigo) + Vector2(-8, 0))
	desenho.atualizar(partida.projeteis.em_voo)
	assert_almost_eq(desenho.rotacao_da_peca(0), PI / 2.0, 0.001)
	# Sem direção, a flecha fica na horizontal padrão, sem herdar a rotação da peça.
	flecha.pos = partida.mapa.ponto_do(inimigo)
	desenho.atualizar(partida.projeteis.em_voo)
	assert_eq(desenho.pecas_visiveis(), 1)
	assert_eq(desenho.rotacao_da_peca(0), 0.0)


func test_as_pecas_sao_reaproveitadas_e_as_que_sobram_ficam_escondidas() -> void:
	var inimigo := _criar(10.0)
	for _i in 3:
		_flecha_para(inimigo, Vector2(-5, -15))
	desenho.atualizar(partida.projeteis.em_voo)
	var filhos := desenho.get_child_count()
	partida.projeteis.em_voo.resize(1)
	desenho.atualizar(partida.projeteis.em_voo)
	assert_eq(desenho.pecas_visiveis(), 1)
	for _i in 2:
		_flecha_para(inimigo, Vector2(-5, -15))
	desenho.atualizar(partida.projeteis.em_voo)
	assert_eq(desenho.pecas_visiveis(), 3)
	assert_eq(desenho.get_child_count(), filhos, "nenhuma peça nova")


## A partida tira de `em_voo` a flecha cujo alvo saiu de campo: a tela desenha o que está lá.
func test_flecha_cujo_alvo_nao_esta_mais_em_campo_nao_e_desenhada() -> void:
	var inimigo := _criar(10.0)
	var flecha := _flecha_para(inimigo, Vector2(-5, -15))
	desenho.atualizar(partida.projeteis.em_voo)
	assert_eq(desenho.pecas_visiveis(), 1)
	partida.inimigos.erase(inimigo)
	partida.projeteis.em_voo.erase(flecha)
	desenho.atualizar(partida.projeteis.em_voo)
	assert_eq(desenho.pecas_visiveis(), 0)


func test_muitas_flechas_nenhuma_peca_sobrando_visivel() -> void:
	var inimigo := _criar(10.0)
	for _i in 12:
		_flecha_para(inimigo, Vector2(-5, -15))
	desenho.atualizar(partida.projeteis.em_voo)
	assert_eq(desenho.pecas_visiveis(), 12)
	partida.projeteis.em_voo.clear()
	desenho.atualizar(partida.projeteis.em_voo)
	assert_eq(desenho.pecas_visiveis(), 0)


## Flecha do arqueiro inimigo (N9b): o alvo é uma unidade do jogador, que pode ter o mesmo id de
## um inimigo. A tela acha a unidade nas tropas, não entre os inimigos.
func _flecha_para_unidade(unidade: Unidade, pos: Vector2) -> Projetil:
	var flecha := Projetil.new()
	flecha.lado_do_alvo = FichaUnidade.Lado.JOGADOR
	flecha.alvo = unidade.id
	flecha.pos = pos
	flecha.ponto_do_alvo = unidade.pos
	partida.projeteis.em_voo.append(flecha)
	return flecha


func test_a_flecha_do_inimigo_aponta_para_a_unidade_e_nao_para_o_inimigo_de_mesmo_id() -> void:
	# A 1ª unidade e o 1º inimigo têm id 1. A unidade está em (0,5;-15) e o inimigo, em s = 20, em
	# (0,-5). A flecha sai de (8,5;-15), à direita da unidade: para ela, aponta para a esquerda (−x);
	# para o inimigo, apontaria também para baixo na tela (+z).
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0)
	var inimigo := _criar(20.0)
	assert_eq(inimigo.id, tropa.unidades[0].id)
	_flecha_para_unidade(tropa.unidades[0], Vector2(8.5, -15))
	desenho.atualizar(partida.projeteis.em_voo)
	assert_eq(desenho.pecas_visiveis(), 1)
	var frente := desenho.frente_da_peca(0)
	assert_almost_eq(frente.x, -1.0, 0.001, "para a unidade, à esquerda")
	assert_almost_eq(frente.z, 0.0, 0.001)


func test_a_flecha_cuja_unidade_saiu_de_campo_nao_e_desenhada() -> void:
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0)
	var unidade := tropa.unidades[0]
	_criar(20.0)
	var flecha := _flecha_para_unidade(unidade, Vector2(8.5, -15))
	tropa.unidades.erase(unidade)
	partida.projeteis.em_voo.erase(flecha)
	desenho.atualizar(partida.projeteis.em_voo)
	assert_eq(desenho.pecas_visiveis(), 0)


func test_a_flecha_aponta_para_o_ponto_gravado_no_projetil_e_nao_para_onde_o_alvo_esta() -> void:
	var inimigo := _criar(20.0)
	var flecha := _flecha_para(inimigo, Vector2(0, 0))
	flecha.ponto_do_alvo = Vector2(8, 0)
	# O alvo anda depois de a flecha gravar o ponto: a tela não o procura.
	inimigo.s = 5.0
	desenho.atualizar(partida.projeteis.em_voo)
	assert_almost_eq(desenho.frente_da_peca(0).x, 1.0, 0.001, "rumo ao ponto gravado (+x)")
	assert_almost_eq(desenho.frente_da_peca(0).z, 0.0, 0.001)


func test_a_flecha_em_inimigo_aponta_para_a_peca_desenhada_dele() -> void:
	var desenho_de_inimigos: DesenhoDeInimigos = add_child_autofree(DesenhoDeInimigos.new())
	desenho_de_inimigos.montar(partida.mapa, 2.0)
	var a := _criar(10.0)
	var b := _criar(10.0)
	for inimigo in [a, b]:
		inimigo.fora_da_rota = true
		inimigo.pos = Vector2(0, -15)
		inimigo.presa = 7
	desenho_de_inimigos.atualizar(partida.inimigos, 0.0, 0.0)
	var desenhado := desenho_de_inimigos.ponto_desenhado(b.id)
	var flecha := _flecha_para(b, Vector2(-8, -15))
	desenho.atualizar(partida.projeteis.em_voo, desenho_de_inimigos)
	var para := Vector2(desenhado.x, desenhado.z) - flecha.pos
	assert_almost_eq(desenho.rotacao_da_peca(0), atan2(para.x, para.y), 0.0001)
	desenho.atualizar(partida.projeteis.em_voo)
	var ponto_real := flecha.ponto_do_alvo - flecha.pos
	assert_almost_eq(desenho.rotacao_da_peca(0), atan2(ponto_real.x, ponto_real.y), 0.0001, "sem o desenho, o ponto real")
	assert_ne(desenho.rotacao_da_peca(0), atan2(para.x, para.y))
