extends GutTest
# O arquivo de balanceamento (#264, pedido do John em 13/12/2026: "importante termos os números em
# variáveis para fácil ajustes" e "executar a organização em um arquivo"): `dados/balanceamento.tres`
# guarda os multiplicadores gerais sobre as fichas (1 = o da ficha) e o mínimo e o máximo de unidades
# por tropa. O catálogo aplica o balanceamento ao carregar as fichas e a fase; as regras recebem as
# fichas prontas. Números inteiros (custos, Comida e Ouro do abate) arredondam para cima.

const Fabrica := preload("res://testes/apoio/fabrica.gd")


func test_sem_ajuste_todo_multiplicador_e_1() -> void:
	var b := FichaBalanceamento.new()
	for nome in ["vida_dos_inimigos", "ataque_dos_inimigos", "defesa_dos_inimigos", "comida_do_abate", "ouro_do_abate",
			"vida_das_tropas", "ataque_das_tropas", "defesa_das_tropas", "custo_das_tropas",
			"dano_com_vantagem", "dano_com_desvantagem", "ataque_da_torre", "raio_da_torre", "custo_da_torre"]:
		assert_eq(b.get(nome), 1.0, nome)
	assert_eq(b.minimo_de_unidades_por_tropa, 2)
	assert_eq(b.maximo_de_unidades_por_tropa, 10)


func test_o_inimigo_recebe_os_multiplicadores_dos_inimigos() -> void:
	var b := FichaBalanceamento.new()
	b.vida_dos_inimigos = 1.5
	b.ataque_dos_inimigos = 2.0
	b.defesa_dos_inimigos = 0.5
	b.comida_do_abate = 0.75
	b.ouro_do_abate = 0.5
	b.vida_das_tropas = 3.0
	var base := Fabrica.inimigo()
	base.vida = 100.0
	base.ataque = 10.0
	base.defesa = 4.0
	base.comida_por_abate = 27
	base.ouro_por_abate = 15
	var pronta := b.unidade(base)
	assert_almost_eq(pronta.vida, 150.0, 0.0001)
	assert_almost_eq(pronta.ataque, 20.0, 0.0001)
	assert_almost_eq(pronta.defesa, 2.0, 0.0001)
	assert_eq(pronta.comida_por_abate, 21, "27 x 0,75 = 20,25, para cima")
	assert_eq(pronta.ouro_por_abate, 8, "15 x 0,5 = 7,5, para cima")
	assert_eq(base.vida, 100.0, "a ficha base não muda")
	assert_eq(base.comida_por_abate, 27, "a ficha base não muda")


func test_a_tropa_recebe_os_multiplicadores_das_tropas() -> void:
	var b := FichaBalanceamento.new()
	b.vida_das_tropas = 1.5
	b.ataque_das_tropas = 0.5
	b.defesa_das_tropas = 2.0
	b.custo_das_tropas = 0.9
	b.vida_dos_inimigos = 3.0
	var base := Fabrica.tropa_de(FichaUnidade.Linha.INFANTARIA, 75)
	base.vida = 180.0
	base.ataque = 18.0
	base.defesa = 20.0
	var pronta := b.unidade(base)
	assert_almost_eq(pronta.vida, 270.0, 0.0001)
	assert_almost_eq(pronta.ataque, 9.0, 0.0001)
	assert_almost_eq(pronta.defesa, 40.0, 0.0001)
	assert_eq(pronta.custo_comida, 68, "75 x 0,9 = 67,5, para cima")
	assert_eq(base.custo_comida, 75, "a ficha base não muda")


func test_a_torre_recebe_os_multiplicadores_da_torre_em_todos_os_niveis() -> void:
	var b := FichaBalanceamento.new()
	b.ataque_da_torre = 2.0
	b.raio_da_torre = 1.5
	b.custo_da_torre = 0.5
	var base := Fabrica.torre()
	var pronta := b.torre(base)
	assert_eq(pronta.custo_ouro, ceili(base.custo_ouro * 0.5 - 0.0001))
	assert_eq(pronta.niveis.size(), base.niveis.size())
	for i in base.niveis.size():
		assert_almost_eq(pronta.niveis[i].ataque_por_flecha, base.niveis[i].ataque_por_flecha * 2.0, 0.0001)
		assert_almost_eq(pronta.niveis[i].raio, base.niveis[i].raio * 1.5, 0.0001)
		assert_eq(pronta.niveis[i].custo_ouro, ceili(base.niveis[i].custo_ouro * 0.5 - 0.0001))
		assert_ne(pronta.niveis[i], base.niveis[i], "a ficha base não muda")


