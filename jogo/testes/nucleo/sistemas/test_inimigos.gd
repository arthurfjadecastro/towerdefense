extends GutTest
# Os inimigos vivos: criação e movimento na rota (GDD §10, §11 e §12).
# Fase de teste: velocidade base 1, 20 passos por segundo (0,05 u por passo na velocidade 1).

const Fabrica := preload("res://testes/apoio/fabrica.gd")

var relogio: Relogio
var registro: Registro
var eventos: Eventos
var inimigos: Inimigos


func before_each() -> void:
	var fase := Fabrica.fase_de_teste()
	var mapa := Mapa.new(fase)
	relogio = Relogio.new()
	registro = Registro.new(mapa.rotas.size())
	eventos = Eventos.new(relogio)
	inimigos = Inimigos.new(mapa, fase, registro, eventos)


func test_comeca_sem_vivos() -> void:
	assert_true(inimigos.vivos.is_empty())


func test_criar_numera_a_partir_de_1_com_a_vida_da_ficha_no_inicio_da_rota() -> void:
	relogio.passo = 7
	var ficha := Fabrica.inimigo()
	var a := inimigos.criar(ficha, 0)
	var b := inimigos.criar(ficha, 2, 3)
	assert_eq(a.id, 1)
	assert_eq(b.id, 2)
	assert_same(a.ficha, ficha)
	assert_eq(a.rota, 0)
	assert_eq(a.s, 0.0)
	assert_eq(a.vida, 100.0)
	assert_eq(a.onda, 0)
	assert_eq(b.onda, 3)
	assert_eq(inimigos.vivos, [a, b] as Array[Inimigo])
	assert_eq(registro.inimigos_criados, 2)
	var recolhidos := eventos.recolher()
	assert_eq(recolhidos.size(), 2)
	assert_eq(recolhidos[0].tipo, Evento.Tipo.INIMIGO_ENTROU)
	assert_eq(recolhidos[0].passo, 7)
	assert_eq(recolhidos[0].inimigo, 1)
	assert_eq(recolhidos[0].rota, 0)
	assert_eq(recolhidos[0].valor, 0)
	assert_eq(recolhidos[1].inimigo, 2)
	assert_eq(recolhidos[1].rota, 2)


func test_rota_invalida_nao_cria_nem_gasta_id() -> void:
	assert_null(inimigos.criar(Fabrica.inimigo(), 3))
	assert_null(inimigos.criar(Fabrica.inimigo(), -1))
	assert_true(inimigos.vivos.is_empty())
	assert_eq(registro.inimigos_criados, 0)
	assert_eq(eventos.recolher().size(), 0)
	assert_eq(inimigos.criar(Fabrica.inimigo(), 0).id, 1)


func test_onda_negativa_vira_zero() -> void:
	assert_eq(inimigos.criar(Fabrica.inimigo(), 0, -2).onda, 0)


func test_a_lista_de_vivos_e_sempre_a_mesma_instancia() -> void:
	var lista := inimigos.vivos
	var a := inimigos.criar(Fabrica.inimigo(), 0)
	lista.erase(a)
	inimigos.criar(Fabrica.inimigo(), 1)
	assert_same(inimigos.vivos, lista)
	assert_eq(lista.size(), 1)


func test_mover_anda_pela_velocidade_e_o_bloqueado_fica() -> void:
	var normal := inimigos.criar(Fabrica.inimigo(1.0), 0)
	var rapido := inimigos.criar(Fabrica.inimigo(1.5), 1)
	var bloqueado := inimigos.criar(Fabrica.inimigo(1.0), 2)
	bloqueado.bloqueador = 4
	inimigos.mover()
	assert_almost_eq(normal.s, 0.05, 0.000001)
	assert_almost_eq(rapido.s, 0.075, 0.000001)
	assert_eq(bloqueado.s, 0.0)


