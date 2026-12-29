extends "res://testes/apoio/base_de_tela.gd"
# A praia de Troia inteira jogada pela tela (R1, #118): a `TelaPartida` com a fase do catálogo, sem o
# processamento automático, `_process` com um tempo de quadro fixo e em 2x. Todo comando entra pelos
# nós da tela (botões da barra, painel do castelo, card da torre, sinalizadores, menu) e pelos
# toques no mapa entregues pelo viewport (desde o #200 também o castelo), nunca pela partida, menos a
# ordem que leva cada tropa comprada pelo roteiro ao ponto dela: ela é dada pela partida, no mesmo passo
# da compra e no mesmo ponto que o toque escolhia até o #233. Mudou no #252: antes a partida escolhia o
# ponto antes da compra, pela regra que escolhia antes o ponto das próximas compras (retirada no #252).
# Não fixa quem ganha: fixa que a fase chega ao resultado
# sem erro e que a tela fica limpa no fim. A partida roda uma vez só no arquivo.
# Mudou no #202: roda na fase de ensaio (`FaseDeEnsaio`, a praia com vidas que não acabam), para
# atravessar as dez ondas qualquer que seja o equilíbrio; antes a fase real.

const CENA := preload("res://telas/partida/tela_partida.tscn")
const Roteiro := preload("res://testes/apoio/roteiro.gd")
const ToqueDireto := preload("res://testes/apoio/toque_direto.gd")
const MontagemPelaTela := preload("res://testes/apoio/montagem_pela_tela.gd")
const FaseDeEnsaio := preload("res://testes/apoio/fase_de_ensaio.gd")
const TropaNoPonto := preload("res://testes/apoio/tropa_no_ponto.gd")
## Um quadro de 0,2 s em 2x: 8 passos por quadro (o teto do relógio em 2x é 16).
const DELTA := 0.2
const LIMITE_DE_QUADROS := 4000
## O roteiro olha o saldo e gasta a cada tantos quadros (25 quadros = 10 s de partida em 2x).
const GASTAR_A_CADA := 25
## A tropa da ordem de movimento (`Roteiro.escolher_a_ordem`) vai para mais perto do castelo na rota B,
## longe das outras tropas (ou na seguinte, se ela já defende na B).
const ROTA_DA_ORDEM := 1
const DESTINO_DA_ORDEM := 0.8
## Só as rotas A e B recebem tropas, no começo e nos reforços: a rota C fica sem tropa de propósito, para
## inimigos passarem e o registro ter vidas perdidas por rota e por onda a conferir. Difere de propósito
## de `Roteiro.ROTAS_DO_COMECO` (as rotas com tropa só no começo; lá o reforço pode ir para a C) e vai
## na ordem A, B (lá B, A): os ids das tropas, a ordem de movimento e o replay dependem dela.
const ROTAS_DEFENDIDAS := [0, 1]
## As torres nesta ordem, a primeira no começo e as outras quando o Ouro der (`Roteiro.torre_a_comprar`);
## mudou no #208, antes as três no começo. Difere de propósito de `Roteiro.PONTOS_DE_TORRE` no terceiro
## ponto: aqui o 3, que só alcança o fim da rota C, para ela continuar deixando inimigos passarem; lá o
## 1, que defende a C. No #208: o Ouro inicial, 500, pagava uma torre, e a terceira torre não chegava a
## ser construída em nenhum dos dois.
## Mudou no #250: a primeira torre sai do começo evoluída duas vezes (os 750 do Ouro inicial,
## `Roteiro.EVOLUCOES_DA_PRIMEIRA_TORRE`), e com o abate em dobro a terceira torre passa a ser
## construída nos dois (aqui no ponto 3, no passo 6600).
const PONTOS_DE_TORRE := [2, 0, 3]
## Os passos entre duas conferências de que toda torre construída tem onde o dedo a toque.
const AMOSTRA_A_CADA := 200
const INFANTARIA := 0
const ARQUEIRO := 1
## O reforço, montado nas cartas ou, alternando, carregado por Repetir: 2 infantarias e 2 arqueiros (o
## que o preset 1 guardava antes de os presets saírem do painel, #203 e pedido #221).
const REFORCO := [INFANTARIA, INFANTARIA, ARQUEIRO, ARQUEIRO]
## As compras por montagem da defesa do começo (3 infantarias e 2 arqueiros em cada rota defendida):
## o reforço alterna montagem e Repetir contando só as que vêm depois delas.
const COMPRAS_DA_DEFESA := 4
## Na pausa tática e no menu o jogo fica parado por estes quadros.
const QUADROS_PARADO := 5
## Quanto os nós fora das três reservas de peças crescem do começo ao fim da partida: peças que têm dono,
## criadas no primeiro uso e depois reaproveitadas, ou que seguem o jogo. +26 traços da rota tracejada do
## sinalizador (#206, a rota mais longa tocada), até +6 faixas do caminho da tropa da ordem de movimento
## (da frente da rota A à rota B), -1 sinalizador, que some no fim; e +1 por torre construída, que o
## teste soma pelo registro (mudou no #208: antes +3 torres fixas, as três do começo, e a constante 34). As
## linhas até o atirador (`DesenhoDosAvisos`, uma por tropa sob flechas ao mesmo tempo, reaproveitadas)
## ficam fora desta conta: são uma reserva que cresce até o pico de uso, e o pico muda com o equilíbrio;
## o teste soma as criadas e confere que não passam do pico amostrado (`Picos.linhas_ate_o_atirador`). Um
## nó a mais do que isso no fim é nó sem dono.
## No #255 (legibilidade sobre o mapa pintado) o traço, a faixa e a linha ganharam um contorno escuro, mas
## na mesma malha da peça (`ContornoEscuro`, cor por vértice): cada um continua sendo um nó, e a conta
## continua 26 + 6 - 1 = 31.
## Mudou em 12/12/2026, pedido do John (#264): com a arte das torres, cada torre construída são 5 nós
## (o corpo, os 3 lugares de arqueiro do topo e o parapeito da frente), antes 1 (o cilindro).
const CRESCIMENTO_FORA_DAS_RESERVAS_SEM_TORRES := 31
const NOS_POR_TORRE := 5

var _vp: SubViewport


