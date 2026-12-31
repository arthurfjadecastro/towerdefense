class_name Castelo
extends RefCounted
## O castelo (GDD §3.4 e §10): as vidas, o inimigo que chega ao portão e as estrelas. E as eras
## (#272, GDD §8): pagas em Ouro no toque, com uma obra; a era nova só vale no fim dela.

## O chefe chegou ao castelo (#278): a fase termina em derrota, mesmo com vidas sobrando.
var chefe_chegou := false
var vidas: int
## A era que vale, a partir de 1 (a primeira das eras da fase). Os testes de tela escrevem nela.
var era := 1
## A era em obra, ou 0 sem obra.
var era_em_obra := 0
## Passos que faltam para a obra acabar, e quantos ela tem ao todo.
var passos_da_obra := 0
var _passos_da_obra_ao_todo := 0

var _fase: FichaFase
var _mapa: Mapa
var _registro: Registro
var _eventos: Eventos


func _init(fase: FichaFase, mapa: Mapa, registro: Registro, eventos: Eventos) -> void:
	_fase = fase
	_mapa = mapa
	_registro = registro
	_eventos = eventos
	vidas = fase.vidas


## Tira da lista quem chegou ao portão (decisão #83: o fim da rota não tira vida); cada um tira
## as suas vidas, na ordem da lista. Desde 21/12/2026 (pedido do John), com a porta do castelo na fase, conta
## a chegada à porta, depois do portão (`Mapa.falta_para_a_porta`). Devolve os que chegaram, nessa ordem.
func receber_chegadas(inimigos: Array[Inimigo]) -> Array[Inimigo]:
	var chegaram: Array[Inimigo] = []
	for inimigo in inimigos:
		if _mapa.falta_para_a_porta(inimigo) <= Mapa.FOLGA_DA_CHEGADA:
			chegaram.append(inimigo)
	for inimigo in chegaram:
		inimigos.erase(inimigo)
		# Com as vidas já em zero (duas chegadas no mesmo passo) a chegada ainda conta
		# no registro e no evento, com zero vidas tiradas.
		if inimigo.ficha.chefe:
			chefe_chegou = true
		var tiradas := mini(inimigo.ficha.vidas_que_tira, vidas)
		vidas -= tiradas
		_registro.registrar_chegada(inimigo.rota, inimigo.onda, tiradas)
		_eventos.emitir(Evento.Tipo.INIMIGO_CHEGOU, inimigo.id, inimigo.rota, tiradas)
	return chegaram


## Sem vidas, ou com o chefe no castelo (#278, GDD §4.4): derrota na hora.
func caiu() -> bool:
	return vidas <= 0 or chefe_chegou


## A ficha da era seguinte à que vale, ou nula na última (ou numa fase sem eras).
func proxima_era() -> FichaEra:
	return _fase.eras[era] if era < _fase.eras.size() else null


## O nome da era que vale (vazio numa fase sem eras).
func nome_da_era() -> String:
	return _fase.eras[era - 1].nome if era - 1 < _fase.eras.size() else ""


## Quanto da obra já andou, de 0 a 1 (0 sem obra).
func fracao_da_obra() -> float:
	if era_em_obra == 0 or _passos_da_obra_ao_todo == 0:
		return 0.0
	return 1.0 - float(passos_da_obra) / _passos_da_obra_ao_todo


## Quantos inimigos falta abater para poder comprar a era seguinte; 0 com a barra cheia ou na última era.
func abates_que_faltam() -> int:
	var proxima := proxima_era()
	return maxi(0, proxima.abates_para_evoluir - _registro.abates) if proxima != null else 0


## A barra de abates da era seguinte, de 0 a 1 (1 se ela não pede abates).
func fracao_dos_abates() -> float:
	var falta := abates_que_faltam()
	return 1.0 - float(falta) / proxima_era().abates_para_evoluir if falta > 0 else 1.0


## Por que `evoluir_era` recusaria agora, nesta ordem: obra em andamento, nível máximo, sem abates e sem Ouro.
func recusa_de_evoluir_era(economia: Economia) -> StringName:
	if era_em_obra != 0:
		return Recusa.OBRA_EM_ANDAMENTO
	var proxima := proxima_era()
	if proxima == null:
		return Recusa.NIVEL_MAXIMO
	if abates_que_faltam() > 0:
		return Recusa.SEM_ABATES
	if not economia.pode_pagar_ouro(proxima.custo_ouro):
		return Recusa.SEM_OURO
	return Recusa.NENHUMA


## Paga a era seguinte e começa a obra dela. Devolve uma `Recusa`.
func evoluir_era(economia: Economia) -> StringName:
	var recusa := recusa_de_evoluir_era(economia)
	if recusa != Recusa.NENHUMA:
		return recusa
	var proxima := proxima_era()
	var pagou := economia.pagar_ouro(proxima.custo_ouro)
	assert(pagou, "o Ouro foi conferido antes: cobre o custo")
	_registro.registrar_evolucao_de_era(proxima.custo_ouro)
	era_em_obra = era + 1
	_passos_da_obra_ao_todo = Relogio.passos_de(proxima.segundos_da_obra)
	passos_da_obra = _passos_da_obra_ao_todo
	_eventos.emitir(Evento.Tipo.ERA_EM_OBRA, 0, -1, era_em_obra)
	if passos_da_obra <= 0:
		_concluir_obra()
	return Recusa.NENHUMA


## Um passo da obra, no começo do passo da partida; no último, a era nova passa a valer.
func avancar_obra() -> void:
	if era_em_obra == 0:
		return
	passos_da_obra -= 1
	if passos_da_obra <= 0:
		_concluir_obra()


func _concluir_obra() -> void:
	era = era_em_obra
	era_em_obra = 0
	passos_da_obra = 0
	_eventos.emitir(Evento.Tipo.ERA_SUBIU, 0, -1, era)


## Pelas vidas que sobraram, com os limites da fase. Só valem na vitória: quem sabe dela é a `Partida`.
func estrelas() -> int:
	if vidas >= _fase.estrelas_3_a_partir_de:
		return 3
	if vidas >= _fase.estrelas_2_a_partir_de:
		return 2
	return 1
