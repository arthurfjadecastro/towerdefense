extends GutTest
# A etapa de mortes do combate (GDD §11.7 e §4.4): quem tem vida zerada sai, com recompensa,
# retorno, registro e eventos. Chamada direta, sem passar pela `Partida`.

const Fabrica := preload("res://testes/apoio/fabrica.gd")

var fase: FichaFase
var mapa: Mapa
var relogio: Relogio
var registro: Registro
var eventos: Eventos
var economia: Economia
var tropas: Tropas
var combate: Combate
var inimigos: Array[Inimigo] = []


func before_each() -> void:
	fase = Fabrica.fase_de_teste()
	mapa = Mapa.new(fase)
	relogio = Relogio.new()
	registro = Registro.new(mapa.rotas.size())
	eventos = Eventos.new(relogio)
	economia = Economia.new(0, 0, registro)
	tropas = Tropas.new(Formacao.new(fase), registro, eventos)
	combate = Combate.new(mapa, fase, registro, eventos)
	inimigos = []


func _inimigo(id: int) -> Inimigo:
	var inimigo := Inimigo.new()
	inimigo.id = id
	inimigo.ficha = Fabrica.inimigo()
	inimigo.rota = 1
	inimigo.vida = inimigo.ficha.vida
	inimigos.append(inimigo)
	return inimigo


func test_ninguem_zerado_nada_acontece() -> void:
	_inimigo(1)
	tropas.criar(Fabrica.duas_infantarias(), Posicao.no_castelo(Vector2.ZERO))
	combate.resolver_mortes(tropas, inimigos, economia)
	assert_eq(inimigos.size(), 1)
	assert_eq(tropas.em_campo[0].unidades.size(), 2)
	assert_eq(eventos.recolher().size(), 0)


func test_inimigo_morto_sai_paga_conta_solta_e_avisa() -> void:
	relogio.passo = 50
	var vivo := _inimigo(1)
	var morto := _inimigo(2)
	morto.vida = -3.0
	morto.fonte_do_ultimo_dano = Fonte.Tipo.CAVALARIA
	var tropa := tropas.criar(Fabrica.duas_infantarias(), Posicao.no_castelo(Vector2.ZERO))
	tropa.unidades[0].alvo = 2
	combate.resolver_mortes(tropas, inimigos, economia)
	assert_eq(inimigos, [vivo] as Array[Inimigo])
	assert_eq(tropa.unidades[0].alvo, 0, "quem o bloqueava ficou livre")
	assert_eq(economia.comida, 15)
	assert_eq(economia.ouro, 8)
	assert_eq(registro.abates, 1)
	assert_eq(registro.abates_por_fonte, [0, 0, 1, 0] as Array[int])
	var recolhidos := eventos.recolher()
	assert_eq(recolhidos.size(), 1)
	assert_eq(recolhidos[0].tipo, Evento.Tipo.INIMIGO_MORREU)
	assert_eq(recolhidos[0].passo, 50)
	assert_eq(recolhidos[0].inimigo, 2)
	assert_eq(recolhidos[0].rota, 1)
	assert_eq(recolhidos[0].valor, 15)


func test_unidade_morta_devolve_conta_solta_e_a_tropa_vazia_sai() -> void:
	var inimigo := _inimigo(1)
	var tropa := tropas.criar(Fabrica.duas_infantarias(), Posicao.no_castelo(Vector2.ZERO))
	var outra := tropas.criar(Fabrica.duas_infantarias(), Posicao.no_castelo(Vector2.ZERO))
	inimigo.bloqueador = tropa.unidades[1].id
	tropa.unidades[0].vida = 0.0
	tropa.unidades[1].vida = 0.0
	tropa.unidades[1].linha_do_ultimo_dano = FichaUnidade.Linha.ARQUEIRO
	outra.unidades[0].vida = -1.0
	combate.resolver_mortes(tropas, inimigos, economia)
	assert_eq(inimigo.bloqueador, 0, "o inimigo bloqueado ficou livre")
	# 15% de 70 = 10,5, meio para cima: 11 por unidade.
	assert_eq(economia.comida, 33)
	assert_eq(registro.comida_por_retorno, 33)
	assert_eq(registro.unidades_perdidas_por_linha, [3, 0, 0] as Array[int])
	assert_eq(registro.unidades_perdidas_por_linha_do_inimigo, [0, 1, 0] as Array[int])
	assert_eq(tropas.em_campo, [outra] as Array[Tropa])
	var recolhidos := eventos.recolher()
	var tipos: Array[int] = []
	var valores: Array[int] = []
	for evento in recolhidos:
		tipos.append(evento.tipo)
		valores.append(evento.valor)
	assert_eq(tipos, [Evento.Tipo.UNIDADE_MORREU, Evento.Tipo.UNIDADE_MORREU, Evento.Tipo.UNIDADE_MORREU, Evento.Tipo.TROPA_ELIMINADA] as Array[int])
	assert_eq(valores, [1, 2, 3, tropa.id] as Array[int])


func test_inimigos_antes_das_unidades() -> void:
	var inimigo := _inimigo(1)
	inimigo.vida = 0.0
	var tropa := tropas.criar(Fabrica.duas_infantarias(), Posicao.no_castelo(Vector2.ZERO))
	tropa.unidades[0].vida = 0.0
	combate.resolver_mortes(tropas, inimigos, economia)
	var recolhidos := eventos.recolher()
	assert_eq(recolhidos.size(), 2)
	assert_eq(recolhidos[0].tipo, Evento.Tipo.INIMIGO_MORREU)
	assert_eq(recolhidos[1].tipo, Evento.Tipo.UNIDADE_MORREU)
