extends GutTest
# A validação das ondas da fase (#207): bloco de pelo menos 1 inimigo e grupos com inimigos.

const Fabrica := preload("res://testes/apoio/fabrica.gd")


func _fase(grupos: Array[FichaGrupoDeOnda]) -> FichaFase:
	return Fabrica.fase_com_ondas([Fabrica.onda(grupos)])


func test_fase_de_teste_sem_problemas() -> void:
	assert_eq(_fase([Fabrica.grupo(Fabrica.inimigo(), 3, 0)]).problemas(), PackedStringArray())


func test_bloco_menor_que_um_e_recusado() -> void:
	for tamanho in [0, -2]:
		var fase := _fase([Fabrica.grupo(Fabrica.inimigo(), 3, 0)])
		fase.tamanho_do_bloco = tamanho
		var msgs := fase.problemas()
		assert_eq(msgs.size(), 1, "bloco %d" % tamanho)
		assert_string_contains(msgs[0], "bloco")


func test_grupo_sem_inimigos_e_recusado() -> void:
	var fase := Fabrica.fase_com_ondas([
		Fabrica.onda([Fabrica.grupo(Fabrica.inimigo(), 3, 0)]),
		Fabrica.onda([Fabrica.grupo(Fabrica.inimigo(), 2, 1), Fabrica.grupo(Fabrica.inimigo(), 0, 0)]),
	])
	var msgs := fase.problemas()
	assert_eq(msgs.size(), 1)
	assert_string_contains(msgs[0], "onda 2")
	assert_string_contains(msgs[0], "grupo 2")
	fase.ondas[1].grupos[1].quantidade = -1
	assert_eq(fase.problemas().size(), 1, "quantidade negativa também")


func test_grupo_sem_inimigo_definido_e_recusado() -> void:
	var fase := _fase([Fabrica.grupo(null, 3, 0)])
	assert_eq(fase.problemas().size(), 1)


## A onda pode ter o próprio tamanho de pelotão (pedido do John, 30/12/2026); sem ele, vale o da fase.
func test_o_tamanho_do_bloco_da_onda() -> void:
	var fase := FichaFase.new()
	fase.tamanho_do_bloco = 12
	var onda := FichaOnda.new()
	assert_eq(fase.tamanho_do_bloco_da(onda), 12)
	onda.tamanho_do_bloco = 8
	assert_eq(fase.tamanho_do_bloco_da(onda), 8)
