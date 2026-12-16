extends GutTest
# Contra-ataque (#237, pedido do John, entrou na execução em 12/12/2026): a tropa parada, atingida de
# longe por um arqueiro inimigo da mesma rota, vai sozinha até ele e luta (a ordem de ataque do #238,
# dada pelo jogo). Só quem tem corpo a corpo (infantaria e cavalaria); nunca sai da própria rota; em
# marcha não reage; já em luta corpo a corpo também não (largaria quem bloqueia); uma ordem nova do
# jogador interrompe.
# Mudou em 15/12/2026, pedido do John (#280; GDD v0.11, §11.4 e §11.2: "Depois do contra-ataque, a tropa
# volta ao ponto de defesa"): antes, morto o atacante, ela ficava onde a luta terminou; depois volta ao
# ponto de defesa de antes do contra-ataque (`Tropa.ponto_de_volta`). Num contra-ataque em cadeia vale o
# ponto original. A ordem de ataque do jogador continua terminando onde a luta terminou (§7.3), e
# qualquer ordem do jogador apaga a volta.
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


## Infantaria de vida 1000: aguenta as flechas e os golpes da cena sem morrer.
func _duas_infantarias_fortes() -> Array[FichaUnidade]:
	var forte := Fabrica.infantaria()
	forte.vida = 1000.0
	return Fabrica.lista([forte, forte])


## Roda até o inimigo sair de campo (morto ou chegado ao portão); falso se não saiu em `maximo` passos.
func _ate_sair(inimigo: Inimigo, maximo := 3000) -> bool:
	for _i in maximo:
		partida.avancar_passo()
		if not partida.inimigos.has(inimigo):
			return true
	return false


## Roda até a tropa estar no ponto de defesa; falso se não chegou em `maximo` passos.
func _ate_chegar(tropa: Tropa, maximo := 1000) -> bool:
	for _i in maximo:
		if partida.tropas.esta_no_ponto(tropa):
			return true
		partida.avancar_passo()
	return partida.tropas.esta_no_ponto(tropa)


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
## dele (s 4,8).
## Mudou em 15/12/2026, pedido do John (#280; GDD v0.11, §11.4): antes, morto o arqueiro, ela ficava
## onde a luta terminou (s 4,8) e não voltava ao ponto antigo; depois, no passo em que ele morre, ela
## recebe de volta o ponto de defesa de antes do contra-ataque (s 10) e marcha até lá.
func test_vai_bloqueia_mata_e_volta_ao_ponto_de_defesa() -> void:
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0)
	var arqueiro := _arqueiro_inimigo()
	assert_true(_ate_a_flechada())
	assert_lt(tropa.ponto_de_defesa.s, 10.0, "foi até ele")
	assert_true(_ate_sair(arqueiro), "o arqueiro morreu")
	assert_eq(partida.vidas, 20, "morto, não chegou ao portão")
	assert_lt(tropa.posicao.s, 7.0, "a luta terminou longe do ponto de defesa")
	assert_eq(tropa.ponto_de_defesa.rota, 0)
	assert_almost_eq(tropa.ponto_de_defesa.s, 10.0, 0.0001, "no passo da morte ela recebe de volta o ponto de defesa")
	assert_null(tropa.ponto_de_volta, "a volta foi dada")
	assert_eq(tropa.alvo_da_ordem, 0)
	assert_false(tropa.alvo_do_contra_ataque)
	assert_false(tropa.esta_no_ponto(partida.mapa), "e marcha de volta")
	assert_true(_ate_chegar(tropa), "chega ao ponto de defesa")
	Ajuda.rodar(partida, 100)
	assert_almost_eq(tropa.posicao.s, 10.0, 0.0001)
	assert_almost_eq(tropa.ponto_de_defesa.s, 10.0, 0.0001, "e fica nele")
	assert_true(tropa.esta_no_ponto(partida.mapa))
	var lugares := partida.tropas.lugares(tropa)
	for i in tropa.unidades.size():
		Ajuda.assert_vetor(self, tropa.unidades[i].pos, lugares[i])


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


# A volta ao ponto de defesa (#280; GDD v0.11, §11.4: "Depois do contra-ataque, a tropa volta ao ponto de
# defesa"; §11.2 e §7.3: a exceção é a ordem de ataque do jogador, que termina onde a luta terminou).

