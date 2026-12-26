extends GutTest

const Fabrica := preload("res://testes/apoio/fabrica.gd")
# O registro da partida e o seu texto de conferência.


func test_registro_novo_por_titulo() -> void:
	var r := Registro.new(3)
	var esperado := [
		["resultado", "em curso"],
		["estrelas", "0"],
		["vidas no fim", "0"],
		["duração em passos", "0"],
		["inimigos criados", "0"],
		["chegadas por rota", "0, 0, 0"],
		["vidas perdidas por rota", "0, 0, 0"],
		["vidas perdidas por onda", ""],
		["início das ondas em passos", ""],
		["antecipações", "0"],
		["antecipações por toque duplo", "0"],
		["passos antecipados", "0"],
		["abates", "0"],
		["comida por tempo", "0"],
		["ouro por tempo", "0"],
		["comida por abate", "0"],
		["ouro por abate", "0"],
		["comida por retorno", "0"],
		["comida por antecipação", "0"],
		["ouro por antecipação", "0"],
		["tropas compradas", "0"],
		["compras por montagem", "0"],
		["compras por repetir", "0"],
		["compras por preset", "0"],
		["unidades compradas por linha", "0, 0, 0"],
		["composição de cada compra", ""],
		["comida gasta em tropas", "0"],
		["ordens de movimento", "0"],
		["dano por fonte", "0.0, 0.0, 0.0, 0.0"],
		["abates por fonte", "0, 0, 0, 0"],
		["unidades perdidas por linha", "0, 0, 0"],
		["unidades perdidas por linha do inimigo", "0, 0, 0"],
		["torres construídas", "0"],
		["evoluções de torre", "0"],
		["ouro gasto em torres", "0"],
		["evoluções de era", "0"],
		["ouro gasto em eras", "0"],
		["ampliações do teto de tropas", "0"],
		["ouro gasto no teto de tropas", "0"],
		["evoluções de tropa", "0"],
		["ouro gasto em evoluções de tropa", "0"],
		["atacaram sem bloqueio por onda", ""],
		["passaram sem bloqueio por onda", ""],
		["dano do herói", "0.0"],
		["abates do herói", "0"],
		["quedas do herói", "0"],
		["revividas do herói", "0"],
		["favor por tempo", "0"],
		["favor gasto", "0"],
	]
	assert_eq(r.titulos().size(), esperado.size())
	for par: Array in esperado:
		assert_eq(r.valor_de(par[0]), par[1], par[0])


func test_registro_preenchido_por_titulo() -> void:
	var r := Registro.new(3)
	r.resultado = Partida.Estado.VITORIA
	r.estrelas = 3
	r.vidas_no_fim = 19
	r.passos = 1234
	r.inimigos_criados = 3
	r.chegadas_por_rota = [1, 0, 0]
	r.vidas_perdidas_por_rota = [1, 0, 0]
	r.vidas_perdidas_por_onda = [1]
	var esperado := [
		["resultado", "vitória"],
		["estrelas", "3"],
		["vidas no fim", "19"],
		["duração em passos", "1234"],
		["inimigos criados", "3"],
		["chegadas por rota", "1, 0, 0"],
		["vidas perdidas por rota", "1, 0, 0"],
		["vidas perdidas por onda", "1"],
		["início das ondas em passos", ""],
		["antecipações", "0"],
		["antecipações por toque duplo", "0"],
		["passos antecipados", "0"],
		["abates", "0"],
		["comida por tempo", "0"],
		["ouro por tempo", "0"],
		["comida por abate", "0"],
		["ouro por abate", "0"],
		["comida por retorno", "0"],
		["comida por antecipação", "0"],
		["ouro por antecipação", "0"],
		["tropas compradas", "0"],
		["compras por montagem", "0"],
		["compras por repetir", "0"],
		["compras por preset", "0"],
		["unidades compradas por linha", "0, 0, 0"],
		["composição de cada compra", ""],
		["comida gasta em tropas", "0"],
		["ordens de movimento", "0"],
		["dano por fonte", "0.0, 0.0, 0.0, 0.0"],
		["abates por fonte", "0, 0, 0, 0"],
		["unidades perdidas por linha", "0, 0, 0"],
		["unidades perdidas por linha do inimigo", "0, 0, 0"],
		["torres construídas", "0"],
		["evoluções de torre", "0"],
		["ouro gasto em torres", "0"],
		["evoluções de era", "0"],
		["ouro gasto em eras", "0"],
		["ampliações do teto de tropas", "0"],
		["ouro gasto no teto de tropas", "0"],
		["evoluções de tropa", "0"],
		["ouro gasto em evoluções de tropa", "0"],
		["atacaram sem bloqueio por onda", ""],
		["passaram sem bloqueio por onda", ""],
		["dano do herói", "0.0"],
		["abates do herói", "0"],
		["quedas do herói", "0"],
		["revividas do herói", "0"],
		["favor por tempo", "0"],
		["favor gasto", "0"],
	]
	assert_eq(r.titulos().size(), esperado.size())
	for par: Array in esperado:
		assert_eq(r.valor_de(par[0]), par[1], par[0])


