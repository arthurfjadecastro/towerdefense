extends GutTest
# Projéteis em voo (GDD §11.7): acompanham o alvo até o impacto e somem se ele não existe mais, sem
# buscar outro. O alvo é um inimigo (torre e arqueiro do jogador) ou uma unidade do jogador
# (arqueiro inimigo, N9b). Sem partida: o mapa da fase de teste, o acúmulo do dano do passo e um
# combate para aplicá-lo, a lista de inimigos montada à mão e as unidades criadas pelas tropas.
#
# A rota 0 da fase de teste é a reta x = 0 de (0,-25), em s = 0, a (0,-5), em s = 20. Com
# velocidade 20 a flecha anda 20 × 0,05 = 1 u por chamada.

const Fabrica := preload("res://testes/apoio/fabrica.gd")
const Ajuda := preload("res://testes/apoio/ajuda.gd")

var mapa: Mapa
var registro: Registro
var tropas: Tropas
var combate: Combate
var projeteis: Projeteis
var inimigos: Array[Inimigo] = []


func before_each() -> void:
	var fase := Fabrica.fase_de_teste()
	mapa = Mapa.new(fase)
	var eventos := Eventos.new(Relogio.new())
	registro = Registro.new(mapa.rotas.size())
	var economia := Economia.new(0, 0, registro)
	tropas = Tropas.new(fase, mapa, economia, registro, eventos)
	var dano := DanoDoPasso.new(registro)
	combate = Combate.new(mapa, fase, economia, registro, eventos, dano)
	projeteis = Projeteis.new(mapa, dano)
	inimigos = []


func _inimigo(id: int, s: float, defesa: float = 0.0) -> Inimigo:
	var inimigo := Inimigo.new()
	inimigo.id = id
	inimigo.ficha = Fabrica.inimigo()
	inimigo.ficha.defesa = defesa
	inimigo.rota = 0
	inimigo.s = s
	inimigo.vida = inimigo.ficha.vida
	# Desde 12/12/2026 (#264, força por onda) o inimigo guarda a vida máxima, o ataque e a defesa com
	# que nasceu; criado à mão, recebe os da ficha.
	inimigo.vida_maxima = inimigo.ficha.vida
	inimigo.ataque = inimigo.ficha.ataque
	inimigo.defesa = defesa
	inimigos.append(inimigo)
	return inimigo


## Os índices do passo, montados agora, como a `Partida` monta antes das etapas de combate.
func _indices() -> IndicesDoPasso:
	var indices := IndicesDoPasso.new()
	indices.montar(tropas, inimigos)
	return indices


## Um passo das flechas, com os índices de agora.
func _avancar() -> Array[Projetil]:
	return projeteis.avancar(_indices())


## Aplica o dano somado no passo, como a troca de golpes da partida.
func _aplicar() -> void:
	combate.trocar_golpes(inimigos, _indices())


func test_lancar_guarda_os_dados_com_ids_crescentes() -> void:
	var a := projeteis.lancar(Vector2(1, 2), 7, 10.0, Fonte.Tipo.TORRE, 20.0)
	var b := projeteis.lancar(Vector2(3, 4), 8, 15.0, Fonte.Tipo.TORRE, 20.0)
	assert_eq(a.id, 1)
	assert_eq(b.id, 2)
	assert_eq(a.pos, Vector2(1, 2))
	assert_eq(a.alvo, 7)
	assert_eq(a.ataque, 10.0)
	assert_eq(a.fonte, Fonte.Tipo.TORRE)
	assert_eq(a.velocidade, 20.0)
	assert_eq(projeteis.em_voo, [a, b] as Array[Projetil])


func test_alvo_parado_a_10_u_chega_na_10a_chamada_com_o_dano() -> void:
	var alvo := _inimigo(1, 0.0)
	var flecha := projeteis.lancar(Vector2(0, -15), alvo.id, 10.0, Fonte.Tipo.TORRE, 20.0)
	# Faltam 10 u e a flecha anda 1 por chamada: depois de 9 faltam 1, e na 10ª ela chega.
	for i in 9:
		assert_eq(_avancar(), [] as Array[Projetil], "chamada %d" % (i + 1))
	assert_almost_eq(flecha.pos.y, -24.0, 0.0001)
	assert_eq(alvo.vida, 100.0)
	assert_eq(_avancar(), [flecha] as Array[Projetil])
	assert_eq(projeteis.em_voo, [] as Array[Projetil])
	_aplicar()
	assert_eq(alvo.vida, 90.0)
	assert_eq(registro.dano_por_fonte[Fonte.Tipo.TORRE], 10.0)


func test_a_defesa_do_alvo_entra_na_conta() -> void:
	# GDD §11.6: 10 × 100 ÷ (100 + 100) = 5.
	var alvo := _inimigo(1, 14.0, 100.0)
	projeteis.lancar(Vector2(0, -12), alvo.id, 10.0, Fonte.Tipo.TORRE, 20.0)
	assert_eq(_avancar().size(), 1)
	_aplicar()
	assert_eq(alvo.vida, 95.0)


