extends GutTest
# A praia de Troia inteira, do começo ao fim, com defesa de verdade e só pelos comandos da `Partida`
# (R1, #118; desenho do Marco 1, seção 12). Não fixa quem ganha nem número de balanceamento: fixa
# que a partida termina, sem erro, que duas execuções (o roteiro e o replay da lista de comandos
# dele) são iguais e que o registro é coerente. Lê os `.tres` da fase, por isso mora em `testes/dados`.

const Roteiro := preload("res://testes/apoio/roteiro.gd")

const LIMITE_DE_PASSOS := 30000
## A primeira onda é chamada aos 30 s, com as tropas já a caminho dos pontos.
const PASSO_DA_PRIMEIRA_ONDA := 600
## O roteiro olha o saldo e gasta a cada 5 s de partida.
const GASTAR_A_CADA := 100
## Ondas antecipadas assim que o sinalizador delas aparece, e por onde.
const ANTECIPADAS := { 3: &"botao", 6: &"toque_duplo", 9: &"botao" }
## No começo desta onda os arqueiros da rota A (a tropa 2) vão para a rota C.
const ONDA_DA_TRAVESSIA := 5
const TROPA_DA_TRAVESSIA := 2
## Onde ficam as tropas, em fração do comprimento da rota a partir da entrada.
const FRENTE := 0.55
const ATRAS := 0.7
## Os pontos de torre 1, 2 e 3 alcançam as três rotas; o Ouro inicial paga três torres.
const PONTOS_DE_TORRE := [1, 2, 3]


## O que uma partida jogada deixou para os testes conferirem.
class Jogada:
	var partida: Partida
	var menor_comida := 1 << 30
	var menor_ouro := 1 << 30
	var menores_vidas := 1 << 30
	var maiores_vidas := -1
	## Da tropa mandada de uma rota para outra: o passo da ordem, o da chegada e quantos passos da
	## marcha ela ficou sem andar.
	var passo_da_ordem := -1
	var chegou := -1
	var sem_andar := 0
	var milissegundos := 0


## As partidas custam segundos: cada uma roda uma vez só no arquivo, no primeiro teste que a pede
## (um erro do motor ou `push_error` nela reprova esse teste).
static var _com_defesa: Jogada
static var _replay: Partida
static var _sem_defesa: Jogada


func after_all() -> void:
	_com_defesa = null
	_replay = null
	_sem_defesa = null


func _inf() -> FichaUnidade:
	return Catalogo.unidade(&"infantaria")


func _arq() -> FichaUnidade:
	return Catalogo.unidade(&"arqueiro")


func _lista(fichas: Array) -> Array[FichaUnidade]:
	var lista: Array[FichaUnidade] = []
	lista.assign(fichas)
	return lista


func _ponto(partida: Partida, rota: int, fracao: float) -> Vector2:
	var r := partida.mapa.rotas[rota]
	return r.ponto_em(r.comprimento * fracao)


## Três torres, e em cada rota uma tropa de 3 infantarias na frente e uma de 2 arqueiros atrás
## (930 de Comida); o reforço fica no preset 1.
func _montar_a_defesa(p: Partida) -> void:
	for ponto: int in PONTOS_DE_TORRE:
		assert_eq(p.construir_torre(ponto), Recusa.NENHUMA)
	for rota in 3:
		assert_eq(p.mover_bandeira(_ponto(p, rota, FRENTE)), Recusa.NENHUMA)
		assert_eq(p.comprar_tropa(_lista([_inf(), _inf(), _inf()])), Recusa.NENHUMA)
		assert_eq(p.mover_bandeira(_ponto(p, rota, ATRAS)), Recusa.NENHUMA)
		assert_eq(p.comprar_tropa(_lista([_arq(), _arq()])), Recusa.NENHUMA)
	assert_eq(p.salvar_preset(0, _lista([_inf(), _inf(), _arq(), _arq()])), Recusa.NENHUMA)


## Gasta o que tem: evolui a torre de menor nível enquanto o Ouro dá; reforça com o preset (ou com
## Repetir, alternando) a rota com menos unidades vivas, levando a bandeira à frente dela.
func _gastar(p: Partida) -> void:
	var evoluiu := true
	while evoluiu:
		evoluiu = false
		var escolhida := -1
		for torre in p.torres.construidas:
			if p.recusa_de_evoluir_torre(torre.ponto) != Recusa.NENHUMA:
				continue
			if escolhida < 0 or torre.nivel < p.torres.no_ponto(escolhida).nivel:
				escolhida = torre.ponto
		if escolhida >= 0:
			assert_eq(p.evoluir_torre(escolhida), Recusa.NENHUMA)
			evoluiu = true
	if p.economia.comida < Composicao.custo_de(p.tropas.composicao_do_preset(0)):
		return
	var rota := _rota_mais_fraca(p)
	var frente := p.mapa.posicao_mais_proxima(_ponto(p, rota, FRENTE))
	if not p.tropas.no_mesmo_ponto(p.bandeira, frente):
		assert_eq(p.mover_bandeira(_ponto(p, rota, FRENTE)), Recusa.NENHUMA)
	if p.registro.compras_por_preset > p.registro.compras_por_repetir:
		assert_eq(p.repetir_ultima_tropa(), Recusa.NENHUMA)
	else:
		assert_eq(p.comprar_preset(0), Recusa.NENHUMA)


