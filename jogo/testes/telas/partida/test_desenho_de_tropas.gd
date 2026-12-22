extends GutTest
## O desenho das tropas do jogador. Com arte (#197) cada unidade é um sprite da folha da linha dela
## (lado de Troia), com os pés no ponto dela no chão; sem a folha da linha, a caixa de antes. Os
## testes usam folhas feitas à mão (`arte_de_teste.gd`), não a arte do repositório.

const Fabrica := preload("res://testes/apoio/fabrica.gd")
const ArteDeTeste := preload("res://testes/apoio/arte_de_teste.gd")
const E := AnimacaoDaUnidade.Estado

var fase: FichaFase
var partida: Partida
var desenho: DesenhoDeTropas
var folhas: FolhasDasUnidades


func before_each() -> void:
	fase = Fabrica.fase_de_teste()
	partida = Partida.new(fase)
	desenho = add_child_autofree(DesenhoDeTropas.new())
	folhas = ArteDeTeste.folhas()
	desenho.folhas = folhas


func _tropa(fichas: Array[FichaUnidade]) -> Tropa:
	return Fabrica.tropa_parada(partida, fichas, Posicao.na_rota(0, 10.0))


func _sprites() -> Array[Sprite3D]:
	var pecas: Array[Sprite3D] = []
	for filho in desenho.get_children():
		if filho is Sprite3D:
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


func _arte(linha: FichaUnidade.Linha) -> ArteDaUnidade:
	return folhas.arte(FolhasDasUnidades.LADO_DO_JOGADOR, linha)


func _textura(linha: FichaUnidade.Linha) -> Texture2D:
	return _arte(linha).texturas[0]


func _morte(id_da_unidade: int) -> Array[Evento]:
	var evento := Evento.new()
	evento.tipo = Evento.Tipo.UNIDADE_MORREU
	evento.valor = id_da_unidade
	return [evento] as Array[Evento]


## Parada, a unidade olha para o norte, para o mar, de onde vem o inimigo (de costas para a câmera).
func test_a_unidade_nasce_virada_para_o_norte() -> void:
	var tropa := _tropa(_fichas([Fabrica.infantaria()]))
	desenho.atualizar(partida.tropas.em_campo, 0.0)
	desenho.atualizar(partida.tropas.em_campo, 0.5)
	var animacao := desenho.animacao_da_unidade(tropa.unidades[0].id)
	assert_eq(animacao.estado, E.PARADO)
	assert_eq(animacao.direcao, DirecaoDaArte.NORTE)


func test_sem_tropas_nao_ha_peca_nem_numero() -> void:
	desenho.atualizar(partida.tropas.em_campo, 0.0)
	assert_eq(desenho.pecas_visiveis(), 0)
	assert_eq(desenho.numeros_visiveis().size(), 0)


## Com arte, o sprite fica com os pés no chão, no ponto da unidade.
func test_uma_peca_por_unidade_com_os_pes_no_ponto_dela() -> void:
	var tropa := _tropa(_fichas([Fabrica.infantaria(), Fabrica.infantaria(), Fabrica.arqueiro()]))
	_pos(tropa, [Vector2(1, -10), Vector2(3, -10), Vector2(2, -12)])
	desenho.atualizar(partida.tropas.em_campo, 0.0)
	assert_eq(desenho.pecas_visiveis(), 3)
	assert_eq(_sprites().size(), 3)
	assert_eq(desenho.posicao_da_peca(0), Vector3(1, 0, -10))
	assert_eq(desenho.posicao_da_peca(1), Vector3(3, 0, -10))
	assert_eq(desenho.posicao_da_peca(2), Vector3(2, 0, -12))


