extends GutTest
# A tropa em marcha (#157). Decisões do John: #142, opção C ("O comando do jogador é inviolável [...]
# mesmo que tenha inimigo no caminho, a tropa vai para o local ordenado"), #143, opção B ("Chegando
# ao destino, a tropa ataca quem estiver dentro do seu raio") e #145, opção C ("andando, a tropa
# não para por inimigo nenhum"). Em marcha é a tropa em campo fora do ponto de defesa, inclusive a
# recém-comprada e mandada a um ponto, a caminho dele. Ela anda todo passo e está fora do combate (decidido no
# #156, opção A): não bloqueia, não ajuda, não revida, não atira; nenhum inimigo corpo a corpo a toma
# como presa ou para por ela; a torre continua atirando em quem passa por ela. Só o arqueiro inimigo
# atira nela, nas unidades em marcha no raio dele (#264; GDD v0.11, §7.3). Os arqueiros dela não param
# nem atiram em marcha: só atacam ao chegar (#280; GDD v0.11, §7.3 e §11.5; o "para e atira" de
# 12/12/2026 saiu). Flechas já no ar, dela ou contra ela, seguem o voo (GDD §11.7). Chegando
# (`TROPA_CHEGOU` na chamada N), ela é uma tropa parada como outra qualquer a partir da decisão de
# bloqueios da chamada N + 1 (a decisão vem antes do movimento no passo): bloqueia, ajuda e atira em
# quem estiver no raio, inclusive em quem ela soltou na ordem.
#
# Contas usadas abaixo. Rota 0 reta de (0,-25) a (0,-5): o ponto em s é (0; −25 + s); depois, a
# travessia até o portão (0,0). Infantaria e inimigo de teste: vida 100, ataque 10, defesa 0,
# intervalo 1 s (20 passos), raio 3, contato 1 u. Tropa e inimigo de velocidade 1 andam 0,05 u por
# passo. A ordem é dada entre duas chamadas: a tropa anda a partir da chamada seguinte, e x u de
# rota levam 20x chamadas (14 u: 280). As unidades andam no lugar delas no bloco, na mesma
# velocidade da tropa.

const Fabrica := preload("res://testes/apoio/fabrica.gd")
const TropaNoPonto := preload("res://testes/apoio/tropa_no_ponto.gd")
const Ajuda := preload("res://testes/apoio/ajuda.gd")

var partida: Partida


func before_each() -> void:
	partida = Partida.new(Fabrica.fase_de_teste())


func _ate_a_chamada(chamada: int) -> void:
	Ajuda.rodar(partida, chamada - partida.relogio.passo)


## Roda `p` até a chamada `ate` e devolve as chamadas em que a tropa `id` chegou.
func _chegadas(p: Partida, id: int, ate: int) -> Array[int]:
	var chamadas: Array[int] = []
	while p.relogio.passo < ate:
		p.avancar_passo()
		for evento in Ajuda.eventos_do_tipo(p.recolher_eventos(), Evento.Tipo.TROPA_CHEGOU):
			if evento.valor == id:
				chamadas.append(p.relogio.passo)
	return chamadas


## Nenhum vínculo com unidade da tropa, dos dois lados: sem alvo nas unidades dela; nenhum inimigo
## bloqueado por ela, com presa nela ou com ela no registro do bloqueio.
func _fora_do_combate(tropa: Tropa, contexto: String) -> void:
	var dela: Dictionary = {}
	for unidade in tropa.unidades:
		dela[unidade.id] = true
		assert_eq(unidade.alvo, 0, "unidade sem alvo (%s)" % contexto)
	for inimigo in partida.inimigos:
		assert_false(dela.has(inimigo.bloqueador), "ninguém bloqueado por ela (%s)" % contexto)
		assert_false(dela.has(inimigo.presa), "ninguém com presa nela (%s)" % contexto)
		assert_false(inimigo.ao_alcance_de.has(tropa.id), "fora do registro do bloqueio (%s)" % contexto)


## As flechas em voo com id maior que `desde` (as lançadas depois dele), como [alvo, lado].
func _flechas_depois_de(desde: int) -> Array:
	var novas: Array = []
	for flecha in partida.projeteis.em_voo:
		if flecha.id > desde:
			novas.append([flecha.alvo, flecha.lado_do_alvo])
	return novas


func _maior_id_de_flecha() -> int:
	var maior := 0
	for flecha in partida.projeteis.em_voo:
		maior = maxi(maior, flecha.id)
	return maior


func _soma(lista: Array[int]) -> int:
	var total := 0
	for valor in lista:
		total += valor
	return total


func _arqueiro(raio: float) -> FichaUnidade:
	var ficha := Fabrica.arqueiro()
	ficha.raio = raio
	return ficha


## Arqueiro inimigo de raio 7, intervalo 1,2 s (24 passos), flecha de 1 u por passo.
func _ficha_do_arqueiro_inimigo(velocidade: float = 1.0) -> FichaUnidade:
	var ficha := Fabrica.inimigo(velocidade)
	ficha.linha = FichaUnidade.Linha.ARQUEIRO
	ficha.a_distancia = true
	ficha.bloqueio = 0
	ficha.raio = 7.0
	ficha.intervalo = 1.2
	ficha.velocidade_do_projetil = 20.0
	return ficha