func test_a_tropa_nasce_sem_ponto_de_volta_e_o_contra_ataque_guarda_o_ponto_de_defesa_de_antes() -> void:
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0)
	_arqueiro_inimigo()
	assert_null(tropa.ponto_de_volta, "sem contra-ataque não há volta pendente")
	assert_true(_ate_a_flechada())
	assert_not_null(tropa.ponto_de_volta, "o contra-ataque guarda o ponto de antes")
	if tropa.ponto_de_volta != null:
		assert_eq(tropa.ponto_de_volta.rota, 0)
		assert_almost_eq(tropa.ponto_de_volta.s, 10.0, 0.0001)
	assert_lt(tropa.ponto_de_defesa.s, 10.0, "o ponto de defesa agora é o do encontro")


## O arqueiro para antes do ponto de encontro e continua atirando: a tropa chega, é atingida de novo e
## vai outra vez até ele (#264, 13/12/2026). São vários contra-ataques seguidos, e o ponto de volta é o
## de antes do primeiro, s = 10, não um do meio do caminho.
func test_no_contra_ataque_em_cadeia_vale_o_ponto_original() -> void:
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0)
	var arqueiro := _arqueiro_inimigo()
	assert_true(_ate_a_flechada())
	var encontros: Array[float] = [tropa.ponto_de_defesa.s]
	var volta_trocada := false
	for _i in 3000:
		partida.avancar_passo()
		if not partida.inimigos.has(arqueiro):
			break
		if not is_equal_approx(tropa.ponto_de_defesa.s, encontros[-1]):
			encontros.append(tropa.ponto_de_defesa.s)
		if tropa.ponto_de_volta == null or not is_equal_approx(tropa.ponto_de_volta.s, 10.0):
			volta_trocada = true
	assert_false(partida.inimigos.has(arqueiro), "o arqueiro morreu")
	assert_gt(encontros.size(), 1, "houve mais de um contra-ataque: %s" % [encontros])
	assert_false(volta_trocada, "o ponto de volta é sempre o original")
	assert_almost_eq(tropa.ponto_de_defesa.s, 10.0, 0.0001, "volta ao ponto original")


## Com um ponto de volta já guardado (a tropa esperava, em s = 10, o alvo de um contra-ataque anterior,
## vindo de s = 14), o contra-ataque seguinte, contra outro atirador, não o troca: morto o novo
## atirador, ela volta a s = 14.
func test_o_contra_ataque_seguinte_contra_outro_atirador_nao_troca_o_ponto_de_volta() -> void:
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0)
	var antigo := partida.criar_inimigo(Fabrica.inimigo(0.0), 1)
	tropa.alvo_da_ordem = antigo.id
	tropa.alvo_do_contra_ataque = true
	tropa.ponto_de_volta = Posicao.na_rota(0, 14.0)
	var arqueiro := _arqueiro_inimigo()
	assert_true(_ate_a_flechada())
	assert_eq(tropa.alvo_da_ordem, arqueiro.id, "o novo atirador")
	assert_almost_eq(tropa.ponto_de_volta.s, 14.0, 0.0001, "o ponto guardado continua")
	assert_true(_ate_sair(arqueiro), "o arqueiro morreu")
	assert_almost_eq(tropa.ponto_de_defesa.s, 14.0, 0.0001, "volta ao ponto guardado, não a s = 10")
	assert_true(partida.inimigos.has(antigo), "o alvo antigo, vivo, não segura a volta")


