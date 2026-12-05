class_name Principal
extends Control

var tela_atual: Control


func _ready() -> void:
	mostrar_tela_inicial()


func mostrar_tela_inicial() -> void:
	var tela: TelaInicial = load("res://telas/tela_inicial/tela_inicial.tscn").instantiate()
	tela.opcao_escolhida.connect(_ao_escolher_opcao.bind(tela))
	_trocar_para(tela)


func mostrar_em_breve(opcao: String) -> void:
	var tela: EmBreve = load("res://telas/em_breve/em_breve.tscn").instantiate()
	tela.voltar.connect(_ao_voltar.bind(tela))
	_trocar_para(tela)
	tela.configurar(opcao)


# PROTÓTIPO DESCARTÁVEL (#20): o Jogar abre o greybox do mapa enquanto a H-04 é testada.
func mostrar_greybox() -> void:
	var tela: PrototipoGreyboxMapa = load("res://prototipos/greybox_mapa/greybox_mapa.tscn").instantiate()
	tela.voltar.connect(_ao_voltar.bind(tela))
	_trocar_para(tela)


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
		mostrar_greybox()
	else:
		mostrar_em_breve(opcao)


func _ao_voltar(tela: Control) -> void:
	if tela == tela_atual:
		mostrar_tela_inicial()
