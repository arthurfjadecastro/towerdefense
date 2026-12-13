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


# --- Com a arte (#264, pedido do Arthur): flecha por origem, voo em arco e impacto na chegada. ---

func _textura(largura: int, altura: int, cor: Color) -> Texture2D:
	var imagem := Image.create(largura, altura, false, Image.FORMAT_RGBA8)
	imagem.fill(cor)
	return ImageTexture.create_from_image(imagem)


## Um desenho com as três flechas e o impacto (5 quadros de 8 px).
func _com_arte() -> DesenhoDeFlechas:
	var com_arte: DesenhoDeFlechas = add_child_autofree(DesenhoDeFlechas.new())
	com_arte.textura = _textura(28, 6, Color.BLUE)
	com_arte.textura_da_torre = _textura(28, 6, Color.YELLOW)
	com_arte.textura_do_inimigo = _textura(28, 6, Color.RED)
	com_arte.textura_do_impacto = _textura(40, 8, Color.WHITE)
	com_arte.montar()
	return com_arte


func _flecha(origem: Vector2, pos: Vector2, alvo: Vector2, id := 1) -> Projetil:
	var flecha := Projetil.new()
	flecha.id = id
	flecha.origem = origem
	flecha.pos = pos
	flecha.ponto_do_alvo = alvo
	flecha.velocidade = 20.0
	flecha.fonte = Fonte.Tipo.ARQUEIRO
	return flecha


func _voo(flechas: Array) -> Array[Projetil]:
	var em_voo: Array[Projetil] = []
	em_voo.assign(flechas)
	return em_voo


## O arco sobe 0,12 u por unidade de distância do tiro, até 1,2 u: nada na saída e na chegada, o
## pico no meio do caminho.
func test_com_a_arte_a_flecha_voa_em_arco() -> void:
	var com_arte := _com_arte()
	var flecha := _flecha(Vector2.ZERO, Vector2.ZERO, Vector2(10, 0))
	com_arte.atualizar(_voo([flecha]))
	assert_almost_eq(com_arte.posicao_da_peca(0).y, DesenhoDeFlechas.ALTURA, 0.001, "na saída")
	flecha.pos = Vector2(5, 0)
	com_arte.atualizar(_voo([flecha]))
	assert_almost_eq(com_arte.posicao_da_peca(0).y, DesenhoDeFlechas.ALTURA + 1.2, 0.001, "no meio")
	assert_eq(Vector2(com_arte.posicao_da_peca(0).x, com_arte.posicao_da_peca(0).z), Vector2(5, 0))
	flecha.pos = Vector2(10, 0)
	com_arte.atualizar(_voo([flecha]))
	assert_almost_eq(com_arte.posicao_da_peca(0).y, DesenhoDeFlechas.ALTURA, 0.001, "na chegada")
	var curta := _flecha(Vector2.ZERO, Vector2(2.5, 0), Vector2(5, 0))
	com_arte.atualizar(_voo([curta]))
	assert_almost_eq(com_arte.posicao_da_peca(0).y, DesenhoDeFlechas.ALTURA + 0.6, 0.001, "tiro de 5 u: 0,6 u")
	var longa := _flecha(Vector2.ZERO, Vector2(10, 0), Vector2(20, 0))
	com_arte.atualizar(_voo([longa]))
	assert_almost_eq(com_arte.posicao_da_peca(0).y, DesenhoDeFlechas.ALTURA + 1.2, 0.001, "o arco não passa de 1,2 u")


## A ponta acompanha o arco: para cima na subida, reta no pico, para baixo na descida. (O teto de 30
## graus só é alcançado pela flecha da torre, que desce do topo: ver `test_arte_das_torres.gd`.)
func test_no_arco_a_ponta_sobe_e_desce() -> void:
	var com_arte := _com_arte()
	var flecha := _flecha(Vector2.ZERO, Vector2(2.5, 0), Vector2(10, 0))
	com_arte.atualizar(_voo([flecha]))
	assert_gt(com_arte.frente_da_peca(0).y, 0.1, "subindo")
	assert_gt(com_arte.frente_da_peca(0).x, 0.8, "e ainda para o alvo")
	flecha.pos = Vector2(5, 0)
	com_arte.atualizar(_voo([flecha]))
	assert_almost_eq(com_arte.frente_da_peca(0), Vector3(1, 0, 0), Vector3.ONE * 0.001, "no pico, reta")
	flecha.pos = Vector2(7.5, 0)
	com_arte.atualizar(_voo([flecha]))
	assert_lt(com_arte.frente_da_peca(0).y, -0.1, "descendo")
	# Em qualquer rumo: a ponta sobe na ida e o rumo no chão é o do alvo.
	for rumo in [Vector2(-1, 0), Vector2(0, -1), Vector2(0, 1), Vector2(1, 1).normalized(), Vector2(-1, 1).normalized()]:
		var outra := _flecha(Vector2.ZERO, rumo * 2.5, rumo * 10.0)
		com_arte.atualizar(_voo([outra]))
		var frente := com_arte.frente_da_peca(0)
		assert_gt(frente.y, 0.1, "subindo, rumo %s" % rumo)
		assert_almost_eq(Vector2(frente.x, frente.z).normalized(), rumo, Vector2.ONE * 0.001, "rumo %s" % rumo)