## O alvo da ordem de ataque DO JOGADOR atira de longe e a tropa vai até ele (#264, 13/12/2026): continua
## sendo a ordem do jogador. Não guarda ponto de volta e, morto o alvo, ela fica onde a luta terminou
## (GDD v0.11, §7.3).
func test_o_alvo_da_ordem_do_jogador_atirando_de_longe_nao_guarda_volta_e_ela_fica_onde_a_luta_terminou() -> void:
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0)
	var arqueiro := _arqueiro_inimigo()
	assert_eq(partida.atacar_inimigo(tropa.id, arqueiro.id), Recusa.NENHUMA)
	var primeiro := tropa.ponto_de_defesa.s
	var foi_ate_ele := false
	var guardou := false
	for _i in 3000:
		partida.avancar_passo()
		if tropa.ponto_de_volta != null:
			guardou = true
		if not partida.inimigos.has(arqueiro):
			break
		if tropa.ponto_de_defesa.s < primeiro - 0.01:
			foi_ate_ele = true
	assert_false(partida.inimigos.has(arqueiro), "o alvo morreu")
	assert_true(foi_ate_ele, "atingida de longe pelo alvo, saiu do ponto de encontro rumo a ele")
	assert_false(guardou, "ordem do jogador: nenhum ponto de volta")
	assert_true(tropa.esta_no_ponto(partida.mapa), "no passo da morte o ponto dela é onde a luta terminou")
	var fim := tropa.ponto_de_defesa.s
	assert_lt(fim, primeiro - 0.01, "mais perto dele que o primeiro ponto de encontro")
	Ajuda.rodar(partida, 200)
	assert_almost_eq(tropa.ponto_de_defesa.s, fim, 0.0001, "fica onde a luta terminou")
	assert_almost_eq(tropa.posicao.s, fim, 0.0001)
	assert_true(tropa.esta_no_ponto(partida.mapa))


## A ordem de mover do jogador apaga a volta: morto o arqueiro, ela fica onde o jogador mandou.
func test_a_ordem_de_mover_apaga_o_ponto_de_volta() -> void:
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0, _duas_infantarias_fortes())
	var arqueiro := _arqueiro_inimigo()
	assert_true(_ate_a_flechada())
	assert_not_null(tropa.ponto_de_volta)
	assert_eq(partida.mover_tropa(tropa.id, Vector2(0, -20)), Recusa.NENHUMA)
	assert_null(tropa.ponto_de_volta, "a ordem do jogador apaga a volta")
	arqueiro.vida = 0.0
	Ajuda.rodar(partida, 300)
	assert_false(partida.inimigos.has(arqueiro))
	assert_almost_eq(tropa.ponto_de_defesa.s, 5.0, 0.0001, "fica onde o jogador mandou")
	assert_almost_eq(tropa.posicao.s, 5.0, 0.0001)


## A ordem de ataque do jogador, no meio do contra-ataque, apaga a volta: é ordem de ataque, e ela
## fica onde a luta terminou (GDD v0.11, §7.3).
func test_a_ordem_de_ataque_apaga_o_ponto_de_volta() -> void:
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0)
	var arqueiro := _arqueiro_inimigo()
	assert_true(_ate_a_flechada())
	assert_not_null(tropa.ponto_de_volta)
	assert_eq(partida.atacar_inimigo(tropa.id, arqueiro.id), Recusa.NENHUMA)
	assert_null(tropa.ponto_de_volta, "a ordem do jogador apaga a volta")
	assert_true(_ate_sair(arqueiro), "o arqueiro morreu")
	var fim := tropa.ponto_de_defesa.s
	assert_lt(fim, 10.0)
	Ajuda.rodar(partida, 200)
	assert_almost_eq(tropa.ponto_de_defesa.s, fim, 0.0001, "fica onde a luta terminou")
	assert_true(tropa.esta_no_ponto(partida.mapa))


## A junção, no meio do contra-ataque, apaga a volta: ela vai até a outra e as unidades passam para ela.
func test_a_juncao_apaga_o_ponto_de_volta() -> void:
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0, _duas_infantarias_fortes())
	var outra := Fabrica.tropa_parada_na_rota_0(partida, 14.0)
	var arqueiro := _arqueiro_inimigo()
	assert_true(_ate_a_flechada())
	assert_not_null(tropa.ponto_de_volta)
	assert_eq(partida.juntar_tropas(tropa.id, outra.id), Recusa.NENHUMA)
	assert_null(tropa.ponto_de_volta, "a ordem do jogador apaga a volta")
	arqueiro.vida = 0.0
	Ajuda.rodar(partida, 300)
	assert_false(partida.tropas.em_campo.has(tropa), "juntou-se à outra")
	assert_eq(outra.unidades.size(), 4)
	assert_almost_eq(outra.ponto_de_defesa.s, 14.0, 0.0001)
	assert_null(outra.ponto_de_volta)


