extends GutTest
# A fase real rodando de ponta a ponta, sem defesa e com defesa: só os testes de dados leem os `.tres`.

const Roteiro := preload("res://testes/apoio/roteiro.gd")
const Fabrica := preload("res://testes/apoio/fabrica.gd")


func _praia_sem_defesa() -> Partida:
	var partida := Partida.new(Catalogo.fase(&"praia_de_troia"))
	var acoes: Array[Dictionary] = [
		{ "passo": 0, "fazer": func(p: Partida) -> void: p.chamar_primeira_onda() },
	]
	Roteiro.rodar(partida, 20000, acoes)
	return partida


func test_praia_sem_defesa_termina_em_derrota() -> void:
	var partida := _praia_sem_defesa()
	assert_eq(partida.estado, Partida.Estado.DERROTA)
	assert_eq(partida.vidas, 0)


func test_praia_sem_defesa_mesmo_registro_e_mesmos_comandos() -> void:
	var a := _praia_sem_defesa()
	var b := _praia_sem_defesa()
	assert_eq(a.registro.como_texto(), b.registro.como_texto())
	assert_eq(a.comandos_como_texto(), b.comandos_como_texto())
	assert_eq(a.comandos_como_texto(), "0 chamar_primeira_onda")


## Duas compras de 3 infantarias e 2 arqueiros (o que o preset "Médio recurso" tinha quando vinha
## pronto) com a bandeira no meio da rota do centro e a primeira onda chamada; 1500 passos.
func _praia_com_defesa() -> Partida:
	var partida := Partida.new(Catalogo.fase(&"praia_de_troia"))
	var centro := partida.mapa.rotas[1]
	var meio := centro.ponto_em(centro.comprimento / 2.0)
	var inf := Catalogo.unidade(&"infantaria")
	var arq := Catalogo.unidade(&"arqueiro")
	var medio := Fabrica.lista([inf, inf, inf, arq, arq])
	var acoes: Array[Dictionary] = [
		{ "passo": 0, "fazer": func(p: Partida) -> void: assert_eq(p.mover_bandeira(meio), Recusa.NENHUMA) },
		{ "passo": 0, "fazer": func(p: Partida) -> void: assert_eq(p.comprar_tropa(medio), Recusa.NENHUMA) },
		{ "passo": 0, "fazer": func(p: Partida) -> void: assert_eq(p.comprar_tropa(medio), Recusa.NENHUMA) },
		{ "passo": 0, "fazer": func(p: Partida) -> void: assert_eq(p.chamar_primeira_onda(), Recusa.NENHUMA) },
	]
	Roteiro.rodar(partida, 1500, acoes)
	return partida


func test_praia_com_defesa_tem_abates_e_e_reproduzivel() -> void:
	var a := _praia_com_defesa()
	var b := _praia_com_defesa()
	assert_eq(a.relogio.passo, 1500)
	assert_gt(a.registro.abates, 0)
	# Âncoras de regressão, tiradas da execução na N9a; mudam com qualquer regra do combate, das
	# ondas ou do movimento: aí confira e atualize. Antes da N9a eram os mesmos 7 abates e as mesmas
	# 17 vidas, sem nenhuma unidade perdida: o excedente passava pelas unidades ocupadas. Agora 4
	# inimigos param e atacam sem estar bloqueados (decisão #64); as mesmas 3 vidas e nenhuma
	# unidade perdida. (Com o alcance medido pelo s de onde o inimigo saiu, morriam 5 unidades,
	# "3, 2, 0"; pela posição real, quem fica livre perto do ponto de defesa os bloqueia.)
	# Mudou na N9b: os arqueiros passaram a atirar. 18 vidas e 8 abates, 4 deles dos arqueiros.
	# Mudou na N9c (retirada e luta no caminho): as tropas ainda andam para a bandeira quando a onda
	# chega; agora a unidade de tropa andando serve de presa e a tropa andando bloqueia, atira e para
	# para lutar. Elas seguram a onda no caminho: 20 vidas e 10 abates, 8 deles dos arqueiros; 3
	# atacaram sem bloqueio e nenhum passou.
	assert_eq(a.vidas, 20)
	assert_eq(a.registro.abates, 10)
	assert_eq(a.registro.valor_de("abates por fonte"), "2, 8, 0, 0")
	assert_eq(a.registro.valor_de("unidades perdidas por linha"), "0, 0, 0")
	assert_eq(a.registro.valor_de("atacaram sem bloqueio por onda"), "0, 3")
	assert_eq(a.registro.valor_de("passaram sem bloqueio por onda"), "")
	assert_eq(a.registro.como_texto(), b.registro.como_texto())


