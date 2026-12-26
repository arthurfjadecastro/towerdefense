## Roda uma partida com ações marcadas por passo, sem tela: serve para testes reproduzíveis.


## Cada ação é `{ "passo": int, "fazer": Callable }`; a `Callable` recebe a partida. Antes de
## cada passo `n`, chama as ações marcadas para `n`, na ordem da lista; depois avança o passo.
## Para ao rodar `passos` passos ou quando a partida terminar.
static func rodar(partida: Partida, passos: int, acoes: Array[Dictionary]) -> void:
	for n in passos:
		if partida.estado != Partida.Estado.EM_CURSO:
			return
		for acao in acoes:
			if acao["passo"] == n:
				acao["fazer"].call(partida)
		partida.avancar_passo()


## Replay: roda a partida do zero repetindo a lista de comandos gravada, cada um no passo dele, até
## ela terminar ou rodar `limite` passos. Cada comando tem de ser aceito de novo. `ficha_de`
## recebe o id de uma unidade (texto) e devolve a ficha. `depois_do_passo`, se dada, recebe a partida
## logo depois de cada passo.
static func repetir_comandos(teste: GutTest, partida: Partida, comandos: Array[Comando], limite: int, ficha_de: Callable,
		depois_do_passo: Callable = Callable()) -> void:
	var proximo := 0
	for n in limite:
		while proximo < comandos.size() and comandos[proximo].passo == n:
			var comando := comandos[proximo]
			teste.assert_eq(_executar(partida, comando, ficha_de), Recusa.NENHUMA, comando.como_texto())
			proximo += 1
		if partida.estado != Partida.Estado.EM_CURSO:
			break
		partida.avancar_passo()
		if depois_do_passo.is_valid():
			depois_do_passo.call(partida)
	teste.assert_eq(proximo, comandos.size(), "todos os comandos foram repetidos")


static func _executar(p: Partida, comando: Comando, ficha_de: Callable) -> StringName:
	var d := comando.dados
	match comando.nome:
		&"chamar_primeira_onda":
			return p.chamar_primeira_onda()
		&"antecipar_onda":
			return p.antecipar_onda(d["origem"])
		&"comprar_tropa":
			match d["origem"]:
				&"repetir":
					return p.comprar_a_ultima_tropa()
				&"preset":
					return p.comprar_preset(d["preset"])
			return p.comprar_tropa(_fichas(d["unidades"], ficha_de))
		&"salvar_preset":
			return p.salvar_preset(d["preset"], _fichas(d["unidades"], ficha_de))
		&"mover_tropa":
			return p.mover_tropa(d["tropa"], Vector2(d["x"], d["y"]))
		&"atacar_inimigo":
			return p.atacar_inimigo(d["tropa"], d["inimigo"])
		&"construir_torre":
			return p.construir_torre(d["ponto"], d.get("tipo", 0))
		&"evoluir_torre":
			return p.evoluir_torre(d["ponto"])
		&"evoluir_era":
			return p.evoluir_era()
		&"ampliar_teto_de_tropas":
			return p.ampliar_teto_de_tropas()
		&"evoluir_tropa":
			return p.evoluir_tropa(ficha_de.call(d["unidade"]))
		&"reviver_heroi":
			return p.reviver_heroi()
		&"desistir":
			return p.desistir()
	return &"comando_desconhecido"


static func _fichas(ids: String, ficha_de: Callable) -> Array[FichaUnidade]:
	var lista: Array[FichaUnidade] = []
	for id in ids.split(","):
		lista.append(ficha_de.call(id))
	return lista


# O roteiro de defesa da praia que os dois testes de ponta a ponta jogam (R1, #118), um pelos comandos
# da partida e o outro pela tela. Aqui só as escolhas, lidas da partida; quem dá o comando é o teste.

