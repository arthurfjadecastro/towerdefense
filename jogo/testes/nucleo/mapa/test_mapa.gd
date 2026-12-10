extends GutTest
# Mapa: distâncias, andar e toque (GDD §11.1; desenho do marco, seção 4).

const Fabrica := preload("res://testes/apoio/fabrica.gd")
const Ajuda := preload("res://testes/apoio/ajuda.gd")
const RAIZ_50 := 7.0711

var mapa: Mapa


func before_each() -> void:
	mapa = Mapa.new(Fabrica.fase_de_teste())


func _assert_na_rota(p: Posicao, rota: int, s: float) -> void:
	assert_false(p.esta_no_castelo(), "devia estar numa rota")
	assert_eq(p.rota, rota)
	assert_almost_eq(p.s, s, 0.001)


func test_ponto_de() -> void:
	Ajuda.assert_vetor(self, mapa.ponto_de(Posicao.na_rota(0, 5.0)), Vector2(0, -20))
	Ajuda.assert_vetor(self, mapa.ponto_de(Posicao.no_castelo(Vector2(1, 2))), Vector2(1, 2))


func test_ponto_do_inimigo() -> void:
	var inimigo := Inimigo.new()
	inimigo.rota = 2
	inimigo.s = 20.0
	# Rota 2: (25,-10) → (25,0) → (5,0); em s = 20, 10 u depois da curva.
	Ajuda.assert_vetor(self, mapa.ponto_do(inimigo), Vector2(15, 0))


func test_aproximar_anda_o_passo_em_linha_reta() -> void:
	# De (0,0) a (3,4), a 5 u: um passo de 1 anda (0,6; 0,8).
	Ajuda.assert_vetor(self, Mapa.aproximar(Vector2.ZERO, Vector2(3, 4), 1.0), Vector2(0.6, 0.8))
	assert_false(Mapa.chega_no_passo(Vector2.ZERO, Vector2(3, 4), 1.0))


func test_aproximar_chega_quando_falta_no_maximo_o_passo() -> void:
	assert_true(Mapa.chega_no_passo(Vector2.ZERO, Vector2(3, 4), 5.0))
	assert_eq(Mapa.aproximar(Vector2.ZERO, Vector2(3, 4), 5.0), Vector2(3, 4))
	assert_true(Mapa.chega_no_passo(Vector2(3, 4), Vector2(3, 4), 1.0), "já está lá")
	assert_eq(Mapa.aproximar(Vector2(3, 4), Vector2(3, 4), 1.0), Vector2(3, 4))


func test_aproximar_para_a_uma_distancia() -> void:
	# Parar a 1 de (0,10) vindo de (0,0) com passo 9: chega e fica em (0,9).
	assert_true(Mapa.chega_no_passo(Vector2.ZERO, Vector2(0, 10), 9.0, 1.0))
	Ajuda.assert_vetor(self, Mapa.aproximar(Vector2.ZERO, Vector2(0, 10), 9.0, 1.0), Vector2(0, 9))
	# Já a 1 ou menos: não se mexe.
	assert_eq(Mapa.aproximar(Vector2(0, 9.5), Vector2(0, 10), 1.0, 1.0), Vector2(0, 9.5))


func test_distancia_reta() -> void:
	var d := mapa.distancia_reta(Posicao.na_rota(0, 20.0), Posicao.na_rota(1, 20.0))
	assert_almost_eq(d, RAIZ_50, 0.001)


func test_distancia_a_pe_na_mesma_rota_nos_dois_sentidos() -> void:
	var a := Posicao.na_rota(0, 3.0)
	var b := Posicao.na_rota(0, 18.0)
	assert_almost_eq(mapa.distancia_a_pe(a, b), 15.0, 0.001)
	assert_almost_eq(mapa.distancia_a_pe(b, a), 15.0, 0.001)


func test_distancia_a_pe_entre_rotas_atravessa_o_castelo() -> void:
	var d := mapa.distancia_a_pe(Posicao.na_rota(0, 18.0), Posicao.na_rota(1, 15.0))
	assert_almost_eq(d, 2.0 + RAIZ_50 + 5.0, 0.001)


func test_distancia_a_pe_nunca_corta_caminho() -> void:
	var a := Posicao.na_rota(0, 0.0)
	var b := Posicao.na_rota(1, 0.0)
	assert_almost_eq(mapa.distancia_a_pe(a, b), 47.0711, 0.001)
	assert_gt(mapa.distancia_a_pe(a, b), mapa.distancia_reta(a, b))


func test_distancia_a_pe_rota_e_castelo() -> void:
	var d := mapa.distancia_a_pe(Posicao.na_rota(0, 18.0), Posicao.no_castelo(Vector2(3, 0)))
	assert_almost_eq(d, 7.8310, 0.001)


func test_distancia_a_pe_dentro_do_castelo_e_reta() -> void:
	var d := mapa.distancia_a_pe(Posicao.no_castelo(Vector2(-2, 0)), Posicao.no_castelo(Vector2(2, 0)))
	assert_almost_eq(d, 4.0, 0.001)


func test_fim_da_rota_e_o_mesmo_lugar_que_o_castelo_ali() -> void:
	var d := mapa.distancia_a_pe(Posicao.na_rota(0, 20.0), Posicao.no_castelo(Vector2(0, -5)))
	assert_almost_eq(d, 0.0, 0.001)


func test_andar_para_a_frente_na_rota() -> void:
	_assert_na_rota(mapa.andar(Posicao.na_rota(0, 3.0), Posicao.na_rota(0, 18.0), 5.0), 0, 8.0)


func test_andar_para_tras_na_rota() -> void:
	_assert_na_rota(mapa.andar(Posicao.na_rota(0, 18.0), Posicao.na_rota(0, 3.0), 5.0), 0, 13.0)


