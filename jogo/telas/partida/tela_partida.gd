class_name TelaPartida
extends Control
## A tela da partida (GDD §10 e §13). Não tem regra: cria a `Partida`, chama `avancar` a
## cada quadro e pede aos desenhos que mostrem o estado. Nunca muda a partida por conta
## própria além de `avancar`, de comandos e, no modo de carga, de `criar_inimigo`.

signal voltar

## Modo normal: o toque no castelo abre o painel de treinar e o toque num ponto de torre abre o card dela. Bandeira: o próximo toque no chão move a bandeira.
enum Modo { NORMAL, BANDEIRA }

const MARGEM_LATERAL := PecasDePainel.MARGEM_LATERAL
## A distância entre os painéis de baixo e a base da tela; o mapa passa por baixo dela (#199).
const MARGEM_DE_BAIXO := PecasDePainel.MARGEM_DE_BAIXO
const FOLGA_DO_MAPA := 16
## Nas telas mais altas que esta o mapa é enquadrado como nela, preso embaixo, e a sobra fica no
## alto, coberta pelo mar (#199).
const ALTURA_DE_REFERENCIA := 1920
## Quanto os botões de ação ficam acima da faixa do modo. Pouco: junto com o vão pequeno entre eles
## (`BarraDeAcoes.SEPARACAO`), deixa o alto de `Bandeira` abaixo da tropa parada no fim da rota da
## direita, que nas telas de 1780 a 1820 desce perto do grupo.
const FOLGA_ACIMA_DA_FAIXA := 8
## Espaço acima da margem de baixo que fica para a faixa do modo (a mais alta das faixas de baixo); os
## botões de ação ficam acima dele.
const ALTURA_RESERVADA_PARA_A_FAIXA := FaixaDoModo.ALTURA + FOLGA_ACIMA_DA_FAIXA
const FASE_PADRAO := &"praia_de_troia"

var partida: Partida
## As folhas de sprites das unidades, carregadas todas ao montar (os testes trocam antes de entrar na
## árvore).
var folhas := FolhasDasUnidades.padrao()
var vista: VistaDoMapa
var desenho: DesenhoDeInimigos
var desenho_de_tropas: DesenhoDeTropas
var desenho_da_bandeira: DesenhoDaBandeira
var desenho_da_selecao: DesenhoDaSelecao
var desenho_de_torres: DesenhoDeTorres:
	get:
		return _torres.desenho_de_torres
var desenho_de_flechas: DesenhoDeFlechas
## Id da tropa selecionada com o dedo, ou 0.
var tropa_selecionada: int:
	get:
		return _selecao.tropa
## Inimigos mantidos em campo no modo de carga (0 = desligado). Definir antes de entrar na árvore.
var carga := 0
## Onde ficam os presets do jogador. Vazio: a partida não lê nem grava (o padrão dos testes).
## Definir antes de entrar na árvore.
var caminho_dos_presets := ""
## Onde o registro da partida é gravado no fim. Vazio: não grava (o padrão dos testes).
var caminho_do_registro := ""
## O modo bandeira é guardado em `DonoDosPaineis`; mudar daqui só vale para teste (liga ou desliga
## o modo sem abrir nem fechar painel).
var modo: Modo:
	get:
		return Modo.BANDEIRA if _paineis.modo_bandeira else Modo.NORMAL
	set(valor):
		_paineis.modo_bandeira = valor == Modo.BANDEIRA
## Quantas vezes a câmera foi enquadrada (a tela reenquadra no máximo uma vez por quadro).
var enquadramentos := 0
## Quantas vezes o resumo da próxima onda foi recalculado (só muda com a próxima onda).
var recomposicoes_do_resumo := 0

var _fase: FichaFase
var _barra: BarraDoTopo
var _sinalizadores: Sinalizadores
var _painel_da_onda: PainelDaOnda
var _castelo: LigacaoDoCastelo
var _torres: LigacaoDasTorres
var _pausas: LigacaoDasPausas
var _selecao: SelecaoDeTropa
var _paineis: DonoDosPaineis
var _roteador: RoteadorDoToque
var _cartas: Array[FichaUnidade] = []
var _acoes: BarraDeAcoes
var _faixa_do_modo: FaixaDoModo
var _faixa_da_selecao: FaixaDaSelecao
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
var _resumo_da_proxima := ""
var _resultado: TelaDeResultado
var _enquadrar_pendente := false
var _modo_de_carga: ModoDeCarga
var _leituras: LigacaoDasLeituras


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
	if not caminho_dos_presets.is_empty():
		_fase = PresetsDoJogador.aplicar(_fase, _cartas, caminho_dos_presets)
	if carga > 0:
		_fase = ModoDeCarga.fase_de(_fase)
		_modo_de_carga = ModoDeCarga.new(carga)
	mouse_filter = Control.MOUSE_FILTER_STOP
	partida = Partida.new(_fase)

	vista = VistaDoMapa.new()
	vista.name = "Vista"
	add_child(vista)
	vista.montar(_fase)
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
	desenho_da_bandeira = DesenhoDaBandeira.new()
	desenho_da_bandeira.name = "DesenhoDaBandeira"
	add_child(desenho_da_bandeira)
	desenho_da_selecao = DesenhoDaSelecao.new()
	desenho_da_selecao.name = "DesenhoDaSelecao"
	add_child(desenho_da_selecao)
	desenho_de_flechas = DesenhoDeFlechas.new()
	desenho_de_flechas.name = "DesenhoDeFlechas"
	add_child(desenho_de_flechas)
	desenho_de_flechas.montar()
	var aquecimento := AquecimentoDosMateriais.new()
	aquecimento.name = "AquecimentoDosMateriais"
	add_child(aquecimento)
	aquecimento.montar(folhas, Vector3(_fase.portao.x, 0, _fase.portao.y))

	_montar_interface()
	_enquadrar()
	_barra.atualizar(partida)
	_atualizar_proxima_onda()
	_atualizar_tropas_e_bandeira()
	_pausas.atualizar()
	_pausas.ouvir_a_aba_do_navegador()


