extends "res://testes/apoio/base_de_tela.gd"
# BarrasDeVida (T7, #117): uma barrinha acima de cada unidade e de cada inimigo ferido, num desenho
# só (um `_draw`), sem nó por barra e sem redesenho quando nada mudou.

const Fabrica := preload("res://testes/apoio/fabrica.gd")
const AREA := Rect2(0, 200, 1080, 1600)

var partida: Partida
var vista: VistaDoMapa
var barras: BarrasDeVida


func before_each() -> void:
	partida = Partida.new(Fabrica.fase_de_teste())
	var vp := SubViewport.new()
	vp.size = Vector2i(1080, 1920)
	add_child_autofree(vp)
	vista = VistaDoMapa.new()
	vp.add_child(vista)
	vista.montar(partida.fase, partida.mapa)
	vista.enquadrar(AREA)
	barras = BarrasDeVida.new()
	barras.set_anchors_preset(Control.PRESET_FULL_RECT)
	vp.add_child(barras)


func _atualizar() -> void:
	var unidades: Array[Unidade] = []
	for tropa in partida.tropas.em_campo:
		unidades.append_array(tropa.unidades)
	barras.atualizar(unidades, partida.inimigos, vista, partida.mapa)


func _unidade() -> Unidade:
	return Fabrica.tropa_parada_na_rota_0(partida, 10.0).unidades[0]


func _inimigo(s: float = 10.0) -> Inimigo:
	var inimigo := partida.criar_inimigo(Fabrica.inimigo(), 0)
	inimigo.s = s
	return inimigo


func test_ninguem_ferido_nenhuma_barra() -> void:
	_unidade()
	_inimigo()
	_atualizar()
	assert_eq(barras.barras().size(), 0)


func test_unidade_com_60_de_100_uma_barra_do_jogador_com_fracao_0_6_acima_dela() -> void:
	var unidade := _unidade()
	unidade.vida = 60.0
	_atualizar()
	var lista := barras.barras()
	assert_eq(lista.size(), 1)
	assert_almost_eq(lista[0]["fracao"] as float, 0.6, 0.0001)
	assert_true(lista[0]["do_jogador"])
	var topo := vista.camera.unproject_position(Vector3(unidade.pos.x, 1.2, unidade.pos.y))
	assert_almost_eq((lista[0]["centro"] as Vector2).x, topo.x, 0.01)
	assert_almost_eq((lista[0]["centro"] as Vector2).y, topo.y - BarrasDeVida.FOLGA_ACIMA, 0.01)


func test_inimigo_com_25_de_100_fracao_0_25_do_lado_inimigo_na_posicao_real() -> void:
	var inimigo := _inimigo()
	inimigo.vida = 25.0
	_atualizar()
	var lista := barras.barras()
	assert_eq(lista.size(), 1)
	assert_almost_eq(lista[0]["fracao"] as float, 0.25, 0.0001)
	assert_false(lista[0]["do_jogador"])
	var ponto := partida.mapa.ponto_do(inimigo)
	var topo := vista.camera.unproject_position(Vector3(ponto.x, 1.2, ponto.y))
	assert_almost_eq((lista[0]["centro"] as Vector2).y, topo.y - BarrasDeVida.FOLGA_ACIMA, 0.01)


## Vida com decimal (#209: o arqueiro inimigo de nível 1 tem 87,5): cheio, sem barra; com 0,4 de vida,
## vivo, a barra aparece com um pedaço de cor, não vazia.
func test_vida_decimal_cheia_nao_tem_barra_e_quase_zero_ainda_mostra_cor() -> void:
	var ficha := Fabrica.inimigo()
	ficha.vida = 87.5
	var inimigo := partida.criar_inimigo(ficha, 0)
	inimigo.s = 10.0
	assert_eq(inimigo.vida, 87.5)
	_atualizar()
	assert_eq(barras.barras().size(), 0, "vida cheia de 87,5")
	inimigo.vida = 0.4
	_atualizar()
	var lista := barras.barras()
	assert_eq(lista.size(), 1)
	assert_almost_eq(lista[0]["fracao"] as float, 0.4 / 87.5, 0.00001)
	assert_gt((lista[0]["fracao"] as float) * BarrasDeVida.LARGURA, 0.0, "largura de cor maior que zero")


