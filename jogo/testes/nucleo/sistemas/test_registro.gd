extends GutTest

const Fabrica := preload("res://testes/apoio/fabrica.gd")
# O registro da partida e o seu texto de conferência.


func test_registro_novo_em_texto() -> void:
	var r := Registro.new(3)
	var esperado := "\n".join([
		"resultado: em curso",
		"estrelas: 0",
		"vidas no fim: 0",
		"duração em passos: 0",
		"inimigos criados: 0",
		"chegadas por rota: 0, 0, 0",
		"vidas perdidas por rota: 0, 0, 0",
		"vidas perdidas por onda:",
		"início das ondas em passos:",
		"antecipações: 0",
		"antecipações por toque duplo: 0",
		"passos antecipados: 0",
		"abates: 0",
		"comida por tempo: 0",
		"ouro por tempo: 0",
		"comida por abate: 0",
		"ouro por abate: 0",
		"comida por retorno: 0",
		"comida por antecipação: 0",
		"ouro por antecipação: 0",
		"tropas compradas: 0",
		"compras por montagem: 0",
		"compras por repetir: 0",
		"compras por preset: 0",
		"unidades compradas por linha: 0, 0, 0",
		"comida gasta em tropas: 0",
		"movimentos da bandeira: 0",
		"ordens de movimento: 0",
		"dano por fonte: 0.0, 0.0, 0.0, 0.0",
		"abates por fonte: 0, 0, 0, 0",
		"unidades perdidas por linha: 0, 0, 0",
		"unidades perdidas por linha do inimigo: 0, 0, 0",
	])
	assert_eq(r.como_texto(), esperado)


func test_registro_preenchido_em_texto() -> void:
	var r := Registro.new(3)
	r.resultado = Partida.Estado.VITORIA
	r.estrelas = 3
	r.vidas_no_fim = 19
	r.passos = 1234
	r.inimigos_criados = 3
	r.chegadas_por_rota = [1, 0, 0]
	r.vidas_perdidas_por_rota = [1, 0, 0]
	r.vidas_perdidas_por_onda = [1]
	var esperado := "\n".join([
		"resultado: vitória",
		"estrelas: 3",
		"vidas no fim: 19",
		"duração em passos: 1234",
		"inimigos criados: 3",
		"chegadas por rota: 1, 0, 0",
		"vidas perdidas por rota: 1, 0, 0",
		"vidas perdidas por onda: 1",
		"início das ondas em passos:",
		"antecipações: 0",
		"antecipações por toque duplo: 0",
		"passos antecipados: 0",
		"abates: 0",
		"comida por tempo: 0",
		"ouro por tempo: 0",
		"comida por abate: 0",
		"ouro por abate: 0",
		"comida por retorno: 0",
		"comida por antecipação: 0",
		"ouro por antecipação: 0",
		"tropas compradas: 0",
		"compras por montagem: 0",
		"compras por repetir: 0",
		"compras por preset: 0",
		"unidades compradas por linha: 0, 0, 0",
		"comida gasta em tropas: 0",
		"movimentos da bandeira: 0",
		"ordens de movimento: 0",
		"dano por fonte: 0.0, 0.0, 0.0, 0.0",
		"abates por fonte: 0, 0, 0, 0",
		"unidades perdidas por linha: 0, 0, 0",
		"unidades perdidas por linha do inimigo: 0, 0, 0",
	])
	assert_eq(r.como_texto(), esperado)


func test_resultado_derrota_em_texto() -> void:
	var r := Registro.new(1)
	r.resultado = Partida.Estado.DERROTA
	r.vidas_perdidas_por_onda = [0, 2]
	assert_string_contains(r.como_texto(), "resultado: derrota")
	assert_string_contains(r.como_texto(), "vidas perdidas por onda: 0, 2")


func test_linhas_das_ondas_em_texto() -> void:
	var r := Registro.new(3)
	r.inicio_das_ondas = [0, 200, 400]
	r.antecipacoes = 1
	r.antecipacoes_por_toque_duplo = 1
	r.passos_antecipados = 180
	var linhas := r.como_texto().split("\n")
	assert_eq(linhas.size(), 32)
	assert_eq(linhas[8], "início das ondas em passos: 0, 200, 400")
	assert_eq(linhas[9], "antecipações: 1")
	assert_eq(linhas[10], "antecipações por toque duplo: 1")
	assert_eq(linhas[11], "passos antecipados: 180")


