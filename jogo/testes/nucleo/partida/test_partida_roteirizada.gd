extends GutTest
# Partida roteirizada: o mesmo roteiro dá sempre o mesmo registro (desenho do Marco 1, seção 12).

const Fabrica := preload("res://testes/apoio/fabrica.gd")
const Roteiro := preload("res://testes/apoio/roteiro.gd")
const TropaNoPonto := preload("res://testes/apoio/tropa_no_ponto.gd")


func _roteiro(passo_do_terceiro: int = 100) -> Array[Dictionary]:
	var normal := Fabrica.inimigo(1.0)
	var rapido := Fabrica.inimigo(1.5)
	var acoes: Array[Dictionary] = [
		{ "passo": 0, "fazer": func(p: Partida) -> void: p.criar_inimigo(normal, 0) },
		{ "passo": 40, "fazer": func(p: Partida) -> void: p.criar_inimigo(normal, 1) },
		{ "passo": passo_do_terceiro, "fazer": func(p: Partida) -> void: p.criar_inimigo(rapido, 2, 1) },
		{ "passo": 300, "fazer": func(p: Partida) -> void: p.entrada_encerrada = true },
	]
	return acoes


func _rodar_o_roteiro(acoes: Array[Dictionary], passos: int = 2000) -> Partida:
	var partida := Partida.new(Fabrica.fase_de_teste())
	Roteiro.rodar(partida, passos, acoes)
	return partida


func test_roteiro_de_referencia() -> void:
	var partida := _rodar_o_roteiro(_roteiro())
	assert_eq(partida.estado, Partida.Estado.VITORIA)
	assert_eq(partida.vidas, 17)
	assert_eq(partida.estrelas(), 3)
	assert_eq(partida.registro.chegadas_por_rota, [1, 1, 1] as Array[int])
	# Mudou na N12 (#83): a chegada é no portão. Rota 0: 25 u a 0,05 = 500 passos; rota 1: 40 + 500 = 540;
	# rota 2 (30 u + 5 u = 35 u a 0,075 = 466,7, ou seja 467 passos): 100 + 467 = 567.
	assert_eq(partida.registro.passos, 567)


func test_mesmo_roteiro_mesmo_registro() -> void:
	var a := _rodar_o_roteiro(_roteiro())
	var b := _rodar_o_roteiro(_roteiro())
	assert_eq(a.registro.como_texto(), b.registro.como_texto())
	assert_eq(a.comandos_como_texto(), b.comandos_como_texto())


func test_trocar_o_passo_de_uma_acao_muda_o_registro() -> void:
	var a := _rodar_o_roteiro(_roteiro())
	var b := _rodar_o_roteiro(_roteiro(101))
	assert_ne(a.registro.como_texto(), b.registro.como_texto())
	# Mudou na N12 (#83): a última chegada é a da rota 2, 467 passos depois de criada: 101 + 467 = 568.
	assert_eq(b.registro.passos, 568)


func test_desistir_no_meio() -> void:
	var acoes := _roteiro()
	acoes.append({ "passo": 200, "fazer": func(p: Partida) -> void: p.desistir() })
	var partida := _rodar_o_roteiro(acoes)
	assert_eq(partida.estado, Partida.Estado.DERROTA)
	assert_eq(partida.registro.passos, 200)
	assert_eq(partida.comandos.size(), 1)
	assert_eq(partida.comandos[0].passo, 200)


## A primeira tropa espera no portão; a segunda é comprada e mandada para a rota 0 e, depois, a
## primeira é mandada para a rota 1.
## Mudou no #252: antes a regra que escolhia antes o ponto das próximas compras (retirada no #252, ver
## o desenho) apontava (0, -15) no passo 10 e a segunda compra ia para lá; depois a segunda é comprada e
## mandada para lá no passo 20. Com a primeira esperando no portão (vaga 0), a segunda nasce na vaga 1
## do portão, ao lado (antes nascia no meio do portão). O teste afirma que as duas execuções dão o mesmo
## registro, os mesmos comandos e as mesmas posições, e as rotas em que as tropas terminam (1 e 0).
func _roteiro_de_tropas() -> Array[Dictionary]:
	var infantarias: Array[FichaUnidade] = [Fabrica.infantaria(), Fabrica.infantaria()]
	var acoes: Array[Dictionary] = [
		{ "passo": 0, "fazer": func(p: Partida) -> void: p.comprar_tropa(infantarias) },
		{ "passo": 20, "fazer": func(p: Partida) -> void: assert_eq(p.comprar_tropa(infantarias), Recusa.NENHUMA) },
		{ "passo": 20, "fazer": func(p: Partida) -> void: assert_eq(p.tropas.em_campo[1].vaga, 1, "nasce na vaga 1 do portão") },
		{ "passo": 20, "fazer": func(p: Partida) -> void: assert_eq(TropaNoPonto.mandar_a_comprada(p, Vector2(0, -15)), Recusa.NENHUMA) },
		{ "passo": 50, "fazer": func(p: Partida) -> void: p.mover_tropa(1, Vector2(-15, 0)) },
	]
	return acoes