## Uma tropa montada de 3 infantarias e 3 arqueiros (N9b) com a bandeira no meio da rota do centro
## e a primeira onda chamada, até a partida acabar.
func _praia_com_tres_e_tres() -> Partida:
	var partida := Partida.new(Catalogo.fase(&"praia_de_troia"))
	var centro := partida.mapa.rotas[1]
	var meio := centro.ponto_em(centro.comprimento / 2.0)
	var inf := Catalogo.unidade(&"infantaria")
	var arq := Catalogo.unidade(&"arqueiro")
	var tropa := Fabrica.lista([inf, inf, inf, arq, arq, arq])
	var acoes: Array[Dictionary] = [
		{ "passo": 0, "fazer": func(p: Partida) -> void: assert_eq(p.mover_bandeira(meio), Recusa.NENHUMA) },
		{ "passo": 0, "fazer": func(p: Partida) -> void: assert_eq(p.comprar_tropa(tropa), Recusa.NENHUMA) },
		{ "passo": 0, "fazer": func(p: Partida) -> void: assert_eq(p.chamar_primeira_onda(), Recusa.NENHUMA) },
	]
	Roteiro.rodar(partida, 20000, acoes)
	return partida


func test_praia_com_tres_infantarias_e_tres_arqueiros_os_arqueiros_abatem_e_e_reproduzivel() -> void:
	var a := _praia_com_tres_e_tres()
	var b := _praia_com_tres_e_tres()
	assert_ne(a.estado, Partida.Estado.EM_CURSO)
	assert_gt(a.registro.abates_por_fonte[Fonte.Tipo.ARQUEIRO], 0)
	# Âncoras de regressão, tiradas da execução na N9b: mudam com qualquer regra do combate, das
	# ondas ou do movimento; aí confira e atualize. Uma tropa só não segura as quatro ondas: derrota
	# no passo 4496, com 16 abates (11 dos arqueiros) e as 6 unidades perdidas, 4 delas para os
	# arqueiros inimigos.
	# Mudou na N9c (retirada e luta no caminho): a tropa luta a caminho da bandeira, parada e com os
	# arqueiros atirando, em vez de ser atacada andando. Derrota no passo 5280, com 27 abates (21 dos
	# arqueiros) e só 2 unidades perdidas, para os arqueiros inimigos: a tropa sobrevive, mas os
	# inimigos das outras rotas tiram as vidas.
	assert_eq(a.estado, Partida.Estado.DERROTA)
	assert_eq(a.registro.passos, 5280)
	assert_eq(a.registro.abates, 27)
	assert_eq(a.registro.valor_de("abates por fonte"), "6, 21, 0, 0")
	assert_eq(a.registro.valor_de("unidades perdidas por linha"), "1, 1, 0")
	assert_eq(a.registro.valor_de("unidades perdidas por linha do inimigo"), "0, 2, 0")
	assert_eq(a.registro.como_texto(), b.registro.como_texto())
	assert_eq(a.comandos_como_texto(), b.comandos_como_texto())


## Retirada e luta no caminho (N9c): duas tropas de 3 infantarias e 2 arqueiros compradas com a
## bandeira no portão, a primeira onda chamada e, só 10 s depois, as duas mandadas rota acima, para
## um quarto da rota do centro: no caminho elas encontram a onda descendo. 3000 passos. Devolve a
## partida e, da primeira tropa, quantos passos ela passou parada para lutar e se voltou a andar
## depois de lutar.
func _praia_mandadas_rota_acima() -> Array:
	var partida := Partida.new(Catalogo.fase(&"praia_de_troia"))
	var centro := partida.mapa.rotas[1]
	var acima := centro.ponto_em(centro.comprimento / 4.0)
	var inf := Catalogo.unidade(&"infantaria")
	var arq := Catalogo.unidade(&"arqueiro")
	var medio := Fabrica.lista([inf, inf, inf, arq, arq])
	assert_eq(partida.comprar_tropa(medio), Recusa.NENHUMA)
	assert_eq(partida.comprar_tropa(medio), Recusa.NENHUMA)
	assert_eq(partida.chamar_primeira_onda(), Recusa.NENHUMA)
	var tropa := partida.tropas.em_campo[0]
	var parada_para_lutar := 0
	var seguiu := false
	for n in 3000:
		if n == 200:
			for id in [1, 2]:
				assert_eq(partida.mover_tropa(id, acima), Recusa.NENHUMA)
		var antes := partida.mapa.ponto_de(tropa.posicao)
		partida.avancar_passo()
		if tropa.lutando_no_caminho:
			parada_para_lutar += 1
		elif parada_para_lutar > 0 and not partida.mapa.ponto_de(tropa.posicao).is_equal_approx(antes):
			seguiu = true
	return [partida, parada_para_lutar, seguiu]


