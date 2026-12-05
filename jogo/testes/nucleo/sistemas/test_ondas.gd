extends GutTest
# O sistema de ondas: espera, fila de entradas e fim da entrada.

const Fabrica := preload("res://testes/apoio/fabrica.gd")

const ESPERA := 200

var inimigo: FichaUnidade
var onda_a: FichaOnda
var onda_b: FichaOnda
var ondas: Ondas


func before_each() -> void:
	inimigo = Fabrica.inimigo()
	onda_a = Fabrica.onda([Fabrica.grupo(inimigo, 3, 0, 0.0, 1.5)])
	onda_b = Fabrica.onda([Fabrica.grupo(inimigo, 2, 1, 2.0, 1.0)])
	ondas = Ondas.new([onda_a, onda_b], ESPERA)


func test_antes_de_comecar() -> void:
	assert_false(ondas.ja_comecou())
	assert_true(ondas.ha_proxima())
	assert_eq(ondas.proxima(), onda_a)
	assert_eq(ondas.total(), 2)
	assert_eq(ondas.passos_para_a_proxima(0), -1)
	assert_eq(ondas.entradas_de(50).size(), 0)
	assert_false(ondas.entrada_encerrada())


func test_entradas_da_onda_a() -> void:
	ondas.iniciar_proxima(100)
	assert_eq(ondas.iniciadas, 1)
	assert_true(ondas.ja_comecou())
	var primeira := ondas.entradas_de(100)
	assert_eq(primeira.size(), 1)
	assert_eq(primeira[0]["rota"], 0)
	assert_eq(primeira[0]["onda"], 1)
	assert_eq(primeira[0]["ficha"], inimigo)
	assert_eq(ondas.entradas_de(129).size(), 0)
	assert_eq(ondas.entradas_de(130).size(), 1)
	assert_eq(ondas.entradas_de(160).size(), 1)
	assert_eq(ondas.entradas_de(161).size(), 0)
	assert_eq(ondas.entradas_de(1000).size(), 0)


func test_contagem_da_espera() -> void:
	ondas.iniciar_proxima(100)
	assert_eq(ondas.passos_para_a_proxima(100), 200)
	assert_eq(ondas.passos_para_a_proxima(150), 150)
	assert_eq(ondas.passos_para_a_proxima(300), 0)
	assert_eq(ondas.passos_para_a_proxima(400), 0)


func test_entradas_da_onda_b() -> void:
	ondas.iniciar_proxima(100)
	ondas.iniciar_proxima(300)
	ondas.entradas_de(299)
	assert_eq(ondas.entradas_de(339).size(), 0)
	var primeira := ondas.entradas_de(340)
	assert_eq(primeira.size(), 1)
	assert_eq(primeira[0]["rota"], 1)
	assert_eq(primeira[0]["onda"], 2)
	var segunda := ondas.entradas_de(360)
	assert_eq(segunda.size(), 1)
	assert_eq(segunda[0]["rota"], 1)
	assert_eq(segunda[0]["onda"], 2)


func test_entrada_encerrada_so_depois_do_ultimo_entrar() -> void:
	ondas.iniciar_proxima(100)
	ondas.iniciar_proxima(300)
	assert_false(ondas.entrada_encerrada())
	ondas.entradas_de(359)
	assert_false(ondas.entrada_encerrada())
	ondas.entradas_de(360)
	assert_true(ondas.entrada_encerrada())


func test_depois_da_ultima() -> void:
	ondas.iniciar_proxima(0)
	ondas.iniciar_proxima(200)
	assert_false(ondas.ha_proxima())
	assert_null(ondas.proxima())
	assert_eq(ondas.passos_para_a_proxima(250), -1)


func test_mesmo_passo_dois_grupos_na_ordem_da_ficha() -> void:
	var x := Fabrica.inimigo()
	var y := Fabrica.inimigo()
	var onda := Fabrica.onda([Fabrica.grupo(x, 1, 0), Fabrica.grupo(y, 1, 1)])
	var o := Ondas.new([onda], ESPERA)
	o.iniciar_proxima(10)
	var entradas := o.entradas_de(10)
	assert_eq(entradas.size(), 2)
	assert_eq(entradas[0]["ficha"], x)
	assert_eq(entradas[0]["rota"], 0)
	assert_eq(entradas[1]["ficha"], y)
	assert_eq(entradas[1]["rota"], 1)


func test_grupo_de_quantidade_zero_nao_gera_entrada() -> void:
	var onda := Fabrica.onda([Fabrica.grupo(inimigo, 0, 0)])
	var o := Ondas.new([onda], ESPERA)
	o.iniciar_proxima(0)
	assert_eq(o.entradas_de(1000).size(), 0)
	assert_true(o.entrada_encerrada())


func test_entradas_atrasadas_vem_na_ordem_do_passo() -> void:
	ondas.iniciar_proxima(100)
	ondas.entradas_de(100)
	var atrasadas := ondas.entradas_de(131)
	assert_eq(atrasadas.size(), 1)
	assert_eq(ondas.entradas_de(160).size(), 1)


func test_iniciar_sem_proxima_nao_faz_nada() -> void:
	var o := Ondas.new([] as Array[FichaOnda], ESPERA)
	o.iniciar_proxima(0)
	assert_eq(o.iniciadas, 0)
	assert_eq(o.entradas_de(10).size(), 0)