## Cada origem com a flecha dela: a do arqueiro do jogador, a da torre e a do arqueiro inimigo.
func test_cada_origem_tem_a_flecha_dela() -> void:
	var com_arte := _com_arte()
	var do_jogador := _flecha(Vector2.ZERO, Vector2(1, 0), Vector2(10, 0), 1)
	var da_torre := _flecha(Vector2.ZERO, Vector2(1, 0), Vector2(10, 0), 2)
	da_torre.fonte = Fonte.Tipo.TORRE
	var do_inimigo := _flecha(Vector2.ZERO, Vector2(1, 0), Vector2(10, 0), 3)
	do_inimigo.fonte = Fonte.Tipo.NENHUMA
	do_inimigo.lado_do_alvo = FichaUnidade.Lado.JOGADOR
	com_arte.atualizar(_voo([do_jogador, da_torre, do_inimigo]))
	assert_eq(com_arte.origem_da_peca(0), DesenhoDeFlechas.Origem.JOGADOR)
	assert_eq(com_arte.origem_da_peca(1), DesenhoDeFlechas.Origem.TORRE)
	assert_eq(com_arte.origem_da_peca(2), DesenhoDeFlechas.Origem.INIMIGO)
	assert_ne(com_arte.material_da_peca(0), com_arte.material_da_peca(1))
	assert_ne(com_arte.material_da_peca(0), com_arte.material_da_peca(2))
	assert_ne(com_arte.material_da_peca(1), com_arte.material_da_peca(2))
	# A peça é reaproveitada: trocando a flecha que ela desenha, troca a arte.
	var material_do_inimigo := com_arte.material_da_peca(2)
	com_arte.atualizar(_voo([do_inimigo]))
	assert_eq(com_arte.origem_da_peca(0), DesenhoDeFlechas.Origem.INIMIGO)
	assert_eq(com_arte.material_da_peca(0), material_do_inimigo)


func test_sem_a_arte_de_uma_origem_vale_a_flecha_comum() -> void:
	var so_uma: DesenhoDeFlechas = add_child_autofree(DesenhoDeFlechas.new())
	so_uma.textura = _textura(28, 6, Color.BLUE)
	so_uma.montar()
	var da_torre := _flecha(Vector2.ZERO, Vector2(1, 0), Vector2(10, 0), 1)
	da_torre.fonte = Fonte.Tipo.TORRE
	var do_jogador := _flecha(Vector2.ZERO, Vector2(1, 0), Vector2(10, 0), 2)
	so_uma.atualizar(_voo([da_torre, do_jogador]))
	assert_eq(so_uma.material_da_peca(0), so_uma.material_da_peca(1))
	assert_eq(so_uma.impactos_visiveis(), 0)


## Como o núcleo faz na chegada (`Projeteis.avancar`): a flecha para no ponto do alvo e sai de `em_voo`.
func _chegar(flecha: Projetil) -> void:
	flecha.pos = flecha.ponto_do_alvo


## A flecha que sai de `em_voo` parada no ponto do alvo chegou: fica um impacto ali, que toca os
## quadros dele uma vez (16 por segundo de jogo) e some.
func test_a_flecha_que_chega_deixa_um_impacto_no_alvo_que_toca_e_some() -> void:
	var com_arte := _com_arte()
	var flecha := _flecha(Vector2.ZERO, Vector2(9.5, 3), Vector2(10, 3))
	com_arte.atualizar(_voo([flecha]), null, 1.0)
	assert_eq(com_arte.impactos_visiveis(), 0, "em voo: nada")
	_chegar(flecha)
	com_arte.atualizar(_voo([]), null, 1.05)
	assert_eq(com_arte.pecas_visiveis(), 0)
	assert_eq(com_arte.impactos_visiveis(), 1)
	assert_eq(com_arte.posicao_do_impacto(0), Vector3(10, DesenhoDeFlechas.ALTURA_DO_IMPACTO, 3))
	assert_eq(com_arte.quadro_do_impacto(0), 0)
	com_arte.atualizar(_voo([]), null, 1.05 + 2.0 / 16.0 + 0.01)
	assert_eq(com_arte.quadro_do_impacto(0), 2)
	com_arte.atualizar(_voo([]), null, 1.05 + 4.0 / 16.0 + 0.01)
	assert_eq(com_arte.quadro_do_impacto(0), 4)
	com_arte.atualizar(_voo([]), null, 1.05 + 5.0 / 16.0 + 0.01)
	assert_eq(com_arte.impactos_visiveis(), 0, "tocou os 5 quadros: some")


