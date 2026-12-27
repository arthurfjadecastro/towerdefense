extends "res://testes/apoio/base_de_tela.gd"
# O herói na tela (#277, provisório): o retrato no canto inferior esquerdo (pedido do John em 16/12/2026),
# acima da faixa da seleção, com a vida e o Favor; o toque nele seleciona o herói e mostra os status; caído,
# fica cinza com a contagem e, acabada a espera, o toque revive pagando o Favor. O herói não se junta.

const Fabrica := preload("res://testes/apoio/fabrica.gd")
const CENA := preload("res://telas/partida/tela_partida.tscn")

var _vp: SubViewport


func _montar(com_heroi := true) -> TelaPartida:
	_vp = SubViewport.new()
	_vp.size = Vector2i(1080, 1920)
	add_child_autofree(_vp)
	var tela: TelaPartida = CENA.instantiate()
	tela.configurar_fase(Fabrica.fase_com_heroi() if com_heroi else Fabrica.fase_de_teste())
	tela.configurar_cartas(Fabrica.lista([Fabrica.infantaria(), Fabrica.arqueiro(), Fabrica.cavalaria()]))
	_vp.add_child(tela)
	tela.set_process(false)
	await wait_process_frames(2)
	return tela


func _no(tela: TelaPartida, nome: String) -> Control:
	return tela.get_node("%" + nome)


func _retrato(tela: TelaPartida) -> RetratoDoHeroi:
	return _no(tela, "RetratoDoHeroi") as RetratoDoHeroi


## Um quadro da tela sem o relógio andar.
func _quadro(tela: TelaPartida) -> void:
	tela._process(0.0)


func _derrubar(tela: TelaPartida) -> void:
	tela.partida.heroi.tropa().unidades[0].vida = 0.0
	tela.partida.avancar_passo()
	_quadro(tela)


## Mudou em 21/12/2026, pedido do John ("o identificador do Herói Heitor deve ser maior e ficar mais abaixo na
## base do lado esquerdo do Castelo"): o retrato, antes com 116 de diâmetro e acima do lugar da faixa da
## seleção, depois com 150 e descido até a margem de baixo, na base à esquerda do castelo; a faixa da
## seleção começa à direita dele e não o cobre. Antes `test_o_retrato_fica_no_canto_inferior_esquerdo_acima_da_faixa`.
func test_o_retrato_fica_maior_na_base_a_esquerda_do_castelo() -> void:
	var tela := await _montar()
	var retrato := _retrato(tela)
	assert_true(retrato.visible)
	var area := retrato.get_global_rect()
	assert_lt(area.position.x, 60.0, "encostado à esquerda")
	assert_gte(area.size.x, 150.0, "maior: 150 de diâmetro")
	assert_lte(area.end.y, 1920.0 - PecasDePainel.MARGEM_DE_BAIXO + 0.5, "acima da margem de baixo")
	assert_gt(area.end.y, 1920.0 - PecasDePainel.MARGEM_DE_BAIXO - 40.0, "descido até a base")


func test_sem_heroi_nao_ha_retrato() -> void:
	var tela := await _montar(false)
	assert_false(_retrato(tela).visible)


## Mudou em 26/12/2026, pedido do John: o Favor saiu do retrato para a barra do topo ("Favor\n100" antes, "100"
## ao lado do raio depois).
func test_o_retrato_mostra_a_vida_e_a_barra_do_topo_o_favor() -> void:
	var tela := await _montar()
	var retrato := _retrato(tela)
	assert_eq((_no(tela, "Favor") as Label).text, "100")
	assert_eq(retrato.fracao_da_vida_no_desenho(), 1.0)
	tela.partida.heroi.tropa().unidades[0].vida = 150.0
	tela.partida.economia.favor = 130
	_quadro(tela)
	assert_eq(retrato.fracao_da_vida_no_desenho(), 0.25)
	assert_eq((_no(tela, "Favor") as Label).text, "130")


func test_o_rosto_vem_da_folha_do_heroi() -> void:
	var tela := await _montar()
	assert_true(_retrato(tela).tem_rosto())


## Mudou em 26/12/2026, pedido do John (painel de informação à esquerda no lugar da faixa e do card do chefe): antes o texto
## "Heitor · Vida 600/600 · Ataque 45 · Defesa 35 · Bloqueia 1".
func test_tocar_no_retrato_seleciona_o_heroi_e_mostra_os_status() -> void:
	var tela := await _montar()
	(_no(tela, "BotaoDoRetrato") as Button).pressed.emit()
	_quadro(tela)
	assert_eq(tela.tropa_selecionada, tela.partida.heroi.tropa().id)
	assert_eq((_no(tela, "PainelDeInformacao") as PainelDeInformacao).descricao(),
			"Heitor · Herói de Troia · Vida 600 / 600 · Ataque 45 · Defesa 35")
	tela.partida.heroi.tropa().unidades[0].vida = 412.3
	_quadro(tela)
	assert_string_contains((_no(tela, "PainelDeInformacao") as PainelDeInformacao).descricao(), "Vida 413 / 600")


