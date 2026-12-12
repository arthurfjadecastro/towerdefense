extends "res://testes/apoio/base_de_tela.gd"

const Fabrica := preload("res://testes/apoio/fabrica.gd")
const ArteDeTeste := preload("res://testes/apoio/arte_de_teste.gd")
const E := AnimacaoDaUnidade.Estado

const INFANTARIA := FichaUnidade.Linha.INFANTARIA
const ARQUEIRO := FichaUnidade.Linha.ARQUEIRO
const CAVALARIA := FichaUnidade.Linha.CAVALARIA

var fase: FichaFase
var desenho: DesenhoDeInimigos
var folhas: FolhasDasUnidades


## Folhas feitas à mão (`arte_de_teste.gd`), não a arte do repositório. As peças são sprites com os
## pés no chão (y 0).
func before_each() -> void:
	fase = Fabrica.fase_de_teste()
	desenho = add_child_autofree(DesenhoDeInimigos.new())
	folhas = ArteDeTeste.folhas()
	desenho.folhas = folhas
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


## Conta as peças que o motor desenharia: filhos `Node3D` (sprite ou caixa) com `visible` ligado.
func _desenhadas(linha: FichaUnidade.Linha) -> int:
	return desenho.pecas_visiveis(linha)


func _total_desenhado() -> int:
	var total := 0
	for filho in desenho.get_children():
		if filho is Node3D and filho.visible:
			total += 1
	return total


func _sprite(linha: FichaUnidade.Linha, indice: int) -> Sprite3D:
	return desenho.peca_da_instancia(linha, indice) as Sprite3D


func _morte(id_do_inimigo: int) -> Array[Evento]:
	var evento := Evento.new()
	evento.tipo = Evento.Tipo.INIMIGO_MORREU
	evento.inimigo = id_do_inimigo
	return [evento] as Array[Evento]


func test_o_inimigo_nasce_virado_para_o_sul() -> void:
	var inimigo := _inimigo(1, 0, 5.0)
	inimigo.bloqueador = 9
	desenho.atualizar(_lista([inimigo]), 0.0, 0.0)
	desenho.atualizar(_lista([inimigo]), 0.0, 0.5)
	assert_eq(desenho.animacao_do_inimigo(1).direcao, DirecaoDaArte.SUL)


func test_sem_inimigos_nada_visivel() -> void:
	desenho.atualizar(_lista([]), 0.0, 0.0)
	assert_eq(_visiveis(), [0, 0, 0])


func test_conta_por_linha() -> void:
	desenho.atualizar(_lista([_inimigo(1, 0, 1.0), _inimigo(2, 0, 2.0), _inimigo(3, 1, 1.0, CAVALARIA)]), 0.0, 0.0)
	assert_eq(_visiveis(), [2, 0, 1])


func test_lista_vazia_de_novo_esconde_tudo() -> void:
	desenho.atualizar(_lista([_inimigo(1, 0, 1.0), _inimigo(2, 1, 1.0, ARQUEIRO)]), 0.0, 0.0)
	desenho.atualizar(_lista([]), 0.0, 0.0)
	assert_eq(_visiveis(), [0, 0, 0])
	assert_eq(_total_desenhado(), 0, "nenhuma peça sobrando visível")


func test_centenas_de_inimigos_e_depois_poucos() -> void:
	var muitos: Array = []
	for k in 150:
		muitos.append(_inimigo(k + 1, k % 3, 1.0))
	desenho.atualizar(_lista(muitos), 0.0, 0.0)
	assert_eq(desenho.instancias_visiveis(INFANTARIA), 150)
	assert_eq(_desenhadas(INFANTARIA), 150)
	desenho.atualizar(_lista(muitos.slice(0, 3)), 0.0, 0.0)
	assert_eq(desenho.instancias_visiveis(INFANTARIA), 3)
	assert_eq(_desenhadas(INFANTARIA), 3, "as 147 peças que sobraram ficam escondidas")
	assert_eq(_total_desenhado(), 3)
	desenho.atualizar(_lista(muitos), 0.0, 0.0)
	assert_eq(_desenhadas(INFANTARIA), 150)


func test_posicao_na_rota_com_a_base_no_chao() -> void:
	desenho.atualizar(_lista([_inimigo(2, 0, 5.0)]), 0.0, 0.0)
	var p := desenho.posicao_da_instancia(INFANTARIA, 0)
	assert_almost_eq(p, Vector3(0, 0, -20), Vector3.ONE * 0.0001)


## A cavalaria também pisa o chão, com a folha da cavalaria da Grécia.
func test_a_cavalaria_tambem_pisa_o_chao_com_a_folha_dela() -> void:
	desenho.atualizar(_lista([_inimigo(2, 0, 5.0, CAVALARIA)]), 0.0, 0.0)
	assert_almost_eq(desenho.posicao_da_instancia(CAVALARIA, 0).y, 0.0, 0.0001)
	assert_same(_sprite(CAVALARIA, 0).texture,
			folhas.arte(FolhasDasUnidades.LADO_DO_INIMIGO, CAVALARIA).texturas[0])


# Mudou no #207 (decisão #240, opção C): o avanço é multiplicado pela velocidade de marcha, antes a
# da ficha, depois a de marcha (aqui a da ficha: o inimigo não veio de um bloco).
func test_avanco_em_u_e_multiplicado_pela_velocidade_de_marcha() -> void:
	desenho.atualizar(_lista([_inimigo(2, 0, 5.0)]), 0.5, 0.0)
	assert_almost_eq(desenho.posicao_da_instancia(INFANTARIA, 0), Vector3(0, 0, -19.5), Vector3.ONE * 0.0001)
	desenho.atualizar(_lista([_inimigo(2, 0, 5.0, INFANTARIA, 2.0)]), 0.5, 0.0)
	assert_almost_eq(desenho.posicao_da_instancia(INFANTARIA, 0), Vector3(0, 0, -19.0), Vector3.ONE * 0.0001)


