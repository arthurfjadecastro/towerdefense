class_name Tropas
extends RefCounted
## As tropas do jogador em campo, a última composição comprada e os presets (GDD §5.1 a §5.3), e o
## lugar e o passo de cada unidade no bloco (GDD §5.4). A tropa comprada defende o portão (#252).

## Defesa do castelo (pedido do John, 18/12/2026): até quantos u antes do fim da rota o arqueiro inimigo
## ainda está "na borda" dela e tira a tropa do castelo (`defender_o_castelo`).
const BORDA_DA_ROTA := 3.0

## Na ordem de criação.
var em_campo: Array[Tropa] = []
## Vazia até a primeira compra.
var ultima_composicao: Array[FichaUnidade] = []
## As evoluções das linhas (#273): a compra sai com a ficha atual de cada unidade. Nula (sistemas
## montados fora da partida, nos testes): a compra usa as fichas dadas.
var evolucoes: EvolucoesDasTropas

## Cada item é um `Array[FichaUnidade]`. Começa como cópia dos presets da fase.
var _presets: Array = []
var _nomes_dos_presets: Array[String] = []
var _proximo_id_de_tropa := 1
var _proximo_id_de_unidade := 1
var _fase: FichaFase
var _mapa: Mapa
var _formacao: Formacao
var _economia: Economia
var _registro: Registro
var _eventos: Eventos


## A formação, os presets e a velocidade base vêm da fase; o portão, do mapa.
func _init(fase: FichaFase, mapa: Mapa, economia: Economia, registro: Registro, eventos: Eventos) -> void:
	_fase = fase
	_mapa = mapa
	_formacao = Formacao.new(fase)
	_economia = economia
	_registro = registro
	_eventos = eventos
	for preset in fase.presets:
		_presets.append(preset.unidades.duplicate())
		_nomes_dos_presets.append(preset.nome)


## Manda a tropa para o ponto válido mais próximo do toque (GDD §5.3). Ela anda para lá a partir
## de onde está, em bloco: não existe ordem para uma unidade só. Devolve uma `Recusa`.
## A ordem do jogador vale mais que o contra-ataque: o `Combate.soltar_tropa`, que a `Partida` chama em
## seguida, apaga a perseguição e a volta das unidades dela (#280).
func mandar(id_da_tropa: int, ponto: Vector2) -> StringName:
	var tropa := por_id(id_da_tropa)
	if tropa == null:
		return Recusa.TROPA_INEXISTENTE
	definir_ponto(tropa, _mapa.posicao_mais_proxima(ponto))
	tropa.alvo_da_ordem = 0
	tropa.juntar_com = 0
	tropa.volta_ao_castelo = null
	_registro.registrar_ordem_de_movimento()
	return Recusa.NENHUMA


## Junção (#264): manda a tropa `id_da_tropa` para o ponto do `id_do_destino`, que precisa estar parado
## nele, e guarda com quem ela vai se juntar. Conta como ordem de movimento. Sem limite de unidades.
## Devolve uma `Recusa`.
func juntar(id_da_tropa: int, id_do_destino: int) -> StringName:
	var tropa := por_id(id_da_tropa)
	var destino := por_id(id_do_destino)
	if tropa == null or destino == null or tropa.unidades.is_empty() or destino.unidades.is_empty():
		return Recusa.TROPA_INEXISTENTE
	if tropa == destino:
		return Recusa.MESMA_TROPA
	if tropa.e_heroi() or destino.e_heroi():
		return Recusa.HEROI_NAO_JUNTA
	# Parado no ponto e sem junção própria pendente: quem vai juntar com outra é como se já estivesse em marcha.
	if not esta_no_ponto(destino) or destino.juntar_com != 0:
		return Recusa.TROPA_EM_MARCHA
	definir_ponto(tropa, destino.ponto_de_defesa)
	# A vaga do próprio destino, não uma livre ao lado: a origem anda direto até ele (sem o desvio
	# lateral que o John viu em 13/12/2026) e some ao chegar.
	tropa.vaga = destino.vaga
	tropa.alvo_da_ordem = 0
	tropa.juntar_com = destino.id
	tropa.volta_ao_castelo = null
	_registro.registrar_ordem_de_movimento()
	return Recusa.NENHUMA