func test_a_infantaria_cruza_o_inimigo_sem_parar_e_chega_quando_chegaria_sem_ele() -> void:
	# Tropa de 2 infantarias em s = 19, (0,-6), mandada para s = 5, (0,-20): 14 u, chega na 280. O
	# inimigo nasce em s = 0 e sobe a rota no sentido contrário: os dois se cruzam perto da 140, em
	# s = 12. Ninguém bloqueia, ninguém toma presa, ninguém bate.
	var sem_inimigo := Partida.new(Fabrica.fase_de_teste())
	var sozinha := Fabrica.tropa_parada_na_rota_0(sem_inimigo, 19.0)
	assert_eq(sem_inimigo.mover_tropa(sozinha.id, Vector2(0, -20)), Recusa.NENHUMA)
	assert_eq(_chegadas(sem_inimigo, sozinha.id, 300), [280] as Array[int], "sem inimigo, chega na 280")
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 19.0)
	var inimigo := partida.criar_inimigo(Fabrica.inimigo(), 0)
	assert_eq(partida.mover_tropa(tropa.id, Vector2(0, -20)), Recusa.NENHUMA)
	for n in range(1, 281):
		var s_antes := inimigo.s
		var chegadas := _chegadas(partida, tropa.id, n)
		assert_almost_eq(tropa.posicao.s, 19.0 - 0.05 * n, 0.0001, "anda todo passo (chamada %d)" % n)
		assert_almost_eq(inimigo.s, s_antes + 0.05, 0.0001, "o inimigo anda todo passo (chamada %d)" % n)
		assert_eq(inimigo.bloqueador, 0, "chamada %d" % n)
		assert_false(inimigo.fora_da_rota, "chamada %d" % n)
		_fora_do_combate(tropa, "chamada %d" % n)
		assert_eq(chegadas, [280] as Array[int] if n == 280 else [] as Array[int], "chega na 280, como sem inimigo (chamada %d)" % n)
	assert_true(partida.tropas.esta_no_ponto(tropa))
	assert_eq(inimigo.vida, 100.0)
	for unidade in tropa.unidades:
		assert_eq(unidade.vida, 100.0)
	assert_eq(_soma(partida.registro.atacaram_sem_bloqueio_por_onda), 0)
	assert_eq(_soma(partida.registro.passaram_sem_bloqueio_por_onda), 0)


## Mudou em 15/12/2026, pedido do John (#280; GDD v0.11, §7.3 e §11.5): a tropa em marcha segue inteira
## até o destino sem atirar, e os arqueiros só atacam ao chegar. Antes (12/12/2026, #264), eles paravam e
## atiravam assim que um inimigo entrava no raio deles (as flechas saíam na 22), enquanto a tropa seguia.
## 2 arqueiros de raio 8 em s = 5, (0,-20), mandados para s = 19, (0,-6): 14 u, chegam na 280. Dois
## inimigos parados: um na rota dela em s = 14, (0,-11), a 9 u na hora da ordem (fora do raio), que ela
## atravessa; e um na rota 1, no fim dela, (-5,0), que fica a menos de 8 u da tropa no fim da marcha.
## Nenhuma flecha nasce enquanto ela anda, e os arqueiros andam com ela, no lugar deles no bloco.
## Chegando na 280, a espera deles está zerada: na decisão da 281 os dois ao alcance do ponto (o da rota
## 1, a √(25 + 36) ≈ 7,81 u, falta 5; o da rota dela, a 5 u, falta 11) recebem uma flecha cada (combate
## distribuído, #264): a 1ª vai no mais avançado, o da rota 1, e a 2ª no outro. As duas saem na 281.
func test_os_arqueiros_em_marcha_nao_atiram_nem_param_e_atiram_na_chamada_seguinte_a_chegada() -> void:
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 5.0, [_arqueiro(8.0), _arqueiro(8.0)])
	var na_rota := partida.criar_inimigo(Fabrica.inimigo(0.0), 0)
	na_rota.s = 14.0
	var na_outra := partida.criar_inimigo(Fabrica.inimigo(0.0), 1)
	na_outra.s = 20.0
	assert_eq(partida.mover_tropa(tropa.id, Vector2(0, -6)), Recusa.NENHUMA)
	for n in range(1, 281):
		var chegadas := _chegadas(partida, tropa.id, n)
		assert_almost_eq(tropa.posicao.s, 5.0 + 0.05 * n, 0.0001, "anda todo passo (chamada %d)" % n)
		Ajuda.assert_vetor(self, tropa.unidades[0].pos, Vector2(0.5, -20.0 + 0.05 * n))
		Ajuda.assert_vetor(self, tropa.unidades[1].pos, Vector2(-0.5, -20.0 + 0.05 * n))
		assert_eq(partida.projeteis.em_voo.size(), 0, "nenhuma flecha enquanto anda (chamada %d)" % n)
		_fora_do_combate(tropa, "chamada %d" % n)
		assert_eq(chegadas, [280] as Array[int] if n == 280 else [] as Array[int], "chamada %d" % n)
	assert_eq(na_rota.vida, 100.0)
	_ate_a_chamada(281)
	assert_eq(_flechas_depois_de(0), [[na_outra.id, FichaUnidade.Lado.INIMIGO], [na_rota.id, FichaUnidade.Lado.INIMIGO]], "as duas flechas saem na 281")
	assert_almost_eq(na_rota.s, 14.0, 0.0001)
	assert_eq(na_rota.presa, 0)


## Mudou em 12/12/2026, pedido do John (#264): antes o arqueiro inimigo não mirava na tropa em marcha e
## andava todo passo; depois mira e atira em unidade de tropa em marcha no raio dele. Tropa de 2
## infantarias em s = 5, unidades em (±0,5;-20), mandada para s = 19. O arqueiro nasce depois da ordem em
## s = 0, (0,-25), a 5,02 u delas, dentro do raio 7: na chamada 1 ele para e atira na mais próxima
## (empate, menor id).
func test_o_arqueiro_inimigo_mira_na_tropa_em_marcha_no_raio() -> void:
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 5.0)
	assert_eq(partida.mover_tropa(tropa.id, Vector2(0, -6)), Recusa.NENHUMA)
	var arqueiro := partida.criar_inimigo(_ficha_do_arqueiro_inimigo(), 0)
	_ate_a_chamada(1)
	assert_almost_eq(arqueiro.s, 0.0, 0.0001, "parou para atirar")
	assert_eq(_flechas_depois_de(0), [[tropa.unidades[0].id, FichaUnidade.Lado.JOGADOR]], "atira na unidade mais próxima (empate, menor id)")
	assert_false(partida.tropas.esta_no_ponto(tropa), "em marcha")


