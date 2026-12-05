extends GutTest
# A bandeira de reunião (GDD §5.2, D5).

const Fabrica := preload("res://testes/apoio/fabrica.gd")

var partida: Partida


func before_each() -> void:
	partida = Partida.new(Fabrica.fase_de_teste())


func test_bandeira_nova_fica_no_portao() -> void:
	assert_true(partida.bandeira.esta_no_castelo())
	assert_eq(partida.bandeira.ponto, partida.mapa.portao)


func test_mover_para_a_rota() -> void:
	assert_eq(partida.mover_bandeira(Vector2(2, -15)), Recusa.NENHUMA)
	assert_eq(partida.bandeira.rota, 0)
	assert_almost_eq(partida.bandeira.s, 10.0, 0.0001)


func test_mover_para_dentro_do_castelo() -> void:
	assert_eq(partida.mover_bandeira(Vector2(1, 1)), Recusa.NENHUMA)
	assert_true(partida.bandeira.esta_no_castelo())
	assert_eq(partida.bandeira.ponto, Vector2(1, 1))


func test_ponto_longe_de_tudo_vai_para_o_mais_proximo() -> void:
	assert_eq(partida.mover_bandeira(Vector2(-40, 3)), Recusa.NENHUMA)
	assert_eq(partida.bandeira.rota, 1)
	assert_almost_eq(partida.bandeira.s, 0.0, 0.0001)


func test_em_pausa_tatica_e_recusado_e_nada_muda() -> void:
	partida.relogio.pausar_tatica()
	assert_eq(partida.mover_bandeira(Vector2(2, -15)), Recusa.PAUSA)
	assert_true(partida.bandeira.esta_no_castelo())
	assert_eq(partida.bandeira.ponto, partida.mapa.portao)
	assert_eq(partida.comandos.size(), 0)
	assert_eq(partida.registro.movimentos_da_bandeira, 0)


func test_partida_encerrada_e_recusada() -> void:
	partida.desistir()
	var comandos := partida.comandos.size()
	assert_eq(partida.mover_bandeira(Vector2(2, -15)), Recusa.PARTIDA_ENCERRADA)
	assert_true(partida.bandeira.esta_no_castelo())
	assert_eq(partida.comandos.size(), comandos)
	assert_eq(partida.registro.movimentos_da_bandeira, 0)


func test_encerrada_vem_antes_de_pausa() -> void:
	partida.relogio.pausar_tatica()
	partida.desistir()
	assert_eq(partida.mover_bandeira(Vector2(2, -15)), Recusa.PARTIDA_ENCERRADA)


func test_o_comando_guarda_o_ponto_pedido() -> void:
	partida.mover_bandeira(Vector2(2, -15))
	partida.mover_bandeira(Vector2(-40, 3))
	assert_eq(partida.comandos.size(), 2)
	assert_eq(partida.comandos[0].nome, &"mover_bandeira")
	assert_eq(partida.comandos[0].dados["x"], 2.0)
	assert_eq(partida.comandos[0].dados["y"], -15.0)
	assert_eq(partida.comandos[1].dados["x"], -40.0)
	assert_eq(partida.comandos[1].dados["y"], 3.0)


func test_o_registro_conta_os_movimentos() -> void:
	partida.mover_bandeira(Vector2(2, -15))
	partida.mover_bandeira(Vector2(1, 1))
	assert_eq(partida.registro.movimentos_da_bandeira, 2)
	assert_eq(partida.registro.ordens_de_movimento, 0)


func test_registro_em_texto_com_as_linhas_novas() -> void:
	partida.mover_bandeira(Vector2(2, -15))
	partida.mover_bandeira(Vector2(1, 1))
	var linhas := partida.registro.como_texto().split("\n")
	assert_eq("\n".join(linhas.slice(linhas.size() - 2)), "\n".join([
		"movimentos da bandeira: 2",
		"ordens de movimento: 0",
	]))
