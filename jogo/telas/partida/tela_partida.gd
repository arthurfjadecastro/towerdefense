class_name TelaPartida
extends Control
## A tela da partida (GDD §10 e §13). Não tem regra: cria a `Partida`, chama `avancar` a
## cada quadro e pede aos desenhos que mostrem o estado. Nunca muda a partida por conta
## própria além de `avancar`, de comandos e, no modo de carga, de `criar_inimigo`.

signal voltar

const MARGEM_DO_RECORTE := 72
const MARGEM_LATERAL := 40
const MARGEM_DE_BAIXO := 96
const ALTURA_DO_BOTAO := 120
const ALTURA_DAS_MEDIDAS := 56
const FOLGA_DO_MAPA := 16
const TAMANHO_DO_TEXTO_DA_BARRA := 40
const TAMANHO_DO_TEXTO_DA_ONDA := 40
const LADO_DO_SINALIZADOR := 130
const TAMANHO_DO_TEXTO_DO_SINALIZADOR := 30
const TAMANHO_DO_TEXTO_FIM := 96
const ALTURA_DO_BOTAO_FIM := 140
## Vidas do castelo no modo de carga: a partida não pode acabar durante a medição.
const VIDAS_NA_CARGA := 1000000
## Quantos inimigos a carga cria por quadro, para a entrada não chegar toda junta.
const CRIADOS_POR_QUADRO_NA_CARGA := 25
const QUADROS_NA_MEDIA := 60
const FASE_PADRAO := &"praia_de_troia"

var partida: Partida
var vista: VistaDoMapa
var desenho: DesenhoDeInimigos
## Inimigos mantidos em campo no modo de carga (0 = desligado). Definir antes de entrar na árvore.
var carga := 0
## Quantas vezes a câmera foi enquadrada (a tela reenquadra no máximo uma vez por quadro).
var enquadramentos := 0

var _fase: FichaFase
var _barra: MarginContainer
var _vidas: Label
var _comida: Label
var _ouro: Label
var _onda: Label
var _sinalizadores: Control
var _painel_da_onda: PainelDaOnda
var _toque_duplo := ToqueDuplo.new()
## Quantas ondas tinham começado quando os sinalizadores foram feitos pela última vez (-1: nunca).
var _iniciadas_vistas := -1
var _medidas: Label
var _painel_fim: PanelContainer
var _texto_fim: Label
var _enquadrar_pendente := false
var _fichas_da_carga: Array[FichaUnidade] = []
var _criados_na_carga := 0
## Últimos quadros: tempo gasto em `partida.avancar` (µs) e passos que rodou.
var _tempos: Array[int] = []
var _passos: Array[int] = []


## Opcional, antes de entrar na árvore; o padrão é a praia de Troia do catálogo.
func configurar_fase(fase: FichaFase) -> void:
	_fase = fase


func _ready() -> void:
	if carga <= 0:
		carga = _carga_pedida()
	if _fase == null:
		_fase = Catalogo.fase(FASE_PADRAO)
	if carga > 0:
		_fase = _fase_de_carga(_fase)
		for id in Catalogo.INIMIGOS:
			_fichas_da_carga.append(Catalogo.unidade(id))
	partida = Partida.new(_fase)

	vista = VistaDoMapa.new()
	vista.name = "Vista"
	add_child(vista)
	vista.montar(_fase)
	desenho = DesenhoDeInimigos.new()
	desenho.name = "Desenho"
	add_child(desenho)
	desenho.montar(partida.mapa, _fase.largura_da_rota)

	_montar_interface()
	_enquadrar()
	_atualizar_barra()
	_atualizar_proxima_onda()


func _enter_tree() -> void:
	var tamanho_do_viewport := get_viewport().size_changed
	if not tamanho_do_viewport.is_connected(_ao_mudar_o_tamanho):
		tamanho_do_viewport.connect(_ao_mudar_o_tamanho)


