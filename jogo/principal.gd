class_name Principal
extends Control

var tela_atual: Control
## Onde a partida lê e grava os presets do jogador; vazio, não lê nem grava (os testes usam).
var caminho_dos_presets := PresetsDoJogador.CAMINHO_PADRAO
## Onde a partida grava o registro no fim; vazio, não grava (os testes usam).
var caminho_do_registro := RegistroNaTela.CAMINHO_PADRAO


func _ready() -> void:
	mostrar_tela_inicial()


func mostrar_tela_inicial() -> void:
	var tela: TelaInicial = load("res://telas/tela_inicial/tela_inicial.tscn").instantiate()
	tela.opcao_escolhida.connect(_ao_escolher_opcao.bind(tela))
	_trocar_para(tela)


func mostrar_partida() -> void:
	var tela: TelaPartida = load("res://telas/partida/tela_partida.tscn").instantiate()
	tela.caminho_dos_presets = caminho_dos_presets
	tela.caminho_do_registro = caminho_do_registro
	tela.voltar.connect(_ao_voltar.bind(tela))
	_trocar_para(tela)


func mostrar_em_breve(opcao: String) -> void:
	var tela: EmBreve = load("res://telas/em_breve/em_breve.tscn").instantiate()
	tela.voltar.connect(_ao_voltar.bind(tela))
	_trocar_para(tela)
	tela.configurar(opcao)


func _trocar_para(tela: Control) -> void:
	if tela_atual != null:
		remove_child(tela_atual)
		tela_atual.queue_free()
	tela_atual = tela
	add_child(tela)


# Sinais de uma tela já substituída (toque duplo no mesmo quadro) são ignorados.
func _ao_escolher_opcao(opcao: String, tela: Control) -> void:
	if tela != tela_atual:
		return
	if opcao == "Jogar":
		mostrar_partida()
	else:
		mostrar_em_breve(opcao)


func _ao_voltar(tela: Control) -> void:
	if tela == tela_atual:
		mostrar_tela_inicial()
