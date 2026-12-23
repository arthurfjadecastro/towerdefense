extends GutTest
# Tropas no mesmo ponto de defesa não se sobrepõem: cada uma ocupa uma vaga (GDD §5.4).

const Fabrica := preload("res://testes/apoio/fabrica.gd")

var tropas: Tropas
var mapa: Mapa


func before_each() -> void:
	var fase := Fabrica.fase_de_teste()
	mapa = Mapa.new(fase)
	tropas = Fabrica.tropas_sobre(fase, mapa)


## Cria a tropa no portão e manda para o ponto, como a Partida faz.
func _mandar(ponto: Posicao) -> Tropa:
	var tropa := tropas.criar(Fabrica.duas_infantarias(), Posicao.no_castelo(mapa.portao))
	tropas.definir_ponto(tropa, ponto)
	return tropa


func test_primeira_tropa_no_ponto_fica_com_a_vaga_0() -> void:
	assert_eq(_mandar(Posicao.na_rota(0, 10.0)).vaga, 0)


func test_as_seguintes_recebem_a_proxima_vaga() -> void:
	var vagas: Array[int] = []
	for i in 7:
		vagas.append(_mandar(Posicao.na_rota(0, 10.0)).vaga)
	assert_eq(vagas, [0, 1, 2, 3, 4, 5, 6] as Array[int])


func test_ponto_a_2_u_na_mesma_rota_e_o_mesmo_ponto() -> void:
	_mandar(Posicao.na_rota(0, 10.0))
	assert_eq(_mandar(Posicao.na_rota(0, 12.0)).vaga, 1)


func test_ponto_a_3_u_e_outro_ponto() -> void:
	_mandar(Posicao.na_rota(0, 10.0))
	assert_eq(_mandar(Posicao.na_rota(0, 13.0)).vaga, 0)


func test_rotas_diferentes_sao_pontos_diferentes() -> void:
	var a := _mandar(Posicao.na_rota(0, 20.0))
	var b := _mandar(Posicao.na_rota(1, 20.0))
	assert_eq(a.vaga, 0)
	assert_eq(b.vaga, 0)


func test_no_castelo_pontos_proximos_sao_o_mesmo_ponto() -> void:
	var a := _mandar(Posicao.no_castelo(Vector2(0, 0)))
	var b := _mandar(Posicao.no_castelo(Vector2(1, 0)))
	assert_eq(a.vaga, 0)
	assert_eq(b.vaga, 1)


func test_castelo_e_borda_da_rota_sao_pontos_diferentes() -> void:
	var a := _mandar(Posicao.no_castelo(Vector2(0, 0)))
	var b := _mandar(Posicao.na_rota(0, 20.0))
	assert_eq(a.vaga, 0)
	assert_eq(b.vaga, 0)
	assert_false(tropas.no_mesmo_ponto(a.ponto_de_defesa, b.ponto_de_defesa))


func test_quem_sai_libera_a_vaga_e_as_outras_nao_trocam() -> void:
	var t0 := _mandar(Posicao.na_rota(0, 10.0))
	var t1 := _mandar(Posicao.na_rota(0, 10.0))
	var t2 := _mandar(Posicao.na_rota(0, 10.0))
	tropas.definir_ponto(t1, Posicao.na_rota(1, 10.0))
	assert_eq(t0.vaga, 0)
	assert_eq(t2.vaga, 2)
	assert_eq(t1.vaga, 0, "no ponto novo ela é a primeira")
	assert_eq(_mandar(Posicao.na_rota(0, 10.0)).vaga, 1)


func test_receber_o_mesmo_ponto_nao_troca_a_vaga() -> void:
	_mandar(Posicao.na_rota(0, 10.0))
	_mandar(Posicao.na_rota(0, 10.0))
	var t2 := _mandar(Posicao.na_rota(0, 10.0))
	tropas.definir_ponto(t2, Posicao.na_rota(0, 10.0))
	assert_eq(t2.vaga, 2)
	tropas.definir_ponto(t2, Posicao.na_rota(0, 11.0))
	assert_eq(t2.vaga, 2)


func test_definir_ponto_guarda_copia() -> void:
	var ponto := Posicao.na_rota(0, 10.0)
	var tropa := _mandar(ponto)
	assert_not_same(tropa.ponto_de_defesa, ponto)
	assert_eq(tropa.ponto_de_defesa.s, 10.0)