func test_resultado_derrota_em_texto() -> void:
	var r := Registro.new(1)
	r.resultado = Partida.Estado.DERROTA
	r.vidas_perdidas_por_onda = [0, 2]
	assert_eq(r.valor_de("resultado"), "derrota")
	assert_eq(r.valor_de("vidas perdidas por onda"), "0, 2")


func test_linhas_das_ondas_em_texto() -> void:
	var r := Registro.new(3)
	r.inicio_das_ondas = [0, 200, 400]
	r.antecipacoes = 1
	r.antecipacoes_por_toque_duplo = 1
	r.passos_antecipados = 180
	assert_eq(r.titulos().size(), 49)
	assert_eq(r.valor_de("início das ondas em passos"), "0, 200, 400")
	assert_eq(r.valor_de("antecipações"), "1")
	assert_eq(r.valor_de("antecipações por toque duplo"), "1")
	assert_eq(r.valor_de("passos antecipados"), "180")


func test_linhas_da_economia_em_texto() -> void:
	var r := Registro.new(3)
	r.abates = 3
	r.comida_por_tempo = 10
	r.ouro_por_tempo = 10
	r.comida_por_abate = 45
	r.ouro_por_abate = 24
	r.comida_por_antecipacao = 12
	r.ouro_por_antecipacao = 10
	assert_eq(r.titulos().size(), 49)
	assert_eq(r.valor_de("abates"), "3")
	assert_eq(r.valor_de("comida por tempo"), "10")
	assert_eq(r.valor_de("ouro por tempo"), "10")
	assert_eq(r.valor_de("comida por abate"), "45")
	assert_eq(r.valor_de("ouro por abate"), "24")
	assert_eq(r.valor_de("comida por retorno"), "0")
	assert_eq(r.valor_de("comida por antecipação"), "12")
	assert_eq(r.valor_de("ouro por antecipação"), "10")


func test_compras_de_tropas_em_texto() -> void:
	var r := Registro.new(3)
	r.tropas_compradas = 3
	r.compras_por_montagem = 1
	r.compras_por_repetir = 1
	r.compras_por_preset = 1
	r.unidades_compradas_por_linha = [4, 2, 0]
	r.comida_gasta_em_tropas = 620
	assert_eq(r.valor_de("tropas compradas"), "3")
	assert_eq(r.valor_de("compras por montagem"), "1")
	assert_eq(r.valor_de("compras por repetir"), "1")
	assert_eq(r.valor_de("compras por preset"), "1")
	assert_eq(r.valor_de("unidades compradas por linha"), "4, 2, 0")
	assert_eq(r.valor_de("comida gasta em tropas"), "620")


func test_registrar_compra_conta_por_origem_e_por_linha() -> void:
	var r := Registro.new(3)
	var lista: Array[FichaUnidade] = [Fabrica.infantaria(), Fabrica.infantaria(), Fabrica.arqueiro(), Fabrica.cavalaria()]
	r.registrar_compra(lista, &"montagem", 290)
	r.registrar_compra(lista, &"repetir", 290)
	r.registrar_compra(lista, &"preset", 290)
	assert_eq(r.tropas_compradas, 3)
	assert_eq(r.compras_por_montagem, 1)
	assert_eq(r.compras_por_repetir, 1)
	assert_eq(r.compras_por_preset, 1)
	assert_eq(r.unidades_compradas_por_linha, [6, 3, 3] as Array[int])
	assert_eq(r.comida_gasta_em_tropas, 870)


