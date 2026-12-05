extends GutTest
# Dano de outra fonte (as flechas) no acúmulo do passo (`DanoDoPasso`, o mesmo do combate): somado
# antes dos golpes corpo a corpo, descontado junto com eles em `trocar_golpes` e contado por fonte.
# Chamada direta, sem passar pela `Partida`.

const Fabrica := preload("res://testes/apoio/fabrica.gd")

var registro: Registro
var economia: Economia
var tropas: Tropas
var combate: Combate
var dano: DanoDoPasso
var inimigos: Array[Inimigo] = []


func before_each() -> void:
	var fase := Fabrica.fase_de_teste()
	var mapa := Mapa.new(fase)
	var eventos := Eventos.new(Relogio.new())
	registro = Registro.new(mapa.rotas.size())
	economia = Economia.new(0, 0, registro)
	tropas = Tropas.new(fase, mapa, economia, registro, eventos)
	dano = DanoDoPasso.new(registro)
	combate = Combate.new(mapa, fase, economia, registro, eventos, dano)
	inimigos = []


## Os índices do passo, como a `Partida` monta antes das etapas de combate.
func _indices() -> IndicesDoPasso:
	var indices := IndicesDoPasso.new()
	indices.montar(tropas, inimigos)
	return indices


func _inimigo(id: int, vida: float = 100.0) -> Inimigo:
	var inimigo := Inimigo.new()
	inimigo.id = id
	inimigo.ficha = Fabrica.inimigo()
	inimigo.rota = 1
	inimigo.vida = vida
	inimigos.append(inimigo)
	return inimigo


func test_o_dano_somado_so_sai_da_vida_na_troca_de_golpes() -> void:
	var inimigo := _inimigo(1)
	dano.somar_dano(inimigo, 10.0, Fonte.Tipo.TORRE)
	dano.somar_dano(inimigo, 15.0, Fonte.Tipo.TORRE)
	assert_eq(inimigo.vida, 100.0)
	combate.trocar_golpes(inimigos, _indices())
	assert_eq(inimigo.vida, 75.0)
	assert_eq(inimigo.fonte_do_ultimo_dano, Fonte.Tipo.TORRE)
	assert_eq(registro.dano_por_fonte, [0.0, 0.0, 0.0, 25.0] as Array[float])


func test_o_acumulo_e_esvaziado_depois_de_aplicado() -> void:
	var inimigo := _inimigo(1)
	dano.somar_dano(inimigo, 10.0, Fonte.Tipo.TORRE)
	combate.trocar_golpes(inimigos, _indices())
	combate.trocar_golpes(inimigos, _indices())
	assert_eq(inimigo.vida, 90.0)
	assert_eq(registro.dano_por_fonte[Fonte.Tipo.TORRE], 10.0)


func test_conta_por_fonte_so_o_que_saiu_da_vida_e_a_morte_vai_para_o_ultimo() -> void:
	var inimigo := _inimigo(1, 15.0)
	var outro := _inimigo(2)
	dano.somar_dano(inimigo, 10.0, Fonte.Tipo.TORRE)
	dano.somar_dano(inimigo, 10.0, Fonte.Tipo.TORRE)
	dano.somar_dano(outro, 10.0, Fonte.Tipo.TORRE)
	combate.trocar_golpes(inimigos, _indices())
	assert_eq(inimigo.vida, -5.0)
	assert_eq(outro.vida, 90.0)
	assert_eq(registro.dano_por_fonte[Fonte.Tipo.TORRE], 25.0, "15 do primeiro e 10 do outro")
	combate.resolver_mortes(tropas, inimigos)
	assert_eq(inimigos, [outro] as Array[Inimigo])
	assert_eq(registro.abates, 1)
	assert_eq(registro.abates_por_fonte, [0, 0, 0, 1] as Array[int])


func test_com_um_golpe_corpo_a_corpo_no_mesmo_passo_os_dois_entram_e_o_golpe_e_o_ultimo() -> void:
	# Unidade em contato, com espera zerada, bloqueando o inimigo: bate 10 neste passo.
	var inimigo := _inimigo(1)
	var tropa := tropas.criar(Fabrica.duas_infantarias(), Posicao.na_rota(1, 0.0))
	tropas.colocar_no_lugar(tropa)
	var unidade := tropa.unidades[0]
	unidade.alvo = inimigo.id
	inimigo.bloqueador = unidade.id
	inimigo.s = 0.0
	unidade.pos = Vector2(-25, 0)
	dano.somar_dano(inimigo, 30.0, Fonte.Tipo.TORRE)
	combate.trocar_golpes(inimigos, _indices())
	assert_eq(inimigo.vida, 60.0)
	assert_eq(inimigo.fonte_do_ultimo_dano, Fonte.Tipo.INFANTARIA)
	assert_eq(registro.dano_por_fonte, [10.0, 0.0, 0.0, 30.0] as Array[float])