## Cada linha usa a folha de Troia dela.
func test_cada_linha_usa_a_folha_de_troia_dela() -> void:
	_tropa(_fichas([Fabrica.infantaria(), Fabrica.infantaria(), Fabrica.arqueiro(), Fabrica.cavalaria()]))
	desenho.atualizar(partida.tropas.em_campo, 0.0)
	assert_same(desenho.textura_da_peca(0), _textura(FichaUnidade.Linha.INFANTARIA))
	assert_same(desenho.textura_da_peca(1), _textura(FichaUnidade.Linha.INFANTARIA))
	assert_same(desenho.textura_da_peca(2), _textura(FichaUnidade.Linha.ARQUEIRO))
	assert_same(desenho.textura_da_peca(3), _textura(FichaUnidade.Linha.CAVALARIA))


## #302, pedido do John em 22/12/2026: a evolução vale para a linha toda, então o arqueiro que já está em
## campo troca de folha no quadro seguinte ao da última evolução (a ficha dele passa a ser a de elite).
func test_o_arqueiro_em_campo_que_vira_elite_troca_para_a_folha_de_elite() -> void:
	var de_elite := ArteDeTeste.arte()
	folhas.definir_de_elite(FichaUnidade.Linha.ARQUEIRO, de_elite)
	var tropa := _tropa(_fichas([Fabrica.arqueiro()]))
	desenho.atualizar(partida.tropas.em_campo, 0.0)
	assert_same(desenho.textura_da_peca(0), _textura(FichaUnidade.Linha.ARQUEIRO), "antes da evolução, a da linha")
	var ficha_de_elite := Fabrica.arqueiro()
	ficha_de_elite.nivel = FolhasDasUnidades.NIVEL_DE_ELITE
	tropa.unidades[0].ficha = ficha_de_elite
	desenho.atualizar(partida.tropas.em_campo, 0.1)
	assert_same(desenho.textura_da_peca(0), de_elite.texturas[0], "depois, a de elite")


## A arte vai sem tinta nas tropas do jogador: quem distingue uma tropa da outra é o número.
func test_a_arte_vai_sem_tinta_nas_duas_tropas() -> void:
	_tropa(_fichas([Fabrica.infantaria(), Fabrica.infantaria()]))
	_tropa(_fichas([Fabrica.infantaria(), Fabrica.infantaria()]))
	desenho.atualizar(partida.tropas.em_campo, 0.0)
	assert_eq(desenho.numeros_visiveis(), PackedStringArray(["1", "2"]))
	assert_eq(desenho.cor_da_peca(0), Color.WHITE)
	assert_eq(desenho.cor_da_peca(2), Color.WHITE)


func test_a_regiao_e_a_do_quadro_da_animacao() -> void:
	var tropa := _tropa(_fichas([Fabrica.infantaria()]))
	_pos(tropa, [Vector2(0, -10)])
	desenho.atualizar(partida.tropas.em_campo, 0.0)
	_pos(tropa, [Vector2(0, -10.1)])
	desenho.atualizar(partida.tropas.em_campo, 0.05)
	var animacao := desenho.animacao_da_unidade(tropa.unidades[0].id)
	assert_eq(animacao.estado, E.ANDAR)
	assert_eq(animacao.direcao, DirecaoDaArte.NORTE, "sobe a tela: de costas")
	assert_eq(desenho.regiao_da_peca(0), _arte(FichaUnidade.Linha.INFANTARIA).regiao(E.ANDAR, DirecaoDaArte.NORTE,
			animacao.quadro(0.05)))


func test_o_golpe_vira_a_unidade_para_o_inimigo_desenhado() -> void:
	var tropa := _tropa(_fichas([Fabrica.infantaria()]))
	_pos(tropa, [Vector2(0, -10)])
	var inimigos := add_child_autofree(DesenhoDeInimigos.new()) as DesenhoDeInimigos
	inimigos.folhas = folhas
	inimigos.montar(partida.mapa, fase.largura_da_rota)
	var inimigo := partida.criar_inimigo(Fabrica.inimigo(), 0)
	inimigo.fora_da_rota = true
	inimigo.pos = Vector2(3, -10)
	inimigos.atualizar(partida.inimigos, 0.0, 0.0)
	desenho.desenho_de_inimigos = inimigos
	desenho.atualizar(partida.tropas.em_campo, 0.0)
	tropa.unidades[0].alvo = inimigo.id
	tropa.unidades[0].espera = 20
	desenho.atualizar(partida.tropas.em_campo, 0.05)
	var animacao := desenho.animacao_da_unidade(tropa.unidades[0].id)
	assert_eq(animacao.estado, E.ATACAR)
	assert_eq(animacao.direcao, DirecaoDaArte.LESTE)