func test_o_inimigo_corpo_a_corpo_nao_toma_presa_na_tropa_em_marcha() -> void:
	# Decisão #64: o corpo a corpo livre toma como presa a unidade no raio dele (3 u). Tropa de 2
	# arqueiros de raio 0,5 (não bloqueiam, e só alcançariam um inimigo colado no ponto dela) em
	# s = 19, mandada para s = 5. Mudou em 15/12/2026, pedido do John (#280): voltam os 2 arqueiros de
	# antes de 12/12/2026 (#264 os trocou por infantarias, porque o arqueiro em marcha parava e atirava);
	# em marcha eles não atiram, nem com o inimigo colado. Inimigo parado em s = 12, (0,-13), a cerca
	# de 7 u na hora da ordem: a tropa passa por cima dele, com as unidades a 0,5 u, e ele não toma
	# presa, não sai do caminho e não conta em "atacaram sem bloqueio".
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 19.0, [_arqueiro(0.5), _arqueiro(0.5)])
	var inimigo := partida.criar_inimigo(Fabrica.inimigo(0.0), 0)
	inimigo.s = 12.0
	assert_eq(partida.mover_tropa(tropa.id, Vector2(0, -20)), Recusa.NENHUMA)
	var mais_perto := INF
	for n in range(1, 281):
		_ate_a_chamada(n)
		mais_perto = minf(mais_perto, tropa.unidades[0].pos.distance_to(partida.mapa.ponto_do(inimigo)))
		assert_eq(inimigo.presa, 0, "chamada %d" % n)
		assert_false(inimigo.fora_da_rota, "não sai do caminho (chamada %d)" % n)
		assert_almost_eq(tropa.posicao.s, 19.0 - 0.05 * n, 0.0001, "chamada %d" % n)
		assert_eq(partida.projeteis.em_voo.size(), 0, "chamada %d" % n)
	assert_lt(mais_perto, 0.51, "as unidades passaram a 0,5 u dele")
	assert_eq(_soma(partida.registro.atacaram_sem_bloqueio_por_onda), 0)
	assert_eq(inimigo.vida, 100.0)
	for unidade in tropa.unidades:
		assert_eq(unidade.vida, 100.0)


func test_na_ordem_o_bloqueado_fica_livre_e_anda_e_a_tropa_que_lutava_anda_todo_passo() -> void:
	# Tropa de 2 infantarias em s = 10 e o inimigo nascido em s = 0: bloqueado na 141, em s = 7,
	# pela 1ª; a 2ª ajuda; golpes na 181 (test_bloqueio.gd). Depois da 181, com as duas unidades
	# com alvo e encostadas nele, ordem para s = 1, (0,-24), rota acima, através dele: 9 u, chega na
	# 181 + 180 = 361. Na 182 ele já anda, e ela também, todo passo, sem voltar a lutar.
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0)
	var inimigo := partida.criar_inimigo(Fabrica.inimigo(), 0)
	_ate_a_chamada(181)
	assert_eq(inimigo.bloqueador, tropa.unidades[0].id)
	assert_eq(tropa.unidades[1].alvo, inimigo.id)
	assert_eq(inimigo.vida, 80.0)
	assert_eq(partida.mover_tropa(tropa.id, Vector2(0, -24)), Recusa.NENHUMA)
	_fora_do_combate(tropa, "na hora da ordem")
	for n in range(182, 362):
		var chegadas := _chegadas(partida, tropa.id, n)
		assert_almost_eq(inimigo.s, 7.0 + 0.05 * (n - 181), 0.0001, "ele anda (chamada %d)" % n)
		assert_almost_eq(tropa.posicao.s, 10.0 - 0.05 * (n - 181), 0.0001, "ela anda (chamada %d)" % n)
		_fora_do_combate(tropa, "chamada %d" % n)
		assert_eq(chegadas, [361] as Array[int] if n == 361 else [] as Array[int], "chamada %d" % n)
	assert_eq(inimigo.vida, 80.0, "ninguém bate depois da ordem")
	assert_eq(tropa.unidades[0].vida, 90.0)


func test_a_flecha_que_os_arqueiros_dela_lancaram_antes_da_ordem_acerta() -> void:
	# 2 arqueiros de raio 7 em s = 10, (±0,5;-15), e o inimigo parado em s = 5, (0,-20), a 5,02 u:
	# as duas flechas saem na 1 e chegam na 6 (test_arqueiros_do_jogador.gd). Ordem depois da 1
	# para s = 19, para longe dele: as flechas acertam na 6 e nenhuma outra sai.
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0, [_arqueiro(7.0), _arqueiro(7.0)])
	var inimigo := partida.criar_inimigo(Fabrica.inimigo(0.0), 0)
	inimigo.s = 5.0
	_ate_a_chamada(1)
	assert_eq(partida.projeteis.em_voo.size(), 2, "lançadas na 1")
	var ultima := _maior_id_de_flecha()
	assert_eq(partida.mover_tropa(tropa.id, Vector2(0, -6)), Recusa.NENHUMA)
	_ate_a_chamada(5)
	assert_eq(inimigo.vida, 100.0)
	_ate_a_chamada(6)
	assert_eq(inimigo.vida, 80.0, "as duas acertam na 6")
	assert_eq(partida.registro.dano_por_fonte[Fonte.Tipo.ARQUEIRO], 20.0)
	# Mudou em 15/12/2026, pedido do John (#280; GDD v0.11, §7.3): em marcha os arqueiros não atiram,
	# nem com o inimigo ainda no raio deles (7 u) e a espera zerada, na 21. Antes (12/12/2026, #264),
	# paravam e atiravam de novo na 21. Ela anda 9 u e chega na 181, em s = 19, a 14 u dele, fora do
	# raio: nenhuma outra flecha sai, nem na marcha nem depois.
	for n in range(7, 200):
		_ate_a_chamada(n)
		assert_eq(_flechas_depois_de(ultima), [], "nenhuma outra (chamada %d)" % n)
	assert_eq(inimigo.vida, 80.0)


