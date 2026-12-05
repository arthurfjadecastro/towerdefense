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
	tropas = Tropas.new(fase, mapa, economia, registro, eventos)
	combate = Combate.new(mapa, fase, economia, registro, eventos, DanoDoPasso.new(registro))
	inimigos = []


## Os índices do passo, montados agora, como a `Partida` monta antes das etapas de combate.
func _indices() -> IndicesDoPasso:
	var indices := IndicesDoPasso.new()
	indices.montar(tropas, inimigos)
	return indices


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
	combate.resolver_mortes(tropas, inimigos)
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
	combate.resolver_mortes(tropas, inimigos)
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
	combate.resolver_mortes(tropas, inimigos)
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
	combate.resolver_mortes(tropas, inimigos)
	var recolhidos := eventos.recolher()
	assert_eq(recolhidos.size(), 2)
	assert_eq(recolhidos[0].tipo, Evento.Tipo.INIMIGO_MORREU)
	assert_eq(recolhidos[1].tipo, Evento.Tipo.UNIDADE_MORREU)


## Os índices do passo valem até as mortes: uma etapa chamada depois delas fora da ordem da
## `Partida` (sem a troca de golpes no meio), com índices montados agora, vê os inimigos de agora.
## A morre e sai; B entra no lugar dele, bloqueado à mão pela 1ª unidade, que anda até ele.
func test_depois_das_mortes_a_etapa_seguinte_ve_os_inimigos_de_agora() -> void:
	var tropa := tropas.criar(Fabrica.duas_infantarias(), Posicao.na_rota(1, 10.0))
	tropas.colocar_no_lugar(tropa)
	var a := _inimigo(1)
	a.s = 8.0
	combate.decidir_bloqueios(tropas, inimigos, _indices())
	assert_ne(a.bloqueador, 0, "A, a 2 u a pé do ponto, é bloqueado")
	a.vida = 0.0
	combate.resolver_mortes(tropas, inimigos)
	var b := _inimigo(2)
	b.s = 8.0
	var unidade := tropa.unidades[0]
	unidade.alvo = b.id
	b.bloqueador = unidade.id
	var antes := unidade.pos.distance_to(mapa.ponto_do(b))
	tropas.mover_unidades(_indices().inimigo_por_id)
	assert_almost_eq(unidade.pos.distance_to(mapa.ponto_do(b)), antes - 0.05, 0.0001, "anda até B, não para o lugar dela")


## Os índices do passo são montados de novo antes de cada decisão de bloqueios, a primeira etapa
## de combate do passo: quem chama as etapas fora da ordem da `Partida` (sem golpes nem mortes
## entre duas decisões) não usa índice velho. Uma tropa criada entre duas decisões, em rota 1,
## s = 18, bloqueia à mão o inimigo em s = 0 (fora do alcance dela, como no revide): na decisão
## seguinte o bloqueio continua. Com o índice da 1ª decisão, que não tem a unidade nova, o inimigo
## seria solto como "bloqueador que não está em campo".
func test_a_decisao_de_bloqueios_ve_a_unidade_criada_depois_da_anterior() -> void:
	var primeira := tropas.criar(Fabrica.duas_infantarias(), Posicao.na_rota(1, 10.0))
	tropas.colocar_no_lugar(primeira)
	var inimigo := _inimigo(1)
	combate.decidir_bloqueios(tropas, inimigos, _indices())
	assert_eq(inimigo.bloqueador, 0, "a 10 u a pé, fora do alcance")
	var nova := tropas.criar(Fabrica.duas_infantarias(), Posicao.na_rota(1, 18.0))
	tropas.colocar_no_lugar(nova)
	var unidade := nova.unidades[0]
	inimigo.bloqueador = unidade.id
	unidade.alvo = inimigo.id
	combate.decidir_bloqueios(tropas, inimigos, _indices())
	assert_eq(inimigo.bloqueador, unidade.id, "a unidade nova está nos índices")
	assert_eq(unidade.alvo, inimigo.id)
