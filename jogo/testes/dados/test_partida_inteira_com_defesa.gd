extends GutTest
# A praia de Troia inteira, do começo ao fim, com defesa de verdade e só pelos comandos da `Partida`
# (R1, #118; desenho do Marco 1, seção 12). Não fixa quem ganha nem número de balanceamento: fixa
# que a partida termina, sem erro, que duas execuções (o roteiro e o replay da lista de comandos
# dele) são iguais e que o registro é coerente. Lê os `.tres` da fase, por isso mora em `testes/dados`.
# Mudou no #202: o fluxo roda na fase de ensaio (`FaseDeEnsaio`, a praia com vidas que não acabam),
# para atravessar as dez ondas qualquer que seja o equilíbrio; quem ganha na fase real é a âncora do
# fim do arquivo.

const Ajuda := preload("res://testes/apoio/ajuda.gd")
const Roteiro := preload("res://testes/apoio/roteiro.gd")
const FaseDeEnsaio := preload("res://testes/apoio/fase_de_ensaio.gd")
const TropaNoPonto := preload("res://testes/apoio/tropa_no_ponto.gd")

const LIMITE_DE_PASSOS := 30000
## A primeira onda é chamada aos 30 s, com as tropas já a caminho dos pontos.
const PASSO_DA_PRIMEIRA_ONDA := 600
## O roteiro olha o saldo e gasta a cada 5 s de partida.
const GASTAR_A_CADA := 100
## Para onde vai a tropa da ordem de movimento, se ela já não defende nessa rota (a rota C).
const ROTA_DA_ORDEM := 2
## As tropas compradas e mandadas na montagem da defesa: duas por rota do começo.
const TROPAS_DA_MONTAGEM := 4
# O resto do roteiro (onde ficam as tropas, ondas antecipadas, a ordem de movimento, as torres) é comum com o
# teste da tela e mora em `Roteiro`.


## O que uma partida jogada deixou para os testes conferirem.
class Jogada:
	var partida: Partida
	## O que foi visto passo a passo, por fora do registro.
	var conferencia := Roteiro.Conferencia.new()
	## O estado no passo em que cada onda começou, para comparar com o replay.
	var resumos: Array[String] = []
	## Da tropa mandada de uma rota para outra: o passo da ordem, o da chegada e quantos passos da
	## marcha ela ficou sem andar.
	var passo_da_ordem := -1
	var chegou := -1
	## Quem recebeu a ordem e para onde (`Roteiro.escolher_a_ordem`); nula até a onda da ordem.
	var ordem: Roteiro.OrdemDeMovimento
	var sem_andar := 0
	## Passo em que a tropa da ordem morreu no caminho; -1 se não morreu em marcha.
	var morreu_em_marcha := -1
	## Vida que as unidades dela perderam na marcha, e em quantos passos isso aconteceu sem nenhuma
	## flecha no ar contra ela no começo do passo (#156: em marcha ela não é atacada corpo a corpo).
	## Mudou em 12/12/2026, pedido do John (#264): desde a parte 1 o arqueiro inimigo mira tropa em
	## marcha; antes contava só a flecha que já estava no ar na hora da ordem, depois qualquer flecha no
	## ar contra ela no começo do passo.
	var vida_perdida_em_marcha := 0.0
	var perdas_sem_flecha_da_ordem := 0
	var milissegundos := 0


## As partidas custam segundos: cada uma roda uma vez só no arquivo, no primeiro teste que a pede
## (um erro do motor ou `push_error` nela reprova esse teste).
static var _com_defesa: Jogada
static var _replay: Partida
static var _resumos_do_replay: Array[String] = []
static var _sem_defesa: Jogada


func after_all() -> void:
	_com_defesa = null
	_replay = null
	_resumos_do_replay = []
	_sem_defesa = null


func _inf() -> FichaUnidade:
	return Catalogo.unidade(&"infantaria")


func _arq() -> FichaUnidade:
	return Catalogo.unidade(&"arqueiro")


func _lista(fichas: Array) -> Array[FichaUnidade]:
	var lista: Array[FichaUnidade] = []
	lista.assign(fichas)
	return lista


## A primeira torre (300 dos 500 de Ouro) e, nas rotas do começo, uma tropa de 3 infantarias na frente
## e uma de 2 arqueiros atrás (620 dos 700 de Comida); o reforço fica no preset 1. Mudou no #208: antes
## as três torres e as tropas nas três rotas (900 de Ouro e 930 de Comida, dos 1000 de cada).
## Mudou no #250: antes a primeira torre só construída (300 dos 500 de Ouro); depois construída e evoluída
## `Roteiro.EVOLUCOES_DA_PRIMEIRA_TORRE` vezes (750, todo o Ouro inicial), e a segunda torre fica recusada
## por falta de Ouro até os abates pagarem. As tropas, 620 dos 1050 de Comida.
## Mudou no #252: antes cada tropa era comprada para o ponto pela regra que escolhia antes o ponto das
## próximas compras (retirada no #252, ver o desenho); depois cada tropa é comprada e mandada para o
## ponto no mesmo passo.
## Mudou em 16/12/2026 (#274, a 2ª evolução exige a Fortificação): antes a primeira torre evoluída duas
## vezes; depois evoluída uma vez e a segunda torre construída (`Roteiro.TORRES_DO_COMECO`), os mesmos 750.
func _montar_a_defesa(p: Partida) -> void:
	var primeira: int = Roteiro.PONTOS_DE_TORRE[0]
	assert_eq(p.construir_torre(primeira), Recusa.NENHUMA)
	for _i in Roteiro.EVOLUCOES_DA_PRIMEIRA_TORRE:
		assert_eq(p.evoluir_torre(primeira), Recusa.NENHUMA)
	for n in range(1, Roteiro.TORRES_DO_COMECO):
		assert_eq(p.construir_torre(Roteiro.PONTOS_DE_TORRE[n]), Recusa.NENHUMA)
	var seguinte: int = Roteiro.PONTOS_DE_TORRE[Roteiro.TORRES_DO_COMECO]
	# Mudou em 17/12/2026, pedido de John (herói fraco e recurso escasso na 0c55077: Heitor 1800/60/80, 50% mais rápido e regenerando 10 por segundo, tropas 30% mais rápidas, abate 25% maior, 2000 de Comida e 1200 de Ouro no começo): com 1200 de Ouro
	# no começo, a próxima torre já cabe (antes SEM_OURO, depois NENHUMA); o roteiro não a constrói.
	assert_eq(p.recusa_de_construir_torre(seguinte), Recusa.NENHUMA, "a próxima torre já cabe no Ouro do começo")
	for rota: int in Roteiro.ROTAS_DO_COMECO:
		assert_eq(TropaNoPonto.comprar_e_mandar(p, _lista([_inf(), _inf(), _inf()]), Roteiro.ponto_da_rota(p, rota, Roteiro.FRENTE)), Recusa.NENHUMA)
		assert_eq(TropaNoPonto.comprar_e_mandar(p, _lista([_arq(), _arq()]), Roteiro.ponto_da_rota(p, rota, Roteiro.ATRAS)), Recusa.NENHUMA)
	assert_eq(p.salvar_preset(0, _lista([_inf(), _inf(), _arq(), _arq()])), Recusa.NENHUMA)