## O avanço do golpe é só do sprite: o ponto da unidade (para o inimigo virar para ela), o número e a
## área de toque continuam onde ela está.
func test_o_golpe_avanca_so_o_sprite() -> void:
	var tropa := _tropa(_fichas([Fabrica.infantaria()]))
	_pos(tropa, [Vector2(0, -10)])
	desenho.atualizar(partida.tropas.em_campo, 0.0)
	var numero := desenho.posicao_do_numero(0)
	tropa.unidades[0].espera = 20
	desenho.atualizar(partida.tropas.em_campo, 0.05)
	desenho.atualizar(partida.tropas.em_campo, 0.2)
	var animacao := desenho.animacao_da_unidade(tropa.unidades[0].id)
	assert_eq(animacao.estado, E.ATACAR)
	var avanco := animacao.avanco_do_golpe(0.2)
	assert_gt(avanco.length(), 0.2)
	assert_almost_eq(desenho.posicao_da_peca(0), Vector3(avanco.x, 0, -10 + avanco.y), Vector3.ONE * 0.0001)
	assert_eq(desenho.ponto_da_unidade(tropa.unidades[0].id), Vector2(0, -10))
	assert_eq(desenho.posicao_do_numero(0), numero)


## O arqueiro que atira de longe não tem `alvo`, e a `mira` dele nasce e se apaga dentro do passo: a
## tela vira o arqueiro pela flecha que ele acabou de lançar. Pelo núcleo de verdade: um arqueiro
## parado e um inimigo parado a nordeste dele, ao alcance, sem bloqueio.
func test_o_arqueiro_que_atira_de_longe_vira_para_onde_atirou() -> void:
	var tropa := _tropa(_fichas([Fabrica.arqueiro()]))
	var arqueiro := tropa.unidades[0]
	var inimigo := partida.criar_inimigo(Fabrica.inimigo(0.0), 0)
	inimigo.fora_da_rota = true
	inimigo.pos = Vector2(2.0, -17.2)
	desenho.atualizar(partida.tropas.em_campo, 0.0)
	var animacao := desenho.animacao_da_unidade(arqueiro.id)
	for _i in 40:
		partida.avancar_passo()
		var eventos := partida.recolher_eventos()
		desenho.receber_eventos(eventos)
		desenho.receber_flechas(partida.projeteis.em_voo)
		desenho.atualizar(partida.tropas.em_campo, AnimacaoDaUnidade.tempo_de_jogo(partida.relogio))
		if animacao.estado == E.ATACAR:
			break
	assert_eq(animacao.estado, E.ATACAR, "o arqueiro atirou")
	assert_eq(arqueiro.alvo, 0, "atirou de longe, sem bloquear")
	var esperada := DirecaoDaArte.de(inimigo.pos - arqueiro.pos, -1)
	assert_ne(esperada, DirecaoDaArte.NORTE, "o teste não vale se o alvo está para onde ele já olhava")
	assert_eq(animacao.direcao, esperada)


