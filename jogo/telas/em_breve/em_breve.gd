class_name EmBreve
extends Control

signal voltar


func _ready() -> void:
	%BotaoVoltar.pressed.connect(voltar.emit)


func configurar(opcao: String) -> void:
	%Titulo.text = "%s · Em breve" % opcao