## O arquivo do jogo: só o abate mexido. Ouro do abate 25% a menos (pedido do John em 12/12/2026, #264).
## Mudou em 13/12/2026, pedido do John (#264: "deixar 30% mais fácil", "aumentar a comida já resolveria"):
## a Comida do abate, antes 0,75 junto com o Ouro, depois 0,975 (30% a mais: 0,75 x 1,3); o Ouro fica 0,75.
func test_o_balanceamento_do_jogo() -> void:
	var b := Catalogo.balanceamento()
	# Mudou em 13/12/2026, pedido do John (#264: "reduzir um pouco a comida 10%", depois da vitória com 3,3 mil de Comida sobrando):
	# a Comida do abate, antes 0,975, depois 0,8775 (0,975 x 0,9).
	# Mudou em 14/12/2026, pedido do John (#264: "cheguei ao final com mais de 6k de comida", opção A):
	# Comida do abate −20%, antes 0,8775, depois 0,702 (0,8775 x 0,8).
	# Mudou em 16/12/2026, pedido de John (balanceamento depois da derrota na 5ª onda): o abate volta
	# ao valor da ficha; Comida antes 0,702, depois 1,0; Ouro antes 0,75, depois 1,0.
	# Mudou em 17/12/2026, pedido de John (herói fraco e recurso escasso na 0c55077): abate 25% maior; antes 1,0 e 1,0,
	# depois 1,25 e 1,25.
	# Mudou em 18/12/2026, pedido de John (o dobro de inimigos em pelotões e muita comida sobrando): abate
	# −40%; antes 1,25 e 1,25, depois 0,75 e 0,75.
	# Mudou de novo em 18/12/2026, pedido de John ("tomei uma surra": abate de volta a 1,25 e pelotões de 10 a 15): antes 0,75, depois 1,25.
	# Mudou de novo em 18/12/2026, pedido de John (vitória com 20 vidas e muita sobra na 093d184; "avalie se é necessário os 3 e executar"; decisão do Claude: abate −20% e pelotões de até 12, sem força por onda): antes 1,25, depois 1,0.
	# Mudou em 29/12/2026, pedido do John (lutas longas, opção B: "não quero que seja um jogo de compra"): metade dos inimigos, 30% a mais de Comida em cada um; antes 1,0, depois 1,3.
	# Mudou em 30/12/2026, pedido do John ("a vinda deve ser constante", mais pressão e pelotão maior: 65% mais inimigos, pelotões de até 12): antes 1,3, para a Comida da partida não crescer junto.
	assert_almost_eq(b.comida_do_abate, 1.1, 0.0001)
	# Mudou em 20/12/2026, pedido do John (vitória com 3 estrelas comprando tudo e ~3.274 de Ouro sobrando na 333c135): Ouro do abate −20%; antes 1,0, depois 0,8. A Comida do abate não muda.
	# Mudou em 23/12/2026, pedido do John (vitória perfeita na b01870a comprando tudo, com 4.565 de Ouro sobrando): Ouro do abate, 0,8 → 0,5; a Comida não muda.
	# Mudou em 29/12/2026, pedido do John (lutas longas, opção B: "não quero que seja um jogo de compra"): metade dos inimigos, o dobro de Ouro em cada um; antes 0,5, depois 1,0.
	# Mudou em 30/12/2026, pedido do John ("a vinda deve ser constante", mais pressão e pelotão maior: 65% mais inimigos, pelotões de até 12): antes 1,0, para o Ouro da partida continuar igual.
	assert_almost_eq(b.ouro_do_abate, 0.6, 0.0001)
	# Mudou em 18/12/2026, pedido de John (o jogo ficou rápido e difícil: defesa das tropas +20%, 2000 de Ouro no começo, dano das torres +20%): ataque da torre antes 1,0,
	# depois 1,2 (vale para a torre de flechas e a catapulta).
	# Mudou em 20/12/2026, pedido do John (avaliação de balanceamento: as torres davam 40% do dano): antes 1,2,
	# depois 1,0; a torre de flechas perde os 20% e a ficha da catapulta sobe 20% (o dano dela não muda).
	# Mudou em 29/12/2026, pedido do John (lutas longas, opção B: "não quero que seja um jogo de compra"): a torre acompanha a vida; antes 1,0, depois 4,0.
	# Mudou de novo em 29/12/2026, pedido do John ("a luta em si está demorada"): de 4 para 2 vezes; antes 4,0, depois 2,0 (a torre e a vida dos dois lados).
	assert_almost_eq(b.ataque_da_torre, 2.0, 0.0001)
	# Mudou em 29/12/2026, pedido do John (lutas longas, opção B: "não quero que seja um jogo de compra"): a vida dos dois lados; antes 1,0, depois 4,0.
	assert_almost_eq(b.vida_dos_inimigos, 2.0, 0.0001)
	assert_almost_eq(b.vida_das_tropas, 2.0, 0.0001)
	for nome in ["ataque_dos_inimigos", "defesa_dos_inimigos",
			"ataque_das_tropas", "defesa_das_tropas", "custo_das_tropas",
			"raio_da_torre", "custo_da_torre"]:
		assert_eq(b.get(nome), 1.0, nome)
	assert_eq(b.minimo_de_unidades_por_tropa, 2)
	assert_eq(b.maximo_de_unidades_por_tropa, 10)