func test_acompanha_o_alvo_que_se_afasta() -> void:
	# O alvo começa em s = 10, (0,-15), e anda 0,05 antes de cada chamada; a flecha sai de (0,-25).
	# Antes da chamada k a flecha andou k − 1 e o alvo está em y = −15 + 0,05k: faltam
	# 11 − 0,95k. Ela chega quando faltar 1 ou menos, k ≥ 10,53: na 11ª chamada.
	var alvo := _inimigo(1, 10.0)
	var flecha := projeteis.lancar(Vector2(0, -25), alvo.id, 10.0, Fonte.Tipo.TORRE, 20.0)
	for i in 10:
		alvo.s += 0.05
		assert_eq(_avancar(), [] as Array[Projetil], "chamada %d" % (i + 1))
	alvo.s += 0.05
	assert_eq(_avancar(), [flecha] as Array[Projetil])


func test_vai_ate_o_ponto_atual_do_alvo_em_linha_reta() -> void:
	# Alvo em (0,-15) e flecha em (4,-12): a 5 u, ela anda 1 na direção (−0,8; −0,6).
	var alvo := _inimigo(1, 10.0)
	var flecha := projeteis.lancar(Vector2(4, -12), alvo.id, 10.0, Fonte.Tipo.TORRE, 20.0)
	_avancar()
	assert_almost_eq(flecha.pos.x, 3.2, 0.0001)
	assert_almost_eq(flecha.pos.y, -12.6, 0.0001)


func test_alvo_que_sai_da_lista_faz_a_flecha_sumir_sem_dano() -> void:
	var alvo := _inimigo(1, 0.0)
	var outro := _inimigo(2, 0.0)
	projeteis.lancar(Vector2(0, -15), alvo.id, 10.0, Fonte.Tipo.TORRE, 20.0)
	for _i in 3:
		_avancar()
	# Mudou na N9b: a flecha acha o alvo pelos índices do passo, que na partida valem até as mortes;
	# o alvo sai da lista depois da troca de golpes (mortes ou chegada ao castelo).
	_aplicar()
	inimigos.erase(alvo)
	assert_eq(_avancar(), [] as Array[Projetil])
	assert_eq(projeteis.em_voo, [] as Array[Projetil])
	for _i in 10:
		_avancar()
	_aplicar()
	assert_eq(outro.vida, 100.0, "não busca outro inimigo")
	assert_eq(registro.dano_por_fonte[Fonte.Tipo.TORRE], 0.0)


func test_duas_flechas_no_mesmo_alvo_chegam_na_ordem_de_lancamento() -> void:
	var alvo := _inimigo(1, 0.0)
	var primeira := projeteis.lancar(Vector2(0, -20), alvo.id, 10.0, Fonte.Tipo.TORRE, 20.0)
	var segunda := projeteis.lancar(Vector2(0, -20), alvo.id, 15.0, Fonte.Tipo.TORRE, 20.0)
	for _i in 4:
		_avancar()
	assert_eq(_avancar(), [primeira, segunda] as Array[Projetil])
	_aplicar()
	assert_eq(alvo.vida, 75.0)


func test_a_que_sai_antes_chega_antes() -> void:
	var alvo := _inimigo(1, 0.0)
	var primeira := projeteis.lancar(Vector2(0, -20), alvo.id, 10.0, Fonte.Tipo.TORRE, 20.0)
	_avancar()
	var segunda := projeteis.lancar(Vector2(0, -20), alvo.id, 10.0, Fonte.Tipo.TORRE, 20.0)
	for _i in 3:
		_avancar()
	assert_eq(_avancar(), [primeira] as Array[Projetil])
	assert_eq(projeteis.em_voo, [segunda] as Array[Projetil])
	assert_eq(_avancar(), [segunda] as Array[Projetil])


## Uma unidade do jogador numa tropa no castelo, posta à mão em `pos`.
func _unidade(pos: Vector2) -> Unidade:
	var tropa := tropas.criar(Fabrica.lista([Fabrica.infantaria()]), Posicao.no_castelo(Vector2.ZERO))
	var unidade := tropa.unidades[0]
	unidade.pos = pos
	return unidade


func test_flecha_em_unidade_guarda_o_lado_e_a_linha_do_inimigo() -> void:
	var flecha := projeteis.lancar_em_unidade(Vector2(1, 2), 7, 10.0, FichaUnidade.Linha.ARQUEIRO, 20.0)
	assert_eq(flecha.lado_do_alvo, FichaUnidade.Lado.JOGADOR)
	assert_eq(flecha.alvo, 7)
	assert_eq(flecha.linha_do_inimigo, FichaUnidade.Linha.ARQUEIRO)
	assert_eq(flecha.fonte, Fonte.Tipo.NENHUMA)
	var da_torre := projeteis.lancar(Vector2(1, 2), 7, 10.0, Fonte.Tipo.TORRE, 20.0)
	assert_eq(da_torre.lado_do_alvo, FichaUnidade.Lado.INIMIGO)
	assert_eq(da_torre.linha_do_inimigo, -1)