## O roteiro de teste pede a composição de cada compra (H-01), não só a soma por linha: quantas de
## cada linha, na ordem infantaria, arqueiro e cavalaria, com as letras I, A e C.
func test_registrar_compra_guarda_a_composicao_de_cada_compra_na_ordem() -> void:
	var r := Registro.new(3)
	assert_eq(r.valor_de("composição de cada compra"), "")
	r.registrar_compra(Fabrica.lista([Fabrica.arqueiro(), Fabrica.infantaria(), Fabrica.infantaria()]), &"montagem", 190)
	r.registrar_compra(Fabrica.lista([Fabrica.arqueiro(), Fabrica.arqueiro()]), &"preset", 100)
	r.registrar_compra(Fabrica.lista([Fabrica.cavalaria(), Fabrica.infantaria(), Fabrica.arqueiro()]), &"repetir", 230)
	assert_eq(r.valor_de("composição de cada compra"), "2I+1A, 2A, 1I+1A+1C")
	r.registrar_compra(Fabrica.lista([Fabrica.infantaria(), Fabrica.infantaria()]), &"outra", 140)
	assert_push_error("origem de compra desconhecida")
	assert_eq(r.valor_de("composição de cada compra"), "2I+1A, 2A, 1I+1A+1C", "compra recusada não entra")


func test_registrar_compra_de_origem_desconhecida_nao_passa_em_silencio() -> void:
	var r := Registro.new(3)
	var lista: Array[FichaUnidade] = [Fabrica.infantaria(), Fabrica.infantaria()]
	r.registrar_compra(lista, &"outra", 140)
	assert_push_error("origem de compra desconhecida")
	assert_eq(r.tropas_compradas, 0)


## Mudou no #252: saiu a linha do registro da regra que escolhia antes o ponto das próximas compras
## (retirada no #252), que vinha antes desta; antes 38 linhas, depois 37. Mudou em 16/12/2026 (#272): as
## duas linhas das eras; antes 37, depois 39; e as duas da evolução de tropa (#273); antes 39, depois 41.
## Mudou em 16/12/2026, pedido do John (#277): as seis linhas do herói e do Favor; antes 41, depois 47.
## Mudou em 26/12/2026, pedido do John (teto de tropas): as duas linhas da ampliação; antes 47, depois 49.
func test_linha_das_ordens_em_texto() -> void:
	var r := Registro.new(3)
	r.ordens_de_movimento = 5
	assert_eq(r.titulos().size(), 49)
	assert_eq(r.valor_de("ordens de movimento"), "5")


func test_linhas_do_combate_em_texto() -> void:
	var r := Registro.new(3)
	r.dano_por_fonte = [240.0, 0.0, 0.0, 0.0]
	r.abates_por_fonte = [2, 0, 0, 0]
	r.unidades_perdidas_por_linha = [1, 0, 0]
	r.unidades_perdidas_por_linha_do_inimigo = [1, 0, 0]
	assert_eq(r.titulos().size(), 49)
	assert_eq(r.valor_de("dano por fonte"), "240.0, 0.0, 0.0, 0.0")
	assert_eq(r.valor_de("abates por fonte"), "2, 0, 0, 0")
	assert_eq(r.valor_de("unidades perdidas por linha"), "1, 0, 0")
	assert_eq(r.valor_de("unidades perdidas por linha do inimigo"), "1, 0, 0")


func test_linhas_das_torres_em_texto() -> void:
	var r := Registro.new(3)
	r.torres_construidas = 2
	r.evolucoes_de_torre = 3
	r.ouro_gasto_em_torres = 1200
	assert_eq(r.titulos().size(), 49)
	assert_eq(r.valor_de("torres construídas"), "2")
	assert_eq(r.valor_de("evoluções de torre"), "3")
	assert_eq(r.valor_de("ouro gasto em torres"), "1200")


func test_registrar_torre_construida_e_evolucao_somam_o_ouro() -> void:
	var r := Registro.new(3)
	r.registrar_torre_construida(300)
	r.registrar_torre_construida(300)
	r.registrar_evolucao_de_torre(150)
	assert_eq(r.torres_construidas, 2)
	assert_eq(r.evolucoes_de_torre, 1)
	assert_eq(r.ouro_gasto_em_torres, 750)


func test_dano_em_texto_tem_uma_casa_decimal() -> void:
	var r := Registro.new(3)
	r.dano_por_fonte = [18.181818, 0.04, 1234.56, 7.0]
	assert_eq(r.valor_de("dano por fonte"), "18.2, 0.0, 1234.6, 7.0")


func test_registrar_abate_por_fonte_ignora_fonte_desconhecida() -> void:
	var r := Registro.new(3)
	r.registrar_abate_por_fonte(Fonte.Tipo.INFANTARIA)
	r.registrar_abate_por_fonte(Fonte.Tipo.TORRE)
	r.registrar_abate_por_fonte(Fonte.Tipo.NENHUMA)
	assert_eq(r.abates_por_fonte, [1, 0, 0, 1] as Array[int])


