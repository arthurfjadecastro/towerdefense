extends GutTest
# A junção de tropas (#264, pedido do John em 12/12/2026): o jogador manda uma tropa para cima de outra,
# parada no ponto dela, e as duas viram uma só. A que vai (a origem) anda em bloco até o ponto da outra
# (o destino), como numa ordem de mover; no passo seguinte ao da chegada, as unidades dela passam para o
# destino e ela sai de campo. O limite de unidades é da fase (30 na praia; a
# fase de teste não tem). Mudou em 26/12/2026, pedido do John: antes "sem limite", depois até 30. A junção desfaz:
# o destino morto ou mandado para outro ponto antes da chegada, ou uma ordem nova para a origem; nesses
# casos a origem fica como uma tropa qualquer.

const Fabrica := preload("res://testes/apoio/fabrica.gd")
const Ajuda := preload("res://testes/apoio/ajuda.gd")

var partida: Partida


func before_each() -> void:
	partida = Partida.new(Fabrica.fase_de_teste())


## Roda até a origem sair de campo (ou `limite` passos) e devolve os passos rodados.
func _ate_juntar(origem: Tropa, limite := 600) -> int:
	var passos := 0
	while partida.tropas.por_id(origem.id) != null and passos < limite:
		partida.avancar_passo()
		passos += 1
	return passos


func test_a_origem_anda_ate_o_destino_e_as_unidades_passam_para_ele() -> void:
	var origem := Fabrica.tropa_parada_na_rota_0(partida, 5.0)
	var destino := Fabrica.tropa_parada_na_rota_0(partida, 15.0, Fabrica.lista([Fabrica.arqueiro(), Fabrica.arqueiro(), Fabrica.arqueiro()]))
	var unidades_da_origem := origem.unidades.duplicate()
	assert_eq(partida.juntar_tropas(origem.id, destino.id), Recusa.NENHUMA)
	assert_eq(origem.juntar_com, destino.id, "a origem sabe com quem vai juntar")
	assert_true(partida.tropas.no_mesmo_ponto(origem.ponto_de_defesa, destino.ponto_de_defesa), "vai para o ponto do destino")
	partida.avancar_passo()
	assert_not_null(partida.tropas.por_id(origem.id), "em marcha, ainda é outra tropa")
	var eventos: Array[Evento] = []
	var passos := 0
	while partida.tropas.por_id(origem.id) != null and passos < 600:
		partida.avancar_passo()
		eventos.append_array(partida.recolher_eventos())
		passos += 1
	assert_null(partida.tropas.por_id(origem.id), "a origem saiu de campo")
	assert_eq(destino.unidades.size(), 5, "3 + 2 unidades")
	for unidade in unidades_da_origem:
		assert_true(destino.unidades.has(unidade), "a unidade %d passou para o destino" % unidade.id)
		assert_eq(unidade.tropa, destino.id, "e é do destino")
	var juntadas := Ajuda.eventos_do_tipo(eventos, Evento.Tipo.TROPA_JUNTADA)
	assert_eq(juntadas.size(), 1, "um aviso de junção")
	if juntadas.size() == 1:
		assert_eq(juntadas[0].valor, destino.id, "valor: o destino")
		assert_eq(juntadas[0].tropa, origem.id, "tropa: a origem")
	assert_eq(partida.comandos.back().nome, &"juntar_tropas", "a ordem entra nos comandos")
	assert_eq(partida.comandos.back().dados, { "tropa": origem.id, "destino": destino.id })


func test_sem_limite_de_unidades_e_cada_uma_tem_seu_lugar() -> void:
	var dez: Array[FichaUnidade] = []
	for _i in 10:
		dez.append(Fabrica.infantaria())
	var origem := Fabrica.tropa_parada_na_rota_0(partida, 5.0, dez)
	var destino := Fabrica.tropa_parada_na_rota_0(partida, 15.0, dez)
	assert_eq(partida.juntar_tropas(origem.id, destino.id), Recusa.NENHUMA)
	_ate_juntar(origem)
	assert_eq(destino.unidades.size(), 20, "passa de 10")
	var lugares := partida.tropas.lugares(destino)
	var vistos: Dictionary = {}
	for ponto in lugares:
		vistos[ponto] = true
	assert_eq(vistos.size(), 20, "20 lugares diferentes no bloco")


