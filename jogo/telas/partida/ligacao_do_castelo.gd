class_name LigacaoDoCastelo
extends RefCounted
## Liga o painel do castelo à partida: abre e fecha, reabastece o painel a cada quadro e
## traduz o que o jogador pede em comandos (GDD §5.1). A tela só chama; o painel não conhece
## a partida e a partida não conhece o painel.

## O jogador pediu para definir a bandeira: a tela fecha o painel e entra no modo bandeira.
signal bandeira_pedida

var painel: PainelDoCastelo

var _partida: Partida
## Onde gravar os presets quando um salvar é aceito; vazio, não grava.
var _caminho_dos_presets: String


func _init(partida: Partida, painel_do_castelo: PainelDoCastelo, caminho_dos_presets := "") -> void:
	_partida = partida
	_caminho_dos_presets = caminho_dos_presets
	painel = painel_do_castelo
	painel.confirmar.connect(_ao_confirmar)
	painel.repetir.connect(_partida.repetir_ultima_tropa)
	painel.salvar_preset.connect(_ao_salvar_o_preset)
	painel.pedir_bandeira.connect(bandeira_pedida.emit)
	painel.fechar.connect(fechar)


## Não abre com a partida encerrada. Devolve se abriu.
func abrir() -> bool:
	if _partida.estado != Partida.Estado.EM_CURSO:
		return false
	painel.visible = true
	atualizar()
	_reabastecer_os_presets()
	return true


func fechar() -> void:
	painel.visible = false


## Chamar a cada quadro.
func atualizar() -> void:
	if not painel.visible:
		return
	var ultima := _partida.tropas.ultima_composicao
	var saldo := _partida.economia.comida
	painel.atualizar(saldo, _partida.tropas.tem_ultima(), Composicao.custo_de(ultima),
			texto_do_destino(), Composicao.cabe_no_saldo(ultima, saldo))


## O botão de confirmar mostra para onde a tropa vai (GDD §5.1): a bandeira da partida.
func texto_do_destino() -> String:
	var bandeira := _partida.bandeira
	if bandeira.esta_no_castelo():
		return "Enviar para o castelo"
	return "Enviar para a rota %s" % char(65 + bandeira.rota)


## Compra aceita: limpa a montagem e o painel fica aberto para a próxima. Recusada: nada muda.
func _ao_confirmar(unidades: Array[FichaUnidade], preset: int) -> void:
	var recusa := _partida.comprar_preset(preset) if preset >= 0 else _partida.comprar_tropa(unidades)
	if recusa == Recusa.NENHUMA:
		painel.limpar_montagem()


func _ao_salvar_o_preset(indice: int, unidades: Array[FichaUnidade]) -> void:
	if _partida.salvar_preset(indice, unidades) == Recusa.NENHUMA:
		_reabastecer_os_presets()
		# Falha ao gravar não quebra nada nem avisa o jogador [C]: o preset vale na partida.
		if not _caminho_dos_presets.is_empty():
			PresetsDoJogador.guardar(_partida.tropas, _caminho_dos_presets)


func _reabastecer_os_presets() -> void:
	var nomes := PackedStringArray()
	var composicoes := []
	var vazios := []
	for i in _partida.tropas.quantidade_de_presets():
		nomes.append(_partida.tropas.nome_do_preset(i))
		composicoes.append(_partida.tropas.composicao_do_preset(i))
		vazios.append(_partida.tropas.preset_vazio(i))
	painel.definir_presets(nomes, composicoes, vazios)
