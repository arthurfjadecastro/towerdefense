class_name Tropas
extends RefCounted
## As tropas do jogador em campo, a bandeira de reunião, a última composição comprada e os
## presets (GDD §5.1 a §5.3).

## Na ordem de criação.
var em_campo: Array[Tropa] = []
## Vazia até a primeira compra.
var ultima_composicao: Array[FichaUnidade] = []
## A única bandeira de reunião (GDD §5.2): começa no portão e só se move.
var bandeira: Posicao

## Cada item é um `Array[FichaUnidade]`. Começa como cópia dos presets da fase.
var _presets: Array = []
var _nomes_dos_presets: Array[String] = []
var _proximo_id_de_tropa := 1
var _proximo_id_de_unidade := 1
var _formacao: Formacao
var _registro: Registro
var _eventos: Eventos


## Com `registro` e `eventos`, as ordens e as chegadas também são contadas e avisadas.
func _init(formacao: Formacao, presets_da_fase: Array[FichaPreset] = [], portao := Vector2.ZERO, registro: Registro = null, eventos: Eventos = null) -> void:
	_formacao = formacao
	for preset in presets_da_fase:
		_presets.append(preset.unidades.duplicate())
		_nomes_dos_presets.append(preset.nome)
	bandeira = Posicao.no_castelo(portao)
	_registro = registro
	_eventos = eventos


## Move a bandeira para o ponto válido mais próximo do toque (GDD §5.2). Não mexe nas tropas
## que já existem: só as próximas compras vão para o lugar novo.
func mover_bandeira(ponto: Vector2, mapa: Mapa) -> void:
	bandeira = mapa.posicao_mais_proxima(ponto)
	if _registro != null:
		_registro.registrar_movimento_da_bandeira()


## Manda a tropa para o ponto válido mais próximo do toque (GDD §5.3). Ela anda para lá a partir
## de onde está, em bloco: não existe ordem para uma unidade só. Devolve uma `Recusa`.
func mandar(id_da_tropa: int, ponto: Vector2, mapa: Mapa) -> StringName:
	var tropa := por_id(id_da_tropa)
	if tropa == null:
		return Recusa.TROPA_INEXISTENTE
	definir_ponto(tropa, mapa.posicao_mais_proxima(ponto), mapa)
	if _registro != null:
		_registro.registrar_ordem_de_movimento()
	return Recusa.NENHUMA


func quantidade_de_presets() -> int:
	return _presets.size()


func nome_do_preset(indice: int) -> String:
	if indice < 0 or indice >= _nomes_dos_presets.size():
		return ""
	return _nomes_dos_presets[indice]


func tem_preset(indice: int) -> bool:
	return indice >= 0 and indice < _presets.size()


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
func comprar(unidades: Array[FichaUnidade], economia: Economia, mapa: Mapa) -> StringName:
	return _comprar(unidades, &"montagem", economia, mapa)


## Compra o preset de índice `indice`; índice que não existe ou composição inválida é
## preset inválido. Devolve uma `Recusa`.
func comprar_preset(indice: int, economia: Economia, mapa: Mapa) -> StringName:
	var unidades := composicao_do_preset(indice)
	if not Composicao.e_valida(unidades):
		return Recusa.PRESET_INVALIDO
	return _comprar(unidades, &"preset", economia, mapa)


## Compra de novo a última composição comprada. Devolve uma `Recusa`.
func repetir_ultima(economia: Economia, mapa: Mapa) -> StringName:
	if not tem_ultima():
		return Recusa.SEM_TROPA_ANTERIOR
	return _comprar(ultima_composicao, &"repetir", economia, mapa)


## Confere a lista e o saldo, nesta ordem; aceita, paga, cria a tropa no portão, manda para a
## bandeira, põe as unidades nos lugares do bloco, conta e avisa. Devolve uma `Recusa`.
func _comprar(unidades: Array[FichaUnidade], origem: StringName, economia: Economia, mapa: Mapa) -> StringName:
	if not Composicao.e_valida(unidades):
		return Recusa.TROPA_INVALIDA
	var custo := Composicao.custo_de(unidades)
	if custo > economia.comida:
		return Recusa.SEM_COMIDA
	var pagou := economia.pagar_comida(custo)
	assert(pagou, "o saldo foi conferido antes: cobre o custo")
	var tropa := criar(unidades, Posicao.no_castelo(mapa.portao))
	definir_ponto(tropa, bandeira, mapa)
	colocar_no_lugar(tropa, mapa)
	if _registro != null:
		_registro.registrar_compra(unidades, origem, custo)
	if _eventos != null:
		_eventos.emitir(Evento.Tipo.TROPA_CRIADA, 0, -1, tropa.id)
	return Recusa.NENHUMA


