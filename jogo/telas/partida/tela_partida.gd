class_name TelaPartida
extends Control
## A tela da partida (GDD §10 e §13). Não tem regra: cria a `Partida`, chama `avancar` a
## cada quadro e pede aos desenhos que mostrem o estado. Nunca muda a partida por conta
## própria além de `avancar`, de comandos e, no modo de carga, de `criar_inimigo`.

signal voltar

## Modo normal: o toque no castelo abre o painel de treinar e o toque num ponto de torre abre o card dela. Bandeira: o próximo toque no chão move a bandeira.
enum Modo { NORMAL, BANDEIRA }

const MARGEM_DO_RECORTE := 72
const MARGEM_LATERAL := 40
const MARGEM_DE_BAIXO := 96
const ALTURA_DO_BOTAO := 120
const ALTURA_DAS_MEDIDAS := 56
const FOLGA_DO_MAPA := 16
## Espaço que a faixa do modo ocupa embaixo da área do mapa; a barra de ações fica acima dele.
const ALTURA_RESERVADA_PARA_A_FAIXA := 200
## Medido: com 1077 de área a coluna única cruza um sinalizador; com 1557 cabe folgada.
const ALTURA_DA_AREA_PARA_UMA_COLUNA := 1300
const TAMANHO_DO_TEXTO_DA_BARRA := 40
const TAMANHO_DO_TEXTO_DA_ONDA := 40
const FASE_PADRAO := &"praia_de_troia"

var partida: Partida
var vista: VistaDoMapa
var desenho: DesenhoDeInimigos
var desenho_de_tropas: DesenhoDeTropas
var desenho_da_bandeira: DesenhoDaBandeira
var desenho_da_selecao: DesenhoDaSelecao
var desenho_de_torres: DesenhoDeTorres:
	get:
		return _torres.desenho_de_torres
var desenho_de_flechas: DesenhoDeFlechas:
	get:
		return _torres.desenho_de_flechas
## Id da tropa selecionada com o dedo, ou 0.
var tropa_selecionada: int:
	get:
		return _selecao.tropa
## Inimigos mantidos em campo no modo de carga (0 = desligado). Definir antes de entrar na árvore.
var carga := 0
## Onde ficam os presets do jogador. Vazio: a partida não lê nem grava (o padrão dos testes).
## Definir antes de entrar na árvore.
var caminho_dos_presets := ""
var modo := Modo.NORMAL
## Quantas vezes a câmera foi enquadrada (a tela reenquadra no máximo uma vez por quadro).
var enquadramentos := 0
## Quantas vezes o resumo da próxima onda foi recalculado (só muda com a próxima onda).
var recomposicoes_do_resumo := 0

var _fase: FichaFase
var _barra: MarginContainer
var _vidas: Label
var _comida: Label
var _ouro: Label
var _onda: Label
var _sinalizadores: Sinalizadores
var _painel_da_onda: PainelDaOnda
var _castelo: LigacaoDoCastelo
var _torres: LigacaoDasTorres
var _pausas: LigacaoDasPausas
var _botao_do_menu: Button
var _selecao: SelecaoDeTropa
var _cartas: Array[FichaUnidade] = []
var _acoes: BarraDeAcoes
var _faixa_do_modo: FaixaDoModo
## Título e lista da próxima onda, guardados enquanto ela não muda.
var _titulo_da_proxima := ""
var _resumo_da_proxima := ""
var _medidas: Label
var _resultado: TelaDeResultado
var _enquadrar_pendente := false
var _modo_de_carga: ModoDeCarga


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
	desenho = DesenhoDeInimigos.new()
	desenho.name = "Desenho"
	add_child(desenho)
	desenho.montar(partida.mapa, _fase.largura_da_rota)
	desenho_de_tropas = DesenhoDeTropas.new()
	desenho_de_tropas.name = "DesenhoDeTropas"
	add_child(desenho_de_tropas)
	desenho_da_bandeira = DesenhoDaBandeira.new()
	desenho_da_bandeira.name = "DesenhoDaBandeira"
	add_child(desenho_da_bandeira)
	desenho_da_selecao = DesenhoDaSelecao.new()
	desenho_da_selecao.name = "DesenhoDaSelecao"
	add_child(desenho_da_selecao)

	_montar_interface()
	_enquadrar()
	_atualizar_barra()
	_atualizar_proxima_onda()
	_atualizar_tropas_e_bandeira()
	_pausas.atualizar()


