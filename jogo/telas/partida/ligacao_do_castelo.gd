class_name LigacaoDoCastelo
extends RefCounted
## Liga o painel do castelo à partida: abre e fecha, reabastece o painel a cada quadro e
## traduz o que o jogador pede em comandos (GDD §5.1). A tela só chama; o painel não conhece
## a partida e a partida não conhece o painel. Também esconde a etiqueta `Castelo` do mapa enquanto o
## painel está aberto (#200), por qualquer caminho que o abra ou feche.

## O jogador tocou no castelo e o painel abriu.
signal aberto

## Depois de uma compra aceita (a tropa nasce no portão e espera ali): o que fazer em seguida. Vai na
## segunda linha do botão Treinar tropa, no lugar do destino (`PainelDoCastelo.DESTINO_DA_TROPA`), por
## isso é curto.
const AVISO_DA_TROPA_NO_PORTAO := "Tropa no portão: feche e toque nela"
## O saldo visto antes da primeira conta: nenhum saldo de Comida é negativo.
const SALDO_AINDA_NAO_VISTO := -1

var painel: PainelDoCastelo
## A etiqueta `Castelo` do mapa (`VistaDoMapa.etiqueta_do_castelo`), ou nula.
var etiqueta: Node3D:
	set(valor):
		etiqueta = valor
		_mostrar_a_etiqueta()

## Quantas vezes o quadro refez o que a ligação guarda (o custo da última tropa, quando a lista ou as fichas
## mudam) ou viu o saldo mudar. O Repetir não depende do saldo (carrega sempre, #280): o contador só conta,
## para os testes conferirem que quadros iguais não refazem nada.
var refeitos := 0

var _partida: Partida
var _ultima_vista: Array[FichaUnidade] = []
var _custo_da_ultima := 0
## O último saldo visto, só para o `refeitos` contar a mudança dele (nada mais depende dele).
var _saldo_visto := SALDO_AINDA_NAO_VISTO
## A versão das evoluções das tropas já passada às cartas (#273).
var _versao_vista := 0


func _init(partida: Partida, painel_do_castelo: PainelDoCastelo) -> void:
	_partida = partida
	painel = painel_do_castelo
	painel.comprar.connect(_ao_comprar)
	painel.repetir.connect(_ao_repetir)
	painel.fechar.connect(fechar)
	painel.evoluir_era.connect(_ao_evoluir_era)
	painel.ampliar_teto.connect(_ao_ampliar_o_teto)
	painel.evoluir_tropa.connect(_ao_evoluir_tropa)
	painel.visibility_changed.connect(_mostrar_a_etiqueta)
	# Os blocos da aba das eras nascem aqui, com a tela, e não no meio da partida.
	_mostrar_as_eras()


## Não abre com a partida encerrada. Devolve se abriu.
func abrir() -> bool:
	if not _partida.em_curso():
		return false
	painel.visible = true
	atualizar()
	aberto.emit()
	return true


func fechar() -> void:
	painel.visible = false


func _mostrar_a_etiqueta() -> void:
	if etiqueta != null:
		etiqueta.visible = not painel.visible


## Chamar a cada quadro.
func atualizar() -> void:
	if not painel.visible:
		return
	var ultima := _partida.tropas.ultima_composicao
	var saldo := _partida.economia.comida
	# A última tropa é uma lista nova a cada compra: a mesma lista e o mesmo saldo não refazem nada.
	var mudou_a_lista := not is_same(ultima, _ultima_vista)
	var evoluiu := _partida.evolucoes.versao != _versao_vista
	if evoluiu:
		_versao_vista = _partida.evolucoes.versao
		painel.trocar_cartas(_partida.evolucoes.atuais(painel.cartas()))
	if mudou_a_lista or evoluiu or saldo != _saldo_visto:
		if mudou_a_lista or evoluiu:
			# A última tropa sai, por Repetir, com a ficha atual de cada linha (#273).
			_custo_da_ultima = Composicao.custo_de(_partida.ultima_tropa())
		_ultima_vista = ultima
		_saldo_visto = saldo
		refeitos += 1
	var era_do_proximo := _partida.teto.era_da_proxima()
	painel.atualizar(saldo, _partida.tropas.tem_ultima(), _custo_da_ultima, _partida.unidades_em_campo(),
			_partida.teto_de_tropas(), TetoDeTropas.teto_com(_partida.fase, _partida.teto.compradas + 1) if era_do_proximo > 0 else 0,
			era_do_proximo)
	_mostrar_as_evolucoes_das_cartas()
	_mostrar_as_eras()


