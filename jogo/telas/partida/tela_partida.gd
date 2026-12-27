class_name TelaPartida
extends Control
## A tela da partida (GDD §10 e §13). Não tem regra: cria a `Partida`, chama `avancar` a
## cada quadro e pede aos desenhos que mostrem o estado. Nunca muda a partida por conta
## própria além de `avancar`, de comandos e, no modo de carga, de `criar_inimigo`.

signal voltar

const MARGEM_LATERAL := PecasDePainel.MARGEM_LATERAL
## A distância entre os painéis de baixo e a base da tela; o mapa passa por baixo dela (#199).
const MARGEM_DE_BAIXO := PecasDePainel.MARGEM_DE_BAIXO
const FOLGA_DO_MAPA := 16
## Nas telas mais altas que esta o mapa é enquadrado como nela, preso embaixo, e a sobra fica no
## alto, coberta pelo mar (#199).
const ALTURA_DE_REFERENCIA := 1920
const FASE_PADRAO := &"praia_de_troia"

var partida: Partida
## As folhas de sprites das unidades, carregadas todas ao montar (os testes trocam antes de entrar na
## árvore).
var folhas := FolhasDasUnidades.padrao()
## A arte das torres e da flecha (#264); nulas, os cilindros e as caixas (os testes trocam antes de
## entrar na árvore). Com a flecha vêm a da torre, a do inimigo e o impacto.
var arte_das_torres := ArteDasTorres.carregar()
var arte_das_catapultas := ArteDasCatapultas.carregar()
var arte_da_flecha: Texture2D = FolhasDasUnidades._textura(DesenhoDeFlechas.ARTE_DA_FLECHA)
var vista: VistaDoMapa
var desenho: DesenhoDeInimigos
var desenho_de_tropas: DesenhoDeTropas
var desenho_da_selecao: DesenhoDaSelecao
## A rota do sinalizador tocado, tracejada enquanto o painel da onda está aberto (#206).
var desenho_da_rota_da_onda: DesenhoDaRotaDaOnda
var desenho_de_torres: DesenhoDeTorres:
	get:
		return _torres.desenho_de_torres
var desenho_de_flechas: DesenhoDeFlechas
## A catapulta e as pedras (#275).
var desenho_de_catapultas: DesenhoDeCatapultas
## Id da tropa selecionada com o dedo, ou 0.
var tropa_selecionada: int:
	get:
		return _selecao.tropa
## A linha do arrasto da tropa e as espadas cruzadas (#205 e #238).
var mira_do_arrasto: MiraDoArrasto
## Inimigos mantidos em campo no modo de carga (0 = desligado). Definir antes de entrar na árvore.
var carga := 0
## A água animada do cenário pintado (#255). Definir antes de entrar na árvore; `?agua=0` no link (ou
## `--agua=0` no PC) também desliga. Fase sem cenário não tem água.
var agua_ligada := true
## Onde o registro da partida é gravado no fim. Vazio: não grava (o padrão dos testes).
var caminho_do_registro := ""
## Onde fica guardado o que o jogador ligou ou desligou no som. Vazio: tudo ligado, sem gravar (o padrão dos testes).
var caminho_do_som := ""
## Quantas vezes a câmera foi enquadrada (a tela reenquadra no máximo uma vez por quadro).
var enquadramentos := 0
## Quantas vezes o resumo da próxima onda foi recalculado (só muda com a próxima onda).
var recomposicoes_do_resumo := 0