## No começo do passo: cada tropa que chegou ao ponto do destino da junção passa as unidades para ele e
## sai de campo (avisa com `TROPA_JUNTADA`). Destino morto, fora de campo ou fora daquele ponto (mandado
## para outro, em marcha): a junção se desfaz e ela fica como está.
func juntar_as_que_chegaram() -> void:
	var juntadas: Array[Tropa] = []
	for tropa in em_campo:
		if tropa.juntar_com == 0 or tropa.unidades.is_empty() or not esta_no_ponto(tropa):
			continue
		var destino := por_id(tropa.juntar_com)
		if (destino == null or destino.unidades.is_empty() or destino.juntar_com != 0
				or not esta_no_ponto(destino) or not no_mesmo_ponto(destino.ponto_de_defesa, tropa.ponto_de_defesa)):
			tropa.juntar_com = 0
			continue
		for unidade in tropa.unidades:
			unidade.tropa = destino.id
			destino.unidades.append(unidade)
		tropa.unidades.clear()
		juntadas.append(tropa)
		_eventos.emitir(Evento.Tipo.TROPA_JUNTADA, 0, -1, destino.id, tropa.id)
	for tropa in juntadas:
		em_campo.erase(tropa)


## Ordem de ataque (#238): manda a tropa para o ponto de encontro com o inimigo, calculado uma vez,
## agora (`PontoDeEncontro`), e guarda o alvo. Conta como ordem de movimento no registro. Quem chama
## já conferiu que o inimigo existe. Devolve uma `Recusa`.
func atacar(id_da_tropa: int, inimigo: Inimigo) -> StringName:
	var tropa := por_id(id_da_tropa)
	if tropa == null:
		return Recusa.TROPA_INEXISTENTE
	definir_ponto(tropa, PontoDeEncontro.calcular(_mapa, tropa, inimigo, _fase.velocidade_base))
	tropa.alvo_da_ordem = inimigo.id
	tropa.juntar_com = 0
	tropa.volta_ao_castelo = null
	_registro.registrar_ordem_de_movimento()
	return Recusa.NENHUMA


## Contra-ataque (#237, #280; GDD v0.11, §11.4; decisões do John #290 e #292): a `unidade` atingida de longe
## pelo `atirador` sai do bloco e vai sozinha até ele, pela rota; a tropa não sai do ponto de defesa. Dado
## pelo jogo: não conta como ordem do jogador. Só vai a unidade viva de corpo a corpo e com capacidade de
## bloqueio (`bloqueio` >= 1: quem não bloqueia não teria como lutar com ele), sem alvo (quem
## bloqueia ou ajuda não larga a luta), de tropa parada no ponto, sem junção pendente, com o atirador
## perseguível (`vale_perseguir`). Quem já persegue um arqueiro que continua valendo (`inimigos`: os que
## estão em campo) não troca: o primeiro vale até morrer ou sair. A ordem de ataque do jogador na tropa
## (`alvo_da_ordem`) não impede. Devolve se ela foi.
func contra_atacar(unidade: Unidade, atirador: Inimigo, inimigos: Array[Inimigo]) -> bool:
	if unidade.vida <= 0.0 or not unidade.ficha.e_corpo_a_corpo() or unidade.ficha.bloqueio < 1 or unidade.alvo != 0:
		return false
	var tropa := por_id(unidade.tropa)
	if tropa == null or tropa.juntar_com != 0 or not esta_no_ponto(tropa) or not vale_perseguir(tropa, atirador):
		return false
	if unidade.contra_ataque != 0:
		for inimigo in inimigos:
			if inimigo.id == unidade.contra_ataque and vale_perseguir(tropa, inimigo):
				return false
	unidade.contra_ataque = atirador.id
	unidade.voltando = false
	return true