## A rota com menos unidades vivas defendendo nela; empate, a de menor índice.
func _rota_mais_fraca(p: Partida) -> int:
	var vivas: Array[int] = [0, 0, 0]
	for tropa in p.tropas.em_campo:
		if not tropa.ponto_de_defesa.esta_no_castelo():
			vivas[tropa.ponto_de_defesa.rota] += tropa.unidades.size()
	var menor := 0
	for rota in 3:
		if vivas[rota] < vivas[menor]:
			menor = rota
	return menor


## A onda seguinte, se é das antecipadas, começa no primeiro passo em que o sinalizador dela aparece.
func _antecipar_se_for_a_hora(p: Partida) -> void:
	var seguinte := p.ondas.iniciadas + 1
	if p.ondas.ja_comecou() and ANTECIPADAS.has(seguinte) and p.recusa_de_pedir_onda() == Recusa.NENHUMA:
		assert_eq(p.antecipar_onda(ANTECIPADAS[seguinte]), Recusa.NENHUMA)


## Joga a praia até o fim (ou até o limite de passos). Sem defesa, só chama e antecipa as ondas nos
## mesmos momentos.
func _jogar(com_defesa: bool) -> Jogada:
	var inicio := Time.get_ticks_msec()
	var j := Jogada.new()
	var p := Partida.new(Catalogo.fase(&"praia_de_troia"))
	j.partida = p
	var travessia: Tropa = null
	for n in LIMITE_DE_PASSOS:
		if not p.em_curso():
			break
		if com_defesa and n == 0:
			_montar_a_defesa(p)
		if n == PASSO_DA_PRIMEIRA_ONDA:
			assert_eq(p.chamar_primeira_onda(), Recusa.NENHUMA)
		_antecipar_se_for_a_hora(p)
		if com_defesa and n % GASTAR_A_CADA == 0 and n > 0:
			_gastar(p)
		if com_defesa and j.passo_da_ordem < 0 and p.ondas.iniciadas == ONDA_DA_TRAVESSIA:
			travessia = p.tropas.por_id(TROPA_DA_TRAVESSIA)
			assert_not_null(travessia, "a tropa da travessia está viva na onda %d" % ONDA_DA_TRAVESSIA)
			assert_eq(p.mover_tropa(TROPA_DA_TRAVESSIA, _ponto(p, 2, ATRAS)), Recusa.NENHUMA)
			j.passo_da_ordem = n
		var em_marcha := travessia != null and j.chegou < 0 and not p.tropas.esta_no_ponto(travessia)
		var antes := p.mapa.ponto_de(travessia.posicao) if em_marcha else Vector2.ZERO
		p.avancar_passo()
		if em_marcha:
			if p.mapa.ponto_de(travessia.posicao).is_equal_approx(antes):
				j.sem_andar += 1
			if p.tropas.esta_no_ponto(travessia):
				j.chegou = p.relogio.passo
		j.menor_comida = mini(j.menor_comida, p.economia.comida)
		j.menor_ouro = mini(j.menor_ouro, p.economia.ouro)
		j.menores_vidas = mini(j.menores_vidas, p.vidas)
		j.maiores_vidas = maxi(j.maiores_vidas, p.vidas)
	j.milissegundos = Time.get_ticks_msec() - inicio
	return j


func _jogada_com_defesa() -> Jogada:
	if _com_defesa == null:
		_com_defesa = _jogar(true)
		gut.p("com defesa: %d ms" % _com_defesa.milissegundos)
	return _com_defesa


func _repetir_os_comandos(comandos: Array[Comando]) -> Partida:
	var p := Partida.new(Catalogo.fase(&"praia_de_troia"))
	Roteiro.repetir_comandos(self, p, comandos, LIMITE_DE_PASSOS, func(id: String) -> FichaUnidade: return Catalogo.unidade(StringName(id)))
	return p


func _soma(lista: Array) -> int:
	var total := 0
	for n: int in lista:
		total += n
	return total


func test_a_partida_com_defesa_termina_antes_do_limite() -> void:
	var p := _jogada_com_defesa().partida
	assert_false(p.em_curso(), "a partida terminou")
	assert_lt(p.relogio.passo, LIMITE_DE_PASSOS)
	assert_eq(p.registro.passos, p.relogio.passo)
	assert_eq(p.ondas.iniciadas, 10, "as dez ondas começaram")