## Os picos de uso das três reservas de peças (#207), amostrados depois de cada quadro: é o mesmo
## estado que o desenho acabou de desenhar, então a amostra não perde pico.
##
## Os corpos entram na conta porque são peças da mesma reserva: quem morre fica no chão como corpo por
## `AnimacaoDaUnidade.TEMPO_DO_CORPO`, numa peça à parte que o `AnimacaoDoLado` põe como filha do nó
## do desenho (inimigos e tropas) e também nunca destrói.
class Picos:
	## Inimigos em campo, por linha: o desenho dos inimigos tem uma lista de peças por linha.
	var inimigos_por_linha := {}
	var corpos_de_inimigo := 0
	## Mudou em 16/12/2026, pedido de John (#278): o chefe tem peças à parte e um nome em cima. Antes
	## todo inimigo contava na sua linha; depois o chefe conta aqui, e o nome soma uma peça.
	var chefes := 0
	## Unidades e tropas com unidades: uma peça por unidade e um número por tropa.
	var unidades := 0
	var tropas := 0
	var corpos_de_unidade := 0
	var flechas := 0
	## Impactos de flecha visíveis ao mesmo tempo (#264): uma peça por impacto.
	var impactos := 0
	## Linhas até o atirador visíveis ao mesmo tempo (#202).
	var linhas_ate_o_atirador := 0

	func amostrar(tela: TelaPartida) -> void:
		var por_linha := {}
		var agora_chefes := 0
		for inimigo in tela.partida.inimigos:
			if inimigo.ficha.chefe:
				agora_chefes += 1
				continue
			por_linha[inimigo.ficha.linha] = por_linha.get(inimigo.ficha.linha, 0) + 1
		chefes = maxi(chefes, agora_chefes)
		for linha in por_linha:
			inimigos_por_linha[linha] = maxi(inimigos_por_linha.get(linha, 0), por_linha[linha])
		corpos_de_inimigo = maxi(corpos_de_inimigo, tela.desenho.corpos_visiveis())
		var agora_unidades := 0
		var agora_tropas := 0
		for tropa in tela.partida.tropas.em_campo:
			if not tropa.unidades.is_empty():
				agora_unidades += tropa.unidades.size()
				agora_tropas += 1
		unidades = maxi(unidades, agora_unidades)
		tropas = maxi(tropas, agora_tropas)
		corpos_de_unidade = maxi(corpos_de_unidade, tela.desenho_de_tropas.corpos_visiveis())
		flechas = maxi(flechas, tela.partida.projeteis.em_voo.size())
		impactos = maxi(impactos, tela.desenho_de_flechas.impactos_visiveis())
		var avisos := tela.get_node("DesenhoDosAvisos") as DesenhoDosAvisos
		linhas_ate_o_atirador = maxi(linhas_ate_o_atirador, avisos.linhas_visiveis())

	## O que a reserva dos inimigos pode ter: o pico de cada linha mais o de corpos, e o dos chefes com
	## o nome deles.
	func limite_dos_inimigos() -> int:
		var total := corpos_de_inimigo + chefes + (1 if chefes > 0 else 0)
		for linha in inimigos_por_linha:
			total += inimigos_por_linha[linha]
		return total

	## O que a reserva das tropas pode ter: uma peça por unidade, um número por tropa e os corpos.
	func limite_das_tropas() -> int:
		return unidades + tropas + corpos_de_unidade

	func como_texto() -> String:
		return "inimigos por linha %s, %d chefes, %d corpos de inimigo; %d unidades, %d tropas, %d corpos de unidade; %d flechas; %d impactos; %d linhas até o atirador" % [
				inimigos_por_linha, chefes, corpos_de_inimigo, unidades, tropas, corpos_de_unidade, flechas, impactos,
				linhas_ate_o_atirador]


## O que a partida jogada pela tela deixou para os testes conferirem.
class Jogo:
	var tela: TelaPartida
	var quadros := 0
	var nos_no_comeco := 0
	var nos_no_fim := 0
	## Nós fora das três reservas de peças (desenho dos inimigos, das tropas e das flechas).
	var fora_das_reservas_no_comeco := 0
	var fora_das_reservas_no_fim := 0
	## Filhos de cada reserva no fim: peças e corpos dos inimigos; peças, números e corpos das
	## unidades; flechas.
	var reserva_dos_inimigos := 0
	var reserva_das_tropas := 0
	var reserva_das_flechas := 0
	var reserva_dos_impactos := 0
	## Filhos do desenho dos avisos no começo e no fim: o que cresce são as linhas até o atirador (#202).
	var avisos_no_comeco := 0
	var avisos_no_fim := 0
	## Se o painel do castelo foi aberto na onda 10, para o resultado fechá-lo.
	var abriu_o_castelo := false
	var picos := Picos.new()
	var milissegundos := 0
	## Passo -> estado, no fim do primeiro quadro depois de cada começo de onda (pelo painel, antecipada
	## ou pelo relógio), para comparar com o replay.
	var resumos := {}
	var ondas_resumidas := 0
	## Quantas vezes as torres foram amostradas (a cada 200 passos) e as que, numa amostra, não tinham
	## ponto tocável: "ponto tal no passo tal".
	var amostras := 0
	## Pares torre/amostra conferidos e amostras em que mais de uma torre já estava construída (#208: o
	## roteiro constrói a segunda torre com o Ouro dos abates).
	var pares := 0
	var amostras_com_mais_de_uma_torre := 0
	var proxima_amostra := 0
	var torres_sem_toque: PackedStringArray = []
	## Reforços comprados e mandados pelo roteiro (#252: cada um recebe uma ordem de movimento).
	var reforcos := 0


static var _jogo: Jogo
## O replay, só no núcleo, dos comandos que a tela deu, e o que foi visto passo a passo nele.
static var _replay: Partida
static var _conferencia: Roteiro.Conferencia
static var _resumos_do_replay := {}


## A tela vive entre os testes do arquivo (a partida roda uma vez só) e sai no fim.
func after_all() -> void:
	super.after_all()
	_jogo = null
	_replay = null
	_conferencia = null
	_resumos_do_replay = {}
	if is_instance_valid(_vp):
		_vp.free()


func _montar() -> TelaPartida:
	_vp = SubViewport.new()
	_vp.size = Vector2i(1080, 1920)
	add_child(_vp)
	var tela: TelaPartida = CENA.instantiate()
	tela.configurar_fase(FaseDeEnsaio.praia())
	_vp.add_child(tela)
	tela.set_process(false)
	await wait_process_frames(2)
	return tela