func test_praia_tropas_mandadas_rota_acima_param_lutam_e_seguem_e_e_reproduzivel() -> void:
	var a: Array = _praia_mandadas_rota_acima()
	var b: Array = _praia_mandadas_rota_acima()
	var pa: Partida = a[0]
	var pb: Partida = b[0]
	gut.p("parada para lutar %d passos; seguiu: %s; abates %d; vidas %d; tropas %d" % [a[1], a[2], pa.registro.abates, pa.vidas, pa.tropas.em_campo.size()])
	assert_gt(a[1], 0, "a primeira tropa parou para lutar no caminho")
	assert_true(a[2], "e voltou a andar depois")
	assert_gt(pa.registro.abates, 0)
	assert_eq(pa.registro.como_texto(), pb.registro.como_texto())
	assert_eq(pa.comandos_como_texto(), pb.comandos_como_texto())
	assert_eq(a[1], b[1])


## Torres nos pontos 0 e 3 e a primeira onda chamada, sem tropas; 2000 passos.
func _praia_com_torres() -> Partida:
	var partida := Partida.new(Catalogo.fase(&"praia_de_troia"))
	var acoes: Array[Dictionary] = [
		{ "passo": 0, "fazer": func(p: Partida) -> void: assert_eq(p.construir_torre(0), Recusa.NENHUMA) },
		{ "passo": 0, "fazer": func(p: Partida) -> void: assert_eq(p.construir_torre(3), Recusa.NENHUMA) },
		{ "passo": 0, "fazer": func(p: Partida) -> void: assert_eq(p.chamar_primeira_onda(), Recusa.NENHUMA) },
	]
	Roteiro.rodar(partida, 2000, acoes)
	return partida


func test_praia_com_torres_abate_pelas_flechas_e_e_reproduzivel() -> void:
	var a := _praia_com_torres()
	var b := _praia_com_torres()
	assert_eq(a.relogio.passo, 2000)
	assert_gt(a.registro.abates, 0)
	assert_eq(a.registro.abates_por_fonte[Fonte.Tipo.TORRE], a.registro.abates, "sem tropas, todo abate é da torre")
	assert_eq(a.registro.valor_de("torres construídas"), "2")
	assert_eq(a.registro.como_texto(), b.registro.como_texto())
	assert_eq(a.comandos_como_texto(), b.comandos_como_texto())


func test_praia_comeca_com_os_tres_presets_vazios() -> void:
	var partida := Partida.new(Catalogo.fase(&"praia_de_troia"))
	assert_eq(partida.tropas.quantidade_de_presets(), 3)
	for i in 3:
		assert_true(partida.tropas.preset_vazio(i))
	var comida := partida.economia.comida
	assert_eq(partida.comprar_preset(0), Recusa.PRESET_VAZIO)
	assert_eq(partida.economia.comida, comida)
	assert_false(partida.tropas.tem_ultima())
	assert_eq(partida.comprar_preset(3), Recusa.PRESET_INVALIDO)


func test_praia_salvar_e_comprar_o_preset_e_outra_partida_comeca_vazia() -> void:
	var partida := Partida.new(Catalogo.fase(&"praia_de_troia"))
	assert_eq(partida.salvar_preset(0, Fabrica.duas_infantarias()), Recusa.NENHUMA)
	assert_eq(partida.comprar_preset(0), Recusa.NENHUMA)
	assert_eq(partida.registro.compras_por_preset, 1)
	var outra := Partida.new(Catalogo.fase(&"praia_de_troia"))
	assert_true(outra.tropas.preset_vazio(0))
	assert_eq(outra.comprar_preset(0), Recusa.PRESET_VAZIO)