func test_a_flecha_inimiga_que_ja_voava_contra_ela_acerta_e_a_morte_conta_na_perda() -> void:
	# Arqueiro inimigo parado em s = 5, (0,-20), e tropa de 2 infantarias de vida 10 em s = 10,
	# unidades em (±0,5;-15), a 5,02 u dele: ele atira na 1, na 1ª (empate, menor id). Ordem
	# depois da 1 para s = 19, para longe dele: a unidade se afasta 0,05 por chamada, e a flecha (1 u
	# por passo) faltando 4,02, 3,07, 2,12, 1,17 e 0,22 depois das chamadas 1 a 5 chega na 6 e a mata.
	# A morte conta na perda como sempre (linha infantaria; linha do inimigo, arqueiro; retorno de 15%
	# de 70, 11).
	var fraca := Fabrica.infantaria()
	fraca.vida = 10.0
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0, [fraca, fraca])
	var primeira := tropa.unidades[0]
	var arqueiro := partida.criar_inimigo(_ficha_do_arqueiro_inimigo(0.0), 0)
	arqueiro.s = 5.0
	_ate_a_chamada(1)
	assert_eq(_flechas_depois_de(0), [[primeira.id, FichaUnidade.Lado.JOGADOR]])
	assert_eq(partida.mover_tropa(tropa.id, Vector2(0, -6)), Recusa.NENHUMA)
	var retorno := partida.registro.comida_por_retorno
	_ate_a_chamada(5)
	assert_true(tropa.unidades.has(primeira))
	_ate_a_chamada(6)
	assert_false(tropa.unidades.has(primeira), "a flecha da 1 a mata na 6")
	assert_eq(partida.registro.unidades_perdidas_por_linha, [1, 0, 0] as Array[int])
	assert_eq(partida.registro.unidades_perdidas_por_linha_do_inimigo, [0, 1, 0] as Array[int])
	assert_eq(partida.registro.comida_por_retorno - retorno, 11)
	# Mudou em 12/12/2026, pedido do John (#264): antes nenhuma outra flecha saía contra a tropa em marcha;
	# depois o arqueiro mira tropa em marcha no raio dele, e a segunda flecha sai na 25 (intervalo 24).
	_ate_a_chamada(24)
	assert_eq(partida.projeteis.em_voo.size(), 0, "nenhuma antes do intervalo")
	_ate_a_chamada(25)
	assert_eq(partida.projeteis.em_voo.size(), 1, "a segunda sai na 25, com ela em marcha no raio")


func test_chegando_ela_bloqueia_na_chamada_seguinte_o_inimigo_que_soltou() -> void:
	# Tropa de 2 infantarias em s = 10 e o inimigo parado em s = 7, (0,-18): bloqueado na 1 pela 1ª
	# (a √9,25 ≈ 3,04 u; empate, menor id). Ordem depois da 1 para s = 9, (0,-16), na direção dele: 1
	# u, chega na 21. Andando, com ele a menos de 3 u, ela não o bloqueia e ele não a toma como presa.
	# Na decisão da 22 ela está parada no ponto, a 2 u a pé dele, e o bloqueia de novo (#143: ataca
	# quem estiver no raio, inclusive quem soltou): a 1ª, de novo, por empate e menor id.
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0)
	var inimigo := partida.criar_inimigo(Fabrica.inimigo(0.0), 0)
	inimigo.s = 7.0
	_ate_a_chamada(1)
	assert_eq(inimigo.bloqueador, tropa.unidades[0].id)
	assert_eq(partida.mover_tropa(tropa.id, Vector2(0, -16)), Recusa.NENHUMA)
	for n in range(2, 22):
		var chegadas := _chegadas(partida, tropa.id, n)
		assert_eq(inimigo.bloqueador, 0, "chamada %d" % n)
		assert_eq(inimigo.presa, 0, "chamada %d" % n)
		_fora_do_combate(tropa, "chamada %d" % n)
		assert_eq(chegadas, [21] as Array[int] if n == 21 else [] as Array[int], "chega na 21 (chamada %d)" % n)
	_ate_a_chamada(22)
	assert_eq(inimigo.bloqueador, tropa.unidades[0].id, "bloqueado de novo na 22")
	assert_eq(tropa.unidades[1].alvo, inimigo.id, "e a 2ª ajuda")