## Defesa do castelo (pedido do John, 18/12/2026): a tropa parada no castelo, atingida pelo arqueiro
## `atirador` que invadiu a área do castelo ou está na borda da rota (a até `BORDA_DA_ROTA` u do fim dela),
## sai inteira para neutralizá-lo, na hora: vai até onde ele está (ele para para atirar) e guarda o ponto para onde volta (`Tropa.volta_ao_castelo`). Não é ordem do jogador
## e não conta no registro. Não sai: o herói (ele tem a regra dele), a tropa em marcha ou com junção
## pendente, a que já saiu atrás de outro, a sem corpo a corpo vivo que bloqueie e a que tem unidade em luta
## corpo a corpo (a defesa vem primeiro). A `unidade` atingida tem de estar viva. Devolve se ela saiu; quem
## chama solta os vínculos dela (`Combate.soltar_tropa`).
func defender_o_castelo(unidade: Unidade, atirador: Inimigo) -> bool:
	var tropa := por_id(unidade.tropa)
	if tropa == null or unidade.vida <= 0.0 or not tropa.ponto_de_defesa.esta_no_castelo() or tropa.e_heroi():
		return false
	if tropa.juntar_com != 0 or tropa.volta_ao_castelo != null or not esta_no_ponto(tropa):
		return false
	if atirador.fora_da_rota or atirador.s < _mapa.rotas[atirador.rota].comprimento - BORDA_DA_ROTA:
		return false
	var quem_bloqueia := false
	for da_tropa in tropa.unidades:
		if da_tropa.alvo != 0:
			return false
		if da_tropa.vida > 0.0 and da_tropa.ficha.e_corpo_a_corpo() and da_tropa.ficha.bloqueio >= 1:
			quem_bloqueia = true
	if not quem_bloqueia:
		return false
	var volta := tropa.ponto_de_defesa.copia()
	var onde := Posicao.na_rota(atirador.rota, atirador.s)
	if atirador.s > _mapa.rotas[atirador.rota].comprimento:
		onde = _mapa.posicao_mais_proxima(_mapa.ponto_no_caminho(atirador.rota, atirador.s))
	definir_ponto(tropa, onde)
	tropa.alvo_da_ordem = atirador.id
	tropa.volta_ao_castelo = volta
	return true


## Fim da defesa do castelo: a tropa que saiu atrás do arqueiro invasor volta ao ponto dela no castelo
## quando ele não está mais em campo (`vivos`: os ids dos inimigos em campo) e nenhuma unidade dela está
## em luta corpo a corpo. Sem ordem do jogador nem registro.
func voltar_ao_castelo(vivos: Dictionary) -> void:
	for tropa in em_campo:
		if tropa.volta_ao_castelo == null or vivos.has(tropa.alvo_da_ordem):
			continue
		var em_luta := false
		for unidade in tropa.unidades:
			if unidade.alvo != 0:
				em_luta = true
		if em_luta:
			continue
		definir_ponto(tropa, tropa.volta_ao_castelo)
		tropa.alvo_da_ordem = 0
		tropa.volta_ao_castelo = null


## O arqueiro `inimigo`, em campo, vale como alvo do contra-ataque de uma unidade da `tropa` (#280): o ponto
## de defesa é numa rota (não no castelo) e ele está no caminho, na mesma rota e dentro do trecho dela (nunca
## sai da própria rota). Fora disso a perseguição acaba e a unidade volta.
func vale_perseguir(tropa: Tropa, inimigo: Inimigo) -> bool:
	var ponto := tropa.ponto_de_defesa
	if ponto.esta_no_castelo() or inimigo.fora_da_rota or inimigo.rota != ponto.rota:
		return false
	return inimigo.s <= _mapa.rotas[ponto.rota].comprimento


func quantidade_de_presets() -> int:
	return _presets.size()


func nome_do_preset(indice: int) -> String:
	if indice < 0 or indice >= _nomes_dos_presets.size():
		return ""
	return _nomes_dos_presets[indice]


func tem_preset(indice: int) -> bool:
	return indice >= 0 and indice < _presets.size()


## Um preset que ainda não guarda tropa nenhuma (a partida começa assim, GDD §5.1). Falso se o
## índice não existe.
func preset_vazio(indice: int) -> bool:
	return tem_preset(indice) and _presets[indice].is_empty()


## Vazia se o índice não existe.
func composicao_do_preset(indice: int) -> Array[FichaUnidade]:
	var lista: Array[FichaUnidade] = []
	if tem_preset(indice):
		lista.assign(_presets[indice])
	return lista


## Guarda cópia; quem chama já validou o índice e a lista.
func guardar_preset(indice: int, unidades: Array[FichaUnidade]) -> void:
	_presets[indice] = unidades.duplicate()


## Troca a composição de um preset, se o índice existe e a lista vale. Devolve uma `Recusa`.
func salvar_preset(indice: int, unidades: Array[FichaUnidade]) -> StringName:
	if not tem_preset(indice):
		return Recusa.PRESET_INVALIDO
	if not Composicao.e_valida(unidades):
		return Recusa.TROPA_INVALIDA
	guardar_preset(indice, unidades)
	return Recusa.NENHUMA


## Compra uma tropa montada pelo jogador (GDD §5.1). Devolve uma `Recusa`.
func comprar(unidades: Array[FichaUnidade]) -> StringName:
	if not Composicao.e_valida(unidades):
		return Recusa.TROPA_INVALIDA
	return _comprar(unidades, &"montagem")


