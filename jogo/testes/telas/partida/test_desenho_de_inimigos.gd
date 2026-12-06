extends "res://testes/apoio/base_de_tela.gd"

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


## Conta as peças que o motor desenharia: filhos MeshInstance3D com `visible` ligado.
func _desenhadas(linha: FichaUnidade.Linha) -> int:
	return desenho.pecas_visiveis(linha)


func _total_desenhado() -> int:
	var total := 0
	for filho in desenho.get_children():
		if filho is MeshInstance3D and filho.visible:
			total += 1
	return total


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
	assert_eq(_total_desenhado(), 0, "nenhuma peça sobrando visível")


func test_centenas_de_inimigos_e_depois_poucos() -> void:
	var muitos: Array = []
	for k in 150:
		muitos.append(_inimigo(k + 1, k % 3, 1.0))
	desenho.atualizar(_lista(muitos), 0.0)
	assert_eq(desenho.instancias_visiveis(INFANTARIA), 150)
	assert_eq(_desenhadas(INFANTARIA), 150)
	desenho.atualizar(_lista(muitos.slice(0, 3)), 0.0)
	assert_eq(desenho.instancias_visiveis(INFANTARIA), 3)
	assert_eq(_desenhadas(INFANTARIA), 3, "as 147 peças que sobraram ficam escondidas")
	assert_eq(_total_desenhado(), 3)
	desenho.atualizar(_lista(muitos), 0.0)
	assert_eq(_desenhadas(INFANTARIA), 150)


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


func test_no_portao_o_avanco_nao_passa_do_portao() -> void:
	# Mudou na N12 (#83): o inimigo cruza o círculo até o portão; antes parava em z = -5, no fim da rota.
	var mapa := Mapa.new(fase)
	desenho.atualizar(_lista([_inimigo(2, 0, mapa.comprimento_ate_o_portao(0))]), 3.0)
	assert_almost_eq(desenho.posicao_da_instancia(INFANTARIA, 0).z, 0.0, 0.0001)


func test_inimigo_alem_do_fim_da_rota_e_desenhado_no_ponto_da_travessia() -> void:
	# s = 22 na rota 0: 2 u depois do fim (0,-5), em (0,-3). O id 2 fica na faixa do meio (x = 0).
	desenho.atualizar(_lista([_inimigo(2, 0, 22.0)]), 0.0)
	assert_almost_eq(desenho.posicao_da_instancia(INFANTARIA, 0), Vector3(0, 0.6, -3.0), Vector3.ONE * 0.0001)


func test_o_avanco_que_cruza_o_fim_da_rota_continua_na_travessia() -> void:
	# Rota 0 termina em (0,-5), a 20 u. Em s = 19,9 com avanço de 0,3 u (velocidade 1): s = 20,2, 0,2 u
	# depois do fim, em (0,-4,8): nem preso no fim (z = -5) nem pulando para o portão (z = 0).
	desenho.atualizar(_lista([_inimigo(2, 0, 19.9)]), 0.3)
	assert_almost_eq(desenho.posicao_da_instancia(INFANTARIA, 0), Vector3(0, 0.6, -4.8), Vector3.ONE * 0.0001)


func test_a_travessia_tambem_avanca_entre_dois_passos_e_desloca_na_perpendicular() -> void:
	# Rota 2 em s = 32 (3 u dentro do círculo, em (3,0)), andando para -x; avanço de 0,5 u a
	# velocidade 1 leva a (2,5;0). O id 4 (faixa 4 − 2 = 2) desloca 2 × 2 / 6 u no eixo z.
	desenho.atualizar(_lista([_inimigo(4, 2, 32.0)]), 0.5)
	var p := desenho.posicao_da_instancia(INFANTARIA, 0)
	assert_almost_eq(p.x, 2.5, 0.0001)
	assert_almost_eq(absf(p.z), fase.largura_da_rota / 3.0, 0.0001)


func test_ordem_das_instancias_segue_a_ordem_da_lista() -> void:
	desenho.atualizar(_lista([_inimigo(2, 0, 5.0), _inimigo(2, 0, 8.0)]), 0.0)
	assert_almost_eq(desenho.posicao_da_instancia(INFANTARIA, 0).z, -20.0, 0.0001)
	assert_almost_eq(desenho.posicao_da_instancia(INFANTARIA, 1).z, -17.0, 0.0001)