func test_duas_ordens_seguidas_ela_segue_para_o_ultimo_destino_sem_parar() -> void:
	# Tropa de 2 infantarias em s = 19 mandada para s = 5; o inimigo nasce em s = 0, rota acima. Depois
	# da 100 (ela em s = 14, ele em s = 5, a 9 u), outra ordem, para s = 1, (0,-24): 13 u, chega na
	# 100 + 260 = 360. Os dois se cruzam perto da 190, e ela não para.
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 19.0)
	var inimigo := partida.criar_inimigo(Fabrica.inimigo(), 0)
	assert_eq(partida.mover_tropa(tropa.id, Vector2(0, -20)), Recusa.NENHUMA)
	_ate_a_chamada(100)
	assert_almost_eq(tropa.posicao.s, 14.0, 0.0001)
	assert_eq(partida.mover_tropa(tropa.id, Vector2(0, -24)), Recusa.NENHUMA)
	assert_almost_eq(tropa.ponto_de_defesa.s, 1.0, 0.0001)
	for n in range(101, 361):
		var chegadas := _chegadas(partida, tropa.id, n)
		assert_almost_eq(tropa.posicao.s, 14.0 - 0.05 * (n - 100), 0.0001, "chamada %d" % n)
		_fora_do_combate(tropa, "chamada %d" % n)
		assert_eq(chegadas, [360] as Array[int] if n == 360 else [] as Array[int], "chamada %d" % n)
	assert_eq(inimigo.vida, 100.0)


## A tropa parada de 2 infantarias e 1 arqueiro de raio 7 em s = 10 e um inimigo de vida 1000
## nascido em s = 0; com `outra`, uma tropa igual em s = 19, criada depois, mandada para s = 1
## (18 u, chega na 360), que cruza o ponto da parada e o inimigo no meio do combate.
func _cena_da_parada(com_outra: bool) -> Array:
	var p := Partida.new(Fabrica.fase_de_teste())
	var mista := Fabrica.lista([Fabrica.infantaria(), Fabrica.infantaria(), _arqueiro(7.0)])
	var parada := Fabrica.tropa_parada(p, mista, Posicao.na_rota(0, 10.0))
	var ficha := Fabrica.inimigo()
	ficha.vida = 1000.0
	var inimigo := p.criar_inimigo(ficha, 0)
	var outra: Tropa = null
	if com_outra:
		# Mudou em 15/12/2026, pedido do John (#280): a que passa volta a ter a mesma composição da parada,
		# com arqueiro, que em marcha não atira. De 12/12/2026 (#264) até aqui era só de infantarias,
		# porque o arqueiro em marcha parava e atirava.
		outra = Fabrica.tropa_parada(p, mista, Posicao.na_rota(0, 19.0))
		assert_eq(p.mover_tropa(outra.id, Vector2(0, -24)), Recusa.NENHUMA)
	return [p, parada, inimigo, outra]


func test_a_tropa_parada_luta_igual_com_outra_passando_em_marcha() -> void:
	# A mesma cena com e sem a tropa em marcha, passo a passo até a chegada dela: o inimigo, as
	# unidades da parada e as flechas são os mesmos.
	var sem: Array = _cena_da_parada(false)
	var com: Array = _cena_da_parada(true)
	partida = com[0]
	var p_sem: Partida = sem[0]
	var parada_sem: Tropa = sem[1]
	var parada_com: Tropa = com[1]
	var inimigo_sem: Inimigo = sem[2]
	var inimigo_com: Inimigo = com[2]
	var outra: Tropa = com[3]
	var bloqueado := 0
	for n in range(1, 361):
		p_sem.avancar_passo()
		var chegadas := _chegadas(partida, outra.id, n)
		var contexto := "chamada %d" % n
		assert_eq([inimigo_com.s, inimigo_com.vida, inimigo_com.bloqueador, inimigo_com.presa], [inimigo_sem.s, inimigo_sem.vida, inimigo_sem.bloqueador, inimigo_sem.presa], contexto)
		for i in parada_com.unidades.size():
			var u_com := parada_com.unidades[i]
			var u_sem := parada_sem.unidades[i]
			assert_eq([u_com.pos, u_com.vida, u_com.alvo, u_com.espera], [u_sem.pos, u_sem.vida, u_sem.alvo, u_sem.espera], contexto)
		assert_eq(partida.projeteis.em_voo.size(), p_sem.projeteis.em_voo.size(), contexto)
		assert_almost_eq(outra.posicao.s, 19.0 - 0.05 * n, 0.0001, contexto)
		_fora_do_combate(outra, contexto)
		assert_eq(chegadas, [360] as Array[int] if n == 360 else [] as Array[int], contexto)
		if inimigo_com.bloqueador != 0:
			bloqueado += 1
	assert_gt(bloqueado, 100, "a parada bloqueou o inimigo")
	assert_gt(partida.registro.dano_por_fonte[Fonte.Tipo.ARQUEIRO], 0.0, "e o arqueiro dela atirou")


func test_a_recem_comprada_passa_pelos_inimigos_perto_do_portao_e_chega_ao_ponto() -> void:
	# Comprada e mandada para s = 10, (0,-15) (até o #252, comprada para lá pela regra que escolhia
	# antes o ponto das próximas compras). A tropa nasce no portão e anda até lá: 5 u da travessia e 10
	# de rota, 300 chamadas. Dois inimigos parados no caminho, em s = 17 e 18, (0,-8) e (0,-7). Ela
	# passa por eles sem lutar e chega na 300, como sem eles; do ponto, eles ficam a mais de 3 u a pé.
	var sem_inimigos := Partida.new(Fabrica.fase_de_teste())
	assert_eq(TropaNoPonto.comprar_e_mandar(sem_inimigos, Fabrica.duas_infantarias(), Vector2(0, -15)), Recusa.NENHUMA)
	assert_eq(_chegadas(sem_inimigos, sem_inimigos.tropas.em_campo[0].id, 320), [300] as Array[int])
	var perto: Array[Inimigo] = []
	for s in [17.0, 18.0]:
		var inimigo := partida.criar_inimigo(Fabrica.inimigo(0.0), 0)
		inimigo.s = s
		perto.append(inimigo)
	assert_eq(TropaNoPonto.comprar_e_mandar(partida, Fabrica.duas_infantarias(), Vector2(0, -15)), Recusa.NENHUMA)
	var tropa := partida.tropas.em_campo[0]
	for n in range(1, 301):
		var chegadas := _chegadas(partida, tropa.id, n)
		_fora_do_combate(tropa, "chamada %d" % n)
		assert_eq(chegadas, [300] as Array[int] if n == 300 else [] as Array[int], "chamada %d" % n)
	assert_true(partida.tropas.esta_no_ponto(tropa))
	_ate_a_chamada(320)
	for inimigo in perto:
		assert_eq(inimigo.vida, 100.0)
		assert_eq(inimigo.bloqueador, 0)
	assert_eq(_soma(partida.registro.atacaram_sem_bloqueio_por_onda), 0)