var _fase: FichaFase
var _barra: BarraDoTopo
## O retrato do herói (#277), no canto inferior esquerdo, sobre o mapa.
var _retrato: RetratoDoHeroi
## O selo da era (pedido do John em 20/12/2026), no canto inferior direito: evolui a era num toque.
var _selo_da_era: SeloDaEra
var _selos_das_tropas: SelosDasTropas
## Quem é a tropa, o herói ou o inimigo tocado, à esquerda (pedido do John em 26/12/2026).
var _informacao: PainelDeInformacao
var _sinalizadores: Sinalizadores
var _painel_da_onda: PainelDaOnda
var _castelo: LigacaoDoCastelo
var _torres: LigacaoDasTorres
var _pausas: LigacaoDasPausas
var _selecao: SelecaoDeTropa
var _paineis: DonoDosPaineis
var _roteador: RoteadorDoToque
var _arrasto: ArrastoDaTropa
var _cartas: Array[FichaUnidade] = []
## Título e lista da próxima onda, guardados enquanto ela não muda.
var _titulo_da_proxima := ""
## O rótulo do botão da onda muda com o passo (o prêmio de antecipar cai com o tempo), com o pedido
## que a partida aceitaria e com já ter começado: guardado até um deles mudar.
var _rotulo_do_botao := ""
var _passo_do_rotulo := -1
var _recusa_do_rotulo: StringName = &"?"
var _comecou_no_rotulo := false
var _iniciadas_no_rotulo := -1
## Quantas vezes o rótulo do botão da onda foi refeito (os testes conferem).
var rotulos_do_botao_refeitos := 0
var _proxima_onda: FichaOnda
var _resultado: TelaDeResultado
var _enquadrar_pendente := false
var _modo_de_carga: ModoDeCarga
var _leituras: LigacaoDasLeituras
## A música e os efeitos (pedido do John em 26/12/2026).
var _sons: SonsDaPartida


## Opcional, antes de entrar na árvore; o padrão são as três tropas do catálogo, nessa ordem.
func configurar_cartas(fichas: Array[FichaUnidade]) -> void:
	_cartas = fichas


## Opcional, antes de entrar na árvore; o padrão é a praia de Troia do catálogo.
func configurar_fase(fase: FichaFase) -> void:
	_fase = fase


func _ready() -> void:
	if carga <= 0:
		carga = ModoDeCarga.pedida()
	if _fase == null:
		_fase = Catalogo.fase(FASE_PADRAO)
	if _cartas.is_empty():
		for id in Catalogo.TROPAS:
			_cartas.append(Catalogo.unidade(id))
	if carga > 0:
		_fase = ModoDeCarga.fase_de(_fase)
		_modo_de_carga = ModoDeCarga.new(carga)
	mouse_filter = Control.MOUSE_FILTER_STOP
	partida = Partida.new(_fase)

	vista = VistaDoMapa.new()
	vista.name = "Vista"
	vista.agua_ligada = agua_ligada and AguaDoCenario.pedida()
	add_child(vista)
	vista.montar(_fase, partida.mapa)
	folhas.carregar_todas()
	desenho = DesenhoDeInimigos.new()
	desenho.name = "Desenho"
	desenho.folhas = folhas
	add_child(desenho)
	desenho.montar(partida.mapa, _fase.largura_da_rota)
	desenho_de_tropas = DesenhoDeTropas.new()
	desenho_de_tropas.name = "DesenhoDeTropas"
	desenho_de_tropas.folhas = folhas
	add_child(desenho_de_tropas)
	# Cada lado vira para a peça do alvo desenhada pelo outro (#197).
	desenho.desenho_de_tropas = desenho_de_tropas
	desenho_de_tropas.desenho_de_inimigos = desenho
	desenho_da_selecao = DesenhoDaSelecao.new()
	desenho_da_selecao.name = "DesenhoDaSelecao"
	add_child(desenho_da_selecao)
	desenho_da_rota_da_onda = DesenhoDaRotaDaOnda.new()
	desenho_da_rota_da_onda.name = "DesenhoDaRotaDaOnda"
	add_child(desenho_da_rota_da_onda)
	desenho_da_rota_da_onda.montar(partida.mapa)
	desenho_de_flechas = DesenhoDeFlechas.new()
	desenho_de_flechas.name = "DesenhoDeFlechas"
	desenho_de_flechas.textura = arte_da_flecha
	if arte_da_flecha != null:
		desenho_de_flechas.textura_da_torre = FolhasDasUnidades._textura(DesenhoDeFlechas.ARTE_DA_FLECHA_DA_TORRE)
		desenho_de_flechas.textura_do_inimigo = FolhasDasUnidades._textura(DesenhoDeFlechas.ARTE_DA_FLECHA_DO_INIMIGO)
		desenho_de_flechas.textura_do_impacto = FolhasDasUnidades._textura(DesenhoDeFlechas.ARTE_DO_IMPACTO)
	add_child(desenho_de_flechas)
	desenho_de_flechas.montar()
	desenho_de_catapultas = DesenhoDeCatapultas.new()
	desenho_de_catapultas.name = "DesenhoDeCatapultas"
	desenho_de_catapultas.desenho_de_inimigos = desenho
	add_child(desenho_de_catapultas)
	var aquecimento := AquecimentoDosMateriais.new()
	aquecimento.name = "AquecimentoDosMateriais"
	add_child(aquecimento)
	aquecimento.montar(folhas, Vector3(_fase.portao.x, 0, _fase.portao.y))

	_montar_interface()
	_enquadrar()
	_barra.atualizar(partida)
	_atualizar_proxima_onda()
	_atualizar_tropas()
	_pausas.atualizar()
	_pausas.ouvir_a_aba_do_navegador()


