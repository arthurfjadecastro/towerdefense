class_name LigacaoDasLeituras
extends RefCounted
## Liga à tela o que ajuda a ler o combate (T7, #117): as barras de vida, os avisos de flechada e de
## vida perdida e o registro da partida. Mesmo molde da `LigacaoDasTorres`: a tela só chama
## `receber` e `atualizar` a cada quadro; aqui nada muda a partida.

var barras: BarrasDeVida
var avisos: AvisosDoCombate
var desenho_dos_avisos: DesenhoDosAvisos
## A barra do topo, que a tela cria depois e entrega aqui (ela pinta as vidas de vermelho).
var barra_do_topo: BarraDoTopo

var _partida: Partida
var _vista: VistaDoMapa
var _desenho_de_tropas: DesenhoDeTropas
## Todas as unidades em campo, refeita no lugar a cada quadro (sem lista nova por quadro).
var _unidades: Array[Unidade] = []
var _versao_dos_avisos := -1


## Cria os desenhos como filhos da `tela`, na ordem em que devem ficar: acima do mapa e abaixo da
## interface, que a tela monta depois.
func _init(partida: Partida, vista: VistaDoMapa, desenho_de_tropas: DesenhoDeTropas, tela: Control) -> void:
	_partida = partida
	_vista = vista
	_desenho_de_tropas = desenho_de_tropas
	avisos = AvisosDoCombate.new(partida.mapa.rotas.size())
	desenho_dos_avisos = DesenhoDosAvisos.new()
	desenho_dos_avisos.name = "DesenhoDosAvisos"
	tela.add_child(desenho_dos_avisos)
	desenho_dos_avisos.montar(partida.fase)
	barras = BarrasDeVida.new()
	barras.set_anchors_preset(Control.PRESET_FULL_RECT)
	barras.unique_name_in_owner = true
	tela.add_child(barras)
	barras.owner = tela


## Os eventos do quadro (todos os passos juntos) e o tempo real dele. Os avisos só contam tempo fora
## da pausa. Vem antes de os desenhos serem atualizados no quadro.
func receber(eventos: Array[Evento], delta: float) -> void:
	if _partida.relogio.pausa == Relogio.Pausa.NENHUMA:
		avisos.avancar(delta)
	avisos.receber(eventos, _partida)
	if avisos.versao == _versao_dos_avisos:
		return
	_versao_dos_avisos = avisos.versao
	_desenho_de_tropas.marcar_sob_flechas(avisos.tropas_sob_flechas())
	if barra_do_topo != null:
		barra_do_topo.destacar_vidas(avisos.vidas_em_vermelho())


## Depois dos desenhos do mundo: as barras e os avisos do chão.
func atualizar() -> void:
	_unidades.clear()
	for tropa in _partida.tropas.em_campo:
		_unidades.append_array(tropa.unidades)
	barras.atualizar(_unidades, _partida.inimigos, _vista, _partida.mapa)
	desenho_dos_avisos.atualizar(avisos, _partida)