func test_o_ferido_que_sai_da_lista_perde_a_barra_no_proximo_atualizar() -> void:
	var inimigo := _inimigo()
	inimigo.vida = 25.0
	_atualizar()
	assert_eq(barras.barras().size(), 1)
	partida.inimigos.erase(inimigo)
	_atualizar()
	assert_eq(barras.barras().size(), 0)


func test_curado_de_volta_a_vida_cheia_perde_a_barra() -> void:
	var unidade := _unidade()
	unidade.vida = 60.0
	_atualizar()
	unidade.vida = 100.0
	_atualizar()
	assert_eq(barras.barras().size(), 0)


func test_vida_acima_da_cheia_nao_gera_barra_e_negativa_fica_em_zero() -> void:
	var unidade := _unidade()
	unidade.vida = 150.0
	var inimigo := _inimigo()
	inimigo.vida = -5.0
	_atualizar()
	var lista := barras.barras()
	assert_eq(lista.size(), 1, "só o de vida negativa")
	assert_eq(lista[0]["fracao"], 0.0)
	for barra in lista:
		assert_between(barra["fracao"] as float, 0.0, 1.0)


func test_160_feridos_160_barras_e_nenhum_filho_novo() -> void:
	var tropas: Array[Tropa] = []
	for i in 20:
		var lista: Array = [Fabrica.infantaria(), Fabrica.infantaria(), Fabrica.infantaria(), Fabrica.infantaria(), Fabrica.infantaria()]
		tropas.append(Fabrica.tropa_parada_na_rota_0(partida, 10.0, lista))
	for tropa in tropas:
		for unidade in tropa.unidades:
			unidade.vida = 50.0
	for i in 60:
		_inimigo(float(i) * 0.1).vida = 40.0
	var filhos := barras.get_child_count()
	_atualizar()
	assert_eq(barras.barras().size(), 160)
	assert_eq(barras.get_child_count(), filhos, "nenhum nó por barra")


func test_a_barra_e_um_desenho_so_e_nao_pega_toque() -> void:
	assert_eq(barras.mouse_filter, Control.MOUSE_FILTER_IGNORE)
	assert_eq(barras.get_child_count(), 0)


func test_nada_mudou_nao_pede_redesenho_e_mudar_pede_uma_vez() -> void:
	var inimigo := _inimigo()
	inimigo.vida = 25.0
	_atualizar()
	var antes := barras.pedidos_de_redesenho
	assert_gt(antes, 0, "a primeira barra pediu")
	for _i in 10:
		_atualizar()
	assert_eq(barras.pedidos_de_redesenho, antes, "dez quadros iguais")
	inimigo.vida = 20.0
	_atualizar()
	_atualizar()
	assert_eq(barras.pedidos_de_redesenho, antes + 1)


func test_a_ultima_barra_some_pede_um_redesenho_para_limpar() -> void:
	var inimigo := _inimigo()
	inimigo.vida = 25.0
	_atualizar()
	var antes := barras.pedidos_de_redesenho
	inimigo.vida = 100.0
	_atualizar()
	assert_eq(barras.pedidos_de_redesenho, antes + 1)
	_atualizar()
	assert_eq(barras.pedidos_de_redesenho, antes + 1)


func test_o_desenho_roda_com_as_barras() -> void:
	var inimigo := _inimigo()
	inimigo.vida = 25.0
	_atualizar()
	await wait_process_frames(2)
	assert_gt(barras.desenhos, 0)


func test_na_tela_o_ferido_ganha_barra_a_cada_quadro_e_a_barra_fica_sob_a_interface() -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(1080, 1920)
	add_child_autofree(vp)
	var tela: TelaPartida = load("res://telas/partida/tela_partida.tscn").instantiate()
	tela.configurar_fase(Fabrica.fase_de_teste())
	vp.add_child(tela)
	tela.set_process(false)
	await wait_process_frames(2)
	var na_tela: BarrasDeVida = tela.get_node("%BarrasDeVida")
	tela._process(0.0)
	assert_eq(na_tela.barras().size(), 0)
	var inimigo := tela.partida.criar_inimigo(Fabrica.inimigo(0.0), 0)
	inimigo.s = 10.0
	inimigo.vida = 25.0
	tela._process(0.0)
	assert_eq(na_tela.barras().size(), 1)
	assert_lt(na_tela.get_index(), tela.get_node("%BarraDoTopo").get_index(), "a interface fica por cima")
	assert_eq(na_tela.mouse_filter, Control.MOUSE_FILTER_IGNORE)


