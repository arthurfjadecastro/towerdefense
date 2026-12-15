extends GutTest
# Contra-ataque (#237, pedido do John, entrou na execução em 12/12/2026): a tropa parada, atingida de
# longe por um arqueiro inimigo da mesma rota, vai sozinha até ele e luta (a ordem de ataque do #238,
# dada pelo jogo). Só quem tem corpo a corpo (infantaria e cavalaria); nunca sai da própria rota; em
# marcha não reage; já em luta corpo a corpo também não (largaria quem bloqueia); uma ordem nova do
# jogador interrompe; morto o atacante, fica onde a luta terminou.
#
# Rota 0 reta de (0,-25) a (0,-5); rota 1 de (-25,0) a (-5,0). Arqueiro inimigo: raio 7, flecha de
# 1 u por passo. Tropa parada na rota 0, s = 10 (ponto (0,-15)). O arqueiro que nasce em s = 0 para
# em s = 3,05 e atira na chamada 62; a flecha chega na 68 (contas em test_arqueiro_inimigo.gd).

const Fabrica := preload("res://testes/apoio/fabrica.gd")
const Ajuda := preload("res://testes/apoio/ajuda.gd")

var partida: Partida


func before_each() -> void:
	partida = Partida.new(Fabrica.fase_de_teste())


func _ficha_do_arqueiro(vida := 100.0) -> FichaUnidade:
	var ficha := Fabrica.inimigo()
	ficha.id = &"arqueiro_inimigo_de_teste"
	ficha.linha = FichaUnidade.Linha.ARQUEIRO
	ficha.a_distancia = true
	ficha.bloqueio = 0
	ficha.raio = 7.0
	ficha.intervalo = 1.2
	ficha.velocidade_do_projetil = 20.0
	ficha.vida = vida
	return ficha


func _arqueiro_inimigo(rota := 0) -> Inimigo:
	return partida.criar_inimigo(_ficha_do_arqueiro(), rota)


## Roda até a primeira flecha do arqueiro chegar numa unidade (a chamada 68 na cena padrão).
func _ate_a_flechada(maximo := 300) -> bool:
	for _i in maximo:
		partida.avancar_passo()
		for evento in partida.recolher_eventos():
			if evento.tipo == Evento.Tipo.UNIDADE_ATINGIDA_DE_LONGE:
				return true
	return false


func test_tropa_corpo_a_corpo_parada_vai_ate_o_arqueiro_da_mesma_rota() -> void:
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0)
	var arqueiro := _arqueiro_inimigo()
	assert_true(_ate_a_flechada())
	assert_eq(tropa.alvo_da_ordem, arqueiro.id, "a ordem de ataque dada pelo jogo")
	assert_eq(tropa.ponto_de_defesa.rota, 0)
	assert_lt(tropa.ponto_de_defesa.s, 10.0, "sai do ponto rumo ao arqueiro")
	assert_true(partida.comandos.is_empty(), "não é comando do jogador")


## Mudou em 13/12/2026, pedido do John (#264: a tropa não revidava o arqueiro que atirava de longe):
## antes o ponto era o do primeiro contra-ataque (s 6,55), onde a tropa esperava o arqueiro, que parou
## antes para atirar; depois ela segue o arqueiro que continua atirando e a luta termina mais perto
## dele (s 4,8). O ponto conferido é o do fim da luta.
func test_vai_bloqueia_mata_e_fica_onde_a_luta_terminou() -> void:
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0)
	var arqueiro := _arqueiro_inimigo()
	assert_true(_ate_a_flechada())
	assert_lt(tropa.ponto_de_defesa.s, 10.0, "foi até ele")
	for _i in 2000:
		partida.avancar_passo()
		if not partida.inimigos.has(arqueiro):
			break
	assert_false(partida.inimigos.has(arqueiro), "o arqueiro morreu")
	var ponto := tropa.ponto_de_defesa.copia()
	Ajuda.rodar(partida, 100)
	assert_eq(tropa.ponto_de_defesa.rota, 0)
	assert_almost_eq(tropa.ponto_de_defesa.s, ponto.s, 0.0001, "não volta ao ponto antigo")
	assert_true(tropa.esta_no_ponto(partida.mapa))


func test_tropa_so_de_arqueiros_nao_sai_do_ponto() -> void:
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0, [Fabrica.arqueiro(), Fabrica.arqueiro()])
	_arqueiro_inimigo()
	assert_true(_ate_a_flechada())
	assert_eq(tropa.alvo_da_ordem, 0)
	assert_almost_eq(tropa.ponto_de_defesa.s, 10.0, 0.0001)


func test_atacante_de_outra_rota_nao_tira_a_tropa_da_rota() -> void:
	# A tropa perto do fim da rota 0 e o arqueiro no fim da rota 1: os dois fins ficam a 7,07 u.
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 19.0)
	var arqueiro := _arqueiro_inimigo(1)
	arqueiro.s = 16.0
	assert_true(_ate_a_flechada())
	assert_eq(tropa.alvo_da_ordem, 0)
	assert_eq(tropa.ponto_de_defesa.rota, 0)
	assert_almost_eq(tropa.ponto_de_defesa.s, 19.0, 0.0001)


func test_tropa_no_castelo_nao_contra_ataca() -> void:
	var tropa := Fabrica.tropa_parada(partida, Fabrica.duas_infantarias(), Posicao.no_castelo(Vector2(0, -3)))
	var arqueiro := _arqueiro_inimigo()
	arqueiro.s = 13.0
	assert_true(_ate_a_flechada())
	assert_eq(tropa.alvo_da_ordem, 0)
	assert_true(tropa.ponto_de_defesa.esta_no_castelo())