## Onde ficam as tropas, em fração do comprimento da rota a partir da entrada.
const FRENTE := 0.55
const ATRAS := 0.7
## Ondas antecipadas assim que o sinalizador delas aparece, e por onde.
## Mudou no #209: antes as ondas 3, 6 e 9; depois da 2 à 9 (a 10 não, para a partida não encurtar no
## fim). Por quê, com os números da fase de ensaio: a primeira torre, a evolução dela e a segunda torre
## custam 300 + 150 + 300 = 750 de Ouro; a partida começa com 500, então a renda tem de dar 250. Com
## tropas mais fracas e inimigos mais fortes os abates caíram, e com as ondas 3, 6 e 9 a renda medida foi
## 116 dos abates + 73 das antecipações = 189 na partida inteira (o Ouro chegou a 239 no fim, e a segunda
## torre nunca saiu). O extra da antecipação vem da ficha da onda (até 10% do que ela rende em abates),
## não do equilíbrio; com as ondas 2 a 9 a renda medida foi 132 + 187 = 319, e a segunda torre sai no
## passo 8700 (8000 na tela).
## Conferido no #250 (abate em dobro, 750 de Ouro no começo): continua das ondas 2 a 9. O Ouro inicial
## passa a pagar a primeira torre e as duas evoluções dela, e a segunda torre sai com o Ouro dos abates e
## das antecipações (`EVOLUCOES_DA_PRIMEIRA_TORRE`).
const ANTECIPADAS := { 2: &"botao", 3: &"botao", 4: &"botao", 5: &"botao", 6: &"toque_duplo", 7: &"botao", 8: &"botao", 9: &"botao" }
## No começo desta onda o roteiro manda uma tropa para outra rota (`escolher_a_ordem`).
const ONDA_DA_ORDEM := 5
## A tropa que o roteiro compra para a ordem quando nenhuma está viva: a menor tropa válida, 2 arqueiros
## (100 de Comida). Mudou no #208: antes o reforço (2 infantarias e 2 arqueiros, 240 de Comida); sem
## renda e com o abate pela metade, na onda 5 da fase de ensaio nenhuma tropa estava viva e a Comida
## (164 no teste da partida) não pagava o reforço.
const TROPA_DA_ORDEM := [&"arqueiro", &"arqueiro"]
## Uma torre por rota: os pontos 2 (rota B), 0 (rota A) e 1 (rota C), construídos nesta ordem.
## Mudou no #202: cada torre passou a alcançar uma rota só (junto à borda dela, raio 4,5), antes os
## pontos 1, 2 e 3 (que alcançavam as três rotas), depois 0, 1 e 2.
## Mudou no #208: o Ouro inicial (500) paga uma torre só, antes três no começo; depois a do ponto 2 no
## começo (a onda 1 vem pela rota B) e as outras quando o Ouro dos abates der (`torre_a_comprar`). Nas
## partidas de teste o Ouro da fase paga a segunda torre, não a terceira.
## Mudou no #250: com o abate em dobro o Ouro da fase paga a segunda e a terceira torre (e a evolução
## delas); antes só a segunda.
## O teste da tela usa outra lista de propósito (`PONTOS_DE_TORRE` em `test_fase_inteira_na_tela.gd`):
## lá o terceiro ponto é o 3, que só alcança o fim da rota C, para ela deixar inimigos passarem.
const PONTOS_DE_TORRE := [2, 0, 1]
## Quantas vezes a primeira torre evolui no começo, logo depois de construída, com o Ouro inicial.
## Mudou no #250: o Ouro inicial passou de 500 para 750. Com a regra de antes (construir a primeira e
## evoluí-la uma vez, 450) sobravam 300, e a segunda torre saía no passo 100 com o Ouro do começo, não
## com o dos abates. Antes 0 no começo (a evolução saía no primeiro gasto, com os 200 que sobravam);
## depois 2 (300 + 150 + 300 = 750, todo o Ouro inicial): a compra seguinte, a segunda torre, só sai com
## o Ouro dos abates e das antecipações, que é o que os testes de ponta a ponta querem provar.
## Acoplada aos dados: construir (300) + as evoluções (150 + 300) = os 750 de Ouro iniciais da praia. Se o
## Ouro inicial ou os custos da torre mudarem, os testes acusam: a montagem dos testes de ponta a ponta
## afirma que a segunda torre é recusada por falta de Ouro logo depois dela, e `_praia_com_torres`, em
## `test_partida_na_praia.gd`, afirma o Ouro em 0 e a mesma recusa.
## Mudou em 16/12/2026, pedido do John (#274): a 2ª evolução da torre exige a Fortificação (500 de Ouro,
## #272), que o Ouro do começo não paga junto. Antes 2 (construir e evoluir duas vezes, 750); depois 1, e
## a segunda torre sai no começo também (`TORRES_DO_COMECO`): 300 + 150 + 300 = 750, todo o Ouro inicial;
## a terceira torre só sai com o Ouro dos abates e das antecipações.
const EVOLUCOES_DA_PRIMEIRA_TORRE := 1
## Torres construídas no começo (a primeira evoluída `EVOLUCOES_DA_PRIMEIRA_TORRE` vezes). Antes do #274, 1.
const TORRES_DO_COMECO := 2
## Mudou no #208: as rotas que recebem tropas no começo (3 infantarias na frente e 2 arqueiros atrás,
## 310 de Comida cada), dentro dos 700 de Comida; antes as três rotas (930).
## Conferido no #250 (1050 de Comida no começo): continuam as duas rotas (620); os 430 que sobram pagam
## o primeiro reforço no primeiro gasto. A rota C, por onde a onda 2
## também vem, pode receber reforço (`rota_mais_fraca`, entre todas as rotas). O teste da tela não usa
## esta lista de propósito: lá `ROTAS_DEFENDIDAS` são as únicas rotas com tropa, no começo e nos
## reforços (a C fica aberta), na ordem A, B.
const ROTAS_DO_COMECO := [1, 0]


