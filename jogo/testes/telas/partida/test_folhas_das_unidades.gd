extends GutTest
## Quem carrega as folhas de sprites das unidades (#197): o `.json` de medidas e as texturas que o
## empacotador gravou. Aqui numa pasta de teste em `user://`, com folhas pequenas feitas no teste.

const Fabrica := preload("res://testes/apoio/fabrica.gd")
const PASTA := "user://teste_folhas_das_unidades/"


func before_each() -> void:
	DirAccess.make_dir_recursive_absolute(PASTA)


func after_each() -> void:
	for arquivo in DirAccess.get_files_at(PASTA):
		DirAccess.remove_absolute(PASTA + arquivo)


func _gravar(nome: String, medidas: Variant, largura := 20, altura := 10) -> void:
	var arquivo := FileAccess.open(PASTA + nome + ".json", FileAccess.WRITE)
	arquivo.store_string(medidas if medidas is String else JSON.stringify(medidas))
	arquivo.close()
	Image.create(largura, altura, false, Image.FORMAT_RGBA8).save_png(PASTA + nome + ".png")


## As medidas de `nome`, com a folha `<nome>.png` que `_gravar` grava.
func _medidas(nome: String, altura_visivel := 46) -> Dictionary:
	return {"celula": [10, 10], "pes": [5, 9], "altura_visivel": altura_visivel, "folhas": [nome + ".png"],
			"animacoes": {"parado": {"south": {"folha": 0, "x": 0, "y": 0, "quadros": 2}}}}


func test_carrega_medidas_e_texturas() -> void:
	_gravar("troia_infantaria", _medidas("troia_infantaria"))
	var arte := FolhasDasUnidades.carregar(PASTA, "troia_infantaria")
	assert_not_null(arte)
	assert_true(arte.valida())
	assert_eq(arte.celula, Vector2i(10, 10))
	assert_eq(arte.texturas.size(), 1)
	assert_eq(arte.textura(AnimacaoDaUnidade.Estado.PARADO, DirecaoDaArte.SUL).get_size(), Vector2(20, 10))


func test_sem_arquivo_nao_ha_arte_e_nao_quebra() -> void:
	assert_null(FolhasDasUnidades.carregar(PASTA, "grecia_cavalaria"))


func test_medidas_quebradas_ou_sem_folha_nao_valem() -> void:
	_gravar("troia_arqueiro", "{ isto não é json")
	assert_null(FolhasDasUnidades.carregar(PASTA, "troia_arqueiro"))
	var sem_folha := _medidas("troia_cavalaria")
	sem_folha["folhas"] = ["nao_existe.png"]
	_gravar("troia_cavalaria", sem_folha)
	assert_null(FolhasDasUnidades.carregar(PASTA, "troia_cavalaria"))


func test_arte_por_lado_e_linha_e_guardada() -> void:
	_gravar("grecia_arqueiro", _medidas("grecia_arqueiro"))
	var folhas := FolhasDasUnidades.new(PASTA)
	var arte := folhas.arte(FolhasDasUnidades.LADO_DO_INIMIGO, FichaUnidade.Linha.ARQUEIRO)
	assert_not_null(arte)
	assert_same(folhas.arte(FolhasDasUnidades.LADO_DO_INIMIGO, FichaUnidade.Linha.ARQUEIRO), arte)
	assert_null(folhas.arte(FolhasDasUnidades.LADO_DO_JOGADOR, FichaUnidade.Linha.ARQUEIRO))


func test_um_tamanho_de_pixel_so_com_a_infantaria_de_troia_na_altura_combinada() -> void:
	_gravar("troia_infantaria", _medidas("troia_infantaria", 40))
	var folhas := FolhasDasUnidades.new(PASTA)
	assert_almost_eq(folhas.tamanho_do_pixel_da_arte(), FolhasDasUnidades.ALTURA_DA_INFANTARIA / 40.0, 0.00001)
	assert_eq(FolhasDasUnidades.ALTURA_DA_INFANTARIA, 1.8)


func test_sem_a_infantaria_de_troia_o_tamanho_de_pixel_e_o_de_reserva() -> void:
	var folhas := FolhasDasUnidades.new(PASTA)
	assert_almost_eq(folhas.tamanho_do_pixel_da_arte(), FolhasDasUnidades.ALTURA_DA_INFANTARIA
			/ FolhasDasUnidades.ALTURA_VISIVEL_DE_RESERVA, 0.00001)


## Carregar todas antes da partida: depois disso, pedir uma arte não lê mais o disco (os arquivos
## podem até sumir).
## Mudou em 16/12/2026, pedido do John (#277): entra a folha do herói; antes 6 procuradas, depois 7.
## E no mesmo dia (#278) a do chefe; antes 7, depois 8.
## Mudou em 22/12/2026, pedido do John (#302): entra a folha de elite do arqueiro; antes 8, depois 9.
func test_carregar_todas_le_as_seis_de_uma_vez() -> void:
	_gravar("troia_infantaria", _medidas("troia_infantaria"))
	_gravar("grecia_cavalaria", _medidas("grecia_cavalaria"))
	var folhas := FolhasDasUnidades.new(PASTA)
	assert_eq(folhas.procuradas(), 0)
	folhas.carregar_todas()
	assert_eq(folhas.procuradas(), 9, "os dois lados, as três linhas, o herói, o chefe e a de elite do arqueiro")
	for arquivo in DirAccess.get_files_at(PASTA):
		DirAccess.remove_absolute(PASTA + arquivo)
	assert_not_null(folhas.arte(FolhasDasUnidades.LADO_DO_JOGADOR, FichaUnidade.Linha.INFANTARIA))
	assert_not_null(folhas.arte(FolhasDasUnidades.LADO_DO_INIMIGO, FichaUnidade.Linha.CAVALARIA))
	assert_null(folhas.arte(FolhasDasUnidades.LADO_DO_JOGADOR, FichaUnidade.Linha.ARQUEIRO))


