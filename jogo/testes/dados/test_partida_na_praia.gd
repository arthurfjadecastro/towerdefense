extends GutTest
# A fase real rodando de ponta a ponta, sem defesa: só os testes de dados leem os `.tres`.

const Roteiro := preload("res://testes/apoio/roteiro.gd")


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


func test_praia_sem_defesa_mesmo_registro_e_mesmos_comandos() -> void:
	var a := _praia_sem_defesa()
	var b := _praia_sem_defesa()
	assert_eq(a.registro.como_texto(), b.registro.como_texto())
	assert_eq(a.comandos_como_texto(), b.comandos_como_texto())
	assert_eq(a.comandos_como_texto(), "0 chamar_primeira_onda")