static func ponto_da_rota(p: Partida, rota: int, fracao: float) -> Vector2:
	var r := p.mapa.rotas[rota]
	return r.ponto_em(r.comprimento * fracao)


## A ordem de movimento da `ONDA_DA_ORDEM`: que tropa vai, para que rota, se foi comprada na hora e, se
## a ordem não pôde ser dada, o porquê.
class OrdemDeMovimento:
	## Id da tropa; -1 se a ordem não foi dada.
	var tropa := -1
	var comprada := false
	var rota := -1
	## Vazio quando a ordem foi dada.
	var nao_dada := ""


## Quem recebe a ordem de movimento e para onde (#202): a tropa viva mais antiga (menor id, a ordem de
## criação), qualquer que seja a rota dela; o destino é `preferida`, ou a rota seguinte se ela já defende
## nela (sempre outra rota). Sem tropa viva, chama `comprar` (devolve se comprou; cada teste compra do
## seu jeito: pela partida ou pelo painel) e manda a comprada; se nem assim, a ordem não é dada e o
## motivo fica na ordem. Por quê: com a torre pela metade, as tropas do começo podem não estar vivas na
## onda 5 (antes ia sempre a tropa 2, os arqueiros da rota A).
static func escolher_a_ordem(p: Partida, preferida: int, comprar: Callable) -> OrdemDeMovimento:
	var ordem := OrdemDeMovimento.new()
	var tropa := _viva_mais_antiga(p)
	if tropa == null and comprar.call():
		tropa = _viva_mais_antiga(p)
		ordem.comprada = tropa != null
	if tropa == null:
		ordem.nao_dada = "nenhuma tropa viva na onda %d e nenhuma comprada (falta Comida)" % ONDA_DA_ORDEM
		return ordem
	ordem.tropa = tropa.id
	ordem.rota = preferida
	var ponto := tropa.ponto_de_defesa
	if not ponto.esta_no_castelo() and ponto.rota == preferida:
		ordem.rota = (preferida + 1) % p.mapa.rotas.size()
	return ordem


static func _viva_mais_antiga(p: Partida) -> Tropa:
	var escolhida: Tropa = null
	for tropa in p.tropas.em_campo:
		if not tropa.unidades.is_empty() and (escolhida == null or tropa.id < escolhida.id):
			escolhida = tropa
	return escolhida