func _exit_tree() -> void:
	var tamanho_do_viewport := get_viewport().size_changed
	if tamanho_do_viewport.is_connected(_ao_mudar_o_tamanho):
		tamanho_do_viewport.disconnect(_ao_mudar_o_tamanho)


func _process(delta: float) -> void:
	if carga > 0 and partida.estado == Partida.Estado.EM_CURSO:
		_completar_carga()
	var antes := Time.get_ticks_usec()
	var rodados := partida.avancar(delta)
	if carga > 0:
		_medir(Time.get_ticks_usec() - antes, rodados)
	partida.recolher_eventos()
	desenho.atualizar(partida.inimigos,
			partida.relogio.fracao_do_passo() * Relogio.DURACAO_DO_PASSO * _fase.velocidade_base)
	_atualizar_barra()
	_atualizar_proxima_onda()
	if partida.estado != Partida.Estado.EM_CURSO:
		_mostrar_fim()
		set_process(false)


## `?carga=200` no link (web) ou `--carga=200` nos argumentos de usuário (PC). 0 = desligado.
static func _carga_pedida() -> int:
	if OS.has_feature("web"):
		var valor = JavaScriptBridge.eval("new URLSearchParams(window.location.search).get('carga')")
		return maxi(0, int(valor)) if valor != null else 0
	for argumento in OS.get_cmdline_user_args():
		if argumento.begins_with("--carga="):
			return maxi(0, argumento.trim_prefix("--carga=").to_int())
	return 0


static func _fase_de_carga(original: FichaFase) -> FichaFase:
	var copia: FichaFase = original.duplicate(true)
	copia.vidas = VIDAS_NA_CARGA
	var sem_ondas: Array[FichaOnda] = []
	copia.ondas = sem_ondas
	return copia


func _completar_carga() -> void:
	var rotas := partida.mapa.rotas.size()
	var criados := 0
	while partida.inimigos.size() < carga and criados < CRIADOS_POR_QUADRO_NA_CARGA:
		var k := _criados_na_carga
		# O deslocamento k / 9 faz cada ficha passar por todas as rotas.
		partida.criar_inimigo(_fichas_da_carga[k % _fichas_da_carga.size()], (k + k / _fichas_da_carga.size()) % rotas)
		_criados_na_carga += 1
		criados += 1


func _medir(microssegundos: int, passos: int) -> void:
	_tempos.append(microssegundos)
	_passos.append(passos)
	if _tempos.size() > QUADROS_NA_MEDIA:
		_tempos.pop_front()
		_passos.pop_front()
	var total_us := 0
	var total_passos := 0
	for i in _tempos.size():
		total_us += _tempos[i]
		total_passos += _passos[i]
	var ms_por_passo := total_us / 1000.0 / maxi(total_passos, 1)
	_medidas.text = "%d inimigos · %d qps · %.2f ms por passo" % [
		partida.inimigos.size(), roundi(Engine.get_frames_per_second()), ms_por_passo]


## Um toque no sinalizador da rota: o segundo de um toque duplo começa ou antecipa direto;
## um toque só abre o painel da próxima onda. `agora_ms` vem do botão (relógio de parede).
func tocar_sinalizador(rota: int, agora_ms: int) -> void:
	if _toque_duplo.tocar(rota, agora_ms):
		_painel_da_onda.visible = false
		_pedir_comando_de_onda(&"toque_duplo")
	else:
		_painel_da_onda.visible = true
		_atualizar_painel()


## Antes da primeira onda chama a primeira; depois, antecipa. A partida pode recusar
## (pausa, fim de partida) e a tela não guarda estado próprio: o próximo quadro mostra o que vale.
func _pedir_comando_de_onda(origem: StringName) -> void:
	if partida.ondas.ja_comecou():
		partida.antecipar_onda(origem)
	else:
		partida.chamar_primeira_onda()
	_atualizar_proxima_onda()


func _ao_pedir_acao_do_painel() -> void:
	_painel_da_onda.visible = false
	_pedir_comando_de_onda(&"botao")


