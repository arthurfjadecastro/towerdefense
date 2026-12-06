class_name LigacaoDasLeituras
extends RefCounted
## Liga à tela o que ajuda a ler o combate (T7, #117): as barras de vida, os avisos de flechada e de
## vida perdida e o registro da partida. Mesmo molde da `LigacaoDasTorres`: a tela só chama
## `atualizar` a cada quadro; aqui nada muda a partida.

var barras: BarrasDeVida

var _partida: Partida
var _vista: VistaDoMapa
## Todas as unidades em campo, refeita no lugar a cada quadro (sem lista nova por quadro).
var _unidades: Array[Unidade] = []


## Cria os desenhos como filhos da `tela`, na ordem em que devem ficar: acima do mapa e abaixo da
## interface, que a tela monta depois.
func _init(partida: Partida, vista: VistaDoMapa, tela: Control) -> void:
	_partida = partida
	_vista = vista
	barras = BarrasDeVida.new()
	barras.set_anchors_preset(Control.PRESET_FULL_RECT)
	barras.unique_name_in_owner = true
	tela.add_child(barras)
	barras.owner = tela


func atualizar() -> void:
	_unidades.clear()
	for tropa in _partida.tropas.em_campo:
		_unidades.append_array(tropa.unidades)
	barras.atualizar(_unidades, _partida.inimigos, _vista, _partida.mapa)
