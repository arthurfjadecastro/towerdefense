class_name Tropas
extends RefCounted
## As tropas do jogador em campo, a última composição comprada e os presets (GDD §5.1 a §5.3), e o
## lugar e o passo de cada unidade no bloco (GDD §5.4). A tropa comprada defende o portão (#252).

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
## de onde está, em bloco: não existe ordem para uma unidade só. Como toda ordem do jogador, apaga a
## volta do contra-ataque (#280). Devolve uma `Recusa`.
func mandar(id_da_tropa: int, ponto: Vector2) -> StringName:
	var tropa := por_id(id_da_tropa)
	if tropa == null:
		return Recusa.TROPA_INEXISTENTE
	definir_ponto(tropa, _mapa.posicao_mais_proxima(ponto))
	tropa.alvo_da_ordem = 0
	tropa.juntar_com = 0
	tropa.ponto_de_volta = null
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
	tropa.ponto_de_volta = null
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
	tropa.alvo_do_contra_ataque = false
	tropa.juntar_com = 0
	# Ordem de ataque do jogador: morto o alvo, ela fica onde a luta terminou (GDD v0.11, §7.3), sem volta.
	tropa.ponto_de_volta = null
	_registro.registrar_ordem_de_movimento()
	return Recusa.NENHUMA


## Contra-ataque (#237): a tropa parada, atingida de longe pelo `atirador`, vai sozinha até ele, como na
## ordem de ataque, mas dada pelo jogo: não conta como ordem do jogador. Só quem tem corpo a corpo vivo,
## parada num ponto de rota, sem unidade de corpo a corpo já em luta, e com o atirador na mesma rota, no
## trecho da rota (nunca sai da própria rota). Devolve se ela foi.
## A ordem de ataque do jogador, com o alvo vivo, vale mais (o combate zera a do alvo morto), menos
## quando o próprio alvo atira nela: ele parou antes do ponto de encontro e ela vai até ele (#264). O
## alvo de um contra-ataque anterior não vale mais que o seguinte (#264). A junção vale mais.
## O contra-ataque dado pelo jogo guarda o ponto de defesa de antes (`Tropa.ponto_de_volta`), para a
## volta (#280; GDD v0.11, §11.4); com um já guardado (contra-ataque em cadeia), vale o primeiro. O
## alvo da ordem do jogador que atira nela não guarda nada: continua sendo a ordem do jogador, e ela fica
## onde a luta terminar (§7.3).
func contra_atacar(tropa: Tropa, atirador: Inimigo) -> bool:
	if tropa.unidades.is_empty() or tropa.maior_raio(false) < 0.0 or not esta_no_ponto(tropa):
		return false
	if tropa.juntar_com != 0:
		return false
	if tropa.alvo_da_ordem != 0 and tropa.alvo_da_ordem != atirador.id and not tropa.alvo_do_contra_ataque:
		return false
	var ponto := tropa.ponto_de_defesa
	if ponto.esta_no_castelo() or atirador.fora_da_rota or atirador.rota != ponto.rota:
		return false
	var comprimento := _mapa.rotas[ponto.rota].comprimento
	if atirador.s > comprimento:
		return false
	for unidade in tropa.unidades:
		if unidade.alvo != 0 and unidade.ficha.e_corpo_a_corpo():
			return false
	var encontro := PontoDeEncontro.calcular(_mapa, tropa, atirador, _fase.velocidade_base)
	if encontro.esta_no_castelo() or encontro.rota != ponto.rota:
		encontro = Posicao.na_rota(ponto.rota, comprimento)
	definir_ponto(tropa, encontro)
	if tropa.alvo_da_ordem != atirador.id:
		tropa.alvo_do_contra_ataque = true
	if tropa.alvo_do_contra_ataque and tropa.ponto_de_volta == null:
		tropa.ponto_de_volta = ponto.copia()
	tropa.alvo_da_ordem = atirador.id
	tropa.juntar_com = 0
	return true


## A volta do contra-ataque (#280; GDD v0.11, §11.4: "Depois do contra-ataque, a tropa volta ao ponto de
## defesa"). O contra-ataque acabou quando o alvo dele não está mais vivo em campo (morreu, por qualquer
## fonte, ou chegou ao portão) e nenhuma unidade da tropa tem alvo vivo (a luta corpo a corpo com outro
## inimigo não é largada; o inimigo que só bate numa unidade dela como presa, sem bloqueio, não segura
## a volta e fica solto). Aí a tropa recebe de volta o ponto guardado e marcha até ele, mesmo que
## ainda estivesse a caminho do alvo (meia-volta). Dada pelo jogo: não conta como ordem de movimento.
## Em marcha, vale a regra da marcha (§7.3): ela não luta nem contra-ataca até chegar. `inimigos`: os
## vivos em campo, já sem os mortos e os chegados do passo. Devolve as que receberam a volta, para o
## `Combate` soltar os vínculos delas, como numa ordem.
func voltar_dos_contra_ataques(inimigos: Array[Inimigo]) -> Array[Tropa]:
	var voltaram: Array[Tropa] = []
	# Os ids dos vivos, montados só se alguma tropa tem volta pendente.
	var vivos: Dictionary = {}
	var montado := false
	for tropa in em_campo:
		if tropa.ponto_de_volta == null:
			continue
		if not montado:
			for inimigo in inimigos:
				vivos[inimigo.id] = true
			montado = true
		if vivos.has(tropa.alvo_da_ordem) or _tem_alvo_vivo(tropa, vivos):
			continue
		definir_ponto(tropa, tropa.ponto_de_volta)
		tropa.ponto_de_volta = null
		tropa.alvo_da_ordem = 0
		tropa.alvo_do_contra_ataque = false
		voltaram.append(tropa)
	return voltaram


## Alguma unidade da tropa bloqueia ou ajuda contra um inimigo de `vivos` (ids).
static func _tem_alvo_vivo(tropa: Tropa, vivos: Dictionary) -> bool:
	for unidade in tropa.unidades:
		if vivos.has(unidade.alvo):
			return true
	return false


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


## Um passo de movimento das unidades, depois do das tropas. Com alvo (`inimigo_por_id`: o índice
## do passo), a unidade anda em linha reta até o contato com ele; sem alvo, para o seu lugar no
## bloco. O lugar anda junto com a tropa, e a unidade é pelo menos tão rápida quanto a tropa; sem
## alvo e fora do lugar ela se reagrupa mais rápido (fator da fase), senão quem ficou para trás nunca
## alcançaria o bloco em movimento.
func mover_unidades(inimigo_por_id: Dictionary) -> void:
	for tropa in em_campo:
		var pontos := lugares(tropa)
		for i in tropa.unidades.size():
			var unidade := tropa.unidades[i]
			var passo := unidade.ficha.velocidade * _fase.velocidade_base * Relogio.DURACAO_DO_PASSO
			if inimigo_por_id.has(unidade.alvo):
				unidade.pos = Mapa.aproximar(unidade.pos, _mapa.ponto_do(inimigo_por_id[unidade.alvo]), passo, _fase.contato_corpo_a_corpo)
			else:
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
