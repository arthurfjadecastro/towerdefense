extends GutTest
# Os inimigos avulsos (pedido do John em 30/12/2026: "os inimigos estão vindo em blocos certinhos"): o pelotão, atrás dele, "1, 2 ou 3
# entre os intervalos", e aí o pelotão seguinte, "a sensação de que a todo o momento tem inimigos chegando". Com o chefe em campo eles continuam vindo, para
# as rotas ainda pedirem defesa. Não rendem Ouro.

const Fabrica := preload("res://testes/apoio/fabrica.gd")
const Ajuda := preload("res://testes/apoio/ajuda.gd")

const ESPERA := 10.0
const PASSOS := 200


## Duas ondas: a 1ª com 5 na rota 0; a 2ª com 10 na rota 0 (2 pelotões de 5) e 5 na rota 2 (1 pelotão).
func _fase(primeira: int, com_chefe := false) -> FichaFase:
	var i := Fabrica.inimigo()
	var da_1: Array[FichaGrupoDeOnda] = [Fabrica.grupo(i, 5, 0)]
	var da_2: Array[FichaGrupoDeOnda] = [Fabrica.grupo(i, 10, 0), Fabrica.grupo(i, 5, 2)]
	if com_chefe:
		da_2.append(Fabrica.grupo(Fabrica.chefe(), 1, 2))
	var fase := Fabrica.fase_com_ondas([Fabrica.onda(da_1), Fabrica.onda(da_2)] as Array[FichaOnda], ESPERA)
	fase.primeira_onda_com_avulsos = primeira
	return fase


func _entradas(fase: FichaFase, onda: int) -> Array[EntradaDeOnda]:
	var ondas := Ondas.new(fase, Economia.new(0, 0), Fabrica.registro(), Fabrica.eventos())
	for n in onda - 1:
		ondas.iniciar_proxima(0)
	ondas.entradas_de(100000)
	ondas.iniciar_proxima(0)
	return ondas.entradas_de(100000)


func _avulsos(entradas: Array[EntradaDeOnda]) -> Array[EntradaDeOnda]:
	return entradas.filter(func(e: EntradaDeOnda) -> bool: return e.avulso)


func test_sem_o_campo_a_fase_nao_tem_avulsos() -> void:
	assert_eq(_avulsos(_entradas(_fase(0), 2)).size(), 0)


func test_as_ondas_antes_da_primeira_nao_tem_avulsos() -> void:
	assert_eq(_avulsos(_entradas(_fase(2), 1)).size(), 0)


func test_de_um_a_tres_avulsos_por_pelotao_alem_dos_da_onda() -> void:
	var entradas := _entradas(_fase(2), 2)
	var avulsos := _avulsos(entradas)
	assert_eq(entradas.size() - avulsos.size(), 15, "a onda continua inteira")
	assert_eq(avulsos.map(func(e: EntradaDeOnda) -> int: return e.rota).count(0), 5, "2 pelotões na rota 0: 2 e 3")
	assert_eq(avulsos.map(func(e: EntradaDeOnda) -> int: return e.rota).count(2), 1, "1 pelotão na rota 2: 1")


## Os dois pelotões da rota 0 entram nos passos 0 e 100: atrás do primeiro, dois; atrás do
## segundo, dois separados e, mais atrás, um sozinho.
func test_os_avulsos_se_revezam_entre_os_pelotoes() -> void:
	var passos: Array[int] = []
	for e in _avulsos(_entradas(_fase(2), 2)):
		if e.rota == 0:
			passos.append(e.passo)
	assert_eq(passos, [35, 65, 130, 142, 170] as Array[int])


func test_o_avulso_mantem_a_distancia_do_pelotao_e_e_um_inimigo_so_no_toque() -> void:
	var entradas := _entradas(_fase(2), 2)
	var blocos := {}
	for e in entradas:
		if not e.avulso:
			blocos[e.bloco] = true
	for e in _avulsos(entradas):
		assert_eq(e.velocidade_de_marcha, 1.0, "na velocidade do pelotão")
		assert_false(blocos.has(e.bloco), "o bloco é só dele")
		blocos[e.bloco] = true