func test_tropa_em_luta_corpo_a_corpo_nao_larga_quem_bloqueia() -> void:
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0)
	var preso := partida.criar_inimigo(Fabrica.inimigo(0.0), 0)
	preso.s = 9.5
	preso.vida = 100000.0
	_arqueiro_inimigo()
	assert_true(_ate_a_flechada())
	assert_ne(preso.bloqueador, 0, "a luta continua")
	assert_eq(tropa.alvo_da_ordem, 0)


func test_ordem_do_jogador_interrompe_o_contra_ataque() -> void:
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0)
	_arqueiro_inimigo()
	assert_true(_ate_a_flechada())
	assert_ne(tropa.alvo_da_ordem, 0)
	assert_eq(partida.mover_tropa(tropa.id, Vector2(0, -20)), Recusa.NENHUMA)
	assert_eq(tropa.alvo_da_ordem, 0)
	assert_almost_eq(tropa.ponto_de_defesa.s, 5.0, 0.0001)


func test_a_partida_com_contra_ataque_se_repete_igual() -> void:
	Fabrica.tropa_parada_na_rota_0(partida, 10.0)
	_arqueiro_inimigo()
	Ajuda.rodar(partida, 400)
	var de_novo := Partida.new(Fabrica.fase_de_teste())
	Fabrica.tropa_parada_na_rota_0(de_novo, 10.0)
	de_novo.criar_inimigo(_ficha_do_arqueiro(), 0)
	Ajuda.rodar(de_novo, 400)
	assert_almost_eq(de_novo.tropas.em_campo[0].ponto_de_defesa.s, partida.tropas.em_campo[0].ponto_de_defesa.s, 0.0001)
	assert_eq(de_novo.inimigos.size(), partida.inimigos.size())


## Da revisão: o arqueiro morto no mesmo passo em que a flecha dele chega não puxa a tropa. Depois da
## chamada 67, uma flecha de 1000 lançada do lugar dele chega nele na 68, junto com a dele na tropa.
func test_atirador_morto_no_passo_da_flecha_nao_puxa_a_tropa() -> void:
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0)
	var arqueiro := _arqueiro_inimigo()
	Ajuda.rodar(partida, 67)
	partida.projeteis.lancar(partida.mapa.ponto_do(arqueiro), arqueiro.id, 1000.0, Fonte.Tipo.TORRE, 20.0)
	assert_true(_ate_a_flechada(1))
	assert_false(partida.inimigos.has(arqueiro), "morreu na 68")
	assert_eq(tropa.alvo_da_ordem, 0)
	assert_almost_eq(tropa.ponto_de_defesa.s, 10.0, 0.0001)


## Da revisão: a ordem de ataque do jogador vale mais que o contra-ataque. A tropa parada esperando o
## alvo da ordem, atingida por outro arqueiro, continua com a ordem do jogador.
func test_ordem_de_ataque_do_jogador_nao_e_trocada_pelo_contra_ataque() -> void:
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0)
	var alvo := partida.criar_inimigo(Fabrica.inimigo(0.0), 1)
	tropa.alvo_da_ordem = alvo.id
	_arqueiro_inimigo()
	assert_true(_ate_a_flechada())
	assert_eq(tropa.alvo_da_ordem, alvo.id)
	assert_almost_eq(tropa.ponto_de_defesa.s, 10.0, 0.0001)


## Bug relatado pelo John em 13/12/2026 (#264): arqueiros inimigos atacando a infantaria e ela sem
## revidar. O alvo da ordem atira de longe: ele parou antes do ponto de encontro (o arqueiro com alguém
## na mira não anda) e a tropa ficava esperando no ponto, levando flechada. Ela vai até ele.
func test_o_alvo_da_ordem_atirando_de_longe_puxa_a_tropa_ate_ele() -> void:
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0)
	var arqueiro := _arqueiro_inimigo()
	tropa.alvo_da_ordem = arqueiro.id
	assert_true(_ate_a_flechada())
	assert_eq(tropa.alvo_da_ordem, arqueiro.id)
	assert_lt(tropa.ponto_de_defesa.s, 10.0, "sai do ponto rumo a ele")


## Bug relatado pelo John em 13/12/2026 (#264): a tropa que contra-atacou um arqueiro que escapou ficava
## presa a ele enquanto vivo e não revidava outro. O alvo dado pelo jogo (contra-ataque) não vale mais
## que o contra-ataque seguinte; só o do jogador vale (test_ordem_de_ataque_do_jogador_nao_e_trocada...).
func test_o_alvo_de_um_contra_ataque_anterior_nao_impede_o_seguinte() -> void:
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0)
	var antigo := partida.criar_inimigo(Fabrica.inimigo(0.0), 1)
	tropa.alvo_da_ordem = antigo.id
	tropa.alvo_do_contra_ataque = true
	var arqueiro := _arqueiro_inimigo()
	assert_true(_ate_a_flechada())
	assert_eq(tropa.alvo_da_ordem, arqueiro.id, "o novo atirador")
	assert_lt(tropa.ponto_de_defesa.s, 10.0, "sai do ponto rumo a ele")


func test_o_contra_ataque_marca_o_alvo_como_do_jogo_e_a_ordem_do_jogador_desmarca() -> void:
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0)
	var arqueiro := _arqueiro_inimigo()
	assert_true(_ate_a_flechada())
	assert_true(tropa.alvo_do_contra_ataque, "o alvo veio do contra-ataque")
	assert_eq(partida.atacar_inimigo(tropa.id, arqueiro.id), Recusa.NENHUMA)
	assert_false(tropa.alvo_do_contra_ataque, "a ordem do jogador")