func test_quem_morre_vira_corpo_e_some_depois_de_tempo_do_corpo() -> void:
	var tropa := _tropa(_fichas([Fabrica.infantaria(), Fabrica.infantaria()]))
	_pos(tropa, [Vector2(1, -10), Vector2(3, -10)])
	desenho.atualizar(partida.tropas.em_campo, 0.0)
	var morta := tropa.unidades[1]
	tropa.unidades.remove_at(1)
	desenho.receber_eventos(_morte(morta.id))
	desenho.atualizar(partida.tropas.em_campo, 0.1)
	assert_eq(desenho.pecas_visiveis(), 1)
	assert_eq(desenho.corpos_visiveis(), 1)
	assert_eq(desenho.posicao_do_corpo(0), Vector3(3, 0, -10))
	assert_eq(desenho.regiao_do_corpo(0), _arte(FichaUnidade.Linha.INFANTARIA).regiao(E.MORRER, DirecaoDaArte.NORTE, 0))
	desenho.atualizar(partida.tropas.em_campo, 0.1 + AnimacaoDaUnidade.TEMPO_DO_CORPO - 0.25)
	assert_almost_eq(desenho.cor_do_corpo(0).a, 0.5, 0.001, "apagando")
	desenho.atualizar(partida.tropas.em_campo, 0.1 + AnimacaoDaUnidade.TEMPO_DO_CORPO)
	assert_eq(desenho.corpos_visiveis(), 0)


func test_tropa_inteira_morta_no_mesmo_quadro_deixa_os_corpos_e_nenhuma_peca_sobra() -> void:
	var tropa := _tropa(_fichas([Fabrica.infantaria(), Fabrica.arqueiro()]))
	desenho.atualizar(partida.tropas.em_campo, 0.0)
	var eventos := _morte(tropa.unidades[0].id)
	eventos.append_array(_morte(tropa.unidades[1].id))
	partida.tropas.em_campo.erase(tropa)
	desenho.receber_eventos(eventos)
	desenho.atualizar(partida.tropas.em_campo, 0.1)
	assert_eq(desenho.pecas_visiveis(), 0)
	assert_eq(desenho.numeros_visiveis().size(), 0)
	assert_eq(desenho.corpos_visiveis(), 2)
	desenho.atualizar(partida.tropas.em_campo, 0.1 + AnimacaoDaUnidade.TEMPO_DO_CORPO)
	assert_eq(desenho.corpos_visiveis(), 0)
	for peca in _sprites():
		assert_false(peca.visible, "nenhuma peça órfã")


func test_com_o_tempo_parado_o_corpo_fica_no_mesmo_quadro() -> void:
	var tropa := _tropa(_fichas([Fabrica.infantaria(), Fabrica.infantaria()]))
	desenho.atualizar(partida.tropas.em_campo, 0.0)
	var morta := tropa.unidades[1]
	tropa.unidades.remove_at(1)
	desenho.receber_eventos(_morte(morta.id))
	desenho.atualizar(partida.tropas.em_campo, 0.1)
	desenho.atualizar(partida.tropas.em_campo, 0.3)
	var regiao := desenho.regiao_do_corpo(0)
	for _i in 100:
		desenho.atualizar(partida.tropas.em_campo, 0.3)
	assert_eq(desenho.corpos_visiveis(), 1)
	assert_eq(desenho.regiao_do_corpo(0), regiao)


func test_sem_a_folha_da_linha_a_unidade_e_a_caixa_de_antes_e_nao_deixa_corpo() -> void:
	desenho.folhas = FolhasDasUnidades.vazias()
	var tropa := _tropa(_fichas([Fabrica.infantaria(), Fabrica.cavalaria()]))
	_pos(tropa, [Vector2(1, -10), Vector2(3, -10)])
	desenho.atualizar(partida.tropas.em_campo, 0.0)
	assert_eq(desenho.pecas_visiveis(), 2)
	assert_eq(_sprites().size(), 0)
	assert_eq(desenho.posicao_da_peca(0), Vector3(1, 0.6, -10))
	assert_eq(desenho.posicao_da_peca(1), Vector3(3, 0.75, -10))
	assert_eq(desenho.cor_da_peca(0), CoresDasUnidades.INFANTARIA)
	var morta := tropa.unidades[1]
	tropa.unidades.remove_at(1)
	desenho.receber_eventos(_morte(morta.id))
	desenho.atualizar(partida.tropas.em_campo, 0.1)
	assert_eq(desenho.pecas_visiveis(), 1)
	assert_eq(desenho.corpos_visiveis(), 0)