func test_folhas_feitas_a_mao_para_os_testes_de_desenho() -> void:
	var folhas := FolhasDasUnidades.vazias()
	assert_null(folhas.arte(FolhasDasUnidades.LADO_DO_JOGADOR, FichaUnidade.Linha.INFANTARIA))
	var arte := ArteDaUnidade.new(_medidas("troia_infantaria"))
	folhas.definir(FolhasDasUnidades.LADO_DO_JOGADOR, FichaUnidade.Linha.INFANTARIA, arte)
	assert_same(folhas.arte(FolhasDasUnidades.LADO_DO_JOGADOR, FichaUnidade.Linha.INFANTARIA), arte)


## #277: o herói usa a folha dele; sem ela, a da linha.
func test_a_arte_do_jogador_e_a_do_heroi_para_o_heroi() -> void:
	var folhas := FolhasDasUnidades.padrao()
	var heroi := Fabrica.heroi()
	assert_not_null(folhas.arte_do_heroi())
	assert_same(folhas.arte_do_jogador(heroi), folhas.arte_do_heroi())
	assert_same(folhas.arte_do_jogador(Fabrica.infantaria()), folhas.arte(FolhasDasUnidades.LADO_DO_JOGADOR, FichaUnidade.Linha.INFANTARIA))
	var sem := FolhasDasUnidades.vazias()
	var infantaria := folhas.arte(FolhasDasUnidades.LADO_DO_JOGADOR, FichaUnidade.Linha.INFANTARIA)
	sem.definir(FolhasDasUnidades.LADO_DO_JOGADOR, FichaUnidade.Linha.INFANTARIA, infantaria)
	assert_same(sem.arte_do_jogador(heroi), infantaria, "sem a folha do herói, a da linha")


## #302, pedido do John em 22/12/2026: o arqueiro começa de aço (a folha da linha, no Arqueiro e no
## Arqueiro Veterano) e só na última evolução (Arqueiro de Elite) passa à folha de elite, a de bronze.
## As outras linhas não têm folha de elite: seguem com a da linha em todos os níveis.
func test_o_arqueiro_de_elite_usa_a_folha_de_elite_e_os_niveis_de_antes_a_da_linha() -> void:
	var folhas := FolhasDasUnidades.padrao()
	var da_linha := folhas.arte(FolhasDasUnidades.LADO_DO_JOGADOR, FichaUnidade.Linha.ARQUEIRO)
	var de_elite := folhas.arte_de_elite(FichaUnidade.Linha.ARQUEIRO)
	assert_not_null(de_elite, "falta a folha troia_arqueiro_elite")
	if de_elite == null:
		return
	assert_ne(de_elite.texturas[0].resource_path, da_linha.texturas[0].resource_path, "duas folhas diferentes")
	var arqueiro := Fabrica.arqueiro()
	for nivel in [1, 2]:
		arqueiro.nivel = nivel
		assert_same(folhas.arte_do_jogador(arqueiro), da_linha, "nível %d: a folha da linha" % nivel)
	arqueiro.nivel = FolhasDasUnidades.NIVEL_DE_ELITE
	assert_eq(FolhasDasUnidades.NIVEL_DE_ELITE, 3, "a ficha da segunda evolução")
	assert_same(folhas.arte_do_jogador(arqueiro), de_elite)
	var infantaria := Fabrica.infantaria()
	infantaria.nivel = FolhasDasUnidades.NIVEL_DE_ELITE
	assert_null(folhas.arte_de_elite(FichaUnidade.Linha.INFANTARIA))
	assert_same(folhas.arte_do_jogador(infantaria), folhas.arte(FolhasDasUnidades.LADO_DO_JOGADOR, FichaUnidade.Linha.INFANTARIA))


func test_sem_a_folha_de_elite_o_arqueiro_de_elite_usa_a_da_linha() -> void:
	var sem := FolhasDasUnidades.vazias()
	var da_linha := FolhasDasUnidades.padrao().arte(FolhasDasUnidades.LADO_DO_JOGADOR, FichaUnidade.Linha.ARQUEIRO)
	sem.definir(FolhasDasUnidades.LADO_DO_JOGADOR, FichaUnidade.Linha.ARQUEIRO, da_linha)
	var arqueiro := Fabrica.arqueiro()
	arqueiro.nivel = FolhasDasUnidades.NIVEL_DE_ELITE
	assert_same(sem.arte_do_jogador(arqueiro), da_linha)