# #207 (decisão #240, opção C): o adiantamento entre dois passos usa a velocidade de marcha, a do
# bloco, não a da ficha. A cavalaria (1,5) de um bloco com infantaria marcha a 1,0 e é desenhada
# alinhada com a infantaria; se o desenho adiantasse a 1,5, ela iria à frente e voltaria a cada passo.
func test_a_cavalaria_de_bloco_misturado_e_adiantada_pela_velocidade_de_marcha() -> void:
	const DO_BLOCO := 1.0
	var infantaria := _inimigo(1, 0, 5.0, INFANTARIA, 1.0)
	var cavalaria := _inimigo(3, 0, 5.0, CAVALARIA, 1.5)
	infantaria.marchar_em_bloco(DO_BLOCO)
	cavalaria.marchar_em_bloco(DO_BLOCO)
	desenho.atualizar(_lista([infantaria, cavalaria]), 0.5, 0.0)
	var z_da_infantaria := desenho.posicao_da_instancia(INFANTARIA, 0).z
	var z_da_cavalaria := desenho.posicao_da_instancia(CAVALARIA, 0).z
	assert_almost_eq(z_da_infantaria, -19.5, 0.0001)
	assert_almost_eq(z_da_cavalaria, z_da_infantaria, 0.0001, "alinhadas ao longo da rota")


func test_deslocamento_lateral_na_perpendicular_e_dentro_da_rota() -> void:
	desenho.atualizar(_lista([_inimigo(4, 0, 5.0)]), 0.0, 0.0)
	var p := desenho.posicao_da_instancia(INFANTARIA, 0)
	assert_almost_eq(absf(p.x), fase.largura_da_rota / 3.0, 0.0001)
	assert_almost_eq(p.z, -20.0, 0.0001)
	for id in range(1, 11):
		desenho.atualizar(_lista([_inimigo(id, 0, 5.0)]), 0.0, 0.0)
		assert_lte(absf(desenho.posicao_da_instancia(INFANTARIA, 0).x), fase.largura_da_rota / 2.0)


func test_deslocamento_lateral_numa_rota_horizontal_vai_no_eixo_z() -> void:
	desenho.atualizar(_lista([_inimigo(4, 1, 5.0)]), 0.0, 0.0)
	var p := desenho.posicao_da_instancia(INFANTARIA, 0)
	assert_almost_eq(p.x, -20.0, 0.0001)
	assert_almost_eq(absf(p.z), fase.largura_da_rota / 3.0, 0.0001)


func test_no_portao_o_avanco_nao_passa_do_portao() -> void:
	# Mudou na N12 (#83): o inimigo cruza o círculo até o portão; antes parava em z = -5, no fim da rota.
	var mapa := Mapa.new(fase)
	desenho.atualizar(_lista([_inimigo(2, 0, mapa.comprimento_ate_o_portao(0))]), 3.0, 0.0)
	assert_almost_eq(desenho.posicao_da_instancia(INFANTARIA, 0).z, 0.0, 0.0001)


func test_inimigo_alem_do_fim_da_rota_e_desenhado_no_ponto_da_travessia() -> void:
	# s = 22 na rota 0: 2 u depois do fim (0,-5), em (0,-3). O id 2 fica na faixa do meio (x = 0).
	desenho.atualizar(_lista([_inimigo(2, 0, 22.0)]), 0.0, 0.0)
	assert_almost_eq(desenho.posicao_da_instancia(INFANTARIA, 0), Vector3(0, 0, -3.0), Vector3.ONE * 0.0001)


func test_o_avanco_que_cruza_o_fim_da_rota_continua_na_travessia() -> void:
	# Rota 0 termina em (0,-5), a 20 u. Em s = 19,9 com avanço de 0,3 u (velocidade 1): s = 20,2, 0,2 u
	# depois do fim, em (0,-4,8): nem preso no fim (z = -5) nem pulando para o portão (z = 0).
	desenho.atualizar(_lista([_inimigo(2, 0, 19.9)]), 0.3, 0.0)
	assert_almost_eq(desenho.posicao_da_instancia(INFANTARIA, 0), Vector3(0, 0, -4.8), Vector3.ONE * 0.0001)


func test_a_travessia_tambem_avanca_entre_dois_passos_e_desloca_na_perpendicular() -> void:
	# Rota 2 em s = 32 (3 u dentro do círculo, em (3,0)), andando para -x; avanço de 0,5 u a
	# velocidade 1 leva a (2,5;0). O id 4 (faixa 4 − 2 = 2) desloca 2 × 2 / 6 u no eixo z.
	desenho.atualizar(_lista([_inimigo(4, 2, 32.0)]), 0.5, 0.0)
	var p := desenho.posicao_da_instancia(INFANTARIA, 0)
	assert_almost_eq(p.x, 2.5, 0.0001)
	assert_almost_eq(absf(p.z), fase.largura_da_rota / 3.0, 0.0001)


func test_ordem_das_instancias_segue_a_ordem_da_lista() -> void:
	desenho.atualizar(_lista([_inimigo(2, 0, 5.0), _inimigo(2, 0, 8.0)]), 0.0, 0.0)
	assert_almost_eq(desenho.posicao_da_instancia(INFANTARIA, 0).z, -20.0, 0.0001)
	assert_almost_eq(desenho.posicao_da_instancia(INFANTARIA, 1).z, -17.0, 0.0001)