func _mostrar_as_eras() -> void:
	var castelo := _partida.castelo
	var segundos := ceili(castelo.passos_da_obra / float(Relogio.PASSOS_POR_SEGUNDO))
	painel.eras.mostrar(_partida.fase.eras, castelo.era, castelo.era_em_obra, segundos, _partida.recusa_de_evoluir_era(),
			_partida.registro.abates)
	painel.eras.mostrar_o_teto(_partida.fase.teto_de_tropas, TetoDeTropas.eras_com_ampliacao(_partida.fase),
			_partida.teto.compradas, _partida.recusa_de_ampliar_teto_de_tropas())


## A seta, a divisa e a borda de cada carta (#273), pela regra do núcleo.
func _mostrar_as_evolucoes_das_cartas() -> void:
	var cartas := painel.cartas()
	for i in cartas.size():
		var ficha := cartas[i]
		painel.mostrar_evolucao_da_carta(i, _partida.nivel_da_linha(ficha.linha), _partida.custo_da_evolucao(ficha),
				_partida.recusa_de_evoluir_tropa(ficha), _partida.proxima_ficha(ficha))


## O Confirmar da janela da evolução (#273): a linha da carta evolui; recusada, nada muda.
func _ao_evoluir_tropa(indice: int) -> void:
	_partida.evoluir_tropa(painel.cartas()[indice])


## O Evoluir da aba das eras (#272; um toque só desde 20/12/2026): a partida paga e começa a obra; recusada, nada muda.
func _ao_evoluir_era() -> void:
	_partida.evoluir_era()


## O toque na tecnologia do teto de tropas (GDD §6.6): a partida paga e o teto sobe na hora; recusada, nada muda.
func _ao_ampliar_o_teto() -> void:
	_partida.ampliar_teto_de_tropas()


## A única compra do painel (o botão Treinar tropa). A origem vai para o registro: a última tropa
## que Repetir carregou sem mudança (conferida aqui: a lista enviada tem de ser a última tropa, senão
## conta como montagem), ou montagem. Aceita: limpa a montagem e o painel fica aberto para a próxima.
## Recusada: nada muda.
func _ao_comprar(unidades: Array[FichaUnidade], origem: PainelDoCastelo.Origem) -> void:
	var recusa: StringName
	if origem == PainelDoCastelo.Origem.ULTIMA_TROPA and unidades == _partida.ultima_tropa():
		recusa = _partida.comprar_a_ultima_tropa()
	else:
		recusa = _partida.comprar_tropa(unidades)
	if recusa == Recusa.NENHUMA:
		painel.limpar_montagem()
	_depois_da_compra(recusa)


## Repetir carrega a última tropa na montagem, sem comprar (#203); a compra é pelo Treinar tropa.
func _ao_repetir() -> void:
	painel.carregar_a_ultima(_partida.ultima_tropa())


## O aviso de uma compra aceita: a tropa espera no portão e o painel diz o que fazer (sempre: a tropa
## comprada espera no portão, #233 e #252). Recusada: nada muda.
func _depois_da_compra(recusa: StringName) -> void:
	if recusa == Recusa.NENHUMA:
		painel.mostrar_aviso(AVISO_DA_TROPA_NO_PORTAO)