## O toque que nenhum botão consumiu chega aqui. Só trata clique de mouse: o toque do celular
## chega como clique emulado, o que depende de `input_devices/pointing/emulate_mouse_from_touch`
## ligado no projeto (testado em test_projeto.gd). Tratar também `InputEventScreenTouch`
## contaria o mesmo toque duas vezes.
func _gui_input(evento: InputEvent) -> void:
	var clique := evento as InputEventMouseButton
	if clique != null and clique.pressed and clique.button_index == MOUSE_BUTTON_LEFT:
		tocar_no_mapa(clique.position)


## O que acontece quando um toque chega ao mapa, conforme o modo.
func tocar_no_mapa(ponto_da_tela: Vector2) -> void:
	match modo:
		Modo.BANDEIRA:
			# Acima do fim da barra do topo não é mapa (rótulos da barra caem aqui).
			if ponto_da_tela.y < _barra.get_global_rect().end.y:
				return
			var ponto := vista.no_mapa(ponto_da_tela)
			if ponto == Vector2.INF:
				return
			# A partida pode recusar (pausa): a tela não guarda estado próprio e sai do modo igual.
			partida.mover_bandeira(ponto)
			_definir_modo(Modo.NORMAL)
		Modo.NORMAL:
			if ponto_da_tela.y < _barra.get_global_rect().end.y:
				return
			# Tropa tocada, ponto de torre, ordem para a tropa selecionada, castelo, nada.
			if (_selecao.tocar_na_tropa(ponto_da_tela) or _torres.tocar(ponto_da_tela)
					or _selecao.ordenar(ponto_da_tela)):
				return
			# O alto do corpo do castelo aparece acima do chão dele: confere a tela e depois o chão.
			if vista.castelo_na_tela(ponto_da_tela) or vista.e_o_castelo(vista.no_mapa(ponto_da_tela)):
				_abrir_o_castelo()


func _definir_modo(novo: Modo) -> void:
	modo = novo
	_faixa_do_modo.visible = novo == Modo.BANDEIRA
	if novo == Modo.BANDEIRA:
		_selecao.limpar()
		_painel_da_onda.visible = false
		_castelo.fechar()
		_torres.fechar()


func _ao_pedir_a_bandeira() -> void:
	if partida.estado == Partida.Estado.EM_CURSO and partida.relogio.aceita_comandos():
		_definir_modo(Modo.BANDEIRA)


## Abrir o painel sai do modo bandeira (o próximo toque fora dele não pode mover a bandeira)
## e fecha o painel da onda.
func _abrir_o_castelo() -> void:
	if partida.estado != Partida.Estado.EM_CURSO or not partida.relogio.aceita_comandos():
		return
	_definir_modo(Modo.NORMAL)
	_selecao.limpar()
	_painel_da_onda.visible = false
	_torres.fechar()
	_castelo.abrir()


## Na pausa tática só se olha (pedido #69): fecha o que dá ordem. O card da torre fica, só para olhar.
func _ao_pausar_a_tatica() -> void:
	_definir_modo(Modo.NORMAL)
	_painel_da_onda.visible = false
	_castelo.fechar()


## O card da torre abre sozinho e fecha os outros painéis de baixo (nunca ficam dois abertos).
func _ao_abrir_o_card() -> void:
	_painel_da_onda.visible = false
	_castelo.fechar()


## Os painéis de baixo cobrem os botões da barra: ela fica escondida enquanto um está aberto.
func _atualizar_a_barra_de_acoes() -> void:
	_acoes.visible = (not _castelo.painel.visible and not _torres.card.visible
			and partida.estado == Partida.Estado.EM_CURSO)