## O alvo morre (por outra fonte) com a tropa ainda a caminho: ela dá meia-volta. Atingida na 68, anda
## 10 passos rumo a ele (0,5 u); ele é zerado à mão e sai nas mortes da 79, quando ela anda mais um
## (s = 9,45) e já recebe de volta o ponto de defesa; chega a s = 10 onze passos depois, na 90.
func test_alvo_morto_antes_de_ela_chegar_ela_da_meia_volta() -> void:
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0)
	var arqueiro := _arqueiro_inimigo()
	assert_true(_ate_a_flechada())
	Ajuda.rodar(partida, 10)
	assert_false(partida.tropas.esta_no_ponto(tropa), "a caminho dele")
	arqueiro.vida = 0.0
	partida.avancar_passo()
	assert_false(partida.inimigos.has(arqueiro))
	assert_almost_eq(tropa.posicao.s, 9.45, 0.0001, "andou 11 passos rumo a ele")
	assert_almost_eq(tropa.ponto_de_defesa.s, 10.0, 0.0001, "meia-volta no passo da morte")
	assert_null(tropa.ponto_de_volta)
	assert_eq(tropa.alvo_da_ordem, 0)
	partida.recolher_eventos()
	var eventos: Array[Evento] = []
	Ajuda.rodar_recolhendo(partida, 10, eventos)
	assert_false(partida.tropas.esta_no_ponto(tropa), "ainda voltando")
	Ajuda.rodar_recolhendo(partida, 1, eventos)
	assert_true(partida.tropas.esta_no_ponto(tropa), "de volta no ponto de defesa")
	assert_almost_eq(tropa.posicao.s, 10.0, 0.0001)
	assert_eq(Ajuda.eventos_do_tipo(eventos, Evento.Tipo.TROPA_CHEGOU).size(), 1)


## O alvo sai de campo sem morrer (chega ao portão): o contra-ataque também acabou. Posto à mão no fim
## do caminho, ele chega no passo seguinte e tira uma vida; no mesmo passo ela recebe a volta.
func test_alvo_que_chega_ao_portao_tambem_encerra_o_contra_ataque() -> void:
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0)
	var arqueiro := _arqueiro_inimigo()
	assert_true(_ate_a_flechada())
	Ajuda.rodar(partida, 10)
	arqueiro.s = partida.mapa.comprimento_ate_o_portao(0)
	partida.avancar_passo()
	assert_false(partida.inimigos.has(arqueiro))
	assert_eq(partida.vidas, 19, "chegou ao portão, não morreu")
	assert_almost_eq(tropa.ponto_de_defesa.s, 10.0, 0.0001, "volta no passo em que ele sai de campo")
	assert_null(tropa.ponto_de_volta)


## Morto o alvo com a tropa ainda em luta corpo a corpo com outro inimigo, ela não larga a luta: só
## volta quando nenhuma unidade dela tem alvo vivo. Com o arqueiro bloqueado, nasce outro inimigo,
## parado, de vida 400, a 1 u do ponto dela, rota acima: uma unidade o bloqueia. O arqueiro (vida 100)
## morre primeiro; ela continua ali até o outro morrer, e só então recebe a volta.
func test_em_luta_com_outro_inimigo_ela_so_volta_quando_a_luta_acaba() -> void:
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0, _duas_infantarias_fortes())
	var arqueiro := _arqueiro_inimigo()
	assert_true(_ate_a_flechada())
	for _i in 2000:
		partida.avancar_passo()
		if arqueiro.bloqueador != 0:
			break
	assert_ne(arqueiro.bloqueador, 0, "ela bloqueou o arqueiro")
	var ficha := Fabrica.inimigo(0.0)
	ficha.vida = 400.0
	var outro := partida.criar_inimigo(ficha, 0)
	outro.s = tropa.ponto_de_defesa.s - 1.0
	assert_true(_ate_sair(arqueiro), "o arqueiro morreu")
	assert_true(partida.inimigos.has(outro), "o outro segue vivo")
	assert_ne(outro.bloqueador, 0, "e bloqueado por ela")
	var luta := tropa.ponto_de_defesa.s
	assert_lt(luta, 10.0, "em luta, ela não volta")
	assert_not_null(tropa.ponto_de_volta, "a volta continua pendente")
	var saiu_antes := false
	for _i in 3000:
		partida.avancar_passo()
		if not partida.inimigos.has(outro):
			break
		if not is_equal_approx(tropa.ponto_de_defesa.s, luta):
			saiu_antes = true
	assert_false(partida.inimigos.has(outro), "o outro morreu")
	assert_false(saiu_antes, "não saiu do lugar enquanto lutava")
	assert_almost_eq(tropa.ponto_de_defesa.s, 10.0, 0.0001, "acabada a luta, volta ao ponto de defesa")
	assert_null(tropa.ponto_de_volta)