func test_manter_a_vaga_com_buraco_no_ponto() -> void:
	var t0 := _mandar(Posicao.na_rota(0, 10.0))
	var t1 := _mandar(Posicao.na_rota(0, 10.0))
	var t2 := _mandar(Posicao.na_rota(0, 10.0))
	tropas.definir_ponto(t1, Posicao.na_rota(1, 10.0))
	tropas.definir_ponto(t2, Posicao.na_rota(0, 10.0))
	assert_eq(t0.vaga, 0)
	assert_eq(t2.vaga, 2, "o buraco da vaga 1 não puxa quem já está no ponto")


func test_manter_a_vaga_com_buraco_num_ponto_a_1_u() -> void:
	_mandar(Posicao.na_rota(0, 10.0))
	var t1 := _mandar(Posicao.na_rota(0, 10.0))
	var t2 := _mandar(Posicao.na_rota(0, 10.0))
	tropas.definir_ponto(t1, Posicao.na_rota(1, 10.0))
	tropas.definir_ponto(t2, Posicao.na_rota(0, 11.0))
	assert_eq(t2.vaga, 2)


func test_mesmo_ponto_nao_e_transitivo() -> void:
	var a := _mandar(Posicao.na_rota(0, 10.0))
	var b := _mandar(Posicao.na_rota(0, 12.0))
	var c := _mandar(Posicao.na_rota(0, 14.0))
	assert_eq(a.vaga, 0)
	assert_eq(b.vaga, 1)
	assert_eq(c.vaga, 0, "C só é vizinha de B; A está a 4 u")


# A vaga é por vizinhança: ao ser mandada para perto de C, A passa a ter outra vaga. É troca
# por ordem do jogador, não movimento sozinho.
func test_ordem_para_perto_de_outra_tropa_troca_a_vaga() -> void:
	var a := _mandar(Posicao.na_rota(0, 10.0))
	var c := _mandar(Posicao.na_rota(0, 14.0))
	assert_eq(a.vaga, 0)
	assert_eq(c.vaga, 0)
	tropas.definir_ponto(a, Posicao.na_rota(0, 11.9))
	assert_eq(a.vaga, 1)
	assert_eq(c.vaga, 0)


## As âncoras de `quantas` tropas mandadas, uma a uma, ao mesmo ponto.
func _ancoras_no(ponto: Posicao, quantas: int) -> Array[Vector2]:
	var ancoras: Array[Vector2] = []
	for _i in quantas:
		var tropa := _mandar(ponto)
		tropa.posicao = ponto.copia()
		ancoras.append(tropas.ancora(tropa))
	return ancoras


func _assert_ancoras(obtidas: Array[Vector2], esperadas: Array) -> void:
	assert_eq(obtidas.size(), esperadas.size())
	for i in mini(obtidas.size(), esperadas.size()):
		var esperada: Vector2 = esperadas[i]
		assert_almost_eq(obtidas[i].x, esperada.x, 0.0001, "vaga %d, x" % i)
		assert_almost_eq(obtidas[i].y, esperada.y, 0.0001, "vaga %d, y" % i)


## #252: no portão (0, 0) da fase de teste, as vagas 0, 1 e 2 ficam na linha do portão (meio, x positivo,
## x negativo: o "lado" do castelo é (−1, 0)), 3 a 5 uma fileira à frente (y menor), 6 a 8 mais uma; cabem
## 3 fileiras (a área do castelo vai até y −5), e a 9 e a 10 seguem pela coluna do meio.
func test_no_portao_as_fileiras_crescem_para_a_frente() -> void:
	_assert_ancoras(_ancoras_no(Posicao.no_castelo(mapa.portao), 11), [
		Vector2(0, 0), Vector2(5.5, 0), Vector2(-5.5, 0),
		Vector2(0, -2.5), Vector2(5.5, -2.5), Vector2(-5.5, -2.5),
		Vector2(0, -5), Vector2(5.5, -5), Vector2(-5.5, -5),
		Vector2(0, -7.5), Vector2(0, -10),
	])


func test_no_portao_nenhuma_vaga_fica_atras_dele() -> void:
	for ancora in _ancoras_no(Posicao.no_castelo(mapa.portao), 20):
		assert_true(ancora.y <= mapa.portao.y, "âncora %s" % ancora)


## Mudou em 12/12/2026, pedido do John (#264; decisão #232, opção B: "sem espaço para distribuir na
## rota, a tropa vai logo atrás; nunca pode ficar fora da rota"). Antes, numa rota, as vagas 1 e 2
## ficavam ao lado da 0, a 5,5 u, numa rota de 2 u de largura: fora dela. Agora, quando as vagas de uma
## fileira não cabem na largura da rota, cada tropa fica logo atrás da anterior, rumo ao castelo (na
## rota 0 da fase de teste, y maior), no meio da rota.
func test_numa_rota_estreita_as_tropas_ficam_uma_atras_da_outra() -> void:
	_assert_ancoras(_ancoras_no(Posicao.na_rota(0, 10.0), 4), [
		Vector2(0, -15), Vector2(0, -12.5), Vector2(0, -10), Vector2(0, -7.5),
	])