## O toque que nenhum botão consumiu chega aqui. Só trata mouse: o toque do celular chega como
## clique e movimento emulados, o que depende de `input_devices/pointing/emulate_mouse_from_touch`
## ligado no projeto (testado em test_projeto.gd). Tratar também `InputEventScreenTouch` e
## `InputEventScreenDrag` contaria o mesmo toque duas vezes. Apertado aqui, o movimento e o soltar
## continuam chegando aqui, mesmo com o dedo sobre outro controle: é o que o arrasto usa (#205).
func _gui_input(evento: InputEvent) -> void:
	var clique := evento as InputEventMouseButton
	if clique != null and clique.button_index == MOUSE_BUTTON_LEFT:
		if clique.pressed:
			tocar_no_mapa(clique.position)
		else:
			soltar_o_dedo(clique.position)
		return
	var movimento := evento as InputEventMouseMotion
	if movimento != null and movimento.button_mask & MOUSE_BUTTON_MASK_LEFT:
		mover_o_dedo(movimento.position)


## O que acontece quando um toque chega ao mapa: quem decide é o `RoteadorDoToque`. O toque numa tropa
## pode virar arrasto (`ArrastoDaTropa`).
func tocar_no_mapa(ponto_da_tela: Vector2) -> void:
	var tocada := _roteador.tocar(ponto_da_tela)
	_arrasto.apertar(ponto_da_tela, tocada)


## O dedo apertado andou (#205).
func mover_o_dedo(ponto_da_tela: Vector2) -> void:
	_arrasto.mover(ponto_da_tela)


## O dedo soltou (#205): no arrasto, a ordem.
func soltar_o_dedo(ponto_da_tela: Vector2) -> void:
	_arrasto.soltar(ponto_da_tela)


## O card da torre abre sozinho, pelo toque no ponto: os outros painéis fecham.
func _ao_abrir_o_card() -> void:
	_paineis.abrir(DonoDosPaineis.PainelAberto.CARD_DA_TORRE)


func _ao_pausar_a_tatica() -> void:
	_paineis.fechar_o_que_da_ordem()


func _enter_tree() -> void:
	var tamanho_do_viewport := get_viewport().size_changed
	if not tamanho_do_viewport.is_connected(_ao_mudar_o_tamanho):
		tamanho_do_viewport.connect(_ao_mudar_o_tamanho)


func _exit_tree() -> void:
	if _pausas != null:
		_pausas.parar_de_ouvir_a_aba_do_navegador()
	var tamanho_do_viewport := get_viewport().size_changed
	if tamanho_do_viewport.is_connected(_ao_mudar_o_tamanho):
		tamanho_do_viewport.disconnect(_ao_mudar_o_tamanho)