## Gasta o que tem: compra torre enquanto o Ouro dá, na regra de `Roteiro.torre_a_comprar` (cada torre
## construída evolui uma vez antes de a próxima ser construída; com todas construídas, evolui a de menor
## nível; com todas no máximo que a era deixa, compra a era seguinte, #274); reforça com o preset (ou com Repetir, alternando) a rota com menos unidades vivas e manda o
## reforço para a frente dela. Mudou no #252: antes o reforço era comprado para a frente
## dela pela regra que escolhia antes o ponto das próximas compras (retirada no #252); depois o reforço
## é comprado e mandado, no mesmo passo.
func _gastar(p: Partida) -> void:
	var ponto := Roteiro.torre_a_comprar(p, Roteiro.PONTOS_DE_TORRE)
	while ponto >= 0:
		if p.torres.no_ponto(ponto) == null:
			assert_eq(p.construir_torre(ponto), Recusa.NENHUMA)
		else:
			assert_eq(p.evoluir_torre(ponto), Recusa.NENHUMA)
		ponto = Roteiro.torre_a_comprar(p, Roteiro.PONTOS_DE_TORRE)
	if Roteiro.vez_da_era(p, Roteiro.PONTOS_DE_TORRE):
		assert_eq(p.evoluir_era(), Recusa.NENHUMA)
	if not Roteiro.cabe_o_reforco(p):
		return
	var frente := Roteiro.ponto_da_rota(p, Roteiro.rota_mais_fraca(p), Roteiro.FRENTE)
	if Roteiro.reforco_por_repetir(p):
		assert_eq(p.comprar_a_ultima_tropa(), Recusa.NENHUMA)
	else:
		assert_eq(p.comprar_preset(0), Recusa.NENHUMA)
	assert_eq(TropaNoPonto.mandar_a_comprada(p, frente), Recusa.NENHUMA)


## Joga a praia até o fim (ou até o limite de passos). Sem defesa, só chama e antecipa as ondas nos
## mesmos momentos. Sem `fase`, a de ensaio.
func _jogar(com_defesa: bool, fase: FichaFase = null) -> Jogada:
	var inicio := Time.get_ticks_msec()
	var j := Jogada.new()
	var p := Partida.new(fase if fase != null else FaseDeEnsaio.praia())
	j.partida = p
	var mandada: Tropa = null
	var flechas_da_ordem: Array[Projetil] = []
	for n in LIMITE_DE_PASSOS:
		if not p.em_curso():
			break
		if com_defesa and n == 0:
			_montar_a_defesa(p)
		if n == PASSO_DA_PRIMEIRA_ONDA:
			assert_eq(p.chamar_primeira_onda(), Recusa.NENHUMA)
		var origem := Roteiro.antecipacao_agora(p)
		if origem != &"":
			assert_eq(p.antecipar_onda(origem), Recusa.NENHUMA)
		if com_defesa and n % GASTAR_A_CADA == 0 and n > 0:
			_gastar(p)
		if com_defesa and j.ordem == null and p.ondas.iniciadas == Roteiro.ONDA_DA_ORDEM:
			j.ordem = Roteiro.escolher_a_ordem(p, ROTA_DA_ORDEM, _comprar_a_tropa_da_ordem.bind(p))
			if j.ordem.nao_dada == "":
				mandada = p.tropas.por_id(j.ordem.tropa)
				assert_eq(p.mover_tropa(j.ordem.tropa, Roteiro.ponto_da_rota(p, j.ordem.rota, Roteiro.ATRAS)), Recusa.NENHUMA)
				j.passo_da_ordem = n
				flechas_da_ordem = _flechas_contra(p, mandada)
		var em_marcha := mandada != null and j.chegou < 0 and not mandada.unidades.is_empty() \
				and not p.tropas.esta_no_ponto(mandada)
		var antes := p.mapa.ponto_de(mandada.posicao) if em_marcha else Vector2.ZERO
		var vida_antes := _vida_de(mandada) if em_marcha else 0.0
		var ainda_no_ar := _flechas_contra(p, mandada) if em_marcha else flechas_da_ordem
		p.avancar_passo()
		var eventos_do_passo := p.recolher_eventos()
		if em_marcha:
			if p.mapa.ponto_de(mandada.posicao).is_equal_approx(antes):
				j.sem_andar += 1
			var perdida := vida_antes - _vida_de(mandada)
			if perdida > 0.0:
				j.vida_perdida_em_marcha += perdida
				if ainda_no_ar.is_empty() and not _flechada_neste_passo(eventos_do_passo, mandada):
					j.perdas_sem_flecha_da_ordem += 1
			if mandada.unidades.is_empty():
				j.morreu_em_marcha = p.relogio.passo
			elif p.tropas.esta_no_ponto(mandada):
				j.chegou = p.relogio.passo
		j.conferencia.depois_do_passo(p, eventos_do_passo)
		if p.ondas.iniciadas > j.resumos.size():
			j.resumos.append(Roteiro.resumo_do_estado(p))
	j.milissegundos = Time.get_ticks_msec() - inicio
	return j


## A compra da ordem de movimento sem tropa viva: `Roteiro.TROPA_DA_ORDEM`, se a Comida der.
static func _comprar_a_tropa_da_ordem(p: Partida) -> bool:
	return Roteiro.cabe_a_tropa_da_ordem(p) and p.comprar_tropa(Roteiro.tropa_da_ordem()) == Recusa.NENHUMA


## As flechas no ar contra unidades da tropa.
static func _flechas_contra(p: Partida, tropa: Tropa) -> Array[Projetil]:
	var ids := tropa.unidades.map(func(u: Unidade) -> int: return u.id)
	var flechas: Array[Projetil] = []
	for flecha in p.projeteis.em_voo:
		if flecha.lado_do_alvo == FichaUnidade.Lado.JOGADOR and ids.has(flecha.alvo):
			flechas.append(flecha)
	return flechas


## Mudou em 16/12/2026, pedido do John (#280; decisões #290 e #292): a perda sem flecha no ar no começo do
## passo só vale como corpo a corpo se, neste passo, nenhuma flecha de inimigo chegou numa unidade da tropa
## (evento `UNIDADE_ATINGIDA_DE_LONGE` do passo com o id da tropa). Com a mira distribuída e o contra-ataque
## só da unidade, a partida mudou e a marcha da ordem passa rente a arqueiros parados: a flecha sai e
## chega no mesmo passo (a menos de 1 u) e nunca estava no ar no começo dele.
static func _flechada_neste_passo(eventos: Array[Evento], tropa: Tropa) -> bool:
	for evento in Ajuda.eventos_do_tipo(eventos, Evento.Tipo.UNIDADE_ATINGIDA_DE_LONGE):
		if evento.tropa == tropa.id:
			return true
	return false


static func _vida_de(tropa: Tropa) -> float:
	var total := 0.0
	for unidade in tropa.unidades:
		total += maxf(unidade.vida, 0.0)
	return total


func _jogada_com_defesa() -> Jogada:
	if _com_defesa == null:
		_com_defesa = _jogar(true)
		gut.p("com defesa: %d ms" % _com_defesa.milissegundos)
	return _com_defesa


func _repetir_os_comandos(comandos: Array[Comando]) -> Partida:
	var p := Partida.new(FaseDeEnsaio.praia())
	_resumos_do_replay = []
	var depois := func(q: Partida) -> void:
		if q.ondas.iniciadas > _resumos_do_replay.size():
			_resumos_do_replay.append(Roteiro.resumo_do_estado(q))
	Roteiro.repetir_comandos(self, p, comandos, LIMITE_DE_PASSOS, func(id: String) -> FichaUnidade: return Catalogo.unidade(StringName(id)), depois)
	return p


func test_a_partida_com_defesa_termina_antes_do_limite() -> void:
	var p := _jogada_com_defesa().partida
	assert_false(p.em_curso(), "a partida terminou")
	assert_lt(p.relogio.passo, LIMITE_DE_PASSOS)
	assert_eq(p.registro.passos, p.relogio.passo)
	assert_eq(p.ondas.iniciadas, 10, "as dez ondas começaram")