func _apertar(tela: TelaPartida, nome: String) -> void:
	_tocar_no_botao(tela.get_node("%" + nome) as Button, nome)


## Toca no botão como o dedo tocaria: só se ele está visível na árvore e ligado. (O `pressed.emit()`
## sozinho passaria por cima de um botão escondido ou apagado por engano, e o teste não veria.)
func _tocar_no_botao(botao: Button, nome: String) -> void:
	var pode := botao.is_visible_in_tree() and not botao.disabled
	assert_true(botao.is_visible_in_tree(), "o botão %s está visível" % nome)
	assert_false(botao.disabled, "o botão %s está ligado" % nome)
	if pode:
		botao.pressed.emit()


## Um clique de verdade no mapa, entregue pelo viewport (passa pela escolha de quem recebe o toque).
## O ponto tem de estar dentro da tela e cair no mapa, não num painel ou botão por cima dele. Espera
## um quadro antes, como o dedo: um painel que acabou de aparecer só se arruma no quadro seguinte.
func _clicar(tela: TelaPartida, posicao: Vector2) -> void:
	await wait_process_frames(1)
	assert_true(Rect2(Vector2.ZERO, _vp.size).has_point(posicao), "o toque em %s está dentro da tela" % posicao)
	var movimento := InputEventMouseMotion.new()
	movimento.position = posicao
	movimento.global_position = posicao
	_vp.push_input(movimento)
	assert_eq(_vp.gui_get_hovered_control(), tela, "o toque em %s cai no mapa, não num painel" % posicao)
	for pressionado in [true, false]:
		var evento := InputEventMouseButton.new()
		evento.button_index = MOUSE_BUTTON_LEFT
		evento.pressed = pressionado
		evento.position = posicao
		evento.global_position = posicao
		_vp.push_input(evento)
	await wait_process_frames(1)


func _visivel(tela: TelaPartida, nome: String) -> bool:
	return (tela.get_node("%" + nome) as CanvasItem).visible


## A tropa comprada agora vai para o ponto do mapa, pela partida, no mesmo passo da compra. O ponto passa
## pela tela e volta, como o toque fazia, para a partida receber o mesmo ponto. Mudou no #252: antes a
## partida escolhia o ponto antes da compra, pela regra retirada no #252 (a tela não tinha gesto para ela
## desde o #233).
func _mandar_a_comprada(tela: TelaPartida, ponto: Vector2) -> void:
	assert_eq(TropaNoPonto.mandar_a_comprada(tela.partida, tela.vista.no_mapa(tela.vista.na_tela(ponto))), Recusa.NENHUMA,
			"a tropa comprada foi mandada para %s" % ponto)


## O toque no castelo não pega nenhuma tropa: pela regra do toque (#200), a tropa que acaba de sair do
## portão, logo abaixo do corpo do castelo, fica com o toque. Mudou no #202: com a ordem de movimento na
## tropa viva mais antiga, numa rodada uma tropa recém-comprada saía do portão no quadro em que o roteiro
## abria o castelo; o roteiro espera o primeiro quadro da onda 10 com o castelo livre.
## Pergunta como a seleção pergunta: as áreas das tropas na tela, escolhidas por `AlvoDoToque`.
func _castelo_livre(tela: TelaPartida) -> bool:
	var areas: Array[Rect2] = []
	var ids: Array[int] = []
	for tropa in tela.partida.tropas.em_campo:
		if not tropa.unidades.is_empty():
			areas.append(tela.desenho_de_tropas.area_na_tela(tropa, tela.vista.camera))
			ids.append(tropa.id)
	return AlvoDoToque.escolher(ToqueDireto.ponto_do_castelo(tela), areas, ids) == 0


## O desenho dos avisos é um nó filho da tela, pelo nome.
static func _desenho_dos_avisos(tela: TelaPartida) -> DesenhoDosAvisos:
	return tela.get_node("DesenhoDosAvisos") as DesenhoDosAvisos


## A compra da ordem de movimento sem tropa viva: `Roteiro.TROPA_DA_ORDEM` montada nas cartas (a carta de
## cada tropa está na ordem de `Catalogo.TROPAS`), se a Comida der. Sem tropa viva, nenhuma disputa o
## toque no castelo, que abre o painel no mesmo quadro. Mudou no #208: antes o reforço.
func _comprar_a_tropa_da_ordem_pelo_painel(tela: TelaPartida) -> bool:
	if not Roteiro.cabe_a_tropa_da_ordem(tela.partida):
		return false
	var cartas: Array[int] = []
	for ficha in Roteiro.tropa_da_ordem():
		cartas.append(Catalogo.TROPAS.find(ficha.id))
	var antes := tela.partida.registro.tropas_compradas
	ToqueDireto.tocar_no_castelo(tela)
	assert_true(_visivel(tela, "PainelDoCastelo"), "o toque no castelo abriu o painel")
	MontagemPelaTela.montar_e_comprar(tela, cartas, _tocar_no_botao)
	_apertar(tela, "BotaoFecharCastelo")
	return tela.partida.registro.tropas_compradas > antes


## Abre o painel do castelo tocando no corpo dele.
func _abrir_o_castelo(tela: TelaPartida) -> void:
	await _clicar(tela, ToqueDireto.ponto_do_castelo(tela))
	assert_true(_visivel(tela, "PainelDoCastelo"), "o toque no castelo abriu o painel")


## A era seguinte pela aba Evoluir Castelo do painel do castelo (#272): um toque em Evoluir (antes de
## 20/12/2026, Evoluir e Confirmar).
func _evoluir_a_era(tela: TelaPartida) -> void:
	var em_obra := tela.partida.castelo.era_em_obra
	await _abrir_o_castelo(tela)
	_apertar(tela, "AbaEvolucoes")
	tela._process(0.0)
	_apertar(tela, "BotaoEvoluirEra")
	_apertar(tela, "BotaoFecharCastelo")
	assert_ne(tela.partida.castelo.era_em_obra, em_obra, "a obra da era começou pelo painel")


## Abre o painel do castelo, toca nas cartas e em Treinar tropa.
func _treinar(tela: TelaPartida, cartas: Array) -> void:
	await _abrir_o_castelo(tela)
	MontagemPelaTela.montar_e_comprar(tela, cartas, _tocar_no_botao)
	_apertar(tela, "BotaoFecharCastelo")