func test_roteiro_de_tropas_e_reproduzivel() -> void:
	var a := _rodar_o_roteiro(_roteiro_de_tropas(), 700)
	var b := _rodar_o_roteiro(_roteiro_de_tropas(), 700)
	assert_eq(a.registro.como_texto(), b.registro.como_texto())
	assert_eq(a.comandos_como_texto(), b.comandos_como_texto())
	# Mudou no #252: a linha do registro da regra retirada saiu (antes "1"); ordens de movimento, antes
	# 1, depois 2 (a segunda tropa é mandada).
	assert_eq(a.registro.valor_de("ordens de movimento"), "2")
	for i in 2:
		var pa := a.tropas.em_campo[i].posicao
		var pb := b.tropas.em_campo[i].posicao
		assert_eq(pa.rota, pb.rota)
		assert_eq(pa.s, pb.s)
		assert_eq(pa.ponto, pb.ponto)
	assert_eq(a.tropas.em_campo[0].posicao.rota, 1)
	assert_eq(a.tropas.em_campo[1].posicao.rota, 0)


## Duas ondas (rota 0 e depois rota 1), duas tropas compradas e mandadas para a rota 0 e uma
## delas mandada para a rota 1: há bloqueio, ajuda, inimigos que param para atacar, golpes e
## mortes. A mandada para a rota 1 tem infantaria de 150 de vida.
func _partida_com_combate() -> Partida:
	var inimigo := Fabrica.inimigo()
	var ondas: Array[FichaOnda] = [
		Fabrica.onda([Fabrica.grupo(inimigo, 3, 0)]),
		Fabrica.onda([Fabrica.grupo(inimigo, 3, 1)]),
	]
	var partida := Partida.new(Fabrica.fase_com_ondas(ondas, 10.0))
	var fracas: Array[FichaUnidade] = [Fabrica.infantaria(), Fabrica.infantaria()]
	var forte := Fabrica.infantaria()
	forte.vida = 150.0
	var fortes: Array[FichaUnidade] = [forte, forte]
	var acoes: Array[Dictionary] = [
		{ "passo": 0, "fazer": func(p: Partida) -> void: assert_eq(TropaNoPonto.comprar_e_mandar(p, fracas, Vector2(0, -15)), Recusa.NENHUMA) },
		{ "passo": 1, "fazer": func(p: Partida) -> void: assert_eq(TropaNoPonto.comprar_e_mandar(p, fortes, Vector2(0, -15)), Recusa.NENHUMA) },
		{ "passo": 10, "fazer": func(p: Partida) -> void: p.mover_tropa(2, Vector2(-15, 0)) },
		{ "passo": 320, "fazer": func(p: Partida) -> void: p.chamar_primeira_onda() },
	]
	Roteiro.rodar(partida, 5000, acoes)
	return partida


func _vidas_das_unidades(partida: Partida) -> Array[String]:
	var vidas: Array[String] = []
	for tropa in partida.tropas.em_campo:
		for unidade in tropa.unidades:
			vidas.append("%d: %s" % [unidade.id, unidade.vida])
	return vidas