func _cor_da_peca(indice: int, linha := INFANTARIA) -> Color:
	return _sprite(linha, indice).modulate


## A tinta do sprite pelo nível: o nível 1 é a arte, o 2 mais escuro, o 3 mais ainda.
func test_tinta_da_infantaria_por_nivel() -> void:
	desenho.atualizar(_lista([_inimigo(1, 0, 1.0, INFANTARIA, 1.0, 1), _inimigo(2, 0, 2.0, INFANTARIA, 1.0, 2),
			_inimigo(3, 0, 3.0, INFANTARIA, 1.0, 3)]), 0.0, 0.0)
	assert_eq(_cor_da_peca(0), Color.WHITE)
	assert_eq(_cor_da_peca(1), Color.WHITE.darkened(0.25))
	assert_eq(_cor_da_peca(2), Color.WHITE.darkened(0.25).darkened(0.3))


## Cada linha usa a folha da Grécia dela.
func test_arqueiro_e_cavalaria_usam_as_folhas_da_grecia_deles() -> void:
	desenho.atualizar(_lista([_inimigo(1, 0, 1.0, ARQUEIRO, 1.0, 2), _inimigo(2, 0, 2.0, CAVALARIA, 1.0, 2)]), 0.0, 0.0)
	assert_same(_sprite(ARQUEIRO, 0).texture, folhas.arte(FolhasDasUnidades.LADO_DO_INIMIGO, ARQUEIRO).texturas[0])
	assert_same(_sprite(CAVALARIA, 0).texture, folhas.arte(FolhasDasUnidades.LADO_DO_INIMIGO, CAVALARIA).texturas[0])
	assert_not_same(_sprite(ARQUEIRO, 0).texture, _sprite(CAVALARIA, 0).texture)


## Peças da mesma linha dividem a folha; o nível muda só a tinta.
func test_pecas_da_mesma_linha_dividem_a_folha() -> void:
	desenho.atualizar(_lista([_inimigo(1, 0, 1.0), _inimigo(2, 0, 2.0), _inimigo(3, 0, 3.0, INFANTARIA, 1.0, 3)]), 0.0, 0.0)
	assert_same(_sprite(INFANTARIA, 0).texture, _sprite(INFANTARIA, 1).texture)
	assert_same(_sprite(INFANTARIA, 0).texture, _sprite(INFANTARIA, 2).texture)
	assert_ne(_cor_da_peca(0), _cor_da_peca(2))


func test_montar_de_novo_nao_deixa_pecas_velhas() -> void:
	desenho.atualizar(_lista([_inimigo(1, 0, 1.0), _inimigo(2, 0, 2.0)]), 0.0, 0.0)
	desenho.montar(Mapa.new(fase), fase.largura_da_rota)
	await wait_process_frames(1)
	assert_eq(_total_desenhado(), 0, "nenhuma peça velha visível")
	assert_eq(desenho.get_child_count(), 0)
	desenho.atualizar(_lista([_inimigo(1, 0, 1.0)]), 0.0, 0.0)
	assert_eq(_total_desenhado(), 1)


## A folha, a tinta e a região do sprite visível só mudam quando precisam.
func test_peca_ja_visivel_nao_tem_folha_nem_regiao_regravadas() -> void:
	# O inimigo de id 1 troca de quadro em 0,038 s + 0,1 s × k (`AnimacaoDaUnidade.FRACAO_POR_ID`).
	desenho.atualizar(_lista([_inimigo(1, 0, 1.0)]), 0.0, 0.04, 0.2)
	var peca := _sprite(INFANTARIA, 0)
	var textura := peca.texture
	var regioes := desenho.regioes_gravadas()
	desenho.atualizar(_lista([_inimigo(1, 0, 1.0)]), 0.0, 0.09, 0.2)
	assert_same(peca.texture, textura)
	assert_eq(desenho.regioes_gravadas(), regioes, "mesmo quadro da animação")
	assert_true(peca.visible)


func test_inimigo_bloqueado_nao_e_adiantado_e_o_livre_e() -> void:
	var bloqueado := _inimigo(1, 0, 10.0, INFANTARIA, 2.0)
	bloqueado.bloqueador = 7
	var livre := _inimigo(2, 0, 10.0, INFANTARIA, 2.0)
	desenho.atualizar(_lista([bloqueado, livre]), 0.5, 0.0)
	var rota := Mapa.new(fase).rotas[0]
	assert_almost_eq(desenho.posicao_da_instancia(INFANTARIA, 0).z, rota.ponto_em(10.0).y, 0.001)
	assert_almost_eq(desenho.posicao_da_instancia(INFANTARIA, 1).z, rota.ponto_em(11.0).y, 0.001)


func test_inimigo_fora_da_rota_e_desenhado_na_posicao_real_sem_faixa_nem_avanco() -> void:
	# Decisão #64: fora do caminho a tela chega ao ponto dele por `Mapa.ponto_do`, que é a posição
	# real; nem o deslocamento da faixa (id 2: faixa do meio, 0) nem o avanço entre passos valem.
	var fora := _inimigo(3, 0, 10.0)
	fora.fora_da_rota = true
	fora.pos = Vector2(2.5, -14)
	desenho.atualizar(_lista([fora]), 0.5, 0.0)
	assert_almost_eq(desenho.posicao_da_instancia(INFANTARIA, 0), Vector3(2.5, 0, -14), Vector3.ONE * 0.0001)