func test_andar_nao_passa_do_destino() -> void:
	_assert_na_rota(mapa.andar(Posicao.na_rota(0, 3.0), Posicao.na_rota(0, 18.0), 100.0), 0, 18.0)


func test_andar_distancia_zero_ou_negativa_fica_onde_esta() -> void:
	_assert_na_rota(mapa.andar(Posicao.na_rota(0, 3.0), Posicao.na_rota(0, 18.0), 0.0), 0, 3.0)
	_assert_na_rota(mapa.andar(Posicao.na_rota(0, 3.0), Posicao.na_rota(0, 18.0), -2.0), 0, 3.0)


func test_andar_entra_no_castelo() -> void:
	var p := mapa.andar(Posicao.na_rota(0, 18.0), Posicao.na_rota(1, 15.0), 4.0)
	assert_true(p.esta_no_castelo())
	Ajuda.assert_vetor(self, mapa.ponto_de(p), Vector2(-1.4142, -3.5858))


func test_andar_sobe_a_outra_rota() -> void:
	var p := mapa.andar(Posicao.na_rota(0, 18.0), Posicao.na_rota(1, 15.0), 11.0711)
	_assert_na_rota(p, 1, 18.0)


func test_andar_chega() -> void:
	_assert_na_rota(mapa.andar(Posicao.na_rota(0, 18.0), Posicao.na_rota(1, 15.0), 20.0), 1, 15.0)


func test_andar_do_castelo_para_a_rota() -> void:
	var p := mapa.andar(Posicao.no_castelo(Vector2(3, 0)), Posicao.na_rota(0, 10.0), 9.8310)
	_assert_na_rota(p, 0, 16.0)


func test_andar_da_rota_para_o_castelo() -> void:
	var de := Posicao.na_rota(0, 18.0)
	var para := Posicao.no_castelo(Vector2(3, 0))
	Ajuda.assert_vetor(self, mapa.ponto_de(mapa.andar(de, para, 2.0)), Vector2(0, -5))
	Ajuda.assert_vetor(self, mapa.ponto_de(mapa.andar(de, para, 7.8310)), Vector2(3, 0))
	Ajuda.assert_vetor(self, mapa.ponto_de(mapa.andar(de, para, 50.0)), Vector2(3, 0))


func test_andar_dentro_do_castelo() -> void:
	var p := mapa.andar(Posicao.no_castelo(Vector2(-2, 0)), Posicao.no_castelo(Vector2(2, 0)), 1.0)
	Ajuda.assert_vetor(self, mapa.ponto_de(p), Vector2(-1, 0))


func test_andar_nao_altera_as_posicoes_recebidas() -> void:
	var de := Posicao.na_rota(0, 18.0)
	var para := Posicao.no_castelo(Vector2(3, 0))
	mapa.andar(de, para, 4.0)
	assert_eq(de.rota, 0)
	assert_almost_eq(de.s, 18.0, 0.001)
	assert_true(para.esta_no_castelo())
	Ajuda.assert_vetor(self, para.ponto, Vector2(3, 0))
	var de2 := Posicao.na_rota(0, 18.0)
	var para2 := Posicao.na_rota(1, 15.0)
	mapa.andar(de2, para2, 100.0)
	assert_eq(de2.rota, 0)
	assert_almost_eq(de2.s, 18.0, 0.001)
	assert_eq(para2.rota, 1)
	assert_almost_eq(para2.s, 15.0, 0.001)


func test_andar_e_coerente_com_a_distancia_a_pe() -> void:
	var pares: Array = [
		[Posicao.na_rota(0, 3.0), Posicao.na_rota(0, 18.0)],
		[Posicao.na_rota(0, 18.0), Posicao.na_rota(0, 3.0)],
		[Posicao.na_rota(0, 18.0), Posicao.na_rota(1, 15.0)],
		[Posicao.na_rota(0, 0.0), Posicao.na_rota(2, 30.0)],
		[Posicao.no_castelo(Vector2(3, 0)), Posicao.na_rota(0, 10.0)],
		[Posicao.na_rota(0, 18.0), Posicao.no_castelo(Vector2(3, 0))],
		[Posicao.no_castelo(Vector2(-2, 0)), Posicao.no_castelo(Vector2(2, 0))],
	]
	for par in pares:
		var de: Posicao = par[0]
		var para: Posicao = par[1]
		var total := mapa.distancia_a_pe(de, para)
		for d in [1.0, 3.0, 6.0, 9.0]:
			if d > total:
				continue
			var restante := mapa.distancia_a_pe(mapa.andar(de, para, d), para)
			assert_almost_eq(restante, total - d, 0.001, "d=%s de %s,%s" % [d, de.rota, para.rota])


func test_toque_dentro_do_circulo_e_o_proprio_ponto_no_castelo() -> void:
	var p := mapa.posicao_mais_proxima(Vector2(1, 1))
	assert_true(p.esta_no_castelo())
	Ajuda.assert_vetor(self, p.ponto, Vector2(1, 1))


func test_toque_fora_vai_para_a_rota_mais_perto() -> void:
	_assert_na_rota(mapa.posicao_mais_proxima(Vector2(2, -15)), 0, 10.0)
	_assert_na_rota(mapa.posicao_mais_proxima(Vector2(-40, 3)), 1, 0.0)


func test_toque_na_borda_do_circulo() -> void:
	Ajuda.assert_vetor(self, mapa.ponto_de(mapa.posicao_mais_proxima(Vector2(0, -5))), Vector2(0, -5))


func test_toque_fora_mais_perto_da_borda_que_de_qualquer_rota() -> void:
	var p := mapa.posicao_mais_proxima(Vector2(4, 4))
	assert_true(p.esta_no_castelo())
	Ajuda.assert_vetor(self, p.ponto, Vector2(3.5355, 3.5355))