func test_a_espera_continua_contando_em_marcha_e_quem_bateu_nao_bate_de_novo_antes_do_intervalo() -> void:
	# GDD §11.5: a ordem não mexe na espera. Tropa de 2 infantarias em s = 10 e o inimigo parado em
	# s = 7, (0,-18): bloqueado na 1, as duas encostam e batem na 41 (ele fica com 80; espera delas,
	# 20). Ordem depois da 41 para s = 9,9, (0,-15,1): 0,1 u, chega na 43; na 44 ela o bloqueia de
	# novo e as duas voltam a encostar logo, mas só batem quando a espera zera, na 61.
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0)
	var inimigo := partida.criar_inimigo(Fabrica.inimigo(0.0), 0)
	inimigo.s = 7.0
	_ate_a_chamada(41)
	assert_eq(inimigo.vida, 80.0, "as duas batem na 41")
	assert_eq(tropa.unidades[0].espera, 20)
	assert_eq(partida.mover_tropa(tropa.id, Vector2(0, -15.1)), Recusa.NENHUMA)
	assert_eq(_chegadas(partida, tropa.id, 43), [43] as Array[int])
	assert_eq(tropa.unidades[0].espera, 18, "contou nos dois passos da marcha")
	_ate_a_chamada(44)
	assert_true(tropa.unidades[0].alvo == inimigo.id and tropa.unidades[1].alvo == inimigo.id, "de novo em combate na 44")
	_ate_a_chamada(60)
	for unidade in tropa.unidades:
		assert_true(MedidasDoPasso.em_contato(partida.fase, unidade, partida.mapa.ponto_do(inimigo)), "encostada antes da 60")
	assert_eq(inimigo.vida, 80.0, "não batem antes do intervalo")
	_ate_a_chamada(61)
	assert_eq(inimigo.vida, 60.0, "batem na 61")


## Revisão da N16: a cena do registro do bloqueio com o inimigo preso por OUTRA tropa. A, de 2
## arqueiros de raio 7, parada em s = 10; B, de 2 infantarias imortais, parada em s = 14. O inimigo
## E (imortal, de raio 0,1 para não tomar presa nos arqueiros) nasce em s = 0: entra no alcance de
## A (7 u a pé) na 61 e é bloqueado por B na 221, em s = 11. Bloqueado, ele não é acompanhado pelo
## registro, e A continua em `ao_alcance_de` dele.
func _cena_do_bloqueado_por_outra() -> Array:
	var a := Fabrica.tropa_parada_na_rota_0(partida, 10.0, [_arqueiro(7.0), _arqueiro(7.0)])
	var imortal := Fabrica.infantaria()
	imortal.vida = 1000000.0
	var b := Fabrica.tropa_parada_na_rota_0(partida, 14.0, [imortal, imortal])
	var ficha := Fabrica.inimigo()
	ficha.vida = 1000000.0
	ficha.raio = 0.1
	var e := partida.criar_inimigo(ficha, 0)
	_ate_a_chamada(221)
	assert_true(b.unidades.map(func(u: Unidade) -> int: return u.id).has(e.bloqueador), "B o bloqueia na 221")
	assert_eq(e.ao_alcance_de, [a.id] as Array[int], "A o tem no alcance desde a 61")
	return [a, b, e]


func test_a_ordem_tira_a_tropa_do_registro_do_bloqueio_de_quem_outra_tropa_bloqueia() -> void:
	# A ordem manda A para a rota 1, s = 10, (-15,0), longe de E; ela chega por volta da 820. Depois
	# da 900, B é mandada para a rota 2: na 901 E fica livre, fora do alcance de A e mais perto do
	# portão que o ponto dela (falta 14 contra 15). Tropa mandada andar não conta passagem
	# (`Passagens`): E nunca passou por A parada. Antes da correção, A sobrava em `ao_alcance_de` e
	# contava 1 em "passaram sem bloqueio" na 901.
	var cena := _cena_do_bloqueado_por_outra()
	var a: Tropa = cena[0]
	var b: Tropa = cena[1]
	var e: Inimigo = cena[2]
	assert_eq(partida.mover_tropa(a.id, Vector2(-15, 0)), Recusa.NENHUMA)
	assert_eq(e.ao_alcance_de, [] as Array[int], "a ordem a tira do registro na hora")
	_ate_a_chamada(900)
	assert_true(partida.tropas.esta_no_ponto(a), "A chegou")
	assert_ne(e.bloqueador, 0)
	assert_eq(partida.mover_tropa(b.id, Vector2(25, -5)), Recusa.NENHUMA)
	_ate_a_chamada(1100)
	assert_eq(e.bloqueador, 0, "livre desde a 901")
	assert_gt(e.s, 11.0, "e andando")
	assert_eq(_soma(partida.registro.passaram_sem_bloqueio_por_onda), 0)