## O toque que nenhum botão consumiu chega aqui. Só trata clique de mouse: o toque do celular
## chega como clique emulado, o que depende de `input_devices/pointing/emulate_mouse_from_touch`
## ligado no projeto (testado em test_projeto.gd). Tratar também `InputEventScreenTouch`
## contaria o mesmo toque duas vezes.
func _gui_input(evento: InputEvent) -> void:
	var clique := evento as InputEventMouseButton
	if clique != null and clique.pressed and clique.button_index == MOUSE_BUTTON_LEFT:
		tocar_no_mapa(clique.position)


## O que acontece quando um toque chega ao mapa: quem decide é o `RoteadorDoToque`.
func tocar_no_mapa(ponto_da_tela: Vector2) -> void:
	_roteador.tocar(ponto_da_tela)


func _ao_pedir_a_bandeira() -> void:
	_paineis.abrir(DonoDosPaineis.PainelAberto.BANDEIRA)


func _abrir_o_castelo() -> void:
	_paineis.abrir(DonoDosPaineis.PainelAberto.CASTELO)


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
	desenho.receber_eventos(eventos)
	desenho_de_tropas.receber_eventos(eventos)
	desenho.receber_flechas(partida.projeteis.em_voo)
	desenho_de_tropas.receber_flechas(partida.projeteis.em_voo)
	desenho.atualizar(partida.inimigos,
			partida.relogio.fracao_do_passo() * Relogio.DURACAO_DO_PASSO * _fase.velocidade_base,
			AnimacaoDaUnidade.tempo_de_jogo(partida.relogio), delta)
	_atualizar_tropas_e_bandeira()
	_torres.atualizar()
	desenho_de_flechas.atualizar(partida.projeteis.em_voo, desenho)
	_leituras.atualizar()
	_barra.atualizar(partida)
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


func _atualizar_tropas_e_bandeira() -> void:
	_selecao.atualizar()
	# Painel de baixo aberto (castelo, card ou onda) cobriria a faixa: ela espera fechar.
	_faixa_da_selecao.visible = (_selecao.tropa != 0
			and _paineis.aberto() == DonoDosPaineis.PainelAberto.NENHUM)
	desenho_de_tropas.atualizar(partida.tropas.em_campo, AnimacaoDaUnidade.tempo_de_jogo(partida.relogio))
	desenho_da_bandeira.atualizar(partida.mapa.ponto_de(partida.bandeira))


## Um toque no sinalizador da rota: o segundo de um toque duplo começa ou antecipa direto;
## um toque só abre o painel da próxima onda. `agora_ms` vem do botão (relógio de parede).
func tocar_sinalizador(rota: int, agora_ms: int) -> void:
	if not _sinalizadores.a_vista or not partida.relogio.aceita_comandos():
		return
	if _sinalizadores.toque.tocar(rota, agora_ms):
		# Quem começa a onda sai do modo bandeira, sem mover, e fecha o painel da onda.
		_paineis.fechar(DonoDosPaineis.PainelAberto.BANDEIRA)
		_paineis.fechar(DonoDosPaineis.PainelAberto.ONDA)
		if _pedir_comando_de_onda(&"toque_duplo") == Recusa.NENHUMA:
			_sinalizadores.toque.registrar_aceito(agora_ms)
	else:
		_paineis.abrir(DonoDosPaineis.PainelAberto.ONDA)
		_atualizar_painel()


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


## Quando a próxima onda muda, guarda o resumo dela; a cada quadro só o que muda
## (contagem dos sinalizadores e prêmio no botão do painel aberto).
func _atualizar_proxima_onda() -> void:
	if _sinalizadores.atualizar():
		var proxima := partida.ondas.proxima()
		_titulo_da_proxima = "Onda %d de %d" % [partida.ondas.iniciadas + 1, partida.ondas.total()]
		_resumo_da_proxima = ResumoDaOnda.texto(proxima)
		recomposicoes_do_resumo += 1
	if not _sinalizadores.a_vista:
		if _painel_da_onda.visible:
			_paineis.fechar(DonoDosPaineis.PainelAberto.ONDA)
	elif _painel_da_onda.visible:
		_atualizar_painel()