func test_numa_rota_nenhuma_tropa_fica_fora_da_rota() -> void:
	for ancora in _ancoras_no(Posicao.na_rota(0, 10.0), 4):
		assert_almost_eq(ancora.x, 0.0, 0.0001, "no eixo da rota 0 (x = 0): %s" % ancora)


## Perto do fim da rota (rota 0 tem 20 u; ponto em s = 19), a fila não cabe toda na rota. Mudou em
## 12/12/2026, pedido do John (#264): as que não cabem ficam abaixo, depois do fim da rota, no campo aberto
## do castelo, no caminho até o portão (0; 0). Antes iam para a frente do ponto, em s = 16,5 e 14:
## (0; −8,5) e (0; −11); depois s = 21,5 e 24, além dos 20 u da rota: (0; −3,5) e (0; −1).
func test_perto_do_fim_da_rota_a_fila_continua_abaixo_no_campo_do_castelo() -> void:
	_assert_ancoras(_ancoras_no(Posicao.na_rota(0, 19.0), 3), [
		Vector2(0, -6), Vector2(0, -3.5), Vector2(0, -1),
	])


## A fila no campo do castelo para no portão: as vagas que passariam dele ficam nele. Ponto em s = 19,
## vaga 3 em s = 26,5, além dos 25 u até o portão: fica no portão.
func test_a_fila_no_campo_do_castelo_nao_passa_do_portao() -> void:
	var ancoras := _ancoras_no(Posicao.na_rota(0, 19.0), 4)
	assert_almost_eq(ancoras[3].x, 0.0, 0.0001)
	assert_almost_eq(ancoras[3].y, 0.0, 0.0001)


## Saindo do castelo rumo a um ponto de rota, a vaga só vale quando a tropa chega à rota: antes, em
## fila, uma vaga alta poria o bloco dentro do castelo (vaga 11 = 27,5 u para trás).
func test_em_fila_quem_ainda_anda_no_castelo_nao_recua_pela_vaga() -> void:
	var tropa := tropas.criar(Fabrica.duas_infantarias(), Posicao.no_castelo(mapa.portao))
	tropas.definir_ponto(tropa, Posicao.na_rota(0, 10.0))
	tropa.vaga = 11
	assert_eq(tropas.ancora(tropa), mapa.portao)


## Da revisão: em fila, a tropa em marcha pela rota leva o bloco consigo, sem recuo da vaga; o recuo só
## vale parada no ponto. Antes a âncora ficava à frente e depois pulava para trás dela.
func test_em_fila_quem_anda_na_rota_leva_o_bloco_consigo() -> void:
	var tropa := tropas.criar(Fabrica.duas_infantarias(), Posicao.na_rota(0, 18.0))
	tropas.definir_ponto(tropa, Posicao.na_rota(0, 5.0))
	tropa.vaga = 3
	for s in [18.0, 15.0, 12.0, 9.0]:
		tropa.posicao = Posicao.na_rota(0, s)
		assert_eq(tropas.ancora(tropa), mapa.ponto_de(tropa.posicao), "em s = %s" % s)


## Com rota larga o bastante para a fileira inteira de vagas, elas continuam lado a lado.
func test_numa_rota_larga_as_vagas_ficam_lado_a_lado() -> void:
	var fase := Fabrica.fase_de_teste()
	fase.largura_da_rota = 20.0
	mapa = Mapa.new(fase)
	tropas = Fabrica.tropas_sobre(fase, mapa)
	_assert_ancoras(_ancoras_no(Posicao.na_rota(0, 10.0), 4), [
		Vector2(0, -15), Vector2(5.5, -15), Vector2(-5.5, -15), Vector2(0, -12.5),
	])


## Quem sai do portão libera a vaga, e a próxima mandada para lá pega a menor livre, na fileira dela.
func test_no_portao_quem_sai_libera_a_vaga_e_a_proxima_pega_a_menor_livre() -> void:
	var portao := Posicao.no_castelo(mapa.portao)
	var esperando: Array[Tropa] = []
	for _i in 5:
		esperando.append(_mandar(portao))
	tropas.definir_ponto(esperando[1], Posicao.na_rota(0, 10.0))
	var nova := _mandar(portao)
	nova.posicao = portao.copia()
	assert_eq(nova.vaga, 1)
	assert_eq(tropas.ancora(nova), Vector2(5.5, 0))
	assert_eq(esperando[4].vaga, 4, "as outras não trocam")