func test_o_roteiro_usa_todos_os_comandos_de_jogo() -> void:
	var p := _jogada_com_defesa().partida
	var r := p.registro
	var torres := Roteiro.torres_dos_comandos(p)
	gut.p("torres: %s; compras de tropa %d; Comida e Ouro por abate %d e %d, por antecipação %d e %d" % [
			", ".join(torres.textos), r.tropas_compradas, r.comida_por_abate, r.ouro_por_abate,
			r.comida_por_antecipacao, r.ouro_por_antecipacao])
	# Mudou no #208: antes as três torres no começo (`torres_construidas` = 3); depois a primeira no
	# começo e a segunda com o Ouro dos abates (a terceira não chega: o Ouro da fase não paga).
	# Mudou no #209: a segunda torre sai com o Ouro dos abates e das antecipações, agora das ondas 2 a 9
	# (`Roteiro.ANTECIPADAS`): sem elas, com tropas mais fracas e inimigos mais fortes, o Ouro não pagava.
	# Mudou no #250: com 750 de Ouro a primeira torre sai do começo evoluída duas vezes, todo o Ouro
	# inicial, para a segunda continuar vindo dos abates; antes ela saía no passo 9800, depois no 4200, e a
	# terceira também sai (no 9000).
	assert_gt(r.torres_construidas, 1, "mais de uma torre construída")
	assert_gt(torres.construidas_depois, 0, "torre construída no meio da partida, com o Ouro dos abates")
	assert_gt(r.evolucoes_de_torre, Roteiro.EVOLUCOES_DA_PRIMEIRA_TORRE, "torre evoluída durante a partida, além da montagem")
	assert_gt(r.compras_por_montagem, 0)
	assert_gt(r.compras_por_preset, 0)
	assert_gt(r.compras_por_repetir, 0)
	# Mudou no #252: saiu a regra que escolhia antes o ponto das próximas compras; cada tropa que o roteiro
	# compra é mandada ao ponto dela. Antes a linha do registro dessa regra > 0 e ordens de movimento = 1
	# (só a da onda da ordem); depois uma ordem por tropa da montagem e por reforço, mais a da onda da
	# ordem (a tropa comprada na hora para ela, se houver, recebe só essa).
	assert_eq(r.ordens_de_movimento, TROPAS_DA_MONTAGEM + r.compras_por_preset + r.compras_por_repetir + 1)
	assert_eq(r.antecipacoes, Roteiro.ANTECIPADAS.size())
	assert_eq(r.antecipacoes_por_toque_duplo, 1)


func test_a_tropa_mandada_para_outra_rota_chega_sem_parar() -> void:
	var j := _jogada_com_defesa()
	assert_not_null(j.ordem, "a onda da ordem chegou")
	if j.ordem == null:
		return
	assert_eq(j.ordem.nao_dada, "", "a ordem de movimento não foi dada: %s" % j.ordem.nao_dada)
	assert_gt(j.passo_da_ordem, 0, "a ordem foi dada")
	# Mudou em 13/12/2026, pedido do John (#264, comida 10% a menos): antes a tropa tinha de chegar; depois
	# chega ou morre no caminho só por flecha. Com menos Comida, a tropa viva mais antiga sai ferida e as
	# flechas a matam na marcha; morta, ela não conta mais como parada (antes contava, e o teste falhava).
	assert_true(j.chegou > j.passo_da_ordem or j.morreu_em_marcha > j.passo_da_ordem,
			"e a tropa chegou (ou morreu na marcha): chegou %d, morreu %d" % [j.chegou, j.morreu_em_marcha])
	assert_eq(j.sem_andar, 0, "em marcha, ela anda todo passo")
	assert_eq(j.perdas_sem_flecha_da_ordem, 0, "em marcha, ela só perde vida para flecha, nunca corpo a corpo")
	gut.p("ordem de movimento: tropa %d (%s) para a rota %d, no passo %d, chegada no %d, vida perdida na marcha %s" % [
			j.ordem.tropa, "comprada na hora" if j.ordem.comprada else "a viva mais antiga", j.ordem.rota,
			j.passo_da_ordem, j.chegou, j.vida_perdida_em_marcha])
	var tropa := j.partida.tropas.por_id(j.ordem.tropa)
	if tropa != null:
		assert_eq(tropa.ponto_de_defesa.rota, j.ordem.rota, "a tropa defende a rota de destino")


## A segunda execução é o replay: a partida roda de novo do zero, só com a lista de comandos gravada
## na primeira, cada um no passo dele. (Rodar o roteiro duas vezes provaria só que o roteiro do
## teste é determinístico, e custaria mais 6 s a cada rodada da suíte.)
func test_o_replay_dos_comandos_gravados_da_o_mesmo_registro_e_os_mesmos_comandos() -> void:
	var a := _jogada_com_defesa().partida
	if _replay == null:
		var inicio := Time.get_ticks_msec()
		_replay = _repetir_os_comandos(a.comandos)
		gut.p("replay: %d ms" % (Time.get_ticks_msec() - inicio))
	var b := _replay
	assert_false(b.em_curso())
	assert_eq(b.registro.como_texto(), a.registro.como_texto())
	assert_eq(b.comandos_como_texto(), a.comandos_como_texto())
	assert_eq(_estado_das_tropas(b), _estado_das_tropas(a))
	assert_eq(_resumos_do_replay.size(), 10, "um retrato no começo de cada onda")
	for onda in mini(_resumos_do_replay.size(), _jogada_com_defesa().resumos.size()):
		assert_eq(_resumos_do_replay[onda], _jogada_com_defesa().resumos[onda], "estado no começo da onda %d" % (onda + 1))


## Onde cada tropa em campo está e defende, e a vida de cada unidade: o registro só conta, e uma
## tropa num lugar um pouco diferente pode não mudar nenhum número dele.
func _estado_das_tropas(p: Partida) -> Array[String]:
	var estado: Array[String] = []
	for tropa in p.tropas.em_campo:
		estado.append("tropa %d em %s, defende %s" % [tropa.id, p.mapa.ponto_de(tropa.posicao), p.mapa.ponto_de(tropa.ponto_de_defesa)])
		for unidade in tropa.unidades:
			estado.append("unidade %d: %s em %s" % [unidade.id, unidade.vida, unidade.pos])
	return estado


func _jogada_sem_defesa() -> Jogada:
	if _sem_defesa == null:
		_sem_defesa = _jogar(false)
		gut.p("sem defesa: %d ms" % _sem_defesa.milissegundos)
	return _sem_defesa


## Na fase de ensaio as duas partidas vencem (as vidas não acabam). O ramo da derrota é conferido na
## âncora do equilíbrio, com a fase real.
func test_o_registro_e_coerente_na_partida_com_defesa() -> void:
	var j := _jogada_com_defesa()
	j.conferencia.conferir(self, j.partida)
	assert_eq(j.partida.registro.inicio_das_ondas.size(), 10)


## A sem defesa deixa passar inimigos: confere chegadas e vidas por rota e por onda.
func test_o_registro_e_coerente_na_partida_sem_defesa() -> void:
	var j := _jogada_sem_defesa()
	assert_gt(Roteiro.Conferencia.soma(j.partida.registro.chegadas_por_rota), 0, "houve chegadas")
	j.conferencia.conferir(self, j.partida)


