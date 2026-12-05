class_name TelaPartida
extends Control
## A tela da partida (GDD §10 e §13). Não tem regra: cria a `Partida`, chama `avancar` a
## cada quadro e pede aos desenhos que mostrem o estado. Nunca muda a partida por conta
## própria além de `avancar`, de comandos e, no modo de carga, de `criar_inimigo`.

signal voltar

## Modo normal: o toque no castelo abre o painel de treinar. Bandeira: o próximo toque no chão move a bandeira.
enum Modo { NORMAL, BANDEIRA }

const MARGEM_DO_RECORTE := 72
const MARGEM_LATERAL := 40
const MARGEM_DE_BAIXO := 96
## O painel do castelo é o mais alto; só cabe sem cobrir os sinalizadores nas telas curtas
## (1080 x 1440) se ficar mais perto da borda de baixo.
const MARGEM_DE_BAIXO_DO_CASTELO := 12
const ALTURA_DO_BOTAO := 120
const ALTURA_DAS_MEDIDAS := 56
const FOLGA_DO_MAPA := 16
## Espaço que a faixa do modo ocupa embaixo da área do mapa; a barra de ações fica acima dele.
const ALTURA_RESERVADA_PARA_A_FAIXA := 200
const TAMANHO_DO_TEXTO_DA_BARRA := 40
const TAMANHO_DO_TEXTO_DA_ONDA := 40
const TAMANHO_DO_TEXTO_FIM := 96
const ALTURA_DO_BOTAO_FIM := 140
const FASE_PADRAO := &"praia_de_troia"

var partida: Partida
var vista: VistaDoMapa
var desenho: DesenhoDeInimigos
var desenho_de_tropas: DesenhoDeTropas
var desenho_da_bandeira: DesenhoDaBandeira
## Inimigos mantidos em campo no modo de carga (0 = desligado). Definir antes de entrar na árvore.
var carga := 0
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
var _painel_do_castelo: PainelDoCastelo
var _cartas: Array[FichaUnidade] = []
var _acoes: BarraDeAcoes
var _faixa_do_modo: FaixaDoModo
## Título e lista da próxima onda, guardados enquanto ela não muda.
var _titulo_da_proxima := ""
var _resumo_da_proxima := ""
var _medidas: Label
var _painel_fim: PanelContainer
var _texto_fim: Label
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

	_montar_interface()
	_enquadrar()
	_atualizar_barra()
	_atualizar_proxima_onda()
	_atualizar_tropas_e_bandeira()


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
			if ponto_da_tela.y >= _barra.get_global_rect().end.y and vista.e_o_castelo(vista.no_mapa(ponto_da_tela)):
				_abrir_o_painel_do_castelo()


func _definir_modo(novo: Modo) -> void:
	modo = novo
	_faixa_do_modo.visible = novo == Modo.BANDEIRA
	if novo == Modo.BANDEIRA:
		_painel_da_onda.visible = false
		_painel_do_castelo.visible = false


func _ao_pedir_a_bandeira() -> void:
	if partida.estado == Partida.Estado.EM_CURSO:
		_definir_modo(Modo.BANDEIRA)


func _abrir_o_painel_do_castelo() -> void:
	if partida.estado != Partida.Estado.EM_CURSO:
		return
	_painel_da_onda.visible = false
	_painel_do_castelo.visible = true
	_atualizar_o_painel_do_castelo()
	_reabastecer_os_presets()


## Aceita a compra: limpa a montagem e o painel fica aberto para a próxima. Recusada: nada muda.
func _ao_confirmar_a_tropa(unidades: Array[FichaUnidade], preset: int) -> void:
	var recusa := partida.comprar_preset(preset) if preset >= 0 else partida.comprar_tropa(unidades)
	if recusa == Recusa.NENHUMA:
		_painel_do_castelo.limpar_montagem()


func _ao_salvar_o_preset(indice: int, unidades: Array[FichaUnidade]) -> void:
	if partida.salvar_preset(indice, unidades) == Recusa.NENHUMA:
		_reabastecer_os_presets()


func _reabastecer_os_presets() -> void:
	var nomes := PackedStringArray()
	var composicoes := []
	for i in partida.tropas.quantidade_de_presets():
		nomes.append(partida.tropas.nome_do_preset(i))
		composicoes.append(partida.tropas.composicao_do_preset(i))
	_painel_do_castelo.definir_presets(nomes, composicoes)


func _atualizar_o_painel_do_castelo() -> void:
	var ultima := partida.tropas.ultima_composicao
	_painel_do_castelo.atualizar(partida.economia.comida, partida.tropas.tem_ultima(),
			Composicao.custo_de(ultima), _texto_do_destino())


## O botão de confirmar mostra para onde a tropa vai (GDD §5.1): a bandeira da partida.
func _texto_do_destino() -> String:
	var bandeira := partida.bandeira
	if bandeira.esta_no_castelo():
		return "Enviar para o castelo"
	return "Enviar para a rota %s" % char(65 + bandeira.rota)


func _enter_tree() -> void:
	var tamanho_do_viewport := get_viewport().size_changed
	if not tamanho_do_viewport.is_connected(_ao_mudar_o_tamanho):
		tamanho_do_viewport.connect(_ao_mudar_o_tamanho)