func test_o_chefe_nunca_e_avulso() -> void:
	for e in _avulsos(_entradas(_fase(2, true), 2)):
		assert_false(e.ficha.chefe)


func test_o_avulso_rende_comida_e_nao_rende_ouro() -> void:
	var p := Partida.new(_fase(1))
	p.chamar_primeira_onda()
	var avulso: Inimigo = null
	while avulso == null and p.relogio.passo < PASSOS:
		p.avancar_passo()
		for i in p.inimigos:
			if i.avulso:
				avulso = i
	assert_not_null(avulso, "um avulso entrou na onda 1")
	var comida := p.registro.comida_por_abate
	avulso.vida = 0.0
	p.avancar_passo()
	assert_gt(p.registro.comida_por_abate, comida)
	assert_eq(p.registro.ouro_por_abate, 0)
	assert_eq(p.registro.abates, 1, "conta para a barra das eras")


## Onda em que os avulsos saem dos pelotões (`FichaOnda.avulsos_rendem_ouro`): rendem o Ouro da ficha, mas não os que só
## acompanham o chefe.
func test_o_avulso_que_saiu_do_pelotao_rende_ouro_so_no_tempo_da_onda() -> void:
	var fase := _fase(2, true)
	fase.ondas[1].avulsos_rendem_ouro = true
	for e in _avulsos(_entradas(fase, 2)):
		assert_true(e.rende_ouro)
	var blocos := BlocosDaOnda.calcular(fase.ondas[1], 5, ESPERA)
	var da_volta := AvulsosDaOnda.calcular(fase.ondas[1], 2, blocos, ESPERA, 200, 1)
	assert_gt(da_volta.size(), 0)
	for e in da_volta:
		assert_false(e.rende_ouro)


## Com o chefe vivo, os avulsos voltam a cada volta da onda; sem ele, param, e a partida pode ser vencida.
func test_com_o_chefe_vivo_os_avulsos_continuam_e_param_quando_ele_cai() -> void:
	var fase := _fase(2, true)
	fase.vidas = 9999
	var p := Partida.new(fase)
	p.chamar_primeira_onda()
	var chefe: Inimigo = null
	var depois := 0
	var inicio_da_2 := -1
	while p.relogio.passo < 5 * PASSOS and p.em_curso():
		p.avancar_passo()
		if inicio_da_2 < 0 and p.ondas.iniciadas == 2:
			inicio_da_2 = p.relogio.passo
		for i in p.inimigos.duplicate():
			if i.ficha.chefe:
				chefe = i
				i.s = 0.0
			elif i.avulso and inicio_da_2 >= 0 and p.relogio.passo > inicio_da_2 + PASSOS + 5:
				depois += 1
				i.vida = 0.0
			else:
				i.vida = 0.0
	assert_not_null(chefe)
	assert_true(p.em_curso(), "com o chefe vivo a partida continua")
	assert_gte(depois, 6, "voltas a mais")
	chefe.vida = 0.0
	Ajuda.rodar(p, 3)
	assert_eq(p.ondas.entradas_de(1000000).size(), 0, "sem o chefe não entra mais ninguém")
	for i in p.inimigos:
		i.vida = 0.0
	Ajuda.rodar(p, 3)
	assert_eq(p.estado, Partida.Estado.VITORIA)


func test_o_chefe_que_ainda_nao_entrou_nao_corta_os_avulsos() -> void:
	var p := Partida.new(_fase(2, true))
	p.fase.vidas = 9999
	var ondas := p.ondas
	ondas.iniciar_proxima(0)
	ondas.iniciar_proxima(0)
	ondas.cuidar_dos_avulsos(1, false)
	assert_eq(_avulsos(ondas.entradas_de(1000000)).size(), 8, "2 e 3 na rota 0, 1 e 2 na do chefe")