## A volta é dada pelo jogo: não é comando do jogador nem conta como ordem de movimento no registro.
func test_a_volta_nao_e_ordem_do_jogador() -> void:
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0)
	var arqueiro := _arqueiro_inimigo()
	assert_true(_ate_a_flechada())
	assert_true(_ate_sair(arqueiro), "o arqueiro morreu")
	assert_true(_ate_chegar(tropa))
	assert_almost_eq(tropa.posicao.s, 10.0, 0.0001, "voltou")
	assert_true(partida.comandos.is_empty(), "nenhum comando do jogador")
	assert_eq(partida.registro.ordens_de_movimento, 0, "nem ordem de movimento")


## Na volta ela está em marcha (GDD v0.11, §7.3): atingida de longe, não contra-ataca até chegar. Morto
## o primeiro arqueiro (zerado à mão, já bloqueado), nasce outro, parado em s = 3,2: a 6,8 u do ponto de
## defesa dela, no raio dele a volta inteira. Ele atira nela em marcha e ela segue para s = 10; chegando,
## a flechada seguinte a puxa de novo, com o mesmo ponto de volta.
func test_na_volta_ela_nao_contra_ataca_ate_chegar() -> void:
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0, _duas_infantarias_fortes())
	var arqueiro := _arqueiro_inimigo()
	assert_true(_ate_a_flechada())
	for _i in 2000:
		partida.avancar_passo()
		if arqueiro.bloqueador != 0:
			break
	assert_ne(arqueiro.bloqueador, 0, "ela bloqueou o arqueiro")
	arqueiro.vida = 0.0
	partida.avancar_passo()
	assert_almost_eq(tropa.ponto_de_defesa.s, 10.0, 0.0001, "recebeu a volta")
	var ficha := _ficha_do_arqueiro(100000.0)
	ficha.velocidade = 0.0
	var outro := partida.criar_inimigo(ficha, 0)
	outro.s = 3.2
	partida.recolher_eventos()
	var flechadas_na_volta := 0
	var desviou := false
	var chegou := false
	# Até o passo da chegada, sem contar ele: nele ela já está no ponto e pode contra-atacar.
	for _i in 1000:
		partida.avancar_passo()
		var eventos := partida.recolher_eventos()
		if not Ajuda.eventos_do_tipo(eventos, Evento.Tipo.TROPA_CHEGOU).is_empty():
			chegou = true
			break
		flechadas_na_volta += Ajuda.eventos_do_tipo(eventos, Evento.Tipo.UNIDADE_ATINGIDA_DE_LONGE).size()
		for unidade in tropa.unidades:
			if unidade.alvo != 0:
				desviou = true
		if not is_equal_approx(tropa.ponto_de_defesa.s, 10.0) or tropa.alvo_da_ordem != 0 or tropa.ponto_de_volta != null:
			desviou = true
	assert_true(chegou, "chegou ao ponto de defesa")
	assert_almost_eq(tropa.posicao.s, 10.0, 0.0001)
	assert_gt(flechadas_na_volta, 0, "foi atingida de longe na volta")
	assert_false(desviou, "em marcha, não contra-ataca nem luta")
	assert_true(_ate_a_flechada(), "no ponto, é atingida de novo")
	assert_eq(tropa.alvo_da_ordem, outro.id, "e aí contra-ataca")
	assert_lt(tropa.ponto_de_defesa.s, 10.0)
	assert_not_null(tropa.ponto_de_volta)
	if tropa.ponto_de_volta != null:
		assert_almost_eq(tropa.ponto_de_volta.s, 10.0, 0.0001)
