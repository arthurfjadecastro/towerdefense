## Fichas de teste com números redondos. Testes de regra usam isto, nunca os .tres.


## Três rotas que terminam na borda do castelo (raio 5 em volta de (0,0)).
static func fase_de_teste() -> FichaFase:
	var f := FichaFase.new()
	f.id = &"fase_de_teste"
	f.nome = "Fase de teste"
	f.portao = Vector2(0, 0)
	f.raio_do_castelo = 5.0
	f.velocidade_base = 1.0
	f.largura_da_rota = 2.0
	f.limites = Rect2(-30, -30, 60, 40)
	f.vidas = 20
	f.estrelas_3_a_partir_de = 17
	f.estrelas_2_a_partir_de = 10
	f.comida_inicial = 1000
	f.ouro_inicial = 1000
	f.renda_de_comida_por_segundo = 1
	f.renda_de_ouro_por_segundo = 1
	f.retorno_por_unidade_morta = 0.15
	f.extra_da_antecipacao = 0.10
	f.janela_de_antecipacao = 15.0
	f.tamanho_do_bloco = 5
	f.fator_de_reagrupamento = 1.0
	f.espaco_entre_unidades = 1.0
	f.unidades_por_fileira = 5
	f.vagas_por_fileira = 3
	f.largura_da_vaga = 5.5
	f.profundidade_da_vaga = 2.5
	f.distancia_do_mesmo_ponto = 2.5
	f.contato_corpo_a_corpo = 1.0
	f.alcance_da_ajuda = 8.0
	f.rotas = [
		PackedVector2Array([Vector2(0, -25), Vector2(0, -5)]),
		PackedVector2Array([Vector2(-25, 0), Vector2(-5, 0)]),
		PackedVector2Array([Vector2(25, -10), Vector2(25, 0), Vector2(5, 0)]),
	]
	f.pontos_de_torre = PackedVector2Array([Vector2(-10, -10), Vector2(10, -10)])
	f.torre = torre()
	f.presets = [
		preset("Pequeno", [infantaria(), infantaria()]),
		preset("Grande", [infantaria(), infantaria(), infantaria(), arqueiro(), arqueiro()]),
	]
	return f


## A fase de teste com os três presets vazios, como a praia de Troia (GDD §5.1; pedido #92).
static func fase_com_presets_vazios() -> FichaFase:
	var f := fase_de_teste()
	f.presets = [
		preset("Pouco recurso", lista([])),
		preset("Médio recurso", lista([])),
		preset("Muito recurso", lista([])),
	]
	return f


## Preço 300; a flecha anda 1 u por passo e as flechas de um disparo saem a cada 3 passos. Base:
## 2 flechas de 10, uma vez por segundo, raio 12; 1ª evolução (150): ataque 15 e raio 14; 2ª
## evolução (300): a terceira flecha. Nenhum nível exige era.
static func torre() -> FichaTorre:
	var t := FichaTorre.new()
	t.id = &"torre_de_teste"
	t.nome = "Torre de teste"
	t.custo_ouro = 300
	t.velocidade_da_flecha = 20.0
	t.pausa_entre_flechas = 0.15
	t.niveis = [
		nivel_de_torre(0, 10.0, 2, 12.0),
		nivel_de_torre(150, 15.0, 2, 14.0),
		nivel_de_torre(300, 15.0, 3, 14.0),
	]
	return t


static func nivel_de_torre(custo: int, ataque: float, flechas: int, raio: float) -> FichaNivelTorre:
	var n := FichaNivelTorre.new()
	n.custo_ouro = custo
	n.ataque_por_flecha = ataque
	n.flechas_por_disparo = flechas
	n.intervalo = 1.0
	n.raio = raio
	n.era_exigida = 0
	return n


## A catapulta (#275) com os números aprovados: preço 450; a pedra cai 1 s (20 passos) depois de
## lançada, no ponto onde o alvo estava, e as de um disparo saem a cada 0,3 s (6 passos). Base: dano 10
## em área de raio 1,5, um disparo a cada 2,5 s, raio 10,5 e raio interno 3,5; 1ª evolução (225): 12,
## área 1,75, 2,3 s, raio 11,25; 2ª evolução (400): 14, área 2, 2,1 s, raio 12 e duas pedras, exige a
## era 2.
static func catapulta() -> FichaTorre:
	var t := FichaTorre.new()
	t.id = &"catapulta_de_teste"
	t.nome = "Catapulta"
	t.custo_ouro = 450
	t.segundos_de_voo = 1.0
	t.pausa_entre_flechas = 0.3
	t.niveis = [
		nivel_de_catapulta(0, 10.0, 1.5, 2.5, 10.5, 1, 0),
		nivel_de_catapulta(225, 12.0, 1.75, 2.3, 11.25, 1, 0),
		nivel_de_catapulta(400, 14.0, 2.0, 2.1, 12.0, 2, 2),
	]
	return t


static func nivel_de_catapulta(custo: int, dano: float, area: float, intervalo: float, raio: float, pedras: int, era_exigida: int) -> FichaNivelTorre:
	var n := nivel_de_torre(custo, dano, pedras, raio)
	n.intervalo = intervalo
	n.area = area
	n.raio_interno = 3.5
	n.era_exigida = era_exigida
	return n