func _cor_da_peca(indice: int, linha := INFANTARIA) -> Color:
	var peca := desenho.get_child(indice) as MeshInstance3D
	return (peca.material_override as StandardMaterial3D).albedo_color


func test_cor_da_infantaria_por_nivel() -> void:
	var base := Color(0.55, 0.2, 0.15)
	desenho.atualizar(_lista([_inimigo(1, 0, 1.0, INFANTARIA, 1.0, 1), _inimigo(2, 0, 2.0, INFANTARIA, 1.0, 2),
			_inimigo(3, 0, 3.0, INFANTARIA, 1.0, 3)]), 0.0)
	assert_eq(_cor_da_peca(0), base.lightened(0.25))
	assert_eq(_cor_da_peca(1), base)
	assert_eq(_cor_da_peca(2), base.darkened(0.3))


func test_cor_base_do_arqueiro_e_da_cavalaria() -> void:
	desenho.atualizar(_lista([_inimigo(1, 0, 1.0, ARQUEIRO, 1.0, 2), _inimigo(2, 0, 2.0, CAVALARIA, 1.0, 2)]), 0.0)
	assert_eq(_cor_da_peca(0), Color(0.45, 0.2, 0.5))
	assert_eq(_cor_da_peca(1), Color(0.3, 0.2, 0.15))


func test_pecas_da_mesma_cor_dividem_o_material() -> void:
	desenho.atualizar(_lista([_inimigo(1, 0, 1.0), _inimigo(2, 0, 2.0), _inimigo(3, 0, 3.0, INFANTARIA, 1.0, 3)]), 0.0)
	var a := (desenho.get_child(0) as MeshInstance3D).material_override
	var b := (desenho.get_child(1) as MeshInstance3D).material_override
	var c := (desenho.get_child(2) as MeshInstance3D).material_override
	assert_same(a, b)
	assert_not_same(a, c)


func test_montar_de_novo_nao_deixa_pecas_velhas() -> void:
	desenho.atualizar(_lista([_inimigo(1, 0, 1.0), _inimigo(2, 0, 2.0)]), 0.0)
	desenho.montar(Mapa.new(fase), fase.largura_da_rota)
	await wait_process_frames(1)
	assert_eq(_total_desenhado(), 0, "nenhuma peça velha visível")
	assert_eq(desenho.get_child_count(), 0)
	desenho.atualizar(_lista([_inimigo(1, 0, 1.0)]), 0.0)
	assert_eq(_total_desenhado(), 1)


func test_peca_ja_visivel_e_com_o_material_certo_nao_e_reatribuida() -> void:
	desenho.atualizar(_lista([_inimigo(1, 0, 1.0)]), 0.0)
	var peca := desenho.get_child(0) as MeshInstance3D
	var material := peca.material_override
	desenho.atualizar(_lista([_inimigo(1, 0, 2.0)]), 0.0)
	assert_same(peca.material_override, material)
	assert_true(peca.visible)


func test_inimigo_bloqueado_nao_e_adiantado_e_o_livre_e() -> void:
	var bloqueado := _inimigo(1, 0, 10.0, INFANTARIA, 2.0)
	bloqueado.bloqueador = 7
	var livre := _inimigo(2, 0, 10.0, INFANTARIA, 2.0)
	desenho.atualizar(_lista([bloqueado, livre]), 0.5)
	var rota := Mapa.new(fase).rotas[0]
	assert_almost_eq(desenho.posicao_da_instancia(INFANTARIA, 0).z, rota.ponto_em(10.0).y, 0.001)
	assert_almost_eq(desenho.posicao_da_instancia(INFANTARIA, 1).z, rota.ponto_em(11.0).y, 0.001)


func test_inimigo_fora_da_rota_e_desenhado_na_posicao_real_sem_faixa_nem_avanco() -> void:
	# Decisão #64: fora do caminho a tela chega ao ponto dele por `Mapa.ponto_do`, que é a posição
	# real; nem o deslocamento da faixa (id 2: faixa do meio, 0) nem o avanço entre passos valem.
	var fora := _inimigo(3, 0, 10.0)
	fora.fora_da_rota = true
	fora.pos = Vector2(2.5, -14)
	desenho.atualizar(_lista([fora]), 0.5)
	assert_almost_eq(desenho.posicao_da_instancia(INFANTARIA, 0), Vector3(2.5, 0.6, -14), Vector3.ONE * 0.0001)


