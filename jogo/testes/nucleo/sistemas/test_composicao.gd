extends GutTest
# A tropa que está sendo montada (GDD §5 e §5.1).

const Fabrica := preload("res://testes/apoio/fabrica.gd")

var composicao: Composicao


func before_each() -> void:
	composicao = Composicao.new()


func _lista_repetida(quantidade: int, ficha: FichaUnidade = null) -> Array[FichaUnidade]:
	var lista: Array[FichaUnidade] = []
	for _i in quantidade:
		lista.append(ficha if ficha != null else Fabrica.infantaria())
	return lista


func test_vazia() -> void:
	assert_eq(composicao.quantidade(), 0)
	assert_eq(composicao.custo(), 0)
	assert_false(composicao.pode_confirmar())


func test_adicionar_soma_custo_e_guarda_ordem() -> void:
	var infantaria := Fabrica.infantaria()
	var arqueiro := Fabrica.arqueiro()
	assert_true(composicao.adicionar(infantaria))
	assert_true(composicao.adicionar(arqueiro))
	assert_eq(composicao.quantidade(), 2)
	assert_eq(composicao.custo(), 120)
	assert_true(composicao.pode_confirmar())
	assert_same(composicao.unidades[0], infantaria)
	assert_same(composicao.unidades[1], arqueiro)


func test_com_uma_unidade_nao_confirma() -> void:
	composicao.adicionar(Fabrica.infantaria())
	assert_false(composicao.pode_confirmar())


func test_com_dez_confirma_e_nao_aceita_mais() -> void:
	for _i in 10:
		assert_true(composicao.adicionar(Fabrica.infantaria()))
	assert_true(composicao.pode_confirmar())
	assert_false(composicao.adicionar(Fabrica.infantaria()))
	assert_eq(composicao.quantidade(), 10)


func test_nulo_e_inimigo_sao_recusados_sem_mudar_nada() -> void:
	composicao.adicionar(Fabrica.infantaria())
	assert_false(composicao.adicionar(null))
	assert_false(composicao.adicionar(Fabrica.inimigo()))
	assert_eq(composicao.quantidade(), 1)
	assert_eq(composicao.custo(), 70)


func test_remover_ultima() -> void:
	var infantaria := Fabrica.infantaria()
	composicao.adicionar(infantaria)
	composicao.adicionar(Fabrica.arqueiro())
	composicao.remover_ultima()
	assert_eq(composicao.quantidade(), 1)
	assert_same(composicao.unidades[0], infantaria)


func test_remover_ultima_em_vazia_nao_da_erro() -> void:
	composicao.remover_ultima()
	assert_eq(composicao.quantidade(), 0)


func test_limpar_zera() -> void:
	composicao.adicionar(Fabrica.infantaria())
	composicao.adicionar(Fabrica.infantaria())
	composicao.limpar()
	assert_eq(composicao.quantidade(), 0)
	assert_eq(composicao.custo(), 0)


func test_cabe_considera_o_acumulado_e_o_saldo() -> void:
	composicao.adicionar(Fabrica.infantaria())
	assert_false(composicao.cabe(Fabrica.infantaria(), 139))
	assert_true(composicao.cabe(Fabrica.infantaria(), 140))


func test_cabe_falso_com_dez_unidades() -> void:
	for _i in 10:
		composicao.adicionar(Fabrica.infantaria())
	assert_false(composicao.cabe(Fabrica.infantaria(), 100000))


func test_cabe_nulo_e_falso() -> void:
	assert_false(composicao.cabe(null, 1000))


func test_e_valida() -> void:
	assert_true(Composicao.e_valida(_lista_repetida(2)))
	assert_true(Composicao.e_valida(_lista_repetida(10)))
	assert_false(Composicao.e_valida(_lista_repetida(1)))
	assert_false(Composicao.e_valida(_lista_repetida(11)))
	assert_false(Composicao.e_valida(_lista_repetida(0)))
	var com_nulo := _lista_repetida(3)
	com_nulo[1] = null
	assert_false(Composicao.e_valida(com_nulo))
	var com_inimigo := _lista_repetida(3)
	com_inimigo[2] = Fabrica.inimigo()
	assert_false(Composicao.e_valida(com_inimigo))


func test_custo_de() -> void:
	var lista := _lista_repetida(3)
	lista.append(Fabrica.arqueiro())
	lista.append(Fabrica.arqueiro())
	assert_eq(Composicao.custo_de(lista), 310)
	assert_eq(Composicao.custo_de(_lista_repetida(0)), 0)


func test_cabe_falso_para_o_que_adicionar_recusa() -> void:
	assert_false(composicao.cabe(Fabrica.inimigo(), 1000))
	assert_false(composicao.adicionar(Fabrica.inimigo()))


func test_cabe_no_saldo_exige_lista_valida_e_custo_dentro_do_saldo() -> void:
	var duas := Fabrica.duas_infantarias()
	assert_true(Composicao.cabe_no_saldo(duas, 140))
	assert_true(Composicao.cabe_no_saldo(duas, 1000))
	assert_false(Composicao.cabe_no_saldo(duas, 139))
	var uma := _lista_repetida(1)
	assert_false(Composicao.cabe_no_saldo(uma, 1000), "uma unidade não é tropa")
	assert_false(Composicao.cabe_no_saldo(_lista_repetida(11), 100000), "mais que o máximo")
	assert_false(Composicao.cabe_no_saldo(_lista_repetida(0), 1000))


# N15 (#151): por que a carta não entra, para a tela separar "cheia" (desligada) de "sem saldo"
# (vermelha), GDD §5.1.
func test_motivo_de_nao_caber() -> void:
	var duas := Fabrica.duas_infantarias()
	assert_eq(Composicao.motivo_de_nao_caber(duas, Fabrica.infantaria(), 210), &"")
	assert_eq(Composicao.motivo_de_nao_caber(duas, Fabrica.infantaria(), 209), &"sem_saldo")
	assert_eq(Composicao.motivo_de_nao_caber(_lista_repetida(10), Fabrica.infantaria(), 100000), &"cheia")
	assert_eq(Composicao.motivo_de_nao_caber(_lista_repetida(10), Fabrica.infantaria(), 0), &"cheia", "cheia vem antes do saldo")
	assert_eq(Composicao.motivo_de_nao_caber(duas, null, 1000), &"ficha_invalida")
	assert_eq(Composicao.motivo_de_nao_caber(duas, Fabrica.inimigo(), 1000), &"ficha_invalida")


func test_cabe_e_nao_ter_motivo() -> void:
	composicao.adicionar(Fabrica.infantaria())
	for saldo in [0, 139, 140, 1000]:
		assert_eq(composicao.cabe(Fabrica.infantaria(), saldo), Composicao.motivo_de_nao_caber(composicao.unidades, Fabrica.infantaria(), saldo) == &"")
