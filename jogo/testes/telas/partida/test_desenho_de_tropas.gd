extends GutTest

const Fabrica := preload("res://testes/apoio/fabrica.gd")

var fase: FichaFase
var partida: Partida
var desenho: DesenhoDeTropas


func before_each() -> void:
	fase = Fabrica.fase_de_teste()
	partida = Partida.new(fase)
	desenho = add_child_autofree(DesenhoDeTropas.new())


func _tropa(fichas: Array[FichaUnidade]) -> Tropa:
	return Fabrica.tropa_parada(partida, fichas, Posicao.na_rota(0, 10.0))


func _pecas() -> Array[MeshInstance3D]:
	var pecas: Array[MeshInstance3D] = []
	for filho in desenho.get_children():
		if filho is MeshInstance3D:
			pecas.append(filho)
	return pecas


func _fichas(lista: Array) -> Array[FichaUnidade]:
	var fichas: Array[FichaUnidade] = []
	for f in lista:
		fichas.append(f)
	return fichas


func _pos(tropa: Tropa, posicoes: Array) -> void:
	for i in tropa.unidades.size():
		tropa.unidades[i].pos = posicoes[i]


func test_sem_tropas_nao_ha_peca_nem_numero() -> void:
	desenho.atualizar(partida.tropas.em_campo)
	assert_eq(desenho.pecas_visiveis(), 0)
	assert_eq(desenho.numeros_visiveis().size(), 0)


func test_uma_peca_por_unidade_na_posicao_com_a_altura_certa() -> void:
	var tropa := _tropa(_fichas([Fabrica.infantaria(), Fabrica.infantaria(), Fabrica.arqueiro()]))
	_pos(tropa, [Vector2(1, -10), Vector2(3, -10), Vector2(2, -12)])
	desenho.atualizar(partida.tropas.em_campo)
	assert_eq(desenho.pecas_visiveis(), 3)
	assert_eq(desenho.posicao_da_peca(0), Vector3(1, 0.6, -10))
	assert_eq(desenho.posicao_da_peca(1), Vector3(3, 0.6, -10))
	assert_eq(desenho.posicao_da_peca(2), Vector3(2, 0.6, -12))


func test_cavalaria_tem_a_altura_dela() -> void:
	var tropa := _tropa(_fichas([Fabrica.cavalaria(), Fabrica.cavalaria()]))
	_pos(tropa, [Vector2(1, -10), Vector2(3, -10)])
	desenho.atualizar(partida.tropas.em_campo)
	assert_eq(desenho.posicao_da_peca(0), Vector3(1, 0.75, -10))


func test_cor_do_tipo_no_tom_da_tropa_1() -> void:
	_tropa(_fichas([Fabrica.infantaria(), Fabrica.infantaria(), Fabrica.arqueiro(), Fabrica.cavalaria()]))
	desenho.atualizar(partida.tropas.em_campo)
	assert_eq(desenho.cor_da_peca(0), DesenhoDeTropas.COR_INFANTARIA.lightened(0.18))
	assert_eq(desenho.cor_da_peca(2), DesenhoDeTropas.COR_ARQUEIRO.lightened(0.18))
	assert_eq(desenho.cor_da_peca(3), DesenhoDeTropas.COR_CAVALARIA.lightened(0.18))
	assert_eq(DesenhoDeTropas.COR_INFANTARIA, Color(0.92, 0.56, 0.14))
	assert_eq(DesenhoDeTropas.COR_ARQUEIRO, Color(0.22, 0.62, 0.3))
	assert_eq(DesenhoDeTropas.COR_CAVALARIA, Color(0.82, 0.2, 0.2))


## O número fica 0,6 u acima do topo da unidade mais alta: infantaria e arqueiro 1,2 + 0,6 = 1,8.
func test_o_numero_fica_acima_do_centro_das_unidades() -> void:
	var tropa := _tropa(_fichas([Fabrica.infantaria(), Fabrica.infantaria(), Fabrica.arqueiro()]))
	_pos(tropa, [Vector2(0, -10), Vector2(3, -10), Vector2(0, -13)])
	desenho.atualizar(partida.tropas.em_campo)
	assert_eq(desenho.numeros_visiveis(), PackedStringArray(["1"]))
	assert_almost_eq(desenho.posicao_do_numero(0), Vector3(1, 1.8, -11), Vector3.ONE * 0.001)


func test_duas_tropas_numeros_e_tons_diferentes() -> void:
	_tropa(_fichas([Fabrica.infantaria(), Fabrica.infantaria()]))
	_tropa(_fichas([Fabrica.infantaria(), Fabrica.infantaria()]))
	desenho.atualizar(partida.tropas.em_campo)
	assert_eq(desenho.numeros_visiveis(), PackedStringArray(["1", "2"]))
	assert_eq(desenho.cor_da_peca(0), DesenhoDeTropas.COR_INFANTARIA.lightened(0.18))
	assert_eq(desenho.cor_da_peca(2), DesenhoDeTropas.COR_INFANTARIA.darkened(0.12))
	assert_ne(desenho.cor_da_peca(0), desenho.cor_da_peca(2))


func test_unidade_tirada_da_tropa_some_no_proximo_quadro() -> void:
	var tropa := _tropa(_fichas([Fabrica.infantaria(), Fabrica.infantaria(), Fabrica.arqueiro()]))
	desenho.atualizar(partida.tropas.em_campo)
	assert_eq(desenho.pecas_visiveis(), 3)
	tropa.unidades.remove_at(1)
	desenho.atualizar(partida.tropas.em_campo)
	assert_eq(desenho.pecas_visiveis(), 2)