## A partida tira de `em_voo` a flecha cujo alvo saiu de campo, sem movê-la: essa não chegou e não
## deixa impacto, nem a meio passo do alvo.
func test_a_flecha_que_some_sem_chegar_nao_deixa_impacto_nem_perto_do_alvo() -> void:
	var com_arte := _com_arte()
	var longe := _flecha(Vector2.ZERO, Vector2(4, 0), Vector2(10, 0), 1)
	var perto := _flecha(Vector2.ZERO, Vector2(9.5, 5), Vector2(10, 5), 2)
	com_arte.atualizar(_voo([longe, perto]), null, 1.0)
	com_arte.atualizar(_voo([]), null, 1.05)
	assert_eq(com_arte.impactos_visiveis(), 0)


## Com o núcleo de verdade: a flecha lançada num inimigo chega e deixa um impacto no ponto dele; a que
## perde o alvo no meio do caminho (ele saiu de campo) some sem impacto. Vale também quando a tela
## pula passos (em 2x ou num engasgo): quem decide é onde a flecha parou, não a distância vista.
func test_com_o_nucleo_a_chegada_deixa_impacto_e_o_alvo_que_sai_de_campo_nao() -> void:
	var com_arte := _com_arte()
	var inimigo := _criar(10.0)
	var ponto := partida.mapa.ponto_do(inimigo)
	partida.projeteis.lancar(ponto + Vector2(-6, 0), inimigo.id, 0.1, Fonte.Tipo.ARQUEIRO, 20.0)
	var agora := 1.0
	com_arte.atualizar(partida.projeteis.em_voo, null, agora)
	# A tela só olha de 3 em 3 passos.
	for i in 4:
		for passo in 3:
			partida.avancar(Relogio.DURACAO_DO_PASSO)
		agora += 3 * Relogio.DURACAO_DO_PASSO
		com_arte.atualizar(partida.projeteis.em_voo, null, agora)
		if partida.projeteis.em_voo.is_empty():
			break
	assert_true(partida.projeteis.em_voo.is_empty(), "a flecha chegou")
	assert_eq(com_arte.impactos_visiveis(), 1)
	var no_alvo := com_arte.posicao_do_impacto(0)
	assert_almost_eq(Vector2(no_alvo.x, no_alvo.z), partida.mapa.ponto_do(inimigo), Vector2.ONE * 1.5)
	# Outra flecha, a um passo e meio do alvo quando ele sai de campo.
	agora += 1.0
	com_arte.atualizar(partida.projeteis.em_voo, null, agora)
	assert_eq(com_arte.impactos_visiveis(), 0)
	partida.projeteis.lancar(partida.mapa.ponto_do(inimigo) + Vector2(-2.5, 0), inimigo.id, 0.1, Fonte.Tipo.ARQUEIRO, 20.0)
	partida.avancar(Relogio.DURACAO_DO_PASSO)
	agora += Relogio.DURACAO_DO_PASSO
	com_arte.atualizar(partida.projeteis.em_voo, null, agora)
	assert_eq(partida.projeteis.em_voo.size(), 1, "ainda em voo")
	partida.inimigos.erase(inimigo)
	partida.avancar(Relogio.DURACAO_DO_PASSO)
	agora += Relogio.DURACAO_DO_PASSO
	com_arte.atualizar(partida.projeteis.em_voo, null, agora)
	assert_true(partida.projeteis.em_voo.is_empty(), "o núcleo descartou a flecha")
	assert_eq(com_arte.impactos_visiveis(), 0, "sem alvo, sem impacto")


## Na pausa o tempo de jogo não anda: o impacto fica no quadro em que estava.
func test_o_impacto_para_com_o_tempo_de_jogo() -> void:
	var com_arte := _com_arte()
	var flecha := _flecha(Vector2.ZERO, Vector2(9.5, 0), Vector2(10, 0))
	com_arte.atualizar(_voo([flecha]), null, 1.0)
	_chegar(flecha)
	com_arte.atualizar(_voo([]), null, 1.1)
	com_arte.atualizar(_voo([]), null, 1.1 + 1.0 / 16.0 + 0.01)
	assert_eq(com_arte.quadro_do_impacto(0), 1)
	for i in 5:
		com_arte.atualizar(_voo([]), null, 1.1 + 1.0 / 16.0 + 0.01)
	assert_eq(com_arte.impactos_visiveis(), 1)
	assert_eq(com_arte.quadro_do_impacto(0), 1)


## Muitas chegadas de uma vez e em seguida: as peças de impacto são reaproveitadas.
func test_as_pecas_de_impacto_sao_reaproveitadas() -> void:
	var com_arte := _com_arte()
	var agora := 1.0
	for rodada in 3:
		var flechas := []
		for i in 6:
			flechas.append(_flecha(Vector2.ZERO, Vector2(9.5, i), Vector2(10, i), rodada * 10 + i + 1))
		com_arte.atualizar(_voo(flechas), null, agora)
		for flecha in flechas:
			_chegar(flecha)
		com_arte.atualizar(_voo([]), null, agora + 0.05)
		assert_eq(com_arte.impactos_visiveis(), 6)
		agora += 1.0
		com_arte.atualizar(_voo([]), null, agora)
		assert_eq(com_arte.impactos_visiveis(), 0)
	assert_eq(com_arte.pecas_de_impacto(), 6)