func _atualizar_painel() -> void:
	_painel_da_onda.mostrar_onda(_titulo_da_proxima, _resumo_da_proxima, _rotulo_do_botao_da_onda(),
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
	var registro := partida.registro
	_resultado.mostrar(partida.estado == Partida.Estado.VITORIA, partida.estrelas(), partida.vidas,
			_fase.vidas, partida.ondas.iniciadas, partida.ondas.total(), registro.abates,
			floori(float(registro.passos) / Relogio.PASSOS_POR_SEGUNDO),
			registro.vidas_perdidas_por_rota)
	_resultado.definir_o_registro(_leituras.registrar_o_fim())
	_paineis.fechar()
	_faixa_da_selecao.visible = false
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
	if _acoes != null:
		_posicionar_as_acoes()
	if _pausas != null:
		_pausas.posicionar_a_marca(_barra.get_combined_minimum_size().y)


## O grupo dos comandos no canto de baixo à direita da área do mapa, acima da margem de baixo e do
## espaço da faixa do modo (#180, #199); a conta é da `BarraDeAcoes`.
func _posicionar_as_acoes() -> void:
	_acoes.posicionar(_area_do_mapa(), MARGEM_DE_BAIXO + ALTURA_RESERVADA_PARA_A_FAIXA)


func _montar_interface() -> void:
	_leituras = LigacaoDasLeituras.new(partida, vista, desenho_de_tropas, desenho, self)
	_leituras.caminho_do_registro = caminho_do_registro
	_barra = BarraDoTopo.new()
	add_child(_barra)
	_barra.montar(self, carga > 0)
	_leituras.barra_do_topo = _barra
	_faixa_da_selecao = FaixaDaSelecao.new()
	add_child(_faixa_da_selecao)
	_faixa_da_selecao.montar(self)
	_selecao = SelecaoDeTropa.new(partida, vista, desenho_de_tropas, desenho_da_selecao,
			_faixa_da_selecao.texto)

	_sinalizadores = Sinalizadores.new()
	_sinalizadores.name = "Sinalizadores"
	_sinalizadores.set_anchors_preset(Control.PRESET_FULL_RECT)
	_sinalizadores.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_registrar(_sinalizadores)
	_sinalizadores.montar(partida, vista, _area_do_mapa)
	_sinalizadores.tocado.connect(tocar_sinalizador)

	_acoes = BarraDeAcoes.new()
	add_child(_acoes)
	_acoes.montar(self)
	_acoes.bandeira_pedida.connect(_ao_pedir_a_bandeira)
	_acoes.castelo_pedido.connect(_abrir_o_castelo)

	_painel_da_onda = PainelDaOnda.new()
	PecasDePainel.ancorar_embaixo(_painel_da_onda)
	add_child(_painel_da_onda)
	_painel_da_onda.montar(self)
	_painel_da_onda.acao_pedida.connect(_ao_pedir_acao_do_painel)
	_painel_da_onda.fechar_pedido.connect(_ao_pedir_fechar_o_painel)

	var painel_do_castelo := PainelDoCastelo.new()
	PecasDePainel.ancorar_embaixo(painel_do_castelo)
	add_child(painel_do_castelo)
	painel_do_castelo.montar(_cartas, self)
	_castelo = LigacaoDoCastelo.new(partida, painel_do_castelo, caminho_dos_presets)
	_castelo.bandeira_pedida.connect(_ao_pedir_a_bandeira)

	_torres = LigacaoDasTorres.new(partida, vista, self)
	_torres.aberto.connect(_ao_abrir_o_card)

	_faixa_do_modo = FaixaDoModo.new()
	add_child(_faixa_do_modo)
	_faixa_do_modo.montar(self, "Toque no mapa para mover a bandeira")

	_paineis = DonoDosPaineis.new(partida, _castelo, _torres, _painel_da_onda, _faixa_do_modo, _acoes,
			_selecao)
	painel_do_castelo.visibility_changed.connect(_paineis.atualizar_a_barra_de_acoes)
	_torres.card.visibility_changed.connect(_paineis.atualizar_a_barra_de_acoes)
	_painel_da_onda.visibility_changed.connect(_paineis.atualizar_a_barra_de_acoes)
	_faixa_do_modo.cancelar_pedido.connect(_paineis.fechar.bind(DonoDosPaineis.PainelAberto.BANDEIRA))
	_roteador = RoteadorDoToque.new(partida, vista, _barra, _selecao, _torres, _paineis)

	_pausas = LigacaoDasPausas.new(partida, _barra, _acoes, _torres, self)
	_pausas.pausou_tatica.connect(_ao_pausar_a_tatica)
	_pausas.desistiu.connect(_ao_desistir)
	_barra.botao_menu.pressed.connect(_pausas.abrir_o_menu)

	_resultado = TelaDeResultado.new()
	add_child(_resultado)
	_resultado.montar(self)
	_resultado.voltar.connect(voltar.emit)


func _registrar(no: Control) -> void:
	no.unique_name_in_owner = true
	add_child(no)
	no.owner = self