## Cria a tropa e as suas unidades e guarda cópia da lista como última composição. A tropa
## defende o lugar onde nasce; para outro ponto, `definir_ponto`. Guarda cópia da posição.
func criar(unidades: Array[FichaUnidade], posicao: Posicao) -> Tropa:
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
func definir_ponto(tropa: Tropa, ponto: Posicao, mapa: Mapa) -> void:
	var mesmo_ponto := no_mesmo_ponto(tropa.ponto_de_defesa, ponto, mapa)
	tropa.ponto_de_defesa = ponto.copia()
	var ocupadas: Dictionary = {}
	for outra in em_campo:
		if outra != tropa and no_mesmo_ponto(outra.ponto_de_defesa, ponto, mapa):
			ocupadas[outra.vaga] = true
	if not mesmo_ponto or ocupadas.has(tropa.vaga):
		var vaga := 0
		while ocupadas.has(vaga):
			vaga += 1
		tropa.vaga = vaga


## Do mesmo tipo (as duas na mesma rota, ou as duas no castelo) e a menos de
## `distancia_do_mesmo_ponto` da formação, a pé.
func no_mesmo_ponto(a: Posicao, b: Posicao, mapa: Mapa) -> bool:
	if a.rota != b.rota:
		return false
	return mapa.distancia_a_pe(a, b) < _formacao.distancia_do_mesmo_ponto()


## Centro da fileira da frente da tropa no mapa: o ponto da posição atual dela mais o
## deslocamento da vaga. Os eixos são os da posição atual, então o bloco acompanha a rota.
func ancora(tropa: Tropa, mapa: Mapa) -> Vector2:
	var eixos := Formacao.eixos(tropa.posicao, mapa)
	return Formacao.no_mapa(mapa.ponto_de(tropa.posicao), eixos[0], eixos[1], _formacao.deslocamento_da_vaga(tropa.vaga))


## Onde está cada unidade da tropa, na ordem de `tropa.unidades`. O bloco é calculado pelas
## unidades que existem agora.
func lugares(tropa: Tropa, mapa: Mapa) -> PackedVector2Array:
	var eixos := Formacao.eixos(tropa.posicao, mapa)
	var centro := ancora(tropa, mapa)
	var pontos := PackedVector2Array()
	for local in _formacao.lugares(tropa.unidades.size()):
		pontos.append(Formacao.no_mapa(centro, eixos[0], eixos[1], local))
	return pontos


## Põe as unidades da tropa nos seus lugares do bloco, sem caminhar: é onde elas nascem.
func colocar_no_lugar(tropa: Tropa, mapa: Mapa) -> void:
	var pontos := lugares(tropa, mapa)
	for i in tropa.unidades.size():
		tropa.unidades[i].pos = pontos[i]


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


func esta_no_ponto(tropa: Tropa, mapa: Mapa) -> bool:
	return mapa.distancia_a_pe(tropa.posicao, tropa.ponto_de_defesa) <= Mapa.FOLGA_DA_CHEGADA


## Um passo de movimento (GDD §5.2): cada tropa fora do ponto de defesa anda o que a sua
## velocidade dá, sem passar do destino. Devolve as que chegaram neste passo.
func mover(mapa: Mapa, velocidade_base: float) -> Array[Tropa]:
	var chegaram: Array[Tropa] = []
	for tropa in em_campo:
		if tropa.unidades.is_empty() or esta_no_ponto(tropa, mapa):
			continue
		var distancia := tropa.velocidade() * velocidade_base * Relogio.DURACAO_DO_PASSO
		tropa.posicao = mapa.andar(tropa.posicao, tropa.ponto_de_defesa, distancia)
		if esta_no_ponto(tropa, mapa):
			tropa.posicao = tropa.ponto_de_defesa.copia()
			chegaram.append(tropa)
			if _eventos != null:
				_eventos.emitir(Evento.Tipo.TROPA_CHEGOU, 0, -1, tropa.id)
	return chegaram