func _enter_tree() -> void:
	var tamanho_do_viewport := get_viewport().size_changed
	if not tamanho_do_viewport.is_connected(_ao_mudar_o_tamanho):
		tamanho_do_viewport.connect(_ao_mudar_o_tamanho)


func _exit_tree() -> void:
	var tamanho_do_viewport := get_viewport().size_changed
	if tamanho_do_viewport.is_connected(_ao_mudar_o_tamanho):
		tamanho_do_viewport.disconnect(_ao_mudar_o_tamanho)


func _process(delta: float) -> void:
	if _resultado.visible:
		return
	if _modo_de_carga != null and partida.estado == Partida.Estado.EM_CURSO:
		_modo_de_carga.completar(partida)
	var antes := Time.get_ticks_usec()
	var rodados := partida.avancar(delta)
	if _modo_de_carga != null:
		_medidas.text = _modo_de_carga.medir(partida, Time.get_ticks_usec() - antes, rodados)
	partida.recolher_eventos()
	desenho.atualizar(partida.inimigos,
			partida.relogio.fracao_do_passo() * Relogio.DURACAO_DO_PASSO * _fase.velocidade_base)
	_atualizar_tropas_e_bandeira()
	_torres.atualizar()
	_atualizar_barra()
	_atualizar_proxima_onda()
	_castelo.atualizar()
	_pausas.atualizar()
	if partida.estado != Partida.Estado.EM_CURSO:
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
	desenho_de_tropas.atualizar(partida.tropas.em_campo)
	desenho_da_bandeira.atualizar(partida.mapa.ponto_de(partida.bandeira))


## Um toque no sinalizador da rota: o segundo de um toque duplo começa ou antecipa direto;
## um toque só abre o painel da próxima onda. `agora_ms` vem do botão (relógio de parede).
func tocar_sinalizador(rota: int, agora_ms: int) -> void:
	if not _sinalizadores.a_vista or not partida.relogio.aceita_comandos():
		return
	# Quem abre outro painel ou começa a onda sai do modo bandeira, sem mover.
	_definir_modo(Modo.NORMAL)
	if _sinalizadores.toque.tocar(rota, agora_ms):
		_painel_da_onda.visible = false
		if _pedir_comando_de_onda(&"toque_duplo") == Recusa.NENHUMA:
			_sinalizadores.toque.registrar_aceito(agora_ms)
	else:
		_castelo.fechar()
		_torres.fechar()
		_painel_da_onda.visible = true
		_atualizar_painel()


## Antes da primeira onda chama a primeira; depois, antecipa. A partida pode recusar
## (pausa, fim de partida) e a tela não guarda estado próprio: o próximo quadro mostra o que vale.
func _pedir_comando_de_onda(origem: StringName) -> StringName:
	var recusa := Recusa.NENHUMA
	if partida.ondas.ja_comecou():
		recusa = partida.antecipar_onda(origem)
	else:
		recusa = partida.chamar_primeira_onda()
	_atualizar_proxima_onda()
	return recusa


func _ao_pedir_acao_do_painel() -> void:
	_painel_da_onda.visible = false
	_pedir_comando_de_onda(&"botao")


func _ao_pedir_fechar_o_painel() -> void:
	_painel_da_onda.visible = false


## Quando a próxima onda muda, guarda o resumo dela; a cada quadro só o que muda
## (contagem dos sinalizadores e prêmio no botão do painel aberto).
func _atualizar_proxima_onda() -> void:
	if _sinalizadores.atualizar():
		var proxima := partida.ondas.proxima()
		_titulo_da_proxima = "Onda %d de %d" % [partida.ondas.iniciadas + 1, partida.ondas.total()]
		_resumo_da_proxima = ResumoDaOnda.texto(proxima)
		recomposicoes_do_resumo += 1
	if not _sinalizadores.a_vista:
		_painel_da_onda.visible = false
	elif _painel_da_onda.visible:
		_atualizar_painel()


func _atualizar_painel() -> void:
	_painel_da_onda.mostrar_onda(_titulo_da_proxima, _resumo_da_proxima, _rotulo_do_botao_da_onda())