## A fase de teste com as eras e a catapulta como segundo tipo de torre, e um terceiro ponto de torre
## em (2,-10), a 2 u da rota 0 (dentro do raio interno da catapulta).
static func fase_com_catapulta() -> FichaFase:
	var f := fase_com_eras()
	f.outras_torres = [catapulta()]
	f.pontos_de_torre = PackedVector2Array([Vector2(-10, -10), Vector2(10, -10), Vector2(2, -10)])
	return f


## O herói (#277) com os números sugeridos na issue: vida 600, ataque 45, defesa 35, bloqueia 1 (pedido do
## John em 16/12/2026); o resto
## como a infantaria de teste, sem custo de Comida.
static func heroi() -> FichaUnidade:
	var h := infantaria()
	h.id = &"heroi_de_teste"
	h.nome = "Heitor"
	h.heroi = true
	h.vida = 600.0
	h.ataque = 45.0
	h.defesa = 35.0
	h.bloqueio = 1
	h.custo_comida = 0
	return h


## A fase de teste com o herói e o Favor (#277): 100 de Favor no início, 1 por segundo, reviver a 150
## depois de 60 s.
static func fase_com_heroi() -> FichaFase:
	var f := fase_com_eras()
	f.heroi = heroi()
	f.favor_inicial = 100
	f.renda_de_favor_por_segundo = 1
	f.segundos_para_reviver = 60.0
	f.favor_para_reviver = 150
	return f


## O chefe (#278) com os números aprovados: vida 2400, ataque 60, defesa 50; o resto como o inimigo de
## teste, com o abate 3 vezes o do fraco (72 de Comida, 36 de Ouro).
static func chefe() -> FichaUnidade:
	var c := inimigo()
	c.id = &"chefe_de_teste"
	c.nome = "Aquiles"
	c.chefe = true
	c.vida = 2400.0
	c.ataque = 60.0
	c.defesa = 50.0
	c.comida_por_abate = 72
	c.ouro_por_abate = 36
	return c


## As três eras do castelo (#272) com números redondos: Fundação (a de começo, 0), Fortificação (500)
## e Conquista (800), cada obra de 5 s (100 passos).
static func eras() -> Array[FichaEra]:
	var lista: Array[FichaEra] = [
		era("Fundação", 0, 0.0, ""),
		era("Fortificação", 500, 5.0, "a 2ª evolução da torre"),
		era("Conquista", 800, 5.0, "nada ainda"),
	]
	return lista


static func era(nome: String, custo: int, segundos: float, libera: String) -> FichaEra:
	var e := FichaEra.new()
	e.nome = nome
	e.custo_ouro = custo
	e.segundos_da_obra = segundos
	e.libera = libera
	return e


## A fase de teste com as três eras de `eras()`.
static func fase_com_eras() -> FichaFase:
	var f := fase_de_teste()
	f.eras = eras()
	return f


## A fase de teste com as três eras e o teto de tropas: 10 no começo, 12 com a ampliação da Fortificação
## (300 de Ouro) e 15 com a da Conquista (500).
static func fase_com_teto() -> FichaFase:
	var f := fase_com_eras()
	f.teto_de_tropas = 10
	f.eras[1].teto_de_tropas = 12
	f.eras[1].custo_do_teto = 300
	f.eras[2].teto_de_tropas = 15
	f.eras[2].custo_do_teto = 500
	return f


## Um registro novo, para os sistemas montados fora da partida.
static func registro(numero_de_rotas: int = 3) -> Registro:
	return Registro.new(numero_de_rotas)


## Uma lista de eventos com relógio próprio, para os sistemas montados fora da partida.
static func eventos() -> Eventos:
	return Eventos.new(Relogio.new())


## Tropas montadas fora da partida, sobre a fase e o mapa dados, com economia sem saldo.
static func tropas_sobre(fase: FichaFase, mapa: Mapa) -> Tropas:
	return Tropas.new(fase, mapa, Economia.new(0, 0), registro(), eventos())


## A formação com as medidas da fase de teste.
static func formacao_de_teste() -> Formacao:
	return Formacao.new(fase_de_teste())


static func inimigo(velocidade: float = 1.0, vidas_que_tira: int = 1) -> FichaUnidade:
	var u := FichaUnidade.new()
	u.id = &"inimigo_de_teste"
	u.nome = "Inimigo de teste"
	u.lado = FichaUnidade.Lado.INIMIGO
	u.linha = FichaUnidade.Linha.INFANTARIA
	u.nivel = 1
	u.vida = 100.0
	u.ataque = 10.0
	u.defesa = 0.0
	u.intervalo = 1.0
	u.raio = 3.0
	u.bloqueio = 1
	u.velocidade = velocidade
	u.vidas_que_tira = vidas_que_tira
	u.pontos_de_onda = 1
	u.comida_por_abate = 15
	u.ouro_por_abate = 8
	return u