## A tropa mandada de volta ao portão entra na mesma arrumação de quem foi comprado: com as vagas 0 a 3
## ocupadas, ela fica com a 4, uma fileira à frente.
func test_tropa_mandada_de_volta_ao_portao_entra_na_arrumacao() -> void:
	var portao := Posicao.no_castelo(mapa.portao)
	var na_rota := _mandar(Posicao.na_rota(0, 10.0))
	for _i in 4:
		_mandar(portao)
	tropas.mandar(na_rota.id, mapa.portao)
	na_rota.posicao = na_rota.ponto_de_defesa.copia()
	assert_eq(na_rota.vaga, 4)
	assert_eq(tropas.ancora(na_rota), Vector2(5.5, -2.5))


## Uma vaga das fileiras da frente (a 4) liberada é reocupada pela próxima mandada ao portão, no mesmo lugar.
func test_no_portao_a_vaga_4_liberada_e_reocupada_pela_proxima() -> void:
	var portao := Posicao.no_castelo(mapa.portao)
	var esperando: Array[Tropa] = []
	for _i in 6:
		esperando.append(_mandar(portao))
	tropas.definir_ponto(esperando[4], Posicao.na_rota(0, 10.0))
	var nova := _mandar(portao)
	nova.posicao = portao.copia()
	assert_eq(nova.vaga, 4)
	assert_eq(tropas.ancora(nova), Vector2(5.5, -2.5))
	assert_eq(esperando[5].vaga, 5, "as outras não trocam")


## Revisão do #252: num ponto do castelo longe do portão (a mais da distância de mesmo ponto), as vagas
## ficam como antes do #252, com as fileiras para trás: em (0, −4), a vaga 3 fica em (0, −1,5).
func test_num_ponto_do_castelo_longe_do_portao_as_fileiras_vao_para_tras() -> void:
	_assert_ancoras(_ancoras_no(Posicao.no_castelo(Vector2(0, -4)), 4), [
		# Mudou em 23/12/2026, pedido do John (tropa fora do muro do castelo): as vagas dos lados caíam fora da área do
		# castelo desta fase e agora são puladas; antes (5,5; −4), (−5,5; −4) e (0; −1,5), depois as três de trás.
		Vector2(0, -4), Vector2(0, -1.5), Vector2(0, 1), Vector2(0, 3.5),
	])


## Revisão do #252: a tropa mandada a um ponto a menos da distância de mesmo ponto do portão entra no
## grupo de quem espera no portão (pega a menor vaga livre dele) e na arrumação para a frente; a âncora
## parte do ponto dela, como em toda vaga: em (1, 0), com as vagas 0 a 2 ocupadas, fica em (1, −2,5).
func test_tropa_mandada_perto_do_portao_entra_na_arrumacao_do_portao() -> void:
	var portao := Posicao.no_castelo(mapa.portao)
	for _i in 3:
		_mandar(portao)
	var perto := Posicao.no_castelo(Vector2(1, 0))
	var tropa := _mandar(perto)
	tropa.posicao = perto.copia()
	assert_eq(tropa.vaga, 3)
	assert_eq(tropas.ancora(tropa), Vector2(1, -2.5))


func test_a_largura_da_vaga_vem_da_fase() -> void:
	var fase := Fabrica.fase_de_teste()
	fase.largura_da_vaga = 8.0
	# Mudou em 12/12/2026, pedido do John (#264; decisão #232): numa rota estreita as vagas ficam em fila;
	# a rota passa a ter largura para três vagas de 8 u lado a lado. Antes 2 u (padrão), depois 24 u.
	fase.largura_da_rota = 24.0
	var mapa_largo := Mapa.new(fase)
	var largas := Fabrica.tropas_sobre(fase, mapa_largo)
	var ponto := Posicao.na_rota(0, 10.0)
	for _i in 2:
		var tropa := largas.criar(Fabrica.duas_infantarias(), Posicao.no_castelo(mapa_largo.portao))
		largas.definir_ponto(tropa, ponto)
	largas.em_campo[1].posicao = ponto.copia()
	assert_eq(largas.em_campo[1].vaga, 1)
	assert_almost_eq(largas.ancora(largas.em_campo[1]).distance_to(mapa_largo.ponto_de(ponto)), 8.0, 0.0001, "a 8 u, não a 5,5")