func test_roteiro_com_combate_e_reproduzivel() -> void:
	var a := _partida_com_combate()
	var b := _partida_com_combate()
	# Âncoras de regressão: tiradas da execução, não de conta à mão. Mudam junto com qualquer
	# mudança de regra do combate, das ondas ou do movimento; aí confira e atualize.
	assert_eq(a.estado, Partida.Estado.VITORIA)
	# Mudou na N12 (#83): a última chegada acontecia 5 u de travessia depois (960 → 1060 passos).
	# Mudou na N9a (decisão #64): antes, em cada rota, as duas unidades seguravam um inimigo cada
	# uma em duelos iguais (morriam juntos) e o terceiro passava: 18 vidas, 4 abates, a tropa forte
	# sobrava. Agora o 2º e o 3º de cada onda param para atacar as unidades em vez de passar. O 2º
	# é bloqueado pela ajudante quando chega ao alcance (pela posição real), e o 3º, sem ninguém
	# livre, bate na unidade da frente sem ser bloqueado: as unidades morrem antes dos inimigos que
	# seguram, e os que sobram voltam à rota e passam. 15 vidas, 1 abate, 1301 passos, as quatro
	# unidades perdidas. (Com o alcance medido pelo s de onde o inimigo saiu, eram 16 vidas e
	# 2 abates.)
	# Mudou no #207: os três inimigos de cada onda entram num bloco, no mesmo passo (antes um a cada
	# 1,5 s) e chegam juntos às unidades; o fim vem antes. Passos, antes 1301, depois 1260; atacaram sem bloqueio por onda,
	# antes "0, 3, 3", depois "0, 2, 2". Vidas (15), abates (1) e perdidas ("4, 0, 0") não mudam.
	assert_eq(a.vidas, 15)
	assert_eq(a.registro.passos, 1260)
	assert_eq(a.registro.abates, 1)
	assert_gt(a.registro.comida_por_retorno, 0)
	var abates_por_fonte := 0
	for n in a.registro.abates_por_fonte:
		abates_por_fonte += n
	assert_eq(a.registro.abates, abates_por_fonte)
	assert_eq(a.registro.valor_de("unidades perdidas por linha"), "4, 0, 0")
	assert_eq(a.registro.valor_de("atacaram sem bloqueio por onda"), "0, 2, 2")
	assert_eq(a.registro.como_texto(), b.registro.como_texto())
	assert_eq(a.comandos_como_texto(), b.comandos_como_texto())
	assert_eq(_vidas_das_unidades(a), _vidas_das_unidades(b))


## Uma torre no ponto 0, (-10,-10), que alcança as rotas 0 e 1, uma tropa comprada que fica no
## portão e as duas ondas da `Fabrica` (rota 0 e rota 1).
func _partida_com_torre() -> Partida:
	var inimigo := Fabrica.inimigo()
	var ondas: Array[FichaOnda] = [Fabrica.onda_a(inimigo), Fabrica.onda_b(inimigo)]
	var partida := Partida.new(Fabrica.fase_com_ondas(ondas, 10.0))
	var acoes: Array[Dictionary] = [
		{ "passo": 0, "fazer": func(p: Partida) -> void: assert_eq(p.construir_torre(0), Recusa.NENHUMA) },
		{ "passo": 0, "fazer": func(p: Partida) -> void: assert_eq(p.comprar_tropa(Fabrica.duas_infantarias()), Recusa.NENHUMA) },
		{ "passo": 0, "fazer": func(p: Partida) -> void: assert_eq(p.chamar_primeira_onda(), Recusa.NENHUMA) },
		{ "passo": 100, "fazer": func(p: Partida) -> void: assert_eq(p.evoluir_torre(0), Recusa.NENHUMA) },
	]
	Roteiro.rodar(partida, 5000, acoes)
	return partida