func test_problemas_da_fase_de_teste_vazio() -> void:
	assert_eq(mapa.problemas().size(), 0)


func test_problemas_fim_fora_da_borda() -> void:
	var f := Fabrica.fase_de_teste()
	f.rotas[0] = PackedVector2Array([Vector2(0, -25), Vector2(0, -8)])
	var msgs := Mapa.new(f).problemas()
	assert_eq(msgs.size(), 1)
	assert_string_contains(msgs[0], "rota 0")


func test_problemas_rota_de_um_ponto_so() -> void:
	var f := Fabrica.fase_de_teste()
	f.rotas[1] = PackedVector2Array([Vector2(-5, 0)])
	var msgs := Mapa.new(f).problemas()
	assert_gt(msgs.size(), 0)
	assert_string_contains(msgs[0], "rota")


func test_problemas_sem_rotas() -> void:
	var f := Fabrica.fase_de_teste()
	f.rotas = []
	assert_eq(Mapa.new(f).problemas().size(), 1)


func test_problemas_raio_zero() -> void:
	var f := Fabrica.fase_de_teste()
	f.raio_do_castelo = 0.0
	assert_gt(Mapa.new(f).problemas().size(), 0)


func test_problemas_velocidade_base_zero() -> void:
	var f := Fabrica.fase_de_teste()
	f.velocidade_base = 0.0
	assert_gt(Mapa.new(f).problemas().size(), 0)


func test_problemas_dois_fins_juntos_citam_as_duas_rotas() -> void:
	var f := Fabrica.fase_de_teste()
	f.rotas[1] = PackedVector2Array([Vector2(-25, 0), Vector2(0, -5)])
	var msgs := Mapa.new(f).problemas()
	assert_eq(msgs.size(), 1)
	assert_string_contains(msgs[0], "rota 0")
	assert_string_contains(msgs[0], "rota 1")


# #202: os pontos de torre ficam junto à borda da rota. O mapa acusa o ponto que fica fora dos
# limites, dentro da área do castelo (com a folga do disco do ponto, 1,5 u), a menos de 3,5 u do
# caminho de uma rota (o eixo dela ou a travessia até o portão) ou a menos de 3 u de outro ponto. A
# fábrica: castelo de raio 5 em volta de (0, 0), rotas pelos eixos, limites de -30 a 30 em x e de -30
# a 10 em y, pontos (-10, -10) e (10, -10).

## As mensagens que falam do ponto de torre `indice`.
func _problemas_do_ponto(f: FichaFase, indice: int) -> Array:
	var texto := "ponto de torre %d " % indice
	return Array(Mapa.new(f).problemas()).filter(func(m: String) -> bool: return m.contains(texto))


func test_ponto_de_torre_em_cima_da_rota_e_problema() -> void:
	var f := Fabrica.fase_de_teste()
	f.pontos_de_torre[0] = Vector2(0, -15)
	var msgs := Mapa.new(f).problemas()
	assert_eq(msgs.size(), 1, str(msgs))
	assert_eq(_problemas_do_ponto(f, 0).size(), 1, str(msgs))
	if msgs.size() == 1:
		assert_string_contains(msgs[0], "rota 0")


func test_ponto_de_torre_a_menos_de_3_5_do_eixo_e_problema_e_a_3_5_nao() -> void:
	var f := Fabrica.fase_de_teste()
	f.pontos_de_torre[0] = Vector2(-3.49, -15)
	assert_eq(_problemas_do_ponto(f, 0).size(), 1, "a 3,49 u do eixo da rota 0")
	f.pontos_de_torre[0] = Vector2(-3.5, -15)
	assert_eq(Mapa.new(f).problemas(), PackedStringArray(), "a 3,5 u do eixo vale")


func test_ponto_de_torre_perto_da_travessia_ate_o_portao_e_problema() -> void:
	# Com o portão perto do arco, em (0; 4,9), a travessia das três rotas chega a 3,1 u de (0, 8): o
	# ponto fica longe do eixo de toda rota (9,4 u ou mais) e fora da área do castelo (8 u do centro).
	var f := Fabrica.fase_de_teste()
	f.pontos_de_torre[0] = Vector2(0, 8)
	assert_eq(Mapa.new(f).problemas(), PackedStringArray(), "com o portão no centro, o ponto vale")
	f.centro_do_castelo = Vector2(0, 0)
	f.portao = Vector2(0, 4.9)
	var msgs := _problemas_do_ponto(f, 0)
	assert_eq(msgs.size(), 3, "uma por travessia: %s" % [msgs])
	assert_eq(Array(Mapa.new(f).problemas()).size(), 3, "e nenhum outro problema")
	for msg: String in msgs:
		assert_string_contains(msg, "travessia")


func test_ponto_de_torre_dentro_da_area_do_castelo_e_problema() -> void:
	# A 5,94 u do centro: fora do raio 5, mas dentro da folga de 1,5 u do disco do ponto.
	var f := Fabrica.fase_de_teste()
	f.pontos_de_torre[0] = Vector2(-4.2, -4.2)
	var msgs := Mapa.new(f).problemas()
	assert_eq(msgs.size(), 1, str(msgs))
	assert_eq(_problemas_do_ponto(f, 0).size(), 1, str(msgs))
	if msgs.size() == 1:
		assert_string_contains(msgs[0], "castelo")


func test_ponto_de_torre_fora_dos_limites_e_problema() -> void:
	var f := Fabrica.fase_de_teste()
	f.pontos_de_torre[1] = Vector2(10, -31)
	var msgs := Mapa.new(f).problemas()
	assert_eq(msgs.size(), 1, str(msgs))
	assert_eq(_problemas_do_ponto(f, 1).size(), 1, str(msgs))
	if msgs.size() == 1:
		assert_string_contains(msgs[0], "limites")