func test_o_roteiro_usa_todos_os_comandos_de_jogo() -> void:
	var r := _jogada_com_defesa().partida.registro
	assert_eq(r.torres_construidas, 3)
	assert_gt(r.evolucoes_de_torre, 0)
	assert_gt(r.compras_por_montagem, 0)
	assert_gt(r.compras_por_preset, 0)
	assert_gt(r.compras_por_repetir, 0)
	assert_gt(r.movimentos_da_bandeira, 0)
	assert_eq(r.ordens_de_movimento, 1)
	assert_eq(r.antecipacoes, ANTECIPADAS.size())
	assert_eq(r.antecipacoes_por_toque_duplo, 1)


func test_a_tropa_mandada_para_outra_rota_chega_sem_parar() -> void:
	var j := _jogada_com_defesa()
	assert_gt(j.passo_da_ordem, 0, "a ordem foi dada")
	assert_gt(j.chegou, j.passo_da_ordem, "e a tropa chegou")
	assert_eq(j.sem_andar, 0, "em marcha, ela anda todo passo")
	var tropa := j.partida.tropas.por_id(TROPA_DA_TRAVESSIA)
	if tropa != null:
		assert_eq(tropa.ponto_de_defesa.rota, 2)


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


## Onde cada tropa em campo está e defende, e a vida de cada unidade: o registro só conta, e uma
## tropa num lugar um pouco diferente pode não mudar nenhum número dele.
func _estado_das_tropas(p: Partida) -> Array[String]:
	var estado: Array[String] = []
	for tropa in p.tropas.em_campo:
		estado.append("tropa %d em %s, defende %s" % [tropa.id, p.mapa.ponto_de(tropa.posicao), p.mapa.ponto_de(tropa.ponto_de_defesa)])
		for unidade in tropa.unidades:
			estado.append("unidade %d: %s em %s" % [unidade.id, unidade.vida, unidade.pos])
	return estado


func test_o_registro_e_coerente() -> void:
	var j := _jogada_com_defesa()
	var p := j.partida
	var r := p.registro
	var fase := p.fase
	assert_eq(_soma(r.abates_por_fonte), r.abates, "abates por fonte somam os abates")
	assert_eq(r.inimigos_criados, r.abates + _soma(r.chegadas_por_rota) + p.inimigos.size(),
			"criados = abatidos + chegaram + vivos no fim")
	assert_eq(_soma(r.vidas_perdidas_por_rota), fase.vidas - r.vidas_no_fim, "vidas perdidas por rota")
	assert_eq(_soma(r.vidas_perdidas_por_onda), fase.vidas - r.vidas_no_fim, "vidas perdidas por onda")
	assert_eq(r.vidas_no_fim, p.vidas)
	assert_eq(r.tropas_compradas, r.compras_por_montagem + r.compras_por_repetir + r.compras_por_preset)
	assert_eq(r.composicao_das_compras.size(), r.tropas_compradas, "uma composição por compra")
	assert_eq(r.inicio_das_ondas.size(), 10)
	assert_eq(p.economia.comida, fase.comida_inicial + r.comida_por_tempo + r.comida_por_abate
			+ r.comida_por_retorno + r.comida_por_antecipacao - r.comida_gasta_em_tropas, "conta da Comida")
	assert_eq(p.economia.ouro, fase.ouro_inicial + r.ouro_por_tempo + r.ouro_por_abate
			+ r.ouro_por_antecipacao - r.ouro_gasto_em_torres, "conta do Ouro")
	assert_true(j.menor_comida >= 0, "Comida nunca negativa (menor %d)" % j.menor_comida)
	assert_true(j.menor_ouro >= 0, "Ouro nunca negativo (menor %d)" % j.menor_ouro)
	assert_true(j.menores_vidas >= 0 and j.maiores_vidas <= fase.vidas,
			"vidas entre 0 e %d (de %d a %d)" % [fase.vidas, j.menores_vidas, j.maiores_vidas])
	if r.resultado == Partida.Estado.DERROTA:
		assert_eq(r.vidas_no_fim, 0)
	else:
		assert_eq(r.resultado, Partida.Estado.VITORIA)
		assert_eq(p.inimigos.size(), 0)


func test_sem_defesa_perde_e_a_defesa_abate_mais_e_perde_menos_vidas() -> void:
	var com := _jogada_com_defesa().partida
	if _sem_defesa == null:
		_sem_defesa = _jogar(false)
		gut.p("sem defesa: %d ms" % _sem_defesa.milissegundos)
	var sem := _sem_defesa.partida
	assert_eq(sem.estado, Partida.Estado.DERROTA)
	assert_gt(com.registro.abates, sem.registro.abates)
	assert_gt(com.vidas, sem.vidas)