func _rotulo_do_botao_da_onda() -> String:
	if not partida.ondas.ja_comecou():
		return "Começar"
	var premio := partida.premio_de_antecipar_agora()
	return "Antecipar (+%d Comida, +%d Ouro)" % [premio.comida, premio.ouro]


func _atualizar_barra() -> void:
	_vidas.text = "Vidas %d" % partida.vidas
	_comida.text = "Comida %d" % partida.economia.comida
	_ouro.text = "Ouro %d" % partida.economia.ouro
	_onda.text = _texto_da_onda()


## Antes da primeira onda convida a tocar no sinalizador; com próxima a caminho mostra a contagem.
func _texto_da_onda() -> String:
	var ondas := partida.ondas
	if not ondas.ja_comecou():
		return "Toque no sinalizador para começar" if ondas.total() > 0 else ""
	var texto := "Onda %d de %d" % [ondas.iniciadas, ondas.total()]
	if ondas.ha_proxima():
		var passos := ondas.passos_para_a_proxima(partida.relogio.passo)
		texto += " · próxima em %d s" % ceili(float(passos) / Relogio.PASSOS_POR_SEGUNDO)
	return texto


## Uma vez só, com os números do fim, e fecha tudo o que estava aberto por baixo.
func _mostrar_fim() -> void:
	if _resultado.visible:
		return
	var registro := partida.registro
	_resultado.mostrar(partida.estado == Partida.Estado.VITORIA, partida.estrelas(), partida.vidas,
			_fase.vidas, partida.ondas.iniciadas, partida.ondas.total(), registro.abates,
			registro.passos / Relogio.PASSOS_POR_SEGUNDO)
	_acoes.visible = false
	_castelo.fechar()
	_torres.fechar()
	_painel_da_onda.visible = false
	_pausas.menu.fechar()
	_definir_modo(Modo.NORMAL)


## Área livre para o mapa: abaixo da barra do topo (altura mínima combinada, que já inclui
## a margem do recorte) e acima da margem de baixo.
func _area_do_mapa() -> Rect2:
	var tela := get_viewport_rect().size
	var topo := _barra.get_combined_minimum_size().y + FOLGA_DO_MAPA
	return Rect2(0, topo, tela.x, tela.y - topo - MARGEM_DE_BAIXO)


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
	vista.enquadrar(_area_do_mapa())
	if _sinalizadores != null:
		_sinalizadores.posicionar()
	if _acoes != null:
		_posicionar_as_acoes()


## Na lateral direita, no fim da área do mapa, acima do espaço da faixa do modo. Com a área
## baixa (1440 de altura) quatro botões em coluna cruzariam o sinalizador da rota da direita:
## vão para duas colunas.
func _posicionar_as_acoes() -> void:
	var area := _area_do_mapa()
	_acoes.columns = 1 if area.size.y >= ALTURA_DA_AREA_PARA_UMA_COLUNA else 2
	_acoes.size = _acoes.get_combined_minimum_size()
	_acoes.position = Vector2(area.end.x - MARGEM_LATERAL - _acoes.size.x,
			area.end.y - ALTURA_RESERVADA_PARA_A_FAIXA - _acoes.size.y)