func _process(delta: float) -> void:
	if _resultado.visible:
		return
	if _modo_de_carga != null and partida.em_curso():
		_modo_de_carga.completar(partida)
	if _modo_de_carga != null:
		var antes := Time.get_ticks_usec()
		var rodados := partida.avancar(delta)
		_barra.medidas.text = _modo_de_carga.medir(partida, Time.get_ticks_usec() - antes, rodados)
	else:
		partida.avancar(delta)
	var eventos := partida.recolher_eventos()
	_leituras.receber(eventos, delta)
	_sons.receber(eventos, partida, Time.get_ticks_msec())
	desenho.receber_eventos(eventos)
	desenho_de_tropas.receber_eventos(eventos)
	desenho.receber_flechas(partida.projeteis.em_voo)
	desenho_de_tropas.receber_flechas(partida.projeteis.em_voo)
	var tempo_de_jogo := AnimacaoDaUnidade.tempo_de_jogo(partida.relogio)
	desenho.atualizar(partida.inimigos,
			partida.relogio.fracao_do_passo() * Relogio.DURACAO_DO_PASSO * _fase.velocidade_base,
			tempo_de_jogo, delta)
	# A água do cenário anda com o mesmo tempo das unidades: para na pausa, dobra em 2x.
	vista.atualizar_cenario(tempo_de_jogo)
	vista.marca_da_era.mostrar(partida.castelo, _fase.eras.size(), tempo_de_jogo)
	vista.atualizar_era(partida.castelo.era)
	_atualizar_tropas()
	_torres.atualizar()
	desenho_de_flechas.atualizar(partida.projeteis.em_voo, desenho, tempo_de_jogo)
	desenho_de_catapultas.atualizar(partida.torres.construidas, partida.pedras, tempo_de_jogo)
	_leituras.atualizar()
	_barra.atualizar(partida)
	_barra.dar_a_dica(partida)
	_barra.avisar_o_ataque_pesado(partida)
	var com_painel := _paineis.aberto() != DonoDosPaineis.PainelAberto.NENHUM
	_informacao.posicionar(_barra.area_do_quadro())
	_informacao.atualizar(com_painel)
	_retrato.mostrar(com_painel)
	_retrato.atualizar()
	_selo_da_era.atualizar(com_painel)
	_selos_das_tropas.atualizar(com_painel)
	_atualizar_proxima_onda()
	_castelo.atualizar()
	_pausas.atualizar()
	if not partida.em_curso():
		_mostrar_fim()
		set_process(false)


## Desistir pelo menu: a partida já acabou em derrota, o resultado aparece sem esperar o quadro.
func _ao_desistir() -> void:
	_mostrar_fim()
	set_process(false)


## O jogo saiu da frente (aplicativo ou, no navegador, aba escondida): pausa pelo menu.
func _notification(o_que: int) -> void:
	if _pausas != null and (o_que == NOTIFICATION_APPLICATION_FOCUS_OUT
			or o_que == NOTIFICATION_WM_WINDOW_FOCUS_OUT):
		_pausas.perdeu_o_foco()


## A tropa comprada espera no portão (#233, #252).
func _atualizar_tropas() -> void:
	_arrasto.atualizar()
	_selecao.atualizar()
	desenho_de_tropas.atualizar(partida.tropas.em_campo, AnimacaoDaUnidade.tempo_de_jogo(partida.relogio))
	vista.atualizar_portao(partida.tropas.em_campo)