## O centro do corpo da torre `indice` na tela, ou o do ponto vazio no chão: pela regra do toque (T9,
## #163), ali o toque é da torre, com as tropas do jeito que estiverem.
func _toque_na_torre(tela: TelaPartida, indice: int) -> Vector2:
	var torre := tela.partida.torres.no_ponto(indice)
	if torre != null:
		return tela.vista.centro_da_torre_na_tela(torre)
	return tela.vista.na_tela(tela.partida.fase.pontos_de_torre[indice])


## Tocar no centro do corpo da torre abriria o card dela: o corpo é dela e nenhuma tropa tem o centro
## mais perto do dedo (as consultas do roteador, sem efeito: nada abre nem seleciona).
func _torre_tocavel(tela: TelaPartida, torre: Torre) -> bool:
	var centro := tela.vista.centro_da_torre_na_tela(torre)
	if tela.vista.torre_na_tela(centro, tela.partida.torres.construidas) != torre.ponto:
		return false
	var da_torre := tela._torres.distancia_ate_a_torre_tocada(centro)
	return da_torre < INF and da_torre < tela._selecao.distancia_ate_a_tropa_tocada(centro)


## A cada 200 passos, toda torre construída tem de ser tocável.
func _amostrar_as_torres(tela: TelaPartida, j: Jogo) -> void:
	var passo := tela.partida.relogio.passo
	if passo < j.proxima_amostra:
		return
	j.proxima_amostra = passo + AMOSTRA_A_CADA
	j.amostras += 1
	if tela.partida.torres.construidas.size() > 1:
		j.amostras_com_mais_de_uma_torre += 1
	for torre in tela.partida.torres.construidas:
		j.pares += 1
		if not _torre_tocavel(tela, torre):
			j.torres_sem_toque.append("ponto %d no passo %d" % [torre.ponto, passo])


## Toca no ponto de torre e compra: no ponto vazio, Selecionar no card, que fecha sozinho; na torre
## construída, Evoluir no balão dela (pedido do John em 20/12/2026), que fecha como o toque fora dele.
func _comprar_no_card(tela: TelaPartida, indice: int) -> void:
	await _clicar(tela, _toque_na_torre(tela, indice))
	if tela.partida.torres.no_ponto(indice) == null:
		assert_true(_visivel(tela, "CardDaTorre"), "o card do ponto %d abriu" % indice)
		_apertar(tela, "BotaoComprarTorre")
		assert_false(_visivel(tela, "CardDaTorre"), "construída, o card do ponto %d fechou" % indice)
		return
	assert_true(_visivel(tela, "BalaoDaTorre"), "o balão da torre %d abriu" % indice)
	_apertar(tela, "BotaoEvoluirTorre")
	tela._torres.fechar()


## A primeira torre (300 dos 500 de Ouro); nas rotas A e B, 3 infantarias na frente e 2 arqueiros atrás
## (620 dos 700 de Comida). Mudou no #208: antes as três torres (900 de Ouro, dos 1000).
## Mudou no #250: antes a primeira torre só construída (300 dos 500 de Ouro); depois construída e evoluída
## pelo card `Roteiro.EVOLUCOES_DA_PRIMEIRA_TORRE` vezes (750, todo o Ouro inicial), e a segunda torre
## fica recusada por falta de Ouro até os abates pagarem. As tropas, 620 dos 1050 de Comida.
## Mudou em 16/12/2026 (#274, a 2ª evolução exige a Fortificação): antes a primeira torre evoluída duas
## vezes; depois evoluída uma vez e a segunda torre construída (`Roteiro.TORRES_DO_COMECO`), os mesmos 750,
## e a terceira fica para o Ouro dos abates.
func _montar_a_defesa(tela: TelaPartida) -> void:
	_apertar(tela, "BotaoVelocidade")
	await _comprar_no_card(tela, PONTOS_DE_TORRE[0])
	assert_not_null(tela.partida.torres.no_ponto(PONTOS_DE_TORRE[0]), "a primeira torre foi construída pelo card")
	for _i in Roteiro.EVOLUCOES_DA_PRIMEIRA_TORRE:
		await _comprar_no_card(tela, PONTOS_DE_TORRE[0])
	assert_eq(tela.partida.torres.no_ponto(PONTOS_DE_TORRE[0]).nivel, Roteiro.EVOLUCOES_DA_PRIMEIRA_TORRE, "a primeira torre evoluiu pelo card")
	for n in range(1, Roteiro.TORRES_DO_COMECO):
		await _comprar_no_card(tela, PONTOS_DE_TORRE[n])
		assert_not_null(tela.partida.torres.no_ponto(PONTOS_DE_TORRE[n]), "a torre do ponto %d foi construída pelo card" % PONTOS_DE_TORRE[n])
	# Mudou em 17/12/2026, pedido de John (herói fraco e recurso escasso na 0c55077: Heitor 1800/60/80, 50% mais rápido e regenerando 10 por segundo, tropas 30% mais rápidas, abate 25% maior, 2000 de Comida e 1200 de Ouro no começo): com 1200 de Ouro
	# no começo, a próxima torre já cabe (antes SEM_OURO, depois NENHUMA); o roteiro não a constrói.
	assert_eq(tela.partida.recusa_de_construir_torre(PONTOS_DE_TORRE[Roteiro.TORRES_DO_COMECO]), Recusa.NENHUMA, "a próxima torre já cabe no Ouro do começo")
	for rota: int in ROTAS_DEFENDIDAS:
		await _treinar(tela, [INFANTARIA, INFANTARIA, INFANTARIA])
		_mandar_a_comprada(tela, Roteiro.ponto_da_rota(tela.partida, rota, Roteiro.FRENTE))
		await _treinar(tela, [ARQUEIRO, ARQUEIRO])
		_mandar_a_comprada(tela, Roteiro.ponto_da_rota(tela.partida, rota, Roteiro.ATRAS))


func _sinalizador(tela: TelaPartida) -> Button:
	return tela.get_node("%Sinalizadores").get_child(0)


