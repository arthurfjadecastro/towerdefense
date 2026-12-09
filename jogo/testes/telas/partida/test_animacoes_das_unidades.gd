extends GutTest
## As animações de todas as unidades de um lado e os corpos de quem morreu (#197). Quem some da lista
## com um aviso de morte vira corpo; quem some sem ele (o inimigo que chegou ao castelo) some na hora.

const E := AnimacaoDaUnidade.Estado

var animacoes: AnimacoesDasUnidades


func before_each() -> void:
	animacoes = AnimacoesDasUnidades.new()


## Um quadro da tela: observa os ids da lista, todos parados em (id, 0), e fecha o quadro.
func _quadro(agora: float, ids: Array, mortos: Array[int] = []) -> void:
	animacoes.receber_mortes(mortos)
	animacoes.comecar_quadro()
	for id: int in ids:
		animacoes.observar(id, null, agora, Vector2(id, 0), Vector2.ZERO, 0, 100.0)
	animacoes.terminar_quadro(agora)


func test_a_animacao_nova_nasce_na_direcao_inicial_do_lado() -> void:
	animacoes.direcao_inicial = DirecaoDaArte.NORTE
	animacoes.comecar_quadro()
	assert_eq(animacoes.observar(4, null, 0.0, Vector2.ZERO, Vector2.ZERO, 0, 100.0).direcao, DirecaoDaArte.NORTE)


func test_observar_de_novo_devolve_a_mesma_animacao() -> void:
	animacoes.comecar_quadro()
	var primeira := animacoes.observar(4, null, 0.0, Vector2.ZERO, Vector2.ZERO, 0, 100.0)
	animacoes.terminar_quadro(0.0)
	animacoes.comecar_quadro()
	var segunda := animacoes.observar(4, null, 0.1, Vector2(1, 0), Vector2.ZERO, 0, 100.0)
	assert_same(primeira, segunda)
	assert_eq(segunda.estado, E.ANDAR)
	assert_same(animacoes.animacao_de(4), segunda)


func test_quem_morre_vira_corpo_com_o_ultimo_ponto() -> void:
	_quadro(0.0, [1, 2])
	animacoes.animacao_de(2).ponto = Vector3(2, 0, 5)
	_quadro(0.1, [1], [2])
	var corpos := animacoes.corpos()
	assert_eq(corpos.size(), 1)
	assert_eq(corpos[0].id, 2)
	assert_eq(corpos[0].estado, E.MORRER)
	assert_eq(corpos[0].ponto, Vector3(2, 0, 5))
	assert_null(animacoes.animacao_de(2))


func test_quem_some_sem_aviso_de_morte_nao_deixa_corpo() -> void:
	_quadro(0.0, [1, 2])
	_quadro(0.1, [1])
	assert_eq(animacoes.corpos().size(), 0)
	assert_null(animacoes.animacao_de(2))


func test_aviso_de_morte_vale_so_no_quadro_em_que_chega() -> void:
	_quadro(0.0, [1, 2])
	_quadro(0.1, [1, 2], [2])
	_quadro(0.2, [1])
	assert_eq(animacoes.corpos().size(), 0)


func test_o_corpo_some_depois_de_tempo_do_corpo() -> void:
	_quadro(0.0, [1, 2])
	_quadro(0.1, [1], [2])
	_quadro(0.1 + AnimacaoDaUnidade.TEMPO_DO_CORPO - 0.05, [1])
	assert_eq(animacoes.corpos().size(), 1)
	_quadro(0.1 + AnimacaoDaUnidade.TEMPO_DO_CORPO, [1])
	assert_eq(animacoes.corpos().size(), 0)


func test_tropa_inteira_morre_no_mesmo_quadro() -> void:
	_quadro(0.0, [1, 2, 3])
	_quadro(0.1, [], [1, 2, 3])
	assert_eq(animacoes.corpos().size(), 3)
	assert_eq(animacoes.quantas_vivas(), 0)
	_quadro(0.1 + AnimacaoDaUnidade.TEMPO_DO_CORPO, [])
	assert_eq(animacoes.corpos().size(), 0)


func test_pausa_segura_os_corpos() -> void:
	_quadro(0.0, [1])
	_quadro(0.1, [], [1])
	for i in 200:
		_quadro(0.1, [])
	assert_eq(animacoes.corpos().size(), 1)


func test_limpar_esquece_vivas_e_corpos() -> void:
	_quadro(0.0, [1, 2])
	_quadro(0.1, [1], [2])
	animacoes.limpar()
	assert_eq(animacoes.corpos().size(), 0)
	assert_eq(animacoes.quantas_vivas(), 0)