func test_tropa_eliminada_leva_pecas_e_numero_e_a_outra_continua_certa() -> void:
	var primeira := _tropa(_fichas([Fabrica.infantaria(), Fabrica.infantaria()]))
	var segunda := _tropa(_fichas([Fabrica.arqueiro(), Fabrica.arqueiro()]))
	_pos(segunda, [Vector2(5, -10), Vector2(7, -10)])
	desenho.atualizar(partida.tropas.em_campo)
	assert_eq(desenho.numeros_visiveis(), PackedStringArray(["1", "2"]))
	partida.tropas.em_campo.erase(primeira)
	desenho.atualizar(partida.tropas.em_campo)
	assert_eq(desenho.pecas_visiveis(), 2)
	assert_eq(desenho.numeros_visiveis(), PackedStringArray(["2"]))
	assert_eq(desenho.posicao_da_peca(0), Vector3(5, 0.6, -10))
	assert_eq(desenho.cor_da_peca(0), DesenhoDeTropas.COR_ARQUEIRO.darkened(0.12))
	assert_almost_eq(desenho.posicao_do_numero(0), Vector3(6, 1.8, -10), Vector3.ONE * 0.001)


func test_de_150_para_3_unidades_so_3_pecas_visiveis() -> void:
	var tropas: Array[Tropa] = []
	for i in 15:
		var tropa := Tropa.new()
		tropa.id = i + 1
		for j in 10:
			var unidade := Unidade.new()
			unidade.ficha = Fabrica.infantaria()
			unidade.pos = Vector2(j, -10 - i)
			tropa.unidades.append(unidade)
		tropas.append(tropa)
	desenho.atualizar(tropas)
	assert_eq(desenho.pecas_visiveis(), 150)
	assert_eq(desenho.numeros_visiveis().size(), 15)
	var poucas: Array[Tropa] = [tropas[0]]
	tropas[0].unidades.resize(3)
	desenho.atualizar(poucas)
	assert_eq(desenho.pecas_visiveis(), 3)
	assert_eq(desenho.numeros_visiveis().size(), 1)


func test_pecas_da_mesma_cor_usam_o_mesmo_material() -> void:
	_tropa(_fichas([Fabrica.infantaria(), Fabrica.infantaria(), Fabrica.arqueiro()]))
	desenho.atualizar(partida.tropas.em_campo)
	var a := (desenho.get_child(0) as MeshInstance3D).material_override
	var b := (desenho.get_child(1) as MeshInstance3D).material_override
	var c := (desenho.get_child(2) as MeshInstance3D).material_override
	assert_same(a, b)
	assert_not_same(a, c)


func test_o_numero_e_um_label_virado_para_a_camera_sem_teste_de_profundidade() -> void:
	_tropa(_fichas([Fabrica.infantaria(), Fabrica.infantaria()]))
	desenho.atualizar(partida.tropas.em_campo)
	var rotulos := desenho.get_children().filter(func(c: Node) -> bool: return c is Label3D)
	assert_eq(rotulos.size(), 1)
	var rotulo := rotulos[0] as Label3D
	assert_eq(rotulo.billboard, BaseMaterial3D.BILLBOARD_ENABLED)
	assert_true(rotulo.no_depth_test)
	assert_eq(rotulo.font_size, 48)
	assert_almost_eq(rotulo.pixel_size, 0.02, 0.0001)
	assert_eq(rotulo.outline_size, 12)


## Cavalaria tem 1,5 de altura: o número sobe para 1,5 + 0,6 = 2,1 e não cai dentro da caixa.
func test_o_numero_da_cavalaria_fica_acima_da_caixa_mais_alta() -> void:
	var tropa := _tropa(_fichas([Fabrica.infantaria(), Fabrica.cavalaria()]))
	_pos(tropa, [Vector2(0, -10), Vector2(2, -10)])
	desenho.atualizar(partida.tropas.em_campo)
	assert_almost_eq(desenho.posicao_do_numero(0), Vector3(1, 2.1, -10), Vector3.ONE * 0.001)


func test_tropa_do_meio_eliminada_as_pecas_seguintes_sao_da_terceira() -> void:
	var primeira := _tropa(_fichas([Fabrica.infantaria(), Fabrica.infantaria()]))
	var segunda := _tropa(_fichas([Fabrica.infantaria(), Fabrica.infantaria()]))
	var terceira := _tropa(_fichas([Fabrica.cavalaria(), Fabrica.cavalaria()]))
	_pos(primeira, [Vector2(0, -10), Vector2(1, -10)])
	_pos(terceira, [Vector2(8, -10), Vector2(9, -10)])
	desenho.atualizar(partida.tropas.em_campo)
	var malha_da_infantaria := _pecas()[2].mesh
	assert_ne(_pecas()[4].mesh, malha_da_infantaria)
	partida.tropas.em_campo.erase(segunda)
	desenho.atualizar(partida.tropas.em_campo)
	assert_eq(desenho.pecas_visiveis(), 4)
	assert_eq(desenho.numeros_visiveis(), PackedStringArray(["1", "3"]))
	assert_eq(desenho.posicao_da_peca(2), Vector3(8, 0.75, -10))
	assert_eq(desenho.cor_da_peca(2), DesenhoDeTropas.COR_CAVALARIA.lightened(0.18))
	var peca_da_terceira := _pecas()[2]
	assert_eq((peca_da_terceira.mesh as BoxMesh).size, Vector3(1.0, 1.5, 1.4))
	assert_false(_pecas()[4].visible)