## Compra torre pelo card enquanto o Ouro dá (`Roteiro.torre_a_comprar`: constrói no ponto vazio ou evolui
## tocando no centro da torre, com as tropas onde estiverem); reforça (montando nas cartas ou por Repetir,
## alternando) a rota com menos unidades vivas e manda o reforço para a frente dela. Mudou no #252: antes
## o reforço era comprado para a frente dela pela regra que escolhia antes o ponto das próximas compras
## (retirada no #252); depois o reforço é comprado e mandado, no mesmo passo. Devolve se comprou e mandou
## um reforço.
func _gastar(tela: TelaPartida) -> bool:
	var p := tela.partida
	var ponto_da_torre := Roteiro.torre_a_comprar(p, PONTOS_DE_TORRE)
	while ponto_da_torre >= 0:
		var torre := p.torres.no_ponto(ponto_da_torre)
		var nivel := torre.nivel if torre != null else -1
		await _comprar_no_card(tela, ponto_da_torre)
		torre = p.torres.no_ponto(ponto_da_torre)
		var agora := torre.nivel if torre != null else -1
		assert_eq(agora, nivel + 1, "a torre do ponto %d foi construída ou evoluiu pelo card" % ponto_da_torre)
		if agora == nivel:
			break
		ponto_da_torre = Roteiro.torre_a_comprar(p, PONTOS_DE_TORRE)
	if Roteiro.vez_da_era(p, PONTOS_DE_TORRE):
		await _evoluir_a_era(tela)
	if not _cabe_o_reforco(tela):
		return false
	var ponto := Roteiro.ponto_da_rota(p, Roteiro.rota_mais_fraca(p, ROTAS_DEFENDIDAS), Roteiro.FRENTE)
	var compradas := p.registro.tropas_compradas
	await _abrir_o_castelo(tela)
	# Repetir só carrega a montagem; a compra é pelo Treinar tropa (#203).
	if _reforco_por_repetir(p):
		_apertar(tela, "BotaoRepetir")
		MontagemPelaTela.comprar(tela, _tocar_no_botao)
	else:
		MontagemPelaTela.montar_e_comprar(tela, REFORCO, _tocar_no_botao)
	_apertar(tela, "BotaoFecharCastelo")
	if p.registro.tropas_compradas == compradas:
		return false
	_mandar_a_comprada(tela, ponto)
	return true


## A Comida paga o reforço (as fichas das cartas da tela) e ele cabe no limite de tropas, como no
## `Roteiro.cabe_o_reforco`.
func _cabe_o_reforco(tela: TelaPartida) -> bool:
	var custo := 0
	for carta: int in REFORCO:
		custo += tela._cartas[carta].custo_comida
	return tela.partida.economia.comida >= custo and REFORCO.size() <= tela.partida.vagas_para_tropas()


## O reforço alterna: montagem, Repetir, montagem...
func _reforco_por_repetir(p: Partida) -> bool:
	return p.registro.compras_por_montagem - COMPRAS_DA_DEFESA > p.registro.compras_por_repetir


## A onda seguinte, se é das antecipadas, começa no primeiro quadro em que o sinalizador dela
## aparece: pelo botão do painel da onda ou pelo toque duplo no sinalizador.
func _antecipar_se_for_a_hora(tela: TelaPartida) -> void:
	var p := tela.partida
	var origem := Roteiro.antecipacao_agora(p)
	if origem == &"" or tela.get_node("%Sinalizadores").get_child_count() == 0:
		return
	var antes := p.ondas.iniciadas
	var seguinte := antes + 1
	_tocar_no_botao(_sinalizador(tela), "sinalizador")
	if origem == &"toque_duplo":
		_tocar_no_botao(_sinalizador(tela), "sinalizador")
	else:
		assert_true(_visivel(tela, "PainelDaOnda"), "um toque no sinalizador abre o painel da onda")
		_apertar(tela, "BotaoDaOnda")
	assert_eq(p.ondas.iniciadas, antes + 1, "a onda %d foi antecipada pela tela" % seguinte)


## A ordem de movimento pela tela: a tropa que `Roteiro.escolher_a_ordem` escolhe (sem tropa viva, uma
## comprada na hora pelo painel) é tocada para selecionar, e o chão da rota de destino, para mandá-la.
func _dar_a_ordem_de_movimento(tela: TelaPartida) -> void:
	var ordem := Roteiro.escolher_a_ordem(tela.partida, ROTA_DA_ORDEM, _comprar_a_tropa_da_ordem_pelo_painel.bind(tela))
	assert_eq(ordem.nao_dada, "", "a ordem de movimento não foi dada: %s" % ordem.nao_dada)
	if ordem.nao_dada != "":
		return
	var tropa := tela.partida.tropas.por_id(ordem.tropa)
	gut.p("ordem de movimento pela tela: tropa %d (%s) para a rota %d" % [
			ordem.tropa, "comprada na hora" if ordem.comprada else "a viva mais antiga", ordem.rota])
	await _clicar(tela, tela.desenho_de_tropas.area_na_tela(tropa, tela.vista.camera).get_center())
	assert_eq(tela.tropa_selecionada, tropa.id)
	await _clicar(tela, _chao_livre_da_rota(tela, ordem.rota))
	assert_eq(tropa.ponto_de_defesa.rota, ordem.rota, "a ordem pelo toque mandou a tropa para a rota %d" % ordem.rota)
	assert_eq(tela.tropa_selecionada, 0, "a ordem aceita solta a seleção")


## O chão da rota de destino perto de `DESTINO_DA_ORDEM` sem inimigo nem tropa debaixo do dedo: tocar
## num inimigo com a tropa selecionada é ordem de ataque (#238), e numa tropa, seleção.
## Mudou em 12/12/2026, pedido do John (#264): antes o toque ia sempre em `DESTINO_DA_ORDEM`; depois,
## com abate −25% e ondas mais fracas, havia inimigo vivo nesse ponto e o toque virava ataque.
## Mudou em 13/12/2026, pedido do John (#264: "só arrastar junta"): antes só o inimigo atrapalhava; depois
## também outra tropa, porque o toque nela troca a seleção em vez de ordenar.
func _chao_livre_da_rota(tela: TelaPartida, rota: int) -> Vector2:
	for desvio in [0.0, -0.1, 0.1, -0.2, 0.2, -0.3]:
		var ponto := tela.vista.na_tela(Roteiro.ponto_da_rota(tela.partida, rota, DESTINO_DA_ORDEM + desvio))
		if tela._selecao.distancia_ate_o_inimigo_tocado(ponto) == INF and tela._selecao.distancia_ate_a_tropa_tocada(ponto) == INF:
			return ponto
	fail_test("nenhum chão livre de inimigo e de tropa na rota %d" % rota)
	return tela.vista.na_tela(Roteiro.ponto_da_rota(tela.partida, rota, DESTINO_DA_ORDEM))