## Compra o preset de índice `indice`; índice que não existe ou composição inválida é
## preset inválido, e preset sem unidades é preset vazio. Devolve uma `Recusa`.
func comprar_preset(indice: int) -> StringName:
	if preset_vazio(indice):
		return Recusa.PRESET_VAZIO
	var unidades := composicao_do_preset(indice)
	if not Composicao.e_valida(unidades):
		return Recusa.PRESET_INVALIDO
	return _comprar(unidades, &"preset")


## Compra de novo a última composição comprada, como compra por Repetir: a tela chama quando a
## montagem que Repetir carregou é comprada sem mudança (#203). Devolve uma `Recusa`.
func comprar_a_ultima() -> StringName:
	if not tem_ultima():
		return Recusa.SEM_TROPA_ANTERIOR
	# A última saiu de uma compra, mas `criar` também é chamada direto (nos testes).
	if not Composicao.e_valida(ultima_composicao):
		return Recusa.TROPA_INVALIDA
	return _comprar(ultima_composicao, &"repetir")


## Quem chama já conferiu a lista. Confere o saldo; aceita, paga, cria a tropa no portão com o ponto
## de defesa no portão (a menor vaga livre entre as que esperam ali, #252), põe as unidades nos lugares
## do bloco, conta e avisa. Devolve uma `Recusa`.
func _comprar(unidades: Array[FichaUnidade], origem: StringName) -> StringName:
	if evolucoes != null:
		unidades = evolucoes.atuais(unidades)
	var custo := Composicao.custo_de(unidades)
	if not _economia.pode_pagar_comida(custo):
		return Recusa.SEM_COMIDA
	var pagou := _economia.pagar_comida(custo)
	assert(pagou, "o saldo foi conferido antes: cobre o custo")
	var portao := Posicao.no_castelo(_mapa.portao)
	var tropa := criar(unidades, portao)
	definir_ponto(tropa, portao)
	colocar_no_lugar(tropa)
	_registro.registrar_compra(unidades, origem, custo)
	_eventos.emitir(Evento.Tipo.TROPA_CRIADA, 0, -1, tropa.id)
	return Recusa.NENHUMA


## Cria a tropa e as suas unidades e guarda cópia da lista como última composição (a do herói, #277,
## não: `guardar_como_ultima` falso). A tropa defende o lugar onde nasce; para outro ponto,
## `definir_ponto`. Guarda cópia da posição.
func criar(unidades: Array[FichaUnidade], posicao: Posicao, guardar_como_ultima: bool = true) -> Tropa:
	var tropa := Tropa.new()
	tropa.id = _proximo_id_de_tropa
	_proximo_id_de_tropa += 1
	tropa.posicao = posicao.copia()
	tropa.ponto_de_defesa = posicao.copia()
	for ficha in unidades:
		var unidade := Unidade.new()
		unidade.id = _proximo_id_de_unidade
		_proximo_id_de_unidade += 1
		unidade.ficha = ficha
		unidade.vida = ficha.vida
		unidade.tropa = tropa.id
		tropa.unidades.append(unidade)
	em_campo.append(tropa)
	if guardar_como_ultima:
		ultima_composicao = unidades.duplicate()
	return tropa


func tem_ultima() -> bool:
	return not ultima_composicao.is_empty()


## Nulo se não existe.
func por_id(id: int) -> Tropa:
	for tropa in em_campo:
		if tropa.id == id:
			return tropa
	return null


## Dá um ponto de defesa à tropa e escolhe a vaga dela nesse ponto: a menor livre entre as
## tropas que defendem o mesmo ponto. As outras não trocam de vaga. Quem continua no mesmo
## ponto fica com a vaga, a não ser que outra tropa já a ocupe (a recém-criada, por exemplo).
func definir_ponto(tropa: Tropa, ponto: Posicao) -> void:
	var mesmo_ponto := no_mesmo_ponto(tropa.ponto_de_defesa, ponto)
	tropa.ponto_de_defesa = ponto.copia()
	var ocupadas: Dictionary = {}
	for outra in em_campo:
		if outra != tropa and no_mesmo_ponto(outra.ponto_de_defesa, ponto):
			ocupadas[outra.vaga] = true
	if not mesmo_ponto or ocupadas.has(tropa.vaga):
		var vaga := 0
		while ocupadas.has(vaga):
			vaga += 1
		tropa.vaga = vaga


