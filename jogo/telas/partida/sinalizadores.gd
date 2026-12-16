class_name Sinalizadores
extends Control
## Os sinalizadores da próxima onda (GDD §3.1): um botão por rota que ela usa, sobre o início
## da rota. Só existem antes da primeira onda e nos últimos 15 s da espera (decisão #67); quem
## diz é o núcleo. Não manda comando: avisa à tela quando um toque fecha um toque duplo.
##
## Na onda do chefe (#279, GDD §4.1) todos os botões dela ficam vermelhos (fundo vinho, borda vermelha
## grossa) e pulsam devagar; o da rota do chefe mostra o nome dele no lugar da letra.

signal tocado(rota: int, agora_ms: int)

const LADO := 130
const TAMANHO_DO_TEXTO := 30
const FUNDO_DO_CHEFE := Color(0.36, 0.06, 0.06, 0.92)
const COR_DA_BORDA_DO_CHEFE := Color(0.95, 0.2, 0.15)
const BORDA_DO_CHEFE := 6
## O pulso: o botão cresce até `1 + PULSO` e volta, uma vez a cada `PERIODO_DO_PULSO` segundos.
const PULSO := 0.08
const PERIODO_DO_PULSO := 1.2

var toque := ToqueDuplo.new()

var _partida: Partida
var _vista: VistaDoMapa
var _area_do_mapa: Callable
## Quantas ondas tinham começado quando os botões foram feitos pela última vez (-1: nunca).
var _iniciadas_vistas := -1
## Verdadeiro enquanto os botões existem (o núcleo mostra o sinalizador e a partida está em curso).
var a_vista := false
## Quantas vezes os textos dos botões foram refeitos (só quando os segundos mudam; os testes conferem).
var textos_refeitos := 0

## Os segundos que o texto de baixo mostra (-1: `Iniciar`; -2: nada mostrado ainda).
var _segundos_mostrados := -2
## Os botões de agora são da onda do chefe (#279).
var de_chefe := false
var _rota_do_chefe := -1
var _nome_do_chefe := ""
var _tempo_do_pulso := 0.0


## `area_do_mapa` devolve o `Rect2` onde os botões podem ficar.
func montar(partida: Partida, vista: VistaDoMapa, area_do_mapa: Callable) -> void:
	_partida = partida
	_vista = vista
	_area_do_mapa = area_do_mapa


## Refaz os botões quando a próxima onda muda ou o sinalizador entra ou sai de vista (e esquece o
## toque pendente, que era no botão antigo); no mais, só muda o texto que mudou. Fora da janela,
## com a partida encerrada ou sem próxima onda, nada sobra.
## Devolve verdadeiro quando a próxima onda mudou (o resumo dela precisa ser refeito).
func atualizar() -> bool:
	var ondas := _partida.ondas
	var visivel := _partida.em_curso() and ondas.ha_proxima() and ondas.sinalizador_a_vista(_partida.relogio.passo)
	var onda_mudou := ondas.iniciadas != _iniciadas_vistas
	if onda_mudou or visivel != a_vista:
		_iniciadas_vistas = ondas.iniciadas
		a_vista = visivel
		toque.reiniciar()
		_refazer(ondas.proxima() if visivel else null)
	if visivel:
		_atualizar_textos()
	return onda_mudou


## Centrado no início da rota, puxado para dentro da área do mapa se sair dela.
func posicionar() -> void:
	var area: Rect2 = _area_do_mapa.call()
	for botao: Button in get_children():
		var inicio := _vista.na_tela(_partida.mapa.rotas[botao.get_meta("rota")].inicio())
		var canto := inicio - botao.size / 2.0
		canto.x = clampf(canto.x, area.position.x, maxf(area.position.x, area.end.x - botao.size.x))
		canto.y = clampf(canto.y, area.position.y, maxf(area.position.y, area.end.y - botao.size.y))
		botao.position = canto


func _process(delta: float) -> void:
	pulsar(delta)


## O pulso da onda do chefe: todos os botões juntos, crescendo a partir do meio. Fora dela, nada.
func pulsar(delta: float) -> void:
	if not de_chefe:
		return
	_tempo_do_pulso = fmod(_tempo_do_pulso + delta, PERIODO_DO_PULSO)
	var escala := 1.0 + PULSO * (0.5 - 0.5 * cos(TAU * _tempo_do_pulso / PERIODO_DO_PULSO))
	for botao: Button in get_children():
		botao.pivot_offset = botao.size / 2.0
		botao.scale = Vector2(escala, escala)


func _refazer(proxima: FichaOnda) -> void:
	for filho in get_children():
		remove_child(filho)
		filho.queue_free()
	var chefe := proxima.chefe() if proxima != null else null
	de_chefe = chefe != null
	_rota_do_chefe = proxima.rota_do_chefe() if de_chefe else -1
	_nome_do_chefe = chefe.nome if de_chefe else ""
	_tempo_do_pulso = 0.0
	for rota in ResumoDaOnda.rotas(proxima):
		var botao := Button.new()
		botao.name = "Sinalizador%d" % rota
		botao.set_meta("rota", rota)
		botao.custom_minimum_size = Vector2(LADO, LADO)
		botao.add_theme_font_size_override("font_size", TAMANHO_DO_TEXTO)
		botao.pressed.connect(func() -> void: tocado.emit(rota, Time.get_ticks_msec()))
		add_child(botao)
		if de_chefe:
			_vestir_de_chefe(botao)
	_segundos_mostrados = -2
	_atualizar_textos()
	for botao: Button in get_children():
		botao.size = botao.get_combined_minimum_size()
	posicionar()


## A letra da rota (o nome do chefe, na rota dele) e, embaixo, `Iniciar` antes da primeira onda ou os
## segundos que faltam.
func _atualizar_textos() -> void:
	var passos := _partida.ondas.passos_para_a_proxima(_partida.relogio.passo)
	var segundos := -1 if passos < 0 else ceili(float(passos) / Relogio.PASSOS_POR_SEGUNDO)
	if segundos == _segundos_mostrados:
		return
	_segundos_mostrados = segundos
	textos_refeitos += 1
	var embaixo := "Iniciar" if segundos < 0 else str(segundos)
	for botao: Button in get_children():
		var rota: int = botao.get_meta("rota")
		var em_cima := _nome_do_chefe if rota == _rota_do_chefe else ResumoDaOnda.nome_da_rota(rota)
		var texto := "%s\n%s" % [em_cima, embaixo]
		if botao.text != texto:
			botao.text = texto


## O estilo do tema com fundo vinho e borda vermelha grossa, em todos os estados do botão.
func _vestir_de_chefe(botao: Button) -> void:
	for estado in [&"normal", &"hover", &"pressed", &"focus"]:
		var caixa := StyleBoxFlat.new()
		var do_tema := botao.get_theme_stylebox(estado) as StyleBoxFlat
		if do_tema != null:
			caixa = do_tema.duplicate()
		caixa.bg_color = FUNDO_DO_CHEFE
		caixa.border_color = COR_DA_BORDA_DO_CHEFE
		caixa.set_border_width_all(BORDA_DO_CHEFE)
		botao.add_theme_stylebox_override(estado, caixa)