func test_registrar_unidade_perdida_sem_inimigo_conhecido() -> void:
	var r := Registro.new(3)
	r.registrar_unidade_perdida(FichaUnidade.Linha.INFANTARIA, FichaUnidade.Linha.CAVALARIA)
	r.registrar_unidade_perdida(FichaUnidade.Linha.ARQUEIRO, -1)
	assert_eq(r.unidades_perdidas_por_linha, [1, 1, 0] as Array[int])
	assert_eq(r.unidades_perdidas_por_linha_do_inimigo, [0, 0, 1] as Array[int])


# Leitura por título e funções de contagem.

## Mudou no #252: saiu a linha do registro da regra que escolhia antes o ponto das próximas compras
## (retirada no #252), entre "comida gasta em tropas" e "ordens de movimento" (também no texto de ouro);
## antes 38 títulos, depois 37.
## Mudou em 16/12/2026, pedido do John (#272): entram "evoluções de era" e "ouro gasto em eras", depois
## das torres; antes 37 títulos, depois 39. E no mesmo dia (#273) "evoluções de tropa" e "ouro gasto em
## evoluções de tropa", depois das eras; antes 39, depois 41.
## Mudou em 16/12/2026, pedido do John (#277): entram "dano do herói", "abates do herói", "quedas do
## herói", "revividas do herói", "favor por tempo" e "favor gasto", no fim; antes 41 títulos, depois 47.
## Mudou em 26/12/2026, pedido do John (teto de tropas de 50, 60 e 70): entram "ampliações do teto de
## tropas" e "ouro gasto no teto de tropas", depois das eras; antes 47 títulos, depois 49.
const TITULOS: Array[String] = [
	"resultado",
	"estrelas",
	"vidas no fim",
	"duração em passos",
	"inimigos criados",
	"chegadas por rota",
	"vidas perdidas por rota",
	"vidas perdidas por onda",
	"início das ondas em passos",
	"antecipações",
	"antecipações por toque duplo",
	"passos antecipados",
	"abates",
	"comida por tempo",
	"ouro por tempo",
	"comida por abate",
	"ouro por abate",
	"comida por retorno",
	"comida por antecipação",
	"ouro por antecipação",
	"tropas compradas",
	"compras por montagem",
	"compras por repetir",
	"compras por preset",
	"unidades compradas por linha",
	"composição de cada compra",
	"comida gasta em tropas",
	"ordens de movimento",
	"dano por fonte",
	"abates por fonte",
	"unidades perdidas por linha",
	"unidades perdidas por linha do inimigo",
	"torres construídas",
	"evoluções de torre",
	"ouro gasto em torres",
	"evoluções de era",
	"ouro gasto em eras",
	"ampliações do teto de tropas",
	"ouro gasto no teto de tropas",
	"evoluções de tropa",
	"ouro gasto em evoluções de tropa",
	"atacaram sem bloqueio por onda",
	"passaram sem bloqueio por onda",
	"dano do herói",
	"abates do herói",
	"quedas do herói",
	"revividas do herói",
	"favor por tempo",
	"favor gasto",
]


## Todas as linhas com valor diferente do registro novo.
func _registro_preenchido() -> Registro:
	var r := Registro.new(3)
	r.resultado = Partida.Estado.DERROTA
	r.estrelas = 1
	r.vidas_no_fim = 2
	r.passos = 4321
	r.inimigos_criados = 40
	r.chegadas_por_rota = [5, 6, 7]
	r.vidas_perdidas_por_rota = [5, 6, 8]
	r.vidas_perdidas_por_onda = [0, 3, 16]
	r.inicio_das_ondas = [0, 150, 350]
	r.antecipacoes = 2
	r.antecipacoes_por_toque_duplo = 1
	r.passos_antecipados = 250
	r.abates = 22
	r.comida_por_tempo = 210
	r.ouro_por_tempo = 205
	r.comida_por_abate = 330
	r.ouro_por_abate = 176
	r.comida_por_retorno = 21
	r.comida_por_antecipacao = 31
	r.ouro_por_antecipacao = 17
	r.tropas_compradas = 6
	r.compras_por_montagem = 3
	r.compras_por_repetir = 2
	r.compras_por_preset = 1
	r.unidades_compradas_por_linha = [12, 5, 3]
	r.composicao_das_compras = ["3I+2A", "2I+1A+1C", "2I+1A+1C", "2I+1C", "3I", "1A"]
	r.comida_gasta_em_tropas = 1420
	r.ordens_de_movimento = 9
	r.dano_por_fonte = [1500.26, 320.0, 99.96, 0.0]
	r.abates_por_fonte = [15, 4, 3, 0]
	r.unidades_perdidas_por_linha = [7, 1, 2]
	r.unidades_perdidas_por_linha_do_inimigo = [6, 3, 1]
	r.torres_construidas = 2
	r.evolucoes_de_torre = 1
	r.ouro_gasto_em_torres = 750
	r.atacaram_sem_bloqueio_por_onda = [0, 3, 1]
	r.passaram_sem_bloqueio_por_onda = [0, 0, 2]
	r.dano_do_heroi = 210.5
	r.abates_do_heroi = 3
	r.quedas_do_heroi = 1
	r.revividas_do_heroi = 1
	r.favor_por_tempo = 205
	r.favor_gasto = 150
	return r