## Entre as `rotas` (vazia: todas), a com menos unidades vivas defendendo nela; empate, a primeira.
static func rota_mais_fraca(p: Partida, rotas: Array = []) -> int:
	var vivas: Array[int] = []
	vivas.resize(p.mapa.rotas.size())
	vivas.fill(0)
	for tropa in p.tropas.em_campo:
		if not tropa.ponto_de_defesa.esta_no_castelo():
			vivas[tropa.ponto_de_defesa.rota] += tropa.unidades.size()
	var candidatas: Array = rotas if not rotas.is_empty() else range(vivas.size())
	var menor: int = candidatas[0]
	for rota: int in candidatas:
		if vivas[rota] < vivas[menor]:
			menor = rota
	return menor


## A torre de menor nível que a partida deixaria evoluir agora (empate, a construída antes). Nula se nenhuma.
static func torre_a_evoluir(p: Partida) -> Torre:
	var escolhida: Torre = null
	for torre in p.torres.construidas:
		if p.recusa_de_evoluir_torre(torre.ponto) != Recusa.NENHUMA:
			continue
		if escolhida == null or torre.nivel < escolhida.nivel:
			escolhida = torre
	return escolhida


## Vez da era (#272, #274): todas as torres dos `pontos` construídas, nenhuma compra de torre possível e
## alguma evolução esperando a era do castelo. O roteiro então compra a era seguinte (quando o Ouro dá).
static func vez_da_era(p: Partida, pontos: Array) -> bool:
	if ponto_sem_torre(p, pontos) >= 0 or torre_a_evoluir(p) != null:
		return false
	for torre in p.torres.construidas:
		if p.recusa_de_evoluir_torre(torre.ponto) == Recusa.ERA_INSUFICIENTE:
			return p.recusa_de_evoluir_era() == Recusa.NENHUMA
	return false


## O primeiro dos `pontos`, na ordem, ainda sem torre; -1 se todos têm.
static func ponto_sem_torre(p: Partida, pontos: Array) -> int:
	for ponto: int in pontos:
		if p.torres.no_ponto(ponto) == null:
			return ponto
	return -1


## O ponto em que o roteiro compra torre agora, construindo ou evoluindo; -1 se nenhum (#208). Cada torre
## construída evolui uma vez antes de a próxima ser construída; depois constrói a seguinte dos `pontos`,
## na ordem; com todas construídas, evolui a de menor nível. Se o Ouro não dá a compra da vez, espera
## juntar para ela (o Ouro vem dos abates). A primeira torre já sai do começo evoluída
## (`EVOLUCOES_DA_PRIMEIRA_TORRE`, #250).
static func torre_a_comprar(p: Partida, pontos: Array) -> int:
	for torre in p.torres.construidas:
		if torre.nivel == 0:
			return torre.ponto if p.recusa_de_evoluir_torre(torre.ponto) == Recusa.NENHUMA else -1
	var vazio := ponto_sem_torre(p, pontos)
	if vazio >= 0:
		return vazio if p.recusa_de_construir_torre(vazio) == Recusa.NENHUMA else -1
	var torre := torre_a_evoluir(p)
	return torre.ponto if torre != null else -1


## A Comida paga o reforço (o preset 1).
static func cabe_o_reforco(p: Partida) -> bool:
	var reforco := p.tropas.composicao_do_preset(0)
	return p.economia.comida >= Composicao.custo_de(reforco) and reforco.size() <= p.vagas_para_tropas()


## As fichas de `TROPA_DA_ORDEM`, na ordem.
static func tropa_da_ordem() -> Array[FichaUnidade]:
	var tropa: Array[FichaUnidade] = []
	for id: StringName in TROPA_DA_ORDEM:
		tropa.append(Catalogo.unidade(id))
	return tropa


## A Comida paga a tropa da ordem de movimento (`TROPA_DA_ORDEM`).
static func cabe_a_tropa_da_ordem(p: Partida) -> bool:
	return (p.economia.comida >= Composicao.custo_de(tropa_da_ordem())
			and TROPA_DA_ORDEM.size() <= p.vagas_para_tropas())


## As torres que a partida construiu e evoluiu, pelos comandos gravados: o texto de cada compra
## ("construir_torre 2 no passo 0") e quantas foram construídas depois do passo 0.
class TorresDosComandos:
	var textos := PackedStringArray()
	var construidas_depois := 0