func test_so_a_linha_sem_folha_fica_caixa() -> void:
	desenho.folhas = FolhasDasUnidades.vazias()
	desenho.folhas.definir(FolhasDasUnidades.LADO_DO_JOGADOR, FichaUnidade.Linha.INFANTARIA, ArteDeTeste.arte())
	var tropa := _tropa(_fichas([Fabrica.infantaria(), Fabrica.cavalaria()]))
	_pos(tropa, [Vector2(1, -10), Vector2(3, -10)])
	desenho.atualizar(partida.tropas.em_campo, 0.0)
	assert_eq(desenho.pecas_visiveis(), 2)
	assert_eq(_sprites().size(), 1)
	assert_eq(desenho.posicao_da_peca(0), Vector3(1, 0, -10))
	assert_eq(desenho.posicao_da_peca(1), Vector3(3, 0.75, -10))


## O número fica 5 u acima do topo da caixa da unidade mais alta, acima das barras de vida (que
## ficam acima da cabeça do sprite): infantaria e arqueiro 1,2 + 5 = 6,2.
## Mudou em 12/12/2026, pedido do John (#264): com cada linha nas suas fileiras, o número vai na
## fileira de trás (menor y, -13), no x do centro; antes ia no centro das unidades (y = -11), que
## caía entre as fileiras, em cima das barras de vida de trás.
func test_o_numero_fica_acima_do_centro_das_unidades() -> void:
	var tropa := _tropa(_fichas([Fabrica.infantaria(), Fabrica.infantaria(), Fabrica.arqueiro()]))
	_pos(tropa, [Vector2(0, -10), Vector2(3, -10), Vector2(0, -13)])
	desenho.atualizar(partida.tropas.em_campo, 0.0)
	assert_eq(desenho.numeros_visiveis(), PackedStringArray(["1"]))
	assert_almost_eq(desenho.posicao_do_numero(0), Vector3(1, 6.2, -13), Vector3.ONE * 0.001)


func test_unidade_tirada_da_tropa_some_no_proximo_quadro() -> void:
	var tropa := _tropa(_fichas([Fabrica.infantaria(), Fabrica.infantaria(), Fabrica.arqueiro()]))
	desenho.atualizar(partida.tropas.em_campo, 0.0)
	assert_eq(desenho.pecas_visiveis(), 3)
	tropa.unidades.remove_at(1)
	desenho.atualizar(partida.tropas.em_campo, 0.0)
	assert_eq(desenho.pecas_visiveis(), 2)


func test_tropa_eliminada_leva_pecas_e_numero_e_a_outra_continua_certa() -> void:
	var primeira := _tropa(_fichas([Fabrica.infantaria(), Fabrica.infantaria()]))
	var segunda := _tropa(_fichas([Fabrica.arqueiro(), Fabrica.arqueiro()]))
	_pos(segunda, [Vector2(5, -10), Vector2(7, -10)])
	desenho.atualizar(partida.tropas.em_campo, 0.0)
	assert_eq(desenho.numeros_visiveis(), PackedStringArray(["1", "2"]))
	partida.tropas.em_campo.erase(primeira)
	desenho.atualizar(partida.tropas.em_campo, 0.0)
	assert_eq(desenho.pecas_visiveis(), 2)
	assert_eq(desenho.numeros_visiveis(), PackedStringArray(["2"]))
	assert_eq(desenho.posicao_da_peca(0), Vector3(5, 0, -10))
	assert_same(desenho.textura_da_peca(0), _textura(FichaUnidade.Linha.ARQUEIRO))
	assert_almost_eq(desenho.posicao_do_numero(0), Vector3(6, 6.2, -10), Vector3.ONE * 0.001)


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
	desenho.atualizar(tropas, 0.0)
	assert_eq(desenho.pecas_visiveis(), 150)
	assert_eq(desenho.numeros_visiveis().size(), 15)
	var poucas: Array[Tropa] = [tropas[0]]
	tropas[0].unidades.resize(3)
	desenho.atualizar(poucas, 0.0)
	assert_eq(desenho.pecas_visiveis(), 3)
	assert_eq(desenho.numeros_visiveis().size(), 1)