## Um toque no sinalizador da rota: o segundo de um toque duplo começa ou antecipa direto;
## um toque só abre o painel da próxima onda e traceja a rota tocada (#206), nesta ordem: abre o
## painel (o tracejado de antes já saiu pelo sinal de visibilidade do painel quando ele fechou; com o
## painel já aberto noutra rota, o tracejado só troca de rota), atualiza o conteúdo e mostra o
## tracejado da rota tocada. `agora_ms` vem do botão (relógio de parede).
func tocar_sinalizador(rota: int, agora_ms: int) -> void:
	if not _sinalizadores.a_vista or not partida.relogio.aceita_comandos():
		return
	if _sinalizadores.toque.tocar(rota, agora_ms):
		# Quem começa a onda fecha o painel da onda.
		_paineis.fechar(DonoDosPaineis.PainelAberto.ONDA)
		if _pedir_comando_de_onda(&"toque_duplo") == Recusa.NENHUMA:
			_sinalizadores.toque.registrar_aceito(agora_ms)
	else:
		_paineis.abrir(DonoDosPaineis.PainelAberto.ONDA)
		_atualizar_painel()
		desenho_da_rota_da_onda.mostrar(rota)


## A partida decide se começa a primeira onda ou antecipa a próxima, e pode recusar (pausa, fim de
## partida): a tela não guarda estado próprio, o próximo quadro mostra o que vale.
func _pedir_comando_de_onda(origem: StringName) -> StringName:
	var recusa := partida.pedir_onda(origem)
	_atualizar_proxima_onda()
	return recusa


func _ao_pedir_acao_do_painel() -> void:
	_paineis.fechar(DonoDosPaineis.PainelAberto.ONDA)
	_pedir_comando_de_onda(&"botao")


func _ao_pedir_fechar_o_painel() -> void:
	_paineis.fechar(DonoDosPaineis.PainelAberto.ONDA)


## O tracejado vive com o painel da onda (#206): todo jeito de fechar o painel (Fechar, toque no vazio,
## outro painel, tropa selecionada, pausa tática, a onda começar, o sinalizador sumir, o fim) o esconde.
func _ao_mudar_a_visibilidade_do_painel_da_onda() -> void:
	if not _painel_da_onda.visible:
		desenho_da_rota_da_onda.esconder()


## Quando a próxima onda muda, guarda o resumo dela e tira o tracejado de uma rota que não está nela;
## a cada quadro só o que muda (contagem dos sinalizadores e prêmio no botão do painel aberto).
func _atualizar_proxima_onda() -> void:
	if _sinalizadores.atualizar():
		var proxima := partida.ondas.proxima()
		_titulo_da_proxima = "Onda %d de %d" % [partida.ondas.iniciadas + 1, partida.ondas.total()]
		_proxima_onda = proxima
		recomposicoes_do_resumo += 1
		if not ResumoDaOnda.rotas(proxima).has(desenho_da_rota_da_onda.rota_mostrada()):
			desenho_da_rota_da_onda.esconder()
	if not _sinalizadores.a_vista:
		if _painel_da_onda.visible:
			_paineis.fechar(DonoDosPaineis.PainelAberto.ONDA)
	elif _painel_da_onda.visible:
		_atualizar_painel()


func _atualizar_painel() -> void:
	_painel_da_onda.mostrar_onda(_titulo_da_proxima, _proxima_onda, _rotulo_do_botao_da_onda(),
			partida.recusa_de_pedir_onda() == Recusa.NENHUMA)


func _rotulo_do_botao_da_onda() -> String:
	var passo := partida.relogio.passo
	var recusa := partida.recusa_de_pedir_onda()
	var comecou := partida.ondas.ja_comecou()
	# O prêmio é o da próxima onda: antecipar uma muda o rótulo mesmo no mesmo passo.
	var iniciadas := partida.ondas.iniciadas
	if (passo == _passo_do_rotulo and recusa == _recusa_do_rotulo and comecou == _comecou_no_rotulo
			and iniciadas == _iniciadas_no_rotulo):
		return _rotulo_do_botao
	_passo_do_rotulo = passo
	_recusa_do_rotulo = recusa
	_comecou_no_rotulo = comecou
	_iniciadas_no_rotulo = iniciadas
	rotulos_do_botao_refeitos += 1
	if not comecou:
		_rotulo_do_botao = "Começar"
	else:
		var premio := partida.premio_de_antecipar_agora()
		_rotulo_do_botao = "Antecipar (+%d Comida, +%d Ouro)" % [premio.comida, premio.ouro]
	return _rotulo_do_botao