func test_o_catalogo_entrega_as_fichas_com_o_balanceamento() -> void:
	var base := load("res://dados/inimigos/fraco_infantaria_1.tres") as FichaUnidade
	assert_eq(base.ouro_por_abate, 12, "no arquivo, o valor base")
	# Mudou em 16/12/2026, pedido de John (balanceamento depois da derrota na 5ª onda: Heitor com vida 1200 e defesa 60, abate a 100% da ficha, 1500 de Comida e 900 de Ouro no começo, retorno de 25%): antes 9 (12 x 0,75), depois 12.
	# Mudou em 17/12/2026, pedido de John (herói fraco e recurso escasso na 0c55077): antes 12, depois 15 (12 x 1,25).
	# Mudou em 18/12/2026, pedido de John (o dobro de inimigos em pelotões, abate −40%): antes 15, depois 9 (12 x 0,75).
	# Mudou de novo em 18/12/2026, pedido de John ("tomei uma surra": abate de volta a 1,25 e pelotões de 10 a 15): antes 9, depois 15.
	# Mudou de novo em 18/12/2026, pedido de John (vitória com 20 vidas e muita sobra na 093d184; "avalie se é necessário os 3 e executar"; decisão do Claude: abate −20% e pelotões de até 12, sem força por onda): antes 15, depois 12 (12 x 1,0).
	# Mudou em 20/12/2026, pedido do John (vitória comprando tudo com Ouro sobrando na 333c135: Ouro do abate −20%, 1,0 → 0,8; 1300 de Ouro no começo): antes 12, depois 10 (12 x 0,8 = 9,6).
	# Mudou em 23/12/2026, pedido do John (vitória perfeita na b01870a comprando tudo, com 4.565 de Ouro sobrando): Ouro do abate, 0,8 → 0,5; antes 10, depois 6 (12 x 0,5).
	# Mudou em 29/12/2026, pedido do John (lutas longas, opção B: "não quero que seja um jogo de compra"): antes 6, depois 12.
	# Mudou em 30/12/2026, pedido do John ("a vinda deve ser constante", mais pressão e pelotão maior: 65% mais inimigos, pelotões de até 12): antes 12, "no jogo, 12 x 1,0.
	assert_eq(Catalogo.unidade(&"fraco_infantaria_1").ouro_por_abate, 8, "no jogo, 12 x 0,6 para cima")
	assert_eq(Catalogo.unidade(&"fraco_infantaria_1"), Catalogo.unidade(&"fraco_infantaria_1"),
			"sempre a mesma ficha pronta")


func test_a_fase_do_catalogo_usa_as_mesmas_fichas_prontas() -> void:
	var fase := Catalogo.fase(&"praia_de_troia")
	assert_eq(fase.torre, Catalogo.torre())
	var vistos := 0
	for onda in fase.ondas:
		for grupo in onda.grupos:
			assert_eq(grupo.inimigo, Catalogo.unidade(grupo.inimigo.id), "inimigo %s pronto" % grupo.inimigo.id)
			vistos += 1
	assert_gt(vistos, 0)
	for preset in fase.presets:
		for unidade in preset.unidades:
			assert_eq(unidade, Catalogo.unidade(unidade.id))


func test_a_composicao_usa_o_minimo_e_o_maximo_do_balanceamento() -> void:
	var b := Catalogo.balanceamento()
	assert_eq(Composicao.MINIMO_DE_UNIDADES, b.minimo_de_unidades_por_tropa)
	assert_eq(Composicao.MAXIMO_DE_UNIDADES, b.maximo_de_unidades_por_tropa)
