## Base dos testes que esperam quadros (`wait_process_frames`): no Godot sem janela (`--headless`) cada
## quadro dorme 13,8 ms (duas vezes o `low_processor_usage_mode_sleep_usec`, 6900 us), e uma tela
## montada com 2 quadros de espera custava mais nisso do que no trabalho dela. Sem o sono o quadro
## roda do mesmo jeito, só não espera; nenhum teste de tela depende do relógio de parede (eles
## chamam `_process` com delta fixo).
extends GutTest

var _sono_antes := 0


func before_all() -> void:
	_sono_antes = OS.low_processor_usage_mode_sleep_usec
	OS.low_processor_usage_mode_sleep_usec = 0


func after_all() -> void:
	OS.low_processor_usage_mode_sleep_usec = _sono_antes