## Mudou no #202: na fase de ensaio nenhuma das duas chega a zero vidas; antes "sem defesa termina em
## derrota" e "com defesa termina com mais vidas", depois as dez ondas nas duas e a comparação das vidas
## perdidas.
func test_sem_defesa_perde_e_a_defesa_abate_mais_e_perde_menos_vidas() -> void:
	var com := _jogada_com_defesa().partida
	var sem := _jogada_sem_defesa().partida
	assert_eq(sem.ondas.iniciadas, 10, "sem defesa as dez ondas também começam")
	assert_false(sem.em_curso(), "e a partida sem defesa termina")
	var perdidas_com := com.fase.vidas - com.vidas
	var perdidas_sem := sem.fase.vidas - sem.vidas
	assert_gt(perdidas_sem, 0, "sem defesa perde vidas")
	assert_gt(com.registro.abates, sem.registro.abates)
	assert_lt(perdidas_com, perdidas_sem, "com defesa perde menos vidas")
	gut.p("vidas perdidas: com defesa %d, sem defesa %d" % [perdidas_com, perdidas_sem])


## O equilíbrio é âncora, não estrutura (#202): o mesmo roteiro na fase REAL. Regrave a cada história
## que mexer em números (torre, economia, ondas, tropas, inimigos). O resultado é o que o roteiro der: na
## última regravação (12/12/2026, #264, abate pela metade e 45 s entre ondas), derrota na onda 3.
func test_ancora_do_equilibrio_o_roteiro_na_fase_real() -> void:
	var j := _jogar(true, Catalogo.fase(&"praia_de_troia"))
	var p := j.partida
	var r := p.registro
	gut.p("âncora do equilíbrio: %s passo %d vidas %d ondas %d abates por fonte '%s' do herói %d quedas do herói %d vidas perdidas por onda '%s' evoluções %d" % [
			r.valor_de("resultado"), r.passos, p.vidas, p.ondas.iniciadas, r.valor_de("abates por fonte"),
			r.abates_do_heroi, r.quedas_do_heroi, r.valor_de("vidas perdidas por onda"), r.evolucoes_de_torre])
	j.conferencia.conferir(self, p)
	# Mudou no #202: torre com metade do raio e do ataque; antes vitória com 20 vidas no passo 14887;
	# depois derrota na onda 3 no passo 4078. Antes 10 ondas, 537 abates ("23, 298, 0, 216") e nenhuma
	# vida perdida; depois 3 ondas, 58 abates ("29, 19, 0, 10": 10 da torre) e as vidas perdidas por
	# onda "0, 15, 4, 1" (a posição 0 é fora de onda): a onda 1, 30 infantarias pela rota B, já tira 15.
	# Mudou no #208: economia com 700 de Comida e 500 de Ouro, sem renda e com o abate pela metade; o
	# roteiro começa com uma torre (evoluída no passo 100) e tropas nas rotas B e A (620 de Comida), antes
	# três torres e tropas nas três rotas (930). Continua derrota, mais cedo: passo, antes 4078, depois
	# 3168; ondas, antes 3, depois 2; abates, antes 58 ("29, 19, 0, 10"), depois 21 ("10, 4, 0, 7": 7 da
	# torre); vidas perdidas por onda, antes "0, 15, 4, 1", depois "0, 17, 3" (a onda 1 tira 17).
	# Mudou no #209: tropas mais fracas (infantaria e arqueiro −10%, cavalaria −20% em vida e ataque) e
	# inimigos com +25%; o roteiro passou a antecipar as ondas 2 a 9 (antes 3, 6 e 9), e a onda 2 começa
	# antecipada no passo 1800. Continua derrota, mais cedo: passo, antes 3168, depois 2620; ondas, 2 como
	# antes; abates, antes 21 ("10, 4, 0, 7"), depois 8 ("2, 3, 0, 3": 3 da torre); vidas perdidas por
	# onda, antes "0, 17, 3", depois "0, 20" (a onda 1 tira as 20). Só com os dados novos, sem mexer no
	# roteiro, dava o mesmo passo 2620 e "0, 20", com abates "1, 2, 0, 2".
	# Conferido no #207 (decisão #240, opção C, blocos misturados na velocidade do mais lento): não
	# muda, antes e depois derrota no passo 2620, 2 ondas, "2, 3, 0, 3" e "0, 20". A partida acaba na
	# onda 2, e as ondas 1 e 2 têm um grupo por rota: os blocos delas são os mesmos de antes.
	# Mudou no #250: todos 40% mais rápidos, abate em dobro e 1050 de Comida e 750 de Ouro no começo; o
	# roteiro passou a evoluir a primeira torre duas vezes no começo (`Roteiro.EVOLUCOES_DA_PRIMEIRA_TORRE`),
	# antes uma vez no passo 100. Continua derrota na onda 2, mais tarde: passo, antes 2620, depois 2881;
	# abates, antes 8 ("2, 3, 0, 3": 3 da torre), depois 18 ("5, 7, 0, 6": 6 da torre); vidas perdidas por
	# onda, antes "0, 20", depois "0, 19, 1" (a onda 2 tira a última); evoluções, antes 1, depois 2. Só com
	# os dados novos, sem mexer no roteiro, dava derrota no passo 2579, com abates "6, 6, 0, 4" e 2
	# evoluções (a segunda torre saía no passo 100 com o Ouro do começo).
	# Mudou em 12/12/2026, pedido do John (#264): torre com ataque e raio 50% maiores, abate rendendo 50%
	# mais, vagas em fila na rota (decisão #232) e contra-ataque (#237). Continua derrota, mais tarde e na
	# onda 3: passo, antes 2881, depois 3167; ondas, antes 2, depois 3; abates, antes 18 ("5, 7, 0, 6": 6
	# da torre), depois 41 ("7, 9, 0, 25": 25 da torre); vidas perdidas por onda, antes "0, 19, 1", depois
	# "0, 9, 11"; evoluções, antes 2, depois 3.
	# Mudou em 12/12/2026, pedido do John (#264, parte 1): cada linha nas suas fileiras do bloco (cavalaria
	# na frente, infantaria no meio, arqueiros atrás), o arqueiro só bloqueia sem corpo a corpo vivo na tropa,
	# o arqueiro da tropa em marcha para e atira no raio e o arqueiro inimigo mira tropa em marcha.
	# Passa de derrota a vitória: resultado, antes derrota no passo 3167, na onda 3, depois vitória no
	# passo 13362, com as 10 ondas e 18 vidas; abates, antes 41 ("7, 9, 0, 25"), depois 535 ("71, 324,
	# 0, 140": os arqueiros, que agora atiram andando e de trás da linha, dão 324); vidas perdidas por
	# onda, antes "0, 9, 11", depois "0, 2"; evoluções, antes 3, depois 6. O ramo da derrota do
	# registro segue conferido nas partidas sem defesa (test_o_registro_e_coerente_na_partida_sem_defesa).
	# Mudou em 12/12/2026, pedido do John (#264): ataque do arqueiro −30% (12,6 → 8,8).
	# Continua vitória nas 10 ondas, mas apertada: passo, antes 13362, depois 13249; vidas, antes 18,
	# depois 2; abates, antes 535 ("71, 324, 0, 140"), depois 519 ("64, 271, 0, 184"); vidas perdidas
	# por onda, antes "0, 2", depois "0, 6, 8, 4". Evoluções, 6, não mudam.
	# Mudou em 12/12/2026, pedido do John (#264: mais difícil e mais curta): abate rendendo a metade
	# (24 → 12 de Comida e 12 → 6 de Ouro no nível 1) e 45 s entre ondas (antes 75). O roteiro, que
	# compra e evolui com o que tem, passa de vitória a derrota: resultado, antes vitória no passo 13249,
	# depois derrota no passo 2309; vidas, antes 2, depois 0; ondas, antes 10, depois 3; abates, antes 519
	# ("64, 271, 0, 184"), depois 30 ("3, 11, 0, 16"); vidas perdidas por onda, antes "0, 6, 8, 4",
	# depois "0, 13, 7, 0"; evoluções, antes 6, depois 2.
	# Mudou em 12/12/2026, pedido do John (#264): inimigos 5% mais fortes por onda, somado (vida, ataque
	# e defesa). Continua derrota na onda 3: passo, antes 2309, depois 2311; abates, antes 30 ("3, 11, 0,
	# 16"), depois 28 ("3, 6, 0, 19"); vidas perdidas por onda, antes "0, 13, 7, 0", depois "0, 13, 7".
	# Evoluções, 2, não mudam.
	# Mudou em 12/12/2026, pedido do John (#264: suavizar depois da derrota na onda 5): abate −25% em vez
	# de −50% (18 de Comida e 9 de Ouro no nível 1), 60 s entre ondas (antes 45) e inimigos 3% mais
	# fortes por onda (antes 5%).
	# Continua derrota na onda 3, mais tarde: passo, antes 2311, depois 2749; abates por fonte, antes
	# "3, 6, 0, 19", depois "6, 10, 0, 19"; vidas perdidas por onda, antes "0, 13, 7", depois "0, 10, 10".
	# Evoluções, 2, não mudam.
	# Mudou em 13/12/2026, pedido do John (#264: "deixar 30% mais fácil", "aumentar a comida já resolveria"):
	# Comida do abate 0,975 (antes 0,75) e 1365 de Comida no começo (antes 1050). Continua derrota, mais
	# tarde: passo, antes 2749, depois 3923; ondas, antes 3, depois 4; abates por fonte, antes "6, 10, 0,
	# 19", depois "22, 42, 0, 32"; vidas perdidas por onda, antes "0, 10, 10", depois "0, 9, 3, 5, 3";
	# evoluções, antes 2, depois 4.
	# Mudou em 13/12/2026, pedido do John (#264: a infantaria não revidava os arqueiros inimigos): o
	# próprio alvo atirando de longe puxa a tropa até ele, e o alvo de um contra-ataque anterior não
	# impede o seguinte.
	# Abates por fonte, antes "22, 42, 0, 32", depois "22, 41, 0, 35"; o resto não muda.
	# Mudou em 13/12/2026, pedido do John (#264: "reduzir um pouco a comida 10%"): Comida do abate 0,8775
	# (antes 0,975) e 1229 de Comida no começo (antes 1365). Derrota mais cedo: passo, antes 3923, depois
	# 3240; ondas, antes 4, depois 3; abates por fonte, antes "22, 41, 0, 35", depois "16, 22, 0, 25";
	# vidas perdidas por onda, antes "0, 9, 3, 5, 3", depois "0, 11, 7, 2"; evoluções, antes 4, depois 3.
	# Mudou em 14/12/2026, pedido do John (#264): a vida volta à original (o dobro e o +50% testados nesse
	# dia foram desfeitos), inimigos 2% mais fortes por onda (antes 3%) e Comida do abate +5% por onda a
	# partir da 4ª.
	# Derrota mais tarde: passo, antes 3240, depois 3388; ondas, antes 3, depois 4; abates por fonte, antes
	# "16, 22, 0, 25", depois "15, 23, 0, 29". Vidas perdidas por onda e evoluções não mudam.
	# Mudou em 14/12/2026, pedido do John (#264, combate distribuído): ajudantes, flechas e presas se
	# dividem entre os alvos em vez de concentrar.
	# Derrota mais tarde: passo, antes 3388, depois 3543; abates por fonte, antes "15, 23, 0, 29", depois
	# "13, 28, 0, 33"; vidas perdidas por onda, antes "0, 11, 7, 2", depois "0, 8, 8, 4". Ondas, 4, e
	# evoluções não mudam.
	# Mudou em 14/12/2026, pedido do John (#264: "cheguei ao final com mais de 6k de comida", opção A): Comida do abate −20% (0,8775 → 0,702)
	# e o aumento por onda a partir da 7ª (antes da 4ª). Derrota mais cedo: passo, antes 3543, depois 3203;
	# ondas, antes 4, depois 3; abates por fonte, antes "13, 28, 0, 33", depois "15, 21, 0, 25"; vidas
	# perdidas por onda, antes "0, 8, 8, 4", depois "0, 10, 7, 3". Evoluções não mudam.
	# Mudou em 16/12/2026, pedido do John (#272 e #274): a 2ª evolução da torre exige a Fortificação, e o
	# roteiro abre com a primeira torre evoluída uma vez e a segunda construída (antes a primeira evoluída
	# duas vezes). Continua derrota no passo 3203, na onda 3, com 3 evoluções; abates por fonte, antes
	# "15, 21, 0, 25", depois "16, 19, 0, 24"; vidas perdidas por onda, antes "0, 10, 7, 3", depois
	# "0, 13, 4, 3". A partida acaba antes de o roteiro chegar à compra da era.
	# Mudou em 15/12/2026, pedido do John (#280): a tropa em marcha não atira mais (os arqueiros só atacam ao chegar; GDD v0.11, §7.3 e §11.5).
	# Continua derrota na onda 3, mais cedo: passo, antes 3203, depois 3053; abates por fonte, antes
	# "16, 19, 0, 24", depois "18, 11, 0, 23"; vidas perdidas por onda, antes "0, 13, 4, 3", depois
	# "0, 15, 3, 2"; evoluções, antes 3, depois 2.
	# Mudou em 15/12/2026, pedido do John (#280): depois do contra-ataque a tropa volta ao ponto de defesa
	# (GDD v0.11, §11.4; antes ficava onde a luta terminava). Abates por fonte, antes "18, 11, 0, 23",
	# depois "18, 11, 0, 22"; o resto não muda (derrota no passo 3053, na onda 3).
	# Mudou em 16/12/2026, pedido do John (#277): o Heitor começa parado no portão (o roteiro não o
	# comanda), abate 2 e cai uma vez. Continua derrota na onda 3: passo, antes 3053, depois 3054; abates
	# por fonte, antes "18, 11, 0, 22", depois "18, 10, 0, 23", mais 2 do herói; vidas perdidas por onda,
	# antes "0, 15, 3, 2", depois "0, 13, 3, 4". Evoluções não mudam.
	# Mudou em 16/12/2026, pedido de John (balanceamento depois da derrota na 5ª onda: Heitor com vida 1200 e defesa 60, abate a 100% da ficha, 1500 de Comida e 900 de Ouro no começo, retorno de 25%).
	# Continua derrota, bem mais tarde: passo, antes 3054, depois 5409; ondas, antes 3, depois 6; abates
	# por fonte, antes "18, 10, 0, 23", depois "45, 50, 0, 89"; abates do herói, antes 2, depois 8; quedas
	# do herói, 1, não mudam; vidas perdidas por onda, antes "0, 13, 3, 4", depois "0, 3, 0, 13, 0, 4";
	# evoluções de torre, antes 2, depois 6.
	# Mudou em 16/12/2026, pedido do John (#280; decisões #290 e #292): contra-ataque só da unidade atingida e mira distribuída do arqueiro inimigo; antes, a tropa inteira ia até o arqueiro e voltava, e os arqueiros inimigos miravam a unidade mais próxima; depois, só a unidade atingida sai do bloco e cada arqueiro inimigo mira uma unidade diferente. Passa de derrota a vitória: resultado, antes derrota no passo 5409, na 6ª onda, depois vitória no passo 10514, com as 10 ondas e 14 vidas; abates por fonte, antes "45, 50, 0, 89", depois "72, 278, 0, 174"; vidas perdidas por onda, antes "0, 3, 0, 13, 0, 4", depois "0, 3, 0, 3"; abates do herói (8), quedas do herói (1) e evoluções de torre (6) não mudam.
	# Mudou em 17/12/2026, pedido de John (herói fraco e recurso escasso na 0c55077: Heitor 1800/60/80, 50% mais rápido e regenerando 10 por segundo, tropas 30% mais rápidas, abate 25% maior, 2000 de Comida e 1200 de Ouro no começo).
	# Continua vitória, sem perder vida: passo, antes 10514, depois 10445; vidas, antes 14, depois 20;
	# abates por fonte, antes "72, 278, 0, 174", depois "87, 320, 0, 131"; abates do herói, antes 8,
	# depois 0, e quedas do herói, antes 1, depois 0 (nenhum inimigo chega ao portão, onde ele espera);
	# vidas perdidas por onda, antes "0, 3, 0, 3", depois nenhuma. Evoluções de torre (6) não mudam.
	# Mudou em 17/12/2026, pedido de John (Heitor com ataque 50 e regeneração 2 por segundo; Heitor e tropas mais 30% rápidos): passo, antes
	# 10445, depois 10443; abates por fonte, antes "87, 320, 0, 131", depois "82, 319, 0, 137". O resto não
	# muda (vitória com 20 vidas, herói sem abate nem queda, 6 evoluções).
	# Mudou em 17/12/2026, pedido de John (velocidade geral +20%, ataque das tropas −20%, vida do Heitor −30%):
	# (infantaria −17% e arqueiro −10%, decisões do John). Passo, antes 10443, depois 10410; abates por fonte,
	# antes "82, 319, 0, 137", depois "133, 263, 0, 142". O resto não muda (vitória com 20 vidas, herói sem
	# abate nem queda, 6 evoluções).
	# Mudou em 18/12/2026, pedido de John (pelotões de 15 a 20 em falange, com arqueiros em toda rota; as
	# ondas 1 a 3 de farme e o dobro de inimigos da 4ª em diante; abate −40%; Aquiles com status dobrados).
	# Decisão do John: enviar e registrar a âncora como está, e refazer o roteiro depois, a partir do jogo
	# dele. O roteiro fixo, feito para os blocos de 5, não segura os pelotões: passa de vitória a derrota.
	# Resultado, antes vitória no passo 10410, com 20 vidas e as 10 ondas, depois derrota no passo 3108, na
	# 3ª onda; abates por fonte, antes "133, 263, 0, 142", depois "8, 10, 0, 28"; abates do herói, antes 0,
	# depois 14; quedas do herói, antes 0, depois 1; vidas perdidas por onda, antes nenhuma, depois
	# "0, 0, 14, 6" (a posição 0 é fora de onda: 14 na onda 2 e 6 na 3); evoluções de torre, antes 6,
	# depois 3.
	# Mudou de novo em 18/12/2026, pedido de John ("tomei uma surra": abate de volta a 1,25 e pelotões de
	# 10 a 15): continua derrota, mais tarde; passo, antes 3108, depois 4128; ondas, antes 3, depois 4;
	# abates por fonte, antes "8, 10, 0, 28", depois "28, 23, 0, 65"; abates do herói, antes 14, depois 17;
	# vidas perdidas por onda, antes "0, 0, 14, 6", depois "0, 0, 0, 8, 12" (8 na onda 3 e 12 na 4);
	# evoluções de torre, antes 3, depois 6. Quedas do herói (1) não mudam.
	# Mudou em 18/12/2026, pedido de John (defesa das tropas +20%, 2000 de Ouro no começo, dano das torres +20%): continua
	# derrota, mais tarde; passo, antes 4128, depois 4603; ondas, antes 4, depois 5; abates por fonte, antes
	# "28, 23, 0, 65", depois "33, 34, 0, 85"; abates do herói, antes 17, depois 18; quedas do herói, antes 1,
	# depois 0; vidas perdidas por onda, antes "0, 0, 0, 8, 12", depois "0, 0, 0, 0, 20" (as 20 na onda 4).
	# Evoluções de torre (6) não mudam.
	# Mudou de novo em 18/12/2026, decisão do Claude a pedido do John ("o jogo não pode ficar muito
	# difícil, mas quero uma falange mesmo que menor"): 1,5× de inimigos da 4ª onda em diante (antes o
	# dobro), sem a força de +2% por onda e pelotões de até 10, em 2 fileiras de 5 (antes até 15).
	# Continua derrota, mas só no fim: o Aquiles chega ao portão na 10ª onda, com 5 vidas sobrando.
	# Passo, antes 4603, depois 10741; vidas, antes 0, depois 5; ondas, antes 5, depois 10; abates por
	# fonte, antes "33, 34, 0, 85", depois "120, 381, 0, 220"; abates do herói, antes 18, depois 7; vidas
	# perdidas por onda, antes "0, 0, 0, 0, 20", depois 1 na onda 9 e 14 na 10. Quedas do herói (0) e
	# evoluções de torre (6) não mudam.
	# Mudou de novo em 18/12/2026, pedido de John (vitória com 20 vidas e muita sobra na 093d184; "avalie se é necessário os 3 e executar"; decisão do Claude: abate −20% e pelotões de até 12, sem força por onda). O roteiro fixo compra o mesmo com menos renda e perde mais cedo (o John, jogando, venceu com
	# 20 vidas e sobra na 093d184): passo, antes 10741, depois 5226; vidas, antes 5, depois 0; ondas,
	# antes 10, depois 6; abates por fonte, antes "120, 381, 0, 220", depois "56, 59, 0, 106"; abates do
	# herói, antes 7, depois 5; vidas perdidas por onda, antes 1 na onda 9 e 14 na 10, depois 6 na onda 4
	# e 14 na 5. Quedas do herói (0) e evoluções de torre (6) não mudam.
	# Mudou de novo em 18/12/2026, pedido de John (derrota na 5ª onda na e675566, com o recurso acabando: pelotões de volta a até 10; o abate fica em 1,0): continua derrota, mais tarde; passo, antes 5226, depois 6707; ondas, antes 6, depois 7; abates
	# por fonte, antes "56, 59, 0, 106", depois "78, 115, 0, 152"; abates do herói, antes 5, depois 11;
	# quedas do herói, antes 0, depois 1; vidas perdidas por onda, antes 6 na onda 4 e 14 na 5, depois 3 na
	# 5, 10 na 6 e 7 na 7. Vidas (0) e evoluções de torre (6) não mudam.
	# Mudou em 18/12/2026, pedido de John (cada torre com um papel: a de flechas caça o mais forte, com +40% de dano e o raio que era da catapulta; a catapulta com área −25% e o raio que era da torre de flechas). O roteiro só constrói torres de flechas, e elas passam a alcançar e ferir bem mais: passa de
	# derrota a vitória. Resultado, antes derrota no passo 6707, na 7ª onda, depois vitória no passo 10531,
	# com as 10 ondas e 20 vidas; abates por fonte, antes "78, 115, 0, 152", depois "112, 338, 0, 298";
	# abates do herói, antes 11, depois 0; quedas do herói, antes 1, depois 0; vidas perdidas por onda,
	# antes 3 na onda 5, 10 na 6 e 7 na 7, depois nenhuma. Evoluções de torre (6) não mudam.
	# Mudou em 20/12/2026, pedido do John: arqueiro com defesa 15 (antes 0). Os arqueiros vivem mais e
	# abatem mais: continua vitória com as 10 ondas e 20 vidas; passo, antes 10531, depois 10490; abates por
	# fonte, antes "112, 338, 0, 298", depois "104, 348, 0, 296". Herói, quedas e evoluções não mudam.
	# Mudou em 20/12/2026, pedido do John (avaliação de balanceamento): torre de flechas sem os 20% do
	# `ataque_da_torre` e inimigos 2% mais fortes por onda (antes 0%). As tropas abatem mais e a torre menos:
	# continua vitória com as 10 ondas e 20 vidas; passo, antes 10490, depois 10671; abates por fonte, antes
	# "104, 348, 0, 296", depois "128, 349, 0, 271". Herói, quedas e evoluções não mudam.
	# Mudou em 20/12/2026, pedido do John ("nas ondas não deve haver muito momento de respiro"): 50 s entre ondas (antes 60 s). O roteiro
	# é fixo (não evolui tropas nem se adapta) e as ondas chegam mais juntas: de vitória a derrota; passo, antes
	# 10671, depois 5856; vidas, antes 20, depois 0; ondas, antes 10, depois 8; abates por fonte, antes
	# "128, 349, 0, 271", depois "66, 148, 0, 173"; abates do herói, antes 0, depois 5; quedas, antes 0,
	# depois 1; vidas perdidas por onda, antes nenhuma, depois 7 na onda 6 e 13 na 7. Evoluções de torre não mudam.
	# Mudou em 22/12/2026: de derrota a vitória (ver abaixo).
	# Mudou em 23/12/2026, pedido do John: de vitória a derrota (ver abaixo).
	# Mudou de novo em 23/12/2026, com o conserto do contra-ataque: de derrota a vitória (ver abaixo).
	# Mudou em 26/12/2026, pedido do John (1000 de Comida no começo): de vitória a derrota (ver abaixo).
	assert_eq(r.resultado, Partida.Estado.DERROTA)
	# Mudou em 20/12/2026, pedido do John (Ouro do abate −20% e 1300 de Ouro no começo): continua derrota, mais cedo;
	# passo, antes 5856, depois 5268; ondas, antes 8, depois 7; abates por fonte, antes "66, 148, 0, 173",
	# depois "54, 110, 0, 131"; vidas perdidas por onda, antes 7 na onda 6 e 13 na 7, depois 2 na 5 e 18 na 6.
	# Mudou em 21/12/2026, pedido do John (Heitor com defesa 100 e regeneração 4): o Heitor segura mais; continua
	# derrota na onda 7, um pouco mais tarde; passo, antes 5268, depois 5287. O resto não muda.
	# Mudou em 21/12/2026, pedido do John (Ouro inicial de volta a 2000; o abate continua 0,8): continua derrota,
	# mais tarde; passo, antes 5287, depois 5766; ondas, antes 7, depois 8; abates por fonte, antes
	# "54, 110, 0, 131", depois "76, 130, 0, 167"; abates do herói, antes 5, depois 7; vidas perdidas por onda,
	# antes 2 na 5 e 18 na 6, depois 7 na 6 e 13 na 7.
	# Mudou em 21/12/2026, pedido do John (contra-ataque em bloco: a tropa inteira vai atrás do arqueiro inimigo e
	# volta; a unidade livre ajuda o bloqueado a até 8 u): as tropas lutam juntas e aguentam mais; continua
	# derrota, mais tarde; passo, antes 5766, depois 6238; ondas, antes 8, depois 9; abates por fonte, antes
	# "76, 130, 0, 167", depois "108, 145, 0, 172"; vidas perdidas por onda, antes 7 na 7 e 13 na 8, depois
	# 12 na 8 e 8 na 9. Herói e evoluções não mudam.
	# Mudou de novo em 21/12/2026, pedido do John (a tropa atacada defende: quem ataca uma unidade dela é
	# alcançado a até 8 u): continua derrota na onda 9, um pouco mais tarde; passo, antes 6238, depois 6292;
	# abates por fonte, antes "108, 145, 0, 172", depois "108, 149, 0, 162"; abates do herói, antes 7, depois 2;
	# vidas perdidas por onda, antes 12 na 8 e 8 na 9, depois 4 na 7, 15 na 8 e 1 na 9.
	# Mudou em 21/12/2026, pedido do John (a vida sai na muralha do castelo, 4 u depois do portão, não no portão): continua derrota
	# na onda 9; passo, antes 6292, depois 6331; abates por fonte, antes "108, 149, 0, 162", depois "109, 149, 0, 163".
	# Mudou em 22/12/2026, pedido do John (a tropa do contra-ataque para e luta com os inimigos do caminho, e as
	# ajudantes se redistribuem entre os bloqueados): a tropa enfrenta a falange
	# em vez de atravessá-la até o arqueiro, e apanha das flechas enquanto luta; de derrota na onda 9 a derrota na
	# onda 8; passo, antes 6331, depois 5780; abates por fonte, antes "109, 149, 0, 163", depois "73, 152, 0, 153";
	# vidas perdidas por onda, antes 4 na 7, 15 na 8 e 1 na 9, depois 9 na 7 e 11 na 8. Herói e evoluções não mudam.
	# Mudou em 22/12/2026, pedido do John ("a partida está bem difícil"; avaliação de balanceamento): sem os 2% por onda (antes 2%) e 2500 de Comida no começo (antes 2000): de derrota na onda 8 a
	# vitória com as 10 ondas e 20 vidas; passo, antes 5780, depois 9100; abates por fonte, antes "73, 152, 0, 153",
	# depois "151, 384, 0, 210"; abates do herói, antes 2, depois 3; quedas, antes 1, depois 0; vidas perdidas por
	# onda, antes 9 na 7 e 11 na 8, depois nenhuma. Evoluções de torre não mudam.
	# Mudou em 22/12/2026, pedido do John ("se tem inimigo tem que matar antes de avançar"; e a tropa do castelo reage ao arqueiro em qualquer ponto da rota): a tropa do contra-ataque também para e luta na volta, e com o corpo a corpo ao alcance de qualquer unidade dela: continua vitória com 20 vidas; passo, antes 9100, depois 9298; abates por fonte, antes
	# "151, 384, 0, 210", depois "168, 369, 0, 209"; abates do herói, antes 3, depois 2.
	# Mudou em 23/12/2026, pedido do John (vitória perfeita na b01870a comprando tudo, com 4.565 de Ouro sobrando):
	# Ouro do abate, antes 0,8, depois 0,5. O roteiro (que não evolui tropas nem comanda o herói, e antecipa as
	# ondas 2 a 9) tem menos Ouro para as torres: de vitória com 20 vidas a derrota com as 10 ondas iniciadas; passo, antes 9298,
	# depois 7911; abates por fonte, antes "168, 369, 0, 209", depois "143, 307, 0, 176"; abates do herói, antes 2,
	# depois 20; vidas perdidas por onda, antes nenhuma, depois 2 na 8, 16 na 9 e 2 na 10. Quedas do herói (0) e
	# evoluções de torre (6) não mudam.
	# Mudou em 23/12/2026, pedido do John (morto o último corpo a corpo da tropa no contra-ataque, os arqueiros param e
	# lutam ou voltam, em vez de seguir o arqueiro inimigo): de derrota a
	# vitória com 20 vidas (antes 0); passo, antes 7911, depois 9105; abates por fonte, antes "143, 307, 0, 176", depois
	# "139, 392, 0, 213"; abates do herói, antes 20, depois 4; vidas perdidas por onda, antes 2 na 8, 16 na 9 e 2 na 10,
	# depois nenhuma.
	# Mudou em 23/12/2026, pedido do John (cada tropa com 20% a mais que o inimigo do mesmo nível em vida, ataque e defesa): continua
	# vitória com 20 vidas; passo, antes 9105, depois 8555; abates por fonte, antes "139, 392, 0, 213", depois
	# "137, 435, 0, 176"; abates do herói, antes 4, depois 0.
	# Mudou em 25/12/2026, pedido do John (ataque do arqueiro -20%: só arqueiros vencia com 20 vidas): continua
	# vitória com 20 vidas; passo, antes 8555, depois 8680; abates por fonte, antes "137, 435, 0, 176", depois
	# "132, 413, 0, 203".
	# Mudou em 26/12/2026, pedido do John (Comida do começo antes 2500, depois 1000): o roteiro, que antecipa as
	# ondas 2 a 9 e não comanda o herói, fica com poucas tropas cedo: de vitória com 20 vidas a derrota com 5 ondas iniciadas;
	# passo, antes 8680, depois 3665; abates por fonte, antes "132, 413, 0, 203", depois "11, 13, 0, 95"; abates do
	# herói, antes 0, depois 9; vidas perdidas por onda, antes nenhuma, depois 6 na 1, 12 na 3 e 2 na 4.
	# Mudou em 26/12/2026, pedido do John (castelo colado na borda de baixo): a porta do castelo, antes (0, 32,5), depois (0, 33,5): a chegada 10 passos depois; antes 3665, depois 3675.
	# Mudou em 26/12/2026, pedido do John (o herói no castelo também contra-ataca): antes 3675, depois 4166.
	# Mudou em 26/12/2026, pedido do John (vantagem entre tropas: +50% e -40%): antes 4166, depois 4067.
	# Mudou em 27/12/2026, pedido do John (a era pede abates; a 2ª evolução das torres espera a era): antes 4067, depois 3761.
	# Mudou em 28/12/2026, pedido do John (a 2ª era pede 60 abates, antes 100): antes 3761, depois 3831.
	# Mudou em 29/12/2026, pedido do John (lutas longas, opção B: vida dos dois lados e ataque das torres x 4, metade dos inimigos): antes 3831.
	# Mudou de novo em 29/12/2026, pedido do John ("a luta em si está demorada": de 4 para 2 vezes; Heitor mais fraco): antes 7280.
	# Mudou em 30/12/2026, pedido do John ("a vinda deve ser constante", mais pressão e pelotão maior: 65% mais inimigos, pelotões de até 12): antes 7197.
	# Mudou em 30/12/2026, pedido do John (de 1 a 3 inimigos avulsos entre os pelotões, até o Aquiles cair): antes 5758.
	assert_eq(r.passos, 4437)
	assert_eq(p.vidas, 0)
	# Mudou em 26/12/2026, pedido do John (o herói no castelo também contra-ataca): antes 5, depois 6.
	# Mudou em 26/12/2026, pedido do John (vantagem entre tropas: +50% e -40%): antes 6, depois 5.
	# Mudou em 29/12/2026, pedido do John (lutas longas, opção B: vida dos dois lados e ataque das torres x 4, metade dos inimigos): antes 5.
	# Mudou em 30/12/2026, pedido do John ("a vinda deve ser constante", mais pressão e pelotão maior: 65% mais inimigos, pelotões de até 12): antes 10.
	# Mudou em 30/12/2026, pedido do John (de 1 a 3 inimigos avulsos entre os pelotões, até o Aquiles cair): antes 8.
	assert_eq(p.ondas.iniciadas, 6)
	# Mudou em 26/12/2026, pedido do John (o herói no castelo também contra-ataca): antes 11, 13, 0, 95, depois 19, 32, 0, 122.
	# Mudou em 26/12/2026, pedido do John (vantagem entre tropas: +50% e -40%): antes 19, 32, 0, 122, depois 16, 22, 0, 133.
	# Mudou em 27/12/2026, pedido do John (a era pede abates; a 2ª evolução das torres espera a era): antes 16, 22, 0, 133, depois 8, 20, 0, 91.
	# Mudou em 28/12/2026, pedido do John (a 2ª era pede 60 abates, antes 100): antes 8, 20, 0, 91, depois 10, 23, 0, 103.
	# Mudou em 29/12/2026, pedido do John (lutas longas, opção B: vida dos dois lados e ataque das torres x 4, metade dos inimigos): antes 10, 23, 0, 103.
	# Mudou de novo em 29/12/2026, pedido do John ("a luta em si está demorada": de 4 para 2 vezes; Heitor mais fraco): antes 36, 61, 0, 170.
	# Mudou em 30/12/2026, pedido do John ("a vinda deve ser constante", mais pressão e pelotão maior: 65% mais inimigos, pelotões de até 12): antes 46, 83, 0, 161.
	# Mudou em 30/12/2026, pedido do John (de 1 a 3 inimigos avulsos entre os pelotões, até o Aquiles cair): antes 42, 82, 0, 168.
	assert_eq(r.valor_de("abates por fonte"), "30, 45, 0, 122")
	# Mudou em 26/12/2026, pedido do John (castelo colado na borda de baixo; a porta 1 u abaixo): antes 9, depois 10.
	# Mudou em 26/12/2026, pedido do John (o herói no castelo também contra-ataca): antes 10, depois 11.
	# Mudou em 26/12/2026, pedido do John (vantagem entre tropas: +50% e -40%): antes 11, depois 14.
	# Mudou em 27/12/2026, pedido do John (a era pede abates; a 2ª evolução das torres espera a era): antes 14, depois 20.
	# Mudou em 28/12/2026, pedido do John (a 2ª era pede 60 abates, antes 100): antes 20, depois 18.
	# Mudou em 29/12/2026, pedido do John (lutas longas, opção B: vida dos dois lados e ataque das torres x 4, metade dos inimigos): antes 18.
	# Mudou de novo em 29/12/2026, pedido do John ("a luta em si está demorada": de 4 para 2 vezes; Heitor mais fraco): antes 11.
	# Mudou em 30/12/2026, pedido do John ("a vinda deve ser constante", mais pressão e pelotão maior: 65% mais inimigos, pelotões de até 12): antes 7.
	# Mudou em 30/12/2026, pedido do John (de 1 a 3 inimigos avulsos entre os pelotões, até o Aquiles cair): antes 2.
	assert_eq(r.abates_do_heroi, 8)
	# Mudou em 29/12/2026, pedido do John (lutas longas, opção B: vida dos dois lados e ataque das torres x 4, metade dos inimigos): antes 0.
	# Mudou em 30/12/2026, pedido do John (de 1 a 3 inimigos avulsos entre os pelotões, até o Aquiles cair): antes 1.
	assert_eq(r.quedas_do_heroi, 0)
	# Mudou em 26/12/2026, pedido do John (o herói no castelo também contra-ataca): antes 0, 6, 0, 12, 2, depois 0, 0, 0, 3, 9, 8.
	# Mudou em 26/12/2026, pedido do John (vantagem entre tropas: +50% e -40%): antes 0, 0, 0, 3, 9, 8, depois 0, 0, 0, 7, 13.
	# Mudou em 27/12/2026, pedido do John (a era pede abates; a 2ª evolução das torres espera a era): antes 0, 0, 0, 7, 13, depois 0, 0, 0, 10, 10.
	# Mudou em 28/12/2026, pedido do John (a 2ª era pede 60 abates, antes 100): antes 0, 0, 0, 10, 10, depois 0, 0, 0, 9, 11.
	# Mudou em 29/12/2026, pedido do John (lutas longas, opção B: vida dos dois lados e ataque das torres x 4, metade dos inimigos): antes 0, 0, 0, 9, 11.
	# Mudou de novo em 29/12/2026, pedido do John ("a luta em si está demorada": de 4 para 2 vezes; Heitor mais fraco): antes 0, 0, 0, 0, 0, 0, 0, 0, 12, 8.
	# Mudou em 30/12/2026, pedido do John ("a vinda deve ser constante", mais pressão e pelotão maior: 65% mais inimigos, pelotões de até 12): antes 0, 0, 0, 0, 0, 0, 0, 0, 8, 12.
	# Mudou em 30/12/2026, pedido do John (de 1 a 3 inimigos avulsos entre os pelotões, até o Aquiles cair): antes 0, 0, 0, 0, 0, 0, 10, 10.
	assert_eq(r.valor_de("vidas perdidas por onda"), "0, 0, 0, 0, 7, 13")
	assert_eq(r.evolucoes_de_torre, 6)