func _parar_e_seguir(tela: TelaPartida, parar: String, seguir: String) -> void:
	_apertar(tela, parar)
	for _i in QUADROS_PARADO:
		tela._process(DELTA)
	_apertar(tela, seguir)


## Os nós da tela menos as três reservas de peças, que crescem até o pico de uso e são
## reaproveitadas (as peças nunca são destruídas): os filhos do desenho dos inimigos, do das tropas e
## do das flechas. Os três nós dos desenhos contam. O aquecimento dos materiais não conta: ele se apaga
## sozinho nos primeiros quadros, e no começo pode estar ou não, conforme os quadros que já passaram.
static func _nos_fora_das_reservas(tela: TelaPartida) -> int:
	var nos := _contar_nos(tela)
	for reserva: Node in [tela.desenho, tela.desenho_de_tropas, tela.desenho_de_flechas]:
		nos -= _contar_nos(reserva) - 1
	var aquecimento := tela.get_node_or_null("AquecimentoDosMateriais")
	if aquecimento != null:
		nos -= _contar_nos(aquecimento)
	# O conteúdo do painel da onda e do painel de informação: refeito a cada onda ou seleção no lugar do anterior,
	# e o último fica montado (pedido do John em 26/12/2026: uma linha com imagem por tipo de unidade).
	for painel: Node in [tela.get_node("%PainelDaOnda"), tela.get_node("%PainelDeInformacao")]:
		nos -= _contar_nos(painel) - 1
	return nos


static func _contar_nos(no: Node) -> int:
	var total := 1
	for filho in no.get_children():
		total += _contar_nos(filho)
	return total


func _jogar() -> Jogo:
	var inicio := Time.get_ticks_msec()
	var j := Jogo.new()
	var tela := await _montar()
	j.tela = tela
	j.nos_no_comeco = _contar_nos(tela)
	j.fora_das_reservas_no_comeco = _nos_fora_das_reservas(tela)
	j.avisos_no_comeco = _desenho_dos_avisos(tela).get_child_count()
	await _montar_a_defesa(tela)
	_tocar_no_botao(_sinalizador(tela), "sinalizador")
	_apertar(tela, "BotaoDaOnda")
	var pausou := false
	var abriu_o_menu := false
	var mandou := false
	var deixou_aberto := false
	while j.quadros < LIMITE_DE_QUADROS and not _visivel(tela, "TelaDeResultado"):
		tela._process(DELTA)
		j.quadros += 1
		j.picos.amostrar(tela)
		if tela.partida.ondas.iniciadas > j.ondas_resumidas:
			j.ondas_resumidas = tela.partida.ondas.iniciadas
			j.resumos[tela.partida.relogio.passo] = Roteiro.resumo_do_estado(tela.partida)
		if not tela.partida.em_curso():
			continue
		_amostrar_as_torres(tela, j)
		_antecipar_se_for_a_hora(tela)
		var iniciadas := tela.partida.ondas.iniciadas
		if not deixou_aberto and j.quadros % GASTAR_A_CADA == 0:
			if await _gastar(tela):
				j.reforcos += 1
		if not pausou and iniciadas == 2:
			pausou = true
			_parar_e_seguir(tela, "BotaoPausaTatica", "BotaoPausaTatica")
		if not abriu_o_menu and iniciadas == 4:
			abriu_o_menu = true
			_parar_e_seguir(tela, "BotaoMenu", "BotaoContinuar")
		if not mandou and iniciadas == Roteiro.ONDA_DA_ORDEM:
			mandou = true
			await _dar_a_ordem_de_movimento(tela)
		if not deixou_aberto and iniciadas == 10 and _castelo_livre(tela):
			# O painel do castelo fica aberto até o fim: o resultado tem de fechá-lo.
			deixou_aberto = true
			await _abrir_o_castelo(tela)
			j.abriu_o_castelo = true
	# Os sinalizadores trocados no último quadro saem da memória no quadro seguinte.
	await wait_process_frames(2)
	j.nos_no_fim = _contar_nos(tela)
	j.fora_das_reservas_no_fim = _nos_fora_das_reservas(tela)
	j.avisos_no_fim = _desenho_dos_avisos(tela).get_child_count()
	j.reserva_dos_inimigos = tela.desenho.get_child_count()
	j.reserva_das_tropas = tela.desenho_de_tropas.get_child_count()
	# O desenho das flechas guarda duas reservas: as flechas e os impactos delas (#264).
	j.reserva_dos_impactos = tela.desenho_de_flechas.pecas_de_impacto()
	j.reserva_das_flechas = tela.desenho_de_flechas.get_child_count() - j.reserva_dos_impactos
	gut.p("reservas no fim: inimigos %d, tropas %d, flechas %d, impactos %d; picos: %s; fora das reservas %d -> %d" % [
			j.reserva_dos_inimigos, j.reserva_das_tropas, j.reserva_das_flechas, j.reserva_dos_impactos, j.picos.como_texto(),
			j.fora_das_reservas_no_comeco, j.fora_das_reservas_no_fim])
	j.milissegundos = Time.get_ticks_msec() - inicio
	gut.p("fase pela tela: %s com %d vidas (perdidas por rota %s), %d quadros, %d ms, nós %d -> %d; torres sem ponto tocável %s" % [tela.partida.registro.valor_de("resultado"), tela.partida.vidas, tela.partida.registro.valor_de("vidas perdidas por rota"), j.quadros, j.milissegundos, j.nos_no_comeco, j.nos_no_fim, j.torres_sem_toque])
	return j


func _jogo_pronto() -> Jogo:
	if _jogo == null:
		_jogo = await _jogar()
	return _jogo


func test_a_fase_vai_ate_a_tela_de_resultado() -> void:
	var j: Jogo = await _jogo_pronto()
	var tela := j.tela
	assert_true(_visivel(tela, "TelaDeResultado"), "o resultado apareceu")
	assert_lt(j.quadros, LIMITE_DE_QUADROS)
	assert_false(tela.partida.em_curso())
	assert_eq(tela.partida.ondas.iniciadas, 10, "as dez ondas começaram")
	assert_true(j.abriu_o_castelo, "o painel do castelo foi aberto na onda 10, para o resultado fechá-lo")