# --- A velocidade de marcha (#207, decisão #240, opção C) ---
# 0,05 u por passo na velocidade 1 (velocidade base 1, 20 passos por segundo).

## Quanto um inimigo de velocidade de marcha 1 anda num passo, nesta fase.
const POR_PASSO := Relogio.DURACAO_DO_PASSO


func test_fora_de_onda_marcha_na_velocidade_da_propria_ficha() -> void:
	var cavalaria := inimigos.criar(Fabrica.inimigo(1.5), 0)
	assert_eq(cavalaria.velocidade_de_marcha(), 1.5)


func test_inimigo_criado_direto_anda_na_velocidade_da_ficha() -> void:
	# Fora de `Inimigos.criar`, como alguns testes fazem: sem bloco, vale a ficha.
	var solto := Inimigo.new()
	solto.ficha = Fabrica.inimigo(1.5)
	solto.rota = 0
	assert_eq(solto.velocidade_de_marcha(), 1.5)
	inimigos.vivos.append(solto)
	inimigos.mover()
	assert_almost_eq(solto.s, 1.5 * POR_PASSO, 0.000001)


func test_criado_em_bloco_anda_na_velocidade_do_bloco() -> void:
	# A cavalaria (1,5) de um bloco com infantaria marcha a 1,0, como a infantaria.
	var infantaria := inimigos.criar_em_bloco(Fabrica.inimigo(1.0), 0, 1, 1.0)
	var cavalaria := inimigos.criar_em_bloco(Fabrica.inimigo(1.5), 1, 1, 1.0)
	assert_eq(cavalaria.velocidade_de_marcha(), 1.0)
	assert_eq(cavalaria.onda, 1)
	const PASSOS := 10
	for _i in PASSOS:
		inimigos.mover()
	assert_almost_eq(infantaria.s, PASSOS * POR_PASSO, 0.000001)
	assert_almost_eq(cavalaria.s, PASSOS * POR_PASSO, 0.000001)


func test_criar_em_bloco_numa_rota_invalida_nao_cria() -> void:
	assert_null(inimigos.criar_em_bloco(Fabrica.inimigo(), 3, 1, 1.0))
	assert_true(inimigos.vivos.is_empty())


func test_a_velocidade_de_marcha_vale_a_vida_toda() -> void:
	# Mesmo sozinho (o lento do bloco morreu), ele segue na velocidade com que entrou.
	var lento := inimigos.criar_em_bloco(Fabrica.inimigo(1.0), 0, 1, 1.0)
	var cavalaria := inimigos.criar_em_bloco(Fabrica.inimigo(1.5), 0, 1, 1.0)
	inimigos.vivos.erase(lento)
	inimigos.mover()
	assert_almost_eq(cavalaria.s, 1.0 * POR_PASSO, 0.000001)


# Regeneração do inimigo (pedido do John em 21/12/2026, para o Aquiles): o inimigo vivo com
# `regeneracao_por_segundo` na ficha recupera essa vida por segundo, a cada passo, até a vida máxima
# (a da ficha com o aumento da onda), também no meio da luta, como o Heitor. Sem ela, nada muda.
func test_o_inimigo_com_regeneracao_recupera_vida_ate_a_maxima() -> void:
	var ficha := Fabrica.inimigo()
	ficha.regeneracao_por_segundo = 20.0
	var a := inimigos.criar(ficha, 0)
	a.vida = 50.0
	inimigos.regenerar()
	assert_almost_eq(a.vida, 51.0, 0.0001, "20 por segundo, 1 por passo")
	for _i in Relogio.PASSOS_POR_SEGUNDO * 5:
		inimigos.regenerar()
	assert_almost_eq(a.vida, a.vida_maxima, 0.0001, "para na vida máxima")


func test_o_inimigo_sem_regeneracao_nao_recupera() -> void:
	var a := inimigos.criar(Fabrica.inimigo(), 0)
	a.vida = 50.0
	inimigos.regenerar()
	assert_eq(a.vida, 50.0)