func test_a_tropa_eliminada_sai_do_registro_do_bloqueio_de_quem_outra_tropa_bloqueia() -> void:
	# A mesma cena; depois da 221, as unidades de A ficam sem vida e ela sai de campo na 222.
	var cena := _cena_do_bloqueado_por_outra()
	var a: Tropa = cena[0]
	var e: Inimigo = cena[2]
	for unidade in a.unidades:
		unidade.vida = 0.0
	_ate_a_chamada(222)
	assert_false(partida.tropas.em_campo.has(a))
	assert_eq(e.ao_alcance_de, [] as Array[int], "não sobra o id dela")


## Torre no ponto 1, (10,-10), raio 12, e um inimigo de vida 100 nascido em s = 0; com `tropa`,
## uma tropa de 2 infantarias em s = 19, criada depois dele, mandada para s = 1 (18 u, chega na 360).
## O inimigo entra no raio da torre perto de s = 8,4 e cruza a tropa perto da 190, em s = 9,5,
## dentro do raio.
func _cena_da_torre(com_tropa: bool) -> Array:
	var p := Partida.new(Fabrica.fase_de_teste())
	assert_eq(p.construir_torre(1), Recusa.NENHUMA)
	var inimigo := p.criar_inimigo(Fabrica.inimigo(), 0)
	var tropa: Tropa = null
	if com_tropa:
		tropa = Fabrica.tropa_parada_na_rota_0(p, 19.0)
		assert_eq(p.mover_tropa(tropa.id, Vector2(0, -24)), Recusa.NENHUMA)
	return [p, inimigo, tropa]


func test_a_torre_atira_igual_no_inimigo_que_cruza_a_tropa_em_marcha() -> void:
	# Decisão #156 (opção A), nas palavras do John: "A torre é exceção: ela continua atacando
	# enquanto a tropa está passando, mesmo que seja por outra tropa, só do jogador." A mesma cena
	# com e sem a tropa, passo a passo: a trava e a mira da torre, as flechas, a vida do inimigo e o
	# abate são os mesmos; a tropa não muda nada.
	var sem: Array = _cena_da_torre(false)
	var com: Array = _cena_da_torre(true)
	partida = com[0]
	var p_sem: Partida = sem[0]
	var inimigo_sem: Inimigo = sem[1]
	var inimigo_com: Inimigo = com[1]
	var tropa: Tropa = com[2]
	var torre_sem: Torre = p_sem.torres.no_ponto(1)
	var torre_com: Torre = partida.torres.no_ponto(1)
	var cruzou := false
	for n in range(1, 361):
		p_sem.avancar_passo()
		partida.avancar_passo()
		var contexto := "chamada %d" % n
		assert_eq([torre_com.alvo, torre_com.na_mira, torre_com.espera], [torre_sem.alvo, torre_sem.na_mira, torre_sem.espera], contexto)
		assert_eq(partida.projeteis.em_voo.size(), p_sem.projeteis.em_voo.size(), contexto)
		assert_eq(partida.inimigos.has(inimigo_com), p_sem.inimigos.has(inimigo_sem), contexto)
		if partida.inimigos.has(inimigo_com):
			assert_eq([inimigo_com.s, inimigo_com.vida], [inimigo_sem.s, inimigo_sem.vida], contexto)
			if tropa.unidades[0].pos.distance_to(partida.mapa.ponto_do(inimigo_com)) < 1.0 and torre_com.alvo == inimigo_com.id:
				cruzou = true
		_fora_do_combate(tropa, contexto)
	assert_true(cruzou, "ele cruzou a tropa com a torre travada nele")
	assert_false(partida.inimigos.has(inimigo_com), "a torre o matou")
	assert_eq(partida.registro.abates_por_fonte[Fonte.Tipo.TORRE], 1)
	assert_eq(partida.registro.abates_por_fonte, p_sem.registro.abates_por_fonte)


func test_a_tropa_que_fica_vazia_em_marcha_pelas_flechas_que_ja_voavam_sai_de_campo() -> void:
	# Tropa de 1 infantaria de vida 10 em s = 10, no centro do bloco, (0,-15), e um arqueiro inimigo
	# parado em s = 5, (0,-20), a 5 u: ele atira na 1. Ordem depois da 1 para s = 19: a unidade se
	# afasta 0,05 por chamada e a flecha, faltando 4, 3,05, 2,1, 1,15 e 0,2 depois das chamadas 1 a 5,
	# chega na 6 e a mata. A tropa fica vazia em marcha: sai de campo na 6 (`TROPA_ELIMINADA`), nunca
	# chega, e a perda e o retorno (15% de 70, 11) entram como sempre.
	var fraca := Fabrica.infantaria()
	fraca.vida = 10.0
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0, [fraca])
	var arqueiro := partida.criar_inimigo(_ficha_do_arqueiro_inimigo(0.0), 0)
	arqueiro.s = 5.0
	var eventos: Array[Evento] = []
	Ajuda.rodar_recolhendo(partida, 1, eventos)
	assert_eq(partida.projeteis.em_voo.size(), 1)
	assert_eq(partida.mover_tropa(tropa.id, Vector2(0, -6)), Recusa.NENHUMA)
	var retorno := partida.registro.comida_por_retorno
	Ajuda.rodar_recolhendo(partida, 4, eventos)
	assert_true(partida.tropas.em_campo.has(tropa), "na 5 ainda em campo")
	Ajuda.rodar_recolhendo(partida, 1, eventos)
	assert_false(partida.tropas.em_campo.has(tropa), "sai de campo na 6")
	var eliminadas := Ajuda.eventos_do_tipo(eventos, Evento.Tipo.TROPA_ELIMINADA)
	assert_eq(eliminadas.map(func(e: Evento) -> int: return e.valor), [tropa.id], "TROPA_ELIMINADA dela")
	assert_eq(Ajuda.eventos_do_tipo(eventos, Evento.Tipo.UNIDADE_MORREU).size(), 1)
	assert_eq(partida.registro.unidades_perdidas_por_linha, [1, 0, 0] as Array[int])
	assert_eq(partida.registro.unidades_perdidas_por_linha_do_inimigo, [0, 1, 0] as Array[int])
	assert_eq(partida.registro.comida_por_retorno - retorno, 11)
	Ajuda.rodar_recolhendo(partida, 300, eventos)
	assert_eq(Ajuda.eventos_do_tipo(eventos, Evento.Tipo.TROPA_CHEGOU).size(), 0, "nunca chega")