## Uma vez só, com os números do fim, e fecha tudo o que estava aberto por baixo.
func _mostrar_fim() -> void:
	if _resultado.visible:
		return
	_sons.encerrar()
	var registro := partida.registro
	_resultado.mostrar(partida.estado == Partida.Estado.VITORIA, partida.estrelas(), partida.vidas,
			_fase.vidas, partida.ondas.iniciadas, partida.ondas.total(), registro.abates,
			floori(float(registro.passos) / Relogio.PASSOS_POR_SEGUNDO),
			registro.vidas_perdidas_por_rota)
	_resultado.definir_o_registro(_leituras.registrar_o_fim())
	_paineis.fechar()
	_informacao.visible = false
	_pausas.menu.fechar()
	_pausas.atualizar()


## Área livre para o mapa: abaixo da barra do topo (altura mínima combinada, que já inclui
## a margem do recorte) até a borda de baixo da tela (#199).
func _area_do_mapa() -> Rect2:
	var tela := get_viewport_rect().size
	var topo := _barra.get_combined_minimum_size().y + FOLGA_DO_MAPA
	return Rect2(0, topo, tela.x, tela.y - topo)


## Vários `size_changed` seguidos (comum no celular) viram um só reenquadramento, no fim do quadro.
func _ao_mudar_o_tamanho() -> void:
	if _enquadrar_pendente:
		return
	_enquadrar_pendente = true
	_enquadrar_no_fim_do_quadro.call_deferred()


func _enquadrar_no_fim_do_quadro() -> void:
	_enquadrar_pendente = false
	if is_inside_tree():
		_enquadrar()


func _enquadrar() -> void:
	enquadramentos += 1
	var area := _area_do_mapa()
	vista.enquadrar(area, ALTURA_DE_REFERENCIA - area.position.y)
	if _sinalizadores != null:
		_sinalizadores.posicionar()


