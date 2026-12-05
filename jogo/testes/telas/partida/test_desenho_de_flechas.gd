extends GutTest

const Fabrica := preload("res://testes/apoio/fabrica.gd")

var partida: Partida
var desenho: DesenhoDeFlechas


func before_each() -> void:
	partida = Partida.new(Fabrica.fase_de_teste())
	desenho = add_child_autofree(DesenhoDeFlechas.new())
	desenho.montar(partida.mapa)


## Um inimigo parado na rota 0, em `s`, e uma flecha em `pos` rumo a ele.
func _flecha_para(inimigo: Inimigo, pos: Vector2) -> Projetil:
	var flecha := Projetil.new()
	flecha.alvo = inimigo.id
	flecha.pos = pos
	partida.projeteis.em_voo.append(flecha)
	return flecha


func _criar(s: float) -> Inimigo:
	var inimigo := partida.criar_inimigo(Fabrica.inimigo(), 0)
	inimigo.s = s
	return inimigo


func test_sem_flechas_nao_ha_peca() -> void:
	desenho.atualizar(partida.projeteis.em_voo, partida.inimigos)
	assert_eq(desenho.pecas_visiveis(), 0)


func test_uma_peca_por_flecha_na_posicao_dela_a_1_5_u_do_chao() -> void:
	var inimigo := _criar(10.0)
	_flecha_para(inimigo, Vector2(-5, -15))
	_flecha_para(inimigo, Vector2(5, -12))
	_flecha_para(inimigo, Vector2(0, -20))
	desenho.atualizar(partida.projeteis.em_voo, partida.inimigos)
	assert_eq(desenho.pecas_visiveis(), 3)
	assert_eq(desenho.posicao_da_peca(0), Vector3(-5, 1.5, -15))
	assert_eq(desenho.posicao_da_peca(1), Vector3(5, 1.5, -12))
	assert_eq(desenho.posicao_da_peca(2), Vector3(0, 1.5, -20))


func test_a_peca_e_uma_caixa_fina_na_cor_da_flecha() -> void:
	var inimigo := _criar(10.0)
	_flecha_para(inimigo, Vector2(-5, -15))
	desenho.atualizar(partida.projeteis.em_voo, partida.inimigos)
	assert_eq(desenho.tamanho_da_peca(0), Vector3(0.3, 0.3, 1.8))
	assert_eq(desenho.cor_da_peca(0), Color(1, 0.95, 0.6))


func test_a_flecha_aponta_para_o_alvo() -> void:
	var inimigo := _criar(20.0)
	var alvo := partida.mapa.ponto_do(inimigo)
	var flecha := _flecha_para(inimigo, alvo + Vector2(-8, 0))
	desenho.atualizar(partida.projeteis.em_voo, partida.inimigos)
	# O comprimento da caixa fica no eixo z da peça: a frente dela aponta para o alvo.
	var frente := desenho.frente_da_peca(0)
	assert_almost_eq(frente.x, 1.0, 0.001, "alvo à direita (+x)")
	assert_almost_eq(frente.z, 0.0, 0.001)
	flecha.pos = alvo + Vector2(0, -8)
	desenho.atualizar(partida.projeteis.em_voo, partida.inimigos)
	assert_almost_eq(desenho.frente_da_peca(0).z, 1.0, 0.001, "alvo mais para baixo na tela (+z)")


func test_a_flecha_sobre_o_alvo_nao_quebra() -> void:
	var inimigo := _criar(20.0)
	var flecha := _flecha_para(inimigo, partida.mapa.ponto_do(inimigo) + Vector2(-8, 0))
	desenho.atualizar(partida.projeteis.em_voo, partida.inimigos)
	assert_almost_eq(desenho.rotacao_da_peca(0), PI / 2.0, 0.001)
	# Sem direção, a flecha fica na horizontal padrão, sem herdar a rotação da peça.
	flecha.pos = partida.mapa.ponto_do(inimigo)
	desenho.atualizar(partida.projeteis.em_voo, partida.inimigos)
	assert_eq(desenho.pecas_visiveis(), 1)
	assert_eq(desenho.rotacao_da_peca(0), 0.0)


func test_as_pecas_sao_reaproveitadas_e_as_que_sobram_ficam_escondidas() -> void:
	var inimigo := _criar(10.0)
	for _i in 3:
		_flecha_para(inimigo, Vector2(-5, -15))
	desenho.atualizar(partida.projeteis.em_voo, partida.inimigos)
	var filhos := desenho.get_child_count()
	partida.projeteis.em_voo.resize(1)
	desenho.atualizar(partida.projeteis.em_voo, partida.inimigos)
	assert_eq(desenho.pecas_visiveis(), 1)
	for _i in 2:
		_flecha_para(inimigo, Vector2(-5, -15))
	desenho.atualizar(partida.projeteis.em_voo, partida.inimigos)
	assert_eq(desenho.pecas_visiveis(), 3)
	assert_eq(desenho.get_child_count(), filhos, "nenhuma peça nova")


func test_flecha_cujo_alvo_nao_esta_mais_em_campo_nao_e_desenhada() -> void:
	var inimigo := _criar(10.0)
	_flecha_para(inimigo, Vector2(-5, -15))
	desenho.atualizar(partida.projeteis.em_voo, partida.inimigos)
	assert_eq(desenho.pecas_visiveis(), 1)
	partida.inimigos.erase(inimigo)
	desenho.atualizar(partida.projeteis.em_voo, partida.inimigos)
	assert_eq(desenho.pecas_visiveis(), 0)


func test_muitas_flechas_nenhuma_peca_sobrando_visivel() -> void:
	var inimigo := _criar(10.0)
	for _i in 12:
		_flecha_para(inimigo, Vector2(-5, -15))
	desenho.atualizar(partida.projeteis.em_voo, partida.inimigos)
	assert_eq(desenho.pecas_visiveis(), 12)
	partida.projeteis.em_voo.clear()
	desenho.atualizar(partida.projeteis.em_voo, partida.inimigos)
	assert_eq(desenho.pecas_visiveis(), 0)
