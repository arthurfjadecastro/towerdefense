extends GutTest
# A fase real rodando de ponta a ponta, sem defesa e com defesa: só os testes de dados leem os `.tres`.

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


## Duas compras do preset "Médio recurso" com a bandeira no meio da rota do centro e a primeira
## onda chamada; 1500 passos.
func _praia_com_defesa() -> Partida:
	var partida := Partida.new(Catalogo.fase(&"praia_de_troia"))
	var centro := partida.mapa.rotas[1]
	var meio := centro.ponto_em(centro.comprimento / 2.0)
	var medio := -1
	for i in partida.tropas.quantidade_de_presets():
		if partida.tropas.nome_do_preset(i) == "Médio recurso":
			medio = i
	var acoes: Array[Dictionary] = [
		{ "passo": 0, "fazer": func(p: Partida) -> void: assert_eq(p.mover_bandeira(meio), Recusa.NENHUMA) },
		{ "passo": 0, "fazer": func(p: Partida) -> void: assert_eq(p.comprar_preset(medio), Recusa.NENHUMA) },
		{ "passo": 0, "fazer": func(p: Partida) -> void: assert_eq(p.comprar_preset(medio), Recusa.NENHUMA) },
		{ "passo": 0, "fazer": func(p: Partida) -> void: assert_eq(p.chamar_primeira_onda(), Recusa.NENHUMA) },
	]
	Roteiro.rodar(partida, 1500, acoes)
	return partida


func test_praia_com_defesa_tem_abates_e_e_reproduzivel() -> void:
	var a := _praia_com_defesa()
	var b := _praia_com_defesa()
	assert_eq(a.relogio.passo, 1500)
	assert_gt(a.registro.abates, 0)
	assert_eq(a.registro.como_texto(), b.registro.como_texto())


## Torres nos pontos 0 e 3 e a primeira onda chamada, sem tropas; 2000 passos.
func _praia_com_torres() -> Partida:
	var partida := Partida.new(Catalogo.fase(&"praia_de_troia"))
	var acoes: Array[Dictionary] = [
		{ "passo": 0, "fazer": func(p: Partida) -> void: assert_eq(p.construir_torre(0), Recusa.NENHUMA) },
		{ "passo": 0, "fazer": func(p: Partida) -> void: assert_eq(p.construir_torre(3), Recusa.NENHUMA) },
		{ "passo": 0, "fazer": func(p: Partida) -> void: assert_eq(p.chamar_primeira_onda(), Recusa.NENHUMA) },
	]
	Roteiro.rodar(partida, 2000, acoes)
	return partida


func test_praia_com_torres_abate_pelas_flechas_e_e_reproduzivel() -> void:
	var a := _praia_com_torres()
	var b := _praia_com_torres()
	assert_eq(a.relogio.passo, 2000)
	assert_gt(a.registro.abates, 0)
	assert_eq(a.registro.abates_por_fonte[Fonte.Tipo.TORRE], a.registro.abates, "sem tropas, todo abate é da torre")
	assert_eq(a.registro.valor_de("torres construídas"), "2")
	assert_eq(a.registro.como_texto(), b.registro.como_texto())
	assert_eq(a.comandos_como_texto(), b.comandos_como_texto())