## Sprites da mesma linha dividem a folha.
func test_pecas_da_mesma_linha_usam_a_mesma_folha() -> void:
	_tropa(_fichas([Fabrica.infantaria(), Fabrica.infantaria(), Fabrica.arqueiro()]))
	desenho.atualizar(partida.tropas.em_campo, 0.0)
	var pecas := _sprites()
	assert_same(pecas[0].texture, pecas[1].texture)
	assert_not_same(pecas[0].texture, pecas[2].texture)


func test_o_numero_e_um_label_virado_para_a_camera_sem_teste_de_profundidade() -> void:
	_tropa(_fichas([Fabrica.infantaria(), Fabrica.infantaria()]))
	desenho.atualizar(partida.tropas.em_campo, 0.0)
	var rotulos := desenho.get_children().filter(func(c: Node) -> bool: return c is Label3D)
	assert_eq(rotulos.size(), 1)
	var rotulo := rotulos[0] as Label3D
	assert_eq(rotulo.billboard, BaseMaterial3D.BILLBOARD_ENABLED)
	assert_true(rotulo.no_depth_test)
	assert_eq(rotulo.font_size, 48)
	assert_almost_eq(rotulo.pixel_size, 0.02, 0.0001)
	assert_eq(rotulo.outline_size, 12)


## Cavalaria tem 1,5 de altura: o número sobe para 1,5 + 5 = 6,5.
func test_o_numero_da_cavalaria_fica_acima_da_caixa_mais_alta() -> void:
	var tropa := _tropa(_fichas([Fabrica.infantaria(), Fabrica.cavalaria()]))
	_pos(tropa, [Vector2(0, -10), Vector2(2, -10)])
	desenho.atualizar(partida.tropas.em_campo, 0.0)
	assert_almost_eq(desenho.posicao_do_numero(0), Vector3(1, 6.5, -10), Vector3.ONE * 0.001)


func test_tropa_do_meio_eliminada_as_pecas_seguintes_sao_da_terceira() -> void:
	var primeira := _tropa(_fichas([Fabrica.infantaria(), Fabrica.infantaria()]))
	var segunda := _tropa(_fichas([Fabrica.infantaria(), Fabrica.infantaria()]))
	var terceira := _tropa(_fichas([Fabrica.cavalaria(), Fabrica.cavalaria()]))
	_pos(primeira, [Vector2(0, -10), Vector2(1, -10)])
	_pos(terceira, [Vector2(8, -10), Vector2(9, -10)])
	desenho.atualizar(partida.tropas.em_campo, 0.0)
	assert_same(_sprites()[4].texture, _textura(FichaUnidade.Linha.CAVALARIA))
	partida.tropas.em_campo.erase(segunda)
	desenho.atualizar(partida.tropas.em_campo, 0.0)
	assert_eq(desenho.pecas_visiveis(), 4)
	assert_eq(desenho.numeros_visiveis(), PackedStringArray(["1", "3"]))
	assert_eq(desenho.posicao_da_peca(2), Vector3(8, 0, -10))
	assert_same(desenho.textura_da_peca(2), _textura(FichaUnidade.Linha.CAVALARIA))
	assert_same(_sprites()[2].texture, _textura(FichaUnidade.Linha.CAVALARIA))
	assert_false(_sprites()[4].visible)


## A vista enquadrada num SubViewport de 1080 x 1920, como na tela.
func _vista() -> VistaDoMapa:
	var vp := SubViewport.new()
	vp.size = Vector2i(1080, 1920)
	add_child_autofree(vp)
	var vista := VistaDoMapa.new()
	vp.add_child(vista)
	vista.montar(fase, partida.mapa)
	vista.enquadrar(Rect2(0, 200, 1080, 1600))
	return vista