func test_os_comandos_entraram_pela_tela() -> void:
	var j: Jogo = await _jogo_pronto()
	var r := j.tela.partida.registro
	var torres := Roteiro.torres_dos_comandos(j.tela.partida)
	gut.p("torres pela tela: %s; compras de tropa %d" % [", ".join(torres.textos), r.tropas_compradas])
	# Mudou no #208: antes as três torres no começo (`torres_construidas` = 3); depois a primeira no
	# começo e a segunda com o Ouro dos abates (a terceira não chega: o Ouro da fase não paga).
	# Mudou no #209: a segunda torre sai com o Ouro dos abates e das antecipações, agora das ondas 2 a 9
	# (`Roteiro.ANTECIPADAS`): sem elas, com tropas mais fracas e inimigos mais fortes, o Ouro não pagava.
	# Mudou no #250: com 750 de Ouro a primeira torre sai do começo evoluída duas vezes, todo o Ouro
	# inicial, para a segunda continuar vindo dos abates; antes ela saía no passo 8400, depois no 2600.
	assert_gt(r.torres_construidas, 1, "mais de uma torre construída")
	assert_gt(torres.construidas_depois, 0, "torre construída no meio da partida, com o Ouro dos abates")
	assert_gt(r.evolucoes_de_torre, Roteiro.EVOLUCOES_DA_PRIMEIRA_TORRE, "torre evoluída durante a partida, além da montagem")
	assert_gt(r.compras_por_montagem, COMPRAS_DA_DEFESA, "a defesa e reforços montados nas cartas")
	assert_gt(r.compras_por_repetir, 0)
	# Mudou no #252: saiu a regra que escolhia antes o ponto das próximas compras; cada tropa que o roteiro
	# compra é mandada ao ponto dela. Antes a linha do registro dessa regra > 0 e ordens de movimento = 1
	# (só a da onda da ordem, pela tela); depois uma ordem por tropa da defesa do começo e por reforço,
	# mais a da onda da ordem (a tropa comprada na hora para ela, se houver, recebe só essa).
	assert_gt(j.reforcos, 0, "houve reforço")
	assert_eq(r.ordens_de_movimento, COMPRAS_DA_DEFESA + j.reforcos + 1)
	assert_eq(r.antecipacoes, Roteiro.ANTECIPADAS.size())
	assert_eq(r.antecipacoes_por_toque_duplo, 1)
	var medidas := j.tela._leituras.medidas
	assert_eq(medidas.pausas_taticas, 1)
	assert_eq(medidas.pausas_de_menu, 1)
	assert_gt(medidas.segundos_em_2x, 0.0)


func test_nada_fica_aberto_atras_do_resultado() -> void:
	var j: Jogo = await _jogo_pronto()
	var tela := j.tela
	for nome in ["PainelDoCastelo", "CardDaTorre", "PainelDaOnda", "MenuDePausa", "PainelDeInformacao",
			"PainelDoRegistro", "GrupoDoTempo"]:
		assert_false(_visivel(tela, nome), "%s fechado atrás do resultado" % nome)
	assert_eq(tela.get_node("%Sinalizadores").get_child_count(), 0, "nenhum sinalizador")


func test_os_desenhos_so_mostram_quem_existe() -> void:
	var j: Jogo = await _jogo_pronto()
	var tela := j.tela
	var p := tela.partida
	var por_linha := { FichaUnidade.Linha.INFANTARIA: 0, FichaUnidade.Linha.ARQUEIRO: 0, FichaUnidade.Linha.CAVALARIA: 0 }
	var feridos := 0
	for inimigo in p.inimigos:
		por_linha[inimigo.ficha.linha] += 1
		if inimigo.vida < inimigo.ficha.vida:
			feridos += 1
	for linha: FichaUnidade.Linha in por_linha:
		assert_eq(tela.desenho.pecas_visiveis(linha), por_linha[linha], "inimigos da linha %d" % linha)
	var unidades := 0
	var tropas := 0
	for tropa in p.tropas.em_campo:
		unidades += tropa.unidades.size()
		tropas += 1
		for unidade in tropa.unidades:
			if unidade.vida < unidade.ficha.vida:
				feridos += 1
	assert_eq(tela.desenho_de_tropas.pecas_visiveis(), unidades, "unidades")
	assert_eq(tela.desenho_de_tropas.numeros_visiveis().size(), tropas, "números das tropas")
	assert_eq(tela.desenho_de_flechas.pecas_visiveis(), p.projeteis.em_voo.size(), "flechas")
	assert_eq(tela._leituras.barras.barras().size(), feridos, "barras de vida")


func test_o_registro_mostrado_tem_as_linhas_da_partida_e_as_da_tela() -> void:
	var j: Jogo = await _jogo_pronto()
	var tela := j.tela
	_apertar(tela, "BotaoRegistro")
	assert_true(_visivel(tela, "PainelDoRegistro"))
	var texto: String = (tela.get_node("%TextoDoRegistro") as TextEdit).text
	assert_true(texto.begins_with(tela.partida.registro.como_texto() + "\n\n"), "começa pelo registro da partida")
	var medidas := tela._leituras.medidas
	for linha in ["versão: %s" % Versao.atual(), "pausas táticas: 1", "pausas de menu: 1",
			"tempo em 2x em segundos: %d" % roundi(medidas.segundos_em_2x)]:
		assert_true(texto.contains("\n" + linha + "\n") or texto.ends_with("\n" + linha), linha)
	assert_true(texto.contains("\ndata: "))
	for inicio in ["quadros por segundo em 1x: ", "quadros por segundo em 2x: ", "travadas de mais de 1 segundo: "]:
		assert_true(texto.contains("\n" + inicio), inicio)
	assert_true(texto.contains("quadros por segundo em 1x: " + medidas.texto_dos_quadros(1) + "\n"), "a linha de 1x é a das medidas")
	_apertar(tela, "BotaoFecharRegistro")