func test_quadro_parado_nao_grava_posicao_e_quem_andou_grava_uma_vez() -> void:
	var parado := _inimigo(1, 0, 10.0)
	var andando := _inimigo(2, 1, 12.0)
	var lista := _lista([parado, andando])
	desenho.atualizar(lista, 0.0, 0.0)
	var antes := desenho.posicoes_gravadas()
	for _i in 10:
		desenho.atualizar(lista, 0.0, 0.0)
	assert_eq(desenho.posicoes_gravadas(), antes, "nada mexeu: nenhuma posição gravada")
	andando.s = 13.0
	desenho.atualizar(lista, 0.0, 0.0)
	assert_eq(desenho.posicoes_gravadas(), antes + 1, "só a peça que andou")


## O nível escolhe a tinta; nível fora de 1 a 3 fica no mais perto.
func test_nivel_define_a_tinta_e_fora_de_1_a_3_vale_o_mais_perto() -> void:
	var lista := _lista([_inimigo(1, 0, 10.0, INFANTARIA, 1.0, 0), _inimigo(2, 0, 11.0, INFANTARIA, 1.0, 1),
			_inimigo(3, 0, 12.0, INFANTARIA, 1.0, 2), _inimigo(4, 0, 13.0, INFANTARIA, 1.0, 3),
			_inimigo(5, 0, 14.0, INFANTARIA, 1.0, 5)])
	desenho.atualizar(lista, 0.0, 0.0)
	var cores: Array[Color] = []
	for i in 5:
		cores.append(_cor_da_peca(i))
	assert_eq(cores[0], Color.WHITE, "nível 0")
	assert_eq(cores[1], cores[0], "nível 1")
	assert_eq(cores[2], Color.WHITE.darkened(DesenhoDeInimigos.CLAREAR_NIVEL_1), "nível 2")
	assert_eq(cores[3], cores[2].darkened(DesenhoDeInimigos.ESCURECER_NIVEL_3), "nível 3")
	assert_eq(cores[4], cores[3], "nível acima de 3")


## Sem a folha da linha, a caixa de antes, com a cor da tabela por nível.
func test_sem_a_folha_da_linha_o_inimigo_e_a_caixa_de_antes() -> void:
	desenho.folhas = FolhasDasUnidades.vazias()
	desenho.montar(Mapa.new(fase), fase.largura_da_rota)
	var base: Color = DesenhoDeInimigos.CORES[INFANTARIA]
	desenho.atualizar(_lista([_inimigo(1, 0, 10.0, INFANTARIA, 1.0, 1), _inimigo(2, 0, 11.0, INFANTARIA, 1.0, 3)]), 0.0, 0.0)
	var caixa := desenho.peca_da_instancia(INFANTARIA, 0) as MeshInstance3D
	assert_not_null(caixa)
	assert_almost_eq(desenho.posicao_da_instancia(INFANTARIA, 0).y, 0.6, 0.0001)
	assert_eq((caixa.material_override as StandardMaterial3D).albedo_color, base.lightened(DesenhoDeInimigos.CLAREAR_NIVEL_1))
	var outra := desenho.peca_da_instancia(INFANTARIA, 1) as MeshInstance3D
	assert_eq((outra.material_override as StandardMaterial3D).albedo_color, base.darkened(DesenhoDeInimigos.ESCURECER_NIVEL_3))


func test_o_inimigo_anda_de_frente_para_a_camera_e_golpeia_virado_para_a_unidade() -> void:
	var inimigo := _inimigo(1, 0, 5.0)
	desenho.atualizar(_lista([inimigo]), 0.0, 0.0, 0.2)
	inimigo.s = 5.1
	desenho.atualizar(_lista([inimigo]), 0.0, 0.05, 0.2)
	var animacao := desenho.animacao_do_inimigo(1)
	assert_eq(animacao.estado, E.ANDAR)
	assert_eq(animacao.direcao, DirecaoDaArte.SUL, "a rota 0 desce a tela")
	var partida := Partida.new(fase)
	var tropa := Fabrica.tropa_parada(partida, Fabrica.duas_infantarias(), Posicao.na_rota(0, 10.0))
	tropa.unidades[0].pos = Vector2(-3, -19.9)
	var tropas := add_child_autofree(DesenhoDeTropas.new()) as DesenhoDeTropas
	tropas.folhas = folhas
	tropas.atualizar(partida.tropas.em_campo, 0.0)
	desenho.desenho_de_tropas = tropas
	inimigo.bloqueador = tropa.unidades[0].id
	inimigo.espera = 20
	desenho.atualizar(_lista([inimigo]), 0.0, 0.1, 0.2)
	assert_eq(animacao.estado, E.ATACAR)
	assert_eq(animacao.direcao, DirecaoDaArte.OESTE)
	assert_eq(_sprite(INFANTARIA, 0).region_rect,
			folhas.arte(FolhasDasUnidades.LADO_DO_INIMIGO, INFANTARIA).regiao(E.ATACAR, DirecaoDaArte.OESTE, 0))


## O avanço do golpe é só do sprite: o ponto desenhado (barras, flechas, avisos) não anda com ele.
func test_o_golpe_avanca_so_o_sprite() -> void:
	var inimigo := _inimigo(1, 0, 5.0)
	inimigo.bloqueador = 9
	desenho.atualizar(_lista([inimigo]), 0.0, 0.0)
	var ponto := desenho.ponto_desenhado(1)
	inimigo.espera = 20
	desenho.atualizar(_lista([inimigo]), 0.0, 0.05)
	desenho.atualizar(_lista([inimigo]), 0.0, 0.2)
	var avanco := desenho.animacao_do_inimigo(1).avanco_do_golpe(0.2)
	assert_gt(avanco.length(), 0.2)
	assert_almost_eq(desenho.posicao_da_instancia(INFANTARIA, 0), ponto + Vector3(avanco.x, 0, avanco.y),
			Vector3.ONE * 0.0001)
	assert_eq(desenho.ponto_desenhado(1), ponto)