func test_ponto_de_torre_colado_em_outro_ponto_e_problema() -> void:
	var f := Fabrica.fase_de_teste()
	f.pontos_de_torre[1] = Vector2(-12, -12)
	var msgs := Mapa.new(f).problemas()
	assert_eq(msgs.size(), 1, str(msgs))
	assert_eq(_problemas_do_ponto(f, 1).size(), 1, str(msgs))
	if msgs.size() == 1:
		assert_string_contains(msgs[0], "ponto de torre 0")


func test_pontos_validos_nao_dao_problema() -> void:
	var f := Fabrica.fase_de_teste()
	# 6,65 u do centro do castelo (a folga pede 6,5), 4,7 u dos eixos e a 3,05 u um do outro.
	f.pontos_de_torre = PackedVector2Array([Vector2(-4.7, -4.7), Vector2(-4.7, -7.75), Vector2(10, -10)])
	assert_eq(Mapa.new(f).problemas(), PackedStringArray())
	assert_eq(Mapa.new(_fase_em_meia_lua()).problemas(), PackedStringArray(), "e os da meia-lua")


func test_s_alem_do_fim_vale_a_ponta_na_distancia_a_pe() -> void:
	var d := mapa.distancia_a_pe(Posicao.na_rota(0, 25.0), Posicao.no_castelo(Vector2(0, -5)))
	assert_almost_eq(d, 0.0, 0.001)


func test_s_negativo_vale_a_ponta_na_distancia_a_pe() -> void:
	var d := mapa.distancia_a_pe(Posicao.na_rota(0, -3.0), Posicao.na_rota(0, 0.0))
	assert_almost_eq(d, 0.0, 0.001)


func test_andar_com_s_alem_do_fim_e_igual_a_andar_do_fim() -> void:
	var fora := mapa.andar(Posicao.na_rota(0, 25.0), Posicao.na_rota(1, 15.0), 3.0)
	var do_fim := mapa.andar(Posicao.na_rota(0, 20.0), Posicao.na_rota(1, 15.0), 3.0)
	assert_eq(fora.esta_no_castelo(), do_fim.esta_no_castelo())
	Ajuda.assert_vetor(self, mapa.ponto_de(fora), mapa.ponto_de(do_fim))


func test_andar_com_s_negativo_comeca_do_inicio() -> void:
	_assert_na_rota(mapa.andar(Posicao.na_rota(0, -3.0), Posicao.na_rota(0, 10.0), 4.0), 0, 4.0)


func test_toque_empatado_entre_borda_e_rota_fica_com_a_rota() -> void:
	# (3,125, -7,5) está a 3,125 da rota 0 e a 3,125 da borda: empate exato.
	_assert_na_rota(mapa.posicao_mais_proxima(Vector2(3.125, -7.5)), 0, 17.5)


func test_andar_com_origem_igual_ao_destino_fica_no_lugar() -> void:
	_assert_na_rota(mapa.andar(Posicao.na_rota(0, 7.0), Posicao.na_rota(0, 7.0), 4.0), 0, 7.0)


func test_andar_ate_o_fim_exato_de_outra_rota() -> void:
	var p := mapa.andar(Posicao.na_rota(0, 18.0), Posicao.na_rota(1, 20.0), 50.0)
	Ajuda.assert_vetor(self, mapa.ponto_de(p), Vector2(-5, 0))


func test_andar_castelo_para_castelo_com_destino_na_borda() -> void:
	var p := mapa.andar(Posicao.no_castelo(Vector2(0, 0)), Posicao.no_castelo(Vector2(5, 0)), 2.0)
	Ajuda.assert_vetor(self, mapa.ponto_de(p), Vector2(2, 0))


func _assert_caminho(de: Posicao, para: Posicao, esperado: Array) -> void:
	var pontos := mapa.caminho(de, para)
	Ajuda.assert_pontos(self, pontos, esperado)
	var comprimento := 0.0
	for i in range(1, pontos.size()):
		comprimento += pontos[i - 1].distance_to(pontos[i])
	assert_almost_eq(comprimento, mapa.distancia_a_pe(de, para), 0.001, "o comprimento da linha é a distância a pé")


func test_caminho_na_mesma_rota_reta() -> void:
	_assert_caminho(Posicao.na_rota(0, 3.0), Posicao.na_rota(0, 18.0), [Vector2(0, -22), Vector2(0, -7)])


func test_caminho_na_mesma_rota_passa_pelo_vertice_nos_dois_sentidos() -> void:
	_assert_caminho(Posicao.na_rota(2, 5.0), Posicao.na_rota(2, 20.0), [Vector2(25, -5), Vector2(25, 0), Vector2(15, 0)])
	_assert_caminho(Posicao.na_rota(2, 20.0), Posicao.na_rota(2, 5.0), [Vector2(15, 0), Vector2(25, 0), Vector2(25, -5)])


func test_caminho_entre_rotas_atravessa_o_castelo() -> void:
	_assert_caminho(Posicao.na_rota(0, 18.0), Posicao.na_rota(1, 15.0),
			[Vector2(0, -7), Vector2(0, -5), Vector2(-5, 0), Vector2(-10, 0)])


func test_caminho_entre_rotas_passa_pelos_vertices_das_duas() -> void:
	_assert_caminho(Posicao.na_rota(2, 5.0), Posicao.na_rota(1, 15.0),
			[Vector2(25, -5), Vector2(25, 0), Vector2(5, 0), Vector2(-5, 0), Vector2(-10, 0)])


func test_caminho_do_castelo_para_a_rota() -> void:
	_assert_caminho(Posicao.no_castelo(Vector2(3, 0)), Posicao.na_rota(0, 10.0),
			[Vector2(3, 0), Vector2(0, -5), Vector2(0, -15)])