func test_linhas_da_economia_em_texto() -> void:
	var r := Registro.new(3)
	r.abates = 3
	r.comida_por_tempo = 10
	r.ouro_por_tempo = 10
	r.comida_por_abate = 45
	r.ouro_por_abate = 24
	r.comida_por_antecipacao = 12
	r.ouro_por_antecipacao = 10
	var linhas := r.como_texto().split("\n")
	assert_eq(linhas.size(), 32)
	assert_eq(linhas[12], "abates: 3")
	assert_eq(linhas[13], "comida por tempo: 10")
	assert_eq(linhas[14], "ouro por tempo: 10")
	assert_eq(linhas[15], "comida por abate: 45")
	assert_eq(linhas[16], "ouro por abate: 24")
	assert_eq(linhas[17], "comida por retorno: 0")
	assert_eq(linhas[18], "comida por antecipação: 12")
	assert_eq(linhas[19], "ouro por antecipação: 10")


func test_compras_de_tropas_em_texto() -> void:
	var r := Registro.new(3)
	r.tropas_compradas = 3
	r.compras_por_montagem = 1
	r.compras_por_repetir = 1
	r.compras_por_preset = 1
	r.unidades_compradas_por_linha = [4, 2, 0]
	r.comida_gasta_em_tropas = 620
	var linhas := r.como_texto().split("\n")
	assert_eq("\n".join(linhas.slice(20, 26)), "\n".join([
		"tropas compradas: 3",
		"compras por montagem: 1",
		"compras por repetir: 1",
		"compras por preset: 1",
		"unidades compradas por linha: 4, 2, 0",
		"comida gasta em tropas: 620",
	]))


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


func test_registrar_compra_de_origem_desconhecida_nao_passa_em_silencio() -> void:
	var r := Registro.new(3)
	var lista: Array[FichaUnidade] = [Fabrica.infantaria(), Fabrica.infantaria()]
	r.registrar_compra(lista, &"outra", 140)
	assert_push_error("origem de compra desconhecida")
	assert_eq(r.tropas_compradas, 0)


func test_linhas_da_bandeira_e_das_ordens_em_texto() -> void:
	var r := Registro.new(3)
	r.movimentos_da_bandeira = 2
	r.ordens_de_movimento = 5
	var linhas := r.como_texto().split("\n")
	assert_eq(linhas.size(), 32)
	assert_eq(linhas[26], "movimentos da bandeira: 2")
	assert_eq(linhas[27], "ordens de movimento: 5")


func test_linhas_do_combate_em_texto() -> void:
	var r := Registro.new(3)
	r.dano_por_fonte = [240.0, 0.0, 0.0, 0.0]
	r.abates_por_fonte = [2, 0, 0, 0]
	r.unidades_perdidas_por_linha = [1, 0, 0]
	r.unidades_perdidas_por_linha_do_inimigo = [1, 0, 0]
	var linhas := r.como_texto().split("\n")
	assert_eq(linhas.size(), 32)
	assert_eq("\n".join(linhas.slice(28, 32)), "\n".join([
		"dano por fonte: 240.0, 0.0, 0.0, 0.0",
		"abates por fonte: 2, 0, 0, 0",
		"unidades perdidas por linha: 1, 0, 0",
		"unidades perdidas por linha do inimigo: 1, 0, 0",
	]))


func test_dano_em_texto_tem_uma_casa_decimal() -> void:
	var r := Registro.new(3)
	r.dano_por_fonte = [18.181818, 0.04, 1234.56, 7.0]
	assert_string_contains(r.como_texto(), "dano por fonte: 18.2, 0.0, 1234.6, 7.0")


func test_contar_abate_por_fonte_ignora_fonte_desconhecida() -> void:
	var r := Registro.new(3)
	r.contar_abate_por_fonte(Fonte.Tipo.INFANTARIA)
	r.contar_abate_por_fonte(Fonte.Tipo.TORRE)
	r.contar_abate_por_fonte(Fonte.Tipo.NENHUMA)
	assert_eq(r.abates_por_fonte, [1, 0, 0, 1] as Array[int])


func test_contar_unidade_perdida_sem_inimigo_conhecido() -> void:
	var r := Registro.new(3)
	r.contar_unidade_perdida(FichaUnidade.Linha.INFANTARIA, FichaUnidade.Linha.CAVALARIA)
	r.contar_unidade_perdida(FichaUnidade.Linha.ARQUEIRO, -1)
	assert_eq(r.unidades_perdidas_por_linha, [1, 1, 0] as Array[int])
	assert_eq(r.unidades_perdidas_por_linha_do_inimigo, [0, 0, 1] as Array[int])