func test_destino_em_marcha_recusa_e_nada_muda() -> void:
	var origem := Fabrica.tropa_parada_na_rota_0(partida, 5.0)
	var destino := Fabrica.tropa_parada_na_rota_0(partida, 15.0)
	partida.mover_tropa(destino.id, Vector2(0, -24))
	partida.avancar_passo()
	var ponto := origem.ponto_de_defesa.copia()
	assert_eq(partida.juntar_tropas(origem.id, destino.id), Recusa.TROPA_EM_MARCHA)
	assert_eq(origem.juntar_com, 0)
	assert_true(partida.tropas.no_mesmo_ponto(origem.ponto_de_defesa, ponto), "a origem não saiu do ponto")


func test_juntar_com_ela_mesma_ou_com_quem_nao_existe_recusa() -> void:
	var origem := Fabrica.tropa_parada_na_rota_0(partida, 5.0)
	assert_eq(partida.juntar_tropas(origem.id, origem.id), Recusa.MESMA_TROPA)
	assert_eq(partida.juntar_tropas(origem.id, 99), Recusa.TROPA_INEXISTENTE)
	assert_eq(partida.juntar_tropas(99, origem.id), Recusa.TROPA_INEXISTENTE)
	assert_eq(origem.juntar_com, 0)


func test_destino_mandado_para_outro_ponto_antes_da_chegada_desfaz_a_juncao() -> void:
	var origem := Fabrica.tropa_parada_na_rota_0(partida, 5.0)
	var destino := Fabrica.tropa_parada_na_rota_0(partida, 15.0)
	partida.juntar_tropas(origem.id, destino.id)
	Ajuda.rodar(partida, 20)
	partida.mover_tropa(destino.id, Vector2(0, -24))
	Ajuda.rodar(partida, 600)
	assert_not_null(partida.tropas.por_id(origem.id), "a origem continua em campo")
	assert_eq(origem.unidades.size(), 2)
	assert_eq(destino.unidades.size(), 2)
	assert_eq(origem.juntar_com, 0, "a junção se desfez")


func test_ordem_nova_para_a_origem_desfaz_a_juncao() -> void:
	var origem := Fabrica.tropa_parada_na_rota_0(partida, 5.0)
	var destino := Fabrica.tropa_parada_na_rota_0(partida, 15.0)
	partida.juntar_tropas(origem.id, destino.id)
	Ajuda.rodar(partida, 5)
	partida.mover_tropa(origem.id, Vector2(0, -24))
	assert_eq(origem.juntar_com, 0)
	Ajuda.rodar(partida, 600)
	assert_not_null(partida.tropas.por_id(origem.id))
	assert_eq(destino.unidades.size(), 2)


func test_duas_tropas_esperando_no_portao_juntam_no_passo_seguinte() -> void:
	partida.economia.comida = 9999
	partida.comprar_tropa(Fabrica.duas_infantarias())
	partida.comprar_tropa(Fabrica.duas_infantarias())
	var origem: Tropa = partida.tropas.em_campo[0]
	var destino: Tropa = partida.tropas.em_campo[1]
	assert_eq(partida.juntar_tropas(origem.id, destino.id), Recusa.NENHUMA)
	assert_lt(_ate_juntar(origem, 200), 200, "juntou")
	assert_eq(destino.unidades.size(), 4)
	assert_eq(partida.tropas.em_campo.size(), 1)