func test_caminho_da_rota_para_o_castelo() -> void:
	_assert_caminho(Posicao.na_rota(0, 18.0), Posicao.no_castelo(Vector2(3, 0)),
			[Vector2(0, -7), Vector2(0, -5), Vector2(3, 0)])


func test_caminho_dentro_do_castelo() -> void:
	_assert_caminho(Posicao.no_castelo(Vector2(-2, 0)), Posicao.no_castelo(Vector2(2, 0)), [Vector2(-2, 0), Vector2(2, 0)])


func test_caminho_com_origem_igual_ao_destino_e_um_ponto_so() -> void:
	_assert_caminho(Posicao.na_rota(0, 18.0), Posicao.na_rota(0, 18.0), [Vector2(0, -7)])
	_assert_caminho(Posicao.no_castelo(Vector2(1, 1)), Posicao.no_castelo(Vector2(1, 1)), [Vector2(1, 1)])


func test_caminho_do_fim_da_rota_nao_repete_o_ponto() -> void:
	_assert_caminho(Posicao.na_rota(0, 20.0), Posicao.na_rota(1, 20.0), [Vector2(0, -5), Vector2(-5, 0)])


# N12 (#130, decisão #83): o caminho do inimigo é a rota mais a travessia do castelo até o portão.
func _inimigo_em(rota: int, s: float) -> Inimigo:
	var inimigo := Inimigo.new()
	inimigo.rota = rota
	inimigo.s = s
	return inimigo


func test_comprimento_ate_o_portao_soma_a_travessia() -> void:
	# Rota 0: 20 u + 5 u do fim (0,-5) ao portão (0,0). Rota 2: 30 u + 5 u do fim (5,0) ao portão.
	assert_almost_eq(mapa.comprimento_ate_o_portao(0), 25.0, 0.001)
	assert_almost_eq(mapa.comprimento_ate_o_portao(1), 25.0, 0.001)
	assert_almost_eq(mapa.comprimento_ate_o_portao(2), 35.0, 0.001)


func test_falta_para_o_portao() -> void:
	assert_almost_eq(mapa.falta_para_o_portao(_inimigo_em(0, 0.0)), 25.0, 0.001)
	assert_almost_eq(mapa.falta_para_o_portao(_inimigo_em(0, 20.0)), 5.0, 0.001, "no fim da rota ainda falta a travessia")
	assert_almost_eq(mapa.falta_para_o_portao(_inimigo_em(2, 32.0)), 3.0, 0.001)
	assert_almost_eq(mapa.falta_para_o_portao(_inimigo_em(0, 25.0)), 0.0, 0.001)


func test_ponto_do_na_travessia() -> void:
	Ajuda.assert_vetor(self, mapa.ponto_do(_inimigo_em(0, 22.0)), Vector2(0, -3))
	Ajuda.assert_vetor(self, mapa.ponto_do(_inimigo_em(0, 25.0)), Vector2(0, 0))
	Ajuda.assert_vetor(self, mapa.ponto_do(_inimigo_em(2, 33.0)), Vector2(2, 0))


func test_ponto_do_nao_passa_do_portao() -> void:
	Ajuda.assert_vetor(self, mapa.ponto_do(_inimigo_em(0, 40.0)), Vector2(0, 0))


func test_posicao_do_na_rota_e_no_castelo() -> void:
	_assert_na_rota(mapa.posicao_do(_inimigo_em(0, 10.0)), 0, 10.0)
	_assert_na_rota(mapa.posicao_do(_inimigo_em(0, 20.0)), 0, 20.0)
	var dentro := mapa.posicao_do(_inimigo_em(0, 22.0))
	assert_true(dentro.esta_no_castelo())
	Ajuda.assert_vetor(self, dentro.ponto, Vector2(0, -3))


func test_ponto_no_caminho_vale_na_rota_e_na_travessia() -> void:
	Ajuda.assert_vetor(self, mapa.ponto_no_caminho(0, 5.0), Vector2(0, -20))
	Ajuda.assert_vetor(self, mapa.ponto_no_caminho(0, 22.0), Vector2(0, -3))
	Ajuda.assert_vetor(self, mapa.ponto_no_caminho(2, 33.0), Vector2(2, 0))
	Ajuda.assert_vetor(self, mapa.ponto_no_caminho(2, 99.0), Vector2(0, 0))


func test_direcao_no_caminho_segue_a_rota_e_depois_a_travessia() -> void:
	Ajuda.assert_vetor(self, mapa.direcao_no_caminho(0, 5.0), Vector2(0, 1))
	Ajuda.assert_vetor(self, mapa.direcao_no_caminho(1, 21.0), Vector2(1, 0))
	Ajuda.assert_vetor(self, mapa.direcao_no_caminho(2, 5.0), Vector2(0, 1))
	Ajuda.assert_vetor(self, mapa.direcao_no_caminho(2, 12.0), Vector2(-1, 0))
	Ajuda.assert_vetor(self, mapa.direcao_no_caminho(2, 33.0), Vector2(-1, 0))


# N15 (#151): o ponto do caminho do inimigo é medido uma vez e guardado nele, até o `s` (ou a rota)
# mudar; quem muda o `s` por fora (um teste, a tela no modo de carga) não precisa avisar ninguém.
func test_ponto_no_caminho_do_inimigo_e_o_do_s_dele_mesmo_fora_do_caminho() -> void:
	var inimigo := _inimigo_em(0, 5.0)
	Ajuda.assert_vetor(self, mapa.ponto_no_caminho_do(inimigo), Vector2(0, -20))
	inimigo.fora_da_rota = true
	inimigo.pos = Vector2(3, -20)
	Ajuda.assert_vetor(self, mapa.ponto_no_caminho_do(inimigo), Vector2(0, -20))
	Ajuda.assert_vetor(self, mapa.ponto_do(inimigo), Vector2(3, -20))