## Em nenhum momento da partida uma torre construída ficou sem ponto onde o dedo a toque (T9, #163):
## as tropas em fileira ao lado dela não a cobrem.
## Mudou no #208: com 500 de Ouro o roteiro começa com uma torre e constrói a segunda com o Ouro dos
## abates (no passo 8600 de uns 14900); a terceira não chega. Antes "mais de 40 amostras com as três
## torres" e "mais de 120 pares" (as três desde o começo); depois 75 amostras, 32 com duas torres e 107
## pares: "mais de 20 com mais de uma torre" e "mais de 90 pares".
## Mudou no #209: com tropas mais fracas e inimigos mais fortes o roteiro antecipa as ondas 2 a 9 para o
## Ouro pagar a segunda torre (`Roteiro.ANTECIPADAS`); ela sai no passo 8000. Antes 75
## amostras, 32 com duas torres e 107 pares; depois 68, 28 e 96. Os limites não mudam.
## Mudou no #250: todos 40% mais rápidos, abate em dobro e a primeira torre evoluída duas vezes no
## começo; a segunda torre sai no passo 2600 e a terceira no 6600. Antes (medido antes desta mudança) 67
## amostras, 25 com mais de uma torre e 92 pares; depois 66, 53 e 152. Os limites não mudam.
## Mudou em 12/12/2026, pedido do John (#264: partida mais curta, 45 s entre ondas, e abate rendendo a
## metade): a partida acaba antes; antes 66 amostras, 53 com mais de uma torre e 152 pares, depois 36,
## 27 e 78. Os limites de amostras e de pares acompanham a partida mais curta: antes "mais de 40" e
## "mais de 90", depois "mais de 30" e "mais de 70"; o de amostras com mais de uma torre (20) não muda.
func test_nenhuma_torre_construida_fica_sem_ponto_tocavel_durante_a_partida() -> void:
	var j: Jogo = await _jogo_pronto()
	gut.p("amostras %d, com mais de uma torre %d, pares %d" % [j.amostras, j.amostras_com_mais_de_uma_torre, j.pares])
	assert_gt(j.amostras, 30, "a partida foi amostrada a cada %d passos" % AMOSTRA_A_CADA)
	assert_gt(j.amostras_com_mais_de_uma_torre, 20, "boa parte das amostras tem mais de uma torre construída")
	assert_gt(j.pares, 70, "pares torre/amostra conferidos")
	assert_eq(j.torres_sem_toque, PackedStringArray(), "torres sem ponto tocável")


## A tela não vaza nó: o que cresce sem dono aparece fora das reservas. Até o #207 o teste pedia "nós no
## fim até o dobro do começo"; com o triplo de inimigos (#207) as reservas de peças, que crescem até o
## pico de uso e nunca encolhem, passaram desse limite sem vazar nada. Agora: fora das reservas, o fim
## só tem o crescimento explicado em `CRESCIMENTO_FORA_DAS_RESERVAS_SEM_TORRES`, mais as torres; cada
## reserva não passa do pico de uso amostrado a cada quadro (uma peça por inimigo, unidade, número de
## tropa, corpo, flecha ou impacto de flecha; ver `Picos`, que explica por que os corpos contam).
func test_a_tela_nao_vaza_no_fora_das_reservas_e_as_reservas_seguem_o_pico() -> void:
	var j: Jogo = await _jogo_pronto()
	var linhas := j.avisos_no_fim - j.avisos_no_comeco
	var crescimento := CRESCIMENTO_FORA_DAS_RESERVAS_SEM_TORRES + NOS_POR_TORRE * j.tela.partida.registro.torres_construidas
	assert_lte(j.fora_das_reservas_no_fim, j.fora_das_reservas_no_comeco + crescimento + linhas,
			"nós fora das reservas: %d no começo, %d no fim, %d linhas até o atirador" % [j.fora_das_reservas_no_comeco, j.fora_das_reservas_no_fim, linhas])
	assert_lte(linhas, j.picos.linhas_ate_o_atirador, "linhas até o atirador até o pico de linhas visíveis")
	assert_gt(j.picos.limite_dos_inimigos(), 0, "a partida teve inimigos")
	assert_lte(j.reserva_dos_inimigos, j.picos.limite_dos_inimigos(), "peças de inimigo até o pico por linha mais o de corpos")
	assert_lte(j.reserva_das_tropas, j.picos.limite_das_tropas(), "peças de tropa até o pico de unidades, de números de tropa e de corpos")
	assert_gt(j.picos.flechas, 0, "a partida teve flechas")
	assert_lte(j.reserva_das_flechas, j.picos.flechas, "peças de flecha até o pico de flechas em voo")
	assert_gt(j.picos.impactos, 0, "a partida teve impactos de flecha")
	assert_lte(j.reserva_dos_impactos, j.picos.impactos, "peças de impacto até o pico de impactos visíveis")



func _replay_pronto() -> Partida:
	var j: Jogo = await _jogo_pronto()
	if _replay == null:
		var inicio := Time.get_ticks_msec()
		_replay = Partida.new(FaseDeEnsaio.praia())
		_conferencia = Roteiro.Conferencia.new()
		_resumos_do_replay = {}
		var depois := func(q: Partida) -> void:
			_conferencia.depois_do_passo(q)
			if j.resumos.has(q.relogio.passo):
				_resumos_do_replay[q.relogio.passo] = Roteiro.resumo_do_estado(q)
		Roteiro.repetir_comandos(self, _replay, j.tela.partida.comandos, LIMITE_DE_QUADROS * 8,
				func(id: String) -> FichaUnidade: return Catalogo.unidade(StringName(id)), depois)
		gut.p("replay no núcleo: %d ms" % (Time.get_ticks_msec() - inicio))
	return _replay


## A tela não muda a partida por fora dos comandos (desenho, seção 1): o replay, só no núcleo, da
## lista de comandos que a tela deu dá o mesmo registro.
func test_o_replay_no_nucleo_dos_comandos_da_tela_da_o_mesmo_registro() -> void:
	var j: Jogo = await _jogo_pronto()
	var b: Partida = await _replay_pronto()
	assert_false(b.em_curso())
	assert_eq(b.registro.como_texto(), j.tela.partida.registro.como_texto())
	assert_eq(j.resumos.size(), 10, "um resumo por começo de onda")
	for passo: int in j.resumos:
		assert_eq(_resumos_do_replay.get(passo, "nada"), j.resumos[passo], "estado no passo %d" % passo)


## O registro da fase jogada pela tela, conferido passo a passo no replay (que é a mesma partida, pelo
## teste acima); a rota C sem tropa deixa passar inimigos, então há vidas perdidas a conferir.
func test_o_registro_da_fase_pela_tela_e_coerente_e_tem_vidas_perdidas() -> void:
	var b: Partida = await _replay_pronto()
	assert_gt(b.fase.vidas - b.registro.vidas_no_fim, 0, "perdeu vidas")
	_conferencia.conferir(self, b)