func test_quadro_parado_nao_grava_posicao_e_quem_andou_grava_uma_vez() -> void:
	var parado := _inimigo(1, 0, 10.0)
	var andando := _inimigo(2, 1, 12.0)
	var lista := _lista([parado, andando])
	desenho.atualizar(lista, 0.0)
	var antes := desenho.posicoes_gravadas()
	for _i in 10:
		desenho.atualizar(lista, 0.0)
	assert_eq(desenho.posicoes_gravadas(), antes, "nada mexeu: nenhuma posição gravada")
	andando.s = 13.0
	desenho.atualizar(lista, 0.0)
	assert_eq(desenho.posicoes_gravadas(), antes + 1, "só a peça que andou")


func test_nivel_define_o_material_da_tabela_sem_criar_material_novo() -> void:
	var lista := _lista([_inimigo(1, 0, 10.0, INFANTARIA, 1.0, 0), _inimigo(2, 0, 11.0, INFANTARIA, 1.0, 1),
			_inimigo(3, 0, 12.0, INFANTARIA, 1.0, 2), _inimigo(4, 0, 13.0, INFANTARIA, 1.0, 3),
			_inimigo(5, 0, 14.0, INFANTARIA, 1.0, 5)])
	desenho.atualizar(lista, 0.0)
	var base: Color = DesenhoDeInimigos.CORES[INFANTARIA]
	var cores: Array[Color] = []
	for i in 5:
		cores.append(((desenho.get_child(i) as MeshInstance3D).material_override as StandardMaterial3D).albedo_color)
	assert_eq(cores[0], base.lightened(DesenhoDeInimigos.CLAREAR_NIVEL_1), "nível 0")
	assert_eq(cores[1], cores[0], "nível 1")
	assert_eq(cores[2], base, "nível 2")
	assert_eq(cores[3], base.darkened(DesenhoDeInimigos.ESCURECER_NIVEL_3), "nível 3")
	assert_eq(cores[4], cores[3], "nível acima de 3")


# T7 (#117): quem ataca a mesma unidade é espalhado para dar para contar; sair do caminho e voltar
# não dá salto; barras e avisos usam o ponto desenhado.

## Inimigos fora do caminho, todos no mesmo ponto, atacando a mesma presa; ids 1 a `quantos`.
func _atacantes(quantos: int, presa := 7, ponto := Vector2(0, -15)) -> Array[Inimigo]:
	var lista: Array[Inimigo] = []
	for id in range(1, quantos + 1):
		var inimigo := _inimigo(id, 0, 10.0)
		inimigo.fora_da_rota = true
		inimigo.pos = ponto
		inimigo.presa = presa
		lista.append(inimigo)
	return lista


func _ponto_da_peca(indice: int) -> Vector2:
	var p := desenho.posicao_da_instancia(INFANTARIA, indice)
	return Vector2(p.x, p.z)


func test_oito_atacando_a_mesma_presa_vao_para_oito_pontos_separados_e_perto_do_ponto_real() -> void:
	var real := Vector2(0, -15)
	desenho.atualizar(_atacantes(8), 0.0)
	for i in 8:
		assert_lte(_ponto_da_peca(i).distance_to(real), 1.8001, "peça %d perto do ponto real" % i)
		for j in range(i + 1, 8):
			assert_gte(_ponto_da_peca(i).distance_to(_ponto_da_peca(j)), 0.5, "peças %d e %d separadas" % [i, j])


func test_o_lugar_de_cada_um_e_o_da_ordem_dos_ids() -> void:
	var real := Vector2(0, -15)
	desenho.atualizar(_atacantes(8), 0.0)
	assert_almost_eq(_ponto_da_peca(0), real, Vector2.ONE * 0.0001)
	for i in range(1, 6 + 1):
		assert_almost_eq(_ponto_da_peca(i).distance_to(real), 0.9, 0.0001, "1º círculo")
	assert_almost_eq(_ponto_da_peca(7).distance_to(real), 1.8, 0.0001, "2º círculo")
	for i in 8:
		assert_almost_eq(_ponto_da_peca(i), real + DesenhoDeInimigos.deslocamento_do_lugar(i), Vector2.ONE * 0.0001)