func test_com_o_desenho_a_barra_do_inimigo_segue_a_peca_desenhada_e_nao_o_ponto_real() -> void:
	var desenho: DesenhoDeInimigos = add_child_autofree(DesenhoDeInimigos.new())
	desenho.montar(partida.mapa, 2.0)
	var primeiro := _inimigo()
	var segundo := _inimigo()
	for inimigo in [primeiro, segundo]:
		inimigo.fora_da_rota = true
		inimigo.pos = Vector2(0, -15)
		inimigo.presa = 7
		inimigo.vida = 25.0
	desenho.atualizar(partida.inimigos, 0.0, 0.0)
	var unidades: Array[Unidade] = []
	barras.atualizar(unidades, partida.inimigos, vista, partida.mapa, desenho)
	var peca := desenho.ponto_desenhado(segundo.id)
	assert_ne(Vector2(peca.x, peca.z), Vector2(0, -15), "o segundo foi espalhado")
	var topo := vista.camera.unproject_position(Vector3(peca.x, 1.2, peca.z))
	var lista := barras.barras()
	assert_almost_eq((lista[1]["centro"] as Vector2).x, topo.x, 0.01)
	assert_almost_eq((lista[1]["centro"] as Vector2).y, topo.y - BarrasDeVida.FOLGA_ACIMA, 0.01)


func test_na_tela_a_barra_do_inimigo_espalhado_segue_a_peca() -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(1080, 1920)
	add_child_autofree(vp)
	var tela: TelaPartida = load("res://telas/partida/tela_partida.tscn").instantiate()
	tela.configurar_fase(Fabrica.fase_de_teste())
	vp.add_child(tela)
	tela.set_process(false)
	await wait_process_frames(2)
	var segundo: Inimigo
	for _i in 2:
		segundo = tela.partida.criar_inimigo(Fabrica.inimigo(0.0), 0)
		segundo.s = 10.0
		segundo.fora_da_rota = true
		segundo.pos = Vector2(0, -15)
		segundo.presa = 7
		segundo.vida = 25.0
	tela._process(0.0)
	var peca := tela.desenho.ponto_desenhado(segundo.id)
	var topo := tela.vista.camera.unproject_position(Vector3(peca.x, 1.2, peca.z))
	var centro: Vector2 = (tela.get_node("%BarrasDeVida") as BarrasDeVida).barras()[1]["centro"]
	assert_almost_eq(centro.x, topo.x, 0.01)
	assert_almost_eq(centro.y, topo.y - BarrasDeVida.FOLGA_ACIMA, 0.01)


# O contador `xN` dos atacantes da mesma unidade, no mesmo desenho das barras.

func _desenho_com_atacantes(quantos: int) -> DesenhoDeInimigos:
	var desenho: DesenhoDeInimigos = add_child_autofree(DesenhoDeInimigos.new())
	desenho.montar(partida.mapa, 2.0)
	for i in quantos:
		var inimigo := _inimigo()
		inimigo.fora_da_rota = true
		inimigo.pos = Vector2(0, -15)
		inimigo.presa = 7
	desenho.atualizar(partida.inimigos, 0.0, 0.0)
	return desenho


func _atualizar_com(desenho: DesenhoDeInimigos) -> void:
	var unidades: Array[Unidade] = []
	barras.atualizar(unidades, partida.inimigos, vista, partida.mapa, desenho)


func test_com_2_atacantes_nao_ha_contador_e_com_3_e_10_ha_x3_e_x10() -> void:
	var desenho := _desenho_com_atacantes(2)
	_atualizar_com(desenho)
	assert_eq(barras.contadores().size(), 0)
	partida.inimigos.clear()
	desenho = _desenho_com_atacantes(3)
	_atualizar_com(desenho)
	assert_eq(barras.contadores()[0]["texto"], "x3")
	partida.inimigos.clear()
	desenho = _desenho_com_atacantes(10)
	_atualizar_com(desenho)
	assert_eq(barras.contadores().size(), 1)
	assert_eq(barras.contadores()[0]["texto"], "x10")