## Achado da revisão: a origem que chega não pode ser puxada pelo contra-ataque antes de juntar.
## Mudou em 16/12/2026, pedido do John (#280; decisões #290 e #292): o contra-ataque é da unidade atingida
## (`Tropas.contra_atacar(unidade, ...)`), e a regra continua: quem vai juntar não sai.
func test_a_origem_a_caminho_da_juncao_nao_contra_ataca() -> void:
	var origem := Fabrica.tropa_parada_na_rota_0(partida, 5.0)
	var destino := Fabrica.tropa_parada_na_rota_0(partida, 15.0)
	partida.juntar_tropas(origem.id, destino.id)
	var atirador := partida.criar_inimigo(Fabrica.inimigo(), 0)
	atirador.s = 2.0
	origem.posicao = origem.ponto_de_defesa.copia()
	assert_false(partida.tropas.contra_atacar(origem.unidades[0], atirador), "quem vai juntar não sai atrás do atirador")
	assert_null(origem.ponto_de_volta)
	assert_eq(origem.juntar_com, destino.id)


## Achado da revisão: destino que já vai juntar com outra não recebe ninguém.
func test_destino_que_vai_juntar_com_outra_recusa() -> void:
	var a := Fabrica.tropa_parada_na_rota_0(partida, 5.0)
	var b := Fabrica.tropa_parada_na_rota_0(partida, 15.0)
	var c := Fabrica.tropa_parada_na_rota_0(partida, 15.0)
	assert_eq(partida.juntar_tropas(b.id, c.id), Recusa.NENHUMA)
	assert_eq(partida.juntar_tropas(a.id, b.id), Recusa.TROPA_EM_MARCHA)
	assert_eq(a.juntar_com, 0)


## Bug relatado pelo John em 13/12/2026 (#264): a origem fazia um movimento lateral antes de juntar,
## porque ia para uma vaga livre ao lado do destino, como quem vai defender junto. Ela mira a vaga do
## próprio destino: anda direto até ele.
func test_a_origem_vai_para_a_vaga_do_destino_e_nao_para_uma_ao_lado() -> void:
	var origem := Fabrica.tropa_parada_na_rota_0(partida, 5.0)
	var destino := Fabrica.tropa_parada_na_rota_0(partida, 15.0, Fabrica.lista([Fabrica.arqueiro(), Fabrica.arqueiro(), Fabrica.arqueiro()]))
	assert_eq(partida.juntar_tropas(origem.id, destino.id), Recusa.NENHUMA)
	assert_eq(origem.vaga, destino.vaga, "a mesma vaga do destino")


func test_com_outra_tropa_no_ponto_a_origem_vai_para_a_vaga_do_destino() -> void:
	var origem := Fabrica.tropa_parada_na_rota_0(partida, 5.0)
	var primeira := Fabrica.tropa_parada_na_rota_0(partida, 15.0)
	var destino := Fabrica.tropa_parada_na_rota_0(partida, 15.0, Fabrica.lista([Fabrica.arqueiro(), Fabrica.arqueiro()]))
	assert_ne(destino.vaga, primeira.vaga, "as duas dividem o ponto em vagas")
	var unidades := origem.unidades.size() + destino.unidades.size()
	assert_eq(partida.juntar_tropas(origem.id, destino.id), Recusa.NENHUMA)
	assert_eq(origem.vaga, destino.vaga, "a vaga do destino, não a livre")
	_ate_juntar(origem)
	assert_null(partida.tropas.por_id(origem.id), "juntou")
	assert_eq(destino.unidades.size(), unidades, "o destino ficou com todas")


# --- O limite da junção (pedido do John em 26/12/2026) ---


func _tropa_de(quantas: int, s: float) -> Tropa:
	var fichas := []
	for _i in quantas:
		fichas.append(Fabrica.infantaria())
	return Fabrica.tropa_parada_na_rota_0(partida, s, Fabrica.lista(fichas))