func test_unidade_parada_a_10_u_leva_a_flecha_na_10a_chamada() -> void:
	# Faltam 10 u e a flecha anda 1 por chamada: na 10ª ela chega. A infantaria de teste tem defesa
	# 0: perde 10.
	var unidade := _unidade(Vector2(0, -5))
	var flecha := projeteis.lancar_em_unidade(Vector2(0, -15), unidade.id, 10.0, FichaUnidade.Linha.ARQUEIRO, 20.0)
	for i in 9:
		assert_eq(_avancar(), [] as Array[Projetil], "chamada %d" % (i + 1))
	assert_eq(_avancar(), [flecha] as Array[Projetil])
	_aplicar()
	assert_eq(unidade.vida, 90.0)
	assert_eq(unidade.linha_do_ultimo_dano, FichaUnidade.Linha.ARQUEIRO, "a perda conta na linha de quem atirou")
	assert_eq(registro.dano_por_fonte, [0.0, 0.0, 0.0, 0.0] as Array[float], "dano em unidade não é dano por fonte")


func test_alcanca_a_unidade_que_se_afasta() -> void:
	# A mesma conta da flecha que acompanha o inimigo: a unidade começa em (0,-15) e anda 0,05 antes
	# de cada chamada; a flecha sai de (0,-25) e chega na 11ª.
	var unidade := _unidade(Vector2(0, -15))
	var flecha := projeteis.lancar_em_unidade(Vector2(0, -25), unidade.id, 10.0, FichaUnidade.Linha.ARQUEIRO, 20.0)
	for i in 10:
		unidade.pos.y += 0.05
		assert_eq(_avancar(), [] as Array[Projetil], "chamada %d" % (i + 1))
	unidade.pos.y += 0.05
	assert_eq(_avancar(), [flecha] as Array[Projetil])


func test_mesmo_id_de_unidade_e_de_inimigo_cada_flecha_vai_no_seu_lado() -> void:
	# A 1ª unidade e o inimigo 1 têm o mesmo id: a flecha em unidade vai para a unidade, em (0,-5).
	var unidade := _unidade(Vector2(0, -5))
	var inimigo := _inimigo(unidade.id, 0.0)
	var flecha := projeteis.lancar_em_unidade(Vector2(0, -15), unidade.id, 10.0, FichaUnidade.Linha.ARQUEIRO, 20.0)
	_avancar()
	Ajuda.assert_vetor(self, flecha.pos, Vector2(0, -14))
	for _i in 9:
		_avancar()
	_aplicar()
	assert_eq(unidade.vida, 90.0)
	assert_eq(inimigo.vida, 100.0)


func test_unidade_morta_no_meio_do_voo_faz_a_flecha_sumir_sem_buscar_outra() -> void:
	var alvo := _unidade(Vector2(0, -5))
	var outra := _unidade(Vector2(0, -6))
	projeteis.lancar_em_unidade(Vector2(0, -15), alvo.id, 10.0, FichaUnidade.Linha.ARQUEIRO, 20.0)
	for _i in 3:
		_avancar()
	alvo.vida = 0.0
	_aplicar()
	combate.resolver_mortes(tropas, inimigos)
	assert_eq(_avancar(), [] as Array[Projetil])
	assert_eq(projeteis.em_voo, [] as Array[Projetil])
	for _i in 10:
		_avancar()
	_aplicar()
	assert_eq(outra.vida, 100.0, "não busca outra unidade")


## N15 (#151): a flecha guarda o ponto atual do alvo, para a tela desenhar sem procurar o alvo.
func test_a_flecha_guarda_o_ponto_atual_do_alvo_a_cada_passo() -> void:
	var alvo := _inimigo(1, 0.0)
	var flecha := projeteis.lancar(Vector2(0, -15), alvo.id, 10.0, Fonte.Tipo.TORRE, 20.0)
	_avancar()
	Ajuda.assert_vetor(self, flecha.ponto_do_alvo, Vector2(0, -25))
	alvo.s = 2.0
	_avancar()
	Ajuda.assert_vetor(self, flecha.ponto_do_alvo, Vector2(0, -23))


func test_a_flecha_em_unidade_guarda_a_posicao_dela() -> void:
	var unidade := _unidade(Vector2(0, -5))
	var flecha := projeteis.lancar_em_unidade(Vector2(0, -15), unidade.id, 10.0, FichaUnidade.Linha.ARQUEIRO, 20.0)
	_avancar()
	Ajuda.assert_vetor(self, flecha.ponto_do_alvo, Vector2(0, -5))
	unidade.pos = Vector2(1, -5)
	_avancar()
	Ajuda.assert_vetor(self, flecha.ponto_do_alvo, Vector2(1, -5))