func test_texto_de_ouro() -> void:
	var esperado := "\n".join([
		"resultado: derrota",
		"estrelas: 1",
		"vidas no fim: 2",
		"duração em passos: 4321",
		"inimigos criados: 40",
		"chegadas por rota: 5, 6, 7",
		"vidas perdidas por rota: 5, 6, 8",
		"vidas perdidas por onda: 0, 3, 16",
		"início das ondas em passos: 0, 150, 350",
		"antecipações: 2",
		"antecipações por toque duplo: 1",
		"passos antecipados: 250",
		"abates: 22",
		"comida por tempo: 210",
		"ouro por tempo: 205",
		"comida por abate: 330",
		"ouro por abate: 176",
		"comida por retorno: 21",
		"comida por antecipação: 31",
		"ouro por antecipação: 17",
		"tropas compradas: 6",
		"compras por montagem: 3",
		"compras por repetir: 2",
		"compras por preset: 1",
		"unidades compradas por linha: 12, 5, 3",
		"composição de cada compra: 3I+2A, 2I+1A+1C, 2I+1A+1C, 2I+1C, 3I, 1A",
		"comida gasta em tropas: 1420",
		"ordens de movimento: 9",
		"dano por fonte: 1500.3, 320.0, 100.0, 0.0",
		"abates por fonte: 15, 4, 3, 0",
		"unidades perdidas por linha: 7, 1, 2",
		"unidades perdidas por linha do inimigo: 6, 3, 1",
		"torres construídas: 2",
		"evoluções de torre: 1",
		"ouro gasto em torres: 750",
		"evoluções de era: 0",
		"ouro gasto em eras: 0",
		"ampliações do teto de tropas: 0",
		"ouro gasto no teto de tropas: 0",
		"evoluções de tropa: 0",
		"ouro gasto em evoluções de tropa: 0",
		"atacaram sem bloqueio por onda: 0, 3, 1",
		"passaram sem bloqueio por onda: 0, 0, 2",
		"dano do herói: 210.5",
		"abates do herói: 3",
		"quedas do herói: 1",
		"revividas do herói: 1",
		"favor por tempo: 205",
		"favor gasto: 150",
	])
	assert_eq(_registro_preenchido().como_texto(), esperado)


func test_titulos_na_ordem_do_texto() -> void:
	assert_eq(Registro.new(3).titulos(), PackedStringArray(TITULOS))


func test_linhas_sao_pares_de_titulo_e_valor_na_ordem_do_texto() -> void:
	var r := _registro_preenchido()
	var linhas: Array = r.linhas()
	assert_eq(linhas.size(), TITULOS.size())
	var texto := r.como_texto().split("\n")
	for i in linhas.size():
		assert_eq(linhas[i][0], TITULOS[i])
		assert_eq("%s: %s" % [linhas[i][0], linhas[i][1]], texto[i])


func test_valor_de_cada_titulo() -> void:
	var r := _registro_preenchido()
	var texto := r.como_texto().split("\n")
	for i in TITULOS.size():
		assert_eq("%s: %s" % [TITULOS[i], r.valor_de(TITULOS[i])], texto[i], TITULOS[i])
	assert_eq(r.valor_de("resultado"), "derrota")
	assert_eq(r.valor_de("dano por fonte"), "1500.3, 320.0, 100.0, 0.0")


func test_valor_de_lista_vazia_e_vazio_e_a_linha_fica_so_com_o_titulo() -> void:
	var r := Registro.new(3)
	assert_eq(r.valor_de("vidas perdidas por onda"), "")
	assert_string_contains(r.como_texto(), "\nvidas perdidas por onda:\n")