func test_no_limite_junta_e_acima_dele_recusa_e_ninguem_se_mexe() -> void:
	var fase := Fabrica.fase_de_teste()
	fase.limite_da_juncao = 8
	partida = Partida.new(fase)
	partida.economia.comida = 100000
	var destino := _tropa_de(5, 15.0)
	var quatro := _tropa_de(4, 8.0)
	var tres := _tropa_de(3, 5.0)
	var ponto := quatro.ponto_de_defesa
	assert_eq(partida.juntar_tropas(quatro.id, destino.id), Recusa.LIMITE_DA_JUNCAO, "9 de 8")
	assert_eq(quatro.juntar_com, 0)
	assert_eq(quatro.ponto_de_defesa, ponto)
	assert_eq(partida.juntar_tropas(tres.id, destino.id), Recusa.NENHUMA, "8 de 8")
	_ate_juntar(tres)
	assert_eq(destino.unidades.size(), 8)


func test_quem_ja_esta_a_caminho_do_mesmo_destino_conta_no_limite() -> void:
	var fase := Fabrica.fase_de_teste()
	fase.limite_da_juncao = 8
	partida = Partida.new(fase)
	partida.economia.comida = 100000
	var destino := _tropa_de(4, 15.0)
	var primeira := _tropa_de(3, 5.0)
	var segunda := _tropa_de(2, 8.0)
	assert_eq(partida.juntar_tropas(primeira.id, destino.id), Recusa.NENHUMA)
	assert_eq(partida.juntar_tropas(segunda.id, destino.id), Recusa.LIMITE_DA_JUNCAO, "4 + 3 a caminho + 2")
	assert_eq(partida.juntar_tropas(primeira.id, destino.id), Recusa.NENHUMA, "a própria não conta duas vezes")


func test_o_limite_conta_so_as_vivas() -> void:
	var fase := Fabrica.fase_de_teste()
	fase.limite_da_juncao = 8
	partida = Partida.new(fase)
	partida.economia.comida = 100000
	var destino := _tropa_de(5, 15.0)
	var outra := _tropa_de(4, 5.0)
	destino.unidades.pop_back()
	assert_eq(partida.tropas.recusa_de_juntar(outra.id, destino.id), Recusa.NENHUMA)


func test_na_praia_o_limite_da_juncao_e_30() -> void:
	assert_eq(Catalogo.fase(&"praia_de_troia").limite_da_juncao, 30)


# --- O destino em contra-ataque (pedido do John em 27/12/2026: a origem não pode acabar sozinha no meio da rota) ---

## Um arqueiro inimigo parado em `s` na rota 0, que aguenta a luta.
func _arqueiro_em(s: float) -> Inimigo:
	var ficha := Fabrica.inimigo()
	ficha.linha = FichaUnidade.Linha.ARQUEIRO
	ficha.a_distancia = true
	ficha.bloqueio = 0
	ficha.raio = 7.0
	var arqueiro := partida.criar_inimigo(ficha, 0)
	arqueiro.s = s
	return arqueiro


## O destino, que defende s = 15, saiu atrás do arqueiro e está parado no lugar da luta.
func _em_contra_ataque() -> Array:
	var destino := Fabrica.tropa_parada_na_rota_0(partida, 15.0)
	var casa := destino.ponto_de_defesa.copia()
	var arqueiro := _arqueiro_em(8.0)
	assert_true(partida.tropas.contra_atacar(destino.unidades[0], arqueiro))
	destino.posicao = destino.ponto_de_defesa.copia()
	assert_true(partida.tropas.esta_no_ponto(destino) and destino.ponto_de_volta != null)
	return [destino, arqueiro, casa]


func test_juntar_com_quem_contra_ataca_espera_no_posto_dele_e_junta_na_volta() -> void:
	var origem := Fabrica.tropa_parada_na_rota_0(partida, 20.0)
	var luta := _em_contra_ataque()
	var destino: Tropa = luta[0]
	var arqueiro: Inimigo = luta[1]
	assert_eq(partida.juntar_tropas(origem.id, destino.id), Recusa.NENHUMA)
	assert_true(partida.tropas.no_mesmo_ponto(origem.ponto_de_defesa, luta[2]), "vai para o posto, não para a luta")
	origem.posicao = origem.ponto_de_defesa.copia()
	partida.tropas.juntar_as_que_chegaram()
	assert_eq(origem.juntar_com, destino.id, "chegou antes: espera")
	assert_eq(partida.tropas.em_campo.size(), 2)
	partida.inimigos.erase(arqueiro)
	_ate_juntar(origem)
	assert_null(partida.tropas.por_id(origem.id), "juntou")
	assert_eq(destino.unidades.size(), 4)
	assert_true(partida.tropas.no_mesmo_ponto(destino.ponto_de_defesa, luta[2]), "no posto")