func test_ordem_a_menos_de_um_passo_fica_um_passo_fora_do_combate() -> void:
	# Tropa de 2 infantarias em s = 10 e o inimigo nascido em s = 0: bloqueado na 141, em s = 7,
	# golpes na 181. Ordem depois da 181 para s = 10,02, (0;-14,98): 0,02 u, mais que a folga da
	# chegada e menos que os 0,05 que ela anda num passo. Na 182 a decisão a vê em marcha: ele fica
	# livre e anda para s = 7,05, e ela chega (`TROPA_CHEGOU` na 182). Na 183 ela está parada, ele a
	# 2,97 u a pé do ponto: bloqueado de novo, não anda mais.
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0)
	var inimigo := partida.criar_inimigo(Fabrica.inimigo(), 0)
	_ate_a_chamada(181)
	assert_eq(inimigo.bloqueador, tropa.unidades[0].id)
	assert_eq(partida.mover_tropa(tropa.id, Vector2(0, -14.98)), Recusa.NENHUMA)
	assert_almost_eq(tropa.ponto_de_defesa.s, 10.02, 0.0001)
	assert_false(partida.tropas.esta_no_ponto(tropa))
	assert_eq(_chegadas(partida, tropa.id, 182), [182] as Array[int], "chega na 182")
	assert_eq(inimigo.bloqueador, 0, "livre na 182")
	assert_almost_eq(inimigo.s, 7.05, 0.0001, "e anda na 182")
	_fora_do_combate(tropa, "chamada 182")
	_ate_a_chamada(183)
	assert_true(tropa.unidades.map(func(u: Unidade) -> int: return u.id).has(inimigo.bloqueador), "bloqueado de novo na 183")
	assert_almost_eq(inimigo.s, 7.05, 0.0001, "não anda na 183")
	_ate_a_chamada(200)
	assert_almost_eq(inimigo.s, 7.05, 0.0001)


func test_o_inimigo_bloqueado_fora_do_caminho_por_unidade_dela_volta_a_rota_depois_da_ordem() -> void:
	# A cena do revide de test_excedente_ataca.gd: duas infantarias de velocidade 0 postas à mão em
	# (0,-21) e (0,8;-21), da tropa parada em s = 10, e o inimigo (vida 1000) nascido em s = 0. Na 21,
	# em s = 1, (0,-24), ele toma a 1ª como presa e sai do caminho; encosta nela em (0,-22) na 60,
	# quando ela revida e passa a bloqueá-lo, fora do caminho. Ordem depois da 60 para s = 19 (as
	# unidades de velocidade 0 não saem do lugar, e a tropa não anda: fica em marcha). Na 61 ele
	# fica livre e sem presa e volta em linha reta ao ponto do caminho, 2 u: chega lá na 100 e volta
	# ao caminho; da 101 em diante segue a rota, 0,05 por passo, passando pelas unidades dela.
	# Mudou em 21/12/2026, pedido do John (a tropa atacada defende: quem tem de presa uma unidade dela é
	# alcançado a até 8 u do ponto): para só o revide valer, a tropa fica parada em s = 18, a 14 u das
	# unidades (antes s = 10). O resto da cena não muda.
	var parada := Fabrica.infantaria()
	parada.velocidade = 0.0
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 18.0, [parada, parada])
	var primeira := tropa.unidades[0]
	primeira.pos = Vector2(0, -21)
	tropa.unidades[1].pos = Vector2(0.8, -21)
	var ficha := Fabrica.inimigo()
	ficha.vida = 1000.0
	var inimigo := partida.criar_inimigo(ficha, 0)
	_ate_a_chamada(60)
	assert_eq(inimigo.bloqueador, primeira.id, "bloqueado fora do caminho pela 1ª")
	assert_true(inimigo.fora_da_rota)
	Ajuda.assert_vetor(self, inimigo.pos, Vector2(0, -22))
	assert_eq(partida.mover_tropa(tropa.id, Vector2(0, -6)), Recusa.NENHUMA)
	assert_eq(inimigo.bloqueador, 0, "a ordem o solta")
	for n in range(61, 100):
		_ate_a_chamada(n)
		assert_eq(inimigo.bloqueador, 0, "chamada %d" % n)
		assert_eq(inimigo.presa, 0, "chamada %d" % n)
		assert_true(inimigo.fora_da_rota, "voltando (chamada %d)" % n)
		Ajuda.assert_vetor(self, inimigo.pos, Vector2(0, -22 - 0.05 * (n - 60)))
	_ate_a_chamada(100)
	assert_false(inimigo.fora_da_rota, "de volta ao caminho na 100")
	assert_almost_eq(inimigo.s, 1.0, 0.0001)
	for n in range(101, 141):
		_ate_a_chamada(n)
		assert_almost_eq(inimigo.s, 1.0 + 0.05 * (n - 100), 0.0001, "segue a rota (chamada %d)" % n)
		_fora_do_combate(tropa, "chamada %d" % n)