func _projetar(vista: VistaDoMapa, tropa: Tropa) -> Rect2:
	desenho.atualizar(partida.tropas.em_campo, 0.0)
	return desenho.area_na_tela(tropa, vista.camera)


func test_a_area_de_toque_contem_o_centro_de_cada_unidade() -> void:
	var vista := _vista()
	var tropa := _tropa(Fabrica.duas_infantarias())
	var area := _projetar(vista, tropa)
	assert_gt(area.size.x, 0.0)
	assert_gt(area.size.y, 0.0)
	for unidade in tropa.unidades:
		assert_true(area.has_point(vista.na_tela(unidade.pos)), "o chão sob a unidade %d" % unidade.id)
		assert_true(area.has_point(vista.camera.unproject_position(Vector3(unidade.pos.x, 0.6, unidade.pos.y))),
				"o meio do corpo da unidade %d" % unidade.id)


func test_a_area_de_uma_tropa_de_10_e_maior_que_a_de_uma_de_2() -> void:
	var vista := _vista()
	var pequena := _tropa(Fabrica.duas_infantarias())
	var area_pequena := _projetar(vista, pequena)
	var grande := Fabrica.tropa_parada(partida, Fabrica.lista([
			Fabrica.infantaria(), Fabrica.infantaria(), Fabrica.infantaria(), Fabrica.infantaria(), Fabrica.infantaria(),
			Fabrica.arqueiro(), Fabrica.arqueiro(), Fabrica.arqueiro(), Fabrica.arqueiro(), Fabrica.arqueiro()]),
			Posicao.na_rota(0, 20.0))
	var area_grande := _projetar(vista, grande)
	assert_gt(area_grande.size.x, area_pequena.size.x)
	assert_gt(area_grande.size.y, area_pequena.size.y)


func test_duas_tropas_nas_vagas_0_e_1_do_mesmo_ponto_nao_se_cruzam() -> void:
	var vista := _vista()
	var primeira := _tropa(Fabrica.duas_infantarias())
	var segunda := _tropa(Fabrica.duas_infantarias())
	assert_eq(primeira.vaga, 0)
	assert_eq(segunda.vaga, 1)
	var a := _projetar(vista, primeira)
	var b := _projetar(vista, segunda)
	assert_false(a.intersects(b), "%s e %s" % [a, b])


func test_so_as_unidades_vivas_entram_na_area() -> void:
	var vista := _vista()
	var tropa := _tropa(Fabrica.lista([Fabrica.infantaria(), Fabrica.infantaria(), Fabrica.infantaria()]))
	var inteira := _projetar(vista, tropa)
	tropa.unidades.pop_back()
	assert_lt(_projetar(vista, tropa).size.x, inteira.size.x)


func test_tropa_sem_unidades_tem_area_vazia() -> void:
	var vista := _vista()
	var tropa := _tropa(Fabrica.duas_infantarias())
	tropa.unidades.clear()
	assert_eq(_projetar(vista, tropa).size, Vector2.ZERO)


func test_destacar_pinta_de_amarelo_so_o_numero_da_tropa_escolhida() -> void:
	_tropa(Fabrica.duas_infantarias())
	Fabrica.tropa_parada(partida, Fabrica.duas_infantarias(), Posicao.na_rota(1, 10.0))
	desenho.atualizar(partida.tropas.em_campo, 0.0)
	assert_eq(desenho.cor_do_numero(0), Color.WHITE)
	assert_eq(desenho.cor_do_numero(1), Color.WHITE)
	desenho.destacar(2)
	desenho.atualizar(partida.tropas.em_campo, 0.0)
	assert_eq(desenho.cor_do_numero(0), Color.WHITE)
	assert_eq(desenho.cor_do_numero(1), DesenhoDeTropas.COR_DO_DESTAQUE)
	assert_eq(DesenhoDeTropas.COR_DO_DESTAQUE, Color(1, 0.9, 0.2))
	desenho.destacar(0)
	desenho.atualizar(partida.tropas.em_campo, 0.0)
	assert_eq(desenho.cor_do_numero(1), Color.WHITE)