func test_o_destino_que_sai_em_contra_ataque_com_a_origem_a_caminho_nao_desfaz_a_juncao() -> void:
	var origem := Fabrica.tropa_parada_na_rota_0(partida, 20.0)
	var destino := Fabrica.tropa_parada_na_rota_0(partida, 15.0)
	assert_eq(partida.juntar_tropas(origem.id, destino.id), Recusa.NENHUMA)
	var arqueiro := _arqueiro_em(8.0)
	assert_true(partida.tropas.contra_atacar(destino.unidades[0], arqueiro))
	origem.posicao = origem.ponto_de_defesa.copia()
	partida.tropas.juntar_as_que_chegaram()
	assert_eq(origem.juntar_com, destino.id, "espera")
	partida.inimigos.erase(arqueiro)
	_ate_juntar(origem)
	assert_eq(destino.unidades.size(), 4)


func test_quem_espera_no_posto_fica_la_se_o_destino_morre_ou_recebe_outra_ordem() -> void:
	for caso in ["morreu", "outra ordem"]:
		partida = Partida.new(Fabrica.fase_de_teste())
		var origem := Fabrica.tropa_parada_na_rota_0(partida, 20.0)
		var luta := _em_contra_ataque()
		var destino: Tropa = luta[0]
		partida.juntar_tropas(origem.id, destino.id)
		origem.posicao = origem.ponto_de_defesa.copia()
		if caso == "morreu":
			destino.unidades.clear()
		else:
			partida.mover_tropa(destino.id, Vector2(0, -24))
		partida.tropas.juntar_as_que_chegaram()
		assert_eq(origem.juntar_com, 0, caso)
		assert_true(partida.tropas.no_mesmo_ponto(origem.ponto_de_defesa, luta[2]), "fica no posto: " + caso)


func test_o_destino_volta_para_a_mesma_vaga_e_a_tropa_unida_nao_sai_do_lugar() -> void:
	var origem := Fabrica.tropa_parada_na_rota_0(partida, 20.0)
	var luta := _em_contra_ataque()
	var destino: Tropa = luta[0]
	partida.juntar_tropas(origem.id, destino.id)
	origem.posicao = origem.ponto_de_defesa.copia()
	partida.inimigos.erase(luta[1])
	_ate_juntar(origem)
	assert_null(partida.tropas.por_id(origem.id))
	assert_eq(destino.vaga, 0)


## Quem espera no posto não fica levando flechas parada: sai atrás do arqueiro, volta e então junta.
func test_quem_espera_no_posto_contra_ataca_e_a_juncao_continua() -> void:
	var origem := Fabrica.tropa_parada_na_rota_0(partida, 20.0)
	var luta := _em_contra_ataque()
	var destino: Tropa = luta[0]
	partida.juntar_tropas(origem.id, destino.id)
	origem.posicao = origem.ponto_de_defesa.copia()
	var outro := _arqueiro_em(9.0)
	assert_true(partida.tropas.contra_atacar(origem.unidades[0], outro))
	origem.posicao = origem.ponto_de_defesa.copia()
	partida.tropas.juntar_as_que_chegaram()
	assert_eq(origem.juntar_com, destino.id, "no lugar da luta, a junção continua de pé")
	partida.inimigos.erase(luta[1])
	partida.inimigos.erase(outro)
	_ate_juntar(origem)
	assert_null(partida.tropas.por_id(origem.id), "juntou")
	assert_eq(destino.unidades.size(), 4)
	assert_true(partida.tropas.no_mesmo_ponto(destino.ponto_de_defesa, luta[2]), "no posto")