## O arqueiro inimigo que atira não tem bloqueador nem presa, e a `mira` dele nasce e se apaga dentro
## do passo: a tela vira o arqueiro pela flecha que ele lançou (a flecha guarda o atirador). Pelo
## núcleo de verdade: um arqueiro grego parado a nordeste de uma tropa parada, ao alcance.
func test_o_arqueiro_inimigo_vira_para_onde_atirou() -> void:
	var partida := Partida.new(fase)
	desenho.montar(partida.mapa, fase.largura_da_rota)
	var tropa := Fabrica.tropa_parada(partida, Fabrica.duas_infantarias(), Posicao.na_rota(0, 10.0))
	var ficha := Fabrica.inimigo(0.0)
	ficha.linha = ARQUEIRO
	ficha.a_distancia = true
	ficha.bloqueio = 0
	ficha.raio = 7.0
	ficha.velocidade_do_projetil = 20.0
	var arqueiro := partida.criar_inimigo(ficha, 0)
	arqueiro.fora_da_rota = true
	arqueiro.pos = tropa.unidades[0].pos + Vector2(4, -4)
	desenho.atualizar(partida.inimigos, 0.0, 0.0)
	var animacao := desenho.animacao_do_inimigo(arqueiro.id)
	for _i in 40:
		partida.avancar_passo()
		desenho.receber_eventos(partida.recolher_eventos())
		desenho.receber_flechas(partida.projeteis.em_voo)
		desenho.atualizar(partida.inimigos, 0.0, AnimacaoDaUnidade.tempo_de_jogo(partida.relogio))
		if animacao.estado == E.ATACAR:
			break
	assert_eq(animacao.estado, E.ATACAR, "o arqueiro atirou")
	assert_eq(arqueiro.bloqueador, 0)
	assert_eq(arqueiro.presa, 0)
	var flechas := partida.projeteis.em_voo.filter(func(p: Projetil) -> bool: return p.atirador == arqueiro.id)
	assert_eq(flechas.size(), 1)
	var alvo: Unidade = tropa.unidades[0] if flechas[0].alvo == tropa.unidades[0].id else tropa.unidades[1]
	var esperada := DirecaoDaArte.de(alvo.pos - arqueiro.pos, -1)
	assert_ne(esperada, DirecaoDaArte.SUL, "o teste não vale se o alvo está para onde ele já olhava")
	assert_eq(animacao.direcao, esperada)


## A partida de `fase` rodada como a tela roda (`TelaPartida._process`), `quadros` quadros de 1/60 s:
## o núcleo avança pelo relógio e o desenho é atualizado com a fração do passo. Devolve, por quadro, o
## estado da animação e o ponto desenhado do inimigo `id`, e o `s` dele.
func _rodar_como_a_tela(partida: Partida, id: int, quadros: int) -> Array[Dictionary]:
	var vistos: Array[Dictionary] = []
	var inimigo: Inimigo = partida.inimigos.filter(func(i: Inimigo) -> bool: return i.id == id)[0]
	for _q in quadros:
		partida.avancar(1.0 / 60.0)
		desenho.receber_eventos(partida.recolher_eventos())
		desenho.receber_flechas(partida.projeteis.em_voo)
		desenho.atualizar(partida.inimigos,
				partida.relogio.fracao_do_passo() * Relogio.DURACAO_DO_PASSO * fase.velocidade_base,
				AnimacaoDaUnidade.tempo_de_jogo(partida.relogio), 1.0 / 60.0)
		var animacao := desenho.animacao_do_inimigo(id)
		vistos.append({"estado": animacao.estado, "ponto": desenho.ponto_desenhado(id), "s": inimigo.s,
				"bloqueador": inimigo.bloqueador})
	return vistos


## O arqueiro grego na rota com uma unidade ao alcance não anda (GDD §11.4): a mira dele segura o `s`.
## Mas a mira some no disparo, e a tela, sem vê-la, o adiantava pela fração do passo: o desenho ia
## para a frente e voltava a cada passo (0,02 u por quadro, medido a 60 quadros por segundo) e a
## animação o via andando, com as pernas correndo no lugar entre um tiro e outro. Pelo núcleo de
## verdade, a 60 quadros por segundo, como a tela: ele anda pela rota até ter a tropa ao alcance e
## para. No passo em que para, a tela ainda não sabe (o desenho pode ir um passo adiante e voltar uma
## vez, e a animação fica em `andar` por `TEMPO_PARA_PARAR`); depois disso, nada anda.
func test_o_arqueiro_inimigo_parado_atirando_na_rota_nao_treme_nem_anda() -> void:
	var partida := Partida.new(fase)
	desenho.montar(partida.mapa, fase.largura_da_rota)
	# Mudou em 12/12/2026, pedido do John (#264; contra-ataque #237): infantaria atingida agora vai até
	# ele; antes duas infantarias, depois dois arqueiros (raio 3, ele fica fora: não contra-atacam).
	Fabrica.tropa_parada(partida, Fabrica.lista([Fabrica.arqueiro(), Fabrica.arqueiro()]), Posicao.na_rota(0, 10.0))
	var ficha := Fabrica.inimigo(1.0)
	ficha.linha = ARQUEIRO
	ficha.a_distancia = true
	ficha.bloqueio = 0
	ficha.raio = 7.0
	ficha.velocidade_do_projetil = 20.0
	var arqueiro := partida.criar_inimigo(ficha, 0)
	desenho.atualizar(partida.inimigos, 0.0, 0.0)
	var vistos := _rodar_como_a_tela(partida, arqueiro.id, 420)
	var parou := vistos.size() - 1
	while parou > 0 and vistos[parou - 1]["s"] == vistos[-1]["s"]:
		parou -= 1
	assert_gt(vistos[-1]["s"], 0.0, "andou pela rota antes de parar")
	assert_lt(parou, 240, "o teste só vale se ele ficou parado no núcleo por 3 s ou mais")
	assert_eq(vistos[-1]["bloqueador"], 0, "livre na rota, sem bloqueador")
	# Um passo são 3 quadros; um passo mais `TEMPO_PARA_PARAR` cabem em 12.
	var depois := vistos.slice(parou + 12)
	var estados := depois.map(func(v: Dictionary) -> int: return v["estado"])
	assert_has(estados, E.ATACAR, "ele atirou")
	assert_does_not_have(estados, E.ANDAR, "parado no núcleo, não fica em `andar`")
	assert_has(estados.slice(estados.rfind(E.ATACAR) + 1), E.PARADO, "entre um tiro e outro, `parado`")
	var pontos := vistos.slice(parou + 3).map(func(v: Dictionary) -> Vector3: return v["ponto"])
	for i in range(1, pontos.size()):
		assert_eq(pontos[i], pontos[0], "o desenho não vai e volta (quadro %d depois de parar)" % i)
		if pontos[i] != pontos[0]:
			break


