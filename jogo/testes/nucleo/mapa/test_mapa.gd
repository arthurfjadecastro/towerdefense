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
