extends GutTest

const Fabrica := preload("res://testes/apoio/fabrica.gd")

const INFANTARIA := FichaUnidade.Linha.INFANTARIA
const ARQUEIRO := FichaUnidade.Linha.ARQUEIRO
const CAVALARIA := FichaUnidade.Linha.CAVALARIA

var fase: FichaFase
var desenho: DesenhoDeInimigos


func before_each() -> void:
	fase = Fabrica.fase_de_teste()
	desenho = add_child_autofree(DesenhoDeInimigos.new())
	desenho.montar(Mapa.new(fase), fase.largura_da_rota)


func _inimigo(id: int, rota: int, s: float, linha := INFANTARIA, velocidade := 1.0, nivel := 1) -> Inimigo:
	var i := Inimigo.new()
	i.id = id
	i.rota = rota
	i.s = s
	i.ficha = Fabrica.inimigo(velocidade)
	i.ficha.linha = linha
	i.ficha.nivel = nivel
	return i


func _lista(inimigos: Array) -> Array[Inimigo]:
	var lista: Array[Inimigo] = []
	for i in inimigos:
		lista.append(i)
	return lista


func _visiveis() -> Array[int]:
	return [desenho.instancias_visiveis(INFANTARIA), desenho.instancias_visiveis(ARQUEIRO), desenho.instancias_visiveis(CAVALARIA)]


func test_sem_inimigos_nada_visivel() -> void:
	desenho.atualizar(_lista([]), 0.0)
	assert_eq(_visiveis(), [0, 0, 0])


func test_conta_por_linha() -> void:
	desenho.atualizar(_lista([_inimigo(1, 0, 1.0), _inimigo(2, 0, 2.0), _inimigo(3, 1, 1.0, CAVALARIA)]), 0.0)
	assert_eq(_visiveis(), [2, 0, 1])


func test_lista_vazia_de_novo_esconde_tudo() -> void:
	desenho.atualizar(_lista([_inimigo(1, 0, 1.0), _inimigo(2, 1, 1.0, ARQUEIRO)]), 0.0)
	desenho.atualizar(_lista([]), 0.0)
	assert_eq(_visiveis(), [0, 0, 0])


func test_centenas_de_inimigos_e_depois_poucos() -> void:
	var muitos: Array = []
	for k in 150:
		muitos.append(_inimigo(k + 1, k % 3, 1.0))
	desenho.atualizar(_lista(muitos), 0.0)
	assert_eq(desenho.instancias_visiveis(INFANTARIA), 150)
	desenho.atualizar(_lista(muitos.slice(0, 3)), 0.0)
	assert_eq(desenho.instancias_visiveis(INFANTARIA), 3)
	desenho.atualizar(_lista(muitos), 0.0)
	assert_eq(desenho.instancias_visiveis(INFANTARIA), 150)


func test_posicao_na_rota_com_a_base_no_chao() -> void:
	desenho.atualizar(_lista([_inimigo(2, 0, 5.0)]), 0.0)
	var p := desenho.posicao_da_instancia(INFANTARIA, 0)
	assert_almost_eq(p, Vector3(0, 0.6, -20), Vector3.ONE * 0.0001)


func test_altura_da_instancia_e_metade_da_caixa_de_cada_linha() -> void:
	desenho.atualizar(_lista([_inimigo(2, 0, 5.0, CAVALARIA)]), 0.0)
	assert_almost_eq(desenho.posicao_da_instancia(CAVALARIA, 0).y, 0.75, 0.0001)


func test_avanco_em_u_e_multiplicado_pela_velocidade_da_ficha() -> void:
	desenho.atualizar(_lista([_inimigo(2, 0, 5.0)]), 0.5)
	assert_almost_eq(desenho.posicao_da_instancia(INFANTARIA, 0), Vector3(0, 0.6, -19.5), Vector3.ONE * 0.0001)
	desenho.atualizar(_lista([_inimigo(2, 0, 5.0, INFANTARIA, 2.0)]), 0.5)
	assert_almost_eq(desenho.posicao_da_instancia(INFANTARIA, 0), Vector3(0, 0.6, -19.0), Vector3.ONE * 0.0001)


func test_deslocamento_lateral_na_perpendicular_e_dentro_da_rota() -> void:
	desenho.atualizar(_lista([_inimigo(4, 0, 5.0)]), 0.0)
	var p := desenho.posicao_da_instancia(INFANTARIA, 0)
	assert_almost_eq(absf(p.x), fase.largura_da_rota / 3.0, 0.0001)
	assert_almost_eq(p.z, -20.0, 0.0001)
	for id in range(1, 11):
		desenho.atualizar(_lista([_inimigo(id, 0, 5.0)]), 0.0)
		assert_lte(absf(desenho.posicao_da_instancia(INFANTARIA, 0).x), fase.largura_da_rota / 2.0)


func test_deslocamento_lateral_numa_rota_horizontal_vai_no_eixo_z() -> void:
	desenho.atualizar(_lista([_inimigo(4, 1, 5.0)]), 0.0)
	var p := desenho.posicao_da_instancia(INFANTARIA, 0)
	assert_almost_eq(p.x, -20.0, 0.0001)
	assert_almost_eq(absf(p.z), fase.largura_da_rota / 3.0, 0.0001)


func test_no_fim_da_rota_o_avanco_nao_passa_do_castelo() -> void:
	var rota := Mapa.new(fase).rotas[0]
	desenho.atualizar(_lista([_inimigo(2, 0, rota.comprimento)]), 3.0)
	assert_almost_eq(desenho.posicao_da_instancia(INFANTARIA, 0).z, -5.0, 0.0001)


func test_ordem_das_instancias_segue_a_ordem_da_lista() -> void:
	desenho.atualizar(_lista([_inimigo(2, 0, 5.0), _inimigo(2, 0, 8.0)]), 0.0)
	assert_almost_eq(desenho.posicao_da_instancia(INFANTARIA, 0).z, -20.0, 0.0001)
	assert_almost_eq(desenho.posicao_da_instancia(INFANTARIA, 1).z, -17.0, 0.0001)