static func grupo(inimigo_do_grupo: FichaUnidade, quantidade: int, rota: int) -> FichaGrupoDeOnda:
	var g := FichaGrupoDeOnda.new()
	g.inimigo = inimigo_do_grupo
	g.quantidade = quantidade
	g.rota = rota
	return g


static func onda(grupos: Array[FichaGrupoDeOnda]) -> FichaOnda:
	var o := FichaOnda.new()
	o.grupos = grupos
	return o


static func fase_com_ondas(ondas: Array[FichaOnda], espera: float = 10.0) -> FichaFase:
	var f := fase_de_teste()
	f.ondas = ondas
	f.espera_entre_ondas = espera
	return f


## Tropa do jogador de uma linha, com o custo pedido (GDD §4.1).
static func tropa_de(linha: FichaUnidade.Linha, custo: int) -> FichaUnidade:
	var nomes := { FichaUnidade.Linha.INFANTARIA: "infantaria", FichaUnidade.Linha.ARQUEIRO: "arqueiro", FichaUnidade.Linha.CAVALARIA: "cavalaria" }
	var u := FichaUnidade.new()
	u.id = StringName("%s_de_teste" % nomes[linha])
	u.nome = "%s de teste" % String(nomes[linha]).capitalize()
	u.lado = FichaUnidade.Lado.JOGADOR
	u.linha = linha
	u.nivel = 1
	u.vida = 100.0
	u.ataque = 10.0
	u.defesa = 0.0
	u.intervalo = 1.0
	u.raio = 3.0
	u.velocidade = 1.0
	u.bloqueio = 0 if linha == FichaUnidade.Linha.ARQUEIRO else 1
	u.a_distancia = linha == FichaUnidade.Linha.ARQUEIRO
	# A flecha do arqueiro anda 1 u por passo, como a da torre.
	u.velocidade_do_projetil = 20.0 if u.a_distancia else 0.0
	u.custo_comida = custo
	# As evoluções do GDD v0.11 §7.7 (#273); infantaria e cavalaria bloqueiam 2 na 2ª.
	var evolucoes := { FichaUnidade.Linha.INFANTARIA: [130, 220], FichaUnidade.Linha.ARQUEIRO: [90, 160], FichaUnidade.Linha.CAVALARIA: [200, 350] }
	u.custos_das_evolucoes = PackedInt32Array(evolucoes[linha])
	if linha != FichaUnidade.Linha.ARQUEIRO:
		u.bloqueios_das_evolucoes = PackedInt32Array([1, 2])
	return u


static func infantaria() -> FichaUnidade:
	return tropa_de(FichaUnidade.Linha.INFANTARIA, 70)


static func arqueiro() -> FichaUnidade:
	return tropa_de(FichaUnidade.Linha.ARQUEIRO, 50)


static func cavalaria() -> FichaUnidade:
	return tropa_de(FichaUnidade.Linha.CAVALARIA, 110)


## A mesma lista, tipada.
static func lista(fichas: Array) -> Array[FichaUnidade]:
	var tipada: Array[FichaUnidade] = []
	for ficha in fichas:
		tipada.append(ficha)
	return tipada


static func duas_infantarias() -> Array[FichaUnidade]:
	return lista([infantaria(), infantaria()])


## Mais rápida que a infantaria: a tropa com ela anda na velocidade da mais lenta.
static func cavalaria_rapida() -> FichaUnidade:
	var ficha := cavalaria()
	ficha.velocidade = 1.6
	return ficha


## Três inimigos na rota 0: com blocos de 5, um bloco só, no início da onda.
static func onda_a(inimigo_da_onda: FichaUnidade) -> FichaOnda:
	return onda([grupo(inimigo_da_onda, 3, 0)])


## Dois inimigos na rota 1: com blocos de 5, um bloco só, no início da onda.
static func onda_b(inimigo_da_onda: FichaUnidade) -> FichaOnda:
	return onda([grupo(inimigo_da_onda, 2, 1)])


static func preset(nome: String, unidades: Array[FichaUnidade]) -> FichaPreset:
	var p := FichaPreset.new()
	p.nome = nome
	p.unidades = unidades
	return p


## Tropa já parada no ponto, sem a caminhada desde o portão: criada pelo sistema `Tropas`, com
## o ponto de defesa definido e as unidades nos seus lugares do bloco.
static func tropa_parada(partida: Partida, unidades: Array[FichaUnidade], ponto: Posicao) -> Tropa:
	var tropa := partida.tropas.criar(unidades, ponto)
	partida.tropas.definir_ponto(tropa, ponto)
	partida.tropas.colocar_no_lugar(tropa)
	return tropa


## Tropa parada na rota 0, em `s`. Sem `unidades` (argumento omitido), duas infantarias; uma
## lista vazia passada de propósito é erro, não vira o padrão em silêncio.
static func tropa_parada_na_rota_0(partida: Partida, s: float, unidades: Variant = null) -> Tropa:
	var lista := duas_infantarias()
	if unidades != null:
		assert(not unidades.is_empty(), "tropa_parada_na_rota_0: lista de unidades vazia; omita o argumento para usar duas infantarias")
		lista.assign(unidades)
	return tropa_parada(partida, lista, Posicao.na_rota(0, s))