## Do mesmo tipo (as duas na mesma rota, ou as duas no castelo) e a menos de
## `distancia_do_mesmo_ponto` da formação, a pé.
func no_mesmo_ponto(a: Posicao, b: Posicao) -> bool:
	if a.rota != b.rota:
		return false
	return _mapa.distancia_a_pe(a, b) < _formacao.distancia_do_mesmo_ponto()


## Centro da fileira da frente da tropa no mapa: o ponto da posição atual dela mais o
## deslocamento da vaga. Os eixos são os da posição atual, então o bloco acompanha a rota.
func ancora(tropa: Tropa) -> Vector2:
	var na_fila := _lugar_na_fila(tropa)
	if na_fila != null:
		return _mapa.ponto_de(na_fila)
	var eixos := Formacao.eixos(tropa.posicao, _mapa)
	return Formacao.no_mapa(_mapa.ponto_de(tropa.posicao), eixos[0], eixos[1], _deslocamento_da_vaga(tropa))


## Numa rota estreita (decisão #232), a vaga da tropa parada num ponto de rota fica na própria rota,
## seguindo o caminho dela, e as que não cabem, abaixo, no campo do castelo: `Formacao.s_da_vaga_na_rota`. Em marcha, o bloco vai com ela, sem recuo
## (`_deslocamento_da_vaga`). Fora desse caso, null.
func _lugar_na_fila(tropa: Tropa) -> Posicao:
	if not _formacao.em_fila_na_rota() or tropa.ponto_de_defesa.esta_no_castelo() or tropa.posicao.esta_no_castelo():
		return null
	if not esta_no_ponto(tropa):
		return null
	var rota := tropa.posicao.rota
	var s := _formacao.s_da_vaga_na_rota(tropa.posicao.s, tropa.vaga, _mapa.comprimento_ate_o_portao(rota))
	if s <= _mapa.rotas[rota].comprimento:
		return Posicao.na_rota(rota, s)
	# Abaixo do fim da rota: no campo do castelo, no caminho até o portão.
	return Posicao.no_castelo(_mapa.ponto_no_caminho(rota, s))


## Para quem espera no portão (o ponto de defesa é "o mesmo ponto" do portão, a regra que agrupa as
## vagas), as fileiras crescem para a frente, rumo às rotas, porque atrás fica o castelo (#252). Vale para
## a comprada e para a mandada de volta ao portão. Numa rota, nunca fora dela (decisão #232):
## `deslocamento_da_vaga_na_rota`. Em outro ponto do castelo, para trás, como sempre.
func _deslocamento_da_vaga(tropa: Tropa) -> Vector2:
	if no_mesmo_ponto(tropa.ponto_de_defesa, Posicao.no_castelo(_mapa.portao)):
		return _formacao.deslocamento_da_vaga_no_portao(tropa.vaga, _mapa)
	if not tropa.ponto_de_defesa.esta_no_castelo():
		# Em fila, a vaga só vale parada no ponto (`_lugar_na_fila`); em marcha o bloco anda sem recuo,
		# senão as vagas altas ficariam dentro do castelo, ou à frente da tropa e depois atrás dela.
		if _formacao.em_fila_na_rota():
			return Vector2.ZERO
		return _formacao.deslocamento_da_vaga_na_rota(tropa.vaga)
	return _formacao.deslocamento_da_vaga(tropa.vaga)


## Onde está cada unidade da tropa, na ordem de `tropa.unidades`. O bloco é calculado pelas
## unidades que existem agora.
func lugares(tropa: Tropa) -> PackedVector2Array:
	var na_fila := _lugar_na_fila(tropa)
	var eixos := Formacao.eixos(tropa.posicao if na_fila == null else na_fila, _mapa)
	var centro := ancora(tropa)
	var pontos := PackedVector2Array()
	var postos := PackedInt32Array()
	for unidade in tropa.unidades:
		postos.append(Formacao.posto_da_linha(unidade.ficha))
	for local in _formacao.lugares_por_linha(postos):
		pontos.append(Formacao.no_mapa(centro, eixos[0], eixos[1], local))
	return pontos


## Põe as unidades da tropa nos seus lugares do bloco, sem caminhar: é onde elas nascem.
func colocar_no_lugar(tropa: Tropa) -> void:
	var pontos := lugares(tropa)
	for i in tropa.unidades.size():
		tropa.unidades[i].pos = pontos[i]