func _montar_interface() -> void:
	# Por cima do mapa e embaixo da barra e dos painéis.
	mira_do_arrasto = MiraDoArrasto.new()
	add_child(mira_do_arrasto)
	_leituras = LigacaoDasLeituras.new(partida, vista, desenho_de_tropas, desenho, self)
	_leituras.caminho_do_registro = caminho_do_registro
	_barra = BarraDoTopo.new()
	add_child(_barra)
	_barra.montar(self, carga > 0)
	_leituras.barra_do_topo = _barra
	_selecao = SelecaoDeTropa.new(partida, vista, desenho_de_tropas, desenho_da_selecao)
	_selecao.desenho_de_inimigos = desenho
	_arrasto = ArrastoDaTropa.new(partida, vista, _barra, _selecao, desenho_de_tropas, mira_do_arrasto)

	_retrato = RetratoDoHeroi.new()
	add_child(_retrato)
	_retrato.montar(partida, folhas, self)
	_retrato.heroi_tocado.connect(_selecao.escolher)
	_informacao = PainelDeInformacao.new()
	add_child(_informacao)
	_informacao.montar(partida, folhas, _selecao, self)

	_sinalizadores = Sinalizadores.new()
	_sinalizadores.name = "Sinalizadores"
	_sinalizadores.set_anchors_preset(Control.PRESET_FULL_RECT)
	_sinalizadores.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_registrar(_sinalizadores)
	_sinalizadores.montar(partida, vista, _area_do_mapa, folhas)
	_sinalizadores.tocado.connect(tocar_sinalizador)

	_painel_da_onda = PainelDaOnda.new()
	PecasDePainel.ancorar_embaixo(_painel_da_onda)
	add_child(_painel_da_onda)
	_painel_da_onda.montar(folhas, self)
	_painel_da_onda.acao_pedida.connect(_ao_pedir_acao_do_painel)
	_painel_da_onda.fechar_pedido.connect(_ao_pedir_fechar_o_painel)
	_painel_da_onda.visibility_changed.connect(_ao_mudar_a_visibilidade_do_painel_da_onda)

	var painel_do_castelo := PainelDoCastelo.new()
	PecasDePainel.ancorar_embaixo(painel_do_castelo)
	add_child(painel_do_castelo)
	painel_do_castelo.folhas = folhas
	painel_do_castelo.montar(_cartas, self)
	_castelo = LigacaoDoCastelo.new(partida, painel_do_castelo)
	_castelo.etiqueta = vista.etiqueta_do_castelo
	var artes_das_eras: Array[Texture2D] = []
	for n in partida.fase.eras.size():
		artes_das_eras.append(vista.arte_fechada_da_era(n + 1))
	painel_do_castelo.eras.artes_das_eras = artes_das_eras
	_selo_da_era = SeloDaEra.new()
	add_child(_selo_da_era)
	# Na ordem do retrato: os painéis de baixo ficam por cima.
	move_child(_selo_da_era, _retrato.get_index() + 1)
	_selo_da_era.artes_das_eras = artes_das_eras
	_selo_da_era.montar(partida, self)
	_selos_das_tropas = SelosDasTropas.new()
	add_child(_selos_das_tropas)
	move_child(_selos_das_tropas, _selo_da_era.get_index() + 1)
	_selos_das_tropas.montar(partida, _cartas, _selo_da_era, self)

	_torres = LigacaoDasTorres.new(partida, vista, self)
	_torres.desenho_de_torres.arte = arte_das_torres
	_torres.desenho_de_torres.folhas = folhas
	_torres.desenho_de_torres.desenho_de_inimigos = desenho
	_torres.desenho_de_torres.ficha = partida.fase.torre
	desenho_de_flechas.desenho_de_torres = _torres.desenho_de_torres
	desenho_de_catapultas.desenho_de_torres = _torres.desenho_de_torres
	desenho_de_catapultas.arte = arte_das_catapultas
	_torres.aberto.connect(_ao_abrir_o_card)

	_paineis = DonoDosPaineis.new(partida, _castelo, _torres, _painel_da_onda, _selecao)
	_paineis.informacao = _informacao
	_roteador = RoteadorDoToque.new(partida, vista, _barra, _selecao, _torres, _paineis)
	_roteador.informacao = _informacao

	_pausas = LigacaoDasPausas.new(partida, _barra, _torres, self)
	_pausas.pausou_tatica.connect(_ao_pausar_a_tatica)
	_pausas.desistiu.connect(_ao_desistir)
	_barra.botao_menu.pressed.connect(_pausas.abrir_o_menu)
	var guarda_do_som := GuardaDoSom.new(caminho_do_som)
	_sons = SonsDaPartida.new()
	_sons.name = "Sons"
	add_child(_sons)
	_sons.montar(guarda_do_som)
	_pausas.menu.mostrar_o_som(guarda_do_som)
	_pausas.menu.som_mudou.connect(_sons.aplicar_a_guarda)
	_pausas.abriu_o_menu.connect(_sons.pausar_a_musica)
	_selecao.foi_escolhida.connect(_sons.responder_a_escolha)
	_selecao.vai_cumprir.connect(_sons.responder_a_ordem)
	_selecao.vai_atacar.connect(_sons.responder_ao_ataque)
	_castelo.aberto.connect(_sons.responder_ao_castelo)
	_torres.aberto.connect(_sons.responder_a_torre)

	_resultado = TelaDeResultado.new()
	add_child(_resultado)
	_resultado.montar(self)
	_resultado.voltar.connect(voltar.emit)


func _registrar(no: Control) -> void:
	no.unique_name_in_owner = true
	add_child(no)
	no.owner = self