func _montar_interface() -> void:
	_barra = MarginContainer.new()
	_barra.name = "BarraDoTopo"
	_barra.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_barra.add_theme_constant_override("margin_top", MARGEM_DO_RECORTE)
	_barra.add_theme_constant_override("margin_left", MARGEM_LATERAL)
	_barra.add_theme_constant_override("margin_right", MARGEM_LATERAL)
	_barra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_registrar(_barra)

	var coluna := VBoxContainer.new()
	coluna.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_barra.add_child(coluna)
	var linha := HBoxContainer.new()
	linha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	linha.add_theme_constant_override("separation", 24)
	coluna.add_child(linha)

	_vidas = _texto_da_barra("Vidas", linha)
	_comida = _texto_da_barra("Comida", linha)
	_ouro = _texto_da_barra("Ouro", linha)

	_botao_do_menu = Button.new()
	_botao_do_menu.name = "BotaoMenu"
	_botao_do_menu.unique_name_in_owner = true
	_botao_do_menu.text = "Menu"
	_botao_do_menu.custom_minimum_size = Vector2(200, ALTURA_DO_BOTAO)
	linha.add_child(_botao_do_menu)
	_botao_do_menu.owner = self

	_onda = Label.new()
	_onda.name = "Onda"
	_onda.unique_name_in_owner = true
	_onda.add_theme_font_size_override("font_size", TAMANHO_DO_TEXTO_DA_ONDA)
	coluna.add_child(_onda)
	_onda.owner = self

	_medidas = Label.new()
	_medidas.name = "Medidas"
	_medidas.unique_name_in_owner = true
	_medidas.custom_minimum_size.y = ALTURA_DAS_MEDIDAS
	_medidas.add_theme_font_size_override("font_size", 36)
	_medidas.visible = carga > 0
	coluna.add_child(_medidas)
	_medidas.owner = self
	_selecao = SelecaoDeTropa.new(partida, vista, desenho_de_tropas, desenho_da_selecao,
			SelecaoDeTropa.novo_texto(_onda, self), _onda)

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
	_painel_da_onda.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_painel_da_onda.offset_left = MARGEM_LATERAL
	_painel_da_onda.offset_right = -MARGEM_LATERAL
	_painel_da_onda.offset_bottom = -MARGEM_DE_BAIXO
	_painel_da_onda.offset_top = -MARGEM_DE_BAIXO
	_painel_da_onda.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(_painel_da_onda)
	_painel_da_onda.montar(self)
	_painel_da_onda.acao_pedida.connect(_ao_pedir_acao_do_painel)
	_painel_da_onda.fechar_pedido.connect(_ao_pedir_fechar_o_painel)

	var painel_do_castelo := PainelDoCastelo.new()
	painel_do_castelo.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	painel_do_castelo.offset_left = MARGEM_LATERAL
	painel_do_castelo.offset_right = -MARGEM_LATERAL
	painel_do_castelo.offset_bottom = -MARGEM_DE_BAIXO
	painel_do_castelo.offset_top = -MARGEM_DE_BAIXO
	painel_do_castelo.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(painel_do_castelo)
	painel_do_castelo.montar(_cartas, self)
	_castelo = LigacaoDoCastelo.new(partida, painel_do_castelo, caminho_dos_presets)
	_castelo.bandeira_pedida.connect(_ao_pedir_a_bandeira)
	painel_do_castelo.visibility_changed.connect(_atualizar_a_barra_de_acoes)

	_torres = LigacaoDasTorres.new(partida, vista, self)
	_torres.aberto.connect(_ao_abrir_o_card)
	_torres.card.visibility_changed.connect(_atualizar_a_barra_de_acoes)

	_faixa_do_modo = FaixaDoModo.new()
	add_child(_faixa_do_modo)
	_faixa_do_modo.montar(self, "Toque no mapa para mover a bandeira")
	_faixa_do_modo.cancelar_pedido.connect(_definir_modo.bind(Modo.NORMAL))

	_pausas = LigacaoDasPausas.new(partida, _acoes, _torres, self)
	_pausas.pausou_tatica.connect(_ao_pausar_a_tatica)
	_pausas.desistiu.connect(_ao_desistir)
	_botao_do_menu.pressed.connect(_pausas.abrir_o_menu)

	_resultado = TelaDeResultado.new()
	add_child(_resultado)
	_resultado.montar(self)
	_resultado.voltar.connect(voltar.emit)


func _texto_da_barra(nome: String, linha: HBoxContainer) -> Label:
	var texto := Label.new()
	texto.name = nome
	texto.unique_name_in_owner = true
	texto.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texto.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	texto.add_theme_font_size_override("font_size", TAMANHO_DO_TEXTO_DA_BARRA)
	linha.add_child(texto)
	texto.owner = self
	return texto


func _registrar(no: Control) -> void:
	no.unique_name_in_owner = true
	add_child(no)
	no.owner = self