## Um passo de movimento das unidades, depois do das tropas (`inimigo_por_id`: o índice do passo). Com
## alvo vivo, a unidade anda em linha reta até o contato com ele (a prioridade de sempre; a volta pendente
## espera). Sem alvo, e perseguindo um arqueiro (`Unidade.contra_ataque`, #280), anda pela rota até o
## contato com ele (`Mapa.andar_pela_rota`). Acabada a perseguição (`Unidade.voltando`), volta pela rota ao
## lugar dela no bloco e termina exatamente nele, e só aí a marca apaga. Senão, anda para o seu lugar no
## bloco (e apaga a marca, se o ponto de defesa é no castelo). O lugar anda junto com a tropa, e a unidade
## é pelo menos tão rápida quanto a tropa; sem alvo e fora do lugar ela se reagrupa mais rápido (fator da
## fase), senão quem ficou para trás nunca alcançaria o bloco em movimento. A volta usa a mesma velocidade.
func mover_unidades(inimigo_por_id: Dictionary) -> void:
	for tropa in em_campo:
		var pontos := lugares(tropa)
		var em_rota := not tropa.ponto_de_defesa.esta_no_castelo()
		for i in tropa.unidades.size():
			var unidade := tropa.unidades[i]
			var passo := unidade.ficha.velocidade * _fase.velocidade_base * Relogio.DURACAO_DO_PASSO
			var perseguido: Inimigo = null
			if unidade.contra_ataque != 0:
				perseguido = inimigo_por_id.get(unidade.contra_ataque)
			if inimigo_por_id.has(unidade.alvo):
				unidade.pos = Mapa.aproximar(unidade.pos, _mapa.ponto_do(inimigo_por_id[unidade.alvo]), passo, _fase.contato_corpo_a_corpo)
			elif perseguido != null:
				unidade.pos = _mapa.andar_pela_rota(unidade.pos, _mapa.ponto_do(perseguido), perseguido.rota, passo, _fase.contato_corpo_a_corpo)
			elif unidade.voltando and em_rota:
				unidade.pos = _mapa.andar_pela_rota(unidade.pos, pontos[i], tropa.ponto_de_defesa.rota, passo * _fase.fator_de_reagrupamento)
				unidade.voltando = unidade.pos != pontos[i]
			else:
				unidade.voltando = false
				unidade.pos = Mapa.aproximar(unidade.pos, pontos[i], passo * _fase.fator_de_reagrupamento)


## Tira das tropas as unidades sem vida e as devolve, na ordem das tropas e das unidades.
func retirar_mortas() -> Array[Unidade]:
	var mortas: Array[Unidade] = []
	for tropa in em_campo:
		var da_tropa: Array[Unidade] = []
		for unidade in tropa.unidades:
			if unidade.vida <= 0.0:
				da_tropa.append(unidade)
		for unidade in da_tropa:
			tropa.unidades.erase(unidade)
		mortas.append_array(da_tropa)
	return mortas


## Tira de campo as tropas que ficaram sem unidades e as devolve. Não há reforço (GDD §5.1), e
## a vaga delas fica livre para a próxima tropa mandada ao mesmo ponto.
func retirar_vazias() -> Array[Tropa]:
	var vazias: Array[Tropa] = []
	for tropa in em_campo:
		if tropa.unidades.is_empty():
			vazias.append(tropa)
	for tropa in vazias:
		em_campo.erase(tropa)
	return vazias


func esta_no_ponto(tropa: Tropa) -> bool:
	return tropa.esta_no_ponto(_mapa)


## Um passo de movimento (GDD §5.2): cada tropa fora do ponto de defesa anda o que a sua
## velocidade dá, sem passar do destino. Ela não para por inimigo nenhum: a ordem é inviolável
## (#142, opção C). Devolve as que chegaram neste passo.
func mover() -> Array[Tropa]:
	var chegaram: Array[Tropa] = []
	for tropa in em_campo:
		if tropa.unidades.is_empty() or esta_no_ponto(tropa):
			continue
		var distancia := tropa.velocidade() * _fase.velocidade_base * Relogio.DURACAO_DO_PASSO
		tropa.posicao = _mapa.andar(tropa.posicao, tropa.ponto_de_defesa, distancia)
		if esta_no_ponto(tropa):
			tropa.posicao = tropa.ponto_de_defesa.copia()
			chegaram.append(tropa)
			_eventos.emitir(Evento.Tipo.TROPA_CHEGOU, 0, -1, tropa.id)
	return chegaram
