extends GutTest
# Um comando de jogo aceito: passo, nome e dados.


func test_texto_com_dados() -> void:
	var comando := Comando.new(20, &"antecipar_onda", { "origem": &"botao" })
	assert_eq(comando.como_texto(), "20 antecipar_onda origem=botao")


func test_texto_sem_dados() -> void:
	assert_eq(Comando.new(0, &"chamar_primeira_onda").como_texto(), "0 chamar_primeira_onda")


func test_texto_com_duas_chaves_em_ordem_alfabetica() -> void:
	var comando := Comando.new(5, &"x", { "zeta": 2, "alfa": 1 })
	assert_eq(comando.como_texto(), "5 x alfa=1 zeta=2")


func test_iguais_com_mesmo_passo_nome_e_dados() -> void:
	var a := Comando.new(20, &"antecipar_onda", { "origem": &"botao" })
	var b := Comando.new(20, &"antecipar_onda", { "origem": &"botao" })
	assert_true(a.igual_a(b))


func test_diferentes_se_o_passo_muda() -> void:
	var a := Comando.new(20, &"antecipar_onda", { "origem": &"botao" })
	assert_false(a.igual_a(Comando.new(21, &"antecipar_onda", { "origem": &"botao" })))


func test_diferentes_se_o_nome_muda() -> void:
	var a := Comando.new(20, &"antecipar_onda")
	assert_false(a.igual_a(Comando.new(20, &"desistir")))


func test_diferentes_se_um_dado_muda() -> void:
	var a := Comando.new(20, &"antecipar_onda", { "origem": &"botao" })
	assert_false(a.igual_a(Comando.new(20, &"antecipar_onda", { "origem": &"toque_duplo" })))
	assert_false(a.igual_a(Comando.new(20, &"antecipar_onda")))


func test_iguais_sem_dados() -> void:
	assert_true(Comando.new(0, &"chamar_primeira_onda").igual_a(Comando.new(0, &"chamar_primeira_onda")))