func _exit_tree() -> void:
	var tamanho_do_viewport := get_viewport().size_changed
	if tamanho_do_viewport.is_connected(_ao_mudar_o_tamanho):
		tamanho_do_viewport.disconnect(_ao_mudar_o_tamanho)


func _process(delta: float) -> void:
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
	_atualizar_barra()
	_atualizar_proxima_onda()
	if _painel_do_castelo.visible:
		_atualizar_o_painel_do_castelo()
	if partida.estado != Partida.Estado.EM_CURSO:
		_mostrar_fim()
		set_process(false)


func _atualizar_tropas_e_bandeira() -> void:
	desenho_de_tropas.atualizar(partida.tropas.em_campo)
	desenho_da_bandeira.atualizar(partida.mapa.ponto_de(partida.bandeira))


## Um toque no sinalizador da rota: o segundo de um toque duplo começa ou antecipa direto;
## um toque só abre o painel da próxima onda. `agora_ms` vem do botão (relógio de parede).
func tocar_sinalizador(rota: int, agora_ms: int) -> void:
	# Quem abre outro painel ou começa a onda sai do modo bandeira, sem mover.
	_definir_modo(Modo.NORMAL)
	if _sinalizadores.toque.tocar(rota, agora_ms):
		_painel_da_onda.visible = false
		if _pedir_comando_de_onda(&"toque_duplo") == Recusa.NENHUMA:
			_sinalizadores.toque.registrar_aceito(agora_ms)
	else:
		_painel_do_castelo.visible = false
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
	if not partida.ondas.ha_proxima() or partida.estado != Partida.Estado.EM_CURSO:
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


func _mostrar_fim() -> void:
	_texto_fim.text = "Vitória" if partida.estado == Partida.Estado.VITORIA else "Derrota"
	_painel_fim.visible = true
	_acoes.visible = false
	_painel_do_castelo.visible = false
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


## Na lateral direita, no fim da área do mapa, acima do espaço da faixa do modo.
func _posicionar_as_acoes() -> void:
	var area := _area_do_mapa()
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

	var voltar_topo := _botao_voltar("BotaoVoltar", ALTURA_DO_BOTAO)
	voltar_topo.custom_minimum_size.x = 200
	linha.add_child(voltar_topo)
	voltar_topo.owner = self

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
	_acoes.castelo_pedido.connect(_abrir_o_painel_do_castelo)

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

	_painel_do_castelo = PainelDoCastelo.new()
	_painel_do_castelo.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_painel_do_castelo.offset_left = MARGEM_LATERAL
	_painel_do_castelo.offset_right = -MARGEM_LATERAL
	_painel_do_castelo.offset_bottom = -MARGEM_DE_BAIXO_DO_CASTELO
	_painel_do_castelo.offset_top = -MARGEM_DE_BAIXO_DO_CASTELO
	_painel_do_castelo.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(_painel_do_castelo)
	_painel_do_castelo.montar(_cartas, self)
	_painel_do_castelo.confirmar.connect(_ao_confirmar_a_tropa)
	_painel_do_castelo.repetir.connect(partida.repetir_ultima_tropa)
	_painel_do_castelo.salvar_preset.connect(_ao_salvar_o_preset)
	_painel_do_castelo.fechar.connect(_painel_do_castelo.hide)

	_faixa_do_modo = FaixaDoModo.new()
	add_child(_faixa_do_modo)
	_faixa_do_modo.montar(self, "Toque no mapa para mover a bandeira")
	_faixa_do_modo.cancelar_pedido.connect(_definir_modo.bind(Modo.NORMAL))

	var centro := CenterContainer.new()
	centro.name = "CentroDoFim"
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	centro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(centro)
	_painel_fim = PanelContainer.new()
	_painel_fim.name = "PainelFim"
	_painel_fim.unique_name_in_owner = true
	_painel_fim.visible = false
	centro.add_child(_painel_fim)
	_painel_fim.owner = self
	var margem := MarginContainer.new()
	for lado in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		margem.add_theme_constant_override(lado, 48)
	_painel_fim.add_child(margem)
	var conteudo := VBoxContainer.new()
	conteudo.add_theme_constant_override("separation", 48)
	margem.add_child(conteudo)
	_texto_fim = Label.new()
	_texto_fim.name = "TextoFim"
	_texto_fim.unique_name_in_owner = true
	_texto_fim.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_texto_fim.add_theme_font_size_override("font_size", TAMANHO_DO_TEXTO_FIM)
	conteudo.add_child(_texto_fim)
	_texto_fim.owner = self
	var voltar_fim := _botao_voltar("BotaoVoltarFim", ALTURA_DO_BOTAO_FIM)
	voltar_fim.custom_minimum_size.x = 480
	conteudo.add_child(voltar_fim)
	voltar_fim.owner = self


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


func _botao_voltar(nome: String, altura: int) -> Button:
	var botao := Button.new()
	botao.name = nome
	botao.unique_name_in_owner = true
	botao.text = "Voltar"
	botao.custom_minimum_size.y = altura
	botao.pressed.connect(voltar.emit)
	return botao