## E quem anda de verdade, mesmo devagar, continua adiantado entre dois passos e em `andar`, virado
## para onde vai.
func test_quem_anda_devagar_na_rota_continua_adiantado_e_andando() -> void:
	var partida := Partida.new(fase)
	desenho.montar(partida.mapa, fase.largura_da_rota)
	var lento := partida.criar_inimigo(Fabrica.inimigo(0.25), 0)
	lento.s = 2.0
	desenho.atualizar(partida.inimigos, 0.0, 0.0)
	var vistos := _rodar_como_a_tela(partida, lento.id, 60)
	assert_gt(lento.s, 2.0, "andou no núcleo")
	for i in range(1, vistos.size()):
		var antes: Vector3 = vistos[i - 1]["ponto"]
		var agora: Vector3 = vistos[i]["ponto"]
		assert_gt(agora.z, antes.z, "a rota 0 desce a tela: o desenho só vai para a frente (quadro %d)" % i)
		assert_eq(vistos[i]["estado"], E.ANDAR, "em `andar` (quadro %d)" % i)
		if agora.z <= antes.z or vistos[i]["estado"] != E.ANDAR:
			break
	assert_eq(desenho.animacao_do_inimigo(lento.id).direcao, DirecaoDaArte.SUL)


## Uma flecha do arqueiro inimigo `atirador`, saindo de `de` para `para`.
func _flecha(id: int, atirador: int, de: Vector2, para: Vector2) -> Array[Projetil]:
	var flecha := Projetil.new()
	flecha.id = id
	flecha.lado_do_alvo = FichaUnidade.Lado.JOGADOR
	flecha.atirador = atirador
	flecha.fonte = Fonte.Tipo.ARQUEIRO
	flecha.pos = de
	flecha.ponto_do_alvo = para
	return [flecha] as Array[Projetil]


## Um arqueiro grego parado, sem alvo que a tela leia, que golpeia em `agora` 0,05.
func _arqueiro_que_golpeia() -> Inimigo:
	var arqueiro := _inimigo(1, 0, 5.0, ARQUEIRO)
	arqueiro.ficha.a_distancia = true
	desenho.atualizar(_lista([arqueiro]), 0.0, 0.0)
	arqueiro.espera = 20
	return arqueiro


## As flechas da partida anterior não escondem as da nova, cujos ids recomeçam do 1.
func test_montar_de_novo_esquece_as_flechas_da_partida_anterior() -> void:
	desenho.receber_flechas(_flecha(50, 7, Vector2.ZERO, Vector2(0, -10)))
	desenho.montar(Mapa.new(fase), fase.largura_da_rota)
	var arqueiro := _arqueiro_que_golpeia()
	var ponto := desenho.ponto_desenhado(1)
	var de := Vector2(ponto.x, ponto.z)
	desenho.receber_flechas(_flecha(1, arqueiro.id, de, de + Vector2(10, 0)))
	desenho.atualizar(_lista([arqueiro]), 0.0, 0.05)
	assert_eq(desenho.animacao_do_inimigo(1).estado, E.ATACAR)
	assert_eq(desenho.animacao_do_inimigo(1).direcao, DirecaoDaArte.LESTE)


## No mesmo quadro chega uma flecha antiga do arqueiro (o evento diz quem ela atingiu) e sai uma nova
## dele para outro lado: ele vira para onde atirou agora.
func test_flecha_nova_do_arqueiro_vale_mais_que_a_antiga_que_chegou() -> void:
	var partida := Partida.new(fase)
	var tropa := Fabrica.tropa_parada(partida, Fabrica.duas_infantarias(), Posicao.na_rota(0, 10.0))
	var arqueiro := _arqueiro_que_golpeia()
	var ponto := desenho.ponto_desenhado(1)
	var de := Vector2(ponto.x, ponto.z)
	var atingida := tropa.unidades[0]
	atingida.pos = de + Vector2(-6, 0)
	var tropas := add_child_autofree(DesenhoDeTropas.new()) as DesenhoDeTropas
	tropas.folhas = folhas
	tropas.atualizar(partida.tropas.em_campo, 0.0)
	desenho.desenho_de_tropas = tropas
	var chegou := Evento.new()
	chegou.tipo = Evento.Tipo.UNIDADE_ATINGIDA_DE_LONGE
	chegou.inimigo = arqueiro.id
	chegou.valor = atingida.id
	desenho.receber_eventos([chegou] as Array[Evento])
	desenho.receber_flechas(_flecha(2, arqueiro.id, de, de + Vector2(10, 0)))
	desenho.atualizar(_lista([arqueiro]), 0.0, 0.05)
	assert_eq(desenho.animacao_do_inimigo(1).estado, E.ATACAR)
	assert_eq(desenho.animacao_do_inimigo(1).direcao, DirecaoDaArte.LESTE, "a flecha nova, não a que chegou (oeste)")