func test_roteiro_com_torre_e_reproduzivel() -> void:
	var a := _partida_com_torre()
	var b := _partida_com_torre()
	assert_ne(a.estado, Partida.Estado.EM_CURSO)
	assert_eq(a.registro.valor_de("torres construídas"), "1")
	assert_eq(a.registro.valor_de("evoluções de torre"), "1")
	assert_eq(a.registro.valor_de("ouro gasto em torres"), "450")
	assert_gt(a.registro.abates_por_fonte[Fonte.Tipo.TORRE], 0)
	assert_eq(a.comandos_como_texto().split("
")[0], "0 construir_torre ponto=0")
	assert_eq(a.registro.como_texto(), b.registro.como_texto())
	assert_eq(a.comandos_como_texto(), b.comandos_como_texto())


## As três linhas dos dois lados (N9b): duas ondas com infantaria, arqueiros e cavalaria inimigos
## nas rotas 0 e 1, e duas tropas de 2 infantarias, 2 arqueiros (raio 7) e 1 cavalaria, uma em
## cada rota. Há arqueiros do jogador atirando, arqueiros inimigos parando para atirar, bloqueio,
## ajuda, presa e mortes dos dois lados.
func _partida_com_as_tres_linhas() -> Partida:
	var infantaria_inimiga := Fabrica.inimigo()
	var arqueiro_inimigo := Fabrica.inimigo()
	arqueiro_inimigo.linha = FichaUnidade.Linha.ARQUEIRO
	arqueiro_inimigo.a_distancia = true
	arqueiro_inimigo.bloqueio = 0
	arqueiro_inimigo.vida = 70.0
	arqueiro_inimigo.raio = 7.0
	arqueiro_inimigo.intervalo = 1.2
	arqueiro_inimigo.velocidade_do_projetil = 20.0
	var cavalaria_inimiga := Fabrica.inimigo(1.5)
	cavalaria_inimiga.linha = FichaUnidade.Linha.CAVALARIA
	cavalaria_inimiga.vida = 150.0
	var ondas: Array[FichaOnda] = [
		Fabrica.onda([Fabrica.grupo(infantaria_inimiga, 3, 0), Fabrica.grupo(arqueiro_inimigo, 2, 0), Fabrica.grupo(cavalaria_inimiga, 2, 1)]),
		Fabrica.onda([Fabrica.grupo(arqueiro_inimigo, 2, 1), Fabrica.grupo(infantaria_inimiga, 2, 1), Fabrica.grupo(cavalaria_inimiga, 2, 0)]),
	]
	var partida := Partida.new(Fabrica.fase_com_ondas(ondas, 10.0))
	var arqueiro := Fabrica.arqueiro()
	arqueiro.raio = 7.0
	var tropa := Fabrica.lista([Fabrica.infantaria(), Fabrica.infantaria(), arqueiro, arqueiro, Fabrica.cavalaria()])
	var acoes: Array[Dictionary] = [
		{ "passo": 0, "fazer": func(p: Partida) -> void: assert_eq(TropaNoPonto.comprar_e_mandar(p, tropa, Vector2(0, -15)), Recusa.NENHUMA) },
		{ "passo": 0, "fazer": func(p: Partida) -> void: assert_eq(TropaNoPonto.comprar_e_mandar(p, tropa, Vector2(-15, 0)), Recusa.NENHUMA) },
		{ "passo": 320, "fazer": func(p: Partida) -> void: p.chamar_primeira_onda() },
	]
	Roteiro.rodar(partida, 5000, acoes)
	return partida


func test_roteiro_com_as_tres_linhas_dos_dois_lados_e_reproduzivel() -> void:
	var a := _partida_com_as_tres_linhas()
	var b := _partida_com_as_tres_linhas()
	assert_eq(a.registro.como_texto(), b.registro.como_texto())
	assert_eq(a.comandos_como_texto(), b.comandos_como_texto())
	assert_eq(_vidas_das_unidades(a), _vidas_das_unidades(b))
	# Âncoras de regressão, tiradas da execução na N9b (os arqueiros dos dois lados lutam): mudam
	# com qualquer regra do combate, das ondas ou do movimento; aí confira e atualize.
	# Os arqueiros inimigos (raio 7) atiram de fora do raio das tropas (3) e matam as 7 unidades
	# perdidas; os do jogador dão 6 dos 11 abates.
	# Mudou no #207: os grupos saem em blocos (os de uma rota a cada 5 s, na ordem da lista; antes
	# pelos atrasos de 1 e 2 s, um inimigo a cada 1 s). Passos, antes 1322, depois 1325; abates por
	# fonte, antes "4, 6, 1, 0", depois "4, 5, 2, 0"; dano por fonte, antes "200.0, 950.0, 90.0,
	# 0.0", depois "240.0, 890.0, 130.0, 0.0"; perdidas por linha do inimigo, antes "0, 7, 0", depois
	# "0, 6, 1" (a cavalaria inimiga mata uma). Vitória, 18 vidas, 11 abates e "3, 3, 1" não mudam.
	# Mudou no #207 (decisão #240, opção C): cada rota de cada onda vira um bloco misturado só (na
	# onda 1, rota 0, as 3 infantarias e os 2 arqueiros entram juntos no passo da chamada, antes as
	# infantarias e 5 s depois os arqueiros; na onda 2, rota 1, idem com arqueiros e infantarias).
	# Vidas, antes 18, depois 17; passos, antes 1325, depois 1234; abates, antes 11, depois 10;
	# abates por fonte, antes "4, 5, 2, 0", depois "3, 5, 2, 0"; dano por fonte, antes "240.0,
	# 890.0, 130.0, 0.0", depois "210.0, 840.0, 110.0, 0.0"; perdidas por linha do inimigo, antes
	# "0, 6, 1", depois "0, 5, 2". Vitória e "3, 3, 1" não mudam.
	# Mudou em 12/12/2026, pedido do John (#264): contra-ataque (#237), a tropa de corpo a corpo atingida
	# de longe vai até o arqueiro inimigo, e vagas em fila na rota (decisão #232). Vidas, antes 17,
	# depois 16; passos, antes 1234, depois 1044; abates, antes 10, depois 9; abates por fonte, antes
	# "3, 5, 2, 0", depois "5, 1, 3, 0"; dano por fonte, antes "210.0, 840.0, 110.0, 0.0", depois
	# "390.0, 510.0, 190.0, 0.0"; perdidas por linha, antes "3, 3, 1", depois "3, 2, 1"; perdidas por
	# linha do inimigo, antes "0, 5, 2", depois "1, 3, 2". Vitória não muda.
	# Mudou em 12/12/2026, pedido do John (#264, parte 1): cada linha nas suas fileiras do bloco (cavalaria
	# na frente, infantaria no meio, arqueiros atrás), o arqueiro só bloqueia sem corpo a corpo vivo na tropa,
	# o arqueiro da tropa em marcha para e atira no raio e o arqueiro inimigo mira tropa em marcha.
	# Passos, antes 1044, depois 1160; abates por fonte, antes "5, 1, 3, 0", depois "3, 6, 0, 0"; dano
	# por fonte, antes "390.0, 510.0, 190.0, 0.0", depois "250.0, 750.0, 70.0, 0.0"; perdidas por
	# linha, antes "3, 2, 1", depois "4, 2, 2"; perdidas por linha do inimigo, antes "1, 3, 2", depois
	# "0, 7, 1" (os arqueiros inimigos agora atiram nas tropas em marcha). Vitória, 16 vidas e 9
	# abates não mudam.
	# Mudou em 13/12/2026, pedido do John (#264: a infantaria não revidava os arqueiros inimigos): o
	# próprio alvo atirando de longe puxa a tropa até ele, e o alvo de um contra-ataque anterior não
	# impede o seguinte.
	# Dano por fonte, antes "250.0, 750.0, 70.0, 0.0", depois "260.0, 740.0, 70.0, 0.0"; o resto não muda.
	# Mudou em 21/12/2026, pedido do John (contra-ataque em bloco: a tropa inteira vai atrás do arqueiro inimigo e
	# volta; a unidade livre ajuda o bloqueado a até 8 u): vidas, antes 16, depois 15; abates, antes 9, depois 8.
	# Continua vitória.
	assert_eq(a.estado, Partida.Estado.VITORIA)
	# Mudou em 23/12/2026, pedido do John (morto o último corpo a corpo da tropa no contra-ataque, os arqueiros param e
	# lutam ou voltam, em vez de seguir o arqueiro inimigo): vidas, antes 15,
	# depois 16; abates, antes 8, depois 9. Continua vitória.
	assert_eq(a.vidas, 16)
	assert_eq(a.registro.abates, 9)
	# Mudou em 14/12/2026, pedido do John (#264, combate distribuído): ajudantes, flechas e presas se
	# dividem entre os alvos em vez de concentrar.
	# Abates por fonte, antes "3, 6, 0, 0", depois "4, 4, 1, 0"; dano por fonte, antes "260.0, 740.0,
	# 70.0, 0.0", depois "250.0, 780.0, 70.0, 0.0"; unidades perdidas por linha, antes "4, 2, 2", depois
	# "3, 2, 2"; por linha do inimigo, antes "0, 7, 1", depois "1, 5, 1". Vitória, vidas, passos e
	# abates não mudam.
	# Mudou em 15/12/2026, pedido do John (#280): a tropa em marcha não atira mais (os arqueiros só atacam ao chegar; GDD v0.11, §7.3 e §11.5).
	# Passos, antes 1160, depois 1124; abates por fonte, antes "4, 4, 1, 0", depois "5, 4, 0, 0"; dano por
	# fonte, antes "250.0, 780.0, 70.0, 0.0", depois "280.0, 660.0, 70.0, 0.0"; unidades perdidas por
	# linha, antes "3, 2, 2", depois "4, 2, 2"; por linha do inimigo, antes "1, 5, 1", depois "2, 4, 2".
	# Vitória, 16 vidas e 9 abates não mudam.
	# Mudou em 16/12/2026, pedido do John (#280; decisões #290 e #292): contra-ataque só da unidade atingida e mira distribuída do arqueiro inimigo; antes, a tropa inteira ia até o arqueiro; depois, só a unidade atingida sai do bloco (e as seis que saíram nesta partida morreram no caminho, sob as flechas e a escolta), e cada arqueiro inimigo mira uma unidade diferente.
	# Passos, antes 1124, depois 1171; abates por fonte, antes "5, 4, 0, 0", depois "4, 5, 0, 0"; dano por fonte,
	# antes "280.0, 660.0, 70.0, 0.0", depois "190.0, 840.0, 60.0, 0.0"; unidades perdidas por linha do
	# inimigo, antes "2, 4, 2", depois "1, 6, 1". Vitória, 16 vidas, 9 abates e unidades perdidas por linha
	# ("4, 2, 2") não mudam.
	# Mudou em 18/12/2026, pedido de John (pelotões em falange): dentro do bloco, o corpo a corpo entra
	# primeiro e os arqueiros depois (antes, na ordem da ficha da onda); abates por fonte, antes "4, 5, 0, 0",
	# depois "3, 6, 0, 0"; dano por fonte, antes "190.0, 840.0, 60.0, 0.0", depois "180.0, 850.0, 60.0, 0.0".
	# O resto não muda.
	# Mudou em 21/12/2026, pedido do John (contra-ataque em bloco e ajuda a até 8 u): a tropa sai inteira e
	# perde menos unidades; passos, antes 1171, depois 1020; abates por fonte, antes "3, 6, 0, 0", depois
	# "2, 6, 0, 0"; dano por fonte, antes "180.0, 850.0, 60.0, 0.0", depois "230.0, 630.0, 60.0, 0.0";
	# unidades perdidas por linha, antes "4, 2, 2", depois "3, 0, 2"; por linha do inimigo, antes "1, 6, 1",
	# depois "0, 2, 3".
	# Mudou em 22/12/2026, pedido do John (a tropa do contra-ataque para e luta com os inimigos do caminho, e as
	# ajudantes se redistribuem entre os bloqueados): a tropa enfrenta a escolta
	# do arqueiro em vez de passar por ela e perde mais unidades; continua vitória com 15 vidas e 8 abates;
	# passos, antes 1020, depois 1430; abates por fonte, antes "2, 6, 0, 0", depois "3, 5, 0, 0"; dano por
	# fonte, antes "230.0, 630.0, 60.0, 0.0", depois "230.0, 750.0, 80.0, 0.0"; unidades perdidas por linha,
	# antes "3, 0, 2", depois "4, 4, 2"; por linha do inimigo, antes "0, 2, 3", depois "3, 7, 0".
	# Mudou em 23/12/2026, pedido do John (morto o último corpo a corpo da tropa no contra-ataque, os arqueiros param e
	# lutam ou voltam, em vez de seguir o arqueiro inimigo): passos, antes 1430,
	# depois 1182; abates por fonte, antes "3, 5, 0, 0", depois "3, 6, 0, 0"; dano por fonte, antes "230.0, 750.0,
	# 80.0, 0.0", depois "230.0, 770.0, 80.0, 0.0"; unidades perdidas por linha do inimigo, antes "3, 7, 0", depois
	# "3, 5, 2". Perdidas por linha não mudam.
	assert_eq(a.registro.passos, 1182)
	assert_eq(a.registro.valor_de("abates por fonte"), "3, 6, 0, 0")
	assert_eq(a.registro.valor_de("dano por fonte"), "230.0, 770.0, 80.0, 0.0")
	assert_eq(a.registro.valor_de("unidades perdidas por linha"), "4, 4, 2")
	assert_eq(a.registro.valor_de("unidades perdidas por linha do inimigo"), "3, 5, 2")