func test_o_ponto_guardado_acompanha_o_s_e_a_rota() -> void:
	var inimigo := _inimigo_em(0, 5.0)
	Ajuda.assert_vetor(self, mapa.ponto_do(inimigo), Vector2(0, -20))
	inimigo.s = 22.0
	Ajuda.assert_vetor(self, mapa.ponto_do(inimigo), Vector2(0, -3))
	inimigo.rota = 2
	inimigo.s = 20.0
	Ajuda.assert_vetor(self, mapa.ponto_do(inimigo), Vector2(15, 0))
	Ajuda.assert_vetor(self, mapa.ponto_no_caminho_do(inimigo), Vector2(15, 0))


func test_o_ponto_guardado_acompanha_a_troca_so_de_rota() -> void:
	var inimigo := _inimigo_em(0, 5.0)
	Ajuda.assert_vetor(self, mapa.ponto_do(inimigo), Vector2(0, -20))
	inimigo.rota = 1
	Ajuda.assert_vetor(self, mapa.ponto_do(inimigo), Vector2(-20, 0))


# #201: a área do castelo tem centro próprio. É o círculo de raio em volta do centro, cortado pelos
# limites do mapa. O mapa de teste é a meia-lua da praia em miniatura: limites de -20 a 20 em x e de
# 0 a 40 em y, centro (0, 40) na borda de baixo, raio 20, portão (0, 31) e três rotas que terminam no
# arco. Os pontos de torre da fábrica ficariam fora destes limites (#202): aqui, dois entre as rotas.
func _fase_em_meia_lua() -> FichaFase:
	var f := Fabrica.fase_de_teste()
	f.limites = Rect2(-20, 0, 40, 40)
	f.pontos_de_torre = PackedVector2Array([Vector2(-8, 8), Vector2(8, 8)])
	f.portao = Vector2(0, 31)
	f.centro_do_castelo = Vector2(0, 40)
	f.raio_do_castelo = 20.0
	f.rotas = [
		PackedVector2Array([Vector2(-20, 5), Vector2(-12, 24)]),
		PackedVector2Array([Vector2(0, 0), Vector2(0, 20)]),
		PackedVector2Array([Vector2(20, 5), Vector2(12, 24)]),
	]
	return f


func test_meia_lua_o_mapa_guarda_centro_e_limites() -> void:
	var meia_lua := Mapa.new(_fase_em_meia_lua())
	assert_eq(meia_lua.centro_do_castelo, Vector2(0, 40))
	assert_eq(meia_lua.portao, Vector2(0, 31))
	assert_eq(meia_lua.limites, Rect2(-20, 0, 40, 40))


func test_meia_lua_dentro_do_castelo() -> void:
	var meia_lua := Mapa.new(_fase_em_meia_lua())
	assert_true(meia_lua.dentro_do_castelo(Vector2(0, 31)), "o portão")
	assert_true(meia_lua.dentro_do_castelo(Vector2(19, 39)), "um canto da meia-lua")
	assert_true(meia_lua.dentro_do_castelo(Vector2(0, 20)), "na borda do arco")
	assert_false(meia_lua.dentro_do_castelo(Vector2(0, 19.9)), "logo fora do arco")
	assert_false(meia_lua.dentro_do_castelo(Vector2(0, 41)), "dentro do raio, fora dos limites")
	assert_false(meia_lua.dentro_do_castelo(Vector2(-20.5, 39)), "dentro do raio, fora da lateral")


func test_sem_centro_o_castelo_e_o_circulo_em_volta_do_portao() -> void:
	assert_eq(mapa.centro_do_castelo, mapa.portao)
	assert_true(mapa.dentro_do_castelo(Vector2(0, 5)), "na borda")
	assert_true(mapa.dentro_do_castelo(Vector2(-3, -4)), "na borda")
	assert_false(mapa.dentro_do_castelo(Vector2(0, 5.1)), "logo fora")


func test_sem_centro_o_centro_acompanha_o_portao() -> void:
	var f := Fabrica.fase_de_teste()
	f.portao = Vector2(3, 4)
	assert_false(f.tem_centro_do_castelo)
	assert_eq(Mapa.new(f).centro_do_castelo, Vector2(3, 4))


func test_centro_informado_em_zero_continua_informado() -> void:
	# O (0, 0) é o valor padrão do campo: dar o valor é que diz que ele foi informado.
	var f := Fabrica.fase_de_teste()
	f.portao = Vector2(0, -2)
	f.centro_do_castelo = Vector2.ZERO
	assert_true(f.tem_centro_do_castelo)
	assert_eq(Mapa.new(f).centro_do_castelo, Vector2.ZERO)


## Longe das laterais (a mais de `Mapa.margem_das_laterais`, 3 u): o próprio ponto. Perto delas, ver
## `test_meia_lua_toque_perto_da_lateral_para_a_margem_das_laterais`.
func test_meia_lua_toque_dentro_e_o_proprio_ponto() -> void:
	var meia_lua := Mapa.new(_fase_em_meia_lua())
	for ponto in [Vector2(0, 31), Vector2(17, 39), Vector2(-17, 39), Vector2(-10, 35), Vector2(0, 40)]:
		var p := meia_lua.posicao_mais_proxima(ponto)
		assert_true(p.esta_no_castelo(), "%s no castelo" % ponto)
		Ajuda.assert_vetor(self, p.ponto, ponto)


func test_meia_lua_toque_fora_longe_das_rotas_vai_para_o_arco() -> void:
	var meia_lua := Mapa.new(_fase_em_meia_lua())
	var toque := Vector2(19.5, 25)
	var p := meia_lua.posicao_mais_proxima(toque)
	assert_true(p.esta_no_castelo())
	assert_almost_eq(p.ponto.distance_to(Vector2(0, 40)), 20.0, 0.001, "no arco")
	Ajuda.assert_vetor(self, p.ponto, Vector2(0, 40) + (toque - Vector2(0, 40)).normalized() * 20.0)
	assert_true(meia_lua.nos_limites(p.ponto), "dentro dos limites")
	assert_true(meia_lua.dentro_do_castelo(p.ponto))