static func torres_dos_comandos(p: Partida) -> TorresDosComandos:
	var torres := TorresDosComandos.new()
	for comando in p.comandos:
		if comando.nome in [&"construir_torre", &"evoluir_torre"]:
			torres.textos.append("%s %d no passo %d" % [comando.nome, comando.dados["ponto"], comando.passo])
		if comando.nome == &"construir_torre" and comando.passo > 0:
			torres.construidas_depois += 1
	return torres


## O reforço alterna: preset, Repetir, preset...
static func reforco_por_repetir(p: Partida) -> bool:
	return p.registro.compras_por_preset > p.registro.compras_por_repetir


## Se a próxima onda é das antecipadas e o pedido seria aceito agora, a origem dele; senão `&""`.
static func antecipacao_agora(p: Partida) -> StringName:
	var seguinte := p.ondas.iniciadas + 1
	if p.ondas.ja_comecou() and ANTECIPADAS.has(seguinte) and p.recusa_de_pedir_onda() == Recusa.NENHUMA:
		return ANTECIPADAS[seguinte]
	return &""


## Um retrato do estado para comparar duas execuções no meio do caminho, não só no fim: passo,
## vidas, Comida, Ouro, posição e vida de cada unidade e `s` e vida de cada inimigo.
static func resumo_do_estado(p: Partida) -> String:
	var partes := PackedStringArray(["passo %d vidas %d comida %d ouro %d" % [p.relogio.passo, p.vidas, p.economia.comida, p.economia.ouro]])
	for tropa in p.tropas.em_campo:
		for unidade in tropa.unidades:
			partes.append("u%d %s %s" % [unidade.id, unidade.vida, unidade.pos])
	for inimigo in p.inimigos:
		partes.append("i%d %s %s" % [inimigo.id, inimigo.s, inimigo.vida])
	return " | ".join(partes)