func test_quem_morre_vira_corpo_na_tinta_dele_e_quem_chega_ao_castelo_some_na_hora() -> void:
	var morre := _inimigo(1, 0, 5.0, INFANTARIA, 1.0, 3)
	var chega := _inimigo(2, 1, 5.0)
	desenho.atualizar(_lista([morre, chega]), 0.0, 0.0, 0.2)
	var ponto := desenho.ponto_desenhado(1)
	desenho.receber_eventos(_morte(1))
	desenho.atualizar(_lista([]), 0.0, 0.1, 0.2)
	assert_eq(_total_desenhado(), 1, "só o corpo")
	assert_eq(desenho.corpos_visiveis(), 1)
	assert_eq(desenho.corpo(0).position, ponto)
	assert_eq(desenho.corpo(0).modulate, DesenhoDeInimigos.modulado_de(3, false))
	desenho.atualizar(_lista([]), 0.0, 0.1 + AnimacaoDaUnidade.TEMPO_DO_CORPO, 0.2)
	assert_eq(_total_desenhado(), 0)


func test_montar_de_novo_esquece_os_corpos() -> void:
	desenho.atualizar(_lista([_inimigo(1, 0, 5.0)]), 0.0, 0.0, 0.2)
	desenho.receber_eventos(_morte(1))
	desenho.atualizar(_lista([]), 0.0, 0.1, 0.2)
	desenho.montar(Mapa.new(fase), fase.largura_da_rota)
	desenho.atualizar(_lista([]), 0.0, 0.2, 0.2)
	await wait_process_frames(1)
	assert_eq(desenho.corpos_visiveis(), 0)
	assert_eq(desenho.get_child_count(), 0)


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
	desenho.atualizar(_atacantes(8), 0.0, 0.0)
	for i in 8:
		assert_lte(_ponto_da_peca(i).distance_to(real), 1.8001, "peça %d perto do ponto real" % i)
		for j in range(i + 1, 8):
			assert_gte(_ponto_da_peca(i).distance_to(_ponto_da_peca(j)), 0.5, "peças %d e %d separadas" % [i, j])


func test_o_lugar_de_cada_um_e_o_da_ordem_dos_ids() -> void:
	var real := Vector2(0, -15)
	desenho.atualizar(_atacantes(8), 0.0, 0.0)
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
	desenho.atualizar(lista, 0.0, 0.0)
	assert_almost_eq(_ponto_da_peca(2), Vector2(0, -15), Vector2.ONE * 0.0001, "primeiro da presa 9")


func test_quem_ainda_anda_ate_a_presa_longe_do_grupo_fica_no_ponto_real() -> void:
	var lista := _atacantes(2, 7)
	lista[1].pos = Vector2(0, -22)
	desenho.atualizar(lista, 0.0, 0.0)
	assert_almost_eq(_ponto_da_peca(1), Vector2(0, -22), Vector2.ONE * 0.0001)


func test_o_bloqueado_fora_do_caminho_tambem_conta_como_atacando_o_bloqueador() -> void:
	var lista := _atacantes(2, 0)
	lista[0].bloqueador = 7
	lista[1].bloqueador = 7
	desenho.atualizar(lista, 0.0, 0.0)
	assert_gt(_ponto_da_peca(1).distance_to(_ponto_da_peca(0)), 0.5)


func test_tirando_um_do_meio_os_outros_vao_para_os_lugares_novos_sem_teleporte() -> void:
	var lista := _atacantes(8)
	desenho.atualizar(lista, 0.0, 0.0)
	var antes: Array[Vector2] = []
	for i in 8:
		antes.append(_ponto_da_peca(i))
	lista.remove_at(3)
	desenho.atualizar(lista, 0.0, 0.0, 0.05)
	for i in 7:
		var destino := Vector2(0, -15) + DesenhoDeInimigos.deslocamento_do_lugar(i)
		var origem := antes[i if i < 3 else i + 1]
		var caminho := origem.distance_to(destino)
		assert_lte(origem.distance_to(_ponto_da_peca(i)), caminho * 0.25 + 0.0001, "peça %d andou no máximo um quarto" % i)
	desenho.atualizar(lista, 0.0, 0.0, 0.2)
	for i in 7:
		assert_almost_eq(_ponto_da_peca(i), Vector2(0, -15) + DesenhoDeInimigos.deslocamento_do_lugar(i), Vector2.ONE * 0.0001)


