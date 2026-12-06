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
## O que a tela mede de relógio de parede (pausas e 2x), para o registro.
var medidas := MedidasDaTela.new()
## Onde o registro é gravado no fim; vazio, não grava (os testes usam).
var caminho_do_registro := ""
## Quantas vezes o registro foi montado (só no fim; os testes conferem).
var registros_montados := 0

var _partida: Partida
var _vista: VistaDoMapa
var _desenho_de_tropas: DesenhoDeTropas
var _desenho_de_inimigos: DesenhoDeInimigos
## Todas as unidades em campo, refeita no lugar a cada quadro (sem lista nova por quadro).
var _unidades: Array[Unidade] = []
var _versao_dos_avisos := -1


## Cria os desenhos como filhos da `tela`, na ordem em que devem ficar: acima do mapa e abaixo da
## interface, que a tela monta depois.
func _init(partida: Partida, vista: VistaDoMapa, desenho_de_tropas: DesenhoDeTropas,
		desenho_de_inimigos: DesenhoDeInimigos, tela: Control) -> void:
	_partida = partida
	_vista = vista
	_desenho_de_tropas = desenho_de_tropas
	_desenho_de_inimigos = desenho_de_inimigos
	avisos = AvisosDoCombate.new(partida.mapa.rotas.size())
	medidas.vidas_perdidas_por_rota = avisos.vidas_perdidas_por_rota()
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
	medidas.medir(_partida, delta)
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
	barras.atualizar(_unidades, _partida.inimigos, _vista, _partida.mapa, _desenho_de_inimigos)
	desenho_dos_avisos.atualizar(avisos, _partida, _desenho_de_inimigos)


## O texto do registro da partida que acabou, com as linhas da tela no fim; também grava em
## `caminho_do_registro`. Falhar ao gravar não quebra nada: o texto continua no painel.
func registrar_o_fim() -> String:
	registros_montados += 1
	var texto := RegistroNaTela.texto(_partida, medidas, Versao.atual(), RegistroNaTela.data_de_agora())
	if not caminho_do_registro.is_empty():
		RegistroNaTela.gravar(texto, caminho_do_registro)
	return texto
