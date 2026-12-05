extends GutTest
# Partida roteirizada: o mesmo roteiro dá sempre o mesmo registro (desenho do Marco 1, seção 12).

const Fabrica := preload("res://testes/apoio/fabrica.gd")
const Roteiro := preload("res://testes/apoio/roteiro.gd")


func _roteiro(passo_do_terceiro: int = 100) -> Array[Dictionary]:
	var normal := Fabrica.inimigo(1.0)
	var rapido := Fabrica.inimigo(1.5)
	var acoes: Array[Dictionary] = [
		{ "passo": 0, "fazer": func(p: Partida) -> void: p.criar_inimigo(normal, 0) },
		{ "passo": 40, "fazer": func(p: Partida) -> void: p.criar_inimigo(normal, 1) },
		{ "passo": passo_do_terceiro, "fazer": func(p: Partida) -> void: p.criar_inimigo(rapido, 2, 1) },
		{ "passo": 300, "fazer": func(p: Partida) -> void: p.entrada_encerrada = true },
	]
	return acoes


func _rodar(acoes: Array[Dictionary], passos: int = 2000) -> Partida:
	var partida := Partida.new(Fabrica.fase_de_teste())
	Roteiro.rodar(partida, passos, acoes)
	return partida


func test_roteiro_de_referencia() -> void:
	var partida := _rodar(_roteiro())
	assert_eq(partida.estado, Partida.Estado.VITORIA)
	assert_eq(partida.vidas, 17)
	assert_eq(partida.estrelas(), 3)
	assert_eq(partida.registro.chegadas_por_rota, [1, 1, 1] as Array[int])
	# Rota 0 chega no passo 400, rota 1 no 440 (40 + 400), rota 2 no 500 (100 + 400).
	assert_eq(partida.registro.passos, 500)


func test_mesmo_roteiro_mesmo_registro() -> void:
	var a := _rodar(_roteiro())
	var b := _rodar(_roteiro())
	assert_eq(a.registro.como_texto(), b.registro.como_texto())
	assert_eq(a.comandos_como_texto(), b.comandos_como_texto())


func test_trocar_o_passo_de_uma_acao_muda_o_registro() -> void:
	var a := _rodar(_roteiro())
	var b := _rodar(_roteiro(101))
	assert_ne(a.registro.como_texto(), b.registro.como_texto())
	assert_eq(b.registro.passos, 501)


func test_desistir_no_meio() -> void:
	var acoes := _roteiro()
	acoes.append({ "passo": 200, "fazer": func(p: Partida) -> void: p.desistir() })
	var partida := _rodar(acoes)
	assert_eq(partida.estado, Partida.Estado.DERROTA)
	assert_eq(partida.registro.passos, 200)
	assert_eq(partida.comandos.size(), 1)
	assert_eq(partida.comandos[0].passo, 200)


func _praia_sem_defesa() -> Partida:
	var partida := Partida.new(Catalogo.fase(&"praia_de_troia"))
	var acoes: Array[Dictionary] = [
		{ "passo": 0, "fazer": func(p: Partida) -> void: p.chamar_primeira_onda() },
	]
	Roteiro.rodar(partida, 20000, acoes)
	return partida


func test_praia_sem_defesa_termina_em_derrota() -> void:
	var partida := _praia_sem_defesa()
	assert_eq(partida.estado, Partida.Estado.DERROTA)
	assert_eq(partida.vidas, 0)


func test_praia_sem_defesa_mesmo_registro() -> void:
	assert_eq(_praia_sem_defesa().registro.como_texto(), _praia_sem_defesa().registro.como_texto())