func test_caido_mostra_a_contagem_e_depois_reviver() -> void:
	var tela := await _montar()
	var retrato := _retrato(tela)
	_derrubar(tela)
	assert_true(retrato.caido_no_desenho())
	assert_eq(retrato.fracao_da_vida_no_desenho(), 0.0)
	assert_eq((_no(tela, "EstadoDoHeroi") as Label).text, "Volta em\n60 s")
	for _i in 600:
		tela.partida.avancar_passo()
	_quadro(tela)
	assert_eq((_no(tela, "EstadoDoHeroi") as Label).text, "Volta em\n30 s")
	(_no(tela, "BotaoDoRetrato") as Button).pressed.emit()
	assert_eq(tela.partida.heroi.estado, Heroi.Estado.CAIDO, "na espera o toque não revive")
	for _i in 600:
		tela.partida.avancar_passo()
	_quadro(tela)
	var estado := _no(tela, "EstadoDoHeroi") as Label
	assert_eq(estado.text, "Reviver\n150")
	assert_eq(estado.get_theme_color("font_color"), RetratoDoHeroi.COR_SEM_FAVOR, "100 de Favor não paga")
	(_no(tela, "BotaoDoRetrato") as Button).pressed.emit()
	assert_eq(tela.partida.heroi.estado, Heroi.Estado.CAIDO)
	tela.partida.economia.favor = 200
	_quadro(tela)
	assert_eq(estado.get_theme_color("font_color"), Color.WHITE)
	(_no(tela, "BotaoDoRetrato") as Button).pressed.emit()
	assert_eq(tela.partida.heroi.estado, Heroi.Estado.EM_CAMPO)
	assert_eq(tela.partida.economia.favor, 50)
	assert_false(retrato.caido_no_desenho())
	assert_eq(estado.text, "")


func test_o_heroi_selecionado_nao_se_junta_nem_recebe_juncao() -> void:
	var tela := await _montar()
	assert_eq(tela.partida.comprar_tropa(Fabrica.duas_infantarias()), Recusa.NENHUMA)
	var heroi := tela.partida.heroi.tropa().id
	var outra := tela.partida.tropas.em_campo[1].id
	tela._selecao.selecionar(heroi)
	assert_false(tela._selecao.pode_juntar(outra))
	tela._selecao.selecionar(outra)
	assert_false(tela._selecao.pode_juntar(heroi))


## Com um painel de baixo aberto (o castelo) o retrato sai, como a faixa da seleção; fechado, volta.
func test_o_retrato_sai_com_o_painel_de_baixo_aberto() -> void:
	var tela := await _montar()
	tela._paineis.abrir(DonoDosPaineis.PainelAberto.CASTELO)
	_quadro(tela)
	assert_false(_retrato(tela).visible)
	tela._paineis.fechar()
	_quadro(tela)
	assert_true(_retrato(tela).visible)


## Pedido do John em 26/12/2026 ("a imagem do Heitor está bem estranha, esticada"): antes 26 pixels da folha
## iam esticados 5,6 vezes, com suavização; depois, um recorte maior, em 4 vezes exatas, com o pixel nítido.
func test_o_rosto_vai_em_escala_inteira_com_o_pixel_nitido() -> void:
	var tela := await _montar()
	var retrato := _retrato(tela)
	assert_eq(retrato.texture_filter, CanvasItem.TEXTURE_FILTER_NEAREST)
	assert_eq(retrato.escala_do_rosto(), 4.0)


## Pedido do John em 27/12/2026: caído e já podendo voltar, o retrato pulsa para chamar o jogador.
func test_o_retrato_pulsa_so_quando_da_para_reviver() -> void:
	var tela := await _montar()
	var retrato := _retrato(tela)
	tela._process(0.0)
	assert_false(retrato.esta_chamando(), "em campo")
	tela.partida.economia.favor = 200
	tela.partida.heroi.tropa().unidades[0].vida = 0.0
	while tela.partida.heroi.estado != Heroi.Estado.CAIDO:
		tela.partida.avancar_passo()
	tela._process(0.0)
	assert_false(retrato.esta_chamando(), "na espera")
	while tela.partida.heroi.passos_para_reviver() > 0:
		tela.partida.avancar_passo()
	tela.partida.economia.favor = 0
	tela._process(0.0)
	assert_false(retrato.esta_chamando(), "sem o Favor")
	tela.partida.economia.favor = 200
	tela._process(0.0)
	assert_true(retrato.esta_chamando())
	var maior := 0.0
	var fim := Time.get_ticks_msec() + int(RetratoDoHeroi.SEGUNDOS_DO_PULSO * 1500)
	while Time.get_ticks_msec() < fim:
		await wait_process_frames(1)
		retrato.atualizar()
		maior = maxf(maior, retrato.scale.x)
	assert_gt(maior, 1.02, "o tamanho pulsa")
	retrato.botao_do_retrato.pressed.emit()
	assert_eq(tela.partida.heroi.estado, Heroi.Estado.EM_CAMPO)
	assert_false(retrato.esta_chamando())
	assert_eq(retrato.scale, Vector2.ONE, "volta ao tamanho dele")