func test_sair_do_caminho_nao_da_salto_de_lado_e_voltar_tambem_nao() -> void:
	# O id 4 anda na faixa mais afastada (2 × 2/6 = 0,67 u para o lado); fora do caminho não há faixa.
	var inimigo := _inimigo(4, 0, 10.0)
	desenho.atualizar(_lista([inimigo]), 0.0, 0.0, 0.5)
	var no_caminho := _ponto_da_peca(0)
	inimigo.fora_da_rota = true
	inimigo.pos = Vector2(0, -15)
	desenho.atualizar(_lista([inimigo]), 0.0, 0.0, 0.016)
	assert_lt(_ponto_da_peca(0).distance_to(no_caminho), 0.3, "ao sair")
	for _i in 30:
		desenho.atualizar(_lista([inimigo]), 0.0, 0.0, 0.016)
	assert_almost_eq(_ponto_da_peca(0), Vector2(0, -15), Vector2.ONE * 0.0001, "assentou no ponto real")
	inimigo.fora_da_rota = false
	desenho.atualizar(_lista([inimigo]), 0.0, 0.0, 0.016)
	assert_lt(_ponto_da_peca(0).distance_to(Vector2(0, -15)), 0.3, "ao voltar")
	for _i in 30:
		desenho.atualizar(_lista([inimigo]), 0.0, 0.0, 0.016)
	assert_almost_eq(_ponto_da_peca(0), no_caminho, Vector2.ONE * 0.0001, "voltou à faixa")


func test_o_ponto_desenhado_e_o_ponto_da_peca() -> void:
	var lista := _atacantes(3)
	desenho.atualizar(lista, 0.0, 0.0)
	for i in 3:
		assert_eq(desenho.ponto_desenhado(lista[i].id), desenho.posicao_da_instancia(INFANTARIA, i))
	assert_eq(desenho.ponto_desenhado(99), Vector3.INF, "desconhecido")


func test_o_ponto_desenhado_de_quem_saiu_da_lista_e_esquecido() -> void:
	var lista := _atacantes(3)
	desenho.atualizar(lista, 0.0, 0.0)
	lista.remove_at(2)
	desenho.atualizar(lista, 0.0, 0.0)
	assert_eq(desenho.ponto_desenhado(3), Vector3.INF)
	assert_ne(desenho.ponto_desenhado(2), Vector3.INF)


func test_sessenta_fora_do_caminho_nao_criam_no_nem_regravam_quando_assentados() -> void:
	var lista := _atacantes(60)
	desenho.atualizar(lista, 0.0, 0.0, 1.0)
	var filhos := desenho.get_child_count()
	var gravadas := desenho.posicoes_gravadas()
	for _i in 10:
		desenho.atualizar(lista, 0.0, 0.0, 0.016)
	assert_eq(desenho.get_child_count(), filhos, "nenhum nó novo por quadro")
	assert_eq(desenho.posicoes_gravadas(), gravadas, "assentados: nada regravado")


## Nos lugares ímpares do grupo, a tinta do sprite fica mais escura.
func test_os_lugares_impares_do_grupo_sao_mais_escuros_para_as_pecas_nao_virarem_um_borrao() -> void:
	desenho.atualizar(_atacantes(4), 0.0, 0.0)
	var normal := _cor_da_peca(0)
	var escuro := _cor_da_peca(1)
	assert_ne(normal, escuro)
	assert_eq(escuro, normal.darkened(DesenhoDeInimigos.ESCURECER_NO_GRUPO))
	assert_eq(_cor_da_peca(2), normal, "lugar par: a cor normal")
	assert_eq(_cor_da_peca(3), escuro, "lugar ímpar: a escura, a mesma de todos")


func test_quem_nao_esta_num_grupo_fica_na_cor_normal() -> void:
	var sozinho := _inimigo(1, 0, 10.0)
	desenho.atualizar(_lista([sozinho]), 0.0, 0.0)
	assert_eq(_cor_da_peca(0), DesenhoDeInimigos.modulado_de(1, false))


# O contador de atacantes: a mesma contagem do espalhamento.

func test_grupos_de_atacantes_so_conta_de_3_para_cima_com_o_centro_no_ponto_do_primeiro() -> void:
	desenho.atualizar(_atacantes(2), 0.0, 0.0)
	assert_eq(desenho.grupos_de_atacantes().size(), 0, "2 atacantes: sem grupo")
	desenho.atualizar(_atacantes(3), 0.0, 0.0)
	var grupos := desenho.grupos_de_atacantes()
	assert_eq(grupos.size(), 1)
	assert_eq(grupos[0]["quantos"], 3)
	assert_almost_eq(grupos[0]["centro"] as Vector2, Vector2(0, -15), Vector2.ONE * 0.0001)


func test_um_que_morre_baixa_a_conta_no_quadro_seguinte_e_desfeito_o_grupo_ele_some() -> void:
	var lista := _atacantes(10)
	desenho.atualizar(lista, 0.0, 0.0)
	assert_eq(desenho.grupos_de_atacantes()[0]["quantos"], 10)
	lista.remove_at(4)
	desenho.atualizar(lista, 0.0, 0.0)
	assert_eq(desenho.grupos_de_atacantes()[0]["quantos"], 9)
	desenho.atualizar(_lista([lista[0]]), 0.0, 0.0)
	assert_eq(desenho.grupos_de_atacantes().size(), 0)


func test_quem_anda_longe_do_grupo_nao_entra_na_conta_e_presas_diferentes_sao_grupos_diferentes() -> void:
	var lista := _atacantes(3, 7)
	lista[2].pos = Vector2(0, -25)
	desenho.atualizar(lista, 0.0, 0.0)
	assert_eq(desenho.grupos_de_atacantes().size(), 0, "só 2 no grupo")
	var duas_presas := _atacantes(3, 7) + _atacantes(3, 9, Vector2(5, -15))
	for i in duas_presas.size():
		duas_presas[i].id = i + 1
	desenho.atualizar(duas_presas, 0.0, 0.0)
	assert_eq(desenho.grupos_de_atacantes().size(), 2)
