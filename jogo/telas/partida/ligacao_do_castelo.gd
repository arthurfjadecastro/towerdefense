class_name LigacaoDoCastelo
extends RefCounted
## Liga o painel do castelo à partida: abre e fecha, reabastece o painel a cada quadro e
## traduz o que o jogador pede em comandos (GDD §5.1). A tela só chama; o painel não conhece
## a partida e a partida não conhece o painel. Também esconde a etiqueta `Castelo` do mapa enquanto o
## painel está aberto (#200), por qualquer caminho que o abra ou feche.

## Depois de uma compra com a bandeira no portão (a tropa espera ali): o que fazer em seguida. Vai na
## segunda linha do botão Comprar tropa, por isso é curto.
const AVISO_DA_TROPA_NO_PORTAO := "Tropa no portão: feche e toque nela"

## O jogador pediu para definir a bandeira: a tela fecha o painel e entra no modo bandeira.
signal bandeira_pedida

var painel: PainelDoCastelo
## A etiqueta `Castelo` do mapa (`VistaDoMapa.etiqueta_do_castelo`), ou nula.
var etiqueta: Node3D:
	set(valor):
		etiqueta = valor
		_mostrar_a_etiqueta()

## Quantas vezes o destino e a conta da última tropa foram refeitos (só quando algo muda).
var refeitos := 0

var _partida: Partida
var _rota_mostrada := -2
var _destino := ""
var _ultima_vista: Array[FichaUnidade] = []
var _custo_da_ultima := 0
var _saldo_visto := -1
var _pode_repetir := false


func _init(partida: Partida, painel_do_castelo: PainelDoCastelo) -> void:
	_partida = partida
	painel = painel_do_castelo
	painel.comprar.connect(_ao_comprar)
	painel.repetir.connect(_ao_repetir)
	painel.pedir_bandeira.connect(bandeira_pedida.emit)
	painel.fechar.connect(fechar)
	painel.visibility_changed.connect(_mostrar_a_etiqueta)


## Não abre com a partida encerrada. Devolve se abriu.
func abrir() -> bool:
	if not _partida.em_curso():
		return false
	painel.visible = true
	atualizar()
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
	var bandeira := _partida.bandeira
	var rota := -1 if bandeira.esta_no_castelo() else bandeira.rota
	if rota != _rota_mostrada:
		_rota_mostrada = rota
		_destino = texto_do_destino()
		refeitos += 1
	# A última tropa é uma lista nova a cada compra: a mesma lista com o mesmo saldo dá a mesma conta.
	var mudou_a_lista := not is_same(ultima, _ultima_vista)
	if mudou_a_lista or saldo != _saldo_visto:
		if mudou_a_lista:
			_custo_da_ultima = Composicao.custo_de(ultima)
		_ultima_vista = ultima
		_saldo_visto = saldo
		_pode_repetir = Composicao.cabe_no_saldo(ultima, saldo)
		refeitos += 1
	painel.atualizar(saldo, _partida.tropas.tem_ultima(), _custo_da_ultima, _destino, _pode_repetir)


## A segunda linha do Comprar tropa mostra para onde a tropa vai (GDD §5.1): a bandeira da partida.
func texto_do_destino() -> String:
	var bandeira := _partida.bandeira
	if bandeira.esta_no_castelo():
		return "A tropa espera no portão"
	return "A tropa vai para a bandeira, na rota %s" % ResumoDaOnda.nome_da_rota(bandeira.rota)


## A única compra do painel (o botão Comprar tropa). A origem vai para o registro: a última tropa
## que Repetir carregou sem mudança (conferida aqui: a lista enviada tem de ser a última tropa, senão
## conta como montagem), ou montagem. Aceita: limpa a montagem e o painel fica aberto para a próxima.
## Recusada: nada muda.
func _ao_comprar(unidades: Array[FichaUnidade], origem: PainelDoCastelo.Origem) -> void:
	var no_portao := _partida.bandeira.esta_no_castelo()
	var recusa: StringName
	if origem == PainelDoCastelo.Origem.ULTIMA_TROPA and unidades == _partida.ultima_tropa():
		recusa = _partida.comprar_a_ultima_tropa()
	else:
		recusa = _partida.comprar_tropa(unidades)
	if recusa == Recusa.NENHUMA:
		painel.limpar_montagem()
	_depois_da_compra(recusa, no_portao)


## Repetir carrega a última tropa na montagem, sem comprar (#203); a compra é pelo Comprar tropa.
func _ao_repetir() -> void:
	painel.carregar_a_ultima(_partida.ultima_tropa())


## O aviso de uma compra aceita: com a bandeira no portão a tropa espera ali e o painel diz o que
## fazer; com a bandeira numa rota ela foi para lá e o aviso que havia sai. Recusada: nada muda.
func _depois_da_compra(recusa: StringName, no_portao: bool) -> void:
	if recusa == Recusa.NENHUMA:
		painel.mostrar_aviso(AVISO_DA_TROPA_NO_PORTAO if no_portao else "")