func test_o_primeiro_circulo_e_de_60_em_60_graus_e_o_segundo_de_30_em_30() -> void:
	assert_almost_eq(DesenhoDeInimigos.deslocamento_do_lugar(1).angle_to(DesenhoDeInimigos.deslocamento_do_lugar(2)), deg_to_rad(60.0), 0.0001)
	assert_almost_eq(DesenhoDeInimigos.deslocamento_do_lugar(7).angle_to(DesenhoDeInimigos.deslocamento_do_lugar(8)), deg_to_rad(30.0), 0.0001)
	assert_eq(DesenhoDeInimigos.deslocamento_do_lugar(0), Vector2.ZERO)
	assert_almost_eq(DesenhoDeInimigos.deslocamento_do_lugar(30).length(), 1.8, 0.0001, "passando dos lugares, repete o 2º círculo")


func test_presas_diferentes_nao_se_espalham_entre_si() -> void:
	var lista := _atacantes(2, 7)
	var outro := _inimigo(3, 0, 10.0)
	outro.fora_da_rota = true
	outro.pos = Vector2(0, -15)
	outro.presa = 9
	lista.append(outro)
	desenho.atualizar(lista, 0.0)
	assert_almost_eq(_ponto_da_peca(2), Vector2(0, -15), Vector2.ONE * 0.0001, "primeiro da presa 9")


func test_quem_ainda_anda_ate_a_presa_longe_do_grupo_fica_no_ponto_real() -> void:
	var lista := _atacantes(2, 7)
	lista[1].pos = Vector2(0, -22)
	desenho.atualizar(lista, 0.0)
	assert_almost_eq(_ponto_da_peca(1), Vector2(0, -22), Vector2.ONE * 0.0001)


func test_o_bloqueado_fora_do_caminho_tambem_conta_como_atacando_o_bloqueador() -> void:
	var lista := _atacantes(2, 0)
	lista[0].bloqueador = 7
	lista[1].bloqueador = 7
	desenho.atualizar(lista, 0.0)
	assert_gt(_ponto_da_peca(1).distance_to(_ponto_da_peca(0)), 0.5)


func test_tirando_um_do_meio_os_outros_vao_para_os_lugares_novos_sem_teleporte() -> void:
	var lista := _atacantes(8)
	desenho.atualizar(lista, 0.0)
	var antes: Array[Vector2] = []
	for i in 8:
		antes.append(_ponto_da_peca(i))
	lista.remove_at(3)
	desenho.atualizar(lista, 0.0, 0.05)
	for i in 7:
		var destino := Vector2(0, -15) + DesenhoDeInimigos.deslocamento_do_lugar(i)
		var origem := antes[i if i < 3 else i + 1]
		var caminho := origem.distance_to(destino)
		assert_lte(origem.distance_to(_ponto_da_peca(i)), caminho * 0.25 + 0.0001, "peça %d andou no máximo um quarto" % i)
	desenho.atualizar(lista, 0.0, 0.2)
	for i in 7:
		assert_almost_eq(_ponto_da_peca(i), Vector2(0, -15) + DesenhoDeInimigos.deslocamento_do_lugar(i), Vector2.ONE * 0.0001)


func test_sair_do_caminho_nao_da_salto_de_lado_e_voltar_tambem_nao() -> void:
	# O id 4 anda na faixa mais afastada (2 × 2/6 = 0,67 u para o lado); fora do caminho não há faixa.
	var inimigo := _inimigo(4, 0, 10.0)
	desenho.atualizar(_lista([inimigo]), 0.0, 0.5)
	var no_caminho := _ponto_da_peca(0)
	inimigo.fora_da_rota = true
	inimigo.pos = Vector2(0, -15)
	desenho.atualizar(_lista([inimigo]), 0.0, 0.016)
	assert_lt(_ponto_da_peca(0).distance_to(no_caminho), 0.3, "ao sair")
	for _i in 30:
		desenho.atualizar(_lista([inimigo]), 0.0, 0.016)
	assert_almost_eq(_ponto_da_peca(0), Vector2(0, -15), Vector2.ONE * 0.0001, "assentou no ponto real")
	inimigo.fora_da_rota = false
	desenho.atualizar(_lista([inimigo]), 0.0, 0.016)
	assert_lt(_ponto_da_peca(0).distance_to(Vector2(0, -15)), 0.3, "ao voltar")
	for _i in 30:
		desenho.atualizar(_lista([inimigo]), 0.0, 0.016)
	assert_almost_eq(_ponto_da_peca(0), no_caminho, Vector2.ONE * 0.0001, "voltou à faixa")


func test_o_ponto_desenhado_e_o_ponto_da_peca() -> void:
	var lista := _atacantes(3)
	desenho.atualizar(lista, 0.0)
	for i in 3:
		assert_eq(desenho.ponto_desenhado(lista[i].id), desenho.posicao_da_instancia(INFANTARIA, i))
	assert_eq(desenho.ponto_desenhado(99), Vector3.INF, "desconhecido")


