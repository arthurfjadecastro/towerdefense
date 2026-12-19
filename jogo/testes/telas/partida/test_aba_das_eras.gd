extends "res://testes/apoio/base_de_tela.gd"
# A aba Eras e Tecnologias do painel do castelo (#272, GDD §8): um bloco por era (a atual acesa, as
# seguintes apagadas, com o que liberam) e o botão de evoluir, em dois toques (Evoluir, Confirmar).
# Durante a obra, o botão conta os segundos. A aba não conhece a partida: recebe o estado e a recusa.

const Fabrica := preload("res://testes/apoio/fabrica.gd")

var _aba: AbaDasEras
var _pedidos := 0


func before_each() -> void:
	_pedidos = 0
	var vp := SubViewport.new()
	vp.size = Vector2i(1080, 1920)
	add_child_autofree(vp)
	_aba = AbaDasEras.new()
	vp.add_child(_aba)
	_aba.montar(null)
	_aba.evoluir.connect(func() -> void: _pedidos += 1)


func _mostrar(era := 1, em_obra := 0, segundos := 0, recusa := Recusa.NENHUMA) -> void:
	_aba.mostrar(Fabrica.eras(), era, em_obra, segundos, recusa)


func _no(nome: String) -> Control:
	return _aba.get_node("%" + nome)


func _botao() -> Button:
	return _no("BotaoEvoluirEra") as Button


func _bloco(n: int) -> Label:
	return _no("Era%d" % n) as Label


func test_um_bloco_por_era_com_a_atual_acesa() -> void:
	_mostrar()
	assert_eq(_bloco(1).text, "Fundação\nEra atual")
	assert_eq(_bloco(2).text, "Fortificação\nLibera: a 2ª evolução da torre")
	assert_eq(_bloco(3).text, "Conquista\nLibera: nada ainda")
	assert_true(_aba.era_acesa(1))
	assert_false(_aba.era_acesa(2))
	assert_false(_aba.era_acesa(3))


func test_o_botao_diz_a_proxima_era_e_o_preco() -> void:
	_mostrar()
	assert_false(_botao().disabled)
	assert_eq(_botao().text, "Evoluir para Fortificação · 500 de Ouro")


func test_evoluir_pede_confirmacao_e_so_o_segundo_toque_pede_a_evolucao() -> void:
	_mostrar()
	_botao().pressed.emit()
	assert_eq(_pedidos, 0)
	assert_eq(_botao().text, "Confirmar: Fortificação · 500 de Ouro")
	_botao().pressed.emit()
	assert_eq(_pedidos, 1)
	assert_eq(_botao().text, "Evoluir para Fortificação · 500 de Ouro", "volta ao primeiro toque")


func test_cancelar_a_confirmacao_volta_ao_primeiro_toque() -> void:
	_mostrar()
	_botao().pressed.emit()
	_aba.cancelar_confirmacao()
	assert_eq(_botao().text, "Evoluir para Fortificação · 500 de Ouro")
	_botao().pressed.emit()
	assert_eq(_pedidos, 0)


func test_sem_ouro_o_botao_fica_vermelho_e_desligado() -> void:
	_mostrar(1, 0, 0, Recusa.SEM_OURO)
	assert_true(_botao().disabled)
	assert_eq(_botao().text, "Evoluir para Fortificação · 500 de Ouro\nFalta Ouro")
	assert_eq(_aba.cor_de_fundo_do_botao(), AbaDasEras.COR_SEM_OURO)
	_botao().pressed.emit()
	_botao().pressed.emit()
	assert_eq(_pedidos, 0, "a regra é conferida no toque também")


func test_a_confirmacao_cai_quando_a_evolucao_deixa_de_valer() -> void:
	_mostrar()
	_botao().pressed.emit()
	_mostrar(1, 0, 0, Recusa.SEM_OURO)
	_mostrar()
	assert_eq(_botao().text, "Evoluir para Fortificação · 500 de Ouro")


func test_durante_a_obra_o_botao_conta_os_segundos() -> void:
	_mostrar(1, 2, 4, Recusa.OBRA_EM_ANDAMENTO)
	assert_true(_botao().disabled)
	assert_eq(_botao().text, "Construindo Fortificação… 4 s")
	assert_eq(_bloco(2).text, "Fortificação\nEm obra")
	assert_true(_aba.era_acesa(1))


func test_depois_da_obra_a_era_nova_acende() -> void:
	_mostrar(2)
	assert_eq(_bloco(1).text, "Fundação\nConquistada")
	assert_eq(_bloco(2).text, "Fortificação\nEra atual")
	assert_true(_aba.era_acesa(2))
	assert_false(_aba.era_acesa(1))
	assert_eq(_botao().text, "Evoluir para Conquista · 800 de Ouro")


func test_na_ultima_era_nao_ha_o_que_evoluir() -> void:
	_mostrar(3, 0, 0, Recusa.NIVEL_MAXIMO)
	assert_true(_botao().disabled)
	assert_eq(_botao().text, "Todas as eras conquistadas")


func test_em_pausa_o_botao_desliga() -> void:
	_mostrar(1, 0, 0, Recusa.PAUSA)
	assert_true(_botao().disabled)
	assert_eq(_botao().text, "Evoluir para Fortificação · 500 de Ouro\nEm pausa")


func test_fase_sem_eras_avisa() -> void:
	var nenhuma: Array[FichaEra] = []
	_aba.mostrar(nenhuma, 1, 0, 0, Recusa.NIVEL_MAXIMO)
	assert_true(_botao().disabled)
	assert_eq(_botao().text, "Sem eras nesta fase")