func test_meia_lua_toque_fora_mais_perto_da_rota_vai_para_a_rota() -> void:
	var meia_lua := Mapa.new(_fase_em_meia_lua())
	_assert_na_rota(meia_lua.posicao_mais_proxima(Vector2(1, 8)), 1, 8.0)


func test_meia_lua_toque_abaixo_dos_limites_nunca_sai_deles() -> void:
	var meia_lua := Mapa.new(_fase_em_meia_lua())
	for toque in [Vector2(0, 41), Vector2(5, 45), Vector2(25, 50), Vector2(-19, 60), Vector2(-30, 40)]:
		var p := meia_lua.posicao_mais_proxima(toque)
		assert_true(p.esta_no_castelo(), "%s no castelo" % toque)
		assert_lte(p.ponto.y, 40.0, "%s não passa de y = 40" % toque)
		assert_true(meia_lua.nos_limites(p.ponto), "%s dentro dos limites: %s" % [toque, p.ponto])
		assert_true(meia_lua.dentro_do_castelo(p.ponto), "%s cai dentro do castelo: %s" % [toque, p.ponto])
	Ajuda.assert_vetor(self, meia_lua.posicao_mais_proxima(Vector2(5, 45)).ponto, Vector2(5, 40))


func test_meia_lua_caminho_do_inimigo_e_a_rota_mais_a_reta_ate_o_portao() -> void:
	var meia_lua := Mapa.new(_fase_em_meia_lua())
	assert_almost_eq(meia_lua.comprimento_ate_o_portao(1), 20.0 + 11.0, 0.0001)
	Ajuda.assert_vetor(self, meia_lua.ponto_no_caminho(1, 31.0), Vector2(0, 31))


func test_meia_lua_sem_problemas() -> void:
	assert_eq(Mapa.new(_fase_em_meia_lua()).problemas(), PackedStringArray())


func test_meia_lua_problema_fim_de_rota_fora_do_arco() -> void:
	var f := _fase_em_meia_lua()
	f.rotas[1] = PackedVector2Array([Vector2(0, 0), Vector2(0, 19.9)])
	var msgs := Mapa.new(f).problemas()
	assert_eq(msgs.size(), 1)
	assert_string_contains(msgs[0], "rota 1")


func test_meia_lua_fim_de_rota_dentro_da_tolerancia_nao_e_problema() -> void:
	var f := _fase_em_meia_lua()
	f.rotas[1] = PackedVector2Array([Vector2(0, 0), Vector2(0, 20.04)])
	assert_eq(Mapa.new(f).problemas(), PackedStringArray())


func test_meia_lua_problema_portao_fora_do_castelo() -> void:
	for portao in [Vector2(0, 10), Vector2(0, 41)]:
		var f := _fase_em_meia_lua()
		f.portao = portao
		var msgs := Mapa.new(f).problemas()
		assert_eq(msgs.size(), 1, "portão em %s" % portao)
		if msgs.size() == 1:
			assert_string_contains(msgs[0], "portão")


func test_sem_centro_nao_acusa_nada_novo() -> void:
	var f := Fabrica.fase_de_teste()
	assert_false(f.tem_centro_do_castelo)
	assert_eq(Mapa.new(f).problemas(), PackedStringArray())


func test_meia_lua_problema_centro_fora_dos_limites() -> void:
	# Na borda vale (é a meia-lua); fora, o encaixe na borda do castelo deixaria de valer.
	var f := _fase_em_meia_lua()
	f.centro_do_castelo = Vector2(0, 40.5)
	var msgs := Mapa.new(f).problemas()
	assert_eq(Array(msgs).filter(func(m: String) -> bool: return m.contains("centro")).size(), 1, str(msgs))


# #201, revisão da Tarefa 1: a tropa mandada para perto da lateral da meia-lua ficava com unidades fora
# do mapa (o bloco de 5 tem 5 u de largura). Dentro do castelo, o ponto é encaixado a
# `Mapa.margem_das_laterais` das laterais dos limites: meia largura da vaga (5,5 u: o bloco mais folga)
# mais a folga `Mapa.FOLGA_DAS_LATERAIS` (0,25 u), 3,0 u. A área do castelo não muda: o toque ali
# continua aceito.

func test_a_margem_das_laterais_e_meia_vaga_mais_a_folga() -> void:
	var f := _fase_em_meia_lua()
	assert_almost_eq(Mapa.FOLGA_DAS_LATERAIS, 0.25, 0.0001)
	assert_almost_eq(Mapa.new(f).margem_das_laterais, Formacao.new(f).meia_largura_da_vaga() + 0.25, 0.0001)
	assert_almost_eq(Mapa.new(f).margem_das_laterais, 3.0, 0.0001)


func test_meia_lua_toque_perto_da_lateral_para_a_margem_das_laterais() -> void:
	var meia_lua := Mapa.new(_fase_em_meia_lua())
	var margem := meia_lua.margem_das_laterais
	for caso in [[Vector2(19, 39), Vector2(20 - margem, 39)], [Vector2(-19, 39), Vector2(-20 + margem, 39)],
			[Vector2(20, 40), Vector2(20 - margem, 40)], [Vector2(-18, 35), Vector2(-20 + margem, 35)]]:
		var toque: Vector2 = caso[0]
		assert_true(meia_lua.dentro_do_castelo(toque), "%s continua sendo castelo" % toque)
		var p := meia_lua.posicao_mais_proxima(toque)
		assert_true(p.esta_no_castelo(), "%s no castelo" % toque)
		Ajuda.assert_vetor(self, p.ponto, caso[1])