func test_o_contador_fica_acima_da_borda_de_tras_do_grupo_e_longe_da_barra_da_unidade() -> void:
	var desenho := _desenho_com_atacantes(10)
	var unidade := Fabrica.tropa_parada(partida, Fabrica.duas_infantarias(), Posicao.na_rota(0, 11.0)).unidades[0]
	unidade.vida = 50.0
	var unidades: Array[Unidade] = [unidade]
	barras.atualizar(unidades, partida.inimigos, vista, partida.mapa, desenho)
	var contador: Dictionary = barras.contadores()[0]
	var tras := vista.camera.unproject_position(Vector3(0, 1.2, -15 - DesenhoDeInimigos.RAIO_DO_2O_CIRCULO))
	assert_almost_eq((contador["centro"] as Vector2).x, tras.x, 0.01)
	assert_almost_eq((contador["centro"] as Vector2).y, tras.y - BarrasDeVida.FOLGA_DO_CONTADOR, 0.01)
	var da_unidade: Vector2 = barras.barras()[0]["centro"]
	var texto := Rect2((contador["centro"] as Vector2) - Vector2(40, 15), Vector2(80, 30))
	var barra := Rect2(da_unidade - Vector2(22, 4), Vector2(44, 8))
	assert_false(texto.intersects(barra), "o contador não cobre a barra da unidade")


## O contador nunca cobre o número de uma tropa: se as duas caixas se cruzam na tela, o contador sobe
## até ficar acima do número (com uma folga), na mesma vertical.
func test_o_contador_sobe_para_nao_cobrir_o_numero_da_tropa() -> void:
	var desenho := _desenho_com_atacantes(10)
	_atualizar_com(desenho)
	var padrao := barras.area_do_contador(0)
	# Uma tropa onde o número dela, projetado pela câmera, cai em cima do contador.
	var melhor_z := 0.0
	var menor := INF
	for k in 600:
		var z := -30.0 + k * 0.05
		var y := vista.camera.unproject_position(Vector3(0, 1.2 + DesenhoDeTropas.FOLGA_DO_NUMERO, z)).y
		if absf(y - padrao.get_center().y) < menor:
			menor = absf(y - padrao.get_center().y)
			melhor_z = z
	var tropa := Fabrica.tropa_parada(partida, Fabrica.duas_infantarias(), Posicao.na_rota(0, 10.0))
	tropa.unidades[0].pos = Vector2(-0.5, melhor_z)
	tropa.unidades[1].pos = Vector2(0.5, melhor_z)
	var tropas: DesenhoDeTropas = add_child_autofree(DesenhoDeTropas.new())
	tropas.folhas = FolhasDasUnidades.vazias()
	tropas.atualizar(partida.tropas.em_campo, 0.0)
	var numero: Rect2 = tropas.areas_dos_numeros(vista.camera)[0]
	assert_true(numero.intersects(padrao), "o teste só vale se o número cai em cima do contador")
	var unidades: Array[Unidade] = []
	barras.atualizar(unidades, partida.inimigos, vista, partida.mapa, desenho, tropas)
	var area := barras.area_do_contador(0)
	assert_false(area.intersects(numero), "%s e %s" % [area, numero])
	assert_lt(area.end.y, numero.position.y, "acima do número")
	assert_almost_eq(area.get_center().x, padrao.get_center().x, 0.01, "na mesma vertical")


func test_longe_de_qualquer_numero_o_contador_fica_no_lugar_dele() -> void:
	var desenho := _desenho_com_atacantes(10)
	_atualizar_com(desenho)
	var padrao := barras.area_do_contador(0)
	Fabrica.tropa_parada(partida, Fabrica.duas_infantarias(), Posicao.na_rota(2, 5.0))
	var tropas: DesenhoDeTropas = add_child_autofree(DesenhoDeTropas.new())
	tropas.folhas = FolhasDasUnidades.vazias()
	tropas.atualizar(partida.tropas.em_campo, 0.0)
	assert_false(tropas.areas_dos_numeros(vista.camera)[0].intersects(padrao))
	var unidades: Array[Unidade] = []
	barras.atualizar(unidades, partida.inimigos, vista, partida.mapa, desenho, tropas)
	assert_eq(barras.area_do_contador(0), padrao)