func test_o_ponto_desenhado_de_quem_saiu_da_lista_e_esquecido() -> void:
	var lista := _atacantes(3)
	desenho.atualizar(lista, 0.0)
	lista.remove_at(2)
	desenho.atualizar(lista, 0.0)
	assert_eq(desenho.ponto_desenhado(3), Vector3.INF)
	assert_ne(desenho.ponto_desenhado(2), Vector3.INF)


func test_sessenta_fora_do_caminho_nao_criam_no_nem_regravam_quando_assentados() -> void:
	var lista := _atacantes(60)
	desenho.atualizar(lista, 0.0, 1.0)
	var filhos := desenho.get_child_count()
	var gravadas := desenho.posicoes_gravadas()
	for _i in 10:
		desenho.atualizar(lista, 0.0, 0.016)
	assert_eq(desenho.get_child_count(), filhos, "nenhum nó novo por quadro")
	assert_eq(desenho.posicoes_gravadas(), gravadas, "assentados: nada regravado")


func _material_da_peca(indice: int) -> StandardMaterial3D:
	return (desenho.get_children().filter(func(no): return no is MeshInstance3D)[indice] as MeshInstance3D).material_override


func test_os_lugares_impares_do_grupo_sao_mais_escuros_para_as_pecas_nao_virarem_um_borrao() -> void:
	desenho.atualizar(_atacantes(4), 0.0)
	var normal := _material_da_peca(0)
	var escuro := _material_da_peca(1)
	assert_ne(normal, escuro)
	assert_eq(escuro.albedo_color, normal.albedo_color.darkened(DesenhoDeInimigos.ESCURECER_NO_GRUPO))
	assert_same(_material_da_peca(2), normal, "lugar par: a cor normal")
	assert_same(_material_da_peca(3), escuro, "lugar ímpar: a escura, a mesma de todos")


func test_quem_nao_esta_num_grupo_fica_na_cor_normal() -> void:
	var sozinho := _inimigo(1, 0, 10.0)
	desenho.atualizar(_lista([sozinho]), 0.0)
	assert_eq(_cor_da_peca(0), (DesenhoDeInimigos.CORES[INFANTARIA] as Color).lightened(DesenhoDeInimigos.CLAREAR_NIVEL_1))


# O contador de atacantes: a mesma contagem do espalhamento.

func test_grupos_de_atacantes_so_conta_de_3_para_cima_com_o_centro_no_ponto_do_primeiro() -> void:
	desenho.atualizar(_atacantes(2), 0.0)
	assert_eq(desenho.grupos_de_atacantes().size(), 0, "2 atacantes: sem grupo")
	desenho.atualizar(_atacantes(3), 0.0)
	var grupos := desenho.grupos_de_atacantes()
	assert_eq(grupos.size(), 1)
	assert_eq(grupos[0]["quantos"], 3)
	assert_almost_eq(grupos[0]["centro"] as Vector2, Vector2(0, -15), Vector2.ONE * 0.0001)


func test_um_que_morre_baixa_a_conta_no_quadro_seguinte_e_desfeito_o_grupo_ele_some() -> void:
	var lista := _atacantes(10)
	desenho.atualizar(lista, 0.0)
	assert_eq(desenho.grupos_de_atacantes()[0]["quantos"], 10)
	lista.remove_at(4)
	desenho.atualizar(lista, 0.0)
	assert_eq(desenho.grupos_de_atacantes()[0]["quantos"], 9)
	desenho.atualizar(_lista([lista[0]]), 0.0)
	assert_eq(desenho.grupos_de_atacantes().size(), 0)


func test_quem_anda_longe_do_grupo_nao_entra_na_conta_e_presas_diferentes_sao_grupos_diferentes() -> void:
	var lista := _atacantes(3, 7)
	lista[2].pos = Vector2(0, -25)
	desenho.atualizar(lista, 0.0)
	assert_eq(desenho.grupos_de_atacantes().size(), 0, "só 2 no grupo")
	var duas_presas := _atacantes(3, 7) + _atacantes(3, 9, Vector2(5, -15))
	for i in duas_presas.size():
		duas_presas[i].id = i + 1
	desenho.atualizar(duas_presas, 0.0)
	assert_eq(desenho.grupos_de_atacantes().size(), 2)