func test_titulo_inexistente_devolve_vazio() -> void:
	assert_eq(Registro.new(3).valor_de("não existe"), "")
	assert_eq(Registro.new(3).valor_de(""), "")


func test_registrar_inimigo_criado() -> void:
	var r := Registro.new(3)
	r.registrar_inimigo_criado()
	r.registrar_inimigo_criado()
	assert_eq(r.inimigos_criados, 2)


func test_registrar_antecipacao() -> void:
	var r := Registro.new(3)
	r.registrar_antecipacao(120, false)
	r.registrar_antecipacao(30, true)
	assert_eq(r.antecipacoes, 2)
	assert_eq(r.antecipacoes_por_toque_duplo, 1)
	assert_eq(r.passos_antecipados, 150)


func test_registrar_inicio_de_onda() -> void:
	var r := Registro.new(3)
	r.registrar_inicio_de_onda(0)
	r.registrar_inicio_de_onda(180)
	assert_eq(r.inicio_das_ondas, [0, 180] as Array[int])


func test_registrar_ordem_de_movimento() -> void:
	var r := Registro.new(3)
	r.registrar_ordem_de_movimento()
	r.registrar_ordem_de_movimento()
	assert_eq(r.ordens_de_movimento, 2)


func test_registrar_fim() -> void:
	var r := Registro.new(3)
	r.registrar_fim(Partida.Estado.VITORIA, 18, 900, 3)
	assert_eq(r.resultado, Partida.Estado.VITORIA)
	assert_eq(r.vidas_no_fim, 18)
	assert_eq(r.passos, 900)
	assert_eq(r.estrelas, 3)


func test_registrar_receitas_da_economia() -> void:
	var r := Registro.new(3)
	r.registrar_renda_por_tempo(2, 1)
	r.registrar_abate(15, 8)
	r.registrar_abate(15, 8)
	r.registrar_retorno(11)
	r.registrar_premio_de_antecipacao(12, 10)
	assert_eq(r.comida_por_tempo, 2)
	assert_eq(r.ouro_por_tempo, 1)
	assert_eq(r.abates, 2)
	assert_eq(r.comida_por_abate, 30)
	assert_eq(r.ouro_por_abate, 16)
	assert_eq(r.comida_por_retorno, 11)
	assert_eq(r.comida_por_antecipacao, 12)
	assert_eq(r.ouro_por_antecipacao, 10)


func test_registrar_ataque_e_passagem_sem_bloqueio_somam_na_onda_e_a_lista_cresce() -> void:
	var r := Registro.new(3)
	r.registrar_ataque_sem_bloqueio(2)
	r.registrar_ataque_sem_bloqueio(2)
	r.registrar_passagem_sem_bloqueio(1)
	assert_eq(r.atacaram_sem_bloqueio_por_onda, [0, 0, 2] as Array[int])
	assert_eq(r.passaram_sem_bloqueio_por_onda, [0, 1] as Array[int])
	assert_eq(r.valor_de("atacaram sem bloqueio por onda"), "0, 0, 2")
	assert_eq(r.valor_de("passaram sem bloqueio por onda"), "0, 1")


## #277: o dano e o abate do herói ficam nas linhas dele, fora das listas por fonte; a queda, a volta e o
## Favor também.
func test_o_heroi_tem_as_linhas_dele() -> void:
	var r := Registro.new(3)
	r.registrar_dano_por_fonte(Fonte.Tipo.HEROI, 45.0)
	r.registrar_abate_por_fonte(Fonte.Tipo.HEROI)
	r.registrar_queda_do_heroi()
	r.registrar_heroi_revivido(150)
	r.registrar_renda_por_tempo(1, 2, 3)
	assert_eq(r.dano_por_fonte, [0.0, 0.0, 0.0, 0.0] as Array[float])
	assert_eq(r.abates_por_fonte, [0, 0, 0, 0] as Array[int])
	assert_eq(r.valor_de("dano do herói"), "45.0")
	assert_eq(r.valor_de("abates do herói"), "1")
	assert_eq(r.valor_de("quedas do herói"), "1")
	assert_eq(r.valor_de("revividas do herói"), "1")
	assert_eq(r.valor_de("favor gasto"), "150")
	assert_eq(r.valor_de("favor por tempo"), "3")
	assert_eq(r.comida_por_tempo, 1)
	assert_eq(r.ouro_por_tempo, 2)