func test_um_morre_o_contador_vira_x9_e_desfeito_o_grupo_some() -> void:
	var desenho := _desenho_com_atacantes(10)
	_atualizar_com(desenho)
	partida.inimigos.remove_at(3)
	desenho.atualizar(partida.inimigos, 0.0, 0.0)
	_atualizar_com(desenho)
	assert_eq(barras.contadores()[0]["texto"], "x9")
	partida.inimigos.resize(1)
	desenho.atualizar(partida.inimigos, 0.0, 0.0)
	_atualizar_com(desenho)
	assert_eq(barras.contadores().size(), 0)


func test_dez_quadros_parados_com_contador_nao_pedem_redesenho() -> void:
	var desenho := _desenho_com_atacantes(10)
	_atualizar_com(desenho)
	var antes := barras.pedidos_de_redesenho
	assert_gt(antes, 0)
	for _i in 10:
		desenho.atualizar(partida.inimigos, 0.0, 0.0, 0.016)
		_atualizar_com(desenho)
	assert_eq(barras.pedidos_de_redesenho, antes)
	assert_eq(barras.get_child_count(), 0, "nenhum nó")
	partida.inimigos.remove_at(2)
	desenho.atualizar(partida.inimigos, 0.0, 0.0)
	_atualizar_com(desenho)
	assert_eq(barras.pedidos_de_redesenho, antes + 1, "o número mudou: um pedido")


## Onde fica, na tela, o alto da cabeça de um sprite de `altura` (unidades de mapa, de frente para a
## câmera) com os pés em `pes`.
func _cabeca(pes: Vector2, altura: float) -> Vector2:
	return vista.camera.unproject_position(Vector3(pes.x, 0, pes.y) + vista.camera.global_transform.basis.y * altura)


func _altura_da_arte(lado: String, linha: FichaUnidade.Linha) -> float:
	var folhas := FolhasDasUnidades.padrao()
	var arte := folhas.arte(lado, linha)
	return -1.0 if arte == null else arte.altura_visivel * folhas.tamanho_do_pixel_da_arte()


## A barra fica inteira acima da cabeça do sprite (a infantaria, a de altura combinada, e a cavalaria,
## a mais alta), e o número da tropa fica acima da barra.
func test_a_barra_fica_acima_da_cabeca_do_sprite_e_o_numero_acima_da_barra() -> void:
	var tropa := Fabrica.tropa_parada(partida, Fabrica.lista([Fabrica.infantaria(), Fabrica.cavalaria()]),
			Posicao.na_rota(0, 10.0))
	for unidade in tropa.unidades:
		unidade.vida = 50.0
	_atualizar()
	var lista := barras.barras()
	var meia_altura := BarrasDeVida.ALTURA / 2.0
	var cabeca_da_infantaria := _cabeca(tropa.unidades[0].pos, FolhasDasUnidades.ALTURA_DA_INFANTARIA)
	assert_lt((lista[0]["centro"] as Vector2).y + meia_altura, cabeca_da_infantaria.y, "infantaria")
	var altura_da_cavalaria := _altura_da_arte(FolhasDasUnidades.LADO_DO_JOGADOR, FichaUnidade.Linha.CAVALARIA)
	if altura_da_cavalaria > 0.0:
		assert_lt((lista[1]["centro"] as Vector2).y + meia_altura, _cabeca(tropa.unidades[1].pos, altura_da_cavalaria).y,
				"cavalaria")
	var tropas: DesenhoDeTropas = add_child_autofree(DesenhoDeTropas.new())
	tropas.folhas = FolhasDasUnidades.vazias()
	tropas.atualizar(partida.tropas.em_campo, 0.0)
	var numero: Rect2 = tropas.areas_dos_numeros(vista.camera)[0]
	for barra in lista:
		assert_lt(numero.end.y, (barra["centro"] as Vector2).y - meia_altura, "o número acima da barra")


## O contador fica acima das cabeças da borda de trás do grupo.
func test_o_contador_fica_acima_das_cabecas_da_borda_de_tras() -> void:
	var desenho := _desenho_com_atacantes(10)
	_atualizar_com(desenho)
	var altura := _altura_da_arte(FolhasDasUnidades.LADO_DO_INIMIGO, FichaUnidade.Linha.INFANTARIA)
	if altura < 0.0:
		altura = FolhasDasUnidades.ALTURA_DA_INFANTARIA
	var cabeca := _cabeca(Vector2(0, -15 - DesenhoDeInimigos.RAIO_DO_2O_CIRCULO), altura)
	assert_lt(barras.area_do_contador(0).end.y, cabeca.y)