## Acompanha uma partida passo a passo, por fora do registro, para conferir o registro no fim (R1,
## #118): os menores saldos e as vidas em todo passo e, pelos eventos, quantos inimigos entraram,
## morreram e chegaram, e em que rota e onda cada vida saiu (a rota e a onda vêm do próprio inimigo,
## guardadas quando ele entra). Chame `depois_do_passo` logo depois de cada passo: ele recolhe os
## eventos da partida.
class Conferencia:
	var menor_comida := 1 << 30
	var menor_ouro := 1 << 30
	var menores_vidas := 1 << 30
	var maiores_vidas := -1
	var entraram := 0
	var morreram := 0
	var chegadas_por_rota: Array[int] = []
	var vidas_por_rota: Array[int] = []
	## Onda -> vidas perdidas nela.
	var vidas_por_onda := {}
	## Id do inimigo -> [rota, onda].
	var _de_onde := {}

	## `eventos_do_passo`, se dados, são os eventos que o chamador já recolheu da partida neste passo (a
	## fila se esvazia ao recolher): valem no lugar de recolher de novo.
	func depois_do_passo(p: Partida, eventos_do_passo: Array[Evento] = []) -> void:
		if vidas_por_rota.is_empty():
			for _i in p.mapa.rotas.size():
				vidas_por_rota.append(0)
				chegadas_por_rota.append(0)
		for evento in (eventos_do_passo if not eventos_do_passo.is_empty() else p.recolher_eventos()):
			match evento.tipo:
				Evento.Tipo.INIMIGO_ENTROU:
					entraram += 1
					for inimigo in p.inimigos:
						if inimigo.id == evento.inimigo:
							_de_onde[inimigo.id] = [inimigo.rota, inimigo.onda]
				Evento.Tipo.INIMIGO_MORREU:
					morreram += 1
				Evento.Tipo.INIMIGO_CHEGOU:
					var rota: int = _de_onde[evento.inimigo][0]
					var onda: int = _de_onde[evento.inimigo][1]
					chegadas_por_rota[rota] += 1
					vidas_por_rota[rota] += evento.valor
					vidas_por_onda[onda] = vidas_por_onda.get(onda, 0) + evento.valor
		menor_comida = mini(menor_comida, p.economia.comida)
		menor_ouro = mini(menor_ouro, p.economia.ouro)
		menores_vidas = mini(menores_vidas, p.vidas)
		maiores_vidas = maxi(maiores_vidas, p.vidas)

	## O registro da partida que acabou bate com o que foi visto passo a passo e consigo mesmo.
	func conferir(teste: GutTest, p: Partida) -> void:
		var r := p.registro
		var fase := p.fase
		teste.assert_eq(Conferencia.soma(r.abates_por_fonte) + r.abates_do_heroi, r.abates, "abates por fonte e do herói somam os abates")
		teste.assert_eq(r.abates, morreram, "abates = inimigos mortos vistos")
		teste.assert_eq(r.inimigos_criados, entraram, "criados = inimigos que entraram")
		teste.assert_eq(r.inimigos_criados, r.abates + Conferencia.soma(r.chegadas_por_rota) + p.inimigos.size(),
				"criados = abatidos + chegaram + vivos no fim")
		teste.assert_eq(r.chegadas_por_rota, chegadas_por_rota, "chegadas por rota")
		teste.assert_eq(r.vidas_perdidas_por_rota, vidas_por_rota, "vidas perdidas por rota")
		for onda in maxi(r.vidas_perdidas_por_onda.size(), 11):
			var registrada: int = r.vidas_perdidas_por_onda[onda] if onda < r.vidas_perdidas_por_onda.size() else 0
			teste.assert_eq(registrada, vidas_por_onda.get(onda, 0), "vidas perdidas na onda %d" % onda)
		teste.assert_eq(Conferencia.soma(r.vidas_perdidas_por_rota), fase.vidas - r.vidas_no_fim, "vidas perdidas somam as que faltam")
		teste.assert_eq(Conferencia.soma(r.vidas_perdidas_por_onda), fase.vidas - r.vidas_no_fim, "por onda também")
		teste.assert_eq(r.vidas_no_fim, p.vidas)
		teste.assert_eq(r.tropas_compradas, r.compras_por_montagem + r.compras_por_repetir + r.compras_por_preset)
		teste.assert_eq(r.composicao_das_compras.size(), r.tropas_compradas, "uma composição por compra")
		teste.assert_eq(p.economia.comida, fase.comida_inicial + r.comida_por_tempo + r.comida_por_abate
				+ r.comida_por_retorno + r.comida_por_antecipacao - r.comida_gasta_em_tropas, "conta da Comida")
		teste.assert_eq(p.economia.ouro, fase.ouro_inicial + r.ouro_por_tempo + r.ouro_por_abate
				+ r.ouro_por_antecipacao - r.ouro_gasto_em_torres - r.ouro_gasto_em_eras - r.ouro_gasto_em_tetos, "conta do Ouro")
		teste.assert_true(menor_comida >= 0, "Comida nunca negativa (menor %d)" % menor_comida)
		teste.assert_true(menor_ouro >= 0, "Ouro nunca negativo (menor %d)" % menor_ouro)
		teste.assert_true(menores_vidas >= 0 and maiores_vidas <= fase.vidas,
				"vidas entre 0 e %d (de %d a %d)" % [fase.vidas, menores_vidas, maiores_vidas])
		if r.resultado == Partida.Estado.DERROTA:
			# Mudou em 16/12/2026, pedido de John (#278): o chefe que chega ao castelo também derrota.
			# Antes só as vidas em zero; depois as vidas em zero ou o chefe no castelo.
			teste.assert_true(r.vidas_no_fim == 0 or p.castelo.chefe_chegou,
					"sem desistir, a derrota é com as vidas em zero ou com o chefe no castelo (vidas %d)" % r.vidas_no_fim)
		else:
			teste.assert_eq(r.resultado, Partida.Estado.VITORIA)
			teste.assert_eq(p.inimigos.size(), 0, "vitória sem inimigo vivo")
			teste.assert_true(p.ondas.entrada_encerrada(), "e com a entrada encerrada")

	static func soma(lista: Array) -> int:
		var total := 0
		for n: int in lista:
			total += n
		return total
