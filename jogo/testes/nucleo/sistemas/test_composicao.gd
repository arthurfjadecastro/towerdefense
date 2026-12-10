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


# As 10 vagas (#203): a próxima unidade entra na primeira vaga livre e remover esvazia só a vaga tocada.

func _tres_ocupadas() -> Array[FichaUnidade]:
	var tres := Fabrica.lista([Fabrica.infantaria(), Fabrica.arqueiro(), Fabrica.cavalaria()])
	for ficha in tres:
		composicao.adicionar(ficha)
	return tres


func test_vazia_tem_dez_vagas_vazias() -> void:
	var vagas := composicao.vagas()
	assert_eq(vagas.size(), 10)
	for i in 10:
		assert_null(vagas[i], "vaga %d" % i)


func test_adicionar_ocupa_a_primeira_vaga_livre() -> void:
	var tres := _tres_ocupadas()
	var vagas := composicao.vagas()
	for i in 3:
		assert_same(vagas[i], tres[i], "vaga %d" % i)
	for i in range(3, 10):
		assert_null(vagas[i], "vaga %d" % i)


func test_remover_esvazia_so_aquela_vaga() -> void:
	var tres := _tres_ocupadas()
	assert_true(composicao.remover(1))
	var vagas := composicao.vagas()
	assert_same(vagas[0], tres[0])
	assert_null(vagas[1])
	assert_same(vagas[2], tres[2])
	assert_eq(composicao.quantidade(), 2)


func test_depois_de_remover_a_proxima_unidade_entra_no_buraco() -> void:
	_tres_ocupadas()
	composicao.remover(1)
	var cavalaria := Fabrica.cavalaria()
	assert_true(composicao.adicionar(cavalaria))
	assert_same(composicao.vagas()[1], cavalaria)
	assert_null(composicao.vagas()[3], "não foi para o fim")


func test_a_lista_da_compra_sai_na_ordem_das_vagas_sem_buracos() -> void:
	var infantaria := Fabrica.infantaria()
	var intrusa := Fabrica.infantaria()
	var arqueiro := Fabrica.arqueiro()
	var cavalaria := Fabrica.cavalaria()
	for ficha in [infantaria, intrusa, arqueiro, cavalaria]:
		composicao.adicionar(ficha)
	composicao.remover(1)
	assert_eq(composicao.unidades, Fabrica.lista([infantaria, arqueiro, cavalaria]))
	assert_eq(composicao.quantidade(), 3)


func test_a_lista_da_compra_e_copia() -> void:
	_tres_ocupadas()
	composicao.unidades.clear()
	composicao.vagas()[0] = null
	assert_eq(composicao.quantidade(), 3)
	assert_not_null(composicao.vagas()[0])


func test_dez_vagas_ocupadas_recusam_a_decima_primeira() -> void:
	for _i in 10:
		assert_true(composicao.adicionar(Fabrica.arqueiro()))
	var vagas := composicao.vagas()
	assert_false(composicao.adicionar(Fabrica.infantaria()))
	assert_eq(composicao.vagas(), vagas, "nada mudou")
	composicao.remover(9)
	assert_true(composicao.adicionar(Fabrica.infantaria()), "com uma vaga livre volta a aceitar")


func test_custo_e_validade_contam_so_as_ocupadas() -> void:
	composicao.adicionar(Fabrica.infantaria())
	composicao.adicionar(Fabrica.arqueiro())
	composicao.remover(0)
	assert_eq(composicao.quantidade(), 1)
	assert_false(composicao.pode_confirmar(), "1 ocupada e 9 buracos não é tropa")
	assert_eq(composicao.custo(), 50)
	_tres_ocupadas()
	# vagas: infantaria, arqueiro (o de antes), arqueiro, cavalaria
	composicao.remover(1)
	assert_eq(composicao.quantidade(), 3)
	assert_true(composicao.pode_confirmar(), "buraco no meio não conta")
	assert_eq(composicao.custo(), 70 + 50 + 110)
	assert_true(composicao.cabe(Fabrica.infantaria(), 300))
	assert_false(composicao.cabe(Fabrica.infantaria(), 299), "o saldo também conta só as ocupadas")


func test_remover_vaga_vazia_ou_fora_de_0_a_9_nao_faz_nada() -> void:
	_tres_ocupadas()
	var vagas := composicao.vagas()
	for indice in [3, 9, -1, 10, 100]:
		assert_false(composicao.remover(indice), "vaga %d" % indice)
		assert_eq(composicao.vagas(), vagas, "vaga %d" % indice)


func test_carregar_lista_preenche_a_partir_da_primeira_vaga_e_limpar_esvazia() -> void:
	_tres_ocupadas()
	composicao.remover(0)
	var duas := Fabrica.lista([Fabrica.cavalaria(), Fabrica.arqueiro()])
	assert_true(composicao.carregar(duas))
	var vagas := composicao.vagas()
	assert_same(vagas[0], duas[0])
	assert_same(vagas[1], duas[1])
	for i in range(2, 10):
		assert_null(vagas[i], "o que havia antes saiu: vaga %d" % i)
	duas.clear()
	assert_eq(composicao.quantidade(), 2, "guarda cópia")
	composicao.limpar()
	assert_eq(composicao.vagas(), Composicao.new().vagas())
	assert_eq(composicao.quantidade(), 0)


func test_carregar_mais_de_dez_nao_muda_nada() -> void:
	var tres := _tres_ocupadas()
	assert_false(composicao.carregar(_lista_repetida(11)))
	assert_eq(composicao.unidades, tres)
	assert_true(composicao.carregar(_lista_repetida(10)))
	assert_eq(composicao.quantidade(), 10)


## Carregar confere as fichas como adicionar: nula ou do inimigo, a lista inteira é recusada.
func test_carregar_com_ficha_nula_ou_do_inimigo_nao_muda_nada() -> void:
	var tres := _tres_ocupadas()
	assert_false(composicao.carregar(Fabrica.lista([Fabrica.infantaria(), Fabrica.inimigo()])), "do inimigo")
	assert_eq(composicao.unidades, tres)
	var com_nula: Array[FichaUnidade] = [Fabrica.infantaria(), null]
	assert_false(composicao.carregar(com_nula), "nula")
	assert_eq(composicao.unidades, tres)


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
