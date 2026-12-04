extends GutTest

func test_com_commit():
	assert_eq(Versao.formatar("0.1.0", "a1b2c3d"), "v0.1.0 · a1b2c3d")

func test_sem_commit_mostra_dev():
	assert_eq(Versao.formatar("0.1.0", ""), "v0.1.0 · dev")

func test_commit_com_quebra_de_linha():
	assert_eq(Versao.formatar("0.1.0", "a1b2c3d\n"), "v0.1.0 · a1b2c3d")

func test_commit_so_com_espacos_vira_dev():
	assert_eq(Versao.formatar("0.1.0", "  \n"), "v0.1.0 · dev")

func test_atual_sem_arquivo_no_pc():
	assert_eq(Versao.atual(), "v0.1.0 · dev")