func test_quadro_parado_nao_grava_posicao_de_peca_nem_de_numero() -> void:
	var tropa := _tropa(_fichas([Fabrica.infantaria(), Fabrica.arqueiro()]))
	_pos(tropa, [Vector2(1, -10), Vector2(3, -10)])
	desenho.atualizar(partida.tropas.em_campo, 0.0)
	var antes := desenho.posicoes_gravadas()
	for _i in 10:
		desenho.atualizar(partida.tropas.em_campo, 0.0)
	assert_eq(desenho.posicoes_gravadas(), antes, "nada mexeu: nenhuma posição gravada")
	tropa.unidades[0].pos = Vector2(2, -10)
	desenho.atualizar(partida.tropas.em_campo, 0.0)
	# A unidade andou: a peça dela e o número (no centro da tropa) mudaram de lugar.
	assert_eq(desenho.posicoes_gravadas(), antes + 2)
	assert_eq(desenho.posicao_da_peca(0), Vector3(2, 0, -10))


## A folha é a mesma de quadro em quadro e a região só é gravada quando o quadro da animação muda.
func test_a_folha_nao_e_trocada_e_a_regiao_so_e_gravada_quando_o_quadro_muda() -> void:
	# A unidade de id 1 troca de quadro em 0,038 s + 0,1 s × k (`AnimacaoDaUnidade.FRACAO_POR_ID`).
	# Ela anda (`andar` em laço) um pouco a cada quadro da tela.
	var tropa := _tropa(_fichas([Fabrica.infantaria()]))
	var inicio := tropa.unidades[0].pos
	desenho.atualizar(partida.tropas.em_campo, 0.0)
	_pos(tropa, [inicio + Vector2(0, -0.01)])
	desenho.atualizar(partida.tropas.em_campo, 0.04)
	assert_eq(desenho.animacao_da_unidade(tropa.unidades[0].id).estado, E.ANDAR)
	var textura := _sprites()[0].texture
	var antes := desenho.regioes_gravadas()
	for i in 5:
		_pos(tropa, [inicio + Vector2(0, -0.01 * (i + 2))])
		desenho.atualizar(partida.tropas.em_campo, 0.04 + 0.01 * (i + 1))
	assert_same(_sprites()[0].texture, textura)
	assert_eq(desenho.regioes_gravadas(), antes, "mesmo quadro da animação")
	_pos(tropa, [inicio + Vector2(0, -0.07)])
	desenho.atualizar(partida.tropas.em_campo, 0.14)
	assert_eq(desenho.regioes_gravadas(), antes + 1)


## Parada na mesma direção, a unidade mostra a pose fixa (o primeiro quadro do `parado`) e a região
## não é regravada, quadro após quadro, por segundos de jogo.
func test_parada_a_regiao_e_o_primeiro_quadro_e_nao_e_regravada() -> void:
	var tropa := _tropa(_fichas([Fabrica.infantaria(), Fabrica.infantaria(), Fabrica.arqueiro()]))
	desenho.atualizar(partida.tropas.em_campo, 0.0)
	var antes := desenho.regioes_gravadas()
	for quadro in range(1, 181):
		desenho.atualizar(partida.tropas.em_campo, quadro / 60.0)
	assert_eq(desenho.regioes_gravadas(), antes, "nenhuma região regravada em 3 s parada")
	for i in tropa.unidades.size():
		var linha := tropa.unidades[i].ficha.linha
		assert_eq(desenho.animacao_da_unidade(tropa.unidades[i].id).estado, E.PARADO)
		assert_eq(desenho.regiao_da_peca(i), _arte(linha).regiao(E.PARADO, DirecaoDaArte.NORTE, 0))