## O toque fora do castelo que cai na borda perto da lateral (aceito pela folga do toque na tela) também.
func test_meia_lua_borda_perto_da_lateral_tambem_para_a_margem_das_laterais() -> void:
	var meia_lua := Mapa.new(_fase_em_meia_lua())
	for toque in [Vector2(21, 39), Vector2(-21.5, 38), Vector2(25, 50), Vector2(-30, 40)]:
		var p := meia_lua.posicao_mais_proxima(toque)
		assert_true(p.esta_no_castelo(), "%s no castelo" % toque)
		assert_almost_eq(absf(p.ponto.x), 20 - meia_lua.margem_das_laterais, 0.0001, "%s para a uma margem da lateral: %s" % [toque, p.ponto])
		assert_true(meia_lua.dentro_do_castelo(p.ponto), "%s cai dentro do castelo: %s" % [toque, p.ponto])


func test_com_a_fabrica_a_margem_das_laterais_nao_muda_nada() -> void:
	# Limites de -30 a 30 em x e castelo de raio 5 em volta de (0, 0): nenhum ponto do castelo fica
	# a menos de 3 u de uma lateral.
	for ponto in [Vector2(5, 0), Vector2(-5, 0), Vector2(-3, -4), Vector2(3, 4), Vector2(0, 0)]:
		var p := mapa.posicao_mais_proxima(ponto)
		assert_true(p.esta_no_castelo(), "%s no castelo" % ponto)
		Ajuda.assert_vetor(self, p.ponto, ponto)
	var borda := mapa.posicao_mais_proxima(Vector2(4, 4))
	Ajuda.assert_vetor(self, borda.ponto, Vector2(4, 4).normalized() * 5.0)


func _todas_nos_limites(tropa: Tropa, meia_lua: Mapa) -> bool:
	for unidade in tropa.unidades:
		if not meia_lua.nos_limites(unidade.pos):
			return false
	return true


## A tropa de 10 mandada para cada canto anda até lá com todas as unidades dentro dos limites, em
## todo passo, e o caminho dela também não sai deles.
func test_meia_lua_tropa_mandada_para_o_canto_fica_inteira_nos_limites() -> void:
	for toque in [Vector2(19, 39), Vector2(-19, 39)]:
		var f := _fase_em_meia_lua()
		var partida := Partida.new(f)
		var dez: Array[FichaUnidade] = []
		for _i in 10:
			dez.append(Fabrica.infantaria())
		assert_eq(partida.comprar_tropa(dez), Recusa.NENHUMA)
		var tropa := partida.tropas.em_campo[0]
		assert_eq(partida.mover_tropa(tropa.id, toque), Recusa.NENHUMA)
		assert_true(tropa.ponto_de_defesa.esta_no_castelo())
		for ponto in partida.mapa.caminho(tropa.posicao, tropa.ponto_de_defesa):
			assert_true(partida.mapa.nos_limites(ponto), "o caminho para %s passa por %s" % [toque, ponto])
		var fora := 0
		for _passo in 800:
			partida.avancar_passo()
			if not _todas_nos_limites(tropa, partida.mapa):
				fora += 1
		assert_eq(fora, 0, "passos com unidade fora dos limites, indo para %s" % toque)
		assert_true(partida.tropas.esta_no_ponto(tropa), "chegou")
		var xs: Array[float] = []
		for unidade in tropa.unidades:
			xs.append(unidade.pos.x)
		assert_almost_eq(absf(xs.max() if toque.x > 0 else xs.min()), 19.0, 0.001, "a ponta do bloco a 1 u da lateral")


# Onda de consertos do #201: as contas da margem só valem com o mapa mais largo que duas margens e o
# centro do castelo a pelo menos uma margem de cada lateral (senão o encaixe troca o ponto de lado ou o
# tira do castelo).

func _problemas_com(texto: String, f: FichaFase) -> Array:
	return Array(Mapa.new(f).problemas()).filter(func(m: String) -> bool: return m.contains(texto))


func test_problema_mapa_mais_estreito_que_duas_margens() -> void:
	var f := _fase_em_meia_lua()
	f.limites = Rect2(-2.9, 0, 5.8, 40)
	assert_eq(_problemas_com("estreito", f).size(), 1, str(Mapa.new(f).problemas()))
	f.limites = Rect2(-3, 0, 6, 40)
	assert_eq(_problemas_com("estreito", f).size(), 0, "duas margens exatas cabem")


func test_problema_centro_do_castelo_perto_de_uma_lateral() -> void:
	for x in [-17.1, 17.1, -20.0, 20.0]:
		var f := _fase_em_meia_lua()
		f.centro_do_castelo = Vector2(x, 40)
		f.portao = Vector2(x, 31)
		assert_eq(_problemas_com("lateral", f).size(), 1, "centro em x = %s: %s" % [x, Mapa.new(f).problemas()])
	var no_limite := _fase_em_meia_lua()
	no_limite.centro_do_castelo = Vector2(17, 40)
	assert_eq(_problemas_com("lateral", no_limite).size(), 0, "a exatamente uma margem vale")
	assert_eq(_problemas_com("lateral", Fabrica.fase_de_teste()).size(), 0, "a fábrica")


func test_nos_limites_inclui_as_quatro_bordas() -> void:
	var meia_lua := Mapa.new(_fase_em_meia_lua())
	for p in [Vector2(-20, 0), Vector2(20, 0), Vector2(20, 40), Vector2(-20, 40), Vector2(0, 20)]:
		assert_true(meia_lua.nos_limites(p), "%s" % p)
	for p in [Vector2(-20.01, 10), Vector2(20.01, 10), Vector2(0, -0.01), Vector2(0, 40.01)]:
		assert_false(meia_lua.nos_limites(p), "%s" % p)