func _ao_pedir_fechar_o_painel() -> void:
	_painel_da_onda.visible = false


## Refaz os sinalizadores e o destaque do mapa quando a próxima onda muda, atualiza a contagem
## deles e o painel aberto. Com a partida encerrada ou sem próxima onda, nada sobra.
func _atualizar_proxima_onda() -> void:
	var ondas := partida.ondas
	var ha_proxima := ondas.ha_proxima() and partida.estado == Partida.Estado.EM_CURSO
	if ondas.iniciadas != _iniciadas_vistas or (not ha_proxima and _sinalizadores.get_child_count() > 0):
		_iniciadas_vistas = ondas.iniciadas
		_refazer_sinalizadores(ondas.proxima() if ha_proxima else null)
	if not ha_proxima:
		_painel_da_onda.visible = false
		return
	var rotulo := _rotulo_do_sinalizador_abaixo_da_letra()
	for botao: Button in _sinalizadores.get_children():
		botao.text = "%s\n%s" % [botao.get_meta("letra"), rotulo]
	if _painel_da_onda.visible:
		_atualizar_painel()


func _rotulo_do_sinalizador_abaixo_da_letra() -> String:
	var passos := partida.ondas.passos_para_a_proxima(partida.relogio.passo)
	if passos < 0:
		return "Iniciar"
	return str(ceili(float(passos) / Relogio.PASSOS_POR_SEGUNDO))


func _refazer_sinalizadores(proxima: FichaOnda) -> void:
	for filho in _sinalizadores.get_children():
		_sinalizadores.remove_child(filho)
		filho.queue_free()
	var rotas := ResumoDaOnda.rotas(proxima)
	vista.destacar_rotas(rotas)
	for rota in rotas:
		var botao := Button.new()
		botao.name = "Sinalizador%d" % rota
		botao.set_meta("letra", ResumoDaOnda.nome_da_rota(rota))
		botao.set_meta("rota", rota)
		botao.custom_minimum_size = Vector2(LADO_DO_SINALIZADOR, LADO_DO_SINALIZADOR)
		botao.add_theme_font_size_override("font_size", TAMANHO_DO_TEXTO_DO_SINALIZADOR)
		botao.pressed.connect(func() -> void: tocar_sinalizador(rota, Time.get_ticks_msec()))
		botao.text = "%s
%s" % [ResumoDaOnda.nome_da_rota(rota), _rotulo_do_sinalizador_abaixo_da_letra()]
		_sinalizadores.add_child(botao)
		botao.size = botao.get_combined_minimum_size()
	_posicionar_sinalizadores()


## Centrado no início da rota, puxado para dentro da área do mapa se sair dela.
func _posicionar_sinalizadores() -> void:
	var area := _area_do_mapa()
	for botao: Button in _sinalizadores.get_children():
		var inicio := vista.na_tela(partida.mapa.rotas[botao.get_meta("rota")].inicio())
		var canto := inicio - botao.size / 2.0
		canto.x = clampf(canto.x, area.position.x, maxf(area.position.x, area.end.x - botao.size.x))
		canto.y = clampf(canto.y, area.position.y, maxf(area.position.y, area.end.y - botao.size.y))
		botao.position = canto


func _atualizar_painel() -> void:
	var proxima := partida.ondas.proxima()
	if proxima == null:
		_painel_da_onda.visible = false
		return
	_painel_da_onda.mostrar_onda("Onda %d de %d" % [partida.ondas.iniciadas + 1, partida.ondas.total()],
			ResumoDaOnda.texto(proxima), _rotulo_do_botao_da_onda())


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
		_posicionar_sinalizadores()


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

	_sinalizadores = Control.new()
	_sinalizadores.name = "Sinalizadores"
	_sinalizadores.set_anchors_preset(Control.PRESET_FULL_RECT)
	_sinalizadores.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_registrar(_sinalizadores)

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
